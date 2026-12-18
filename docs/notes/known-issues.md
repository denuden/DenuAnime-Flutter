# Known issues and open items (how it stands)

Carried over from the 1.0.1 working notes (`CHANGES-1.0.1.md`, folded in here at 1.0.2).

- **Tenrai API token / rate limits: no plan yet.** Next after 1.0.2. An iOS run used about 40–45 calls with no 429s; a 429 now shows "Too many requests right now" in release.
- **Drawer → Recents does nothing.** The case is commented out in `home_view.dart`, so index 2 falls through to Home. Being rebuilt by hand.
- **Japanese names come reversed from Tenrai** (浩史 神谷). Left as the API sends them.
- **Explore on Android release:** the two known causes (score filter always sent, empty result thrown as an error) were fixed in 1.0.1. Check again on the 1.0.2 release APK.
- **Filter sheet Producers dropdown is a placeholder** (Airing/Finished, callback empty).
- Still open from the 1.0.0 Android run: pull-to-refresh on Explore swaps the grid to skeletons; Home Upcoming items show "Unknown youtube title" and 0/0/0; VA picture header is a grey box for ~3 s; app bar turns brown when scrolled under; return key in the filter title field doesn't submit; Reset in the filter sheet closes it and reapplies defaults immediately.
- **The release APK is arm64-only**, so it won't install on 32-bit/x86 phones.
- **Overall app padding:** left as is.
