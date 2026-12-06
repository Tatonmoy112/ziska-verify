# Track & Trace - Flutter Application Architecture

| Field | Value |
|---|---|
| Version | 2.0 |
| Date | 2026-11-16 |
| Platforms | Flutter Android and iOS |
| Backend | ProtectB mobile-app-api, `/v1/clients/{slug}/` |
| Contract baseline | ProtectB mobile guide dated 2026-11-16; mobile decisions D1-D63, including D56 and D58-D63 |
| Evidence | `docs/protectb-api/` is the app-owned contract snapshot, copied from `ProtectB-DOCS-initial` at commit 4ec8318 (2026-11-18) and rechecked against `ProtectB-DOCS` at 5d96a91 (2026-11-22: `mobileApp/` unchanged), updated from e163a52 (2026-11-23) and cbc9185 (2026-11-29: DEC-430's QR path, DEC-431's lookup answer: `at`, `city`, `consumer`, no `count`), and c754f5c (2026-11-30: the guides agree after DEC-431; the genuine example renamed "200 valid: genuine"), with the backend team's notice `2026-11-25-lookup-answer-change.md` (the source of truth for the lookup answer, user 2026-11-30); its Postman examples drive contract and flow tests |

The previous architecture is preserved in `docs/archive/app-architecture-1.6.md` for traceability. Its hidden-code submission, bulk endpoint, everyone scope, retail administration, and certificate requirements are superseded.

## 1. Product and scope

Track & Trace serves a single client's officials. The backend decides authenticity and records checks. Consumers use the verification website, whose QR links the app parses without opening them.

- One client per build; the HTTPS API host and client slug are configuration.
- Authenticated single lookup by serial or QR, continuous QR scanner sessions, serial stacks, own history and session browsing, incident reports and photos, retail-user picking, and profile/support.
- Public access requests are applications for office approval; they never log the applicant in.
- Online only. No offline submission queue, local product database, or persisted scan results.
- No hidden-code entry, everyone's history, retail-user administration, certificates, GPS, barcodes, or consumer verification requests.
- Unrelated release work is tracked in `docs/release-backlog.md`.

## 2. Toolchain

Flutter 3.41.9 and Dart 3.11.5 are pinned through `.fvmrc`; Android uses JDK 17. Use the locked dependency versions. Existing packages provide BLoC/Cubit, Dio, go_router, GetIt, Freezed/JSON generation, secure storage, QR scanning, photos, and localization. Every plugin remains behind a core wrapper: the interface in `core/services/<area>/<name>_service.dart`, the plugin in its own file named after its class (for example `mobile_scanner_service.dart`), which only `app/bootstrap.dart` imports (2026-11-24, production audit P-7; checked by rules R15 and R16).

PDF and image dependencies are development-only for the manual QR-sheet generator. Printing and certificate sharing are not application dependencies.

## 3. Engineering principles

Use small constructor-injected interfaces and feature-first layering. Domain entities, validators, and repository interfaces are pure Dart. Repositories return `Result<T>` and typed `Failure` objects rather than throwing through presentation. Unknown response fields are ignored; unknown verification outcomes are never shown as valid.

Generated JSON, Freezed, and localization files are regenerated and committed, never edited by hand.

Domain entities (and `CursorPage`) are Freezed values: equal when their fields are, with lists that cannot be changed through them; the two outcomes (`LoginOutcome`, `PreparedInput`) are sealed Freezed unions. A state that holds equal entities is an equal state (2026-11-25, production audit P-44). Classes of static rules only, such as `ReportRules`, stay plain. A value that holds a secret writes its own `toString` without it (`AccessRequest`, `LoginOutcome`), as a generated one prints every field.

**One name and one place for each kind of thing** (2026-11-25, production audit P-43):
- a feature's use cases, DTOs and mappers are in `<area>_usecases.dart`, `<area>_dtos.dart` and `<area>_mappers.dart`;
- a service interface in `core/services/` is `<name>_service.dart` and holds no implementation: each implementation has its own file (`secure_phone_id_service.dart`, `network_picture_image_service.dart`, `no_op_crash_reporting_service.dart`);
- route paths are written only in `RoutePaths`, and the permission each guarded path needs only in `routePermissions` (`app/router/route_permissions.dart`), which cannot be changed at run time;
- the app's two app-wide cubits, the profile's and the language's, are both made and closed by `App`; the language is read first (`readLanguage`);
- a part of a screen is a widget class, not a method returning a `Widget`, and `build` makes nothing (the check tab's camera session is made when the role may check an item).

## 4. Architecture and data flow

Presentation calls domain use cases only, never a repository interface (2026-11-24, production audit P-3). A repository never calls a use case (rule R21, 2026-11-25, P-29). What turns one feature's data into another's lives in `lib/app/bridges/`, the composition root, not in the routes (2026-11-25, P-30). A use case validates its input before the repository: invalid input is a `ValidationException` and nothing is sent; a screen may check first only to say so (2026-11-25, P-33). Data implements those interfaces, calls API services, parses DTOs, and maps them into domain entities. API services use the shared API client and its envelope/error handling.

- `lib/app/` owns composition, session/profile wiring, route guards, and cross-feature callbacks.
- `lib/features/authentication/` owns login/password and public access requests.
- `lib/features/verification/` owns serial/QR lookup, active scanner sessions, serial stacks, and session summaries/listing.
- `lib/features/history/` owns paginated check records and filters, including session-filtered checks.
- Incidents own report filing/uploading; retail users expose only the incident picker.
- `lib/core/` contains infrastructure and plugin interfaces, and never imports a feature. Its folders depend on one another one way only: `network` (with the Dio session service) uses `services/session`'s interface, never the reverse (2026-11-24, production audit P-8; rule R17).
- Features do not import one another's internals. The app-wide profile entity/Cubit is the existing exception.
- Every API service is an `abstract interface class …ApiService` with a `Dio…` implementation (P-14). These rules are checked on every import by `test/architecture/layer_rules_test.dart` (R1–R19, `docs/test-cases/18-architecture.md`).
- `RecoveredScansBridge` (`lib/app/bridges/`) maps history records into verification-owned recovered row summaries, given to the scan session as a callback (P-30). It also composes report/picker and session/history navigation.

## 5. Core and data services

| Service | Responsibility |
|---|---|
| ApiClient / DioFactory | HTTPS requests, documented parameters, public-request auth bypass, success envelopes, typed errors, raw image bodies |
| AuthInterceptor | Bearer authorization, coordinated renewal, bounded expired-token retry, forced-change signal, forbidden-profile refresh |
| SessionService | Login state, secure token pair, renewal, logout and stale-response protection; on iOS the first start of a new install ends the login the Keychain kept from a removed app, keeping the phone ID |
| PhoneIdService | One cryptographically random installation ID, retained on logout |
| SecureStorageService | Keychain/Keystore for phone ID, passes, and scoped active scan UUIDs |
| ActiveScanStore / ActiveScanStores | UUID v4 creation and recovery-ID storage under a client/official-specific key, made by one recipe; a failure to clear one is logged |
| ScannerService | QR-only preview, lifecycle, torch, permission/plugin errors |
| PhotoService | Pick, normalize orientation, remove metadata, resize/compress, enforce upload size; delete the picked file |
| PictureImageService | Product pictures over HTTPS without API authorization; memory only |
| LauncherService / AppInfoService | Mail/dialler and app version |
| ScreenshotService | Saves a result's picture to the phone's gallery (`gal`; asks for access only where the phone needs it) (N18) |
| LoggerService | Method/path/status/request reference only; secret redaction |

Access requests have a separate repository and use cases. Verification DTOs distinguish ordinary lookup results, scan metadata, session summaries, and serial-tagged stack results. History DTOs retain `session_id` and the legacy history way.

## 6. Authentication and session

Preserve the existing four routing states: unauthenticated, awaiting new-phone code, password-change required, and authenticated.

- Generate the phone ID once from 32 secure random bytes, base64url without padding (43 characters). Never rotate it on logout or an error.
- Decide login by `data.status`: `code_sent` retains the challenge in memory; `logged_in` stores both passes before proceeding.
- Login failures use the same message for wrong email/password, blocked and locked accounts.
- A trusted phone skips the emailed code. A new phone sends the same installation ID with login and with the emailed code.
- Access passes last 15 minutes; rotating refresh passes last 30 idle days. The refresh pass goes only in `auth/refresh`'s body.
- Concurrent expired requests wait for one renewal. Store both replacement passes before retrying each original request once. They are kept in memory first: the old refresh pass is spent and is never sent again (guide §3.4). If the phone cannot store them, the login goes on from memory and the stored spent pair is deleted, so a restart opens Login (TC-SESS-045). Stale responses never end a newer login or restore ended credentials.
- Authenticated `401 unauthenticated` ends the login, except the documented wrong-old-password response from `me/password`.
- Public code/password/access-request errors stay in their respective forms and do not clear another session.
- Whoever makes an account decides whether its first password must be changed (backend D59): the portal and the staff panel tick it by default, an approved access request leaves it off. The app follows `must_change_password` as `logged_in`, `GET me` and renewals send it. Only profile, change password, and logout remain available until it is changed.
- **No "Not now"** (backend D65, DEC-429; guide §3.2; removed 2026-11-23): whoever sets an official's password ticks "must change password" or not (D59), also when replacing a password. Ticked, the login answers `must_change_password: true` and only the change screen and **Log Out** are open until the password is changed; unticked, the app works as usual and the password can be changed in Profile. Fields the guide does not have (`password_change_skippable`, `password_change_pending`) are ignored.
- User-chosen passwords require 8-128 code points, a Unicode letter, a Unicode digit, and no control characters. Show live rule hints and a visibility control before typing.
- A wrong, expired or closed reset code (backend D64: 10 wrong codes in an hour close the reset for 15 minutes, with the same 401) shows "The code is wrong or has expired. Ask for a new code." and **Send a New Code**, which returns to the email step with the email kept. The neutral sentence of step 1 is never contradicted on the reset screen.
- Password change replaces the access pass while keeping the refresh pass. Forgotten-password reset returns to login.

## 7. Permissions

| Permission | Capability |
|---|---|
| `item:lookup` | One-item serial entry or QR scanning |
| `item:bulk_lookup` | Continuous scanner mode and serial stacks |
| `history:own` | Own checks, own session list/detail, profile totals |
| `incident:report` | File incidents, upload photos, own reports, retail picker |

Read permissions from `GET me`, not role names or tokens. Empty sets are valid; unknown keys grant no capabilities. The keys become the typed `Permission` values at the data boundary (`features/profile/domain/entities/profile.dart`, the only place they are written); a key not written exactly as the backend writes it is dropped there (2026-11-24, production audit P-4). Reload profile after `403 forbidden` and remove inaccessible routes. Guard parameterized session-check paths as well as menu entry points.

A custom role can have bulk without single lookup or history. It can inspect its current results; recovery and session browsing must not call history endpoints without `history:own`. `history:all` and `retail_user:add` are withdrawn and grant no UI.

## 8. State and concurrency

Keep app-wide session/profile state and route-scoped feature controllers. Duplicate form submissions are dropped. History search is debounced; changes reset the cursor; stale responses are discarded. Paginated lists allow one next-page request at a time.

- `RequestAccessCubit`: roles/loading, form, code, pending, failure and cooldown; no password in state.
- `ScanSessionCubit`: initialization/recovery, active UUID, one scan at a time, counters, latest full result, memory-only summary rows, repeat indicator, cooldown and paused state. Its phase is one value, `SessionPhase` (starting, start failed, scanning, finishing, done, closed), and an answer brings at most one `ScanNotice` (2026-11-25, P-36).
- `SerialStackCubit`: validated serial draft, locked submitted payload, result, failure/cooldown, transport-uncertain state and bounded scheduled retry.
- `SessionsCubit`: session filters and cursor pagination, guarded against stale responses.

Every bloc state is Freezed and compares by value, so an equal state is not emitted again; a `Failure` keeps identity, so a failure that repeats is still shown. A pull to refresh therefore waits on its event's `done`, never on a next state (2026-11-25, production audit P-26). Pause camera and scheduled retries while backgrounded. Closing a controller cancels timers/subscriptions, and the app releases what it opened when it closes: the router with its refresh and its check of pushed pages (`AppRouter`), the network clients, and the repositories that listen to the session (2026-11-25, production audit P-34). Discard results arriving after exit/logout. Nothing is automatically submitted on connectivity restoration.

## 9. Navigation

Three persistent tabs remain: Check, History (permission-gated), Profile. New flows open above the tab bar.

| Path | Access |
|---|---|
| `/splash`, `/login`, `/login/verify-code` | Session-driven |
| `/forgot-password`, `/forgot-password/reset`, `/request-access` | Public |
| `/change-password` | Required or voluntary change |
| `/home`, `/profile` | Authenticated with profile |
| `/home/result` | Current in-memory lookup/scan/stack result, with a lookup capability |
| `/home/scanner-mode`, `/home/serial-stack` | `item:bulk_lookup` |
| `/history` (Checks and Sessions views), `/history/sessions/:id` (one session's checks) | `history:own` |
| `/home/reports`, `/home/reports/new` | `incident:report` |

The routes are built in `lib/app/router/routes/`, one file per area (auth, check, history, reports, profile); `app_router.dart` holds the `GoRouter`, the guard and the check of pushed pages (2026-11-24, production audit P-6). **Who navigates** (2026-11-24, production audit P-9): a screen opens its own feature's routes itself by `RouteNames`, and Home, the app's root, from anywhere; a route of another feature is reached through a callback the router passes in (as Check reaches Profile, New report and My reports, and a result reaches New report). Checked by rule R18. The router never hands a screen a route it opens itself, its own feature's or Home, so each route is reached one way (rule R22, 2026-11-25, P-41): scanner mode and the serial stack open the result through `openResult`, as Check does. A result route restored without its in-memory extra returns to Check. A session-check route can rebuild from its session ID and the backend. Secrets never enter URLs, navigation logs, or route extras. Retired retail routes are unavailable.

## 10. Pagination and time

Pass opaque cursors back unchanged, and only to the list that gave them: a filter changed during a 429 wait loads its own first page (TC-HIST-055). Every list pages through one `PagedLoader` (`core/pagination/paged_loader.dart`): first and next pages, Try again for what failed, a load held during a 429 wait and sent once after it, late answers dropped (2026-11-25, production audit P-27). One list is paged by hand, on purpose: a scanner session's rows, which the session writes too (each answered scan goes first, a later page adds only rows not shown yet, one per `ref`). It keeps the same rules, and a scan answered while its first page reloads stays first (2026-11-25, P-45). The phone's days on the backend's UTC days are read by one helper, `readLocalDayPages` (`core/pagination/local_day_pages.dart`), for History and the sessions alike (2026-11-25, P-28). A full last page can be followed by an empty page. Keep totals from the first checks page; later-page `totals: null` does not erase them. Profile totals come from `GET checks?limit=1`, with no additional endpoint.

Checks support result, way, inclusive date strings, search, and `session_id`. No history/session request sends `scope`. Clearing ordinary filters in a session detail keeps its session restriction.

Session lists support status, dates, limit and cursor, with both QR and serial kinds in the returned rows. Omitted dates use the server's last-seven-days default. There is no undocumented kind query.

Render times in Asia/Dhaka using the existing utilities and injectable clock. The API's times and days are read and written by one helper, `ApiDates` (`core/network/api_dates.dart`): a time without its offset, or a day not written `YYYY-MM-DD`, is a wrong answer like any other field, `count.last_at` and a batch's days included (2026-11-25, production audit P-42).

**Dates (2026-11-23).** The backend's `from`/`to` are whole UTC days, both included, and the totals count those UTC days (guide §4.5, §5). The app shows the phone's days (N10), which start and end at another UTC hour (in Dhaka, 18:00 UTC the day before to 18:00 UTC). For the phone's days F to T (`LocalDays`):
- it sends the UTC days they overlap (in Dhaka `from` = F − 1 and `to` = T; in New York `from` = F and `to` = T + 1), in `YYYY-MM-DD` with Latin digits; an open side stays open;
- it keeps only the rows inside the chosen days: checks by `at`, sessions by `started_at` (which time the backend filters sessions by is not written down);
- rows come newest first, so the list ends at the first row before the first day (a check by `at`, a session by `last_scan_at`); a page that keeps no row but has a cursor loads the next by itself, up to 50 in a row;
- the server's totals are not shown for a date filter: the counts are the kept checks', given once the list is complete and kept through a refresh; with a result picked, its own checks are counted. No `limit=1` request counts them. Without dates, the server's totals as before (TC-HIST-051 … -054).

## 11. Configuration and organization

The app starts from small modules in `lib/app` (2026-11-25, production audit P-35): `error_handlers.dart` (crash reporting, the error handlers), `di/network_module.dart` (the two clients and their interceptors), `di/register.dart` (every registration), `di/locator.dart`; `bootstrap.dart` only puts them in order. A test hands its platform fakes in through `PlatformServices`, never by replacing a registration. Use mock/staging/live flavors and matching JSON configuration. API base addresses are HTTPS; the slug is fixed per build. Office contact configuration is used for the empty-access-role fallback; authenticated support comes from `GET me`.

**Citations in code comments** (2026-11-24, production audit P-11) name the current section: `final.md §N`, `guide §N` (the app API guide), `build guide §N`, `UI audit 2026-11-22, N.N`, `test plan §N`; a test checks that each exists, in the code, the tests, the tools and the Android and iOS projects, a citation over two lines included (P-16). Register implementations in `app/bootstrap.dart`; feature widgets receive interfaces/callbacks. Tests mirror the feature layers and use the fake backend, secure storage, camera, photo, launcher, and image wrappers. No automated tests call real services or plugins.

## 12. Security and privacy

Never log passwords, emailed codes, phone IDs, passes, lookup values, request bodies, query values, or photos. A release build prints nothing to the phone's log, by the app's own switch (`ConsoleLoggerService` `printing`, on in debug builds only), never by a package default (2026-11-24, production audit P-12); a debug build prints redacted lines. Do not cache products/pictures on disk. No cookies or CSRF machinery is added to the mobile API. The password and code screens (Login, Verify code, Forgot and Reset password, Request access, Change password) are hidden while on top: on Android no screenshot and a black recent-apps picture (`FLAG_SECURE`); on iOS the recent-apps picture is covered, as iOS cannot block a screenshot. Every other screen, a result included, stays shareable (decided 2026-12-01, production audit P-66).

Only the active scanner UUID is persisted for a session, under a client/official-specific storage key. Lists, results, serial drafts, access passwords and codes remain in memory. Logout/account changes remove recovery state; late responses cannot repopulate it.

**Crash reports** (2026-11-24, production audit P-10): Firebase Crashlytics, only in a staging or live release build given a Firebase app for its platform (Section 17); otherwise nothing leaves the phone. A report holds the stack trace, the redacted log line and the error as its type only (an app error adds its code, status and request reference), never an error's own text, which can quote an answer or the screen. Crash reporting that cannot start never stops the app. Show backend request references on API errors. Never open QR links. Show `item.code` already masked by the backend, without reconstructing a hidden code. Reports and photos retain their existing raw-upload and metadata-removal rules. Preserve native backup exclusions and dependency scanning in CI.

## 13. Feature behavior

### 13.1 Single lookup

Load `formats` once per login and validate only serial/QR inputs using that response. A QR's letters are checked in either case, one character for one, and the value is sent as read: the server reads it in capitals (guide §4, "Reading a QR"; TC-LOOK-128). Back from a scanned result, the same QR is not read again for 5 seconds, as the camera may still see it (guide §4.3, "Do not send the same QR twice in a row while it stays in front of the camera"; TC-LOOK-129). Keep serials as text, including leading zeros. Reuse normalization and QR parsing; take the value after the last `/q/` without opening the URL; the client's address may end in the path of its verification page (`https://www.ziska.com/verify/q/…`, backend DEC-430; TC-LOOK-133 … -135).

Every result starts with **Checked By**: the logged-in official's name, and their role on a smaller line below it, from `GET me` (the profile loaded at login and after a 403; no extra request), and beside it **Save Screenshot**, which saves a picture of the whole result page to the phone's gallery (`TrackTrace-<reference>-<date>-<time>`), the button itself left out of the picture; "Saved to gallery.", or how to allow access, or that it failed (N18). The hidden code in it is the masked one, as on screen.

Show the backend result. The check's reference number is kept and sent (the support email, Report's linked check, the screenshot's name) but shown on no screen (N20):

| Result | Display |
|---|---|
| valid | **Genuine Product**, on every check (backend DEC-431, D66): the supplied item's details and picture; no check count |
| warning | **Invalid Product** when a real reason is given (recalled, expired, damaged, switched_off, or one the app does not know), without the reasons; **Genuine Product** when its only reason is `checked_before` (an older check, before DEC-431) |
| not_found | **Invalid Product**: reference and entered serial/QR, hints; no fabricated item |
| unassigned | **Invalid Product**: reference and entered serial/QR; no fabricated item |
| unknown | **Invalid Product**; never Genuine |

Every result says when and where it was checked, on two lines: "Checked" and the time, then the city below it (N19) (until the change reaches the test server its answers have no `at` or `city`: such a result shows as usual with no time line, and the support mail says "Checked at: —"; N11): the answer's `at` in the phone's own time zone and its `city`, or "Location unknown" (backend DEC-431; the notice of 2026-11-25 and guide §4.2: every time shown is the phone's, §16, N10). Just above that line, a Genuine result shows the item's hidden code as the answer sends it, masked (`item.code`, for example `*****7K2`; guide §4: the full code is never sent): "Hidden Code: *****7K2", which a screen reader reads as "Hidden Code ending 7K2"; no line when the code is blank, and never on an Invalid result (TC-LOOK-145 … -147; the user's request of 2026-11-29). **Only two results are shown, Genuine and Invalid** (the user's decision of 2026-11-29, a deliberate departure from the guide's display of `warning` with its reasons): a scan repeated, first or tenth, shows the same Genuine screen; there is no needs-attention screen, no reason, no count, no consumers' count or times (of `consumer` only `checked` is read: a Genuine result shows the **Consumer Check** card above Product Details, "Hidden Code Check" with a light red "Checked" or a green "Not Checked" pill; no card when the answer does not say; N14; then Product Details, Product Image and, under it, the distributor card when the answer names one, in the staging and live builds, N25; the top card is pale yellow #FFFDE0 when consumers checked the hidden code, N16) and no first-check time. The card has no sentence under its badge (no "Nothing is wrong with this item.", no "Do not sell it.": the user's decision of 2026-11-30). The Invalid screen is the Figma "Invalid Product": the red cross, the tinted "Invalid" badge (N12), what was entered, hints only for not found, the distributor card when the answer names one (a `warning` item; N25), and the actions. No check number is shown: the answer has none since DEC-431. Earlier officials' names are never shown. Product picture/name, masked code, batch and nullable dates retain existing rendering. Not-found hints follow how the value was entered, never scratching a hidden-code panel: a typed serial gets the serial format and "Scan the QR code instead of typing."; a scanned QR gets "Type the serial printed on the pack instead." (TC-LOOK-148 … -150; the user's request of 2026-11-29).

### 13.2 Continuous QR scanner sessions

Entering scanner mode creates a UUID v4 unless recovering one. There is no start API: the first `POST lookups` with `{way: qr, value, session_id}` starts it. Persist only the UUID before scanning.

Show each answer on the camera screen immediately, Genuine or Invalid (§13.1), with the backend's `session` totals shown as two counts, Genuine (`valid`) and Invalid (warning, not found and not in a batch together), beside Scanned and Remaining (the user's decision of 2026-11-29). Deduplicate visible rows by reference. Repeated frames are suppressed; a backend repeat shows and vibrates exactly as its first scan (no "Already scanned") and adds no row (TC-MIG-092 … -094). Keep the list newest first and render it lazily.

- session_full/session_ended: create/persist a new UUID, clear the old in-memory session, retry the current scan once. Until the next scan the screen says "A new session started: the last one was full, or closed after 15 minutes without a scan.", adding "Its products are in History, then Sessions." for a role with `history:own` (TC-MIG-072; user decision 2026-11-23: the list is cleared, not kept).
- session_not_yours: discard the ID, create a new session, require another scan.
- 429 with usable Retry-After: pause further submissions, wait, retry the current scan while foregrounded.
- Network failure or 503 service_unavailable: show Scan again; do not queue it.
- Both back actions send end without waiting for its reply, clear rows/UUID, and leave immediately. The backend also expires idle sessions.
- Recovery with history permission reads the summary and paginated checks. It rebuilds summary rows, not full lookup details absent from the history response. An ended/missing session starts fresh.
- Without history permission, retain the recovered UUID and obtain counters on the next scan; never call protected history reads.

Only the latest full live response opens full result details. Older/recovered summary rows do not pretend to contain full product data.


**Finish (2026-11-19).** A **Finish** bar under the camera (off until a scan is answered) ends the session with a summary. No read is taken after it; the reads already taken are still sent and answered, a 429's wait included, even when a result is opened meanwhile (TC-MIG-070). After a resume, the session's scans come a page at a time: the summary says "Showing X of Y" and **Load More** adds the rest (TC-MIG-071). Then `POST lookups/sessions/{id}/end` is sent without waiting and the session ID is forgotten. The summary shows "Session Finished", how many products were scanned, the counts, any reads let go, and every product with its result, newest first; a product answered in this run opens its full result. **Scan More** starts a new session on the camera; **Done** returns to the Check tab. Back (the app's or the phone's) still leaves at once, as guide §4.4 asks.
### 13.3 Serial stacks

Type or paste serials separated by comma/whitespace/newlines. Normalize, validate, preserve first occurrence order and leading zeros, and deduplicate. Accept 1-50 distinct serials. Reject overflow without truncation or splitting.

`POST lookups/serials` sends `{serials: [...]}`. Match the serial-tagged answers to the expected order, check their count, and display the backend session totals as the same two counts, plus each row's result (Genuine or Invalid, no reasons) and reference. A successful request is already an ended serial session; no end call is made.

Lock the submitted payload through retries. A confirmed 503 service_unavailable retries once after one second; subsequent failures require manual retry. A valid 429 waits the server header. Transport loss is uncertain: never replay it automatically, because a committed response may have been lost. Explain that an explicit retry may create additional checks. Clear drafts/results on exit; clear the submitted draft after success.

### 13.4 Own history and sessions

Search serial/reference, filter, and page through own checks. Each check shows Genuine or Invalid, as a result does (§13.1: no reasons), and its city or "Location unknown". In the staging and live builds, a check whose item a distributor held then also shows the distributor's name beside a building icon, which a screen reader reads as "Distributed by" and the name (guide §5; N25). The result chips are **All**, **Genuine** (`result=valid`) and **Invalid** (`warning`, `not_found` and `unassigned` together, counted from `totals`); the backend's filter takes one result, so Invalid reads the three lists, each by its own cursor, merged newest first (`MergedPages`; TC-HIST-064 … -066; the user's decision of 2026-11-29). Session details use `checks?session_id=...` and retain that filter when changing other controls. Legacy history can still display/filter `way: hidden_code`; it is not a submission option.

The History tab has a **Checks | Sessions** switch under its title (a segmented control, navy for the chosen segment). **Checks** is the own-checks list. **Sessions** lists the official's own sessions, scanner sessions and serial stacks alike, newest first, with status (all, open, ended) and date filters; without dates the backend answers the last 7 UTC days. Dates chosen in Checks or Sessions are the phone's days, asked as the UTC days they overlap (Section 10, "Dates"). Each row shows the kind, the status, the first and last scan times, and the backend totals. A row opens **Session Checks**, the checks of that session (`/history/sessions/{id}`), without the switch; back returns to the Sessions view. Returning to the retained History tab refreshes it. Profile totals refresh when the profile tab returns.

### 13.5 Incident reports and photos

Keep note, optional own-check reference, optional retail user, and up to three photos. Filing returns the report ID. Upload each photo sequentially as raw image bytes with content type and length, after resizing to 2048 px/JPEG quality 85 and enforcing 1 MB. Reuse identical bytes when retrying; never re-file the report to retry a photo. Only the author may add photos within an hour. My reports shows own reports/photo counts; the app cannot download report photos. A photo picked on Report Incident opens large in a preview dialog with its state, Remove and Send Again (§19 N24). When the phone refuses the camera or the photos, the usual message says so, "Camera access is off. Allow it in Settings to take a photo." (or "Photo access is off. … to add a photo."), with **Open Settings**; no photo is added and the report can still be filed; any other failure of the picker is "This photo could not be read." (spec gap 11, the user's decision of 2026-12-06; TC-REP-081 … -083, TC-UI-268).

### 13.6 Retail picker

Only `GET retail-users` remains. It requires incident permission, searches active users and pages masked-email results. Retail status defines picker membership; it does not grant any app permission. Account creation and password administration belong to the office portal.

### 13.7 Home and profile

Retain the current token-based visual design. Home shows serial entry/QR for single permission and separate Scanner mode/Serial stack tools for bulk permission, plus permitted reports. Empty permissions show an empty state.

Profile shows identity, role, organisation, support, language (Section 16), version, voluntary password change and logout. A **What you can do** card lists the official's permissions by their names in the SRS (FR-ACC-15): Check one item, Check many items, Own history, Report incidents; each row opens what it names: Check one item the Check tab (one product, not Scanner Mode), Check many items Scanner Mode, Own history the History tab, Report incidents a new report (the user's decision of 2026-12-03; TC-PROF-055); unknown keys are not shown, and an empty set shows "None. Ask your office.". Check totals require history permission; they show Checks, Genuine and Invalid, which add up (TC-PROF-054). Crashlytics provisioning remains separate release work.

### 13.8 Public access requests

The screen is **Sign Up**, laid out like Login (N13): white, the logo and **TRACK · TRACE · CHECK**, the headline "Sign Up to Track & Trace" and its line, the fields, Login's footer at the bottom, and a back arrow to Login at the top left instead of a navy header. Every stage (loading the roles, the form, the code, the answer) keeps that top. Every logged-out screen (Login, Sign Up, Forgot and Reset Password, Check Your Email) is one `AuthPage`; Change Password, reached logged in, keeps the navy header.

Fetch requestable roles without authorization. If none exist, show Ask the office for an account with the configured contact fallback. Collect name (1-100 characters), role, chosen password and email before sending an email code. Then collect the six-digit code and submit exactly those five documented fields.

Always show the same code-sent confirmation, including for existing accounts. Email edits invalidate the local code step. Invalid/expired codes stay in the form; 403 policy and 404 role errors preserve its code and fields, refreshing roles on 404. A 409 consumes the code and returns to requesting another. Honor Retry-After and drop concurrent submissions. Success clears secrets and shows Pending; approval/refusal happens in the office and arrives by email.

### 13.9 Screen rules (2026-11-17)

- A 429 countdown disables the primary action of the screen and shows the seconds (sign-in screens, Check, the Check tab's camera, Splash).
- A request that never left the phone (no connection) is safe to send again; a lost answer may have been recorded: a single check then says "The answer was lost. This check may already be recorded; checking again counts as another check." (TC-LOOK-060, -130), a stack then warns, and sends again only after **Send Again** in "Send the Stack Again?", which points to History, then Sessions, to look first (TC-MIG-069), and a report is never filed again from its screen (**Check My Reports**). A stack answer that was recorded but cannot be read is never sent again.
- The Check tab keeps its camera and the tools when the formats fail; only the serial form waits for them, and the camera says "Scanning waits for the code formats."
- After a failed single QR lookup, **Scan Again** restarts the camera so the same QR can be read; nothing is sent again by itself.
- Scanner mode clears the previous card on a failure and says "No connection, scan again."; a `session_not_yours` restart says "A new session started."
- The result card shows every field of a found item, a missing one as "—" (no check count: backend DEC-431); from scanner mode or a stack, the result goes back to its list, never Home.
- History has its own empty text for "no checks yet"; one session's checks open under a summary of that session (`GET lookups/sessions/{id}`).
- Profile lists both support channels the office set, each with a fallback text when the phone has no mail or phone app.
- Scanner mode has the Check tab's camera look: dark, the frame and its hint; the counters show zeros before the first scan; **Scan Again** shows only after a failure; the latest card names the serial and product. A QR that is not a product code is refused on the phone: not sent, not counted, no buzz; "This QR code is not a product code of this company." shows and the last product's strip, frame colour and card go, so nothing reads as this QR's result; **Scan Again** clears the message (TC-MIG-096, -097; the user's request of 2026-11-29).
- History rows show who checked ("Checked by …", always the official logged in, backend D61) and, for a session's check, the session ("Session 7F3C2A10": the ID's first 8 characters), as SRS FR-HIS-04 lists (user decision 2026-11-19); the way filter uses the same chips as the results. The Sessions view is a paged list like History's (skeleton, empty and error states, automatic paging).
- The stack shows "N of 50 serials" (repeats sent once) before sending, and Back waits while a stack is sent.
- A photo answered `409` says why ("No more photos: the report has 3, or its hour is over."); **Done** and Back ask before leaving photos that are not sent, and the screen cannot be left while the report is filing (TC-REP-064, -065); My reports opens a report in full.
- Profile's three stat cards add up: Checks = Genuine + Invalid (warning, not found, not in a batch).

### 13.10 Data-flow rules (2026-11-17)

- Every 429 waits its own `Retry-After`. Request access counts codes and requests apart, each photo has its own wait, and the loop stops at a 429 photo. The formats' Retry, the list Retry buttons and a resumed session's scans wait out the countdown.
- History, Sessions, My reports and the retail user picker keep the filter or search tapped during a wait and load once when it ends; a pull during a wait sends nothing.
- `Retry-After` is read in seconds or as an HTTP date still to come. Without a usable value the screen says "Try again later" and allows a manual retry; no wait is made up.
- The report note takes at most 1,000 code points, and its counter counts code points (a flag counts two).
- The stack's live count counts serials as they are sent: each value prepared, so "1000-001" and "1000001" are one serial.
- The same photo picked twice keeps one place: the server answers its `n` again and the app says "That photo is already on the report."
- A report answered 2xx with a body that cannot be read may be filed: it is never filed again from the screen (**Check My Reports**).
- A 404 names what is gone: "Check not found." the check, "Retail user not found." the retail user (taken off the report, so the picker is offered again), "Role not found." the role (the text is read once, in the repository that sent the request, into a typed reason: 2026-11-25, production audit P-25); any other 404 is "Not available". A page without the error envelope is decided by its status: 400/413/415 a defect, 403 a general error, 404 "Not available".
- A refused photo shows, under the photos, the server's message for a 409 and the reference.
- The QR value is sent as read, trimmed only, and checked against the `characters` of `GET formats` in either case (Section 13.1).
- A `409 conflict` shows the server's message (guide §1: "Show the message"), unless the screen handles it itself (TC-ERR-051).
- A refused certificate means nothing was sent. A request sent without a pass carries no `Authorization`. A late 403 `password_change_required` for an older pass leaves the login of now as it is.
- Logout and the end of a session are sent with no body and no `Content-Type` (guide §1); Log out spins until the login has ended.
- A phone ID that secure storage cannot read gives "Something went wrong. Try again." on Login and the email code screen.
- The app never says "verify" (SRS v1.2 glossary: an official's look-up is a **check**; "verification" is the consumer's public website, which the app never touches). The tab is **Check**, the card **Check Authenticity** with its button **Check**, the loader **Checking…**, the result page **Check Result**; the email code screens say **Code from the Email** and **Continue**; the brand lines say **Product Authenticity Check** and **TRACK · TRACE · CHECK**. Code and route names keep their old words (`verify_screen.dart`, `auth/verify-phone`).
- **Login's Sign Up** (guide §3.9; called "Request access" from 2026-11-23, **Sign Up** again from 2026-11-30, N13, TC-AUTH-118): the screen of guide §3.9 with its fields (name, role, password with the rule, email), the emailed code and the office's answer by email. Login's button, the title ("Sign Up to Track & Trace") and the last button say **Sign Up**; the line under the title still says it is a request: "Ask for an account. Your office checks the request and emails you its answer.", and once sent the guide's "Your request was sent. You will get an email when it is answered." (an answer may be a refusal). Code and API names keep the backend's term (`request_access_screen.dart`, `auth/access`).
- **The offline banner** (built 2026-11-19, §14.2): "No internet connection. Checks need a connection." above every screen, login screens included, after one second without a link and gone at once when it is back. It follows the phone's link only (Wi-Fi without internet shows no banner; the failed request says so), never blocks or covers a button, sends nothing by itself when the link returns, and is read by TalkBack (the screens below are their own semantics container, so a page route cannot hide it). At a large font the Check tab's header scrolls with the page, so it never overflows a small phone.
- **Login ends with a copyright footer** (user decision 2026-11-18): under **Sign Up**, "Only authorized users can access this system", a hairline, "© {year} Ziska Pharmaceuticals Ltd. All rights reserved." (the year from the clock) and "Version {version} ({build})" from the installed app. It rests at the bottom of a tall phone and scrolls after the form on a short one or at a large font; screen readers read the copyright and version as one item. Sign Up ends with the same footer (N13).
- **The Check tab is the camera** (user decision 2026-11-18). With `item:lookup` the tab opens on a live camera under the header: a read QR is the trigger, sent at once as `POST lookups {"way":"qr","value":…}` with no button, and its result opens; back returns to the running camera. The serial card ("Or Type the Serial", **Check**, **Clear**) is **off** unless the build sets `"SHOW_SERIAL_FORM": true` in `config/<flavor>.json` (user decision 2026-11-29, N9; its code is kept): the tools follow the camera, and a scanned QR not found gets no hint to type its serial. With it on, the serial is typed right under the camera; the tools follow. The camera runs only while it can be seen: the tab shown and not covered, the app in the foreground, no result open and no failed scan waiting for **Scan Again**. Camera refused: the message with **Open Settings**, and typing still works. Without `item:lookup` there is no camera. The former **Scan QR code** card and its separate screen (`/home/scan`) are gone.
- Scanner mode never drops a read QR: reads that come while one is being checked wait in line and are sent in the order read, one at a time, 500 ms apart (guide §4.3: 2 scans a second). A 429 holds the line until `Retry-After`; any other failure lets the waiting reads go and says how many to scan again. Each answer shows at once on the camera in its colour (Genuine, Needs attention, Not found, Not in a batch, Already scanned) with the serial and product, the frame takes that colour, and the phone vibrates: a short buzz for Genuine, a longer one for anything else.
- The Check tab shows a formats failure with **Try Again** under the camera. Scanner mode offers **Try Again** when a resumed session's scans fail to load, and a resumed session without its totals says "Resumed session. The counts show after the next scan." instead of zeros.

## 14. UI Component Architecture

### 14.1 Reusable Components

Use existing design tokens and shared controls; no new design system or Figma API write is needed.

| Component | Purpose |
|---|---|
| `AppButton` | Main actions (primary), second actions (outlined) and Log Out (danger), with loading/disabled states; text buttons take the theme's one link style |
| `OneLineText` | A text that is one line on a large phone, one line on every phone: drawn smaller where it must (to 80%), wrapping past that or above 1.3×; never cut (N19). Titles, hints, row lines, app bar titles |
| `OneLineGroup` | A group of chips that is one row on a large phone, one row on every phone: drawn smaller where it must (to 80%), two rows past that or above 1.3×; nothing cut or scrolled past the edge (N19) |
| `AppTextField` | Labels and serial/name/email/note input: the Login field look every input shares (N12) |
| `AppDropdownField<T>` | A choice among a few values (the Sign Up role), in the same box; its menu opens under the field at the field's width (above it when there is no room below), never over it: white, radius 12, the thin border (`DropdownMenu`) |
| `AppSearchField` | Search boxes (History, the pickers): the same box, a hint and no label, a clear button |
| `AppDateRangeField` | Days to filter by (History filters, Sessions): the same box, the date-range picker |
| `RetryButton` | Every Try Again: the outlined button, counting a 429 wait down in its label |
| `GlassIconButton` | The white-on-navy icon button: a header's back, the Check header's profile, the camera torch |
| `AuthPage` | Every logged-out screen (Login, Sign Up, Forgot and Reset Password, Check Your Email): the logo, the tagline, the headline title and its line, the page, the footer (`AuthFooter`); an optional back arrow; `AuthSpacing`: one gap above an error banner and before the form's button (N13) |
| `AppSpinner` | Every spinner but the loader's ring: small (in a pill), medium (in a button), large (a page, Splash, a photo); `AppSpinner.page()` centred with one padding |
| `LanguageButton` | The language at the top right of every logged-out screen (`AuthPage`): the current language's short name; opens the language dialog (N17, N21) |
| `AppDialog` | The one dialog for a choice (`showAppDialog`): History's filters, the language, Add Photo, a photo's preview; the title on one line with an X; the content scrolls (N21, N24). `fill` for a picker: as tall as the screen, 8 px from the sides, its title in `heading`, `above` (the search) under the title, the list in the rest, above the keyboard (`PickerDialogFrame` is built on it) |
| `showLanguageDialog` | The one language dialog (`AppDialog`) of Profile and the language button: English, বাংলা, 中文, the current one marked (N17) |
| `ConsumerCheckCard` | A Genuine result's Consumer Check: "Hidden Code Check" and a light red "Checked" (`PillTone.danger`) or green "Not Checked" (`PillTone.success`) pill, above Product Details (N14) |
| `DistributorCard` | The distributor the answer names (`LookupResult.distributor`; not in the mock build), on a Genuine result under Product Image and on an Invalid one under what was entered: "Distributed by" and the name, then one contact, WeChat (copy) when it has one, otherwise WhatsApp (chat); the WhatsApp and WeChat logos (`font_awesome_flutter`, the only brand icons; `AppColors.whatsApp`, `AppColors.weChat`) (N25) |
| `showAppMessage` | Every short message at the bottom of the screen (copied, sent, no email app…); `messenger.showAppMessage` after a wait |
| `showConfirmDialog` | Every confirm dialog: Cancel and the action as links, a destructive action in red |
| `PhotoSlots` | A report's photos at a glance: three small places, one filled navy for each photo, the rest outlined; no picture, the app has none (FR-INC-06); hidden from screen readers, the count beside it says the same (N24) |
| `BottomActionBar` | A screen's main button pinned under its form: white, a thin line above, in the body so it rides above the keyboard; Change Password and Report Incident (N23, N24) |
| `AppCard` | Every card: white, radius 16, the thin border, padding 16, an optional upper-case title; tappable with its ripple inside; a result's own tint |
| `AppPill` | Every pill: the Genuine/Invalid badge (`ResultBadge`), a status, a role, a count, the scanner's status |
| `InfoPanel` | Every note: hints, the report's notes, and every error (`ErrorBanner`, the danger tone) |
| `SectionLabel` | The upper-case label above a group (More, What You Can Do, Account, Way, Photos) |
| `ScanResultRow` | One result in a list of many (Scanner Mode, the serial stack), framed in its colour (`resultFrameColor`): gold (`checked`, `AppColors.checkedBorder`) when a Genuine answer says consumers checked the hidden code, green for any other Genuine, red for Invalid (N16) |
| Tokens | `AppIconSize`, `AppOpacity` and `AppShadow` beside the colour, type, spacing and radius tokens: no size, opacity or shadow is written by hand |
| `AppPasswordField` | Secret input; an eye at its end shows or hides it (N22) |
| `AppOtpField` | Normalized six-digit code input |
| `PasswordRules` | Live Unicode-aware password requirements |
| `VerificationResultCard` | Result, reasons and check reference (the reference hidden while `ReferenceDisplay.shown` is off, N20) |
| `ItemDetailsCard` | Supplied item/count details |
| `SessionCounters` | Authoritative scanner/stack totals |
| `CheckTile` | Own historical check summaries |
| `FailureBanner` | Error reference and optional cooldown |
| `AppPaginatedList<T>` | Existing check/report/picker paging |
| `AppEmptyState` | Empty/permission states, and every state that is a message on its own (the page not available, Sign Up's no roles and request sent), with what to do next under it (`action`) |

### 14.2 UI States

Every network flow needs initial/loading, success, empty where applicable, and recoverable failure states. Use server Retry-After for countdowns. With no usable header, show a rate-limit message and manual retry without inventing 60 seconds. Loading never leaves a form submitting forever on malformed responses.

Use Lucide icons, token-based spacing/color/typography, and scrolling at small sizes/large fonts. Live scan lists and stack results render lazily. Accessibility must communicate results in words, not color alone.

## 15. API contract

All routes are relative to `/v1/clients/{slug}/` and use the documented success/error envelope. They are listed once, in `lib/core/network/api_routes.dart` (`ApiRoutes`): `ApiClient` takes a route, not a path, refuses a route of the other method, and a test keeps the list equal to the backend's Postman collection (2026-11-24, production audit P-17). A service reads an answer's `data` through `ApiData` (`core/network/api_data.dart`): any other shape is `InternalErrorException('<name>_shape')`, the name fixed per answer (2026-11-25, P-19). The `error.code` values are written once, in `core/errors/api_error_codes.dart` (`ApiErrorCodes`), which a test keeps equal to guide §1's table (2026-11-25, P-23). An `AppException`'s `message` is only the server's text: why the app itself failed is a typed `reason` (`core/errors/failure_reason.dart`, with each feature's own enum), and `NetworkException.wasNotSent` a field; nothing decides on `message` (2026-11-25, P-24). An API service takes typed values, builds its request body and returns a DTO; a repository never reads JSON or builds a body (2026-11-25, P-31). Every enum the API sends has its `wire` value and `fromWire`, which reads a value not written exactly as documented as `unknown`, never a known one (`core/utils/wire_value.dart`; 2026-11-25, P-32). Branch on HTTP status and codes, never message text.

| Resource | Routes |
|---|---|
| Login/session | auth/login, auth/verify-phone, auth/resend-code, auth/refresh, auth/logout, GET me |
| Password | me/password, auth/password/forgot, auth/password/reset |
| Public requests | GET roles/requestable, POST auth/access/code, POST auth/access |
| Verification | GET formats, POST lookups (with optional session_id), POST lookups/serials |
| Sessions | GET lookups/sessions, GET lookups/sessions/{id}, POST lookups/sessions/{id}/end |
| History | GET checks |
| Reports | POST/GET incidents, POST incidents/{id}/photos |
| Picker | GET retail-users |

The bulk endpoint and retail administration endpoints are gone. No hidden-code way or scope is sent. The server owns limits: the current serial-stack bound is 50, with 500 serials/minute; use Retry-After rather than a client rate window. Scanner counters include remaining capacity when the scan response supplies it.

## 16. Localization

English, Bangla and Chinese (Simplified, `zh`; N17) ARBs with generated accessors. Every English text has a Bangla and a Chinese text with the same placeholders and plural cases; `test/l10n/arb_completeness_test.dart` fails otherwise. The Bangla and Chinese texts are drafts until the client's readers approve them (`docs/bangla-drafts-for-review.md`, `docs/chinese-drafts-for-review.md`). The Chinese texts never say 验证 ("verify"): a check is 查验, and the emailed code is 代码 (TC-UI-183).

- **Switch:** Profile → **Language**, or the **language button** at the top right of every logged-out screen (Login, Sign Up, Forgot and Reset Password, Check Your Email; N17), offers English, বাংলা and 中文 (`AppLanguages`, written once), each named in its own language, the current one marked. The choice applies at once, without a restart, and is kept on the phone (`PreferencesService` on `shared_preferences`) across restarts and logouts; it is a phone setting, not part of the login. `LocaleCubit` reads it before the first screen.
- **First start:** English until a choice is made, whatever the phone's language.
- **Times and dates:** the phone's own time zone, with the date (the backend's notice of 2026-11-25, guide §4.2; the user's decision of 2026-11-30, N10; until then Bangladesh time, DEC-205), written with the chosen language's calendar data (in Bangla: Bangla digits and month names). Dates sent to the API stay `YYYY-MM-DD` in Latin digits.
- **Digits typed:** Bangla digits typed or pasted into a serial are read as 0–9 (`CodeNormalizer`, `SerialInputFormatter`). This is the app's own choice (user decision 2026-11-23): the server does not convert them, and a value with Bangla digits answers `not_found` there (guide §4, "Reading a serial"), so the server only ever receives 0–9.
- **Errors:** a known `error.code` shows the app's text in the chosen language; an unknown code shows the server's message, with the reference.
- **Text style** (user decision 2026-11-29): titles (screens, cards, dialogs, empty states), buttons, field and row labels, chips, tabs, menu items, steps and badges are in Title Case: "Check Result", "Genuine Product", "Try Again". Small words (a, an, the, and, or, but, nor, of, to, in, on, at, by, for, from, with, as) stay lowercase unless first or last ("Back to Login"); "(optional)", a placeholder and the unit "s" stay as they are. Messages, hints, errors, counts, the greeting and the time-and-place line stay sentences ("Enter a valid email address"). Bangla has no letter case. `test/l10n/title_case_test.dart` (TC-UI-190 … -192) holds the list.
- **Font:** the platform's Bangla font. The theme names Noto Sans Bengali as its fallback; the tests load it from `test/fonts/` (OFL 1.1), so the Bangla goldens show real letters.

## 17. Environments

**Crash reporting** (2026-11-24): staging reports to the Firebase project `ziska-verify` (its Android app only); live waits for its own production project. Six optional values in `config/staging.json` and `config/live.json`, all or none for a platform: `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`. A half-filled set, or any of them in the mock build, stops the app at start (Section 12). Mock builds use the updated Postman snapshot and require its current mock server. Staging/live retain HTTPS and fixed client identity. The mock build has no other demo flag than `POSTMAN_MOCK_ROUTING` (Section 20.2); `DEMO_PASSWORD_LATER` was removed with "Not now" (2026-11-23).

**A build's own values** are checked at start, so a forgotten one never reaches a screen: `API_BASE_URL` must be the https host alone and `CLIENT_SLUG` lower case letters, digits and `-`; neither, nor `OFFICE_EMAIL` and `OFFICE_PHONE` (shown on Request Access), may still be a `replace-with-…` placeholder (the office contacts since 2026-12-06, TC-SEC-053); an office contact may be empty, and Request Access then offers none.

The backend's test server (2026-11-22) is the staging environment: `https://testapp.protecb.com`, client `ziska-test`. The app was checked against it in 11 steps (`docs/staging-integration-2026-11-22.md`); the server's answers are fixtures replayed in `test/staging/`. Do not test recorded checks against a live client.

What is still open on the backend's side is in `docs/backend-requests/2026-11-22-backend-fix-list.md`, the QR verification hosts were answered on 2026-12-01: the backend guarantees every QR's link, so the app checks no host (production audit P-67, `docs/backend-requests/2026-12-01-qr-verification-hosts.md`).

The backend's documented rules (`ProtectB-DOCS` e163a52, DEC-429 and D65, and its reply to our fix list; the contract copy in `docs/protectb-api/` is byte-identical):
- **Serials** (guide §4.1): digits 0–9 only, leading zeros dropped (`001` and `1` are one item), up to 40 characters, `serial.max_digits` counting the serial's own digits; `0` is `not_found`. The app sends the first typed of such serials once; Bangla digits are read as 0–9 on the phone first (Section 16).
- **QR values** are read in capitals; the app sends a QR as read, in either case (Section 13.1).
- **Dates** are whole UTC days; the app asks for the UTC days the phone's day overlaps (Section 10, "Dates").
- **Lengths** count code points, an emoji as one (DEC-429). **The test server does not run it yet** (2026-11-23: a request's name and a retail search of 99 letters and an emoji still answer 400), so the app keeps those two within 100 UTF-16 units (`TextLimits.fitUtf16`). The change to code points is ready on the branch `hold/code-point-lengths`, to merge once the checker's `signup-probe` and `lengths` show it accepted. A note and a password already count code points.
- **A note is trimmed before it is counted:** the spaces around it do not count toward its 1,000 characters.
- **Email** is matched in any case, spaces around it ignored; the app trims it.
- **A new password may equal the current one**; if that changes, the answer will be 403 `policy_denied`, which the app shows with the rules.
- **A renewal during a forced change** answers 200 with `must_change_password` again; the app keeps the change screen.
- **Routes without a body** are sent with no body and no JSON `Content-Type`.
- **No "Not now"** (D65): Section 6.

## 18. Verification

Run format, analysis, tests, supported-host goldens, and the mock APK build with the pinned SDK. Regenerate outputs after model/ARB changes. Contract/flow tests use the current Postman examples and locally scripted documented errors; no real networks or plugins.

New acceptance cases and manual steps are in `docs/test-cases/16-mobile-migration.md`. Retained tests cover authentication/renewal, reports/photos, result rendering, own history, permissions, security and accessibility. Retired capabilities' scenarios are superseded rather than retained as release requirements.

## 19. Migration decisions

Approved for this migration: full Flutter contract migration; serial entry limited to 50 rather than splitting; unrelated release completion tracked separately. No backend implementation or production rollout is performed by this repository change.

| # | Decision (2026-11-16) | Source |
|---|---|---|
| M1 | **No "Not now"** (backend D65, DEC-429; guide §3.2). Whoever sets the password ticks "must change password" or not (D59). The button, its route `me/password/later`, the fields, the Profile reminder and the mock demo were removed on 2026-11-23, following ProtectB-DOCS as the source of truth (it had stayed since 2026-11-17, waiting for a route the backend decided not to build). | User decisions 2026-11-17, 2026-11-23 |
| M2 | **Sessions live in the History tab**, behind a Checks / Sessions switch; one session's checks open above it. | User decision; SRS UC-06, FR-SCN-16 |
| M3 | **Two Check tiles**, Scanner mode and Serial stack, both with `item:bulk_lookup`. | User decision; SRS FR-SCN-01, FR-STK-01 |
| M4 | **Profile lists the permissions** by their SRS names. | SRS FR-ACC-15 |
| M5 | **Request access looks like the other sign-in screens**: the navy header with its subtitle, labels above the fields. Superseded 2026-11-30 by N13: every logged-out screen is Login's page. | Design tokens (Section 14) |
| N1 | **One header style for pushed screens and History**: the navy gradient app bar (`NavyAppBar`) with white title and Back, on History, Result, Stack of serials, Report incident, My reports and Session checks, and Change Password (N23); the sign-in screens keep the tall `GradientHeader`; the camera screens keep their dark camera layout. | User decision 2026-11-17 |
| N2 | **The History tracking log is the official's own**: a searched serial shows "Your checks of serial X", never suggesting other officials' checks. | User decision 2026-11-17; backend D61 |
| N3 | **Report incident links one of the official's own checks** through a picker of the own history (search by serial or reference); offered only with `history:own`. | User decision 2026-11-17; SRS UC-08 |
| N4 | **Bangla drafts** for the strings added with D56–D63 and the screen fixes are in `app_bn.arb`, listed for the client in `docs/bangla-drafts-for-review.md`. | User decision 2026-11-17 |
| N6 | **The app follows the backend plan at 4ec8318 (2026-11-18) in full**: a stack's unreadable 200 counts as recorded; an unknown code on any status shows the server's message; Request access's texts follow guide §3.9; no photo over 2,048 px; History rows show the official and the session (SRS FR-HIS-04). ("Not now" was later removed: M1.) | User decision 2026-11-19; `docs/backend-alignment-2026-11-19.md` |
| N5 | **The language switch ships with every text drafted in Bangla**, all marked for the client's review in `docs/bangla-drafts-for-review.md`. The first start is English; Bangla digits in a serial are read as 0–9 (the app's answers to open questions 18 and 19A, sent to the client). | User decision 2026-11-19 |
| N7 | **Only two results: Genuine and Invalid** (2026-11-29). Genuine is `valid`, or a `warning` whose only reason is `checked_before` (an older check); Invalid is everything else: a `warning` with a real reason (recalled, expired, damaged, switched off), `not_found`, `unassigned`, a result the app does not know. No needs-attention screen, no reasons, no check number, no consumers' count or times (only `consumer.checked`, as a status card: N14), no first-check time; a repeat in a scanner session shows as its first scan (no "Already scanned"); counts are Genuine and Invalid, in Scanner mode, the serial stack, History (whose Invalid chip merges the three lists) and Profile. Each result still shows its own check's time and city. **This departs on purpose from the guide's display rules** (§4.2: a `warning` shown genuine with its reasons; §4.3: "Show already scanned"); what the app sends and reads stays the guide's. | User decision 2026-11-29; backend DEC-431 (D66) |
| N8 | **Title Case for titles, buttons and labels** (2026-11-29): the app's English texts were all sentences; titles, buttons, field and row labels, chips, tabs, menu items, steps and badges are now Title Case, small words lowercase inside; messages, hints, errors and counts stay sentences (§16, Text style). | User decision 2026-11-29 |
| N9 | **The Check tab's serial card is off** (2026-11-29): "Or Type the Serial" with **Check** and **Clear** is not shown; the code stays and `"SHOW_SERIAL_FORM": true` in `config/<flavor>.json` brings it back without a code change. The Check tab reaches items by QR; Serial Stack still takes typed serials for roles with `item:bulk_lookup`. (TC-UI-196 … -198) | User decision 2026-11-29 |
| N10 | **Times in the phone's own time zone** (2026-11-30): every time the app shows (a result, History, Sessions, Scanner Mode's summary, My Reports) is in the phone's zone with its date, and a day (Today, Yesterday, the History and Sessions day filters) is the phone's day over the backend's UTC days, as the backend's notice of 2026-11-25 and guide §4.2 say. It replaces Bangladesh time (DEC-205). `DisplayTime` is the only place a time is formatted; the tests fix the phone in Dhaka. (TC-HIST-067 … -069) | User decision 2026-11-30 |
| N11 | **An answer without its time is accepted** (2026-11-30): the backend's notice of 2026-11-25 says the lookup change is built but not yet on the test server, which answers as before (no `at`, no `city`, with `count` and `checked_before`). Such an answer is read (`at` is `null`), shown as usual with no "Checked … · …" line and no made-up time; a time of the wrong form is still refused. Scanner Mode and the serial stack take it too. History's `at` stays required. (TC-LOOK-151 … -153) | User decision 2026-11-30 |
| N12 | **One design for every input and component** (2026-11-30). (1) Every input is the Login field: the upper-case label above, white fill, a thin light border, radius 12, padding 16, one height, a leading icon on a one-line field, a hint, navy when focused, red when wrong; password show/hide is an eye in the field (N22). (2) A search box is the same box with a hint inside and no label. (3) One Genuine/Invalid badge, tinted, everywhere. (4) Three kinds of button: a screen's main action filled navy, every second action outlined, small in-line actions one link style. Built in steps: inputs (TC-UI-199 … -201), then buttons, cards and badges, then sheets and states. Step 4 done: one bottom sheet (`AppBottomSheet`; History's filters and the language became a dialog, `AppDialog`, N21), one spinner (`AppSpinner`), one message (`showAppMessage`), `AppEmptyState` for every message-only state, one banner spacing on the sign-in forms, Serial Stack grey like every pushed screen (TC-UI-214 … -217). | User decision 2026-11-30 |
| N13 | **Sign Up laid out like Login** (2026-11-30). Request Access is called **Sign Up** again: Login's outlined button, the screen's title "Sign Up to Track & Trace" and its last button (was "Send Request"); the line under the title and the answer still say it is a request the office answers (guide §3.9). The screen has Login's layout: the logo and tagline, the headline title, the fields, Login's footer, and a back arrow instead of the navy header, in every stage (TC-UI-211 … -213, TC-AUTH-118). Forgot and Reset Password and Check Your Email take the same page (step 4 of N12, TC-UI-215); Change Password keeps the navy header. | User decision 2026-11-30 |
| N14 | **Consumer Check on a Genuine result** (2026-11-30). The lookup answer's `consumer.checked` is read again (supersedes "`consumer` is not read" of the 2026-11-29 decision in N7): a small **Consumer Check** card between the result card and Product Details says whether consumers checked the code on the client's website, status only, "Hidden Code Check" with a light red "Checked" or a green "Not Checked" pill (wording and colours changed the same day by the user; first "Website Check", navy and grey). No count, no first or last time; no card on an Invalid result or when `consumer` is missing or of another shape (never a refusal). TC-UI-221 … -223, TC-LOOK-139. | User decision 2026-11-30 |
| N15 | **Replaced by N25 (2026-12-06).** **The distributor on a Genuine result** (2026-11-30). Under Product Image (moved there the same day by the user; first under Product Details), a static card: "Distributed by" **China Pharmaceutical Ltd**, then the WeChat logo and number **+86 138 0013 8000**, which can be copied. The name and number are written once, in `distributor_card.dart` (`Distributor`); **the number is a placeholder shown to the client until they give the real one**. Not on an Invalid result. TC-UI-224 … -226. | User decision 2026-11-30 |
| N16 | **A checked hidden code shows, everywhere the app knows it** (2026-11-30; extended and refined 2026-12-01). The one rule is `LookupResult.checkedByConsumers`: a Genuine result whose answer says `consumer.checked: true`. **The big cards** (the result page's top card and Scanner Mode's live card, `VerificationResultCard`) fill **#FFFDE0** (`AppColors.checkedBackground`). **The camera banner** (`ScanLiveResult`) and **the list rows** (`ScanResultRow`, `checked`: Scanner Mode while scanning and finished, and the Serial Stack) keep all their colours and show a **gold #EAB308 border** (`AppColors.checkedBorder`; 1.5 px, radius 12 on a row). The user's decision of 2026-12-01, after trying text colours (amber, then #FFFDE0) the same day. Not checked, not said, an odd `consumer`, or an Invalid result: as before. History, the Sessions list and a session resumed from the server have no `consumer` in their answers, so they stay as they are. **Every list row framed** (the user's decision of 2026-12-03): gold as above, green for any other Genuine result (a resumed row too), red for an Invalid one, checked or not; one rule, `resultFrameColor`, for the rows and the camera banner. TC-UI-227 … -234, -247. | User decisions 2026-11-30 and 2026-12-01 |
| N17 | **Chinese (Simplified) as a third language** (2026-12-01). Every text has a Chinese draft (`app_zh.arb`, `docs/chinese-drafts-for-review.md`), chosen on Profile or with the **language button** at the top right of every logged-out screen (`AuthPage`), applied at once and kept on the phone. The languages are written once (`AppLanguages`: English, বাংলা, 中文). Chinese letters come from the phone's own CJK font (none is bundled); the tests load a cut of Noto Sans SC (OFL). Dates follow the language (2026年11月25日). TC-UI-235 … -237, TC-PROF-020, -021. | User decision 2026-12-01 |
| N18 | **Who checked it, and Save Screenshot, on every result** (2026-12-02): the client wants every result to show who checked the item. Checked By (name and role from `GET me`, the profile already loaded; the role on its own line below the name since N19) sits at the top of every result page, whichever way it was reached; beside it Save Screenshot saves the whole page to the gallery (`ScreenshotService` on `gal`; Android 9 and older and iOS ask for access once). With it: the result page lays out all of its cards, so the picture has all of them; the Genuine and Invalid badges' text is a shade deeper (`successStrong`, `dangerStrong`) to read at 4.5:1 on every card; a button whose label needs two lines takes them instead of cutting it. (TC-LOOK-155, -156, TC-UI-239) | User decision 2026-12-02 |
| N19 | **The large phone's one line, on every phone** (2026-12-02): a text that is one line on a 430 dp phone stays one line on every phone from 320 dp, at font sizes up to 1.3×, in every language: it is drawn smaller where it must, to 80% at most (`OneLineText`); past that its wording is shortened (the user approves each) or its layout gives it room; above 1.3× text wraps and keeps its size; nothing is ever cut. A full sentence (a message, a hint, a note) may wrap on a small phone (the user's choice of 2026-12-03, P-106). History's filters sit inside the search box. Shortened: History's hint "Serial or reference", the retail picker's "Name or email", and four Bangla titles and hints. List rows' padding is 16 at both ends and 12 after the icon. Found by the responsive sweep (`SWEEP=1 flutter test test/responsive`; production audit step 9). A group of chips (History's chips, the counters, a report's details) keeps one row the same way (`OneLineGroup`): drawn smaller to 80%, two rows past that; chips are a little tighter; Report's photo tiles get smaller so three fit one row. A field's error is a sentence: it wraps to the lines it needs, never cut. Where a text sits beside a badge, icon or button, the layout gives it room: History's rows keep only the serial beside the badge, each line below taking the card's full width; Checked By shows the role below the name; the consumer check's badge sits beside "Hidden Code Check", on its line, at every size: both drawn smaller together where they must, at a large font never under the normal size (the user's choice of 2026-12-03, replacing "below"); the result card's time and city are two lines; a detail's value, the distributor's and Profile's names, My Reports' dates, the camera's hints and every badge's label shrink to fit (the user's choices). A button's label, Scanner Mode's live card and the Add Photo tile keep one line the same way; Report's links carry "(optional)" on a small line under them (2026-12-03). Above 1.3× nothing is cut and nothing runs over an edge: the camera title, the header's name, the date and role hints and My Reports' lines wrap; a picker's title and search scroll above its list; an app bar's title, in one row, is the one text drawn smaller at a large font, only as far as it must to fit. A number (the distributor's WeChat number, a serial, a batch, the masked code) is never split: one line at every size, drawn as small as it must be (`OneLineText.number`; the user's choice of 2026-12-03). (TC-UI-240 … -251) | User decision 2026-12-02 |
| N20 | **The reference number is not shown** (2026-12-03): the client does not want officials to see a check's reference number (`MA-2026-…`). One switch, `ReferenceDisplay.shown` (`core/utils/reference_display.dart`), is off: the result card's Reference Number and Copy, the "What You Entered" card's row, History's and the check picker's rows, the Serial Stack's rows, My Reports' details and Report's linked check (which says "Linked to this report") show none; a row without a serial shows its way ("QR Code") instead. Setting it to `true` brings every place back. The reference is still read, kept and sent: the support email, `check_ref` on a report, a saved screenshot's name, History's search. The request ID under an error ("Reference: …") stays. (TC-UI-246) | User decision 2026-12-03 |
| N21 | **Filters and Language open as a dialog** (2026-12-03): History's filters and the language picker (Profile's Language and the language button of every logged-out screen) open as a dialog over the page, no longer a bottom sheet: `AppDialog` (`showAppDialog`), the one dialog for a choice; its title on one line, read as a header, an X that closes it, and back or a tap outside closes it too with nothing changed; its content scrolls at a large font. Every other sheet stays an `AppBottomSheet`; `showDialog` is only in `lib/shared/` (TC-UI-217). History's filter button, in its search box, is a navy icon on a small (36 px) white button with a navy border, the icon centred, its touch area 48 px (the user's request of 2026-12-03, TC-UI-253). (TC-UI-214, TC-UI-252, TC-UI-253) | User decision 2026-12-03 |
| N22 | **An eye shows a password** (2026-12-03): every password field (Login, Sign Up, Reset Password, Change Password) has an eye at its end, inside the field, that shows or hides the password; the eye is crossed out while it is shown. Its tooltip, "Show Password" or "Hide Password", is what TalkBack and VoiceOver read; its touch area is 48 px. The "Show Password" link below the field is gone; the password is still never suggested or learned by the keyboard (P-72). (TC-UI-037, TC-UI-254) | User decision 2026-12-03 |
| N23 | **Change Password redesigned** (2026-12-03): a pushed screen like the others, no longer the tall `GradientHeader`: the navy app bar (`NavyAppBar`, "Change Password" with Back; forced, "Set a New Password" with no back arrow, `back: false`) on the grey page. On top a note: voluntary, a quiet line with an info icon ("Your other phones will be logged out"); forced, the tinted `InfoPanel` with a shield. Then two `AppCard`s: the current password; the new password with its rules ticking green as typed, and the repeat, under which "Passwords match" shows in green once both are the same (also on Reset Password, which shares the form). The error banner follows the cards; forced, **Log Out** ends the scroll. **Save Password** is pinned at the bottom in a white bar, above the keyboard when it is up. "The password does not meet the rules below" now says "above": on every screen the rules are above it. Behaviour, keys and texts are otherwise unchanged. (TC-UI-083 … -085, TC-UI-255, TC-UI-256) | User decision 2026-12-03 |
| N24 | **Report Incident and My Reports redesigned** (2026-12-03), in steps. (R1) A tap on a photo opens it large in an `AppDialog` (`showPhotoPreview`): the photo whole on a dark frame, pinch to zoom up to 4×, decoded at the frame's width; a line with its state (waiting, sending, sent as photo n, or why it was not sent, with a 429's countdown); and only the actions it has: **Remove** for a photo not sent, **Send Again** for one that may be sent again. It follows the photo while open and closes when it is removed. A failed photo's tile still sends it again with one tap on its middle button. (TC-UI-257) (R2) **Add Photo** opens as a dialog, no longer a bottom sheet: two full-width rows, Take a Photo and Choose from Gallery, each a navy icon and its label on one line on every phone (side by side, "Choose from Gallery" would wrap), and the photos' hint under them; X, back or a tap outside picks nothing. (TC-UI-258) (R3) The photos are one card, "PHOTOS" with the places taken ("2 of 3") and the hint, then three places in one row: the photos, Add (its label under it), and an empty place for each left. A photo is never covered but while it sends; a small badge at its bottom corner is green once sent and red when not sent or refused; the button at its top corner is Remove for one not sent yet or refused and Send Again for one that may be sent again (its touch area 48 px); the caption under it says "Photo 1", "Sending…", "Not sent." (was "Not sent. Tap to send again.") or why it was refused. (TC-UI-259) (R4) The form is in three cards: what was found (the note), what the report may point to (Link One of Your Checks and the retail user, split by a line; the card is left out when a filed report links nothing), and the photos; the banners follow them. The main button, File Report (filed: Done; not known if filed: Check My Reports), is pinned at the bottom in the white bar Change Password has (`BottomActionBar`), above the keyboard when it is up; a filing error scrolls into view above it. (TC-UI-117, TC-UI-260) (R5) The check picker and the retail user picker open as dialogs as tall as the screen (less 24 px at the top and the bottom, 8 px at the sides), not bottom sheets: the title with its X (a step smaller, `heading` 18, so the Bangla "Choose a Retail User" keeps one line on a 320 dp phone), the search under it, and the list scrolling inside; with the keyboard up the dialog sits above it. A row closes it and links what it is; X, back or a tap outside links nothing. Report Incident has no bottom sheet left. (TC-UI-261) (M1) A report's card in My Reports: "Report 1042" (was "#1042") with its date in grey under it (side by side they did not fit a 320 dp phone at a large font), two lines of the note, a thin line, then its photos as three small slots (`PhotoSlots`, one filled navy for each photo, the rest outlined) with the count ("2 photos"), and what it links: the check (its reference, or "Check Linked" while the reference is hidden, N20; before, a hidden check showed nothing) and the retail user. The app has only the count, so a slot shows no picture (FR-INC-06). The same title heads the report when opened. (TC-UI-262) (M2) A report opens in full in an `AppDialog`, not a bottom sheet: "Report 1042" with its X, its time in grey, the whole note (selectable), a thin line, "PHOTOS" with three 56 px slots (a filled one shows an image icon, no picture) and the count, "Photos cannot be opened in the app.", then, when it links any, a line and a label and value for each: Check (its reference, or "Linked to this report" while hidden, N20) and Retail User. That was the app's last bottom sheet: `AppBottomSheet` is gone, and every choice or detail over a page is an `AppDialog`. (TC-UI-214, TC-UI-263; TC-REP-068 now checks the dialog's width) | User decision 2026-12-03 |
| N25 | **The distributor from the answer** (2026-12-06, the user's request; replaces N15's static card). A found item's lookup answer has `distributor` (guide §4.2, §4.3, §4.7; backend D67, DEC-432): who the client gave the item to, `null` when nobody. The app reads it from every lookup kind (one item, a scan, a stack) into `LookupResult.distributor`, keeping only what is shown: the name, WhatsApp and WeChat; leniently: missing, not an object or with no name is no distributor, never a refused answer; a blank or non-text part is none; a WhatsApp number not `+` and 8 to 15 digits is dropped, so no chat opens with a wrong number. **The card** (`DistributorCard`, the user's decisions of 2026-12-06): "Distributed by" and the name, then **one** way to reach them: **WeChat** when the answer has it (copied, "Copied"), **otherwise WhatsApp** (its chat opened, `https://wa.me/` and the digits, `LauncherService.whatsApp`, the only web link the app opens, built from the number: TC-SEC-015; when no app opens it, a message gives the number), **never both**; neither: the name alone. No region, contact person, phone or email, though the answer sends them. Shown whenever the answer names a distributor, on a Genuine result under Product Image and on an Invalid one too (a `warning` item: recalled, expired, damaged, switched off) under what was entered; no card when it names none. **Never in the mock build** (`AppConfig.showDistributor`, off for the mock flavor): its answers are the Postman examples, whose distributor is made up; the staging and live builds show what the real backend sends. The static name and placeholder WeChat number of N15 are gone. **History** (2026-12-06, step G1): each check of `GET checks` carries the name of the distributor who held the item when it was checked (guide §5); read the same lenient way (a non-blank text, trimmed; anything else none), it is shown under the row's city, in History, a session's checks and the report's check picker, as the name beside the result card's building icon, without the words "Distributed by", which a screen reader says with the name, so that a long name keeps one line on a small phone (the user's choice of 2026-12-06, after the responsive sweep found "Distributed by" and a long name on two lines at 320 dp); never in the mock build. TC-LOOK-157 … -159, TC-HIST-071 … -074, TC-UI-224 … -226, -264 … -267. | User request 2026-12-06 |

## 20. Remaining dependencies

See `docs/release-backlog.md` for the test server's remaining data (QR values, a retail user, an item with a picture), the code-point lengths on the test server (DEC-429), the client's review of the Bangla texts, release signing, Firebase/Crashlytics and iOS schemes. The architecture is not evidence that manual/staging acceptance has run. Record actual tool results in the migration report.

### 20.0 The backend plan of 2026-11-18

The plan at commit 4ec8318 changed two things the app meets, and neither needs an app change: the Scanner sessions routes are final (built and tested), and a photo's `503` also means the storage did not take it within 10 seconds (the app already offers "Tap to send again"). The app was checked against it line by line on 2026-11-19 (`docs/backend-alignment-2026-11-19.md`).

### 20.1 Backend questions (2026-11-17)

Four points went to the backend team in `docs/backend-requests/data-flow-questions.md`. **All four are answered in ProtectB-DOCS e163a52**, and the app follows the answers (Section 17):

- `from`/`to` of `GET checks` and `GET lookups/sessions`: whole UTC days; the app asks for the UTC days the phone's day overlaps and keeps the rows inside it (Section 10, "Dates").
- QR case: read in capitals; the app accepts a QR in either case and sends it as read.
- `auth/refresh` during a forced change: a 200 with `must_change_password: true` again, as the app handles it.
- A route without a body: no body and no JSON `Content-Type`, as the app sends it.

### 20.2 The Postman mock (2026-11-18)

The mock build talks to a Postman mock made from the 2026-11-17 collection with `tool/postman/ziska-mock.postman_environment.json` (steps in `docs/postman-mock-setup.md`). The mock-only `PostmanMockRouting` (`POSTMAN_MOCK_ROUTING`) picks the example where the mock cannot: a single check by the value's last digit (1 genuine, 2 needs attention, 3 not found, 4 not in a batch), scanner-mode scans, sessions under the app's own ID, and History's next page. Staging and live refuse the flag.

Scanner mode on the mock build runs as a server does: each scan's result follows the QR value's last character (1 valid, 2 a warning, 3 not found, 4 not in a batch, anything else valid: Genuine for 1 and the rest, Invalid for 2 to 4); each different QR of a session gets its own reference and serial; the same QR again is a repeat with its first answer; the counts add up per session. `docs/test-qr-sheet.pdf` page 2 has 8 such products for a phone.
