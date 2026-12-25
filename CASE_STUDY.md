# Case Study: Turning Six Disconnected Exports Into a Q4 Plan for Breaking Games

**Role:** SQL & Database Architecture Extern, working as the product owner of the analysis · **Projects:** 1–5 · **Timeline:** 8 weeks, November–December 2026 · **Tools:** SQLite, DB Browser for SQLite, Claude, HTML and Chart.js, GitHub

> No real customer data was used. The dataset is anonymized, and every figure here is an aggregate.

## TL;DR

Breaking Games had six Shopify and Meta exports that shared no ID, a holiday print deadline, and an abandonment number that said 92.3% of shoppers walk away. I connected the data into one SQLite database and a one-page dashboard, which showed that one game family carries nearly half the business, paid Meta is the most expensive way to sell it ($178.20 per checkout started), and real abandonment is 26.4%. The result is a Q4 plan that prints the Dwellings of Eldervale family together and moves $24,654.45 of failed ad spend into channels that can be measured.

## The Business Question

| Stakeholder | Decision | What they couldn't do |
|---|---|---|
| Mike Bradley, Head of E-Commerce | How many units of each game to print before the holiday deadline | Rank products by revenue and know what the ranking covered |
| Jess Walker, Senior Marketing Ops | Which channels and campaigns get Q4 budget | Compare Meta spend with Shopify traffic on a common footing |
| Shari Spiro, founder | Whether the holiday plan is worth the cash it ties up | See one page with the recommendation and its risk |

The deadline mattered: a wrong print call either ties up cash in unsold games or sells out during the highest-demand weeks of the year.

## The Data Challenge

- **No shared keys.** Products could only be matched by title, and titles differed across files; checkouts matched sales on only 91 of 176 product names.
- **Mismatched time windows.** Checkouts ran from 2016 to 2026, orders covered August 2026 only, and the sales and referral files had no dates at all.
- **Hidden traps.** Blank referrers were stored as NULL (2,167 rows, 40% of pageviews); Meta's `results` column mixed purchases with page views and reach; only the first line of a multi-item cart carried its totals; and bots were counted as shoppers.

## How I Ran It: Product Practice Applied to Analysis

I treated the analysis like a product: a PRD with users, priorities and success metrics before any SQL; a decision log for every judgment call; and a go/no-go gate before each submission.

| Practice | Artifact | Why it mattered |
|---|---|---|
| Define the problem and users first | [`PRD.md`](PRD.md) (v0.1 → v1.0) | Kept every query tied to a decision someone had to make |
| Prioritize by impact and data readiness | PRD Priorities table | Parked the year-over-year trend because the data couldn't support it honestly |
| Log decisions with trade-offs and reopen triggers | [`docs/design-decisions.md`](docs/design-decisions.md) (D-01 to D-16) | Every number can be traced to a choice and its alternative |
| Write rules before looking at results | D-09, the bot rule | Stopped the rule from being tuned toward a preferred answer |
| Say what was cut, and why | [`rejected.md`](rejected.md) | Made the limits visible instead of hiding them |
| Gate each release | [`docs/submission-gate.md`](docs/submission-gate.md) | Every project re-ran its scripts on a fresh copy and checked the database was unchanged |

## Approach

1. **Explore before modeling (Project 1).** Five instant answers for Mike and a cleaning lab showed the top 20% of products bring in 79.6% of net sales, and that $0 gift-wrap items pollute any units ranking.
2. **Give every product one key (Project 2).** I built `dim_product` with a synthetic `product_id` and linked all 116 sales rows. The course's slug formula matched only 45 products to their web pages; cleaning it and hand-mapping 15 titles brought that to 83, and I logged six uncertain pairs instead of guessing.
3. **Turn 470 referrer names into channels built for budget decisions (Project 3).** `dim_referrer` sorts every referrer into eight channels, separating paid Meta traffic from organic search, community sites, owned email and spam.
4. **Measure abandonment fairly (Project 4).** I compared the same month on both sides and removed bot carts through a `clean_checkouts` view, so every later query inherits the filter.
5. **Build a reporting layer and a 90-second dashboard (Project 5).** Two tables and one view hold finished numbers, so the page does no math. Four KPIs came from the course's defaults; the fifth, Meta cost per checkout, is my own.

The key move, in one query: the honest abandonment rate compares clean carts with orders from the same month.

```sql
-- Real abandonment: clean carts vs completed orders, August 2026 on both sides.
-- clean_checkouts removes carts with > 5 of one item, or from an email with > 5 carts (D-09).
SELECT ROUND(100.0 * carts / (carts + orders), 1) AS real_abandonment_pct     -- 26.4
FROM (SELECT COUNT(DISTINCT name) AS carts FROM clean_checkouts
      WHERE substr(created_at, 1, 7) = '2026-08'),                            -- 33 carts
     (SELECT COUNT(DISTINCT order_name) AS orders FROM shopify_orders);       -- 92 orders
```

## Findings

| Finding | Evidence |
|---|---|
| Dwellings of Eldervale drives 47.6% of revenue ($75,983.80), and 6 of the top 10 products belong to it | `sql/05_holiday_dashboard.sql` Part D |
| Meta costs $178.20 per checkout session started, about 4× August's $44.11 average order; organic search converts at 0.50% against paid social's 0.22% | `sql/03_following_the_money.sql` Part B |
| Five Meta campaigns spent $24,654.45 with no results recorded or more than $100 per purchase | `sql/03_following_the_money.sql` Part D |
| Abandonment is 26.4%, not 92.3%; matching the month did most of the work (62.5 points), removing bots the rest (3.4 points) | `sql/04_cart_abandonment.sql` Part D |
| Only 19 shoppers ever started a second checkout, so win-back emails have a small audience | `sql/04_cart_abandonment.sql` Part C |

![Dashboard charts: revenue distribution and traffic by channel](screenshots/dashboard-charts.png)

## Recommendation and Impact

**For Q4:** print the Dwellings base game and its add-ons together; keep the cheapest Meta purchase campaign ($59.84 per purchase) and move the $24,654.45 from failed campaigns into restarting Warm Catalog ($12,000), a BoardGameGeek community push ($6,000) and a Google Search test ($6,654.45) with tracking tags on every link; and test a base-game-plus-mini bundle to lift the $44.11 average order.

**Trade-offs:** leaning into one franchise concentrates risk, and pulling back on Meta may lose awareness the data can't count. The plan keeps the best Meta campaign running and prints the rest of the top 15 lightly.

**What would change it:** learning the period the sales file covers, campaign-level tracking showing Meta drives more sales than it appears to, or the bundle test failing to lift order value in its first 30 days.

## How I Verified It

- Every SQL file lists its expected results, and all five ran top to bottom on a fresh copy of the original database before each submission.
- The original database's SHA-256 checksum stayed unchanged through all five projects (D-13).
- Totals were checked against the source: channel pageviews add up to all 823,393; 116 of 116 sales rows link to a product.
- Sensitivity checks: the adjusted abandonment rate stays at 26.4% whether the quantity rule is > 5 or > 6, and under my own pre-written rules.
- Each new table was checked by reopening the database after saving, after one table was lost to an unsaved session.

## Working With AI

Claude drafted and cross-checked SQL; I owned the questions, the judgment calls and the final words.

- **Where it helped:** turning decisions into tested SQL quickly, and checking every number before it reached a document.
- **Where it was wrong, and how I caught it:** it once ranked Meta campaigns with its own method instead of the lesson's queries, and quoted two counts from memory (product pages, slug matches) that turned out wrong when re-run. Re-running every figure against the database became the rule.
- **Where I drew the line:** the course treats findings, recommendations and the talk as the analyst's own voice. Claude refined my drafts and caught overclaims (calling a campaign "profitable" when it cost more than an average order), but the findings are mine.

## Strategy Roadmap

The Q4 plan is the first horizon. The bigger opportunity is fixing the data gaps that limited every answer in this analysis.

```mermaid
flowchart TB
    subgraph NOW["Now · 0–30 days · Holiday season"]
        direction LR
        A1["Print the Dwellings family together"]
        A2["Move $24,654 from failed Meta campaigns<br/>into Warm Catalog, BoardGameGeek and Google Search"]
        A3["Tag every new link with UTMs"]
        A4["Test a base game + mini bundle"]
    end
    subgraph NEXT["Next · 30–90 days · Fix the data"]
        direction LR
        B1["Customer ID and UTMs on every order"]
        B2["Dated, monthly sales and order exports"]
        B3["One product master: SKU across all exports"]
        B4["Scheduled refresh of the dashboard"]
    end
    subgraph LATER["Later · 90–180 days · Scale"]
        direction LR
        C1["Campaign-level attribution"]
        C2["Repeat-buyer program around Dwellings expansions"]
        C3["Demand forecast for the next print run"]
        C4["Hybrid architecture: API data lands in MongoDB,<br/>analysis stays relational"]
    end
    A1 ~~~ A2 ~~~ A3 ~~~ A4
    B1 ~~~ B2 ~~~ B3 ~~~ B4
    C1 ~~~ C2 ~~~ C3 ~~~ C4
    NOW --> NEXT --> LATER
```

| Horizon | Initiative | Why (evidence) | Success metric | Depends on |
|---|---|---|---|---|
| **Now** | Print the Dwellings family together | 47.6% of revenue; add-ons sell alongside the base game | November sell-through: no more than 3 of the top 10 underperform the plan | Print deadline |
| **Now** | Reallocate $24,654.45 of failed Meta spend | $178.20 per Meta checkout vs organic search's 0.50% conversion | Cost per checkout for the new channels below $178.20 | UTM tags |
| **Now** | Tag every new link with UTMs | No order can be tied to a campaign today (D-07) | 100% of new campaign links tagged | Nothing |
| **Now** | Bundle test: base game + one mini | 3 of 4 August base-game orders already had a mini ($163.57 vs $38.68) | Bundle orders' average above $44.11 within 30 days | Minis in stock |
| **Next** | Customer ID and UTMs on every order | Repeat buyers and campaign results are invisible in the order export | Repeat-purchase rate and cost per purchase reported by campaign | Shopify export settings |
| **Next** | Dated sales and monthly order exports | Sales have no dates; orders cover one month | Abandonment and revenue trends by month | Shopify reports |
| **Next** | One product master keyed on SKU | Checkout names match sales on only 91 of 176 titles | Every order and checkout line maps to a product | SKU data (130 SKUs exist in checkouts) |
| **Next** | Scheduled dashboard refresh | Numbers are copied in by hand with an "as of" date | Weekly refresh with no manual steps | Automated exports |
| **Later** | Campaign-level attribution | Channel-level results can't show which campaign sold what | Budget set per campaign from measured cost per purchase | UTMs on orders |
| **Later** | Repeat-buyer program around Dwellings expansions | Only 19 repeat shoppers; expansions are a natural second purchase | Second-purchase rate | Customer IDs on orders |
| **Later** | Demand forecast for print runs | No dated history today | Forecast error on the next print run | 12 months of dated sales |
| **Later** | Hybrid data architecture | API data arrives as nested JSON; analysis needs joins | Raw data loaded continuously; reporting layer unchanged | See [`beyond-the-externship/`](beyond-the-externship/WHITE_PAPER.md) |

**Sequencing logic:** the "Now" items need no new data and pay off this season. Every "Later" item depends on a "Next" fix, so the data foundation comes before any advanced analytics.

## What I'd Do Next

Ask the data-period questions in week one; build UTM-based attribution so spend and sales meet at the campaign level; and finish the product master so product-level abandonment is exact. The architecture for doing this at scale is in the white paper, [SQLite vs MongoDB](beyond-the-externship/WHITE_PAPER.md).
