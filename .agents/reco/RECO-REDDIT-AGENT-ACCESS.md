# RECO-REDDIT-AGENT-ACCESS.md

Research note from `/workflow:reco` (2026-12-21), for a `reddit` skill modelled on `bluesky` (`.agents/design/DESIGN-BLUESKY.md`).
The design itself belongs to `/design`.
Scope asked: read-only; the account's posts (saved items, home feed); threads with their comments, in followed subreddits or not.

## User answers, 2026-12-21

- Asked whether a Reddit app created before November 2025 exists, the user answered "pas d'app avant 2025": read as none, so saved items and the home feed have no route and leave the scope. An app dated January to October 2025 would reopen them until March 2027.
- Arctic Shift's lag of about four days is acceptable: the skill reads threads and their comment trees from it. That answer rested on a misread measurement: the four days were a collection stall caused by a Reddit block, open with no date for a fix (see "Arctic Shift is the only keyless source still open"). Asked again the same day, the user answered that the frozen collection is no obstacle; the site being unreachable is the problem.

## No reddit.com page could be read

WebFetch is refused on `www.reddit.com` and `redditinc.com`, and `support.reddithelp.com` answers 403.
Reddit's announcements below are therefore quoted through the press and blogs, which agree with each other; the original posts (r/redditdev and r/modnews, 2026-09-30 and 2026-05-28) were not read.

## The official access routes are closed or closing

- November 2025: the Responsible Builder Policy ends self-service API key creation; every new app needs approval, rarely granted to personal scripts, and keys created earlier keep working ([molehill, 2026-02-11](https://molehill.pages.dev/blog/reddit_killed_self-service_api_keys_your_options_for_automated_reddit_integration)).
- Late May 2026: unauthenticated `.json` endpoints shut down; logged-in and authenticated access is unaffected per the quote in [dev.to](https://dev.to/tonywangca/why-reddit-blocked-unauthenticated-json-in-2026-and-how-to-still-get-reddit-data-58b9) (author tied to a vendor of a Reddit data API).
- Announcement of 2026-09-30 ([The Next Web](https://thenextweb.com/news/reddit-rss-feeds-shut-down-old-reddit-ai-scraping), [Decrypt](https://decrypt.co/379892/reddit-killing-rss-feeds-public-api-access-ai-scrapers), [how2shout](https://www.how2shout.com/news/reddit-rss-public-api-shutdown-dates.html), [Social Media Today](https://socialmediatoday.com/news/reddit-ends-support-for-rss-feeds/831844), [PPC Land](https://ppc.land/reddit-to-halt-public-data-api-access-in-march-2027-as-14-000-apps-register/)):
  - 2026-10-31: no new API access requests accepted;
  - 2026-11-13: RSS feeds end, "no replacement" outside communities one moderates;
  - 2027-01-12: apps not registered start losing access;
  - March 2027: remaining public access closes, except partners under a written agreement; the replacement, Devvit, is TypeScript, with no Python on the roadmap;
  - Old Reddit limited to logged-in users who used it in the last six months, and moderators.
- Social Media Today reports that all data access becomes paid; PPC Land also quotes Reddit promising "limited public API access": unresolved.

## Local probes, 2026-12-21 (outside the WARP tunnel)

`reddit.com`, `www.reddit.com` and `old.reddit.com` are excluded from the tunnel (`_meta/notes/network/warp-state.md`, "Reddit refuses the WARP exit"), and `ip route get` sent both `www` and `oauth` out through the Wi-Fi link: these probes left directly.

- `www.reddit.com/r/<sub>/top.json`: 403, a "blocked by network security" page.
- `old.reddit.com/…json`: 302 to `/login/?reason=lor2`.
- A subreddit's `/.rss`: 429 here, 404 for the research agent.
- `oauth.reddit.com/api/v1/me` without a token: 403.

## Existing tools

```text
| Tool                           | Activity (GitHub, 2026-12-21) | Data source                    | Saved, home feed     | Writes               |
|--------------------------------|-------------------------------|--------------------------------|----------------------|----------------------|
| PRAW                           | 8.0.3, 2026-08-12             | OAuth                          | yes                  | yes                  |
| jordanburke/reddit-mcp-server  | pushed 2026-12-19, 382 stars  | OAuth, or Arctic Shift keyless | OAuth only           | yes, with user creds |
| karanb192/reddit-mcp-buddy     | pushed 2026-12-15, 932 stars  | OAuth                          | no (per agent report)| opt-in               |
| eliasbiondo/reddit-mcp-server  | pushed 2026-10-24             | anonymous .json or app OAuth   | no                   | no                   |
| jorgen-k/reddit-mcp            | pushed 2026-12-16, 5 stars    | Arctic Shift                   | no                   | no                   |
| ykdojo/claude-code-tips skill  | pushed 2026-09-25             | browser session cookie         | not read             | not read             |
```

PRAW changelog: <https://praw.readthedocs.io/en/latest/package_info/change_log.html>.
The repositories: <https://github.com/jordanburke/reddit-mcp-server>, <https://github.com/karanb192/reddit-mcp-buddy>, <https://github.com/eliasbiondo/reddit-mcp-server>, <https://github.com/jorgen-k/reddit-mcp>, <https://github.com/ykdojo/claude-code-tips> (skill `skills/reddit-fetch/SKILL.md`, which drives Playwright).
The jordanburke README (read through `gh api`) sums up the state: without earlier credentials only keyless mode remains, and the home feed, multireddits and `get_my_saved` need OAuth.

## Arctic Shift is the only keyless source still open

[ArthurHeitmann/arctic_shift](https://github.com/ArthurHeitmann/arctic_shift) (pushed 2026-12-18, 2,128 stars) archives Reddit and serves a public API at `arctic-shift.photon-reddit.com/api`, run by one volunteer, with no uptime guarantee.
It collects through Reddit's API and may stop receiving new posts in March 2027 (jordanburke README); what it already holds would stay readable.

Tried 2026-12-21:

- `posts/search?subreddit=<sub>&sort=desc&limit=N` returns posts; `ids=` takes up to 500 ids.
- `comments/tree?link_id=t3_<id>&limit=9999` returned a nested tree (`replies`) on a thread of 8 comments. The API README says "Something like 9999 returns all comments", but also collapses into `"kind": "more"` nodes the comments outside `start_breadth` and `start_depth` (default 4 each), and whether that applies under `limit` is unmeasured. Whether a bare id works is unmeasured too.
- Later the same day (last successful call 16:40Z, failing by 16:54Z), every call answered HTTP 530, Cloudflare "error code: 1033": Cloudflare reaches no live `cloudflared` connector for the host, a fault on the operator's side.
- The newest r/AskReddit post in the archive was dated 2026-12-17T18:10Z at 2026-12-21T16:40Z. That is a stall, not a lag: GitHub issue #99 of the repository (opened 2026-12-17) reports no new data since 18:00 UTC that day, the maintainer answered "Reddit started blocking something" on 2026-12-18 and "Didn't have the time yet to fully look into it" on 2026-12-20. The jorgen-k README claims a lag of minutes in normal operation.
- Issue #96: since 2026-12-08 no new NSFW content is collected, after a Reddit change.
- Scores and comment counts are frozen at collection time.

## Comment trees over OAuth arrive truncated

Under PRAW, `replace_more()` replaces at most 32 `MoreComments` by default, each costing a request; `limit=None` replaces them all ([PRAW comments tutorial](https://praw.readthedocs.io/en/latest/tutorials/comments.html)).

## Unverified

- The account's GDPR export (`saved_posts.csv`, `saved_comments.csv`) reportedly holds only ids and permalinks, with a disputed cap near 1,000 items: search snippets only.
- Token-based private feeds (`prefs/feeds`) for saved items: no published test, presumed closed with RSS.
- What happens after March 2027 to personal script apps already approved.
