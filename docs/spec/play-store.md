# Play Store spec (prefix PLAY)
What Google Play's policies need from DenuAnime. Audited 2026-12-28.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| PLAY-1 | Adult-rated anime (Rx) and anime with nudity (R+) never appear on Home, Explore, search, schedules or seasons. | Google Play bans hentai; Explore can list it today | done | `test/features/anime/adult_content_test.dart` "PLAY-1 …"; manual: search a known adult title in Explore, nothing shows |
| PLAY-2 | The filters offer no Rx or R+ rating and no Hentai or Erotica genre; the SFW switch goes away because it's always on. | choosing them would show nothing, or adult titles | done | `test/features/anime/adult_content_test.dart` "PLAY-2 …" |
| PLAY-3 | Opening an anime rated Rx or R+, or with the Hentai or Erotica genre, another way (a recommendation, a related title, an old favorite or recent) shows "This title isn't available" with no picture. | those lists don't go through the filter | done | `test/features/anime/adult_content_test.dart` and `anime_details_visit_test.dart` "PLAY-3 …" |
| PLAY-4 | Privacy Policy and Terms open from the drawer and from Sign In and Register, for guests too. | Google wants the policy inside the app | done | `test/features/profile/profile_view_test.dart` "PROF-11 PLAY-4 …"; manual: Sign In and Register |
| PLAY-5 | The app says it's an unofficial fan app, not affiliated with MyAnimeList, Tenrai or any studio. | avoids looking official | done | `test/features/profile/profile_view_test.dart` "PROF-11 PLAY-4 PLAY-5 …" |
| PLAY-6 | Android doesn't back up the app's data. | a deleted account's data could come back from a backup | done | `allowBackup="false"`, `data_extraction_rules.xml` |
| PLAY-7 | The start page, the menu and Profile say some titles have mature themes and recommend the app for ages 18 and over; guests see it too, with no popup. | ecchi titles still show, and Tenrai's ratings can be wrong | done | `test/features/auth/landing_view_test.dart` and `test/features/profile/profile_view_test.dart` "… PLAY-7 …" |
