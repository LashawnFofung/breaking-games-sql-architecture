# Retro

What each project taught me, and the rule it adds. A lesson only counts once it changes something: a new line in [`../CLAUDE.md`](../CLAUDE.md), a decision, or the way I start the next project.

## How Each Entry Works

| Field | What goes in it |
|---|---|
| What went well | Keep doing it |
| What went wrong | The specific moment, not a general feeling |
| Rule it adds | The exact line added to `CLAUDE.md` or `design-decisions.md`, with the date |
| Do differently next time | One change, not five |

## Project 1 — Getting Into Breaking Games' Raw Data

- **What went well:** Asking which decision the data drives before running any query. No blockers: the course documents were accessible and SQLite and DB Browser set up without problems.
- **What went wrong:** Nothing blocked the work. Near misses instead: two course queries would have reached Mike misleading as written. The units top 10 includes two $0 gift-wrap items, and the "average results per campaign" mixes reach with purchases.
- **Rule it adds:** Count checkouts with `COUNT(DISTINCT name)` (added to `CLAUDE.md` 2026-11-10, after 1,579 rows turned out to be 1,197 checkouts). Exclude $0 items from unit rankings, and check spend before reading a blank Meta result as "never ran" (both added to `CLAUDE.md` 2026-11-14).
- **Do differently next time:** Ask the mentor what period `shopify_sales` covers in the first live session. It's still open and blocks any "this season" claim.

## Project 2 — Designing Your First Database

- **What went well:** Checking the course's slug formula against the real page URLs before trusting it. It matched only 45 of 116 products; cleaning and hand-mapping brought that to 83, and the "sales with no traffic" list stopped hiding 9 of the top 10 sellers.
- **What went wrong:** Running the `dim_product` INSERT twice doubled the table to 232 rows. Later, `fact_product_performance` was built but never written to disk, so it was missing when I reopened the database.
- **Rule it adds:** Build scripts start with `DROP TABLE IF EXISTS` so they're safe to re-run; after building a table, save (Write Changes) and confirm the row count after reopening; match product pages exactly, never with `LIKE '%slug%'` (all added to `CLAUDE.md` 2026-12-12).
- **Do differently next time:** Save and reopen the database at the end of each section, not only at the end of the session.

## Project 3 — Following the Money

- **What went well:** Finding where the money wasn't working. Four Meta campaigns spent $22,126 with no result recorded, and organic search converted at more than twice Meta's rate. Turning that into a Q4 plan that moves $24,654.45 to stronger channels, with no new budget, felt like real analyst work, not just running queries.
- **What went wrong:** My first version of 3.2 used my own ranking instead of the course's queries, and had to be redone once the lesson's Query 1 and Query 4 were in front of me. The first channel taxonomy also left 2,998 pageviews in "Other", including search engines and email providers I had missed.
- **Rule it adds:** Blank referrers are NULL in this database, so group them with `COALESCE(NULLIF(referrer, ''), 'direct')`; match referrers by exact name (google vs googlesyndication); judge the "Other" channel by its pageviews, not by how many referrers it holds (added to `CLAUDE.md` 2026-12-12).
- **Do differently next time:** Read the lesson's own queries before writing mine, then add my checks on top of theirs.

**Skill I leveled up on:** connecting data that was never designed to connect. None of the six tables shared an ID, so I built my own links: `dim_product` with curated slugs to tie sales to web traffic, and a `dim_referrer` taxonomy that sorted 470 messy referrers into eight channels. Once the data was connected, I could learn what actually sells and where buyers come from.

**Hardest part:** setting up the database so the analysis could be trusted. The slug formula, duplicate rows and an unsaved table taught me to check every step's output, make scripts safe to re-run, and save before moving on.

## Project 4 — Cart Abandonment

- **What went well:** The moment the scary number fell apart. Mike's 92.3% dropped to 26.4% once both sides covered August 2026 and the bots were out, and nobody's shopping behavior changed, only the way it was counted. The bot I found also explained the 3–6 AM bump I had flagged in my first look: one email opened six identical carts in 63 seconds at 5:27 AM.
- **What went wrong:** My own Step 1 quantity threshold (10 or more) was too strict. It would have caught 2 carts and missed the 25 carts stuck at exactly 6 copies. I had set it from the maximum quantity without looking at how quantities were spread.
- **Rule it adds:** Divide abandoned carts by abandoned plus completed, for the same month on both sides; a blank subtotal means "another line of a bigger cart", not an empty cart; remove a flagged cart whole, never line by line (all added to `CLAUDE.md` 2026-12-22).
- **Do differently next time:** Look at how a signal is spread (the quantity values) before fixing its threshold, without looking at the outcome it will change.

**Skill I leveled up on:** testing whether a number can be trusted before using it. I wrote my bot rules before counting, built a `clean_checkouts` view so the filter applies to every query automatically, and checked that the result held up when the rules changed. My rules and the course's both landed on 26.4%, so the finding wasn't something I had tuned the rules to produce.

## Project 5 — Holiday Dashboard

- **What went well:** The dashboard came together on one page and told a story instead of just showing numbers: the honest 26.4% next to the 92.3% everyone first believed, and my own ★ KPI, Meta cost per checkout at $178.20, which connected four projects to one Q4 decision.
- **What went wrong:** My first findings overclaimed. I called the best Meta campaign "profitable" though it costs more per purchase than the average order, and described "virtually no repeat customers" when the data only shows repeat carts.
- **Rule it adds:** Before a sentence goes on the page, ask "what would Shari push back on?" and check the claim against the database; dashboards read only from the `dashboard_*` objects and show an "as of" date (added to `CLAUDE.md` 2026-12-25).
- **Do differently next time:** Draft the findings straight from the queries, with each number's limit beside it, instead of writing the story first and checking it afterwards.

**Skill I leveled up on:** deciding what to leave out. After four projects I had dozens of findings; cutting them to five numbers and three sentences, each tied to a decision, was harder than any query. On the technical side, I can now explain when a reporting table should be a frozen snapshot and when it should be a live view.

**Hardest part:** making every claim defensible, and pushing through by checking each sentence against the data.

## Final Retro

- **What I'd change:** Ask the mentor the data-period questions in week one. Not knowing what period `shopify_sales` and `referrals` cover limited every revenue and channel claim to the end.
- **What I'd build with two more weeks:** UTM-based attribution linking orders to campaigns, so spend and sales meet at the campaign level instead of the channel level; and the order and checkout title map, so product-level abandonment is exact.
- **The decision I'd revisit first, and what would trigger it:** D-07 (channel-level attribution), as soon as orders carry UTM tags. Then the $178.20 per checkout becomes a true cost per purchase, and the Q4 budget split can be checked campaign by campaign.
