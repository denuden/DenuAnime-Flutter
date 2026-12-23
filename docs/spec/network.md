# Network spec (prefix NET)
How the app talks to the Tenrai API (4 requests/second, 120/minute): pacing requests, retrying when told to slow down, and caching responses so fewer calls are needed.

| ID | Requirement | Why | Status | Proven by |
|---|---|---|---|---|
| NET-1 | At most 3 Tenrai requests start in any 1-second window and at most 100 in any 60-second window; extra requests wait and go out in the order they were made. | Home fired 4 at once and went over the limit | done | `test/utils/network/rate_limit_interceptor_test.dart` "NET-1 …" |
| NET-2 | Home starts all of its section loads at once, with no fixed delay, and relies on NET-1 for pacing. | the hand-tuned 3 s delay slowed Home and didn't cover other screens | done | manual: cold start Home, all sections load, no "Too many requests"; debug log shows 3 requests then 2 about 1 s later |
| NET-3 | A 429 response is retried after its `Retry-After` time (1 s if missing), up to 2 times; only then is the error shown. A `Retry-After` over 10 s is not waited for. | a short burst shouldn't show an error screen | done | `test/utils/network/retry_429_interceptor_test.dart` "NET-3 …" |
| NET-4 | Successful responses are kept in memory, genres for 24 hours and everything else for 10 minutes; a repeat request within that time is answered without a network call. | going back to a screen refetched data seconds old | done | `test/utils/network/api_client_test.dart` "NET-4 …" |
| NET-5 | Pull-to-refresh always fetches fresh data from the network. | refresh must not show stale cache | done | `test/utils/network/api_client_test.dart` "NET-5 …" + manual: pull to refresh on each of the 6 screens |
| NET-6 | Identical requests in flight at the same time share one network call and get the same answer. | two widgets asking for the same thing cost two calls | done | `test/utils/network/api_client_test.dart` "NET-6 …" |
| NET-7 | The app version is 1.0.3. | fix release | done | `pubspec.yaml` 1.0.3+4 |
| NET-8 | A 200 answer that isn't JSON (a Wi-Fi login page) counts as a failure and is never cached; an empty genre list is asked for again before it is believed. | one bad answer hid the genres for a day | done | `test/utils/network/api_client_test.dart` "NET-8 …" |
