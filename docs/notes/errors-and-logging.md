# Errors and logging (how it works)

- **Release shows friendly error text, debug shows the raw error.** `errorMessage(e)` in `lib/utils/core/error_message.dart` maps `DioException` types (timeouts, connection error, 429, 404, 5xx) to `ErrorText` lines; anything else is `ErrorText.generic`. Debug (`kDebugMode`) returns `e.toString()` so you can still diagnose.
- **Where it's used:** the catch-all branches of `AnimeCubit`, `PeopleCubit`, `CharacterCubit`, the genre snackbar in `filter_anime_bottom_sheet.dart`, and `FavoriteCubit._favoriteError`. `on HttpException` branches keep `e.message`: those are the app's own texts thrown by the repos.
- **ErrorText lines don't say "try again".** `ErrorRetry` already shows "Couldn't load this" plus a Try again button; the line is only the reason.
- **Favorites keep their own texts.** `FavoriteException` messages (e.g. "You're offline…") are written by the app and shown as is; the datasource's catch-alls go through `errorMessage`.
- **Release prints nothing from Dart.** `main()` in `lib/main.dart`: in release, `debugPrint` is a no-op and `_start` runs inside `runZoned` with a `print` hook that drops everything (packages' `print` too). Binding init, Firebase init and `runApp` all run in that one zone, so there's no zone mismatch. Native SDK logs (Firebase) still appear in logcat; they're outside Dart.
- **The Dio logger is debug-only and filtered on purpose.** `PrettyDioLogger` in `lib/utils/core/api_client.dart` has `enabled: kDebugMode` and only logs paths containing `'sss'`, so logcat isn't cluttered. Change the filter to a real path when you need to see a call.
- **Favorite and watch-state errors show in `MainShell`,** not on each page: the snackbar appears on whatever page is on top. `FavoriteException.isQueued` means offline: the change is on the phone and syncs later, so `toggleFavorites` still returns true and Undo is offered.
- **Snackbars with an action stay forever by default in Flutter.** Ours set `persist: false`.
- **Email sign-in:** `emailAuthErrorMessage` maps the known Firebase codes to friendly lines, also in debug; unknown ones are raw in debug only.
