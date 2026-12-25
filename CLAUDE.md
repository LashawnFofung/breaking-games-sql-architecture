# Rules for the AI Co-Pilot

Claude drafts and cross-checks the SQL in this repo; I make the decisions. Read this file before writing any query. Each rule below comes from a data trap found while profiling the database (2026-11-10) or while building Projects 2 and 3 (2026-12-12).

## How We Work

1. Before writing SQL, restate the business question and the decision it informs. If either is unclear, ask.
2. Every query names its time period in a comment. If a table has no dates, say so.
3. When a query involves a choice with a real alternative, stop and propose an entry for [`docs/design-decisions.md`](docs/design-decisions.md) instead of choosing silently.
4. When I ask for help with a decision, give the strongest argument **against** my current pick before agreeing.
5. Never append to [`PRD.md`](PRD.md). Rewrite the affected section, bump the version, and add one line to its Version History.
6. At the end of a session, update [`docs/handover.md`](docs/handover.md).

## Data Rules

| Table | Rule | Why |
|---|---|---|
| `shopify_checkouts` | Count checkouts with `COUNT(DISTINCT name)`, never `COUNT(*)` | 1,579 rows = 1,197 checkouts (D-12) |
| `shopify_checkouts` | Take money fields only from the row that carries them | Only the first line of a multi-line checkout has totals |
| `shopify_checkouts` | Read abandonment from `clean_checkouts`, never the raw table | The view removes 35 bot carts (D-09) |
| `shopify_checkouts` | Never treat a blank `subtotal` as an empty cart | It marks the second or later line of a multi-product cart |
| `shopify_checkouts` + `shopify_orders` | Abandonment rate = abandoned ÷ (abandoned + completed), August 2026 on both sides | The checkout file holds only unfinished carts, and orders cover one month (D-06, D-09) |
| Any bot or quality rule | Write it down before counting; remove a flagged cart whole, never line by line | A rule chosen after seeing results can be tuned to any answer (D-09) |
| `dashboard.html` | Copy numbers only from `dashboard_metrics`, `dashboard_leaderboard` and `dashboard_channels`; update the "as of" date with every rebuild | The page doesn't read the database, so a stale number gives no warning (D-16) |
| Any finding or recommendation | Check every claim against the data before it goes on a page, and keep its limit beside it | "Profitable" and "no repeat customers" both overclaimed in the first Project 5 draft |
| `shopify_orders` | Exclude `sale_id LIKE '%-S'` from product metrics; keep it for order totals | Shipping rows have a blank product title (D-04) |
| `shopify_sales` | Use `net_sales` for revenue claims. Course queries use `total_sales`; when matching them, name the column beside the figure | `total_sales` includes tax; the top 25 is identical either way (D-01) |
| `shopify_sales` | Never claim a period for its figures | No date column (D-06) |
| `shopify_sales` | Exclude $0 items from unit rankings | Two free gift-wrap items rank 9th and 10th by units (D-05) |
| `meta_campaigns`, `meta_ad_sets` | Check `spend_usd` before reading a blank `results` as "never ran" | 4 blank campaigns spent $22,126 (D-02) |
| `meta_campaigns`, `meta_ad_sets` | Filter or group by `result_indicator` before using `results` | `results` counts different things per campaign (D-02) |
| `meta_campaigns`, `meta_ad_sets` | Treat a blank `results` as not recorded, not zero | D-02 |
| `meta_ad_sets` | Don't identify an ad set by name alone | 11 names repeat across 31 rows |
| `referrals` | Weight rates by pageviews; never average them row by row | Tiny samples show 100% rates |
| `referrals` | Group referrers through `dim_referrer`, not ad hoc `LIKE` filters | D-08 |
| `referrals` | Treat a blank referrer as `COALESCE(NULLIF(referrer, ''), 'direct')` | Blanks are stored as NULL (2,167 rows), and `GROUP BY` or `=` silently drops them (D-08) |
| `referrals` | Match a product to its page exactly: `landing_page = '/products/' \|\| product_slug`, never `LIKE '%slug%'` | A short slug also matches collection and variant pages; `LIKE` credits 64 products with 66,112 extra pageviews (D-14) |
| `referrals` | A traffic figure of 0 can mean "page not matched"; never let traffic alone decide a reorder bucket | The LEGENDARY Upgrade Kit, the #1 seller, shows 0 pageviews until its page pair is confirmed (D-14, D-15) |
| `meta_campaigns` | Compare cost per result only within one `result_indicator`; label each result by type | The course's "most efficient" query ranks landing-page views beside purchases (D-02) |
| Any product join | Join through `dim_product.product_id`, not raw titles | D-03 |
| Any figure combining tables | State the time assumption beside the number | D-06; see [`rejected.md`](rejected.md) |
| `data/breaking_games.db` | Never write to it. Run anything that changes data against a copy, or create views | Published unchanged so results can be reproduced (D-13) |
| Any build script | Start with `DROP TABLE IF EXISTS` so it's safe to re-run | Running an INSERT twice gave `dim_product` 232 rows instead of 116 (D-03) |
| Any new table | Click **Write Changes** (Cmd+S), then confirm the row count after reopening the file | `fact_product_performance` was built but never saved, and was missing on reopen |

## Output Conventions

- One SQL file per project in `sql/`, numbered to match the externship's five projects and named after the project (`02_designing_your_first_database.sql`).
- Each query opens with a comment block: question, decision it informs, tables used, time period, decisions it depends on.
- Money rounded to 2 decimals; percentages to 1, except conversion rates under 1%, which take 2 (0.22%, not 0.2%).
- Each query lists its expected result in a comment, so a re-run can be checked at a glance.
