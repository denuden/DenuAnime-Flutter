# Navigation spec (prefix NAV)
The drawer and the pages it opens: Home, Favorites and Recents.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| NAV-1 | Choosing a drawer item switches the page at once, with no fade, while the one shared drawer closes over the new page. | the whole screen faded while the drawer was closing | done | `test/features/main/main_shell_test.dart` "NAV-1 …" |
| NAV-2 | Going to another drawer page and back keeps each page's scroll position and chosen view. | Home was rebuilt each time | done | `test/features/main/main_shell_test.dart` "NAV-2 …" |
| NAV-3 | Back closes an open drawer first, then returns to Home from another drawer page, and leaves the app only from Home. | | done | `test/features/main/main_shell_test.dart` "NAV-3 …" |
| NAV-4 | The "Signing out..." dialog and sign-out errors show from every drawer page. | they only worked on Home | done | `test/features/main/main_shell_test.dart` "NAV-4 …" |
| NAV-5 | A drawer page loads its data the first time it is opened, not at app start. | no reads for unopened pages | done | `test/features/main/main_shell_test.dart` "NAV-5 …" |
| NAV-6 | For a guest the drawer shows "Guest" and a Sign in button instead of Sign out. | a guest has nothing to sign out of | done | `test/features/main/main_shell_test.dart` "NAV-6 …" |
| NAV-7 | With Android gesture navigation, a swipe that starts just inside the screen edge opens the drawer; the very edge stays Back. | Back covered the whole swipe area | done | `test/features/main/main_shell_test.dart` "NAV-7 …" |
