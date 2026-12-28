# Profile spec (prefix PROF)
The account page, copied from DenuSpend's Profile: edit, verify, password, email, sign out and delete.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| PROF-1 | Tapping the user card in the drawer opens a Profile page with the photo, name, email and whether the email is verified. | there is no profile page | done | `test/features/profile/profile_view_test.dart` "PROF-1 …" |
| PROF-2 | The user can change their name and photo; the drawer shows the new ones right away. | same as DenuSpend | done | `test/features/profile/profile_view_test.dart` and `profile_photo_store_test.dart` "PROF-2 …" |
| PROF-3 | An unverified email shows a "Send link" button; once verified, Profile shows it as verified the next time it's opened. | same as DenuSpend | done | `test/features/profile/profile_view_test.dart` "PROF-3 …"; manual: open the link from a real email |
| PROF-4 | The user can change their password by typing the new one twice; mismatched or weak passwords are explained under the field. | same as DenuSpend | done | `test/features/profile/profile_view_test.dart` "PROF-4 …" |
| PROF-5 | The user can change their email; it changes only after they open the link sent to the new address. | a typo can't lock them out | done | `test/features/profile/profile_view_test.dart` "PROF-5 …"; manual: open the link from a real email |
| PROF-6 | When Firebase asks for a recent sign-in, the app asks for the password, then finishes the change by itself. | no lost input | done | `test/features/profile/profile_view_test.dart` "PROF-6 …" |
| PROF-7 | People who only use Google don't see Update password or Update email. | those can't work for them | done | `test/features/profile/profile_view_test.dart` "PROF-7 …" |
| PROF-8 | Delete account explains what is lost, asks for the password (or the same Google account), and needs a slide to confirm. | can't happen by accident | done | `test/features/profile/profile_view_test.dart` "PROF-8 …" |
| PROF-9 | Deleting removes the user's favorites, recents and account; a wrong password, a different Google account or no internet deletes nothing. | privacy policy and store rule | done | `test/features/profile/profile_view_test.dart` "PROF-9 …", `delete_account_test.dart`; manual: delete a test account, then look in Firestore |
| PROF-10 | Every failure shows a short friendly message, and a second tap while saving does nothing. | same rule as APP-1 | done | `test/features/profile/profile_view_test.dart` "PROF-3 PROF-10 …" |
| PROF-11 | Guests don't see Profile; they still see Sign in. | nothing to manage | done | `test/features/profile/profile_view_test.dart` "PROF-11 …" |
| PROF-12 | Verify and change-email links open inside the app and finish there; an old or used link says so, and never crashes or keeps loading, signed in or not. | user's choice (2026-12-28) | done | `test/features/profile/email_link_test.dart` "PROF-12 …"; manual: a real email |
| PROF-13 | If the connection drops while deleting, the app says so within 15 seconds and the user can try again. | no endless loading | done | `test/features/profile/profile_view_test.dart` "PROF-9 PROF-13 …", `delete_account_test.dart`; manual: airplane mode while deleting |
