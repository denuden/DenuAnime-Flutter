# 1.0.1 — working notes

## Done (uncommitted)
| Change | Where |
|---|---|
| See more / Hide grows from the top (`AnimatedSize` `alignment: Alignment.topLeft`) | `sypnosis_section.dart`, `anime_character_details_view.dart`, `person_details_view.dart`, `recommendation_item.dart`, `person_details_view_skeleton.dart` |
| VA Details → Voices: Main/Supporting label 14 → 12 (bodySmall), still white | `person_character_item.dart:67` |
| Explore filters no longer drop unscored anime: `scoreChanged` now compares against the slider max 9.9 | `filter_anime_bottom_sheet.dart:142` |
| Empty search result returns an empty list instead of throwing, so Explore shows its empty state | `anime_repo_impl.dart` `searchAnime` |
| Anime details: collapsed title stops before the poster + favorite buttons (`right: 104`) | `anime_details_view.dart` |
| Anime details: synopsis gets 8px side padding; "Characters" header indented to match | `anime_details_view.dart` |
| Anime + character details: dark top on the header gradient so status-bar and app-bar icons stay readable on bright art, plus a black overlay that fades in as the header collapses | `anime_details_view.dart`, `anime_character_details_view.dart` |
| Character details: empty nicknames show "---" instead of nothing | `anime_character_details_view.dart` |
| Filter sheet: Cancel / Apply pinned at the bottom (filters scroll above them) | `filter_anime_bottom_sheet.dart` |
| Filter sheet: Quick Filters chips wrap instead of scrolling sideways (no more cut-off "Exclude Unapproved") | `filter_anime_bottom_sheet.dart` |
| Filter sheet: Order By / Sort no longer nested cards, so "Descending" fits | `filter_anime_bottom_sheet.dart` `_LabeledDropdown` |
| Favorites: 8px gap after the grid/list toggle so it isn't clipped | `anime_favorites_view.dart` |
| Version 1.0.1+2 | `pubspec.yaml` |

Verified on iOS Simulator (iPhone 18 Pro, debug) with flutter-tester, 2026-12-03.

## Open — from the Android release test run (1.0.0 APK, emulator)
- **(FIXED, see Done)** **Explore filters drop unscored anime; Upcoming always errors.** Not release-only; affects all platforms. The default score range is `RangeValues(0, 9.9)` (`filter_anime_bottom_sheet.dart:32`, `:195`), but `scoreChanged` checks `end < 10` (`:142`), so it's always true and every Apply/Reset sends `min_score=0.0&max_score=9.9`. API check: `status=upcoming` 577 results → 0 with the score params; `airing` 365 → 217. Fix: compare against 9.9 (or default to 10).
- **(FIXED, see Done)** **Empty results show as an error.** `anime_repo_impl.dart:49` throws `HttpException("No animes found.")` on an empty list, so the Explore empty state (`anime_explore_view.dart:126`) never shows and you get "Couldn't load this / Try again". Fix: return an empty result.
- No release-only failures: no Dart/Dio/JSON/MissingPlugin errors, no 429s. Release builds do print under the `flutter` tag; Dio logging is off in release (`enabled: kDebugMode`).
- Android UI: white status-bar icons unreadable on bright posters (anime/character details), so add a scrim. Landscape body ignores the display cutout, so use `SafeArea(left/right)`. Filter sheet leaves a black strip above the gesture nav; the Producers dropdown is a placeholder (Airing/Finished, only `print`s, `:823-837`); "Descending" clipped. Pull-to-refresh on Explore swaps the grid to skeletons. Empty nicknames show "Nicknames: " (`anime_character_details_view.dart:238`). Home Upcoming items show "Unknown youtube title", 0/0/0. VA picture header is a grey box for ~3 s.
- The release APK is arm64-only, so it won't install on 32-bit/x86 phones.

## Open — from the iOS test run
- **Drawer → Recents does nothing**: the case is commented out in `home_view.dart` (~line 257), so index 2 falls through to Home and the drawer highlights Recents. Decide: hide the tile or restore `RecentsView`.
- **Explore release bug (Android)**: works on iOS debug. Next: Android release logcat.
  - `PrettyDioLogger` in `utils/core/api_client.dart` only logs paths containing `'sss'`, so HTTP failures are silent.
  - `SearchAnimeRequest.toQueryParameters()` is an explicit map, so obfuscation probably doesn't break the query; look at response parsing.
- Hide after scrolling far down a long About: content collapses above the viewport and jumps. Fix: `Scrollable.ensureVisible` on the section when hiding.

### UI/UX (most noticeable first)
1. Anime details, collapsed app bar: long title runs under the View poster button.
2. Anime details: synopsis has no side padding (edge to edge); "Characters" header is flush left while "ENDING THEMES" is indented.
3. Favorites: grid/list toggle clipped at the right edge; toggle buttons have no semantics labels; heart buttons always labelled "Favorite".
4. Quick Search: open view is an empty black panel that leaves a strip on the left and the bottom uncovered.
5. Filter sheet: Cancel / Apply only at the very bottom (make sticky); "Exclude Unapproved" chip cut off; return key in the title field doesn't submit. Reset closes the sheet and reapplies defaults immediately (by design, ~line 344, maybe surprising).
6. Home Recent/Ongoing/Upcoming segmented control changes width per tab.
7. Japanese names reversed on VA page and people search (浩史 神谷 → 神谷 浩史); missing parts show "---".
8. VA Details: scroll-to-top FAB covers the role label of the row under it; no semantics label.
9. Minor: two identical "Wikipedia" chips; ambiguous "14-09-26" dates; "You've reached the end" sits on the home indicator; app bar turns brown when scrolled under; no undo on removing a favorite.

## Later
- Tenrai API token / rate limits: make a plan (user will start this when home). iOS run used ~40–45 API calls, no 429s.
- Overall app padding: leaving as is for now.
