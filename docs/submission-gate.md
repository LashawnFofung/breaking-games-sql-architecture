# Submission Gate

The go/no-go check before submitting each project. Nothing is submitted until every line has evidence, not just a tick. Silence is not a go.

## Every Project

| Check | Evidence |
|---|---|
| The business question and the decision it informs are written at the top of the SQL file | File and line |
| Every figure names its period, or states its time assumption | Metric and period |
| Every new choice with a real alternative is in [`design-decisions.md`](design-decisions.md) | Decision IDs |
| No rule in [`../CLAUDE.md`](../CLAUDE.md) is broken | Spot-check: checkout counts, shipping rows, Meta `results` |
| Key numbers were re-run and match what's written | Query and result |
| Anything left out is in [`../rejected.md`](../rejected.md) | Entry |
| [`../WALKTHROUGH.md`](../WALKTHROUGH.md) section is filled in | Section |
| [`../PRD.md`](../PRD.md) is rewritten if anything in it changed | Section |
| `data/breaking_games.db` is unchanged, and no other `.db` or `.csv` file is staged in Git | Checksum matches [`../data/README.md`](../data/README.md); GitHub Desktop changes list |

## Project-Specific Checks

| Project | Extra check |
|---|---|
| 1 — Raw data | Row counts match: 116, 277, 1,579, 4,450, 42, 102 |
| 2 — First database | Every `shopify_sales` row links to `dim_product` (D-03); the slug match count is logged (D-14); the "top seller" definition is decided (D-05) |
| 3 — Following the money | Every referrer belongs to a channel (D-08); Meta results compared only within one result type (D-02); spend compared at the channel level only (D-07) |
| 4 — Cart abandonment | The bot rule is written before counting, and how many carts and dollars it removed is logged (D-09); the rate states its period (D-06) |
| 5 — Holiday dashboard | Every tile matches [`dashboard-decision-spec.md`](dashboard-decision-spec.md); the "What this doesn't show" note is on the page |

## Log

| Project | Date | Go / No-go | Notes |
|---|---|---|---|
| 1 | 2026-11-14 | Go | Row counts match; sanity checks Q3 = 116, Q4 = 98,542.56, Q5 = 1,197; queries in `sql/01_exploration.sql`; database checksum unchanged |
| 2 | 2026-12-12 | Go | `dim_product` 116 rows, 116 of 116 sales rows linked, 83 of 116 products matched to a page; leaderboard 25 rows; `fact_product_performance` 116 rows; scripts re-run on a fresh copy and match; database checksum unchanged |
| 3 | 2026-12-12 | Go | `dim_referrer` 470 referrers, 0 unmapped; channel totals = 823,393 pageviews; Paid Social $98,542.56 spend, 0.22% conversion; cut list $24,654.45; database checksum unchanged |
| 4 | 2026-12-22 | Go | Bot rules written in section 4.2 before counting; `clean_checkouts` 1,162 of 1,197 carts (35 removed, $4,241.15); naive 92.3%, adjusted 26.4% for August 2026; sensitivity at > 6 still 26.4%; all four scripts re-run on a fresh copy; database checksum unchanged |
| 5 | 2026-12-25 | Go | `dashboard_metrics` one row (159,612.11 · 6,560 · 98,542.56 · 26.4 · 178.2), `dashboard_leaderboard` 10 rows, `dashboard_channels` 6 rows; every dashboard number traced to these objects; all five scripts re-run on a fresh copy; database checksum unchanged. Final deliverables to be uploaded |
