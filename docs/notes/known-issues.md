# Known issues and open items (how it stands)

Carried over from the 1.0.1 working notes (`CHANGES-1.0.1.md`, folded in here at 1.0.2).

- **Tenrai rate limits: handled in 1.0.3**, see `network.md` (pacing, 429 retry, memory cache).
- **Japanese names come reversed from Tenrai** (浩史 神谷). Left as the API sends them.
- **Explore on Android release:** the two known causes (score filter always sent, empty result thrown as an error) were fixed in 1.0.1. Check again on the 1.0.2 release APK.
- **The studio "MI" can't be found in the producer picker.** More than 100 more popular names contain "mi" and Tenrai returns at most 100 per request. It has 2 titles; a second request on every broad search wasn't worth it.
- Still open from the 1.0.0 Android run: Home Upcoming items show "No trailer yet" and 0/0/0; VA picture header is a grey box for ~3 s; app bar turns brown when scrolled under; return key in the filter title field doesn't submit; Reset in the filter sheet closes it and reapplies defaults immediately.
- **The release APK is arm64-only**, so it won't install on 32-bit/x86 phones.
- **Overall app padding:** left as is.
- **iOS simulator: Explore's filter sheet can empty the accessibility tree.** It happens once the "Search by Title" field has scrolled out of view, and lasts until the app restarts. Taps still work. A separate `Semantics` container (worse) and a plain `hintText` (no change) didn't help; the cause may be in Flutter's iOS engine, not proven. Check with VoiceOver on a real iPhone.
- **Dragging the filter sheet's handle up doesn't expand it;** dragging its content does (the handle belongs to the modal, not to `DraggableScrollableSheet`).
- **Favorites can say "No favorites yet" for a moment** on a newly signed-in phone that loses its connection before Firestore answers (Recents handles this, REC-14).
