# Competitive draft rules (21 December 2026)

This document distinguishes verified Blizzard rules from the application’s choices for private or unspecified behavior. The competitive draft is a community approximation; Blizzard’s matchmaking implementation is proprietary.

## Verified official rules

| Date | Rule | Source |
| --- | --- | --- |
| 2025-04 | Both teams vote simultaneously; each player ranks up to three hero bans; two bans per team; snake resolution and a two-ban maximum per role. | [Hero Bans introduction](https://overwatch.blizzard.com/en-us/news/24197272/directors-take-introducing-hero-bans-for-competitive-play/) |
| 2025-06 | Map votes are weighted chances, not a simple majority. | [June 2025 patch](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2025/06/) |
| 2026-04-14 | Three visible maps and Random Map; visible maps span at least two modes; losing map votes increase future preference. | [April 2026 patch](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/04/) |
| 2026-06-16 | Preferred Hero subtracts three ban points; Lobby Ban can add a fifth ban when both teams vote for a hero and the combined vote reaches ten; Lobby Ban can exceed the role limit. | [June 2026 patch](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/06/) |
| 2026-10 | Each player's last two maps in the preceding two hours are excluded from visible candidates. Escort and Hybrid share a diversity group; Random Map is exempt. Grímsvötn entered the Escort pool. | [October 2026 patch](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/10/) |
| 2026-12-03 | Landslide margin increased to seven; deprioritizing zero-vote maps was reverted. | [December 2026 patch notes](https://overwatch.blizzard.com/en-us/news/patch-notes/) |
| 2026-12-18 | Preferred Hero penalty changed from **−3 to −5**; Preferred Hero phase is five seconds and ban phase is fifteen seconds. | [December 18 patch notes](https://overwatch.blizzard.com/en-us/news/patch-notes/) |

The December 18 change overrides the user's requested −3 default. Administrators may set −3 for a custom community ruleset.

## Implemented algorithms

Map generation draws three distinct maps from eligible, enabled standard maps. It excludes every participating player's most recent two recorded maps within two hours. Escort and Hybrid share the `payload` voting group. If fewer than three maps or fewer than two groups remain, the server rejects the draft start. An administrator may explicitly choose `recentFallback: "relax_recent"` to permit recent maps; the state records `recentFallbackApplied`.

Losing votes add one to the player's map priority. Candidate draw uses an exponential race with weight `1 + total_player_priority/5`. The coefficient is an application approximation. A map receiving no votes is never penalized. The three visible candidates remain fixed for the phase. Random Map resolves from eligible maps outside the visible three; if none exists, the option is disabled.

Each map option gets probability `option_votes / all_non_pass_votes`. A margin of at least seven votes between first and second forces the leader to win. Zero-vote options cannot win while any valid vote exists. If all abstain, the application draws uniformly from the available options. The server persists the winning option, resolved map, method and random roll once, before clients animate it.

Hero ballots use ranked weights `7,5,3`. Each team independently sums positive weights, subtracts the configured Preferred Hero penalty, then ranks by effective score, distinct positive voters across the lobby and server randomness. The team with the higher best effective score gets first priority; equal best scores are resolved randomly. Slots follow `A → B → B → A`. Standard bans skip previously banned, disabled, ineligible and role capped heroes. A hero must have a positive ballot. Empty slots remain empty. The fifth Lobby Ban requires positive ballots from both teams and combined effective score at least ten, and may exceed the two-per-role limit.

## Undocumented edges and application choices

- Blizzard does not publish candidate preference coefficients. `priority/5` is configurable in code and can be disabled per session.
- Blizzard does not specify whether Lobby Ban's ten-point threshold uses negative Preferred Hero contributions. This application uses combined **effective** score. Ties use unique positive voters, then server randomness.
- No-vote map selection uses uniform random choice. No-vote hero voting yields no bans.
- The site shows aggregate map votes without voter names; during hero voting it shows only allied ballots and allied preferences. Admins can inspect both teams.
- Map history before migration 009 lacks player participation records, so recent-map exclusion begins with matches completed after migration.
- A player in an old session has a stable player ID for that session. The preexisting repository has no separate cross-session player profile, rank, balance, checkout or role preference tables. This migration adds role assignment and a three-hero roster without altering preexisting player rows.
- `pg_cron` invokes `process_expired_phases` every five seconds as installed by migration 005. The database, not the admin process, progresses expired phases. If `pg_cron` is unavailable on the chosen Supabase plan, a trusted scheduled Edge Function or Supabase Cron job must invoke the same function; no client holds privileged credentials.
- The public hero directory and localized names were cross-checked against [Blizzard's hero directory](https://overwatch.blizzard.com/en-us/heroes/) using the [Overfast API](https://overfast-api.tekrop.fr/) as a machine-readable index. Hero portraits are locally stored copies of Blizzard CDN images referenced by the index. Redistribution rights should be reviewed before a public release.
- The map index includes standard, Arcade, Stadium, legacy, Workshop and selected seasonal variants. The official patch notes confirm [Serenza](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/2/), [Neon Junction](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/06/) and [Grímsvötn](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/10/). Stadium and seasonal entries are excluded from standard voting by default.
