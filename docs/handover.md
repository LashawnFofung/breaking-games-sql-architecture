# Handover

Where the work stands and what's next. Rewritten at the end of every work session, so the next session (mine, the AI co-pilot's, or the mentor's) starts from here instead of from memory.

**Last updated:** 2026-12-12

## Where It Stands

- **Projects 1–3** are complete. Holiday Game Plan sections 1.1 through 3.3 are written.
- **Built tables** (in my working copy, rebuilt by the scripts in `sql/`):
  - `dim_product`: 116 products, linked to `shopify_sales`, 83 matched to a web page
  - `fact_product_performance`: 116 rows of sales, traffic and checkout sessions per product
  - `dim_referrer`: 470 referrers in eight channels
- **Decisions:** 7 decided (D-03, D-05, D-08, D-12, D-13, D-14, D-15), 6 proposed (D-01, D-02, D-04, D-06, D-07, D-10), 2 open (D-09, D-11). See [`design-decisions.md`](design-decisions.md).
- **Repo:** realigned to the externship's five projects. PRD at v0.4. The original database is unchanged in [`../data/`](../data/README.md) (D-13).

## Waiting On

| Item | From | Blocks |
|---|---|---|
| What period `shopify_sales` covers | Mentor | Any "this season" claim on the reorder list |
| What period `referrals` covers | Mentor | Comparing channel traffic with Meta's Jan 2025 – Sep 2026 spend |
| What the `*` at the start of 22 Meta campaign names means | Jess | Reading the Keep and Cut piles; starred campaigns hold every active campaign and 68% of spend |
| Whether the six unconfirmed product and page pairs are the same products | Mentor or Breaking Games | D-14; the LEGENDARY Upgrade Kit's traffic |
| Whether Breaking Games spends on Google Ads | Jess | Giving "Other Paid (Google Ad Network)" a cost (D-08) |
| Whether Blackbox and Secret Hitler are in scope | Mentor | D-11; Project 4 |

## Next Session: Project 4, Cart Abandonment

1. Write the bot rule (D-09) **before** counting anything: what makes a cart look automated (quantity, speed, repeat emails, third-party vendors).
2. Decide whether third-party vendors stay in the checkout data (D-11).
3. Build the title map for checkout products (D-03); `lineitem_sku` already groups 38 name variants.
4. Compare the naive and adjusted abandonment rates for **August 2026 only**, the one month orders and checkouts share.
5. Save Project 4's queries as `sql/04_cart_abandonment.sql`.

## Watch Out For

- Count checkouts with `COUNT(DISTINCT name)`, not rows.
- Blank referrers are NULL: use `COALESCE(NULLIF(referrer, ''), 'direct')`.
- Match product pages exactly, never with `LIKE '%slug%'`.
- Never add up Meta `results` across result types.
- Start build scripts with `DROP TABLE IF EXISTS`, then Write Changes and check the row count after reopening.
- State the period beside every figure.
- Never edit `data/breaking_games.db`. Work on a copy.
