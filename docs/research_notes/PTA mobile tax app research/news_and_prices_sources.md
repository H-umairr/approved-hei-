# Free, public sources for a "Mobile News" feed and "Mobile Prices in Pakistan" section (as of 3 Dec 2026)

Method note: every feed URL marked "tested" was fetched with curl on 2026-12-03 (desktop browser User-Agent). Status code, item count and newest-item date are from that test. Terms quotes come from the publishers' own pages. Where a test URL is the citation, the URL itself is the source.

## 1. Pakistani tech/news RSS feeds (ProPakistani, PhoneWorld, TechJuice, MangoBaaz, Dawn, Express Tribune, Business Recorder, Geo/The News, GSMArena): exact working feed URLs, fields, update frequency, terms, robots.txt

### Takeaway
Every Pakistani outlet checked publishes a working public RSS 2.0 feed, and the ones that matter for phones, PTA and tax update several times a day. The useful category feeds are ProPakistani `tech-and-telecom`, PhoneWorld `news/devices`, `news/telecom-news` and `tag/pta`, TechJuice `mobile` and `telecom`, Dawn `tech`/`business`, Tribune `technology`/`business`, and BR `technology`/`latest-news`. None of these publishers' terms grants an aggregation licence. All of them reserve rights or ban republication without written permission. Showing headline, short excerpt, thumbnail and a link out (never full text) is the usual feed-reader practice and the lowest-risk use, but it is not explicitly permitted by any of them. For a commercial or ad-supported app, written permission is the clean route.

### Cited Findings

**ProPakistani (WordPress)**
- Main feed `https://propakistani.pk/feed/`: tested 200, `application/rss+xml`, 10 items, newest 03 Dec 2026 07:06 UTC. — [ProPakistani feed](https://propakistani.pk/feed/)
- Category feed **`https://propakistani.pk/category/tech-and-telecom/feed/`**: tested 200, 10 items, newest 03 Dec 2026 06:59 UTC. The category slug is `tech-and-telecom`, found in the homepage navigation. Other top-level categories are automobile, business, international, sports and others. — [ProPakistani Tech & Telecom feed](https://propakistani.pk/category/tech-and-telecom/feed/)
- These guessed slugs return **404**: `/category/telecom/feed/`, `/category/technology/feed/`, `/category/mobile-phones/feed/`, `/category/smartphones/feed/`, `/tag/pta-tax/feed/`. — tested [propakistani.pk/category/telecom/feed/](https://propakistani.pk/category/telecom/feed/)
- `https://propakistani.pk/tag/pta/feed/` returns 200 but is **stale**: lastBuildDate 21 Jan 2019, so do not use it. Search feeds (`?s=pta+tax&feed=rss2`, `/search/pta+tax/feed/rss2/`) return a "Page Not Found" channel title and are unreliable. — tested [propakistani.pk/tag/pta/feed/](https://propakistani.pk/tag/pta/feed/)
- Item fields: `title`, `link`, `comments`, `dc:creator`, `pubDate`, multiple `category`, `guid` (?p=ID), `description` (HTML excerpt with a "read more" link and "The post … appeared first on ProPakistani"), **`content:encoded` (full article text)**, and **`enclosure` (featured image JPEG with URL and length)**, plus `wfw:commentRss` and `slash:comments`. — [ProPakistani feed](https://propakistani.pk/feed/)
- Terms: "Copying, reproducing, republishing, disassembling, decompiling, downloading, posting, broadcasting or transmitting the content of this application is prohibited except for personal or non-commercial use." Also: "Any other use of the content of this application requires the prior written permission of ProPakistani." — [ProPakistani Terms & Conditions](https://propakistani.pk/terms-and-conditions/)
- robots.txt: `User-agent: *` disallows `/*?q=*` and `/wp-admin/`. AhrefsBot is fully disallowed. Feeds are not disallowed. — [propakistani.pk/robots.txt](https://propakistani.pk/robots.txt)

**PhoneWorld.com.pk (WordPress)**
- Main feed `https://www.phoneworld.com.pk/feed/`: tested 200, 10 items, newest 03 Dec 2026 07:28 UTC. — [PhoneWorld feed](https://www.phoneworld.com.pk/feed/)
- **`https://www.phoneworld.com.pk/category/news/devices/feed/`**: tested 200, 10 items, newest 03 Dec 2026 06:03 UTC (channel title "Latest News on Devices, Smartphones & Tech Gadgets"). — [PhoneWorld devices feed](https://www.phoneworld.com.pk/category/news/devices/feed/)
- **`https://www.phoneworld.com.pk/category/news/telecom-news/feed/`**: tested 200, 10 items, newest 03 Dec 2026 05:00 UTC. — [PhoneWorld telecom feed](https://www.phoneworld.com.pk/category/news/telecom-news/feed/)
- **`https://www.phoneworld.com.pk/tag/pta/feed/`**: tested 200, 10 items, newest 25 Nov 2026. It is current and PTA-specific. — [PhoneWorld PTA tag feed](https://www.phoneworld.com.pk/tag/pta/feed/)
- `/category/mobile-phones/feed/` and `/category/telecom/feed/` return **404**. Other real categories are `news/apps`, `news/games`, `reviews`, `how-to` and `best-of/*`. — tested; category list from [PhoneWorld homepage](https://www.phoneworld.com.pk/)
- Item fields: `title`, `link`, `dc:creator`, `pubDate`, `category`, `guid`, `content:encoded` (full text), `description`. There is **no** `enclosure` or `media:content`. The thumbnail (300×169 `<img>`) sits inside the description HTML, which also carries the injected line "Copyright protected content copied from PhoneWorld website." — [PhoneWorld devices feed](https://www.phoneworld.com.pk/category/news/devices/feed/)
- A search feed (`/search/pta+tax/feed/rss2/`) technically works (200, 10 items), but robots.txt disallows `/search/` and `/?s=`, so do not use it. — [phoneworld.com.pk/robots.txt](https://www.phoneworld.com.pk/robots.txt)
- robots.txt also disallows `/calculate.php` and `/*/calculate.php` (their PTA tax calculator), `/price/*?filter_` and `*?filter_`. meta-externalagent, AhrefsBot, SemrushBot, PetalBot and others are fully blocked. — [phoneworld.com.pk/robots.txt](https://www.phoneworld.com.pk/robots.txt)
- No terms-of-use page was found (`/terms-and-conditions/` returns 404). Only a privacy policy exists, with the footer "© Copyright 2026, All Rights Reserved". — [PhoneWorld privacy policy](https://www.phoneworld.com.pk/privacy-policy/)

**TechJuice (WordPress)**
- Main feed `https://www.techjuice.pk/feed/`: tested 200, 15 items, newest 03 Dec 2026 07:32 UTC. — [TechJuice feed](https://www.techjuice.pk/feed/)
- **`https://www.techjuice.pk/category/mobile/feed/`**: tested 200, 15 items, newest 02 Dec 2026 07:13 UTC. — [TechJuice mobile feed](https://www.techjuice.pk/category/mobile/feed/)
- **`https://www.techjuice.pk/category/telecom/feed/`**: tested 200, 15 items, newest 02 Dec 2026 14:18 UTC. — [TechJuice telecom feed](https://www.techjuice.pk/category/telecom/feed/)
- The category `technology/gadgets` also exists (homepage navigation); its feed was not tested. — [TechJuice homepage](https://www.techjuice.pk/)
- Item fields: `title`, `link`, `dc:creator`, `pubDate`, `category`, `guid`, `description` (an excerpt of about 650 characters), and **`media:content` image (320×180)**. There is **no `content:encoded`**, so this is an excerpt-only feed, the best fit for headline plus summary plus link. — [TechJuice mobile feed](https://www.techjuice.pk/category/mobile/feed/)
- robots.txt disallows `/wp-json/` (the REST API), `/?s=*`, `/search/*`, `*/trackback` and `*/comments`, and blocks many SEO bots (Semrush, DataForSeo, CCBot, Bytespider…). A search feed `?s=pta&feed=rss2` returned the generic feed (search ignored), and robots.txt disallows it anyway. — [techjuice.pk/robots.txt](https://www.techjuice.pk/robots.txt)
- No terms-of-use page found: `/terms-of-service/` and `/terms-and-conditions/` return 404, and the page sitemap lists only `/privacy-policy/`. — [TechJuice page sitemap](https://www.techjuice.pk/page-sitemap.xml)

**MangoBaaz (WordPress)**
- Main feed `https://www.mangobaaz.com/feed/`: tested 200, 10 items, newest 28 Nov 2026, so it updates infrequently. — [MangoBaaz feed](https://www.mangobaaz.com/feed/)
- `https://www.mangobaaz.com/category/technology/feed/` returns 200 but is **stale** (newest item 02 Nov 2024). `/category/tech/feed/` returns 200 with **0 items**. MangoBaaz is not a usable tech source. — tested [MangoBaaz technology feed](https://www.mangobaaz.com/category/technology/feed/)
- Terms: you must not republish, sell, rent or sub-license, reproduce, duplicate or copy material, or "Redistribute content from MangoBaaz (unless content is specifically made for redistribution)". News organizations may link without prior approval. Framing requires written permission. Logo use requires a trademark licence. — [MangoBaaz Terms and Conditions](https://www.mangobaaz.com/terms-and-conditions/)
- robots.txt disallows only `/wp-admin/`. — [mangobaaz.com/robots.txt](https://www.mangobaaz.com/robots.txt)

**Dawn (custom CMS; same group as Business Recorder)**
- **`https://www.dawn.com/feeds/tech`**: tested 200, 30 items, newest 03 Dec 2026 12:34 PKT. Items mix Pakistani and international wire tech stories. — [Dawn tech feed](https://www.dawn.com/feeds/tech)
- **`https://www.dawn.com/feeds/business`** (30 items), `https://www.dawn.com/feeds/home` (27 items) and `https://www.dawn.com/feeds/latest-news` (30 items): all tested 200 and current to the minute. — [Dawn business feed](https://www.dawn.com/feeds/business)
- Item fields: `title`, `link`, `description` (about 1.7k characters of article HTML), `content:encoded`, `author`, `category`, `guid`, `pubDate` (+0500), and **`media:content` / `media:thumbnail` / `media:title`** (images). The channel `<copyright>` reads "Copyright 2026". — [Dawn home feed](https://www.dawn.com/feeds/home)
- Terms: "The reproduction, modification, distribution, transmission or republication of any material from www.dawn.com is strictly prohibited without the prior written permission of DAWN." Personal non-commercial printing is allowed. The page does not address linking or RSS. — [Dawn Reproduction & Copyrights](https://www.dawn.com/news/1342354/reproduction-copyrights)
- robots.txt fully blocks AI-training bots (GPTBot, ClaudeBot, Google-Extended, CCBot, meta-externalagent, Bytespider…). `User-agent: *` disallows only `*/print` and author pagination. — [dawn.com/robots.txt](https://www.dawn.com/robots.txt)
- Dawn's HTML pages (homepage, `/terms-of-use`, `/rss`) returned **403** to curl, while `/feeds/*` returned 200. Bot protection covers article pages, so an app should use only the feeds and link out. — tested

**The Express Tribune**
- The official feed index `https://tribune.com.pk/rss` lists `/feed/home`, `/feed/latest`, `/feed/business`, `/feed/technology`, `/feed/gadget`, `/feed/pakistan` and more. It says: "Subscribe to any of our feeds to get the latest headlines, summaries and content, updated throughout the day." — [Tribune RSS page](https://tribune.com.pk/rss)
- **`https://tribune.com.pk/feed/technology`**: tested 200, 28 items, lastBuildDate 03 Dec 2026 12:04 PKT. **`https://tribune.com.pk/feed/business`**: tested 200, 25 items. — [Tribune technology feed](https://tribune.com.pk/feed/technology)
- `https://tribune.com.pk/feed/gadget` is **stale** (lastBuildDate 30 May 2026; items from Jun 2025). — tested [Tribune gadget feed](https://tribune.com.pk/feed/gadget)
- Item fields: `title`, `link`, `description` (a short summary of about 120 characters), `content:encoded` (full), `dc:creator`, `category`, a custom `<image>` element, `comments`, `guid`. **Parser caution:** `pubDate` uses a 2-digit year ("Wed, 02 Dec 26 17:24:02 +0500"). — [Tribune technology feed](https://tribune.com.pk/feed/technology)
- Terms: "Re-use of The Express Tribune content is NOT permitted without prior written consent". The footer reads: "This material may not be published, broadcast, rewritten, redistributed or derived from." — [Tribune Copyrights](https://tribune.com.pk/copyrights)
- robots.txt: `User-agent: *` with an empty `Disallow:` allows everything. — [tribune.com.pk/robots.txt](https://tribune.com.pk/robots.txt)

**Business Recorder**
- **`https://www.brecorder.com/feeds/latest-news`** (30 items) and **`https://www.brecorder.com/feeds/technology`** (30 items, newest 03 Dec 2026 12:35 PKT): both tested 200. The technology feed includes global wire items (e.g. BYD in Hungary). — [BR technology feed](https://www.brecorder.com/feeds/technology)
- Other BR feed paths that appear in search results (not tested): `/feeds/business-finance/pakistan`, `/feeds/business-finance/companies`, `/feeds/markets/rates`. — [BR feed (search result)](https://www.brecorder.com/feeds/business-finance/pakistan)
- Item fields: `title`, `link`, `description` (about 1.8k characters), `content:encoded`, `author`, `category`, `guid`, `pubDate`, `media:content`, `media:thumbnail`. The channel `<copyright>` reads "Copyright 2026". — [BR latest feed](https://www.brecorder.com/feeds/latest-news)
- Terms: "You may not modify, copy, reproduce, republish, upload, post, transmit, or distribute, in any manner, the material on Business Recorder" and "Any commercial use of Business Recorder content is strictly prohibited without express permission from Business Recorder." — [BR Term of Use](https://www.brecorder.com/term-of-use)
- robots.txt uses the same template as Dawn: AI-training bots are blocked and everything else is allowed except print and author pages. — [brecorder.com/robots.txt](https://www.brecorder.com/robots.txt)

**Geo News / The News (Jang Group, `/rss/1/N` pattern)**
- Geo feeds tested 2026-12-03: `/rss/1/0` (latest, 50 items), **`/rss/1/1` Pakistan**, `/rss/1/2` World, **`/rss/1/3` Business**, `/rss/1/4` Sports, `/rss/1/5` Entertainment, `/rss/1/6` Health and `/rss/1/7` "Amazing" (*not* Sci-Tech) are all live. `/rss/1/8` to `/rss/1/12` are empty. — [Geo Business feed](https://www.geo.tv/rss/1/3)
- Geo item fields: `title`, `link`, `guid`, `pubDate` (CDATA, +05:00), and `description` containing an `<img>` thumbnail plus summary. The encoding is ISO-8859-1. — [Geo feed](https://www.geo.tv/rss/1/7)
- The News `https://www.thenews.com.pk/rss/1/8` works but is the **Politics** channel. Same field set. — [The News feed](https://www.thenews.com.pk/rss/1/8)
- Geo robots.txt allows everything. The keyword scan of Geo's combined privacy/ToS page found no reuse clause, so its terms are unverified. — [geo.tv/robots.txt](https://www.geo.tv/robots.txt); [Geo privacy policy & ToS](https://www.geo.tv/privacy-policy-and-tos)

**GSMArena (global phone news; autodiscovered feed)**
- `https://www.gsmarena.com/rss-news-reviews.php3`: tested 200, 20 items, newest 03 Dec 2026. Fields: `title`, `link`, `guid`, `pubDate`, and `description` with a 184×111 thumbnail `<img>` plus summary. — [GSMArena RSS](https://www.gsmarena.com/rss-news-reviews.php3)
- robots.txt explicitly blocks the `FeedBurner` user-agent from the whole site. This signals hostility to feed re-syndication services. — [gsmarena.com/robots.txt](https://www.gsmarena.com/robots.txt)
- Terms: documents "may be used solely for personal, informational, non-commercial purposes", and "you may not use, download, upload, copy, print, display, perform, reproduce, publish, license, post, transmit or distribute any information from this website in whole or in part without the prior written permission of GSMArena.com." — [GSMArena Terms of use](https://www.gsmarena.com/terms.php3)

### Inferences
- Recommended in-app news source list, all tested live on 2026-12-03:
  - `https://propakistani.pk/category/tech-and-telecom/feed/`
  - `https://www.phoneworld.com.pk/category/news/devices/feed/`
  - `https://www.phoneworld.com.pk/category/news/telecom-news/feed/`
  - `https://www.phoneworld.com.pk/tag/pta/feed/`
  - `https://www.techjuice.pk/category/mobile/feed/`
  - `https://www.techjuice.pk/category/telecom/feed/`
  - `https://tribune.com.pk/feed/technology`
  - `https://www.dawn.com/feeds/tech` and `https://www.brecorder.com/feeds/technology`. These two are noisy with global wire stories and need keyword filtering (PTA, FBR, tax, mobile, phone, smartphone, iPhone, Samsung, Infinix, Tecno, DIRBS, IMEI).
- Feed update cadence varies. Dawn, BR, Tribune and Geo update hourly or faster. ProPakistani, PhoneWorld and TechJuice category feeds see several items per day. A client or server poll of 30–60 minutes with HTTP conditional GET (ETag / If-Modified-Since) is enough. This is a judgment from observed timestamps, not a publisher-stated limit.
- Rights posture: no outlet grants an aggregation licence. ProPakistani's "prohibited except for personal or non-commercial use" and BR's "Any commercial use… strictly prohibited" mean an ad-supported or paid app should ask before displaying even excerpts. Displaying `content:encoded` (full text) is clearly outside any reasonable reading of these terms. Lowest-risk pattern: headline, source name, date, publisher thumbnail URL hot-linked or omitted, an excerpt capped at about 1–2 sentences (or none), and a tap that opens the original URL in an external browser or Custom Tab, not a WebView that strips ads or framing. MangoBaaz explicitly bans framing.
- Express Tribune's RSS page invites readers to "subscribe… to get the latest headlines, summaries and content". That is the closest any outlet comes to endorsing feed consumption, but it is reader-oriented, not a redistribution licence.
- Because publishers' own feed descriptions add attribution lines (ProPakistani "appeared first on", PhoneWorld "Copyright protected content copied from PhoneWorld website"), display the source name prominently.
- To show a PTA/tax-only tab, filtering by keyword on the category feeds is more reliable than WordPress search or tag feeds, which are stale (ProPakistani `/tag/pta/`) or disallowed by robots.txt (PhoneWorld `/search/`, TechJuice `/?s=`).

### Gaps
- No outlet had a dedicated "mobile phones" or "PTA" category with its own feed except PhoneWorld's `tag/pta`. The ProPakistani PTA tag slug used in 2026, if any, was not found.
- Geo's Sci-Tech section feed number was not identified (it is not in `/rss/1/0` to `/rss/1/12`).
- TechJuice, PhoneWorld and Geo publish no terms-of-use page found, and Dawn's "AI policy" page was not read. Their stance on headline aggregation is therefore unknown beyond the "All rights reserved" footers.
- No publisher states a feed rate limit or polling policy.
- I did not contact any publisher. Whether they would grant free headline-plus-link permission for an app is unknown and should be asked by email.

## 2. PTA's own news / press releases: does PTA have RSS?

### Takeaway
PTA has **no RSS/Atom feed and no public JSON API** for press releases. The press-release page does not include the list in its static HTML. PTA's terms of use also prohibit "Copying, redistribution, use, or publication" of its content. Link to PTA releases rather than reproduce them, or cover PTA news via the outlets above or Google News.

### Cited Findings
- Press-release index: `https://www.pta.gov.pk/category/press-releases` (200, text/html). The static HTML contains no release list; the site uses Alpine.js, and no `<link rel="alternate" type="application/rss+xml">` exists. — [PTA Press Releases](https://www.pta.gov.pk/category/press-releases)
- `https://www.pta.gov.pk/category/press-releases/feed` returns HTML (0 items). `https://www.pta.gov.pk/feed` and `https://www.pta.gov.pk/rss` redirect to `/page-not-found`. — tested [pta.gov.pk/feed](https://www.pta.gov.pk/feed)
- The homepage HTML does carry recent release/announcement links in the pattern `https://www.pta.gov.pk/category/<slug>-<numeric id>-<YYYY-MM-DD>`, e.g. "pta-approaches-netflix-for-reciprocal-restrictions-on-indian-origin-content-in-pakistan-97904908-2026-12-01" and "pta-marks-30-years-of-service,-releases-annual-report-2025–26…-547961208-2026-12-02". These are mixed with tenders and procurement notices. — [PTA homepage](https://www.pta.gov.pk/)
- robots.txt is `User-agent: *` with an empty `Disallow:`, which allows all. — [pta.gov.pk/robots.txt](https://www.pta.gov.pk/robots.txt)
- PTA Terms of Use: "Our Content, as found within our Website is protected under Prevention of Electronic Crime Act 2016 Copying, redistribution, use, or publication by you of any such Content is strictly prohibited." — [PTA Terms of Use](https://www.pta.gov.pk/category/terms-of-use-1297997424-2023-05-30)

### Inferences
- A technically possible option is a server-side job that fetches the PTA homepage about once a day, extracts `/category/*-<id>-<date>` links, filters out tenders and procurement, and shows title, date and a link to pta.gov.pk. robots.txt permits it, but PTA's terms prohibit "use" of content, so show only the title and link, never the body text or PDFs. Note that this scraper is fragile because the markup can change.
- Safer alternatives: PhoneWorld's `tag/pta` feed, or a Google News query (section 3) for PTA news. The trade-off is the Google News licence problem described below.

### Gaps
- Whether PTA's release list is loaded from an internal JSON endpoint (visible only in a browser network trace) was not determined. Even if one exists, it is undocumented and not offered for public use.
- I did not verify whether Google News indexes pta.gov.pk directly (`site:pta.gov.pk` not tested).

## 3. Google News RSS search feeds: format, terms, reliability for an app

### Takeaway
Google News RSS search feeds work well technically: fresh, keyword-filterable, Pakistan-edition, with `when:` and `site:` operators. But the feed's own copyright notice restricts use to "a personal feed reader for personal, non-commercial use". **That bars use inside a distributed or commercial app without Google's permission**, so treat it as unsuitable for production.

### Cited Findings
- `https://news.google.com/rss/search?q=PTA+mobile+tax&hl=en-PK&gl=PK&ceid=PK:en`: tested 200, `application/xml`, **100 items** (the oldest went back to Jun 2026). — [Google News RSS query](https://news.google.com/rss/search?q=PTA+mobile+tax&hl=en-PK&gl=PK&ceid=PK:en)
- Adding `when:7d` returned 29 items, newest 26 Nov 2026. `q=PTA+OR+FBR+mobile+phone+tax+Pakistan+when:3d` returned 28 items, newest 03 Dec 2026 06:54 GMT. `site:propakistani.pk PTA` returned 100 items. — [Google News RSS when:3d](https://news.google.com/rss/search?q=PTA+OR+FBR+mobile+phone+tax+Pakistan+when:3d&hl=en-PK&gl=PK&ceid=PK:en)
- Item fields: `title` (formatted "Headline - Publisher"), `link` (a **news.google.com/rss/articles/CBMi… redirect token, not the publisher URL**), `guid`, `pubDate` (GMT), `description` (HTML anchor), and `<source url="https://www.techjuice.pk">TechJuice</source>`. There are **no images** (0 `media:content`). — [Google News RSS when:7d](https://news.google.com/rss/search?q=PTA+mobile+tax+when:7d&hl=en-PK&gl=PK&ceid=PK:en)
- The Urdu request (`hl=ur&ceid=PK:ur`) was redirected to the `en-PK` edition and returned only 4 items, so there is no Urdu Pakistan edition via this parameter. — tested [Google News Urdu query](https://news.google.com/rss/search?q=%D9%BE%DB%8C+%D9%B9%DB%8C+%D8%A7%DB%92+%D9%85%D9%88%D8%A8%D8%A7%D8%A6%D9%84&hl=ur&gl=PK&ceid=PK:ur)
- Channel `<copyright>`: "This XML feed is made available solely for the purpose of rendering Google News results within a personal feed reader for personal, non-commercial use. Any other use of the feed is expressly prohibited. By accessing this feed or using these results in any manner whatsoever, you agree to be bound by the foregoing restrictions." — [Google News RSS query](https://news.google.com/rss/search?q=PTA+mobile+tax&hl=en-PK&gl=PK&ceid=PK:en)

### Inferences
- Google News RSS has no SLA, no API key and no documented rate limit. The opaque redirect links and the possibility of format changes make it fragile as well as licence-restricted.
- Acceptable non-production use: the app owner's *editors* could use these queries in their own personal reader to discover stories, then curate links manually into the app's own JSON (section 6).

### Gaps
- I found no official Google developer documentation for the News RSS search endpoint. The only terms located are the in-feed copyright text.
- Rate-limit and blocking behaviour under app-scale polling (many clients fetching directly) is unknown.

## 4. Mobile price sources in Pakistan (WhatMobile, PriceOye, Mobilemall.pk, Hamariweb, GSMArena): APIs, feeds, terms on scraping, robots.txt

### Takeaway
**None of the Pakistani price sites offers a public API, RSS price feed or data licence.** All assert copyright, and several actively deter bots: PriceOye blocks generic HTTP clients, Mobilemall disallows `/api/`, Hamariweb returns 403, and GSMArena forbids redistribution. Scraping prices from them for an app would need written permission. Price data should be curated by the app owner (section 6), linking out to these sites for purchase or reference.

### Cited Findings

**WhatMobile (whatmobile.com.pk)**
- No feed: `https://www.whatmobile.com.pk/rss` and `/feed/` return 404, and the homepage has no RSS autodiscovery link. No API was found. — tested [whatmobile.com.pk/rss](https://www.whatmobile.com.pk/rss)
- robots.txt disallows `/preview.php`, `/lookup.php`, `/websterz`, `/m/`, `/search.php` and `/advanceSearch.php`. Brand and model pages are crawlable. — [whatmobile.com.pk/robots.txt](https://www.whatmobile.com.pk/robots.txt)
- Homepage disclaimer: "Mobile Phone Prices / price list is updated daily from local Mobile shops & Mobile dealers in Pakistan but we can't guarantee that mobile prices / price list on this page is 100% correct (Human error is possible). Always visit your local shop for exact mobile prices." Footer: "Copyright © 2026 www.whatmobile.com.pk. What Mobile Pakistan All Rights Reserved." — [WhatMobile homepage](https://www.whatmobile.com.pk/)
- No Terms page exists (`/Terms.php` returns 404). Only `Privacy.php` is linked. — [WhatMobile privacy](https://www.whatmobile.com.pk/Privacy.php)

**PriceOye (priceoye.pk), a retailer whose prices are its own selling prices**
- robots.txt, `User-agent: *` section: `Disallow: *?`, `Disallow: *&` (all query-string URLs), `/account/`, `/orders`, `/administrateur/`, with exceptions `Allow: *?page=` and `*?source=ppc`. A long blocklist precedes it, including `Apache-HttpClient` and many scraper user-agents. — [priceoye.pk/robots.txt](https://priceoye.pk/robots.txt)
- Its Terms & Conditions page contains nothing on scraping, IP or reuse, and mentions no API or affiliate programme. — [PriceOye Terms](https://priceoye.pk/terms-and-conditions)

**Mobilemall.pk**
- robots.txt: `Disallow: /api/`, `/go/`, `/admin`, `/auth/`. An internal API exists but is explicitly off-limits to crawlers. — [mobilemall.pk/robots.txt](https://www.mobilemall.pk/robots.txt)
- No terms page exists (`/terms-and-conditions` returns 404), only a privacy policy. The footer reads "Copyright © 2016 – 2026 mobilemall.pk". Footer links show it already runs "PTA Mobile Tax List" and "Mobile Dealer Prices" pages, so it is a direct competitor. — [Mobilemall privacy policy](https://mobilemall.pk/privacy-policy)

**Hamariweb (hamariweb.com/mobiles/)**
- `https://hamariweb.com/mobiles/` returned **403** both to curl and to an automated fetcher, so it is bot-protected. — tested [hamariweb.com/mobiles/](https://hamariweb.com/mobiles/)
- robots.txt declares `Content-Signal: search=yes, ai-retrieval=yes, ai-train=no` and disallows `/web/`, `/news/newsredirect.aspx` and others. — [hamariweb.com/robots.txt](https://hamariweb.com/robots.txt)

**GSMArena (global specs, no PKR prices)**
- No public API. Terms restrict use to "personal, informational, non-commercial purposes" and forbid reproducing or distributing "any information from this website in whole or in part without the prior written permission". — [GSMArena Terms](https://www.gsmarena.com/terms.php3)
- The maintainer of a widely used Kaggle GSMArena dataset stopped updating it because scraping loaded GSMArena's servers and led to IP bans. — [Baselight mirror of arwinneil GSMArena dataset](https://baselight.app/u/kaggle/dataset/arwinneil_gsmarena_phone_dataset)

### Inferences
- PKR street prices change often (WhatMobile says it updates daily) and differ between PTA-approved and non-PTA units. Any copied price is quickly stale and legally risky. A curated list of popular models with "price checked on <date>, approximate" plus outbound links is defensible.
- If a live price comparison is required, the realistic legitimate route is a partnership or affiliate deal (PriceOye and Mobilemall are retailers with commercial incentive) or explicit permission from WhatMobile.

### Gaps
- No affiliate or partner API documentation was found for PriceOye, Mobilemall or WhatMobile. Whether such programmes exist privately is unknown.
- Hamariweb's terms page was not retrieved because of the 403.

## 5. Open, permissively licensed phone-spec datasets (GitHub/Kaggle)

### Takeaway
No current, comprehensive, permissively licensed phone-spec dataset was found. The Kaggle GSMArena dumps are scraped (GSMArena's terms forbid redistribution), dated (2020 or earlier) and of unverified licence. GitHub options are either share-alike or copyleft (CC-BY-SA-4.0, GPL-3.0) or Apple-only (MIT). For a Pakistani app, owner-curated spec fields for the models it lists are cleaner than bundling a third-party dataset.

### Cited Findings
- **openstf/stf-device-db**: "A JSON-based database of smartphones, tablets and wearables". Licence **CC-BY-SA-4.0** (GitHub API), last pushed 2023-06-13, 78 stars. — [GitHub openstf/stf-device-db](https://github.com/openstf/stf-device-db)
- **ilyasozkurt/mobilephone-brands-and-models**: "A database includes mobilephone manufacturers and their models". Licence **GPL-3.0**, last pushed 2026-04-04, 99 stars. — [GitHub ilyasozkurt/mobilephone-brands-and-models](https://github.com/ilyasozkurt/mobilephone-brands-and-models)
- **argmaxinc/device-knowledge-base**: MIT-licensed JSON, Apple devices only (iPhone.json, iPad.json). Android is listed as future work. — [ecosyste.ms listing](https://awesome.ecosyste.ms/projects/github.com%2Fargmaxinc%2Fdevice-knowledge-base)
- Kaggle "msainani GSMArena mobile devices": 10,000+ models, 116 brands, 86 spec fields, last updated 23 Jun 2020. The licence was not shown in results. — [Baselight mirror](https://baselight.app/u/kaggle/dataset/msainani_gsmarena_mobile_devices)
- Kaggle "arwinneil GSMArena phone dataset": about 8,000+ phones, no longer updated. — [Baselight mirror](https://baselight.app/u/kaggle/dataset/arwinneil_gsmarena_phone_dataset)

### Inferences
- A CC-BY-SA-4.0 dataset can be used with attribution, but adapted data must be shared alike. GPL-3.0 data bundled in a closed-source app raises copyleft questions. These are licence-text readings, not legal advice; confirm before use.
- Datasets scraped from GSMArena carry GSMArena's terms problem regardless of the licence label the uploader chose.

### Gaps
- The Kaggle licence fields for the GSMArena datasets were not confirmed (the Kaggle pages were not retrieved).
- No Pakistan-specific open dataset of phone prices or PTA-approval status was found.

## 6. Alternative: owner-curated price JSON (Firebase Remote Config / Firestore / GitHub raw), and what similar Pakistani apps do

### Takeaway
Curated, owner-maintained JSON is the cleanest legitimate approach and fits Firebase's free tooling. Remote Config caps out at 1,000,000 characters across all parameter values, which is enough for a few hundred phones with price, USD value and a few specs. A GitHub raw file or a CDN-served JSON is an equally simple alternative. Competing Pakistani PTA-tax tools are mostly websites plus a few iOS apps. How they source prices could not be verified.

### Cited Findings
- Firebase Remote Config limits: "Up to 3,000 parameters per project", "Up to 2,000 conditions per project", "Up to 1,000,000 characters across all parameter values within a project". It also warns: "Don't store confidential data in Remote Config parameter keys or values." — [Firebase Remote Config parameters docs](https://firebase.google.com/docs/remote-config/parameters)
- Similar tools include free web PTA tax calculators such as paktaxcalculator.pk, KhareedoMobile (which claims verified rates for 250+ models) and promobile.com.pk. A Product Hunt listing claims "live FBR values with a real-time USD-to-PKR rate". These are self-descriptions I could not verify. — [paktaxcalculator.pk](https://paktaxcalculator.pk/?p=18637); [KhareedoMobile](https://khareedomobile.pk/?p=18233); [Product Hunt PTA Tax Calculator](https://www.producthunt.com/products/pta-tax-calculator-2)
- iOS apps include "Tax Calculator.PK" (salary tax, PTA tax, return filing) and "PTA Mobile Tax Calculator" by Griphens Technologies. — [App Store: Tax Calculator.PK](https://apps.apple.com/pk/app/tax-calculator-pk/id6739707197); [appstore-discounts listing](https://appstore-discounts.com/app/6761642026)
- PhoneWorld hosts its own PTA tax calculator and slab page, and its robots.txt disallows the calculator endpoint (`/calculate.php`). — [PhoneWorld taxes page](https://www.phoneworld.com.pk/mobile-phones-taxes-in-pakistan/); [phoneworld robots.txt](https://www.phoneworld.com.pk/robots.txt)

### Inferences
- Suggested structure: Remote Config holds small, frequently tuned values such as the PTA/FBR slab table, a fallback USD→PKR rate, a `prices_version` and a `news_sources[]` list with an on/off kill switch per feed. The phone catalogue lives in Firestore (one doc per model: brand, model, variant, approx PKR price for PTA and non-PTA, USD value for slab lookup, `price_checked_at`, `source_note`, outbound links) or in a versioned JSON on GitHub/jsDelivr. This keeps the 1M-character Remote Config budget for configuration.
- The news feed list in Remote Config lets the owner drop a source instantly if a publisher objects. That is a practical mitigation given the restrictive terms in section 1.
- Prices should be researched manually, from shop visits, brand official PKR launch prices and press coverage, and entered in the owner's own words and numbers, not bulk-copied from WhatMobile or PriceOye pages.

### Gaps
- No public information was found on how specific Pakistani apps (e.g. the iOS calculators above) source or update their price data.
- GitHub raw and jsDelivr rate limits and terms for app-scale traffic were not researched in this pass.

## 7. Free USD→PKR exchange-rate APIs (for converting $ value slabs): terms and rate limits

### Takeaway
Three keyless options worked on 2026-12-03, all giving roughly 276–277 PKR/USD:
- **open.er-api.com**: daily updates, attribution required, commercial use allowed, no redistribution, 429 if abused.
- **fawazahmed0 currency-api** via jsDelivr/Cloudflare Pages: CC0, "No Rate Limits", daily, with a built-in fallback URL.
- **Frankfurter v2**: a blended rate is current, but the SBP-specific series lagged by about 5 weeks.

**exchangerate.host now requires an API key**, and the **SBP website blocked automated access** (403). Fetch the rate server-side or cache it once a day, and keep a Remote Config fallback rate.

### Cited Findings
- `https://open.er-api.com/v6/latest/USD`: tested 200, PKR = 276.500751, `time_last_update_utc` Thu 03 Dec 2026 00:02:31, `time_next_update_utc` Fri 04 Dec 2026 00:15:41. Fields: `result`, `provider`, `documentation`, `terms_of_use`, `time_last_update_unix/utc`, `time_next_update_unix/utc`, `time_eol_unix`, `base_code`, `rates`. — [open.er-api.com USD](https://open.er-api.com/v6/latest/USD)
- ExchangeRate-API open-access terms: "This open access API is subject to our Terms and requires attribution". It asks for the link "Rates By Exchange Rate API" on pages using the rates. Personal and commercial use are allowed, and caching is allowed, but "You are, however, not allowed to re-distribute it". Rates refresh once per 24 h. Rate-limited IPs get HTTP 429 for 20 minutes. `time_eol` signals deprecation. — [ExchangeRate-API free docs](https://www.exchangerate-api.com/docs/free)
- **fawazahmed0/exchange-api** is licensed **CC0-1.0** ("Free Currency Exchange Rates API with 200+ Currencies & No Rate Limits", 2,752 stars, pushed 2026-10-01). — [GitHub fawazahmed0/exchange-api](https://github.com/fawazahmed0/exchange-api)
  - Primary `https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json` returned `date` 2026-12-01, PKR 276.3886. — [jsDelivr endpoint](https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json)
  - Fallback `https://latest.currency-api.pages.dev/v1/currencies/usd.json` returned `date` 2026-12-02, PKR 276.2782. — [Cloudflare Pages endpoint](https://latest.currency-api.pages.dev/v1/currencies/usd.json)
- **exchangerate.host** has changed. `/latest` now 301-redirects to apilayer docs, and `/live` returns `{"success":false,"error":{"code":101,"type":"missing_access_key"}}`, so it is no longer keyless. — tested [api.exchangerate.host](https://api.exchangerate.host/live?source=USD&currencies=PKR)
- **Frankfurter**: v1 (ECB data) has no PKR, so `v1/latest?base=USD&symbols=PKR` returns 404 and `/v1/currencies` lacks PKR. — [Frankfurter v1 currencies](https://api.frankfurter.dev/v1/currencies)
  - The v2 call `https://api.frankfurter.dev/v2/rates?base=USD&quotes=PKR` returned `[{"date":"2026-12-03","base":"USD","quote":"PKR","rate":276.87}]` with `cache-control: public, max-age=58809`. — [Frankfurter v2 USD/PKR](https://api.frankfurter.dev/v2/rates?base=USD&quotes=PKR)
  - Frankfurter lists a State Bank of Pakistan provider: "Daily average banks' floating rate", 2013–present, 24 currencies, at endpoint `https://api.frankfurter.dev/v2/providers/sbp/rates`. — [Frankfurter SBP provider](https://frankfurter.dev/providers/sbp/)
  - With `&providers=SBP` the latest USD/PKR returned was **2026-10-30 (277.0589)**, about 5 weeks stale at test time. — [Frankfurter v2 SBP USD/PKR](https://api.frankfurter.dev/v2/rates?base=USD&quotes=PKR&providers=SBP)
- **State Bank of Pakistan**: `www.sbp.org.pk` pages, including robots.txt, returned **403 "Access Denied"** (WAF) to curl. SBP publishes daily Mark-to-Market revaluation rates as PDFs (e.g. `/ecodata/rates/m2m/2026/May/12-May-26.pdf`), which state they are issued for Authorized Dealers to revalue their books. An unofficial Go scraper (sbpfx) notes that since July 2026 SBP has published the daily sheet under inconsistent filenames. — tested; [SBP Economic Data](https://www.sbp.org.pk/Ecodata/index.asp); [SBP M2M PDF example](https://www.sbp.org.pk/ecodata/rates/m2m/2026/May/12-May-26.pdf); [sbpfx Go package](https://pkg.go.dev/github.com/mistermoe/sbpfx)
- A third-party relay, allratestoday.com, offers SBP rates with a free tier of 300 requests/month. This is a third-party claim and was not tested. — [allratestoday SBP API](https://allratestoday.com/central-bank-rates-api/sbp/)

### Inferences
- Recommended stack: primary open.er-api.com with on-screen "Rates By Exchange Rate API" attribution, fetched at most hourly (ideally once a day, using `time_next_update_unix`), cached locally. The fallback is fawazahmed0 jsDelivr, then Cloudflare Pages (CC0, so no attribution is needed), then a final fallback of a manually set `usd_pkr_fallback` in Remote Config. Show the "as of" date in the UI.
- Fetching from each app install is allowed for open.er-api, but rate limiting is per IP. A tiny server-side or cron cache (e.g. a Cloud Function writing to Firestore once a day) avoids 429s on shared carrier NAT IPs. Whether that counts as "re-distribution" is ambiguous, so consider using fawazahmed0 (CC0) for any server-side caching layer.
- Market or interbank rates are an approximation for PTA slab conversion. Display a disclaimer that the official assessment may use a different rate.

### Gaps
- I found no source for which exact USD→PKR rate FBR or Pakistan Customs applies when PTA/FBR assesses a phone's value slab (e.g. a weekly customs-notified rate). This matters for slab-boundary accuracy and should be researched separately.
- SBP EasyData API terms and key requirements could not be confirmed because SBP pages blocked automated access, and no official API documentation was found.
- Exact open.er-api request quotas are not published (only "rate limited", with 429 for 20 minutes).
