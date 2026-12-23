# Recents spec (prefix REC)
The Recents page in the drawer: a history of the anime the user opened, saved in Firestore per account.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| REC-1 | Opening an anime's details saves it to the user's history once its details have loaded. | the history is what the user visited | done | `test/features/anime/anime_details_visit_test.dart` "REC-1 …" |
| REC-2 | Opening an anime already in the history updates its visited date and moves it to the top; it never appears twice. | last visited comes first | done | `test/features/anime/recents_cubit_test.dart` "REC-2 …"; manual: Firestore has one `{uid}_{malId}` document per anime |
| REC-3 | Recents lists anime by last visited, newest first, and a new visit shows up without a refresh. | live list | done | `test/features/anime/recents_cubit_test.dart` "REC-3 …" |
| REC-4 | Recents loads 15 anime at first and 15 more each time the user scrolls to the end; there is no limit on the history's length. | 15 reads per page | done | `test/features/anime/recents_cubit_test.dart`, `test/features/anime/recents_view_test.dart` "REC-4 …" |
| REC-5 | Loading an older page doesn't read the already loaded anime from Firestore again. | cost | done | `test/features/anime/recents_cubit_test.dart` "REC-5 …" |
| REC-6 | The user can switch between grid and list; switching reads nothing from Firestore and keeps the loaded anime. | only the layout changes | done | `test/features/anime/recents_cubit_test.dart`, `test/features/anime/recents_view_test.dart` "REC-6 …" |
| REC-7 | Pull to refresh shows the refresh animation only and reads nothing from Firestore. | the list is already live | done | `test/features/anime/recents_view_test.dart` "REC-7 …" |
| REC-8 | Each item shows poster, title, score, season, year and when it was visited; there is no favorite button. | favorites are in the details | done | `test/features/anime/recents_view_test.dart` "REC-8 …"; `test/utils/visited_label_test.dart` |
| REC-9 | Tapping an item opens its details. | | done | `test/features/anime/recents_view_test.dart` "REC-9 …" |
| REC-10 | With no history, Recents shows a "No recents yet" message with an Explore button. | no blank page | done | `test/features/anime/recents_view_test.dart` "REC-10 …" |
| REC-11 | A history save that fails or happens offline never blocks the details screen or shows an error there. | history is secondary | done | `test/features/anime/recents_cubit_test.dart` "REC-11 …"; manual: open an anime in airplane mode, no history error shows |
| REC-12 | Signing out clears the loaded history, so the next account never sees it. | privacy | done | `test/features/anime/recents_cubit_test.dart`, `test/features/auth/auth_gate_test.dart` "REC-12 …" |
| REC-13 | Guests who open Recents or Favorites see a sign-in message with a Sign in button and no grid/list switch, and nothing is read from Firestore. The sign-in page offers Create account. | an error or an endless spinner can't be fixed by retrying | done | `test/features/anime/recents_view_test.dart` "REC-13 …" |
| REC-14 | Until the server answers, Recents shows what the phone has with "Syncing your history" and never says it is synced; it never says there is no history, and loads no older page, before that. After 5 seconds it also says to check the internet connection. | the phone's copy can be empty or old | done | `test/features/anime/recents_cubit_test.dart`, `test/features/anime/recents_view_test.dart` "REC-14 …" |
