# Entity-Relationship Diagrams

## Current State: Six Unlinked Tables

As loaded, no table shares a key with another. The dotted lines are the links that could be built, and how strong each one is.

```mermaid
erDiagram
    shopify_sales {
        text product_title
        text product_type
        int net_items_sold
        real net_sales
    }
    shopify_orders {
        text sale_id
        text order_name
        text day
        text product_title
        real total_sales
    }
    shopify_checkouts {
        text name
        int customer_id
        text lineitem_name
        real total
        text created_at
    }
    referrals {
        text referrer
        text landing_page
        int pageviews
        int checkout_sessions
    }
    meta_campaigns {
        text campaign_name
        text result_indicator
        real results
        real spend_usd
    }
    meta_ad_sets {
        text ad_set_name
        text result_indicator
        real results
        real spend_usd
    }
    shopify_orders }o..|| shopify_sales : "title, strong (50 of 51 match)"
    shopify_checkouts }o..|| shopify_sales : "title, weak (91 of 176 match)"
    referrals }o..o{ shopify_sales : "landing page URL, needs mapping"
    referrals }o..o{ meta_campaigns : "channel level only"
    meta_ad_sets }o..o| meta_campaigns : "name pattern, weak"
```

## After Projects 2 and 3: a Star Layout

Three new tables connect the data. Solid lines are real keys; dotted lines are links made by matching a value (a page slug or a referrer name). The source tables are unchanged apart from the `product_id` column added to `shopify_sales`. Built by [`../../sql/02_designing_your_first_database.sql`](../../sql/02_designing_your_first_database.sql) and [`../../sql/03_following_the_money.sql`](../../sql/03_following_the_money.sql); decisions D-03, D-08, D-14 and D-15 in [`../design-decisions.md`](../design-decisions.md).

```mermaid
erDiagram
    dim_product {
        int product_id PK
        text product_title
        text product_slug
        text category "planned genre"
    }
    shopify_sales {
        text product_title
        int product_id FK
        int net_items_sold
        real total_sales
        real net_sales
    }
    fact_product_performance {
        int product_id PK
        text product_title
        real total_sales
        int net_items_sold
        real aov
        int total_pageviews
        int facebook_pageviews
        int checkout_sessions
    }
    referrals {
        text referrer
        text landing_page
        int pageviews
        int checkout_sessions
    }
    dim_referrer {
        text referrer PK
        text channel
        text channel_type
    }
    meta_campaigns {
        text campaign_name
        text result_indicator
        real results
        real spend_usd
    }
    dim_product ||--o| shopify_sales : "product_id (116 of 116 linked)"
    dim_product ||--|| fact_product_performance : "product_id"
    dim_product |o..o{ referrals : "slug matches landing page (83 of 116)"
    dim_referrer ||..o{ referrals : "referrer, blank as direct"
    dim_referrer |o..o{ meta_campaigns : "spend joins the Paid Social (Meta) channel only"
```

**Added in Project 4:** `clean_checkouts`, a view over `shopify_checkouts` that removes bot carts (D-09). It has the same columns and no keys of its own; the abandonment rate compares it with `shopify_orders` for August 2026 only. Built by [`../../sql/04_cart_abandonment.sql`](../../sql/04_cart_abandonment.sql).

**Added in Project 5:** the reporting layer the dashboard reads: `dashboard_metrics` and `dashboard_leaderboard` (tables) and `dashboard_channels` (a view over `referrals` and `dim_referrer`). They hold finished numbers, so the page needs no joins (D-16). Built by [`../../sql/05_holiday_dashboard.sql`](../../sql/05_holiday_dashboard.sql).

**Still to build:** a title map that links `shopify_orders` and `shopify_checkouts` lines to `dim_product` (D-03), deferred because Project 4 didn't need it. `lineitem_sku` in checkouts already groups 38 name variants and may help.

**Grain:** `dim_product` and `fact_product_performance` have one row per product; `dim_referrer` has one row per referrer; `referrals` has one row per referrer and landing page.
