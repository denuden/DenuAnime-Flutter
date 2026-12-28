# Profile and account (how it works)

- **Where it is:** the user card in the drawer opens `ProfileView`. Guests have no profile. The details come from `AuthCubit` (the auth stream hears every change); `ProfileCubit` only runs actions, and its state is "busy or not". Every action returns a `ProfileResult`.
- **Sheets** share `ProfileFormSheet`: check the fields, save, and when Firebase answers `requires-recent-login`, `showConfirmPasswordDialog` asks for the password and the save runs again by itself.
- **Google-only accounts** (`AppUserModel.hasPassword` false) don't see Update password or Update email.
- **Password rule** is the app's own: 8 characters with letters and numbers. Firebase alone would accept 6.
- **Photo:** stays on the phone in `profile_photos/` (`ProfilePhotoStore`); Firebase keeps only `denuanime-photo:<file name>`. `toAppUser` turns that into a path, or falls back to the Google photo, then the first letter, on another phone. The file name is new each time, or the image cache shows the old photo. No gallery or camera permission on Android: `image_picker` opens the phone's own picker and camera app.
- **Delete account** (`ProfileFirebaseRepoImpl.deleteAccount`), in this order: reauthenticate (nothing is deleted before it passes), `users/{uid}/favorites`, `recents` where `userId` is the user, the Auth account, then the phone. **A new collection with user data must be added to `_deleteData` and to `hosting/privacy.html`.**
  - Reads use `Source.server`: offline, the phone's copy could miss some, and those would stay online. Each step waits 15 s, then says the connection was lost; trying again is safe.
  - Firestore's offline copy can only be cleared before Firestore is used, so `OfflineData` leaves a marker file and the next signed-out app start clears it. Known, very rare: if someone signs in before that restart, the marker waits, and a later signed-out start also drops anything that account saved offline and never sent.
  - The clean-up hangs on the delete itself, so it also runs when Firebase answers after the 15 s. If the answer never came, a retry finds `user-not-found` on reload and treats the account as deleted.
- **Email links** (verify, change email): the link is `https://denu-anime.firebaseapp.com/__/auth/links?link=…`. The intent filter in the manifest opens the app, and `EmailLinkHandler` (above `MaterialApp`, which would otherwise look for a page with that name) finishes it with a snackbar. No extra package.
  - Android opens the app without asking only if the signing key's **SHA-256** is in Firebase (Project settings > the Android app). SHA-1 alone isn't enough.
  - iOS would need a paid Apple developer account, so there `_linkSettings` is null and Firebase's web page finishes the link.
  - Changing the email ends the session: `refresh` then signs out, and the snackbar says to sign in with the new email. Password reset still uses Firebase's web page.
- **Legal pages** are in `hosting/`, live at `https://denu-anime.web.app/privacy` and `/terms`. Publish with `firebase deploy --only hosting --project denu-anime` (free Spark plan). When the app starts saving something new, change the privacy page in the same PR.
