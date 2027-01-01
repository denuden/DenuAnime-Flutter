# DenuAnime

An anime companion app for Android. Find your next anime, look up the characters and the voice actors behind them, and keep a list of what you want to watch next and what you've already finished, synced to your account.

**[⬇️ Download the latest APK](https://github.com/denuden/DenuAnime-Flutter/releases/latest)** (Android 7.0+, 64-bit phones). Every version is on the [Releases](https://github.com/denuden/DenuAnime-Flutter/releases) page.

<p align="center">
  <img src="docs/media/01-landing.png" width="30%" alt="Landing screen" />
  <img src="docs/media/02-login.png" width="30%" alt="Login" />
  <img src="docs/media/03-home-people-carousel.png" width="30%" alt="Home: top people carousel" />
</p>
<p align="center">
  <img src="docs/media/04-home-recommendations.png" width="30%" alt="Home: recommendations" />
  <img src="docs/media/05-home-recents.png" width="30%" alt="Home: recent, ongoing and upcoming anime" />
  <img src="docs/media/06-explore.png" width="30%" alt="Explore anime" />
</p>
<p align="center">
  <img src="docs/media/07-explore-filter.png" width="30%" alt="Explore filters" />
  <img src="docs/media/08-favorites-list.png" width="30%" alt="Favorites as a list" />
  <img src="docs/media/09-favorites-grid.png" width="30%" alt="Favorites as a grid" />
</p>
<p align="center">
  <img src="docs/media/10-anime-details.png" width="30%" alt="Anime details" />
  <img src="docs/media/11-character-details.png" width="30%" alt="Character details" />
  <img src="docs/media/12-person-details.png" width="30%" alt="Voice actor details" />
</p>

## Features
- **Home.** A carousel of top people, recommendations with "why we recommended this", and the latest airing schedule plus this season's ongoing and upcoming anime, all with pull to refresh.
- **Quick Search.** Search anime by title, with your recent searches kept for next time.
- **Explore with filters.** Narrow anime down by genre (or exclude genres), producer, type, status, rating, score range and start/end date, then sort by score, rank, popularity, members, episodes, title or date.
- **Anime details.** Score, rank, popularity and members, episodes, broadcast and duration, studios, producers and licensors, where to stream it, opening and ending theme songs, related media, the cast with their voice actors, and the YouTube trailer.
- **Characters and voice actors.** Each character's bio, pictures and voice actors, and each voice actor's bio, roles and photos. Search people by name, or browse the top people.
- **Favorites.** Save any anime and mark it "Up Next" or "Watched". View them as a list or a grid, and filter them. They're stored in your account, so they sync across devices.
- **Recents.** Every anime you open is kept in your account, last visited first, as a list or a grid.
- **Account.** Email and Google sign-in, and registration, with Firebase Auth. A Profile page to change your name, photo, email or password, or delete your account and its data.
- **Loading and empty states.** Skeleton placeholders while content loads, and a clear message with Retry when something is empty or fails.

## Tech stack
- **Flutter** and **Dart**, Material 3, dark theme
- **flutter_bloc** (Cubits) with feature folders split into data / domain / presentation
- **Dio** for the REST API
- **Firebase Auth** and **Cloud Firestore** for accounts, favorites and recents
- **cached_network_image**, **skeletonizer**, **webview_flutter**, **url_launcher**
- Release builds are arm64-only, signed, minified with R8 and Dart-obfuscated

## Data
Anime, character and people data comes from MyAnimeList through the [Tenrai API](https://api.tenrai.org), a Jikan-compatible API. DenuAnime is a fan project and isn't affiliated with MyAnimeList, Tenrai or any studio. All anime titles, images and trademarks belong to their owners.

The app leaves out anime rated for adults or nudity. Some titles still have mature themes, so it's recommended for ages 18 and over.

[Privacy Policy](https://denu-anime.web.app/privacy) · [Terms](https://denu-anime.web.app/terms)

## How it was built
I built the first version of DenuAnime myself, starting in June 2026: the app structure, the Cubit and feature-folder patterns, the API layer, the screens, and Firebase email sign-in and favorites. From December 2026, later features such as Google sign-in, Recents and the Profile page were built with Claude Code as a coding partner, using my spec-first workflow: I decided what each feature should do, and checked every change before merging it. Claude Code also helped with UI fixes, releases and this README.

## License
Copyright (c) 2026 Von Denuelle L. Tandoc (denuden). All rights reserved.
The code is public for viewing only. See [LICENSE](LICENSE).
