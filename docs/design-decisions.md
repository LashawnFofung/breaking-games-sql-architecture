# Design Decisions

Keys, cleaning, and modeling rationale for the Breaking Games database. Each entry records the options, my pick, the trade-off, and the trigger that would make me reopen it.

**Status key:** Open (not yet decided) · Proposed (my pick, awaiting mentor input) · Decided · Reopened

## Decisions at a Glance

Project numbers follow the externship's five projects: 1 Raw data · 2 Designing your first database · 3 Following the money · 4 Cart abandonment · 5 Holiday dashboard.

| ID | Decision | Project | Status | Date |
|---|---|---|---|---|
| D-01 | Revenue measure | 1, 2 | Proposed | 2026-11-10 |
| D-02 | Meta `results`: blank vs zero, and mixed result types | 3 | Proposed | 2026-11-10 |
| D-03 | Product key | 2 | Decided | 2026-12-12 |
| D-04 | Shipping rows in orders | 1, 4 | Proposed | 2026-11-10 |
| D-05 | "Top seller" definition | 2 | Decided | 2026-12-12 |
| D-06 | Time period for every claim | All | Proposed | 2026-11-10 |
| D-07 | Attribution level | 3 | Proposed | 2026-11-10 |
| D-08 | Referrer-to-channel mapping | 3 | Decided | 2026-12-12 |
| D-09 | Bot rule and `clean_checkouts` | 4 | Decided | 2026-12-22 |
| D-10 | Blank and lowercase categories | 1, 2 | Proposed | 2026-11-10 |
| D-11 | Third-party vendors in checkouts | 4 | Open | 2026-11-10 |
| D-12 | Counting checkouts | 1, 4 | Decided | 2026-11-10 |
| D-13 | Publishing the original database | All | Decided | 2026-11-11 |
| D-14 | Matching products to web pages (slugs) | 2, 3 | Decided | 2026-12-12 |
| D-15 | Summary table design (`fact_product_performance`) | 2 | Decided | 2026-12-12 |
| D-16 | Dashboard reporting layer and the ★ KPI | 5 | Decided | 2026-12-23 |

---

### D-01 · Revenue Measure

- **Context:** `shopify_sales` has `net_sales` ($150,883, excludes tax) and `total_sales` ($159,612, includes tax).
- **Options:** (a) `total_sales` (b) `net_sales`
- **Pick:** (b) `net_sales`
- **Trade-off:** A lower headline number, but tax isn't money the business keeps. Option (a) would overstate revenue by about $8,700.
- **Reversible?** Yes, one column swap.
- **Reopen if:** Breaking Games' own reporting uses gross or total sales.
- **Check (Project 1):** ranking by `net_sales` gives the same top 10 in the same order as `total_sales`, so the choice doesn't change Mike's reorder list.
- **Check (Project 2):** the course's leaderboard and reorder queries use `total_sales`. Ranking by `net_sales` gives the same top 25 in the same order, so the Holiday Game Plan's figures use `total_sales` to match the template.

### D-02 · Meta `results`: Blank vs Zero, and Mixed Result Types

- **Context:** `results` counts different things per campaign: purchases, landing page views, or reach. 28 campaigns have no result recorded; 24 of them spent nothing, but 4 spent $22,126, so a blank doesn't always mean the campaign never ran. Treating blanks as zero moves the average from about 107K to about 36K.
- **Options:** (a) treat blanks as zero (b) treat blanks as "not recorded," leave them out of averages, and only compare campaigns with the same `result_indicator`
- **Pick:** (b)
- **Trade-off:** Fewer campaigns in each comparison, but every comparison is like for like.
- **Reversible?** Yes.
- **Reopen if:** Meta documentation or the mentor confirms blank means zero.
- **Check (Project 1):** confirmed in the cleaning lab. `AVG(results)` = 106,991 and `AVG(COALESCE(results, 0))` = 35,664, and both mix reach (1.4M from 3 campaigns) with 813 purchases, so neither is a usable metric.
- **Applied (Project 3):** the course's "most efficient" query ranks every objective together, so its top five are traffic and reach campaigns ($0.18 per landing-page view up to $3.05 per 1,000 reached). The Holiday Game Plan labels each result by type, and the Keep pile is chosen from purchase campaigns only: Advantage Plus MoF Dynamic ($59.84, 658 purchases) and Warm Catalog ($61.52, 106 purchases).

### D-03 · Product Key

- **Context:** Product titles differ across exports. Orders match `shopify_sales` on 50 of 51 titles; checkouts on only 91 of 176. Seventeen titles use the pipe-delimited format.
- **Options:** (a) join on raw titles (b) a stable `product_id` in a product table, plus a mapping table that ties every title variant to it
- **Pick:** (b), built in two steps. Project 2 built `dim_product` (116 products, a synthetic `product_id`, `product_title`, `product_slug`, and a planned `category`) and linked `shopify_sales` through a `product_id` foreign key. The title-mapping table for orders and checkouts is deferred to Project 4, the first project that needs checkout products.
- **Trade-off:** More setup, but every join on the sales side now uses an integer key instead of a fragile title, and product facts live in one place.
- **Reversible?** Yes, both tables can be rebuilt from [`../sql/02_designing_your_first_database.sql`](../sql/02_designing_your_first_database.sql).
- **Reopen if:** a reliable SKU turns up in every table. Only `shopify_checkouts` has one (`lineitem_sku`, 130 SKUs, 38 of which already group 2–4 name variants), which may help build the checkout title map.
- **Check (Project 2):** 116 of 116 `shopify_sales` rows linked, 0 NULLs. Still open: order lines (50 of 51 titles match) and checkout lines (91 of 176 names match) once the title map exists.
- **Lesson:** running the `INSERT` twice produced 232 rows. Build scripts now start with `DROP TABLE IF EXISTS` so they're safe to re-run (`CLAUDE.md`).

### D-04 · Shipping Rows in Orders

- **Context:** Each of the 92 August orders has one shipping row (`sale_id` ending in `-S`, blank product title).
- **Options:** (a) keep everywhere (b) delete (c) leave out of product metrics, keep in order totals
- **Pick:** (c)
- **Trade-off:** Two filters to remember, but both product counts and order totals stay correct.
- **Reopen if:** a question needs shipping as its own revenue line.

### D-05 · "Top Seller" Definition

- **Context:** Cheap add-ons rank high on units but low on revenue. Project 1 evidence: two free gift-wrap items (Holiday Insert 2025 Gift Tag, Holiday Bow 2025) rank 9th and 10th by units with $0 sales, and the Oracle Hex Tile is #2 by units but outside the revenue top 10.
- **Options:** (a) units (b) net revenue (c) show both, rank on revenue
- **Pick:** (c). Rank on revenue, show units and revenue per unit beside it, and leave $0 items out of the ranking. Print quantity is about units, but print priority is about money.
- **Trade-off:** Cheap, high-volume add-ons rank lower than their unit counts suggest, so the reorder write-up calls them out by name.
- **Reversible?** Yes, one `ORDER BY` change.
- **Reopen if:** the 30-day check in [`../PRD.md`](../PRD.md) fails (more than three of the top 10 underperform in November sell-through).
- **Applied (Project 2):** the leaderboard ranks 113 selling products by revenue, and the reorder recommendation follows it: print heavy = ranks 1–10 (62.7% of revenue), print light = ranks 11–15, don't print = the three weakest games (Play2Read titles at 2–3 units each). The units view still matters: the Dwellings add-ons sell 296–396 units at $7–$20 each, more units than the base game, which is why the plan prints the Dwellings family together.

### D-06 · Time Period for Every Claim

- **Context:** `shopify_sales` and `referrals` have no dates; `shopify_orders` covers August 2026 only; Meta reports one total for Jan 2025 – Sep 2026; checkouts span Oct 2016 – Oct 2026 unevenly.
- **Pick:** every metric names its period. A figure that combines tables (ROI, abandonment rate) states the time assumption it rests on, right next to the number.
- **Trade-off:** Some figures carry visible caveats, but none of them claims more than the data shows.
- **Reopen if:** the mentor confirms the period for `shopify_sales` or `referrals`.

### D-07 · Attribution Level

- **Context:** No field links a customer or order to a campaign.
- **Options:** (a) customer-level attribution (b) channel-level only
- **Pick:** (b). The "ad click to purchase" path is built at the channel level: Meta spend → Meta-referred traffic → checkouts.
- **Trade-off:** Less precise, but (a) would mean inventing links the data doesn't have.
- **Reopen if:** order-level UTM or campaign data becomes available.
- **Applied (Project 3):** Meta's $98,542.56 is divided by Paid Social (Meta) traffic: $0.39 per pageview and $178.20 per checkout session started. Both are reported as directional, not as cost per customer, because checkouts aren't completed sales and no visit links to a purchase. The Q4 plan asks for UTM tags on every new link so this can be reopened.

### D-08 · Referrer-to-Channel Mapping

- **Context:** 470 distinct referrers, counting blank as `direct`. facebook, instagram, meta and internalfb are all Meta; google (organic) and googlesyndication (paid display) mean different things; spam referrers such as trafficheap bring zero checkouts; 2,167 rows have a blank (NULL) referrer, 39.8% of all pageviews. The top 50 referrers carry 99.7% of pageviews.
- **Options:** (a) the Google Analytics default channel groups (b) the six channels in the Holiday Game Plan template (c) a custom taxonomy built around the Q4 budget decisions
- **Pick:** (c), eight channels in `dim_referrer` (`referrer`, `channel`, `channel_type`):

  | Channel | Type | Includes |
  |---|---|---|
  | Direct | Owned | blank referrer, labelled `direct` |
  | Paid Social (Meta) | Paid | facebook, instagram, meta, internalfb |
  | Organic Search | Organic | google, bing, duckduckgo, brave, yahoo!, yandex, ecosia, qwant, chatgpt, perplexity, baidu, naver, startpage, seznam, ask, aol |
  | Community & Creators | Organic | boardgamegeek, youtube, reddit, gencon, boardgamearena, kickstarter, twitter, and other community and creator sites |
  | Owned (Email + Game Sites) | Owned | gmail, klaviyo, office, outlook.com, any referrer containing `mail`, and Breaking Games' own game sites |
  | Other Paid (Google Ad Network) | Paid | googlesyndication, syndicatedsearch |
  | Excluded (Spam, Bots & Internal) | Other | admagic, trafficheap, shopifybooster, sheet2site-staging, robots, clickup, force |
  | Other | Other | catch-all, including shopify, tenereteam and rapidand (which have real checkouts) and gift registries |

- **Trade-off:** Eight rows instead of the template's six, but each split leads to a different budget decision: Paid Social lines up exactly with the Meta spend tables, Other Paid flags Google ad traffic with no cost data, and Excluded keeps spam out of conversion rates. Facebook can't be told apart from organic Facebook posts, so Paid Social slightly overstates paid traffic.
- **Reversible?** Yes, the table rebuilds from [`../sql/03_following_the_money.sql`](../sql/03_following_the_money.sql).
- **Reopen if:** the mentor says a blank referrer isn't Direct, Breaking Games confirms Google Ads spend (Other Paid would then get a cost), or "Other" grows past a few percent of pageviews.
- **Check (Project 3):** 470 referrers, 0 unmapped. The first version left 415 referrers and 2,998 pageviews in Other; sorting it by pageviews surfaced missed search engines (baidu, naver), email (outlook.com, deref-gmx) and social sites (twitter, threads). After widening the rules, Other holds 399 referrers but only 2,695 pageviews (0.3%).
- **Rules learned:** match google by its exact name, because `LIKE '%google%'` also catches googlesyndication; and judge "Other" by pageviews, not by how many referrers it holds.

### D-09 · Bot Rule

- **Context:** Mike's raw abandonment rate is 92.3%: 1,197 unfinished carts since October 2016 against 92 orders from August 2026. Some carts behave like scripts: up to 12 copies of one game in a line, and repeated carts from one email.
- **Written before counting (Step 1 hypotheses):** flag a cart with 10 or more of one item or a repeated SKU; flag an email that starts 3 or more carts within 10 minutes.
- **Options:** (a) my Step 1 rules (b) the course's rules: more than 5 of one item in any line, or more than 5 carts from one email (c) a score across several signals
- **Pick:** (b), built as the `clean_checkouts` view. A flagged cart is removed whole, and the view is used by every later query, so the filter can't be forgotten.
- **Removes:** 35 of 1,197 carts and $4,241.15 of $94,319.68 cart value. Rule 1 takes 29 carts (12, 10, 9 and 8 copies, plus 25 carts at exactly 6); Rule 2 takes 6 carts from one email, all opened within 63 seconds on 2026-08-15 at 5:27 AM, each holding one Mesa Hex Tile.
- **Why not (a):** the 10-or-more threshold caught only 2 carts and missed the 25 carts stuck at 6, a pattern that looks like a script with a limit. The burst rule caught exactly Rule 2's 6 carts, so it confirms (b) rather than adding to it. A repeated SKU in one cart matched 0 carts.
- **Rejected:** missing email, zero subtotal and more than one billing country per email each match 0 carts. A blank subtotal would also remove the extra lines of real multi-product carts.
- **Trade-off:** Rule 1 may remove a café or store buying stock; Rule 2 could remove a very indecisive shopper, though not one opening six carts in a minute.
- **Effect on the rate:** August 2026 has 39 carts; 6 are flagged (all by Rule 2), leaving 33. The adjusted rate is 33 ÷ (33 + 92) = 26.4%. Matching the window alone gives 29.8%.
- **Reversible?** Yes: `DROP VIEW` and recreate it from [`../sql/04_cart_abandonment.sql`](../sql/04_cart_abandonment.sql) Part C.
- **Reopen if:** the mentor knows of a reseller or store behind the 6-copy carts, or new data shows a bot pattern these rules miss.
- **Check:** the adjusted rate stays 26.4% with Rule 1 at > 6 (10 carts removed) and with the Step 1 rules (8 carts removed), so the conclusion doesn't depend on the cut-off.

### D-10 · Blank and Lowercase Categories

- **Context:** `product_type` has one lowercase `game` and seven blanks.
- **Pick:** merge `game` into `Game`; label blanks "Uncategorized" rather than guess.
- **Reopen if:** the mentor can supply the missing categories.
- **Status (Project 2):** not applied yet. `dim_product.category` turned out to be a genre column (Strategy, Party, Family, Other) that the course fills later, separate from Shopify's `product_type`. Apply this fix whenever `product_type` is used, for example on the dashboard.

### D-11 · Third-Party Vendors in Checkouts

- **Context:** Checkouts include Blackbox (96 rows) and Secret Hitler (18 rows), plus "Breaking Games LLC" as a variant of "Breaking Games."
- **Options:** (a) include all vendors (b) Breaking Games titles only
- **Open:** pending the mentor's answer on scope.
- **Effect so far (Project 4):** none on the abandonment rate: all 33 clean August 2026 carts are Breaking Games products. It matters for the 4.1 product list, where Secret Hitler tops the abandoned products (78 carts, all from 2021–2023) and is labelled as possibly out of scope.

### D-12 · Counting Checkouts

- **Context:** A checkout with several products spans several rows, and only the first row carries the totals. 1,579 rows = 1,197 checkouts.
- **Decided:** always count with `COUNT(DISTINCT name)` and take money fields only from the row that carries them.
- **Why it's decided, not proposed:** it follows from how Shopify structures the export, not from a judgment call.

### D-13 · Publishing the Original Database

- **Context:** Reviewers can't check a query's result without the data it ran on. Confirmed on Nov 11, 2026 that the database holds no real customer data and can be used in a portfolio and published on GitHub.
- **Options:** (a) keep the database out of the repo (b) publish a cleaned copy (c) publish the original unchanged, and do all cleaning in SQL scripts
- **Pick:** (c), at `data/breaking_games.db` with a SHA-256 checksum and a privacy note in [`../data/README.md`](../data/README.md)
- **Trade-off:** About 0.8 MB added to the repo, and the messy data is visible to anyone. In return, every number can be reproduced from the same starting point, and every cleaning step is a visible, reviewable script instead of a hidden edit.
- **Reversible?** Yes. Remove the file and its history if asked.
- **Reopen if:** Extern or Breaking Games asks for the data to be taken down, or the file's checksum ever changes.
- **Check:** `shasum -a 256 data/breaking_games.db` matches the checksum in `data/README.md`.

### D-14 · Matching Products to Web Pages (Slugs)

- **Context:** `referrals` identifies products only by URL (`/products/<slug>`), and 247 product pages carry 73% of all pageviews. The course builds each slug from the title (lowercase, spaces to hyphens, colons and asterisks removed), but only 45 of 116 slugs matched a real page: the formula gives `we're-doomed!` for the page `were-doomed`, and `klask-(first-edition)` for `klask`. Left as is, section 2.3 would have flagged 68 products ($132,664) as "sales with no traffic", including 9 of the top 10.
- **Options:** (a) keep the course formula (b) a cleaner formula only (c) a cleaner formula plus hand-mapped slugs for titles whose page uses a shorter name
- **Pick:** (c). The cleaned formula keeps the name before " | ", drops punctuation and collapses hyphens (69 matches); 15 hand-mapped titles bring it to 83 of 116.
- **Second choice:** match a product to its **exact** page (`landing_page = '/products/' || slug`), not to any URL containing the slug. The course's `LIKE '%slug%'` version credits 64 products with 66,112 more pageviews than their own page received, because it also matches collection pages and longer slugs: Real Life Holiday Bingo would pick up the 2-pack page's 9,360 views.
- **Trade-off:** Hand-mapping takes judgment and has to be redone if pages change. The exact match misses a few collection-page URLs (90 pageviews for the Dwellings base game), which is small and correct to leave out.
- **Reversible?** Yes, the slugs rebuild from Part B of [`../sql/02_designing_your_first_database.sql`](../sql/02_designing_your_first_database.sql).
- **Reopen if:** any of the six unconfirmed pairs is confirmed. These products have sales but no page, and these pages have traffic but no product, and each may be the same product under a different name: the LEGENDARY Upgrade Kit and `…-legendary-edition-element` (13,007 pageviews), the DELUXE Upgrade Kit and `…-deluxe-edition-element`, the Minotaur and Shapeshifter Mercenary Mini Expansions and their `…-miniature` pages, Real Life Holiday Bingo and `real-life-holiday-bingo-2-pack`, Pairs: Wild West and `pairs`. Confirming the LEGENDARY pair alone would move $28,191 out of "sales with no traffic".
- **Check:** 83 of 116 products match a page (Part B3).

### D-15 · Summary Table Design (`fact_product_performance`)

- **Context:** Every reorder question repeated the same three-table join (dim_product, shopify_sales, referrals). The course asks for a stored summary table with the columns that answer the questions already written down.
- **Options:** (a) keep rewriting the join (b) a narrow table (sales only) (c) one row per product with sales, traffic, and traffic source
- **Pick:** (c). Columns: `product_id`, `product_title`, `total_sales`, `net_items_sold`, `aov` (revenue per unit), `total_pageviews`, `facebook_pageviews`, `checkout_sessions`. Left out: pageviews per unit (computed from two columns already there) and `category` (still empty).
- **Trade-off:** It's a snapshot, so it must be rebuilt if the source data changes. In return, every reorder question reads one row instead of a three-table join.
- **Rule built in:** traffic rides along as context but never decides a reorder bucket, because a 0 can mean "page not matched" (the LEGENDARY Upgrade Kit reads 0 until its pair is confirmed).
- **Reversible?** Yes, Part F of [`../sql/02_designing_your_first_database.sql`](../sql/02_designing_your_first_database.sql) rebuilds it.
- **Reopen if:** a new question needs a column it doesn't hold, or `facebook_pageviews` should include Instagram (the Project 3 channel view counts both as Paid Social).
- **Check:** 116 rows; Dwellings of Eldervale 2nd Edition: Standard shows 133,771 pageviews, 87,087 from Facebook, and 215 checkout sessions.


### D-16 · Dashboard Reporting Layer and the ★ KPI

- **Context:** The dashboard should read finished numbers, not recompute joins on every load. The course asks for a denormalized layer of three objects and five KPIs, at least one of them the analyst's own.
- **Options:** (a) the dashboard runs the analysis queries itself (b) one wide table per element, all tables (c) wide `dashboard_metrics` and `dashboard_leaderboard` as tables, `dashboard_channels` as a view
- **Pick:** (c). `dashboard_metrics` is one row with five columns, one per card, frozen so the numbers can't shift mid-presentation and can carry an "as of" date. `dashboard_leaderboard` is a fixed top 10 with AOV (revenue per unit) calculated once. `dashboard_channels` is a view because it's a small summary that should always match the referral data, the same reasoning as `clean_checkouts`.
- **The five KPIs:** total revenue ($159,612.11), units sold (6,560), Meta spend ($98,542.56), real abandonment (26.4%), and ★ Meta cost per checkout session ($178.20). The ★ replaces the default top-product share (17.7%), because the leaderboard and the revenue doughnut already show concentration, while spend alone can't show whether Meta worked.
- **Spam filter:** `dashboard_channels` excludes the "Excluded (Spam, Bots & Internal)" channel. Without it, the course's `LIMIT 6` would chart 4,793 spam and bot pageviews as one of the six traffic sources.
- **Trade-off:** the tables are snapshots: they go stale when the data changes, and the same numbers now live in two places. The dashboard shows its "as of" date, and the refresh is a re-run of [`../sql/05_holiday_dashboard.sql`](../sql/05_holiday_dashboard.sql) plus copying the numbers into `dashboard.html` by hand.
- **Reversible?** Yes: every object is dropped and rebuilt by that file.
- **Reopen if:** the dashboard moves to a live connection (then all three could be views), or a KPI is swapped.
- **Check:** `SELECT *` on each object returns one row of five numbers, 10 products and 6 channels, with no JOIN or calculation left for the page.

---

## Template

```
### D-XX · <Decision>

- **Context:**
- **Options:** (a) (b)
- **Pick:**
- **Trade-off:**
- **Reversible?**
- **Reopen if:**
- **Check:**
```
