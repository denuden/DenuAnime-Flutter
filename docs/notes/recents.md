# Recents (how it works)

- **Flow:** `AnimeDetailsView` calls `RecentsCubit.saveVisit` once per opening, when the details load → `AnimeRepo` → `AnimeFirebaseDatasource.saveRecent`. Errors only go to the debug log.
- **Data:** top-level `recents` collection, document id `{uid}_{malId}`, so a revisit overwrites and needs no read. `date_visited` is the server's time, so an offline visit gets the time it synced.
- **Needs a composite index:** `userId` ascending, `date_visited` descending. Without it the listener fails with `failed-precondition`, and the debug log has the link that creates it. Rules and index are set in the Firebase console, not in this repo.
- **Paging:** one live listener on the newest 15 plus one-shot pages (`getRecentsBefore`, a cursor on the last date). A growing limit would read the loaded anime again. Everything is merged by `mal_id` in `_loaded`; the live copy always wins, because a pending visit carries the phone's clock until the server answers.
- **Visits waiting offline have no server date.** `RecentAnimeModel.listFromFirebase` gives each a guessed time in Firestore's order (newest first) and sets `isPending`. The guess changes on every update, so the gap check compares only their ids.
- **Gap reset:** when the last live anime isn't a loaded one, more than a page changed at once, so the list starts over from the live page.
- **Cache vs server:** `snapshots(includeMetadataChanges: true)` is needed, or nothing says that the server confirmed an unchanged cached answer. The first server answer replaces the cached anime; merging them could leave a hole in the paging. Until then `isSyncing` is true and `hasNextPage` false.
- **Older pages use `Source.server`:** offline, a short cached page would look like the end of the history.
- **What loads more:** scrolling towards the end, or a page that doesn't fill the screen (large tablets). Not the bounce after pull-to-refresh, not switching views, and after a failure only Retry.
- **Pull-to-refresh is only the animation**; the list is already live.
- **Sign-out:** `AuthGate` calls `RecentsCubit.stop()`. `_loadId` drops a page that arrives afterwards.
