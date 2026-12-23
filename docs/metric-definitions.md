# Metric Definitions

Every number on the dashboard is defined here before it's calculated. A metric with a blank period or caveat isn't ready to ship. Decision IDs refer to [`design-decisions.md`](design-decisions.md).

| Metric | Formula | Source | Period | Used for | Caveat |
|---|---|---|---|---|---|
| Product net revenue | `SUM(net_sales)` by product | `shopify_sales` | Unknown (open question 1) | Mike: print priority | Excludes tax (D-01) |
| Revenue share of top 20% of products | Net revenue of the top 20% ÷ total net revenue | `shopify_sales` | Unknown | Mike: print priority | 79.6% on net sales (79.5% on total sales); 23 of 116 products|
| Units sold | `SUM(net_items_sold)` by product | `shopify_sales` | Unknown | Mike: print quantity | Cheap add-ons rank high (D-05) |
| Revenue per unit ("AOV" in the Project 2 leaderboard) | `SUM(total_sales) ÷ SUM(net_items_sold)` by product | `shopify_sales` | Unknown | Mike: print priority | Called AOV in the course, but it's an average selling price: `shopify_sales` has no order count |
| Pageviews per unit sold | Product-page pageviews ÷ `net_items_sold` | `fact_product_performance` | Unknown | Mike and Jess: which products traffic fails to convert | A 0 or blank can mean "page not matched" (D-14) |
| Average order value | Order total ÷ number of orders | `shopify_orders` | Aug 2026 | Mike: pricing context | One month only; includes shipping |
| Checkout sessions by channel | `SUM(checkout_sessions)` grouped by `dim_referrer.channel` | `referrals`, `dim_referrer` | Unknown | Jess: channel budget | Eight channels (D-08); blank referrer counts as Direct |
| Channel conversion rate | `SUM(checkout_sessions) ÷ SUM(pageviews)` per channel, to 2 decimals | `referrals`, `dim_referrer` | Unknown | Jess: channel budget | Checkouts started, not completed sales. Paid Social 0.22%, Organic Search 0.50% |
| Meta cost per pageview | Meta `SUM(spend_usd)` ÷ Paid Social (Meta) pageviews | `meta_campaigns`, `referrals`, `dim_referrer` | Spend Jan 2025 – Sep 2026; traffic unknown | Jess: Meta budget | $0.39. Includes organic Facebook posts, so slightly understates cost (D-07) |
| Meta cost per checkout session | Meta `SUM(spend_usd)` ÷ Paid Social (Meta) checkout sessions | `meta_campaigns`, `referrals`, `dim_referrer` | Spend Jan 2025 – Sep 2026; traffic unknown | Jess: Meta budget | $178.20. Channel level only; a session isn't a sale (D-07) |
| Weighted add-to-cart rate | `SUM(added_to_cart_rate × pageviews) ÷ SUM(pageviews)` | `referrals` | Unknown | Jess: channel budget | Never averaged row by row |
| Meta cost per purchase | `SUM(spend_usd) ÷ SUM(results)` where the indicator is purchases | `meta_campaigns` | Jan 2025 – Sep 2026 | Jess: Meta budget | Meta's own purchase count, not checked against Shopify |
| Estimated Meta ROI | (Meta-reported purchases × average order value) ÷ Meta spend | `meta_campaigns`, `shopify_orders` | State the assumption | Jess: Meta budget | An estimate: no table holds revenue by channel, the AOV comes from August 2026 only, and the periods don't match (D-06) |
| Abandoned checkouts | `COUNT(DISTINCT name)` from `clean_checkouts` | `clean_checkouts` view | State the years used | Jess: cart recovery | 1,162 clean of 1,197 (2016 onward); 33 clean in August 2026. Uneven years (D-09) |
| Abandoned-cart value | `SUM(total)` at one row per cart, from `clean_checkouts` | `clean_checkouts` view | State the years used | Jess: cart recovery | $90,078.53 clean of $94,319.68 (2016 onward); third-party vendors still included (D-11) |
| Abandonment rate | Clean abandoned carts ÷ (clean abandoned carts + completed orders), same month on both sides | `clean_checkouts`, `shopify_orders` | Aug 2026 | Jess and Mike: is abandonment worth funding? | 26.4% (33 ÷ 125). Only one month can be measured; 33 carts is a small base |
| Naive abandonment rate | 1 − completed orders ÷ all carts ever recorded | `shopify_checkouts`, `shopify_orders` | Mismatched: carts 2016–2026, orders Aug 2026 | Shown only to explain the gap | 92.3%. Never quote it alone: it mixes ten years of carts with one month of orders and includes bots |
