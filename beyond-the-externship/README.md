# Beyond the Externship — SQLite vs MongoDB

A white paper comparing the relational design built in this project with a document model in MongoDB, with runnable code that answers the same questions both ways.

| File | What it is |
|---|---|
| [`WHITE_PAPER.md`](WHITE_PAPER.md) | Raw JSON to Relational Insight: a hybrid data architecture for Breaking Games |
| [`compare.py`](compare.py) | Reshapes checkouts and orders into documents and answers three questions in SQL and MongoDB, checking the answers match |

## The Question

How would the same Breaking Games order and marketing data be shaped, queried, and scaled in each model, and when does each one fit?

## Conclusion

The two fit together rather than compete. Raw JSON from the Shopify and Meta APIs lands in MongoDB as it arrives, an ETL step applies this project's rules (product mapping, channel mapping, the bot rule), and analysis stays relational. For today's six static exports, SQLite alone is enough.

## Comparison

| Dimension | SQLite (relational) | MongoDB (document) |
|---|---|---|
| Ingesting raw API data | Needs a flattening step first | Stores the JSON as received |
| Handling messy or changing fields | Schema changes need `ALTER TABLE`; loose typing unless `STRICT` | New fields need no change; optional JSON Schema validation |
| Joining across sources | Natural: foreign keys and `JOIN` | Possible with `$lookup`, less natural |
| Analytical queries | Short, familiar SQL | Aggregation pipelines; strong for single-collection questions |
| Scaling | One file, one writer; move to PostgreSQL to grow | Built to run as a server cluster |
| Fit for Breaking Games today | ✅ Six static exports, one analyst | Landing layer, once data arrives from APIs |

## Same Questions, Same Answers

```
$ pip install mongomock
$ python beyond-the-externship/compare.py
Question                            SQL                   MongoDB               Match
Q1 carts (line rows / carts)        1579 / 1197           1579 / 1197           yes
Q2 adjusted abandonment (Aug 2026)  33 carts, 26.4%       33 carts, 26.4%       yes
Q3 August average order value       $44.11                $44.11                yes
```

## Ground Rules

- Any example that includes marketing attribution is labelled **hypothetical**. The externship data can't support customer-level attribution (see D-07 in [`../docs/design-decisions.md`](../docs/design-decisions.md)).
- No real customer data is used. Examples use the externship's anonymized tables, leave out customer names, and show only placeholder emails.
- The comparison covers data modeling and querying, not speed.
