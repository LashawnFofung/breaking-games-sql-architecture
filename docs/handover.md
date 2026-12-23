# Handover

Where the work stands and what's next. Rewritten at the end of every work session, so the next session (mine, the AI co-pilot's, or the mentor's) starts from here instead of from memory.

**Last updated:** 2026-12-22

## Where It Stands

- **Projects 1–4** are complete. Holiday Game Plan sections 1.1 through 4.3 are written.
- **Built** (in my working copy, rebuilt by the scripts in `sql/`):
  - `dim_product`: 116 products, linked to `shopify_sales`, 83 matched to a web page
  - `fact_product_performance`: 116 rows of sales, traffic and checkout sessions per product
  - `dim_referrer`: 470 referrers in eight channels
  - `clean_checkouts` (a view): 1,162 of 1,197 carts, with 35 bot carts removed
- **Headline numbers for Project 5:** top 10 products = 62.7% of revenue; organic search converts at 0.50% against Meta's 0.22%; Meta costs $178.20 per checkout session; real abandonment is 26.4% for August 2026 (naive 92.3%).
- **Decisions:** 8 decided (D-03, D-05, D-08, D-09, D-12, D-13, D-14, D-15), 6 proposed (D-01, D-02, D-04, D-06, D-07, D-10), 1 open (D-11). See [`design-decisions.md`](design-decisions.md).
- **Repo:** PRD at v0.5. The original database is unchanged in [`../data/`](../data/README.md) (D-13).

## Waiting On

| Item | From | Blocks |
|---|---|---|
| What period `shopify_sales` covers | Mentor | Any "this season" claim on the reorder list |
| What period `referrals` covers | Mentor | Comparing channel traffic with Meta's Jan 2025 – Sep 2026 spend |
| What the `*` at the start of 22 Meta campaign names means | Jess | Reading the Keep and Cut piles |
| Whether the six unconfirmed product and page pairs are the same products | Mentor or Breaking Games | D-14; the LEGENDARY Upgrade Kit's traffic |
| Whether Breaking Games spends on Google Ads | Jess | A cost for "Other Paid (Google Ad Network)" (D-08) |
| Whether Blackbox and Secret Hitler are in scope | Mentor | D-11; the 4.1 product list |
| Whether a reseller or store is behind the 6-copy carts | Mentor | D-09's Rule 1 |

## Next Session: Project 5, Holiday Dashboard

1. Pick the five KPIs (one custom) against [`dashboard-decision-spec.md`](dashboard-decision-spec.md); fill in its TBD thresholds.
2. Build `dashboard_metrics` from the tables and view already in place; the abandonment tile reads from `clean_checkouts`.
3. Apply D-10 (the `game`/`Game` fix) wherever `product_type` appears.
4. Write the key findings, speaker notes and "what I'd need next"; the PRD Recommendation section gets written at the end.
5. Save the dashboard in `dashboard/` and any queries as `sql/05_holiday_dashboard.sql`.

## Watch Out For

- Read abandonment from `clean_checkouts`, never the raw checkout table.
- Quote the 92.3% only beside the 26.4% and its period.
- Count checkouts with `COUNT(DISTINCT name)`, not rows.
- Never add up Meta `results` across result types.
- Start build scripts with `DROP TABLE IF EXISTS` / `DROP VIEW IF EXISTS`, then Write Changes and check after reopening.
- Never edit `data/breaking_games.db`. Work on a copy.
