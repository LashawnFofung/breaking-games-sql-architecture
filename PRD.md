# PRD — Breaking Games Q4 Decision Database

**Owner:** Lashawn Fofung · **Version:** 1.0 · **Status:** Final, all five projects complete · **Last rewritten:** 2026-12-25

> This is the one living proposal for the project. When something changes, I rewrite the affected section, add one line to [Version History](#version-history), and log the reasoning in [`docs/design-decisions.md`](docs/design-decisions.md). I don't append updates to the sections themselves.

## Problem

**Goal:** Help Breaking Games commit holiday print quantities and marketing spend with evidence, before the print-run deadline and ahead of Black Friday.

**Why now:** In the externship scenario, Mike must commit print quantities by Nov 1, with Black Friday six weeks later. A wrong call either ties up cash in unsold inventory or sells out during the highest-demand weeks of the year.

**Why it's hard:** The evidence lives in six exports that share no ID and cover different periods. Today, answering "what sells, and what sells it" means stitching spreadsheets together by hand.

## Users and Their Decisions

| User | Decision | How often | What they can't do today |
|---|---|---|---|
| Mike Bradley, Head of E-Commerce | How many units of each title to print for the holiday | Once a season, revisited weekly | Rank products by revenue and know what period the ranking covers |
| Jess Walker, Senior Marketing Ops | Which channels and campaigns get Q4 budget | Weekly | Compare Meta spend with Shopify traffic on a common footing |
| Shari Spiro, founder | Whether the holiday plan is worth the cash it ties up | At plan sign-off | See one page with the recommendation and its risk |

## Non-Goals

Full list with reasons in [`rejected.md`](rejected.md). In short:

- Wholesale and Kickstarter sales. Scope is Shopify direct-to-consumer only.
- Customer-level attribution. No field links a customer or order to a campaign.
- ROI or abandonment rates without a stated period. Every cross-table figure names the time assumption it rests on.
- A demand forecast. There is no dated sales history to build one on.

## Priorities

Candidate questions are scored on **business impact** (does the answer change a print or budget decision?) and **data readiness** (can the data answer it honestly?).

| Rank | Question | Impact | Data readiness | Why it ranks here |
|---|---|---|---|---|
| 1 | Which products drive most revenue? | High: sets print priority | High: `shopify_sales` totals reconcile on every row | ✅ Answered in Project 2: print heavy, print light and don't-print lists in the Holiday Game Plan (section 2.5) |
| 2 | Which traffic sources produce checkouts, not just visits? | High: sets channel budget | Medium: volumes are solid, rates need weighting | ✅ Answered in Project 3: organic search converts at 0.50%, paid social at 0.22% (section 3.1) |
| 3 | How much abandoned-cart value is real demand? | Medium: sizes the cart-recovery opportunity | Medium: needs a bot rule first | ✅ Answered in Project 4: the real rate is 26.4% for August 2026, not 92.3%, and bots are 35 of 1,197 carts (section 4.3) |
| — | Year-over-year holiday trend | High | Low: no dated sales history | Parked. See [`rejected.md`](rejected.md) |

*Scored after Project 1; ranks 1–3 answered in Projects 2–4.*

## Success Metrics

| Metric | Baseline | Target | How I'll check |
|---|---|---|---|
| Time to answer Mike's five Monday questions | About 2 hours a week (Jess, spreadsheets) | Under 1 minute | ✅ Met in Project 1: five queries in `sql/01_exploration.sql` |
| Dashboard tiles that name the decision they inform and an action threshold | 0 | 100% | Partly met in Project 5: all five cards name the decision they inform (Holiday Game Plan 5.1); three have a proposed action threshold, and revenue and units are baselines ([`docs/dashboard-decision-spec.md`](docs/dashboard-decision-spec.md)) |
| Products that join across tables | Sales: 0 of 116 linked. Web pages: 45 of 116 match with the course formula | Sales 100%; pages as high as the data allows | Sales: ✅ 116 of 116 linked by `product_id` (D-03). Pages: 83 of 116 (D-14); six pairs await confirmation. Orders and checkouts: title map deferred until needed (D-03) |
| Metrics with a formula and a stated period | Not yet built | 100% | No blank "Period" cell in [`docs/metric-definitions.md`](docs/metric-definitions.md) |
| A stakeholder can make the decision from the dashboard alone | Untested | Mentor confirms at the final review | Final presentation feedback (pending) |

**30-day check (if this were live):** compare the top-10 print-priority list with actual November sell-through. If more than three of the ten underperform, reopen D-05, the "top seller" definition.

## Proposed Solution

1. **A connected SQLite database** in a star layout. Built so far:
   - `dim_product`: one row per product with a stable `product_id` and a page slug (D-03, D-14), linked to `shopify_sales`
   - `fact_product_performance`: one row per product with sales, traffic, Facebook traffic and checkout sessions (D-15)
   - `dim_referrer`: 470 referrers grouped into eight channels (D-08)
   - `clean_checkouts`: a view that removes 35 bot carts from every abandonment query (D-09)
   - Reporting layer: `dashboard_metrics` and `dashboard_leaderboard` (tables) and `dashboard_channels` (view), the only objects the dashboard reads (D-16)

   Deferred: a title map for orders and checkouts, not needed so far (D-03). The before-and-after diagrams are in [`docs/erd/`](docs/erd/README.md).
2. **Documented queries,** one file per project in `sql/`, each opening with the question it answers and the period it covers. They run against the original database in [`data/`](data/README.md), which is published unchanged so every result can be reproduced (D-13).
3. **An HTML dashboard** ✅ [`dashboard/dashboard.html`](dashboard/dashboard.html): five KPI cards (one custom ★), a top-10 leaderboard, two charts, three findings and three recommendations, labelled with its periods and "as of" date.
4. **A recommendation for leadership** ✅ written below, and presented in the Holiday Game Plan and a six-slide deck.

## Key Assumptions

| Assumption | Evidence | What would break it |
|---|---|---|
| `shopify_sales` is reliable for ranking | Totals reconcile on all 116 rows | Learning it covers an unusual period |
| Revenue is concentrated in a few titles | The top 23 products (20% of the catalog) bring in 79.6% of net sales | A different revenue measure changing the ranking |
| Google drives more checkouts than Facebook | Project 1: about 210K pageviews each; 1,044 vs 408 checkout sessions. Project 3, by channel: organic search converts at 0.50% (1,094 checkouts), paid social (Meta) at 0.22% (553) | The referrals period being unrepresentative |
| Meta traffic is expensive per checkout | Project 3: $98,542.56 of spend ÷ Paid Social traffic = $0.39 per pageview, $178.20 per checkout session started | Organic Facebook posts making up a large share of "facebook" referrals |
| Meta's cheapest purchases still cost more than an average order | Project 3: the best purchase campaign costs $59.84 per purchase; August 2026's average order was $44.11 | Repeat purchases or a higher holiday order value closing the gap |
| Most Meta traffic goes to one product | Project 3: 95,934 of the 226,817 paid-social pageviews that land on a product page (42%) go to the Dwellings of Eldervale 2nd Edition: Standard page | — |
| Abandonment is far lower than it first looked | Project 4: 26.4% for August 2026 (33 clean carts against 92 orders), against a naive 92.3% | August being an unusual month; only one month can be measured |
| The window, not the bots, caused most of the gap | Project 4: matching August 2026 alone gives 29.8%; removing 6 bot carts takes it to 26.4% | A bot pattern the rules don't catch |
| A win-back email has a small audience | Project 4: only 19 shoppers ever started a second cart (40 carts), against 1,122 one-time shoppers | Customers returning under a different email |
| Products can be matched to their web pages | Project 2: 83 of 116 products match a page after cleaning and hand-mapping slugs | One of the six unconfirmed pairs turning out to be the same product (D-14) |
| Meta purchase campaigns cost about $63 per purchase | $51,257 spend ÷ 813 Meta-reported purchases | Meta's purchase count not matching Shopify |
| The revenue ranking doesn't depend on the revenue measure | Ranking by `net_sales` instead of `total_sales` gives the same top 10 in the same order | A product with unusually high tax or discounts near the cutoff |
| A units ranking is not a reorder list | Two free gift-wrap items rank 9th and 10th by units with $0 sales; the Oracle Hex Tile is #2 by units but outside the revenue top 10 | — (this is why the print list uses revenue, D-05) |

## Open Questions

1. What period does `shopify_sales` cover? This blocks any "this season" claim.
2. What period does `referrals` cover?
3. Are Blackbox and Secret Hitler products in scope?
4. What does the `*` at the start of 22 Meta campaign names mean? Those campaigns hold every active campaign and $66,668 (68%) of spend.
5. Are the six unconfirmed product and page pairs the same products (D-14)? The LEGENDARY Upgrade Kit alone is $28,191 of sales.
6. Does Breaking Games spend on Google Ads? `googlesyndication` traffic exists but has no cost data.

*Resolved:* whether the database can be published. Yes: it holds no real customer data (D-13). Whether a blank `referrer` counts as Direct: yes, labelled `direct` in `dim_referrer` (D-08), to revisit if the mentor disagrees.

## Risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| A ranking on an unknown period misleads the print decision | Medium | State the period on every tile; resolve open question 1 |
| Meta `results` summed across result types inflates performance | High if unguarded | Rule in [`CLAUDE.md`](CLAUDE.md); always group by `result_indicator` |
| Bot carts inflate abandoned-cart value | Low now | Every abandonment query reads `clean_checkouts` (D-09); rule written before counting |
| The naive 92.3% gets quoted without its context | Medium | Show it only beside the 26.4% adjusted rate and its period (Jess's "raw and adjusted" rule) |
| A units-based "top seller" list puts free or cheap add-ons in front of Mike | High if unguarded | Rank by revenue; exclude $0 items from unit rankings (D-05) |
| Blank Meta results are read as "never ran" | Medium | 4 blank campaigns spent $22,126; check spend before treating a blank as inactive (D-02) |
| Cost per result is compared across objectives | High if unguarded | Course queries rank traffic and reach next to purchases; label every result by type and compare purchases only with purchases (D-02) |
| A traffic figure of 0 is read as "nobody visited" | Medium | It can mean "page not matched"; traffic never decides a reorder bucket (D-15) |

## Recommendation

**In one sentence:** For Q4, print the Dwellings of Eldervale family together and move the $24,654.45 that went to failed Meta campaigns into high-intent, measurable channels, while testing a base-game-plus-mini bundle to lift the average order.

**The evidence:**
- Dwellings drives 47.6% of revenue ($75,983.80), and six of the top 10 products belong to it (Project 2).
- Meta costs $178.20 per checkout session started, about 4× August's $44.11 average order; organic search converts at 0.50% against paid social's 0.22% (Project 3).
- Five campaigns spent $24,654.45 with no results recorded or more than $100 per purchase; all five are already inactive (Project 3).
- Cart abandonment is 26.4% for August 2026, not 92.3%, so checkout doesn't need an emergency fix (Project 4).
- In August, 3 of the 4 orders with the base game also had a mercenary mini, and those orders averaged $163.57 against $38.68 (Project 5).

**The plan:** keep Advantage Plus MoF Dynamic ($59.84 per purchase, the cheapest); restart Warm Catalog ($12,000); fund a BoardGameGeek community push ($6,000) and a Google Search test on Dwellings and brand terms ($6,654.45), with UTM tags on every new link.

**The trade-off:** leaning into one franchise concentrates risk, and pulling back on Meta may lose awareness the data can't count. The plan keeps the best Meta campaign running and prints the rest of the top 15 lightly rather than cutting it.

**The 30-day check:** compare November sell-through for the top 10 with the print plan (reopen D-05 if more than three underperform); compare cost per checkout for the Google Search and BoardGameGeek tests against Meta's $178.20, now measurable through UTM tags; and track the bundle's average order against $44.11. The bundle evidence rests on 4 orders, so it stays a test until the 30-day numbers are in.

## Version History

Versions stay at 0.x while drafting and reach 1.0 with the final recommendation. A new version means a section changed meaningfully; wording fixes don't count. Each commit that changes this file starts its summary with the version, such as `PRD v0.2: …`.

| Version | Date | What changed | Why |
|---|---|---|---|
| 1.0 | 2026-12-25 | All five projects complete: Recommendation written; dashboard and reporting layer added to Proposed Solution; success metrics updated | Holiday Game Plan sections 5.1–5.5 (D-16) |
| 0.5 | 2026-12-22 | Project 4 complete: priority 3 answered; `clean_checkouts` added to Proposed Solution; three assumptions and one risk added, bot risk lowered | Holiday Game Plan sections 4.1–4.3 (D-09) |
| 0.4 | 2026-12-12 | Realigned to the externship's five projects. Projects 2 and 3 complete: priorities 1 and 2 answered; product-join metric updated; built tables listed in Proposed Solution; four assumptions added and one updated; three open questions added; blank-referrer question resolved; two risks added | Holiday Game Plan sections 2.1–3.3 (D-03, D-05, D-08, D-14, D-15) |
| 0.3 | 2026-11-14 | Project 1 complete: first success metric met; Key Assumptions restated on net sales with two new findings; two risks added | Evidence from the five instant answers and cleaning lab (D-01, D-02, D-05) |
| 0.2 | 2026-11-14 | Original database added to `data/`; publishing question resolved | D-13 |
| 0.1 | 2026-11-10 | First draft after Project 1 profiling | — |
