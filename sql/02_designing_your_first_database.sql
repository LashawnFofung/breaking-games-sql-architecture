-- 02_designing_your_first_database.sql — Project 2: Designing Your First Database
-- Question:  How do six unlinked tables become one model, and which products should Mike reprint for the holidays?
-- Decision:  Print heavy, print light or don't print, per product (Holiday Game Plan sections 2.1–2.5).
-- Tables:    shopify_sales, referrals → dim_product, fact_product_performance
-- Period:    shopify_sales and referrals have no dates (D-06). Rankings cover an unknown period.
-- Depends:   D-01, D-03, D-05, D-14, D-15. Decision IDs refer to docs/design-decisions.md.
-- Run on a working copy, never on data/breaking_games.db (D-13). Run top to bottom once, then press Write Changes (Cmd+S).
-- Expected results recorded 2026-12-12.

-- =====================================================================
-- PART A · Build dim_product (sections 2.1 and 2.2, D-03)
-- One row per product, a synthetic product_id, and a slug for matching web traffic.
-- =====================================================================

DROP TABLE IF EXISTS dim_product;

CREATE TABLE dim_product (
    product_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    product_title TEXT NOT NULL,
    product_slug  TEXT,
    category      TEXT          -- planned: a genre (Strategy, Party, Family, Other), filled later
);

INSERT INTO dim_product (product_title)
SELECT DISTINCT product_title FROM shopify_sales;

-- Check: expect 116 rows, IDs 1–116 (running the INSERT twice doubles this to 232)
SELECT COUNT(*) AS products, MIN(product_id), MAX(product_id) FROM dim_product;

-- =====================================================================
-- PART B · Slugs (D-14)
-- The course formula (LOWER + REPLACE of spaces, colons and asterisks) matched only 45 of 116
-- products to a real /products/<slug> page. B1 cleans the formula (69 match); B2 hand-maps
-- 15 titles whose page uses a shorter name (83 match).
-- =====================================================================

-- B1. Cleaner formula: keep the name before " | ", drop punctuation, treat " - " as a space,
--     collapse double hyphens.
UPDATE dim_product SET product_slug =
  REPLACE(REPLACE(REPLACE(
  LOWER(TRIM(
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
      CASE WHEN INSTR(product_title, ' | ') > 0
           THEN SUBSTR(product_title, 1, INSTR(product_title, ' | ') - 1)
           ELSE product_title END,
    '''', ''), '!', ''), '(', ''), ')', ''), ',', ''), '+', ''), ':', ''), '*', ''), '.', ''), '&', 'and'), ' - ', ' ')
  )),
  ' ', '-'), '--', '-'), '--', '-');

-- B2. Hand-fixes: title → the real page slug in referrals.
UPDATE dim_product SET product_slug = CASE product_title
  WHEN 'Dwellings of Eldervale 2nd Edition: Standard' THEN 'dwellings-of-eldervale-standard-edition-element'
  WHEN 'Klask (First Edition)' THEN 'klask'
  WHEN 'Letter Tycoon: Mensa Select Word-Building Strategy Game for Families and Friends, Ages 10+, 2-5 Players' THEN 'letter-tycoon'
  WHEN 'Sparkle*Kitty Nights | Party Game Pattern Recognition Card Games | 3-8 Players' THEN 'sparkle-kitty-nights'
  WHEN 'Sparkle*Kitty | Family-Friendly Pattern Recognition Card Games | 3-8 Players' THEN 'sparkle-kitty'
  WHEN 'Shadow*Kitty | Family-Friendly Set Collection Board Game | 3-8 Players' THEN 'shadow-kitty'
  WHEN 'Suddenly Drunk''s Box of Bad Ideas' THEN 'suddenly-drunk-box-of-bad-ideas'
  WHEN 'Billionaire Banshee - Fun Party Game for Adults - Perfect Icebreaker for Social Gatherings, Great for Friends & Couples, 2-10 Players' THEN 'billionaire-banshee'
  WHEN 'Rise of Tribes - Standard Edition' THEN 'rise-of-tribes'
  WHEN 'Rise of Tribes - Deluxe Upgrade (Base Game Required)' THEN 'rise-of-tribes-deluxe-upgrade'
  WHEN 'Flick Wars - Tabletop Dexterity Combat Game with 3D Terrain' THEN 'flick-wars'
  WHEN 'The Mandela Effect Game' THEN 'mandela-effect-game'
  WHEN 'The King''s Abbey *KickStarter Limited Edition' THEN 'the-kings-abbey-kickstarter'
  WHEN 'Convert: The Game' THEN 'convert'
  WHEN 'Keep Calm! | Hilarious Party Game for Friends and Family | Ideal for Game Night | Ages 17+, 3-8 Players' THEN 'keep-calm-the-game'
  ELSE product_slug END;

-- Six possible pairs are NOT mapped until confirmed (see D-14): the LEGENDARY and DELUXE Upgrade Kits,
-- the Minotaur and Shapeshifter Mercenary Mini Expansions, Real Life Holiday Bingo, Pairs: Wild West.

-- B3. Check: expect 83 products with a matching product page
SELECT COUNT(*) AS products_with_a_page
FROM dim_product
WHERE product_slug IN (
    SELECT SUBSTR(landing_page, INSTR(landing_page, '/products/') + 10)
    FROM referrals
    WHERE landing_page LIKE '%/products/%'
);

-- =====================================================================
-- PART C · Link shopify_sales to dim_product (section 2.1)
-- ALTER TABLE runs once per working copy; a second run errors with "duplicate column name".
-- =====================================================================

ALTER TABLE shopify_sales ADD COLUMN product_id INTEGER;

UPDATE shopify_sales
SET product_id = (
    SELECT product_id FROM dim_product
    WHERE dim_product.product_title = shopify_sales.product_title
);

-- Check: expect 0 unlinked rows
SELECT COUNT(*) AS unlinked FROM shopify_sales WHERE product_id IS NULL;

-- The first JOIN (section 2.1): expect the LEGENDARY Upgrade Kit on top at $28,190.64
SELECT ss.product_id, dp.product_title, ss.net_items_sold, ss.total_sales
FROM shopify_sales ss
INNER JOIN dim_product dp ON ss.product_id = dp.product_id
ORDER BY ss.total_sales DESC
LIMIT 5;

-- =====================================================================
-- PART D · Connect the journey (section 2.3)
-- Each query rolls referrals up to one row per product page first: the same product appears
-- under several URLs (/products/x and /collections/.../products/x).
-- =====================================================================

-- D1. Products with sales but mysterious origins. Expect 30 products, $48,039.26.
WITH product_traffic AS (
    SELECT SUBSTR(landing_page, INSTR(landing_page, '/products/') + 10) AS slug,
           SUM(pageviews) AS pageviews
    FROM referrals
    WHERE landing_page LIKE '%/products/%'
    GROUP BY slug
)
SELECT dp.product_title, ss.net_items_sold, ss.total_sales
FROM dim_product dp
JOIN shopify_sales ss ON ss.product_id = dp.product_id
LEFT JOIN product_traffic pt ON pt.slug = dp.product_slug
WHERE ss.total_sales > 0
  AND pt.slug IS NULL
ORDER BY ss.total_sales DESC;

-- D2. Products with traffic but no sales. Expect 164 product pages, 57,078 pageviews.
WITH product_traffic AS (
    SELECT SUBSTR(landing_page, INSTR(landing_page, '/products/') + 10) AS slug,
           SUM(pageviews) AS pageviews,
           SUM(checkout_sessions) AS checkout_sessions
    FROM referrals
    WHERE landing_page LIKE '%/products/%'
    GROUP BY slug
)
SELECT pt.slug, pt.pageviews, pt.checkout_sessions
FROM product_traffic pt
LEFT JOIN dim_product dp   ON dp.product_slug = pt.slug
LEFT JOIN shopify_sales ss ON ss.product_id = dp.product_id
WHERE ss.product_id IS NULL OR ss.total_sales = 0
ORDER BY pt.pageviews DESC;

-- D3. The full story. Expect 116 rows; Dwellings of Eldervale 2nd Edition: Standard has
--     133,861 pageviews and 564.8 per unit sold.
WITH product_traffic AS (
    SELECT SUBSTR(landing_page, INSTR(landing_page, '/products/') + 10) AS slug,
           SUM(pageviews) AS pageviews
    FROM referrals
    WHERE landing_page LIKE '%/products/%'
    GROUP BY slug
)
SELECT dp.product_title,
       ss.total_sales,
       ss.net_items_sold,
       COALESCE(pt.pageviews, 0) AS total_pageviews,
       ROUND(1.0 * pt.pageviews / NULLIF(ss.net_items_sold, 0), 1) AS pageviews_per_unit
FROM dim_product dp
JOIN shopify_sales ss ON ss.product_id = dp.product_id
LEFT JOIN product_traffic pt ON pt.slug = dp.product_slug
ORDER BY ss.total_sales DESC;

-- =====================================================================
-- PART E · Product performance leaderboard (section 2.4, D-05)
-- "aov" here is revenue per unit (average selling price): shopify_sales has no order count.
-- Ranking by net_sales gives the same 25 products in the same order (D-01).
-- Expect 25 rows: LEGENDARY Upgrade Kit first ($28,190.64, 396 units, $71.19), Trellis 25th.
-- =====================================================================

SELECT RANK() OVER (ORDER BY SUM(total_sales) DESC) AS revenue_rank,
       product_title,
       ROUND(SUM(total_sales), 2) AS total_sales,
       SUM(net_items_sold) AS net_items_sold,
       ROUND(SUM(total_sales) / SUM(net_items_sold), 2) AS aov
FROM shopify_sales
GROUP BY product_title
HAVING SUM(net_items_sold) > 0 AND SUM(total_sales) > 0
ORDER BY revenue_rank
LIMIT 25;

-- =====================================================================
-- PART F · Summary table: fact_product_performance (D-15)
-- One row per product with the numbers Mike's reorder questions need, so later
-- questions read one table instead of repeating the three-table join.
-- =====================================================================

DROP TABLE IF EXISTS fact_product_performance;

CREATE TABLE fact_product_performance AS
SELECT
    dp.product_id,
    dp.product_title,

    -- Sales side: the anchor numbers for the reorder call
    COALESCE(ss.total_sales, 0)    AS total_sales,
    COALESCE(ss.net_items_sold, 0) AS net_items_sold,
    ROUND(ss.total_sales / NULLIF(ss.net_items_sold, 0), 2) AS aov,

    -- Traffic side: visits to this product's own page (exact match, D-14)
    COALESCE((
        SELECT SUM(r.pageviews) FROM referrals r
        WHERE r.landing_page = '/products/' || dp.product_slug
    ), 0) AS total_pageviews,

    -- Traffic by source: Facebook vs everything else
    COALESCE((
        SELECT SUM(r.pageviews) FROM referrals r
        WHERE r.landing_page = '/products/' || dp.product_slug
          AND r.referrer = 'facebook'
    ), 0) AS facebook_pageviews,

    -- How much of that traffic reached checkout
    COALESCE((
        SELECT SUM(r.checkout_sessions) FROM referrals r
        WHERE r.landing_page = '/products/' || dp.product_slug
    ), 0) AS checkout_sessions

FROM dim_product dp
LEFT JOIN shopify_sales ss ON ss.product_id = dp.product_id;

-- Check: expect 116 rows; row 2 is Dwellings of Eldervale 2nd Edition: Standard with
-- 133,771 pageviews, 87,087 from Facebook and 215 checkout sessions.
SELECT COUNT(*) FROM fact_product_performance;
SELECT * FROM fact_product_performance ORDER BY total_sales DESC LIMIT 3;

-- =====================================================================
-- PART G · Reorder recommendation (section 2.5, D-05)
-- Traffic rides along as context but never decides a bucket: a 0 can mean "page not matched".
-- =====================================================================

-- G1. Print heavy: the top 10 by revenue. Together 62.7% of all sales ($100,050.99 of $159,612.11).
SELECT product_title, total_sales, net_items_sold, aov, total_pageviews
FROM fact_product_performance
WHERE total_sales > 0
ORDER BY total_sales DESC
LIMIT 10;

-- G2. Print light: ranks 11–15 ($2,266.66 to $2,776.77).
SELECT product_title, total_sales, net_items_sold, aov, total_pageviews
FROM fact_product_performance
WHERE total_sales > 0
ORDER BY total_sales DESC
LIMIT 5 OFFSET 10;

-- G3. Don't print: the 10 weakest revenue lines. Five are not games ($0 gift tag and bow,
--     replacement parts, a postcard refill, a promo card); the three cut games are Play2Read titles.
SELECT product_title, total_sales, net_items_sold, total_pageviews
FROM fact_product_performance
ORDER BY total_sales ASC
LIMIT 10;
