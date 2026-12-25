# Handover

Where the work stands and what's next. Rewritten at the end of every work session, so the next session (mine, the AI co-pilot's, or the mentor's) starts from here instead of from memory.

**Last updated:** 2026-12-25

## Where It Stands

- **All five projects are complete.** Holiday Game Plan sections 1.1 through 5.5 are written; the dashboard, the six-slide deck and its speaker notes are built.
- **Built** (in my working copy, rebuilt by the scripts in `sql/`, run in order 01 → 05):
  - `dim_product`, `fact_product_performance`, `dim_referrer` (tables), `clean_checkouts` (view)
  - Reporting layer: `dashboard_metrics`, `dashboard_leaderboard` (tables), `dashboard_channels` (view)
- **The five numbers:** $159,612.11 revenue · 6,560 units · $98,542.56 Meta spend · 26.4% real abandonment (Aug 2026) · ★ $178.20 Meta cost per checkout session.
- **Recommendation:** written in [`../PRD.md`](../PRD.md#recommendation) (v1.0).
- **Decisions:** 9 decided (D-03, D-05, D-08, D-09, D-12, D-13, D-14, D-15, D-16), 6 proposed (D-01, D-02, D-04, D-06, D-07, D-10), 1 open (D-11). See [`design-decisions.md`](design-decisions.md).
- The original database is unchanged in [`../data/`](../data/README.md) (D-13).

## Still To Do

1. ~~Upload the final deliverables~~ Done 2026-12-25: the deck is in [`../presentation/`](../presentation/) and the dashboard screenshot in [`../screenshots/`](../screenshots/). The Holiday Game Plan was submitted to the externship and is kept out of the repo.
2. **Final review feedback:** record the mentor's response against the PRD's last success metric.
3. ~~Beyond the Externship~~ Done 2026-12-25: [`../beyond-the-externship/WHITE_PAPER.md`](../beyond-the-externship/WHITE_PAPER.md), plus the case study and strategy roadmap in [`../CASE_STUDY.md`](../CASE_STUDY.md).

## Waiting On

| Item | From | Would change |
|---|---|---|
| What period `shopify_sales` covers | Mentor | Every "this season" revenue claim |
| What period `referrals` covers | Mentor | Comparing channel traffic with Meta's Jan 2025 – Sep 2026 spend |
| What the `*` at the start of 22 Meta campaign names means | Jess | Reading the Keep and Cut piles |
| Whether the six unconfirmed product and page pairs are the same products | Mentor or Breaking Games | D-14; the LEGENDARY Upgrade Kit's traffic |
| Whether Breaking Games spends on Google Ads | Jess | A cost for "Other Paid (Google Ad Network)" (D-08) |
| Whether Blackbox and Secret Hitler are in scope | Mentor | D-11; the 4.1 product list |
| Whether a reseller or store is behind the 6-copy carts | Mentor | D-09's Rule 1 |

## Watch Out For

- Refresh the dashboard by re-running `sql/05_holiday_dashboard.sql`, then copy the numbers and the new "as of" date into `dashboard.html`.
- Read abandonment from `clean_checkouts`; quote the 92.3% only beside the 26.4%.
- The $178.20 is channel-level and counts checkouts started, not sales (D-07).
- Never edit `data/breaking_games.db`. Work on a copy.
