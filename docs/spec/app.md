# App spec (prefix APP)
App-wide behaviour that isn't owned by one feature: how errors and logs show, expandable text, landscape layout, search panels, accessibility labels and small display rules.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| APP-1 | In release builds a failed network call shows a short friendly message (no URL, status dump or exception text); debug builds show the full error. | raw Dio text leaked into release screens | done | `test/utils/error_message_test.dart` "APP-1 …" |
| APP-2 | In release, the app's own code prints nothing to the device log (no `print`, `debugPrint` or HTTP logger output). Debug keeps the HTTP logger's path filter as it is. | release logs can leak URLs, tokens and user data | done | manual: release APK, `adb logcat --pid $(adb shell pidof com.gmail.vondenuelle.denuanime)`: no request/response or print lines |
| APP-3 | Tapping "Hide" on an expanded section whose top is scrolled above the screen scrolls back to that section's top, so the page doesn't jump past it. | collapsing above the viewport made the page jump | done | manual: expand a long About/synopsis/review, scroll past it, tap Hide → lands at its top |
| APP-4 | "See more" / "Hide" grows and shrinks from the section's top edge, not from its centre. | expansion looked like it came from the middle | done | manual: tap See more / Hide, text grows and shrinks from the top edge |
| APP-5 | In landscape, the anime, character and VA details screens keep their content clear of the display cutout and side system bars. | Android landscape drew under the cutout | done | manual: landscape on a cutout phone, anime/character/VA details content clear of the cutout |
| APP-6 | Quick Search and People search open full screen, and with no past searches they show a hint instead of an empty panel. | the panel was an empty black box leaving strips uncovered | done | manual: open each search with no history (hint), type (Search for tile), with history |
| APP-7 | The Home Recent / Ongoing / Upcoming control keeps the same width whichever tab is selected. | it changed width per tab | done | manual: switch Recent/Ongoing/Upcoming, control width stays the same |
| APP-8 | The back-to-top button on VA Details and Anime Details has a screen-reader label, and the last row can scroll clear of it. | it covered a role label and had no label | done | manual: long-press back-to-top shows "Back to top"; VA last row scrolls above it |
| APP-9 | Heart buttons announce "Add to favorites" or "Remove from favorites", and the Favorites grid/list toggle announces "Grid view" / "List view". | buttons had no or wrong labels | done | manual: long-press heart and grid/list toggle, or TalkBack/VoiceOver |
| APP-10 | External links that share a name are told apart by their site, e.g. "Wikipedia (EN)" and "Wikipedia (JA)". | two identical "Wikipedia" chips | done | `test/features/anime/external_link_labels_test.dart` "APP-10 …" |
| APP-11 | Trailer dates on Home show as "Sep 4, 2026" (short month, no leading zero). | "14-09-26" was ambiguous | done | manual: Home trailer card shows e.g. "Sep 4, 2026" |
| APP-12 | "You've reached the end" on Explore sits above the home indicator. | it sat on the gesture bar | done | manual: Explore to the end on a gesture-nav phone |
| APP-13 | Removing a favorite on the Favorites screen shows a snackbar with Undo, and Undo adds it back with its original added date and watch state. | no way to undo a mis-tap | done | manual: remove a favorite, Undo → same spot in Recently Added, same watch state |
| APP-14 | The app version is 1.0.2. | release | done | `pubspec.yaml` 1.0.2+3 |
| APP-15 | With large text on a small phone, the Favorites and Recents titles and headers, the drawer header, and Home's Top People and Recommendations rows don't overflow. | overflow stripes and cut text | done | `test/features/anime/recents_view_test.dart` "APP-15 …" (list header); manual: font size at maximum, open the drawer and scroll Home |
| APP-16 | In landscape, Home, Favorites and Recents keep clear of the display cutout. | content sat under the notch | done | manual: landscape on a cutout phone |
| APP-17 | In Related Media, an anime opens its details; a manga or anything else opens its web page. | manga and anime ids overlap, so an unrelated anime opened | done | `test/features/anime/related_media_test.dart` "APP-17 …" |
