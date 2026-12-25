-- 05_holiday_dashboard.sql — Project 5: Building Breaking Games' Holiday Dashboard
-- Question:  Which five numbers, one table and two charts does Shari need to see in 90 seconds?
-- Decision:  The Q4 plan presented to the team: what to print, where ad money goes, whether checkout needs fixing
--            (Holiday Game Plan sections 5.1–5.5).
-- Tables:    shopify_sales, shopify_orders, meta_campaigns, referrals, dim_referrer, clean_checkouts
--            → dashboard_metrics (table), dashboard_leaderboard (table), dashboard_channels (view)
-- Period:    shopify_sales has no dates; Meta covers Jan 2025 – Sep 2026; abandonment covers August 2026 only (D-06).
-- Depends:   D-01, D-07, D-08, D-09, D-16. Run 02, 03 and 04 first.
-- Run on a working copy, never on data/breaking_games.db (D-13). Press Write Changes (Cmd+S) afterwards.
-- Built 2026-12-23. To refresh: re-run this file top to bottom, then update the numbers and the
-- "as of" date in dashboard/dashboard.html (the page doesn't read the database; numbers are copied in by hand).

-- =====================================================================
-- PART A · dashboard_metrics: one row, five KPIs (wide shape: one column per dashboard card)
-- TABLE, so the numbers stay frozen during the presentation and match the dashboard's "as of" date.
-- =====================================================================

DROP TABLE IF EXISTS dashboard_metrics;

CREATE TABLE dashboard_metrics AS
SELECT
  -- 1. Total revenue (total_sales, matching the course; the ranking is the same on net_sales, D-01)
  (SELECT ROUND(SUM(total_sales), 2) FROM shopify_sales) AS total_revenue,
  -- 2. Units sold
  (SELECT SUM(net_items_sold) FROM shopify_sales) AS total_units,
  -- 3. Total Meta spend
  (SELECT ROUND(SUM(spend_usd), 2) FROM meta_campaigns) AS total_meta_spend,
  -- 4. Real abandonment rate: clean carts vs orders, August 2026 on both sides (D-09)
  ROUND(100.0 *
    (SELECT COUNT(DISTINCT name) FROM clean_checkouts
     WHERE substr(created_at, 1, 7) = '2026-08') /
    ((SELECT COUNT(DISTINCT name) FROM clean_checkouts
      WHERE substr(created_at, 1, 7) = '2026-08') +
     (SELECT COUNT(DISTINCT order_name) FROM shopify_orders)), 1) AS real_abandonment_pct,
  -- 5. ★ Custom KPI: Meta cost per checkout session started (channel level, D-07)
  ROUND(
    (SELECT SUM(spend_usd) FROM meta_campaigns) /
    (SELECT SUM(r.checkout_sessions)
     FROM referrals r
     JOIN dim_referrer dr ON COALESCE(NULLIF(r.referrer, ''), 'direct') = dr.referrer
     WHERE dr.channel = 'Paid Social (Meta)'), 2) AS meta_cost_per_checkout;

-- A1. Check. Expect one row: 159612.11 | 6560 | 98542.56 | 26.4 | 178.2
SELECT * FROM dashboard_metrics;

-- =====================================================================
-- PART B · dashboard_leaderboard: the top-10 product table
-- TABLE, so the list stays fixed; AOV (revenue per unit) is calculated once here, not on every page load.
-- =====================================================================

DROP TABLE IF EXISTS dashboard_leaderboard;

CREATE TABLE dashboard_leaderboard AS
SELECT product_title,
       total_sales,
       net_items_sold,
       ROUND(total_sales / net_items_sold, 2) AS aov
FROM shopify_sales
ORDER BY total_sales DESC
LIMIT 10;

-- B1. Check. Expect 10 rows, LEGENDARY Upgrade Kit first ($28,190.64, 396, $71.19), Shapeshifter mini tenth.
SELECT * FROM dashboard_leaderboard;

-- B2. Doughnut chart split. Expect top 5 = 77,884.64 (48.8%), rest = 81,727.47.
SELECT ROUND(SUM(total_sales), 2) AS top5_revenue,
       ROUND((SELECT SUM(total_sales) FROM shopify_sales) - SUM(total_sales), 2) AS rest_revenue,
       ROUND(100.0 * SUM(total_sales) / (SELECT SUM(total_sales) FROM shopify_sales), 1) AS top5_pct
FROM (SELECT total_sales FROM dashboard_leaderboard ORDER BY total_sales DESC LIMIT 5);

-- =====================================================================
-- PART C · dashboard_channels: the traffic bar chart
-- VIEW, because it's a small summary that should always match the current referral data
-- (the same reasoning as clean_checkouts). The spam channel is filtered out: without the filter,
-- LIMIT 6 would chart spam and bot traffic (4,793 pageviews) as one of the six sources (D-16).
-- =====================================================================

DROP VIEW IF EXISTS dashboard_channels;

CREATE VIEW dashboard_channels AS
SELECT dr.channel,
       SUM(r.pageviews) AS pageviews
FROM referrals r
JOIN dim_referrer dr ON COALESCE(NULLIF(r.referrer, ''), 'direct') = dr.referrer
WHERE dr.channel <> 'Excluded (Spam, Bots & Internal)'
GROUP BY dr.channel
ORDER BY pageviews DESC
LIMIT 6;

-- C1. Check. Expect Direct 327,754; Paid Social (Meta) 250,618; Organic Search 219,933;
--     Community & Creators 9,460; Owned (Email + Game Sites) 6,545; Other 2,695.
SELECT * FROM dashboard_channels;

-- =====================================================================
-- PART D · Evidence behind the findings and the bundle idea (sections 5.2 and the deck's slide 6)
-- =====================================================================

-- D1. Dwellings family share of revenue. Expect $75,983.80, 47.6%.
SELECT ROUND(SUM(total_sales), 2) AS dwellings_revenue,
       ROUND(100.0 * SUM(total_sales) / (SELECT SUM(total_sales) FROM shopify_sales), 1) AS pct
FROM shopify_sales
WHERE product_title LIKE 'Dwellings of Eldervale%';

-- D2. August orders with the base game: how many also had a mercenary mini, and their average order.
--     Expect 4 orders with the base game, 3 of them with a mini; $163.57 vs $38.68 for the other 88 orders.
SELECT
  (SELECT COUNT(DISTINCT order_name) FROM shopify_orders
   WHERE product_title = 'Dwellings of Eldervale 2nd Edition: Standard') AS base_game_orders,
  (SELECT COUNT(DISTINCT order_name) FROM shopify_orders
   WHERE product_title LIKE '%Mercenary Mini%'
     AND order_name IN (SELECT order_name FROM shopify_orders
                        WHERE product_title = 'Dwellings of Eldervale 2nd Edition: Standard')) AS with_a_mini;

SELECT has_base_game, COUNT(*) AS orders, ROUND(AVG(order_total), 2) AS avg_order
FROM (SELECT order_name,
             MAX(product_title = 'Dwellings of Eldervale 2nd Edition: Standard') AS has_base_game,
             SUM(total_sales) AS order_total
      FROM shopify_orders GROUP BY order_name)
GROUP BY has_base_game;
