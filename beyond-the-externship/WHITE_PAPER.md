# White Paper: Raw JSON to Relational Insight — A Hybrid Data Architecture for an Indie Game Publisher

**Author:** Lashawn Fofung · **Status:** Final · **Date:** December 2026 · **Companion code:** [`compare.py`](compare.py)

> No real customer data was used. The externship dataset is anonymized, examples omit customer names, and the only customer field shown is a placeholder email. Any example involving marketing attribution is labelled **hypothetical**, because the source data doesn't link customers to campaigns (D-07).

## Abstract

Breaking Games, an indie tabletop publisher, runs its direct-to-consumer business on six Shopify and Meta exports that share no ID. During the externship I connected them in a relational SQLite database: a star layout with product, referrer and cleaned-checkout layers feeding a dashboard. This paper asks how the same data would look in a document database, MongoDB, and when each model fits. Comparing data modeling and querying, not speed, I find the two answer different questions well. Documents match how commerce data is created: a cart or order with its line items, arriving as JSON from an API. Relational tables match how it's analyzed: joining sales, traffic and ad spend across sources. I tested three questions both ways on the same data and got identical answers. The recommendation is a hybrid: raw API data lands in MongoDB as received, an extract-transform-load (ETL) step applies the rules built in this project, and analysis stays relational.

## 1. Introduction

Breaking Games sells everything from $10 party games to $100+ strategy boxes through its Shopify store, and advertises on Facebook and Instagram through Meta. For the holiday season, three people need answers fast: Mike decides print quantities, Jess decides ad budgets, and Shari, the founder, signs off on the plan.

For a small team with a hard deadline, architecture isn't an abstract choice. It decides how long a question takes to answer, whether the answer can be trusted, and whether next month's data can be added without rebuilding everything. The externship's design works for six static exports and one analyst. This paper looks at what happens when the data starts arriving continuously from APIs instead.

## 2. The Problem: Disconnected Data

The six exports cover sales, orders, checkouts, website referrals, Meta campaigns and Meta ad sets. They have three kinds of problems.

- **No shared keys.** Sales, orders and checkouts can only be matched by product title, and titles differ: checkout product names match the sales file on only 91 of 176 titles. Traffic links to products only through page URLs.
- **Shape mismatches from flattening.** A cart with three products becomes three rows, and only the first row carries the cart's subtotal, shipping, total and country. The checkout export has 1,579 rows for 1,197 carts, so every cart-level question first has to collapse rows back into carts.
- **Inconsistent meaning.** Meta's `results` column holds purchases for some campaigns and landing-page views or reach for others; blank referrers are stored as NULL; and the files cover different periods (checkouts from 2016, orders for August 2026 only).

**The cost:** before the project, answering Mike's five Monday questions took about two hours a week in spreadsheets, and the headline abandonment rate (92.3%) was wrong by more than 65 points.

## 3. Architecture A: Relational (SQLite)

The externship design keeps the six source tables unchanged and adds layers on top:

| Layer | Objects | Purpose |
|---|---|---|
| Source | 6 exported tables | Kept exactly as received (D-13) |
| Dimensions | `dim_product` (116 products), `dim_referrer` (470 referrers in 8 channels) | One stable key per product; one channel per referrer |
| Cleaned facts | `clean_checkouts` (view), `fact_product_performance` | Bot carts removed; one row per product |
| Reporting | `dashboard_metrics`, `dashboard_leaderboard`, `dashboard_channels` | Finished numbers the dashboard reads directly |

The entity diagrams are in [`../docs/erd/`](../docs/erd/README.md).

**Strengths for Breaking Games**
- **Joins across sources.** Revenue, traffic and ad spend come from different systems; SQL joins them through `product_id` and the channel table in one query.
- **Ad-hoc analysis.** Every question in the externship, from the top 25 leaderboard to the bot rule, was a few lines of SQL.
- **A single portable file.** The whole database is one 835 KB file that anyone can open in DB Browser and re-run from scratch.

**Limits**
- **One writer at a time.** SQLite locks the database for each write, which is fine for one analyst and a problem for continuous ingestion from several sources.
- **Weak enforcement by default.** Column types are loose unless tables are declared `STRICT`, and foreign keys aren't checked unless `PRAGMA foreign_keys = ON` is set.
- **No users or permissions.** Access is whoever holds the file.
- **Flattened shapes.** Nested data, such as a cart's line items, has to be split into rows, which created the first-line-only problem above.

## 4. Architecture B: Document (MongoDB)

In MongoDB, one cart is one document, with its line items embedded. This is a real cart from the export, reshaped by [`compare.py`](compare.py):

```json
{
  "_id": "#46271615696943",
  "email": "customer_xxx@example.com (placeholder)",
  "created_at": "2026-08-03 02:55:33 -0400",
  "subtotal": 24.28,
  "shipping": 49.11,
  "total": 73.39,
  "discount_code": "GenCon2026",
  "billing_country": "ZA",
  "line_items": [
    { "name": "Dwellings of Eldervale - Shapeshifter Mercenary Mini Expansion", "sku": "BGZ115834", "quantity": 1, "price": 9.99 },
    { "name": "Dwellings of Eldervale - Oracle Hex Tile", "sku": "BGZ115833", "quantity": 1, "price": 6.99 },
    { "name": "Dwellings of Eldervale - Minotaur Mercenary Mini Expansion", "sku": "BGZ115360", "quantity": 1, "price": 9.99 }
  ]
}
```

In the export, this cart is three rows, and the subtotal, shipping and total appear only on the first. As a document, they appear once, where they belong. The example also shows why the shape matters for analysis: an international shopper's $24.28 cart carried $49.11 in shipping, which is easy to see at document level and easy to miss in a row where the shipping field is blank.

**Strengths**
- **Stores API data as received.** Shopify and Meta return JSON with nested arrays; documents keep that shape with no flattening step.
- **Flexible schema.** A new field from Shopify doesn't break anything. Validation rules can still be added with JSON Schema when needed.
- **Whole-object reads and writes.** Reading or updating a cart touches one document, and a write to a single document is atomic.

**Limits**
- **Joins are less natural.** Combining carts with product data or ad spend needs `$lookup` stages or duplicated fields that must be kept in sync.
- **Cross-source analysis is harder to write.** The channel breakdown, which joins referrals, the channel table and Meta spend, is a short SQL query but a long pipeline.
- **Consistency across documents takes care.** Multi-document transactions exist, but a design that relies on them loses some of the document model's simplicity.

**A hypothetical attribution design.** If Shopify orders carried campaign tags, which they don't today (D-07), an order document could embed them:

```json
{
  "_id": "ORDER-EXAMPLE",
  "note": "HYPOTHETICAL: the externship data has no campaign fields on orders",
  "line_items": [ { "product": "Dwellings of Eldervale 2nd Edition: Standard", "total": 102.71 } ],
  "attribution": { "utm_source": "facebook", "utm_campaign": "example-campaign", "first_touch": "2026-08-01" }
}
```

That single change would turn the $178.20 cost per checkout session into a true cost per purchase, by campaign. It's the top item on the case study's "Next" horizon.

## 5. Side-by-Side Comparison

| Dimension | SQLite (relational) | MongoDB (document) |
|---|---|---|
| Data model | Tables, rows and columns | Collections of JSON-like (BSON) documents |
| Ingesting raw API data | Needs a flattening step first | Stores the JSON as received |
| Handling messy or changing fields | Schema changes need `ALTER TABLE`; loose typing unless `STRICT` | New fields need no change; optional JSON Schema validation |
| Nested data (carts, orders) | Split into rows; parent fields repeat or go blank | Embedded arrays; parent fields stored once |
| Joining across sources | Natural: foreign keys and `JOIN` | Possible with `$lookup`, less natural |
| Analytical queries | Short, familiar SQL | Aggregation pipelines; strong for single-collection questions |
| Transactions | ACID across tables | Atomic per document; multi-document transactions available |
| Concurrency | One writer at a time | Many concurrent writers |
| Scaling | One file on one machine; move to PostgreSQL to grow | Built to run as a server cluster |
| Fit for Breaking Games today | ✅ Six static exports, one analyst | Not needed yet |
| Fit once data arrives continuously from APIs | Good for the analysis layer | Good for the landing layer |

## 6. Same Question, Two Queries

[`compare.py`](compare.py) loads the externship database, reshapes checkouts and orders into documents, and answers three questions both ways. It runs MongoDB's pipelines in mongomock, an in-memory MongoDB for testing, and the same pipelines run on a real MongoDB server.

**The question:** what is the real cart abandonment rate for August 2026, once bots are removed?

**SQL** (relational):

```sql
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
```

**MongoDB** (document):

```javascript
db.checkouts.aggregate([
  // Rule 2 counts carts per email across ALL carts, so group first
  { $group: { _id: "$email", carts: { $push: "$$ROOT" }, n: { $sum: 1 } } },
  { $unwind: "$carts" },
  { $match: { $or: [ { n: { $lte: 5 } }, { _id: null } ] } },                 // more than 5 carts on one email
  { $replaceRoot: { newRoot: "$carts" } },
  { $match: { line_items: { $not: { $elemMatch: { quantity: { $gt: 5 } } } } } }, // more than 5 of one item
  { $match: { created_at: { $regex: "^2026-08" } } },                           // August 2026 only
  { $count: "clean_august_carts" }
])
// then: rate = carts / (carts + db.orders.countDocuments({}))
```

**Results** (from running `compare.py`):

| Question | SQL | MongoDB | Match |
|---|---|---|---|
| Carts: line rows / carts | 1,579 / 1,197 | 1,579 / 1,197 | ✅ |
| Adjusted abandonment, August 2026 | 33 carts, 26.4% | 33 carts, 26.4% | ✅ |
| August average order value | $44.11 | $44.11 | ✅ |

**What the comparison shows:** the document version never has to ask "which row carries the cart's fields?", because a cart is one document; counting carts is counting documents. The SQL version is shorter and reads more naturally once the question crosses tables, and the moment it needs product or channel data, the relational model pulls ahead.

## 7. Recommended Architecture

Use each model for the job it fits.

```mermaid
flowchart TB
    subgraph SOURCES["Systems of record"]
        direction LR
        S1["Shopify API<br/>orders, checkouts, products"]
        S2["Meta Marketing API<br/>campaigns, ad sets, spend"]
        S3["Shopify Analytics<br/>referrals"]
    end
    subgraph LANDING["Landing layer · MongoDB"]
        direction LR
        L1["Raw JSON stored as received<br/>one document per order or cart"]
    end
    subgraph ETL["ETL · the rules from this project"]
        direction LR
        E1["Map titles to product_id (D-03, D-14)"]
        E2["Map referrers to channels (D-08)"]
        E3["Flag bot carts (D-09)"]
    end
    subgraph ANALYTICS["Analytics layer · relational"]
        direction LR
        A1["SQLite for one analyst<br/>PostgreSQL for a team"]
        A2["dashboard_* reporting objects (D-16)"]
    end
    D["HTML dashboard"]
    S1 --> L1
    S2 --> L1
    S3 --> L1
    L1 --> E1 --> E2 --> E3 --> A1 --> A2 --> D
```

1. **Shopify and Meta remain the systems of record.** Nothing here replaces them.
2. **Landing layer (MongoDB):** raw JSON from the APIs, stored exactly as received. If a cleaning rule turns out to be wrong, the original is still there to re-process, the same principle as keeping the original database unchanged (D-13).
3. **ETL step:** applies the rules built in this project, so the externship's decisions become the pipeline's logic: product mapping, channel mapping and the bot rule.
4. **Analytics layer (relational):** the star layout from this project. SQLite while one analyst owns it; PostgreSQL once several people need access at the same time and permissions matter.
5. **Presentation:** the dashboard reads only the reporting objects, as it does today.

## 8. Trade-offs, and When This Wouldn't Be Worth It

- **For six exported files, SQLite alone is enough.** That is the current situation, and the externship design already answers every question the team asked. The hybrid pays off only when data arrives continuously from APIs and the team wants history and freshness without manual exports.
- **Cost and maintenance.** Two databases mean two systems to run, back up and secure, plus an ETL job to monitor. A hosted MongoDB tier and a scheduled script keep this small, but it's still more to own.
- **Skills.** SQL is already the team's analysis language. The landing layer adds MongoDB and an ETL language such as Python, which a small team may not have in-house.
- **A middle path.** Storing the raw JSON as files in cloud storage, or in PostgreSQL's JSON columns, gives most of the landing layer's benefit with one fewer system. If the team moves to PostgreSQL for the analytics layer anyway, that may be the simpler choice.

**The trigger to adopt the hybrid:** when Breaking Games turns on API connections, adds tracking tags to orders (the case study's "Next" horizon), or needs more than one person querying the data at once.

## 9. Conclusion

The question isn't SQLite or MongoDB; it's which shape the data has at each step. Commerce data is born nested, as carts and orders with line items, and documents store it naturally. Business questions cross sources, joining products, traffic and spend, and relational tables answer them naturally. The externship built the relational half and the rules that clean the data. The same rules, moved into an ETL step, would let Breaking Games take in API data continuously without giving up the analysis that produced its Q4 plan.

## Appendix

**A. Companion code.** [`compare.py`](compare.py) reshapes the checkout and order tables into documents and runs three questions in SQL and MongoDB, checking that they match. Run it with `pip install mongomock` and `python beyond-the-externship/compare.py`.

**B. Project references.**
- Data dictionary: [`../docs/data-dictionary.md`](../docs/data-dictionary.md)
- Decision log: [`../docs/design-decisions.md`](../docs/design-decisions.md) (D-03, D-07, D-08, D-09, D-13, D-14, D-16)
- Entity diagrams: [`../docs/erd/README.md`](../docs/erd/README.md)
- Full SQL: [`../sql/`](../sql/)
- Case study and strategy roadmap: [`../CASE_STUDY.md`](../CASE_STUDY.md)

**C. Sources** (official documentation, checked December 2026).
- [SQLite: Quirks, Caveats, and Gotchas](https://www.sqlite.org/quirks.html): flexible typing, `STRICT` tables (since 3.37.0), and foreign key enforcement off by default
- [SQLite: STRICT Tables](https://sqlite.org/stricttables.html)
- [SQLite: Foreign Key Support](https://www2.sqlite.org/foreignkeys.html): enabling enforcement with `PRAGMA foreign_keys = ON`
- [MongoDB: Transactions](https://www.mongodb.com/docs/current/core/transactions/): single-document atomicity and multi-document transactions
