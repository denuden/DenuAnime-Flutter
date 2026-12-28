# Play Store spec (prefix PLAY)
What Google Play's policies need from DenuAnime. Audited 2026-12-28.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| PLAY-1 | Adult-rated anime (Rx) and anime with nudity (R+) never appear on Home, Explore, search, schedules or seasons. | Google Play bans hentai; Explore can list it today | done | `test/features/anime/adult_content_test.dart` "PLAY-1 …"; manual: search a known adult title in Explore, nothing shows |
| PLAY-2 | The filters offer no Rx or R+ rating and no Hentai or Erotica genre; the SFW switch goes away because it's always on. | choosing them would show nothing, or adult titles | done | `test/features/anime/adult_content_test.dart` "PLAY-2 …" |
| PLAY-3 | Opening an anime rated Rx, or with the Hentai or Erotica genre, another way (a recommendation, a related title, an old favorite or recent) shows "This title isn't available" with no picture. | those lists don't go through the filter | done | `test/features/anime/adult_content_test.dart` and `anime_details_visit_test.dart` "PLAY-3 …" |
| PLAY-4 | Privacy Policy and Terms open from the drawer and from Sign In and Register, for guests too. | Google wants the policy inside the app | approved | |
| PLAY-5 | The app says it's an unofficial fan app, not affiliated with MyAnimeList, Tenrai or any studio. | avoids looking official | approved | |
| PLAY-6 | Android doesn't back up the app's data. | a deleted account's data could come back from a backup | approved | |
