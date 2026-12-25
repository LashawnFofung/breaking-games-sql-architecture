# Data Dictionary

Table and column definitions for `breaking_games.db`, profiled 2026-11-10. For what each table can be trusted for, see [`data-quality-report.md`](data-quality-report.md).

## Tables at a Glance

| Table | Rows | One row is… | Date range | Key figures |
|---|---:|---|---|---|
| `shopify_sales` | 116 | One product, totals for an unstated period | None | $159,612 total sales · $150,883 net sales · 6,560 units |
| `shopify_orders` | 277 | One order line item, or one shipping charge | Aug 1–31, 2026 | 92 orders · $4,058 total |
| `shopify_checkouts` | 1,579 | One line item in an abandoned checkout | Oct 2016 – Oct 2026 | 1,197 checkouts · 1,171 customers · $94,320 cart value |
| `referrals` | 4,450 | One referring site and landing page pair | None | 823,393 pageviews · 2,726 checkout sessions |
| `meta_campaigns` | 42 | One campaign, lifetime totals | Jan 1, 2025 – Sep 7, 2026 | $98,543 spend |
| `meta_ad_sets` | 102 | One ad set, lifetime totals | Jan 1, 2025 – Sep 7, 2026 | $98,543 spend (matches campaigns) |

## `shopify_sales`

Shopify's product sales report.

| Column | Meaning | Notes |
|---|---|---|
| `product_title` | Product name | 116 unique; 17 use the pipe format |
| `product_vendor` | Vendor | Always "Breaking Games" |
| `product_type` | Category | Game 95 · Game Accessory 10 · Gift 2 · Toy 1 · `game` 1 · blank 7 |
| `net_items_sold` | Units sold after returns | 1 to 396 |
| `gross_sales` | Revenue before discounts and returns | |
| `discounts`, `returns` | Reductions | Stored as negative numbers |
| `net_sales` | `gross_sales + discounts + returns` | Reconciles on every row |
| `taxes` | Sales tax collected | |
| `total_sales` | `net_sales + taxes` | Reconciles on every row |

## `shopify_orders`

Line-item detail for completed orders in August 2026.

| Column | Meaning | Notes |
|---|---|---|
| `day` | Order date | Aug 1–31, 2026; orders on 29 days |
| `sale_id` | Line ID | Ends in `-1`, `-2`… for products, `-S` for shipping |
| `order_name` | Order number | 92 orders, `BREAKING-GAMES-59795` to `-59886` |
| `product_title` | Product | Blank on all 92 shipping rows |
| `gross_sales` … `total_sales` | Line amounts | Same structure as `shopify_sales` |
| `shipping_charges` | Shipping fee | Only on `-S` rows; mostly a $5 flat rate |
| `returns`, `return_fees` | Returns | Always 0 this month |

## `shopify_checkouts`

Shopify's abandoned-checkout export. Every row is unfulfilled.

| Column group | Columns | Notes |
|---|---|---|
| Checkout ID | `name` | 1,197 checkouts across 1,579 rows |
| Customer | `email`, `customer_id`, `customer_name` | 1,171 customers; anonymized ("Customer 001") |
| Cart amounts | `subtotal`, `shipping`, `taxes`, `total`, `discount_code`, `discount_amount` | Only on the first row of each checkout |
| Line item | `lineitem_quantity`, `lineitem_name`, `lineitem_price`, `lineitem_sku` | SKUs like `BGZ110192` |
| Location | `billing_*`, `shipping_*` | 56 countries; the US leads with 534 checkouts |
| Other | `created_at`, `accepts_marketing`, `payment_method`, `refunded_amount`, `vendor`, `risk_level`, `source` | `created_at` is text with a time zone, e.g. `2025-07-29 08:20:35 -0400` |

## `referrals`

Shopify Analytics traffic report.

| Column | Meaning | Notes |
|---|---|---|
| `referrer` | Referring site | 469 values; blank on 2,167 rows |
| `landing_page` | First page viewed | 2,350 unique paths |
| `pageviews` | Pageviews | 1 to 87,087 |
| `added_to_cart_rate`, `conversion_rate`, `bounce_rate` | Rates, 0 to 1 | Weight by pageviews before combining |
| `pageviews_per_session` | Depth of visit | |
| `checkout_sessions` | Sessions that reached checkout | |
| `*_previous_year` (6 columns) | Last year's comparison | All empty |

## `meta_campaigns`

Meta Ads Manager export, one row per campaign.

| Column | Meaning | Notes |
|---|---|---|
| `reporting_starts`, `reporting_ends` | Report window | Same on every row: Jan 1, 2025 – Sep 7, 2026 |
| `campaign_name` | Campaign | 42 campaigns; 2 active. Names carry structure, e.g. `DA \| Sales \| Advantage Plus \| MoF` |
| `results`, `result_indicator` | What the campaign optimized for, and how many | Different units per campaign; compare within one indicator |
| `reach`, `impressions`, `frequency` | Audience and exposure | |
| `spend_usd` | Ad spend | $98,543 total; 16 campaigns spent anything |
| `cost_per_result`, `cpm_usd`, `cpc_usd`, `ctr_*`, `clicks_all`, `link_clicks` | Efficiency metrics | |
| `shop_clicks` | Shop clicks | Always empty |

## `meta_ad_sets`

The same export one level down. Columns match `meta_campaigns`, with `ad_set_name` in place of `campaign_name`, plus a third status, `not_delivering` (55 rows). There is no campaign column, and 11 names repeat across 31 rows.

## Built Tables (Projects 2 and 3)

These live only in a working copy; `data/breaking_games.db` stays unchanged (D-13). The scripts in `sql/` rebuild them.

### `dim_product` (Project 2, D-03, D-14)

One row per product: 116 rows.

| Column | Meaning | Notes |
|---|---|---|
| `product_id` | Synthetic key, `INTEGER PRIMARY KEY AUTOINCREMENT` | 1–116 |
| `product_title` | Title as it appears in `shopify_sales` | Unique |
| `product_slug` | The product's page name in `/products/<slug>` | Cleaned formula plus 15 hand-mapped titles; 83 of 116 match a page |
| `category` | Planned genre: Strategy, Party, Family, Other | Empty for now; separate from Shopify's `product_type` |

`shopify_sales` also gains a `product_id` column pointing here (116 of 116 rows linked).

### `fact_product_performance` (Project 2, D-15)

One row per product: 116 rows, a snapshot built with `CREATE TABLE … AS SELECT`.

| Column | Meaning |
|---|---|
| `product_id`, `product_title` | From `dim_product` |
| `total_sales`, `net_items_sold` | From `shopify_sales`; 0 when missing |
| `aov` | `total_sales ÷ net_items_sold`: revenue per unit, not per order |
| `total_pageviews` | Pageviews of the product's own page (exact match) |
| `facebook_pageviews` | The same, where `referrer = 'facebook'` |
| `checkout_sessions` | Checkout sessions started from the product's own page |

### `dim_referrer` (Project 3, D-08)

One row per referrer: 470 rows, with blank referrers stored as `direct`.

| Column | Meaning | Values |
|---|---|---|
| `referrer` | The referrer value from `referrals` | Primary key |
| `channel` | The channel it belongs to | Direct, Paid Social (Meta), Organic Search, Community & Creators, Owned (Email + Game Sites), Other Paid (Google Ad Network), Excluded (Spam, Bots & Internal), Other |
| `channel_type` | How the traffic is earned | Paid, Organic, Owned, Other |

### `clean_checkouts` (Project 4, D-09) — a view

`shopify_checkouts` with bot carts removed: 1,162 of 1,197 carts. A view stores no data; it re-runs its filter each time, so changing the rule updates every query that reads it. Same columns as `shopify_checkouts`.

| Rule | Removes |
|---|---|
| Any line with `lineitem_quantity > 5` (the whole cart goes) | 29 carts |
| Every cart from an email that started more than 5 carts | 6 carts (one email) |

### Dashboard reporting layer (Project 5, D-16)

The only objects `dashboard/dashboard.html` reads. Built by `sql/05_holiday_dashboard.sql`.

| Object | Type | Grain | Columns |
|---|---|---|---|
| `dashboard_metrics` | Table | One row | `total_revenue`, `total_units`, `total_meta_spend`, `real_abandonment_pct`, `meta_cost_per_checkout` (★) |
| `dashboard_leaderboard` | Table | Top 10 products by revenue | `product_title`, `total_sales`, `net_items_sold`, `aov` (revenue per unit) |
| `dashboard_channels` | View | Top 6 channels by pageviews, spam excluded | `channel`, `pageviews` |

### Still Planned

| Table | Purpose | Decision |
|---|---|---|
| Title map for orders and checkouts | Every order and checkout title variant mapped to its `product_id` | D-03 (deferred; Project 4's rate didn't need it, and the 4.1 product gap uses exact names with a caveat) |
