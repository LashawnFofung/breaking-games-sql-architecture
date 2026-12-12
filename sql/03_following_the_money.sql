-- 03_following_the_money.sql — Project 3: Following the Money
-- Question:  Did the Meta ads work, and where should the Q4 ad budget go?
-- Decision:  Keep, cut or start each campaign; which channels get freed budget (Holiday Game Plan 3.1–3.3).
-- Tables:    referrals, meta_campaigns, dim_product, shopify_sales → dim_referrer
-- Period:    referrals has no dates; Meta reports one total for Jan 2025 – Sep 2026 (D-06).
--            Spend and traffic are compared at the channel level only (D-07).
-- Depends:   D-02, D-07, D-08, D-14. Run 02_designing_your_first_database.sql first.
-- Run on a working copy, never on data/breaking_games.db (D-13). Press Write Changes (Cmd+S) after Part A.
-- Expected results recorded 2026-12-12.

-- =====================================================================
-- PART A · Build dim_referrer: the channel taxonomy (D-08)
-- =====================================================================

DROP TABLE IF EXISTS dim_referrer;

CREATE TABLE dim_referrer (
    referrer     TEXT PRIMARY KEY,
    channel      TEXT,
    channel_type TEXT
);

-- One row per distinct referrer. The 2,167 blank referrers are stored as NULL and become 'direct'.
INSERT INTO dim_referrer (referrer)
SELECT DISTINCT COALESCE(NULLIF(referrer, ''), 'direct') FROM referrals;

-- 1. Direct: no referring site recorded
UPDATE dim_referrer SET channel = 'Direct', channel_type = 'Owned'
WHERE referrer = 'direct';

-- 2. Paid Social (Meta): the only channel with spend data
UPDATE dim_referrer SET channel = 'Paid Social (Meta)', channel_type = 'Paid'
WHERE referrer IN ('facebook', 'instagram', 'meta', 'internalfb');

-- 3. Organic Search: search engines and AI assistants (exact names, so googlesyndication stays out)
UPDATE dim_referrer SET channel = 'Organic Search', channel_type = 'Organic'
WHERE referrer IN ('google', 'bing', 'duckduckgo', 'brave', 'yahoo!', 'yandex',
                   'ecosia', 'qwant', 'chatgpt', 'perplexity',
                   'baidu', 'naver', 'startpage', 'seznam', 'ask', 'aol');

-- 4. Community & Creators: board-game communities, creators, events and social sites
UPDATE dim_referrer SET channel = 'Community & Creators', channel_type = 'Organic'
WHERE referrer IN ('boardgamegeek', 'youtube', 'mapyourshow', 'printplaygames',
                   'boardgamearena', 'rafalreyzer', 'gencon', 'reddit', 'mensamindgames',
                   'boardlife', 'kickstarter', 'linktr', 'tabletopbellhop', 'tiktok',
                   'linkedin', 'pinterest', 'cardboardedison', 'uncleandytoys',
                   'twitter', 'threads', 'bsky', 'bgg', 'tabletop', 'tabletopgamesblog', 'tabletopia');

-- 5. Owned (Email + Game Sites): email providers and Breaking Games' own game sites
UPDATE dim_referrer SET channel = 'Owned (Email + Game Sites)', channel_type = 'Owned'
WHERE referrer IN ('gmail', 'klaviyo', 'office', 'outlook.com', 'deref-gmx', 'gmx',
                   'dwellingsofeldervaleshop', 'poopthegame', 'mixtapethegame')
   OR referrer LIKE '%mail%';

-- 6. Other Paid (Google Ad Network): paid Google traffic with no cost data
UPDATE dim_referrer SET channel = 'Other Paid (Google Ad Network)', channel_type = 'Paid'
WHERE referrer IN ('googlesyndication', 'syndicatedsearch');

-- 7. Excluded: spam, bots and internal tools, all with zero checkouts
UPDATE dim_referrer SET channel = 'Excluded (Spam, Bots & Internal)', channel_type = 'Other'
WHERE referrer IN ('admagic', 'trafficheap', 'shopifybooster', 'sheet2site-staging',
                   'robots', 'clickup', 'force');

-- 8. Other: catch-all for the long tail (always last). Includes shopify, tenereteam and rapidand,
--    which have real checkouts, and gift registries such as mywishlist and giftful.
UPDATE dim_referrer SET channel = 'Other', channel_type = 'Other'
WHERE channel IS NULL;

-- A1. Check: expect 470 referrers, 0 unmapped
SELECT COUNT(*) AS referrers, SUM(channel IS NULL) AS unmapped FROM dim_referrer;

-- A2. Course verification: pageviews by channel. Expect 8 rows; Other = 2,695 pageviews (0.3%).
SELECT dr.channel, dr.channel_type, SUM(r.pageviews) AS pageviews
FROM referrals r
JOIN dim_referrer dr
  ON dr.referrer = COALESCE(NULLIF(r.referrer, ''), 'direct')
GROUP BY dr.channel, dr.channel_type
ORDER BY pageviews DESC;

-- A3. What's left in Other (expect 399 referrers, 2,695 pageviews)
SELECT COUNT(DISTINCT dr.referrer) AS referrers_in_other, SUM(r.pageviews) AS pageviews_in_other
FROM referrals r
JOIN dim_referrer dr
  ON dr.referrer = COALESCE(NULLIF(r.referrer, ''), 'direct')
WHERE dr.channel = 'Other';

-- =====================================================================
-- PART B · Channel breakdown (section 3.1)
-- Spend exists only for Meta: spend and cost columns are NULL (blank), never $0, elsewhere.
-- Conversion rate = checkout sessions started ÷ pageviews, not completed sales.
-- =====================================================================

-- B1. One row per channel. Expect Paid Social (Meta): 250,618 pageviews, 553 checkouts, 0.22%,
--     $98,542.56, $0.3932 per pageview, $178.20 per checkout session; Organic Search 0.50%.
WITH channel_traffic AS (
    SELECT dr.channel,
           SUM(r.pageviews)         AS pageviews,
           SUM(r.checkout_sessions) AS checkouts
    FROM referrals r
    JOIN dim_referrer dr
      ON dr.referrer = COALESCE(NULLIF(r.referrer, ''), 'direct')
    GROUP BY dr.channel
),
meta_spend AS (
    SELECT ROUND(SUM(spend_usd), 2) AS spend FROM meta_campaigns
)
SELECT ct.channel,
       ct.pageviews,
       ct.checkouts,
       ROUND(100.0 * ct.checkouts / NULLIF(ct.pageviews, 0), 2) AS conversion_rate_pct,
       CASE WHEN ct.channel = 'Paid Social (Meta)' THEN ms.spend END AS spend,
       CASE WHEN ct.channel = 'Paid Social (Meta)'
            THEN ROUND(ms.spend / NULLIF(ct.pageviews, 0), 4) END AS cost_per_pageview,
       CASE WHEN ct.channel = 'Paid Social (Meta)'
            THEN ROUND(ms.spend / NULLIF(ct.checkouts, 0), 2) END AS cost_per_checkout_session
FROM channel_traffic ct
CROSS JOIN meta_spend ms
ORDER BY ct.pageviews DESC;

-- B2. Rank channels by checkout efficiency (course query). Don't rank the catch-all "Other".
SELECT dr.channel,
       SUM(r.pageviews) AS pageviews,
       SUM(r.checkout_sessions) AS checkouts,
       ROUND(100.0 * SUM(r.checkout_sessions) / NULLIF(SUM(r.pageviews), 0), 3) AS conv_pct
FROM referrals r
JOIN dim_referrer dr ON COALESCE(NULLIF(r.referrer, ''), 'direct') = dr.referrer
GROUP BY dr.channel
HAVING SUM(r.pageviews) > 100
ORDER BY conv_pct DESC;

-- B3. Where Facebook traffic lands: Paid Social (Meta) pageviews per product page, next to sales.
--     Exact page match (D-14), so sibling pages aren't credited to the base game.
--     Expect Dwellings of Eldervale 2nd Edition: Standard first with 95,934, 42% of the 226,817
--     Paid Social pageviews that land on any product page.
SELECT dp.product_title,
       SUM(r.pageviews)                      AS fb_pageviews,
       COALESCE(ss.net_items_sold, 0)        AS units_sold,
       COALESCE(ROUND(ss.total_sales, 2), 0) AS revenue
FROM dim_product dp
JOIN referrals r
  ON r.landing_page = '/products/' || dp.product_slug
JOIN dim_referrer dr
  ON dr.referrer = COALESCE(NULLIF(r.referrer, ''), 'direct')
LEFT JOIN shopify_sales ss ON ss.product_id = dp.product_id
WHERE dr.channel = 'Paid Social (Meta)'
GROUP BY dp.product_id, dp.product_title, ss.net_items_sold, ss.total_sales
HAVING SUM(r.pageviews) > 100
ORDER BY fb_pageviews DESC
LIMIT 15;

-- =====================================================================
-- PART C · Meta campaign ROI (section 3.2, D-02)
-- cost_per_result is only comparable within one result_indicator.
-- =====================================================================

-- C1. Query 1, most efficient (lowest cost per result). Its top 5 are traffic and reach campaigns;
--     the cheapest purchase campaigns are rows 7 and 8 ($59.84 and $61.52).
SELECT campaign_name, delivery_status, spend_usd, results, result_indicator,
       ROUND(cost_per_result, 2) AS cost_per_result_usd
FROM meta_campaigns
WHERE results IS NOT NULL AND results > 0
  AND delivery_status IN ('active', 'inactive')
ORDER BY cost_per_result ASC
LIMIT 10;

-- C2. Query 2, highest CTR (ctr_link is already a percent).
SELECT campaign_name, impressions, link_clicks, ROUND(ctr_link, 3) AS ctr_pct, spend_usd
FROM meta_campaigns
WHERE impressions > 1000 AND ctr_link IS NOT NULL
ORDER BY ctr_link DESC
LIMIT 10;

-- C3. Query 3, highest volume (compare only within the same objective).
SELECT campaign_name, spend_usd, results, result_indicator, ROUND(cost_per_result, 2) AS cost_per_result_usd
FROM meta_campaigns
WHERE results IS NOT NULL AND results > 0
ORDER BY results DESC
LIMIT 10;

-- C4. Query 4, campaigns to cut. Expect DA | Sales, DA | Sales | ATC, MoF Non Dynamic Product Specific,
--     Restock Only, All Games, then Doomed Heavy.
SELECT campaign_name, delivery_status, spend_usd, impressions, link_clicks, results,
       ROUND(cost_per_result, 2) AS cost_per_result_usd
FROM meta_campaigns
WHERE spend_usd > 100
  AND (
        (results IS NULL OR results = 0)
     OR (cost_per_result > 100)
     OR (ctr_link < 0.1 AND impressions > 10000)
  )
ORDER BY spend_usd DESC;

-- C5. Spend by objective (awareness vs conversion). Blank objective: 28 campaigns, $22,126.16, all of it from four campaigns.
SELECT result_indicator, COUNT(*) AS n_campaigns, ROUND(SUM(spend_usd), 2) AS total_spend,
       ROUND(AVG(cost_per_result), 2) AS avg_cost_per_result
FROM meta_campaigns
GROUP BY result_indicator;

-- =====================================================================
-- PART D · Q4 money math (section 3.3)
-- =====================================================================

-- D1. Spend freed by the Cut pile (the first five rows of C4). Expect $24,654.45; all five are inactive.
SELECT ROUND(SUM(spend_usd), 2) AS freed, SUM(delivery_status = 'active') AS still_active
FROM meta_campaigns
WHERE campaign_name IN ('DA | Sales',
                        'DA | Sales | ATC',
                        '*DA | Sales | MoF | Non Dynamic | Product Specific',
                        '* DA | Sales | Advantage Plus | Restock Only',
                        '*DA | Sales | All Games');

-- D2. August 2026 average order value, for comparison with cost per purchase. Expect $44.11.
SELECT ROUND(SUM(total_sales) / COUNT(DISTINCT order_name), 2) AS aov_aug_2026
FROM shopify_orders;
