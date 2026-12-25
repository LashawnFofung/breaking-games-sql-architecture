"""
compare.py — the same Breaking Games questions answered two ways: SQL on the relational
database, and MongoDB aggregation pipelines on a document model of the same data.

What it does
  1. Reads data/breaking_games.db (read-only; the original stays unchanged, D-13).
  2. Reshapes checkouts and orders into documents: one document per cart or order, with its
     line items embedded as an array (the shape the Shopify API returns).
  3. Runs three questions in SQL and as MongoDB pipelines, prints both answers, and checks they match.

How to run
  pip install mongomock            # an in-memory MongoDB for testing; no server needed
  python beyond-the-externship/compare.py

To run against a real MongoDB server instead, replace mongomock.MongoClient() with
pymongo.MongoClient("mongodb://localhost:27017"). The pipelines are standard MongoDB syntax.

Privacy: no real customer data is involved. The dataset is anonymized; this script leaves
customer names out of the documents and keeps only the placeholder email as a grouping key.
"""
import os
import sqlite3

import mongomock

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "..", "data", "breaking_games.db")


def connect():
    return sqlite3.connect(f"file:{DB}?mode=ro", uri=True)


# ---------------------------------------------------------------------------
# 1. Reshape relational rows into documents
# ---------------------------------------------------------------------------

def checkout_documents(con):
    """One document per cart. Cart-level fields (subtotal, shipping, total, country,
    discount) sit only on a cart's first line in the export; here they live once, at the top."""
    con.row_factory = sqlite3.Row
    docs = {}
    for r in con.execute("SELECT * FROM shopify_checkouts ORDER BY name, rowid"):
        d = docs.get(r["name"])
        if d is None:
            d = docs[r["name"]] = {
                "_id": r["name"],
                "email": r["email"],
                "created_at": r["created_at"],
                "subtotal": r["subtotal"],
                "shipping": r["shipping"],
                "total": r["total"],
                "discount_code": r["discount_code"],
                "billing_country": r["billing_country"],
                "line_items": [],
            }
        d["line_items"].append({
            "name": r["lineitem_name"],
            "sku": r["lineitem_sku"],
            "quantity": r["lineitem_quantity"],
            "price": r["lineitem_price"],
            "vendor": r["vendor"],
        })
    return list(docs.values())


def order_documents(con):
    """One document per order: product lines embedded, the shipping row folded into a field."""
    con.row_factory = sqlite3.Row
    docs = {}
    for r in con.execute("SELECT * FROM shopify_orders ORDER BY order_name, rowid"):
        d = docs.setdefault(r["order_name"], {
            "_id": r["order_name"], "day": r["day"], "shipping": 0.0,
            "order_total": 0.0, "line_items": []})
        d["order_total"] += r["total_sales"] or 0
        if (r["sale_id"] or "").endswith("-S"):
            d["shipping"] += r["shipping_charges"] or 0
        else:
            d["line_items"].append({"product": r["product_title"], "total": r["total_sales"]})
    for d in docs.values():
        d["order_total"] = round(d["order_total"], 2)
    return list(docs.values())


# ---------------------------------------------------------------------------
# 2. The same questions, two ways
# ---------------------------------------------------------------------------

SQL_CARTS = """
SELECT COUNT(*) AS line_rows, COUNT(DISTINCT name) AS carts FROM shopify_checkouts;
"""

SQL_ADJUSTED_RATE = """
WITH clean AS (
  SELECT * FROM shopify_checkouts
  WHERE name NOT IN (SELECT name FROM shopify_checkouts WHERE lineitem_quantity > 5)
    AND COALESCE(email, '') NOT IN (SELECT email FROM shopify_checkouts WHERE email IS NOT NULL
                                    GROUP BY email HAVING COUNT(DISTINCT name) > 5)
)
SELECT COUNT(DISTINCT name) AS clean_august_carts,
       ROUND(100.0 * COUNT(DISTINCT name) /
             (COUNT(DISTINCT name) + (SELECT COUNT(DISTINCT order_name) FROM shopify_orders)), 1)
         AS adjusted_abandonment_pct
FROM clean
WHERE substr(created_at, 1, 7) = '2026-08';
"""

SQL_AOV = """
SELECT ROUND(SUM(total_sales) / COUNT(DISTINCT order_name), 2) AS aov FROM shopify_orders;
"""

# MongoDB: one document is one cart, so counting carts is counting documents.
MONGO_CARTS = [
    {"$project": {"n_lines": {"$size": "$line_items"}}},
    {"$group": {"_id": None, "line_rows": {"$sum": "$n_lines"}, "carts": {"$sum": 1}}},
]

# MongoDB: the bot rule (D-09) and the August 2026 window, in one pipeline.
# Rule 2 counts carts per email across ALL carts first, so it groups before filtering.
MONGO_CLEAN_AUGUST_CARTS = [
    {"$group": {"_id": "$email", "carts": {"$push": "$$ROOT"}, "n": {"$sum": 1}}},
    {"$unwind": "$carts"},
    {"$match": {"$or": [{"n": {"$lte": 5}}, {"_id": None}]}},             # Rule 2: more than 5 carts on one email
    {"$replaceRoot": {"newRoot": "$carts"}},
    {"$match": {"line_items": {"$not": {"$elemMatch": {"quantity": {"$gt": 5}}}}}},  # Rule 1
    {"$match": {"created_at": {"$regex": "^2026-08"}}},                    # August 2026 only
    {"$count": "clean_august_carts"},
]

MONGO_AOV = [
    {"$group": {"_id": None, "revenue": {"$sum": "$order_total"}, "orders": {"$sum": 1}}},
    {"$project": {"_id": 0, "aov": {"$divide": ["$revenue", "$orders"]}}},
]   # real MongoDB (4.2+) can round in the pipeline with $round; mongomock can't, so Python rounds below


def main():
    con = connect()
    client = mongomock.MongoClient()
    db = client.breaking_games
    db.checkouts.insert_many(checkout_documents(con))
    db.orders.insert_many(order_documents(con))
    con.row_factory = None

    results = []

    # Q1. How many carts are there?
    sql_rows, sql_carts = con.execute(SQL_CARTS).fetchone()
    m = list(db.checkouts.aggregate(MONGO_CARTS))[0]
    results.append(("Q1 carts (line rows / carts)", f"{sql_rows} / {sql_carts}",
                    f"{m['line_rows']} / {m['carts']}", (sql_rows, sql_carts) == (m["line_rows"], m["carts"])))

    # Q2. Adjusted abandonment rate, August 2026, bots removed
    sql_clean, sql_pct = con.execute(SQL_ADJUSTED_RATE).fetchone()
    mongo_clean = list(db.checkouts.aggregate(MONGO_CLEAN_AUGUST_CARTS))[0]["clean_august_carts"]
    orders = db.orders.count_documents({})
    mongo_pct = round(100.0 * mongo_clean / (mongo_clean + orders), 1)
    results.append(("Q2 adjusted abandonment (Aug 2026)", f"{sql_clean} carts, {sql_pct}%",
                    f"{mongo_clean} carts, {mongo_pct}%", (sql_clean, sql_pct) == (mongo_clean, mongo_pct)))

    # Q3. August average order value
    (sql_aov,) = con.execute(SQL_AOV).fetchone()
    mongo_aov = round(list(db.orders.aggregate(MONGO_AOV))[0]["aov"], 2)
    results.append(("Q3 August average order value", f"${sql_aov}", f"${mongo_aov}", sql_aov == mongo_aov))

    width = max(len(r[0]) for r in results)
    print(f"{'Question'.ljust(width)}  {'SQL':<20}  {'MongoDB':<20}  Match")
    for q, s, mg, ok in results:
        print(f"{q.ljust(width)}  {s:<20}  {mg:<20}  {'yes' if ok else 'NO'}")
    if not all(r[3] for r in results):
        raise SystemExit("A result did not match.")


if __name__ == "__main__":
    main()
