# Dashboard Decision Spec

Written **before** the dashboard is built. A tile earns its place only if it names the decision it informs and the threshold that triggers action. Thresholds marked TBD are agreed with the mentor before Project 5, the Holiday Dashboard.

## Tiles

| # | Tile | Question | Decision it informs | Action threshold | Metric |
|---|---|---|---|---|---|
| 1 | Top products by net revenue | Which titles matter most? | Print priority | Titles in the top 20% get priority print slots | Product net revenue |
| 2 | Units vs revenue rank | Are we printing for volume or value? | Print quantity per title | A title ranking 10+ places apart on the two lists gets a manual review | Units sold, product net revenue |
| 3 | Checkout sessions by channel | Which channels bring buyers, not just visitors? | Q4 channel budget | High pageviews with a low weighted checkout share marks a channel to cut | Checkout sessions by channel |
| 4 | Meta cost per purchase | Is Meta purchase spend paying back? | Meta budget | Above [average order value or product margin, TBD] triggers a budget review | Meta cost per purchase |
| 5 | Real abandoned-cart value | Is cart recovery worth funding? | Cart-recovery email or discount | [TBD] in recoverable value after the bot rule | Abandoned-cart value |

Metric formulas are in [`metric-definitions.md`](metric-definitions.md).

## As Built (Project 5)

The course template fixed the layout (five KPI cards, a leaderboard, two charts), so the build differs from the plan above. Each card in [`../dashboard/dashboard.html`](../dashboard/dashboard.html) still names the decision it informs (Holiday Game Plan 5.1). Thresholds marked "proposed" haven't been agreed with the mentor.

| Card | Value | Decision it informs | Action threshold | Covers planned tile |
|---|---|---|---|---|
| Total Revenue | $159,612.11 | Baseline for Q4 targets | None: a baseline, read with units | 1 |
| Units Sold | 6,560 | Print quantity: few expensive games or many cheap add-ons | None: a baseline | 2 |
| Meta Ad Spend | $98,542.56 | Meta budget | Read with the ★ card | 4 |
| Cart Abandonment (Adjusted) | 26.4%, August 2026 | Whether to fund cart recovery | Proposed: above the ~70% industry benchmark triggers a checkout investigation | 5 |
| ★ Meta Cost per Checkout Session | $178.20 | Q4 channel budget | Proposed: above the $44.11 average order triggers a budget review (it's about 4×) | 3, 4 |

The top-10 leaderboard covers tile 1, the traffic chart covers tile 3 (pageviews by channel, spam excluded), and the revenue doughnut shows concentration (top 5 = 48.8%). Tile 5's "recoverable value" became the honest abandonment rate, because only one month of carts and orders can be compared.

## What This Dashboard Doesn't Show

The dashboard carries these limits as labels (the revenue card says "period not dated", the abandonment card names August 2026, and the header gives the "as of" date); the full list lives here.

- **When products sold.** The sales data has no dates.
- **Exact return on ad spend.** Sales and ad data don't cover a known common period, so ROI is shown at the channel level with its time assumption.
- **Which ad drove which sale.** Nothing links customers to campaigns.
- **Wholesale and Kickstarter.** Out of scope.

## Cut From the Dashboard

See [`../rejected.md`](../rejected.md). Every tile I chose not to build is listed there with the reason.
