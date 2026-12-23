-- 04_cart_abandonment.sql — Project 4: Investigating Breaking Games' Cart Abandonment
-- Question:  Is the 92.3% abandonment rate real, and what is left once the windows match and bots are removed?
-- Decision:  Whether abandonment is worth funding before the holidays, and which carts a fix should target
--            (Holiday Game Plan sections 4.1–4.3).
-- Tables:    shopify_checkouts, shopify_orders → clean_checkouts (view)
-- Period:    shopify_checkouts holds ONLY unfinished checkouts, Oct 2016 – Oct 2026.
--            shopify_orders holds completed orders for August 2026 only. Rates compare August 2026 on both sides (D-06).
-- Depends:   D-04, D-06, D-09, D-11, D-12. Decision IDs refer to docs/design-decisions.md.
-- Grain:     one row = one line item; cart-level fields (subtotal, shipping, total, billing_country, discount_code)
--            sit on a cart's first line only. Count carts with COUNT(DISTINCT name) (D-12).
-- Run on a working copy, never on data/breaking_games.db (D-13). Press Write Changes (Cmd+S) after Part C.
-- Expected results recorded 2026-12-22.

-- =====================================================================
-- PART A · Orientation (Step 1)
-- =====================================================================

-- A1. Naive rate, as Mike first saw it: every cart since 2016 against one month of orders.
--     Expect 1,197 carts, 92 orders, 92.3%.
SELECT
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts)      AS carts_started,
  (SELECT COUNT(DISTINCT order_name) FROM shopify_orders)   AS completed_orders,
  ROUND(100.0 * (1 -
    (SELECT COUNT(DISTINCT order_name) FROM shopify_orders) * 1.0 /
    (SELECT COUNT(DISTINCT name) FROM shopify_checkouts)), 1) AS abandonment_pct;

-- A2. Shape of the table. Expect 1,197 carts, 1,579 line items, max quantity 12.
SELECT COUNT(DISTINCT name)            AS unique_carts,
       COUNT(*)                        AS line_items,
       COUNT(DISTINCT email)           AS unique_emails,
       ROUND(AVG(lineitem_quantity),2) AS avg_qty_per_line,
       MAX(lineitem_quantity)          AS max_qty,
       COUNT(DISTINCT billing_country) AS countries
FROM shopify_checkouts;

-- A3. Carts by year: the windows don't match. Expect 2025 = 523, 2021 = 272, Aug 2026 = 39.
SELECT substr(created_at, 1, 4) AS year, COUNT(DISTINCT name) AS carts
FROM shopify_checkouts GROUP BY year ORDER BY year;

-- =====================================================================
-- PART B · Where carts get abandoned (Step 2, section 4.1)
-- =====================================================================

-- B1. Most-abandoned products. Carts span 2016 onward; orders cover August 2026 only, so the gap
--     is not a conversion rate. Exact-name match, so some order counts are too low.
--     Expect Secret Hitler 78 / 0, LEGENDARY Upgrade Kit 70 / 5, We're Doomed! 68 / 0.
SELECT sc.lineitem_name,
       COUNT(DISTINCT sc.name) AS carts_with_product,
       (SELECT COUNT(DISTINCT order_name) FROM shopify_orders so
        WHERE so.product_title = sc.lineitem_name) AS orders_with_product,
       COUNT(DISTINCT sc.name) -
       (SELECT COUNT(DISTINCT order_name) FROM shopify_orders so
        WHERE so.product_title = sc.lineitem_name) AS gap
FROM shopify_checkouts sc
WHERE sc.lineitem_name IS NOT NULL
GROUP BY sc.lineitem_name
ORDER BY carts_with_product DESC
LIMIT 10;

-- B2. Time of day (Eastern, -0400 / -0500). Expect a 12:00–13:00 peak (83 each), a low at 01:00–02:00,
--     and an unexpected 34–37 carts an hour from 03:00 to 06:00.
SELECT substr(created_at, 12, 2) AS hour, COUNT(DISTINCT name) AS carts
FROM shopify_checkouts GROUP BY hour ORDER BY hour;

-- B3. Day of week (0 = Sunday). Expect Tue–Thu busiest (187–192), Sat lowest (144).
SELECT strftime('%w', substr(created_at, 1, 10)) AS dow, COUNT(DISTINCT name) AS carts
FROM shopify_checkouts GROUP BY dow ORDER BY dow;

-- B4. Cart size: different products per cart. Expect 980 of 1,197 carts (81.9%) with one product; max 8.
SELECT products_in_cart, COUNT(*) AS carts
FROM (SELECT name, COUNT(*) AS products_in_cart FROM shopify_checkouts GROUP BY name)
GROUP BY products_in_cart ORDER BY products_in_cart;

-- B5. Discount usage, at one row per cart. Expect 90 carts with a code (7.5%).
SELECT CASE WHEN has_code THEN 'code' ELSE 'no code' END AS discount, COUNT(*) AS carts
FROM (SELECT name, MAX(discount_code IS NOT NULL) AS has_code FROM shopify_checkouts GROUP BY name)
GROUP BY has_code;

-- B6. Geography, carts with a known billing country. Expect US 596 of 921 (64.7%); 276 carts have none.
SELECT billing_country, COUNT(DISTINCT name) AS carts
FROM shopify_checkouts
WHERE billing_country IS NOT NULL
GROUP BY billing_country
ORDER BY carts DESC
LIMIT 10;

-- =====================================================================
-- PART C · The bot rule and clean_checkouts (Step 3, section 4.2, D-09)
-- Rules written before counting. A flagged cart is removed whole, never line by line.
-- =====================================================================

DROP VIEW IF EXISTS clean_checkouts;

CREATE VIEW clean_checkouts AS
SELECT *
FROM shopify_checkouts
WHERE
  -- Rule 1: drop the whole cart if any line has more than 5 of one item
  name NOT IN (
    SELECT name FROM shopify_checkouts
    WHERE lineitem_quantity > 5
  )
  -- Rule 2: drop every cart from an email that started more than 5 carts
  -- (COALESCE keeps carts with no email instead of dropping them)
  AND COALESCE(email, '') NOT IN (
    SELECT email FROM shopify_checkouts
    WHERE email IS NOT NULL
    GROUP BY email HAVING COUNT(DISTINCT name) > 5
  );

-- C1. Check the view. Expect 1,197 raw, 1,162 clean, 35 excluded.
SELECT
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts) AS raw_carts,
  (SELECT COUNT(DISTINCT name) FROM clean_checkouts)   AS clean_carts,
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts) -
  (SELECT COUNT(DISTINCT name) FROM clean_checkouts)   AS excluded;

-- C2. Rule 1 by quantity. Expect 12, 10, 9 and 8 (one cart each) and 25 carts at exactly 6.
SELECT lineitem_quantity, COUNT(DISTINCT name) AS carts
FROM shopify_checkouts WHERE lineitem_quantity > 5
GROUP BY lineitem_quantity ORDER BY lineitem_quantity DESC;

-- C3. What the largest flagged carts hold. Expect #174745190401: 12 GAME of PHONES + 12 expansions ($300).
SELECT name, lineitem_name, lineitem_quantity, lineitem_price,
       lineitem_quantity * lineitem_price AS line_total, created_at
FROM shopify_checkouts
WHERE name IN (SELECT name FROM shopify_checkouts WHERE lineitem_quantity > 5)
ORDER BY lineitem_quantity DESC, name;

-- C4. Rule 2's carts and their timing. Expect one email, 6 carts, each one Mesa Hex Tile,
--     all opened 2026-08-15 between 05:27:30 and 05:28:33 (63 seconds).
SELECT email, name, created_at, lineitem_name, lineitem_quantity
FROM shopify_checkouts
WHERE email IN (
  SELECT email FROM shopify_checkouts WHERE email IS NOT NULL
  GROUP BY email HAVING COUNT(DISTINCT name) > 5)
ORDER BY email, created_at;

-- C5. Rules tested and rejected: each matches 0 carts. Expect 0, 0, 0, 0.
SELECT
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts WHERE email IS NULL OR email = '') AS no_email,
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts WHERE subtotal = 0)                AS zero_subtotal,
  (SELECT COUNT(*) FROM (SELECT email FROM shopify_checkouts WHERE email IS NOT NULL
                         GROUP BY email HAVING COUNT(DISTINCT billing_country) > 1))     AS multi_country_emails,
  (SELECT COUNT(*) FROM (SELECT name FROM shopify_checkouts WHERE lineitem_sku <> ''
                         GROUP BY name, lineitem_sku HAVING COUNT(*) > 1))               AS repeated_sku_in_cart;

-- C6. Segments of the people behind the carts (course query). Expect Risky = the flagged emails.
WITH email_stats AS (
  SELECT email,
         COUNT(DISTINCT name)            AS cart_count,
         MAX(lineitem_quantity)          AS max_qty,
         COUNT(DISTINCT billing_country) AS country_count
  FROM shopify_checkouts
  WHERE email IS NOT NULL
  GROUP BY email
),
segmented AS (
  SELECT email, cart_count,
         CASE WHEN max_qty > 5 OR cart_count > 5 OR country_count > 1 THEN 'Risky'
              WHEN cart_count >= 2 THEN 'Repeat real'
              ELSE 'Real (one-time)' END AS segment
  FROM email_stats
)
SELECT segment, COUNT(*) AS customers, SUM(cart_count) AS carts,
       ROUND(100.0 * SUM(cart_count) / (SELECT COUNT(DISTINCT name) FROM shopify_checkouts), 1) AS pct_of_all_carts
FROM segmented
GROUP BY segment
ORDER BY customers DESC;

-- =====================================================================
-- PART D · The real abandonment rate (section 4.3)
-- This export holds only carts that never finished, so the honest rate is
-- abandoned ÷ (abandoned + completed), for the same month on both sides.
-- =====================================================================

-- D1. Naive vs adjusted. Expect 92.3% and 26.4% (33 clean August carts against 92 orders).
SELECT 'Naive (mismatched windows)' AS metric,
       (SELECT COUNT(DISTINCT name) FROM shopify_checkouts) AS carts,
       (SELECT COUNT(DISTINCT order_name) FROM shopify_orders) AS orders,
       ROUND(100.0 * (1 -
         (SELECT COUNT(DISTINCT order_name) FROM shopify_orders) * 1.0 /
         (SELECT COUNT(DISTINCT name) FROM shopify_checkouts)), 1) AS abandonment_pct
UNION ALL
SELECT 'Adjusted (August 2026, clean)',
       (SELECT COUNT(DISTINCT name) FROM clean_checkouts WHERE substr(created_at, 1, 7) = '2026-08'),
       (SELECT COUNT(DISTINCT order_name) FROM shopify_orders),
       ROUND(100.0 *
         (SELECT COUNT(DISTINCT name) FROM clean_checkouts WHERE substr(created_at, 1, 7) = '2026-08') /
         ((SELECT COUNT(DISTINCT name) FROM clean_checkouts WHERE substr(created_at, 1, 7) = '2026-08') +
          (SELECT COUNT(DISTINCT order_name) FROM shopify_orders)), 1);

-- D2. Which fix did the work. Expect window only (bots still in): 39 carts, 29.8%.
--     The window takes 92.3% → 29.8%; removing the 6 August bot carts takes it to 26.4%.
SELECT COUNT(DISTINCT name) AS aug_carts_with_bots,
       ROUND(100.0 * COUNT(DISTINCT name) / (COUNT(DISTINCT name) + 92), 1) AS window_only_pct
FROM shopify_checkouts
WHERE substr(created_at, 1, 7) = '2026-08';

-- D3. Sensitivity: Rule 1 at > 6 instead of > 5. Expect 10 carts excluded and the adjusted rate still 26.4%,
--     because all 6 flagged August carts come from Rule 2.
SELECT
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts
   WHERE name IN (SELECT name FROM shopify_checkouts WHERE lineitem_quantity > 6)
      OR email IN (SELECT email FROM shopify_checkouts WHERE email IS NOT NULL
                   GROUP BY email HAVING COUNT(DISTINCT name) > 5)) AS excluded_at_gt6,
  (SELECT COUNT(DISTINCT name) FROM shopify_checkouts
   WHERE substr(created_at, 1, 7) = '2026-08'
     AND (lineitem_quantity > 5
          OR email IN (SELECT email FROM shopify_checkouts WHERE email IS NOT NULL
                       GROUP BY email HAVING COUNT(DISTINCT name) > 5))) AS flagged_in_august;
