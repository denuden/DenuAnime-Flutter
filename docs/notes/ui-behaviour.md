# UI behaviour (how it works)

- **See more / Hide grows and shrinks from the top.** Every expandable text uses `AnimatedSize(alignment: Alignment.topLeft)` (`sypnosis_section.dart`, `anime_character_details_view.dart`, `person_details_view.dart`, `recommendation_item.dart`). The default alignment is centre, which looked like it expanded from the middle.
- **Hide scrolls back to the section top.** Each section has a `GlobalKey`; on Hide, `revealSectionTop` (`lib/utils/reveal_section.dart`) runs `Scrollable.ensureVisible` with `keepVisibleAtStart` before `setState`. It's a no-op when the top is visible, and the viewport subtracts pinned app bars. For reviews the key is on the whole `Card` so the author row is included.
- **Landscape cutouts:** anime and character details wrap only the content slivers in `SliverSafeArea(top/bottom: false)` + `SliverMainAxisGroup`, so the header image stays full-bleed; the header titles add `MediaQuery.paddingOf(context).left/right`. VA details uses a normal `AppBar`, so its whole body is in `SafeArea(top/bottom: false)`.
- **Search panels are full screen.** `SearchAnchor(isFullScreen: true)` in `anime_search_view.dart` and `search_person_view.dart`; the anchored popup left uncovered strips. Suggestions: typed text → one "Search for …" tile; empty field → history, or a hint when there's none.
- **Home segmented control:** `showSelectedIcon: false`, since the checkmark is what changed its width.
- **Favorites Undo** (`anime_favorites_view.dart`): the snackbar shows right after the tap, also offline; if the removal really fails, `MainShell`'s message replaces it. Undo re-adds with `FavoriteAnimeRequest.restoreAddedAt` / `restoreWatchState` (from `AnimeDetailsModel.added_at_date` / `watch_state`), so the item keeps its place in Recently Added. The cubit is captured first, so Undo works after leaving the screen.
- **External link chips:** `externalLinkLabels` adds the language subdomain or host to names that repeat ("Wikipedia (EN)" / "(JA)").
- **Accessibility labels:** hearts (`FavoriteButton`) say Add to / Remove from favorites; Favorites toggle segments and the back-to-top FABs have tooltips.
- **Filter values live in one place:** `DropdownMenuFilter` holds the labels and API values for type, status and rating; Explore's sheet builds its dropdowns from them. Tenrai's rating codes are `r17` (R) and `r` (R+).
- **Home keeps one `_carouselRequest`** for loading, refresh and Try again. The chosen genres live in `AnimeCubit._selectedGenres`, so reloading the genre list doesn't clear them.
- **Explore's genre picker reads `AnimeRepo` directly.** The sheet sits above Explore's own cubit, so `AnimeCubit` there is Home's.
- **Favorites rows have a fixed height** (they animate with `AnimatedPositioned`), worked out from the text size. Change the formula when a row gets another line.
- **Details headers:** `HeaderTitles` fades the titles over the header's own height (it is shorter in landscape) and shrinks them only when large text would reach the buttons.
- **In-app browser retry uses `loadRequest`, not `reload`:** on iOS `reload` does nothing when no page has loaded yet.
