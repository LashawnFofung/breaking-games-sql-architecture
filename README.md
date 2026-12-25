# Breaking Games — SQL & Database Architecture

SQL and database architecture project for **[Breaking Games](https://breakinggames.com)**, completed through the **Extern, Inc.** SQL & Database Architecture Externship (8 weeks, starting November 2026).

> **Start here:** [`PRD.md`](PRD.md) is the one living proposal for this project. Every other document supports a decision in it.

## About Breaking Games

Breaking Games is an indie tabletop game publisher in Netcong, New Jersey, and the publishing arm of Ad Magic, Inc. It sells everything from $10 party games like POOP to $100 strategy boxes like Dwellings of Eldervale. Ad Magic also manufactures and fulfills games for other publishers, including Cards Against Humanity.

## The Problem

Breaking Games' direct-to-consumer (Shopify) business runs on six disconnected data exports stitched together in a spreadsheet. None of the files share an ID, so basic questions take hours to answer by hand:

- Which of 100+ products actually make money, and what should be restocked before the holiday print-run deadline?
- Is the Meta (Facebook/Instagram) ad spend paying off, and where should the budget go next?
- How many abandoned carts are real shoppers, and how many are bots?

This project turns those exports into a connected, analytics-ready database and a recommendation the team can act on.

## Who This Is For

| Reader | Decision they make | What they need from this project |
|---|---|---|
| Mike Bradley, Head of E-Commerce | How many units of each title to print for the holiday | A product ranking with the time period it covers stated plainly |
| Jess Walker, Senior Marketing Ops | Which channels get the Q4 marketing budget | Channel results compared on a common footing |
| Shari Spiro, founder | Whether the holiday plan is worth the cash it ties up | One page: the recommendation, the evidence, and the risk |
| Reviewers and hiring managers | Whether the analysis can be trusted | Every number traceable to a rule, and every rule to a decision |

## How I Work

Claude drafts and cross-checks the SQL. I decide what question to answer, what the data can honestly support, and what to leave out. This repo records those decisions, not only the queries.

- **One living proposal.** [`PRD.md`](PRD.md) is rewritten when something changes, never appended to. Git keeps the history.
- **Every judgment call is logged.** [`docs/design-decisions.md`](docs/design-decisions.md) records the options, my pick, the trade-off, and what would make me reopen it.
- **What I chose not to do is written down too.** [`rejected.md`](rejected.md) lists each cut and why.
- **Numbers keep their receipts.** Each figure points to the query, table, and date that produced it.
- **The AI co-pilot follows written rules.** [`CLAUDE.md`](CLAUDE.md) holds the data traps found so far, so they aren't relearned every session.
- **Nothing is submitted without a check.** [`docs/submission-gate.md`](docs/submission-gate.md) is the go/no-go list for each project.

## Data Sources

> **No real customer data was used.** The dataset was provided by the externship with every customer anonymized: names and emails are placeholders such as "Customer 001" and `customer_001@example.com`, and nothing in it identifies a real Breaking Games customer. All findings, the dashboard and the presentation use aggregate figures only.

All data comes from Shopify and Meta Ads Manager. Wholesale and Kickstarter sales are out of scope.

The original database is included, unchanged, in [`data/`](data/README.md), with a checksum and a privacy note, so every query can be re-run from the same starting point (D-13).

| Table | Source | Rows | What it holds | Date range |
|---|---|---:|---|---|
| `shopify_sales` | Shopify | 116 | Revenue, units, discounts, and returns per product | Summary |
| `shopify_orders` | Shopify | 277 | One row per order line item, plus shipping rows | Aug 2026 |
| `shopify_checkouts` | Shopify | 1,579 | Checkouts, including abandoned carts | Oct 2016 – Oct 2026 |
| `referrals` | Shopify Analytics | 4,450 | Traffic source, landing page, and conversion metrics | — |
| `meta_campaigns` | Meta Ads Manager | 42 | Campaign-level ad performance and spend | Jan 2025 – Sep 2026 |
| `meta_ad_sets` | Meta Ads Manager | 102 | Ad-set-level performance (campaigns contain ad sets) | Jan 2025 – Sep 2026 |

Column-by-column definitions are in [`docs/data-dictionary.md`](docs/data-dictionary.md), and what each table can and can't be trusted for is in [`docs/data-quality-report.md`](docs/data-quality-report.md).

### Known data quirks

- **No shared keys.** Tables can only be linked by product title (which has variants and typos) or by cleaned-up traffic source.
- **Inconsistent values,** such as `Game` vs `game` in `shopify_sales.product_type`.
- **NULL vs zero.** Blank results in the Meta tables mean "not recorded," not zero, which changes averages.
- **Pipe-delimited product names,** such as `Expancity | Family Strategy City Building Game | 2-4 Players`.
- **Mismatched date windows** across files.
- **Bot-like checkouts** that inflate abandoned-cart counts.
- **Shipping rows in orders.** Each order has a separate shipping line with a blank product title.
- **Multi-line checkouts.** Only the first row of a checkout carries its totals, so checkouts are counted with `COUNT(DISTINCT name)`, not `COUNT(*)` (1,197 checkouts across 1,579 rows).
- **Meta "results" mean different things.** Purchases for some campaigns, landing page views or reach for others, so they are only compared within the same result type.
- **No dates in `shopify_sales` or `referrals`.** They can rank products and sources, but not say when sales or visits happened.

## Project Roadmap

The externship has five projects. Each one adds a section to the **Holiday Game Plan**, the running document presented to the Breaking Games team at the end, alongside the HTML dashboard and a short deck.

| # | Project | Holiday Game Plan sections | Key judgment call | Status |
|---|---|---|---|---|
| 1 | Getting into Breaking Games' raw data | 1.1 Five instant answers | Which quirks to fix, which to flag, and which to ask the mentor about | ✅ Complete |
| 2 | Designing your first database | 2.1 Schema · 2.2 dim_product design · 2.3 Connect the journey · 2.4 Top 25 leaderboard · 2.5 Reorder recommendation | How to key products when no IDs are shared, and whether "top seller" means revenue or units | ✅ Complete |
| 3 | Following the money | 3.1 Channel breakdown · 3.2 Meta campaign ROI · 3.3 Q4 ad allocation | How to sort 470 referrers into channels, and how far ROI can be claimed without attribution | ✅ Complete |
| 4 | Cart abandonment | 4.1 Where carts get abandoned · 4.2 Bot rules · 4.3 Naive vs adjusted abandonment rate | Where to draw the bot line, written before counting, and what period the rate covers | ✅ Complete |
| 5 | Holiday dashboard | 5.1 Five KPIs · 5.2 Key findings · 5.3 Dashboard · 5.4 Speaker notes · 5.5 What I'd need next | Which few tiles earn a place, each tied to a decision | ✅ Complete |

> **A note on Projects 3 and 4:** the data has no customer or order link to a campaign, and the sales, orders, and ad tables cover different periods. Spend-to-traffic figures, ROI, and the abandonment rate are built at the channel level, with the time assumption stated next to every figure. See [`rejected.md`](rejected.md) and decisions D-06 and D-07.

## Findings

| Project | Finding | Evidence |
|---|---|---|
| 1 | The top 20% of products bring in 79.6% of net sales | [`sql/01_exploration.sql`](sql/01_exploration.sql) |
| 2 | The course's slug formula matched only 45 of 116 products to their web pages; after cleaning and hand-mapping, 83 match | D-14; [`sql/02_designing_your_first_database.sql`](sql/02_designing_your_first_database.sql) Part B |
| 2 | The top 10 products drive 62.7% of revenue, and six of them are Dwellings of Eldervale products, so the base game and its add-ons should be printed together | Part G; [`WALKTHROUGH.md`](WALKTHROUGH.md) |
| 3 | Organic search converts traffic to checkouts at 0.50%, more than twice paid social's 0.22% | [`sql/03_following_the_money.sql`](sql/03_following_the_money.sql) Part B |
| 3 | Meta spend works out to $0.39 per pageview and $178.20 per checkout session; four campaigns spent $22,126.16 with no result recorded | Parts B and C |
| 3 | Even the cheapest purchase campaign ($59.84 per purchase) costs more than August's average order ($44.11) | Parts C and D |
| 4 | The 92.3% abandonment rate was a counting problem: comparing August 2026 on both sides and removing bots gives 26.4% | D-09; [`sql/04_cart_abandonment.sql`](sql/04_cart_abandonment.sql) Part D |
| 4 | Matching the time window does most of the work (92.3% → 29.8%); removing bot carts takes it to 26.4%, and the result holds when the bot threshold changes | Part D |
| 4 | One email opened six identical carts in 63 seconds at 5:27 AM; 29 more carts hold 6 to 12 copies of one item. The two rules remove 35 of 1,197 carts ($4,241.15) | Part C |
| 4 | Only 19 shoppers ever came back for a second cart, so a win-back email campaign has a small pool to target | Part C, segments |
| 5 | The dashboard's five numbers: $159,612.11 revenue · 6,560 units · $98,542.56 Meta spend · 26.4% real abandonment · ★ $178.20 Meta cost per checkout session | D-16; [`sql/05_holiday_dashboard.sql`](sql/05_holiday_dashboard.sql); [`dashboard/dashboard.html`](dashboard/dashboard.html) |
| 5 | Dwellings drives 47.6% of revenue, and 3 of the 4 August orders with the base game also bought a mercenary mini, so a base-game-plus-mini bundle is the first test to run | Part D |

## Recommendation

For Q4, print the Dwellings of Eldervale family together and move the $24,654.45 that went to failed Meta campaigns into high-intent, measurable channels (a BoardGameGeek push, a tagged Google Search test and the Warm Catalog restart), while testing a base-game-plus-mini bundle to lift the $44.11 average order. The evidence, trade-off and 30-day check are in [`PRD.md`](PRD.md#recommendation); the one-page view is [`dashboard/dashboard.html`](dashboard/dashboard.html).

![Dashboard charts: revenue distribution (top 5 products 48.8%) and traffic by channel](screenshots/dashboard-charts.png)

## Final Deliverables

| Deliverable | Where |
|---|---|
| Holiday dashboard | [`dashboard/dashboard.html`](dashboard/dashboard.html): download it and open it in a browser (the charts load from a CDN, so it needs an internet connection) |
| Case study with strategy roadmap | [`CASE_STUDY.md`](CASE_STUDY.md) |
| SQLite vs MongoDB white paper | [`beyond-the-externship/WHITE_PAPER.md`](beyond-the-externship/WHITE_PAPER.md) |
| Final presentation (6 slides, with speaker notes) | [`presentation/Lashawn-Fofung-BG-SQL-Final-Presentation.pptx`](presentation/Lashawn-Fofung-BG-SQL-Final-Presentation.pptx) |
| Dashboard screenshot | [`screenshots/dashboard-charts.png`](screenshots/dashboard-charts.png) |
| The Holiday Game Plan | Submitted to the externship; not published here |

None of these deliverables contain customer data: they show totals, rates and product-level figures only.

## Product Judgment Artifacts

Alongside the database, each project produces a short written record of the decisions behind it.

| Artifact | What it answers | When it's written |
|---|---|---|
| [`PRD.md`](PRD.md) | What are we trying to achieve, for whom, and how will we know it worked? | Project 1; rewritten as things change |
| [`CASE_STUDY.md`](CASE_STUDY.md) | What did the analysis change, how was it run, and what comes next (strategy roadmap)? | After Project 5 |
| [`docs/design-decisions.md`](docs/design-decisions.md) | What were the options, what did I pick, and what did it cost? | As each decision comes up |
| [`rejected.md`](rejected.md) | What am I deliberately not solving, and why? | Running |
| [`docs/data-quality-report.md`](docs/data-quality-report.md) | What shouldn't the business trust yet? | Project 1 |
| [`docs/metric-definitions.md`](docs/metric-definitions.md) | How is each number calculated, over what period? | Before each query |
| [`docs/dashboard-decision-spec.md`](docs/dashboard-decision-spec.md) | What decision does each dashboard tile inform? | Before Project 5 |
| [`docs/submission-gate.md`](docs/submission-gate.md) | Is this project ready to submit? | End of each project |
| [`docs/handover.md`](docs/handover.md) | Where does the work stand, and what's next? | End of each work session |
| [`docs/retro.md`](docs/retro.md) | What did I learn, and what rule does it add? | End of each project |
| [`WALKTHROUGH.md`](WALKTHROUGH.md) | What happened in each project, and what changed my mind? | End of each project |

## Tech Stack

- **Database:** SQLite
- **Database tool:** [DB Browser for SQLite](https://sqlitebrowser.org)
- **AI co-pilot:** Claude, for drafting and cross-checking SQL
- **Dashboard:** HTML
- **Version control:** Git & GitHub

## Repository Structure

```
breaking-games-sql-architecture/
├── docs/
│   ├── erd/                        # Entity-relationship diagrams: before and after
│   ├── data-dictionary.md          # Table and column definitions
│   ├── design-decisions.md         # Keys, cleaning, and modeling rationale (decision log)
│   ├── data-quality-report.md      # What's wrong in each table and what not to trust yet
│   ├── metric-definitions.md       # Each metric's formula, period, owner, and caveat
│   ├── dashboard-decision-spec.md  # Each dashboard tile: question, decision, threshold
│   ├── submission-gate.md          # Go/no-go checklist before submitting each project
│   ├── handover.md                 # Where the work stands and what's next
│   └── retro.md                    # Lessons learned per project
├── sql/
│   ├── 01_exploration.sql                   # Project 1: first queries and row checks
│   ├── 02_designing_your_first_database.sql # Project 2: dim_product, slugs, journey, leaderboard, summary table, reorder
│   ├── 03_following_the_money.sql           # Project 3: dim_referrer, channel breakdown, campaign ROI, Q4 money math
│   ├── 04_cart_abandonment.sql              # Project 4: product, time and geography patterns, bot rules, clean_checkouts view, real rate
│   └── 05_holiday_dashboard.sql             # Project 5: dashboard_metrics, dashboard_leaderboard, dashboard_channels
├── data/
│   ├── breaking_games.db           # Original database, unchanged (D-13)
│   └── README.md                   # Checksum, contents, and privacy note
├── dashboard/
│   └── dashboard.html              # Project 5: the Holiday Game Plan dashboard
├── beyond-the-externship/
│   ├── WHITE_PAPER.md              # SQLite vs MongoDB: a hybrid architecture
│   └── compare.py                  # Same questions in SQL and MongoDB, results checked
├── presentation/
│   └── Lashawn-Fofung-BG-SQL-Final-Presentation.pptx  # Final 6-slide deck with speaker notes
├── screenshots/
│   └── dashboard-charts.png        # Dashboard charts screenshot
├── CASE_STUDY.md                   # Product case study and strategy roadmap
├── PRD.md                          # The living project proposal
├── WALKTHROUGH.md                  # Project-by-project story
├── rejected.md                     # Out of scope, with reasons
├── CLAUDE.md                       # Rules for the AI co-pilot
├── AGENTS.md                       # Points other AI tools to the same rules
└── README.md
```

## Getting Started

1. Install [DB Browser for SQLite](https://sqlitebrowser.org).
2. Clone this repository:
   ```bash
   git clone https://github.com/LashawnFofung/breaking-games-sql-architecture.git
   ```
3. Make a working copy of `data/breaking_games.db` (for example, `breaking_games_work.db`) and open the copy in DB Browser. The original stays unchanged; see [`data/README.md`](data/README.md).
4. Verify the row counts:
   ```sql
   SELECT COUNT(*) FROM shopify_sales;      -- 116
   SELECT COUNT(*) FROM shopify_orders;     -- 277
   SELECT COUNT(*) FROM shopify_checkouts;  -- 1579
   SELECT COUNT(*) FROM referrals;          -- 4450
   SELECT COUNT(*) FROM meta_campaigns;     -- 42
   SELECT COUNT(*) FROM meta_ad_sets;       -- 102
   ```
5. Run the scripts in `sql/` in order, on the working copy. Project 2's script adds `dim_product`, a `product_id` column on `shopify_sales` and `fact_product_performance`; Project 3's adds `dim_referrer`; Project 4's adds the `clean_checkouts` view; Project 5's adds the three `dashboard_*` objects. In DB Browser, click **Write Changes** after each script, or the new tables are lost when you close it.

## Progress

- [x] Project 1: Getting into Breaking Games' raw data
- [x] Project 2: Designing your first database
- [x] Project 3: Following the money
- [x] Project 4: Cart abandonment
- [x] Project 5: Holiday dashboard
- [x] Final presentation: Holiday Game Plan (submitted, not published here), dashboard and deck
- [x] Beyond the Externship: SQLite vs MongoDB architecture comparison
- [x] Case study with strategy roadmap

## Beyond the Externship

A white paper comparing the relational design built here with a document model in MongoDB: how the same order and marketing data would be shaped, queried, and scaled, and when each fits. It recommends a hybrid (raw API data lands in MongoDB, analysis stays relational) and includes code that answers the same questions in SQL and MongoDB with matching results. See [`beyond-the-externship/WHITE_PAPER.md`](beyond-the-externship/WHITE_PAPER.md).

## Author

**Lashawn Fofung** — SQL & Database Architecture Extern, Extern, Inc.
[LinkedIn](#) · [GitHub](https://github.com/LashawnFofung)

## Acknowledgments

Thanks to **Breaking Games** and **Extern, Inc.** for the opportunity to work on this project. Jess Walker and Mike Bradley are fictional characters from the externship scenario.

The documentation approach (one living proposal, a decision log with reopen triggers, a rejected list, and a submission gate) is adapted from Paweł Huryn's [product-engineering](https://github.com/phuryn/product-engineering) collection.

---

*Completed for educational purposes as part of an externship. No real customer data was used: the dataset is anonymized and does not identify real Breaking Games customers.*
