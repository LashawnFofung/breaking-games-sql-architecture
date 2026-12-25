# Walkthrough

Project by project: what I had, what I asked first, what I decided, and what changed my mind. Each section is filled in as the project finishes. Project numbers follow the externship's five projects; each one adds a section to the Holiday Game Plan.

## Project 1 — Getting Into Breaking Games' Raw Data

**Status:** Complete (submitted 2026-11-14)

**Had:** six exports loaded into `breaking_games.db`.

**Asked first:** "What decision will this data drive?" The answer framed everything after it: print quantities and Q4 marketing spend before Black Friday.

**Did:** profiled every table and column with Claude; wrote [`docs/data-dictionary.md`](docs/data-dictionary.md) and [`docs/data-quality-report.md`](docs/data-quality-report.md); built Mike's top-10 reorder list; found and previewed the `game`/`Game` fix; tested blank vs zero in Meta results; answered Mike's five Monday questions. All queries are in [`sql/01_exploration.sql`](sql/01_exploration.sql).

**Decided:** D-12 (counting checkouts) and D-13 (publishing the database). **Proposed, awaiting the mentor:** D-01, D-02, D-04, D-06, D-07 and D-10 (see [`docs/design-decisions.md`](docs/design-decisions.md)).

**What surprised me:** no two tables share an ID, and only August 2026 overlaps across orders, checkouts, and Meta. That shaped how ROI and the abandonment rate can be reported before I wrote a single analysis query ([`rejected.md`](rejected.md)).

**Early signals:** the top 20% of products bring in 79.6% of net sales. Google and Facebook send similar traffic (about 210K pageviews each), but Google drives about 2.5 times as many checkout sessions. Two free gift-wrap items made the top 10 by units, which is why the reorder list ranks by revenue.

**Five instant answers:** 116 products; $98,542.56 in Meta spend (only 16 of 42 campaigns spent anything); 1,197 checkout sessions, not 1,579 rows. Mike's Monday questions now take seconds instead of about two hours.

## Project 2 — Designing Your First Database

**Status:** Complete (2026-12-12) · Holiday Game Plan sections 2.1–2.5

**Had:** six unlinked tables and Mike's question: which games to reprint for the holidays, and how many.

**Asked first:** How do six unlinked tables become one model without inventing links? Then: does "top seller" mean revenue or units? (D-05)

**Did:** built `dim_product` (116 products, a synthetic `product_id`) and linked `shopify_sales` to it with a foreign key; connected sales to web traffic through page slugs; ran the three "connect the journey" queries; ranked the top 25 products; stored a `fact_product_performance` summary table; wrote the reorder recommendation. All of it is in [`sql/02_designing_your_first_database.sql`](sql/02_designing_your_first_database.sql).

**Decided:** D-03 (product key), D-05 ("top seller" means revenue, units shown beside it), D-14 (slug matching) and D-15 (summary table design). See [`docs/design-decisions.md`](docs/design-decisions.md).

**What changed my mind:** the course's slug formula matched only 45 of 116 products to their web pages, so 9 of the top 10 sellers looked like products nobody visited. I cleaned the formula and hand-mapped 15 titles until 83 matched. Six more pairs look like the same product under a different name; I logged them as research instead of guessing (D-14).

**Finding:** the top 10 products drive 62.7% of revenue ($100,050.99 of $159,612.11), and six of them are Dwellings of Eldervale products. Mike should print the base game and its add-ons together, print ranks 11–15 lightly, and skip the three weakest Play2Read titles.

**Check:** 116 of 116 sales rows linked; 83 of 116 products matched to a page; the leaderboard is identical whether it ranks on `total_sales` or `net_sales`.

## Project 3 — Following the Money

**Status:** Complete (2026-12-12) · Holiday Game Plan sections 3.1–3.3

**Had:** 470 referrer values, Meta spend for 42 campaigns, and no link between an ad and a purchase.

**Asked first:** Which channel groupings would change a Q4 budget decision? And how far can ROI be claimed when no visit links to a sale? (D-07)

**Did:** built `dim_referrer`, a channel taxonomy that sorts every referrer into eight channels; compared traffic, checkout conversion and Meta cost by channel; traced where Facebook traffic lands; ranked Meta campaigns with the course's efficiency and cut queries; wrote the Q4 ad allocation plan. All of it is in [`sql/03_following_the_money.sql`](sql/03_following_the_money.sql).

**Decided:** D-08 (eight-channel taxonomy, blank referrer = Direct). Applied D-02 (compare results only within one result type) and D-07 (channel-level attribution).

**What changed my mind:** the course's "most efficient campaign" query put traffic and reach campaigns on top, at $0.18 per landing-page view. Those aren't purchases, so I labelled each result by type and chose the Keep pile from purchase campaigns only. Even the best one costs $59.84 per purchase, more than August's $44.11 average order.

**Finding:** organic search converts traffic to checkouts at 0.50%, more than twice paid social's 0.22%, and Meta spend works out to $178.20 per checkout session started. Five campaigns that recorded no results or cost over $100 per purchase spent $24,654.45; the Q4 plan moves that money to restarting the Warm Catalog campaign ($12,000), a BoardGameGeek test ($6,000) and a Google Search test with UTM tags ($6,654.45), with no new budget.

**Check:** 470 referrers, 0 unmapped; the catch-all "Other" channel holds 0.3% of pageviews; channel totals add up to all 823,393 pageviews.

## Project 4 — Cart Abandonment

**Status:** Complete (2026-12-22) · Holiday Game Plan sections 4.1–4.3

**Had:** Mike's alarm that over 90% of people who start checkout never buy, two days before he shows Shari.

**Asked first:** Is the number measuring what he thinks it is? The checkout file holds only unfinished carts from October 2016 onward; completed orders cover August 2026 only. Then: where is the line between a bulk buyer and a bot? I wrote my hypotheses and rules before counting anything.

**Did:** profiled where carts are abandoned (products, hour, weekday, cart size, discounts, geography); wrote the bot rules; built `clean_checkouts`, a view that removes bot carts from every later query; sorted shoppers into Real, Repeat real and Risky; recalculated the rate for the one month both files share. All of it is in [`sql/04_cart_abandonment.sql`](sql/04_cart_abandonment.sql).

**Decided:** D-09 (bot rule): more than 5 of one item in any line, or more than 5 carts from one email. It removes 35 of 1,197 carts ($4,241.15). See [`docs/design-decisions.md`](docs/design-decisions.md).

**What changed my mind:** my own Step 1 quantity threshold (10 or more) caught only 2 carts and would have missed 25 carts stuck at exactly 6 copies, which looks like a script with a limit. My Step 1 burst rule (3 carts in 10 minutes) caught exactly the same 6 carts as the course's rule, which confirmed it.

**Finding:** naive abandonment rate = 92.3% (all carts since 2016 against one month of orders); adjusted rate = 26.4%, period = August 2026, 33 clean carts against 92 orders. Matching the window does most of the work (92.3% → 29.8%); removing the 6 August bot carts takes it to 26.4%. Only 19 shoppers ever came back for a second cart, so a win-back campaign has a small pool.

**Check:** the adjusted rate stays 26.4% when Rule 1 moves from > 5 to > 6, and when my Step 1 rules replace the course's.

## Project 5 — Holiday Dashboard

**Status:** Complete (2026-12-25) · Holiday Game Plan sections 5.1–5.5

**Had:** four projects of findings, and a founder who will give the page 90 seconds.

**Asked first:** Which few numbers would change what Shari and Mike do next? Everything else stays in the Holiday Game Plan.

**Did:** chose five KPIs, including one of my own; built the reporting layer (`dashboard_metrics`, `dashboard_leaderboard`, `dashboard_channels`); filled in the dashboard template; wrote five findings and three recommendations; built a six-slide deck with speaker notes. The SQL is in [`sql/05_holiday_dashboard.sql`](sql/05_holiday_dashboard.sql) and the page is [`dashboard/dashboard.html`](dashboard/dashboard.html).

**Decided:** D-16 (reporting layer: two tables and a view, and the ★ KPI). See [`docs/design-decisions.md`](docs/design-decisions.md).

**What changed my mind:** my first draft of the findings called the best Meta campaign "profitable", but at $59.84 per purchase it costs more than the $44.11 average order; and it said Breaking Games had "virtually no repeat customers" when the data only shows repeat carts. Checking each sentence against the database made them claims I can defend.

**The five numbers:** $159,612.11 revenue · 6,560 units · $98,542.56 Meta spend · 26.4% real abandonment · ★ $178.20 Meta cost per checkout session.

**Recommendation:** print the Dwellings family together, move the $24,654.45 from failed Meta campaigns into a BoardGameGeek push, a tracked Google Search test and the Warm Catalog restart, and test a base-game-plus-mini bundle. The full version, with its trade-off and 30-day check, is in [`PRD.md`](PRD.md).
