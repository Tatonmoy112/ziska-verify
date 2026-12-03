# Production audit

The production-grade review of the app, done on the `production` branch one area at a time. Each area is checked read only first. Its findings are listed here, then fixed one by one on request. Each fix gets its normal, edge and worst-case tests first.

| Step | Area | State |
|---|---|---|
| 2 | High-level architecture | Checked 2026-11-24: P-1 … P-15. **All fixed**; P-10 on for staging, live waits for its production project |
| 3 | The central API | Checked 2026-11-24: P-16 … P-19 (P-16 follows up step 2's P-11). **All fixed** (2026-11-25) |
| 4 | Low-level architecture | Checked 2026-11-25: P-20 … P-45. Fixed: P-20 … P-45 |
| 5 | Dead code | Checked 2026-11-25: P-46 … P-53. **All fixed** (2026-11-26) |
| 6 | Comments | Checked 2026-11-26: P-54 … P-61. Fixed: P-54 … P-61 (2026-11-29): step 6 done |
| 7 | Security | Checked 2026-12-01: P-62 … P-77. Decided: P-66, P-70, P-74, P-76, P-77. Fixed: P-62 … P-66, P-68, P-69, P-71 … P-73, P-75. Closed by the backend's answer: P-67 |
| 8 | Page-by-page review | Done 2026-12-02: all 12 groups checked; P-78 … P-93 fixed |
| 9 | Responsive review | Identified 2026-12-02: P-94 … P-112. Fixed: group 1 (P-94, P-98, P-100, P-102, P-103, P-105, P-107), group 2 (P-95, P-96, P-97, P-112), group 3 (P-99), group 4 (P-101, P-104, P-109), group 5 (P-108, P-110), group 6 (P-111); decided: group 7 (P-106). Done 2026-12-03: the sweep finds 0 |
| 10+ | Data layer, UI components, state and lifecycle, build and release, monitoring, tests, localisation, performance, docs | To do |

**Severity:**
- **must:** a production risk;
- **should:** breaks a rule of `final.md` or makes the code inconsistent;
- **nice:** an improvement.

---

## Step 2: high-level architecture (2026-11-24)

### How it was checked
- A script read every `import` in the 177 hand-written files in `lib/` (799 links, generated files left out). It checked them against the layer rules of `final.md` §3, §4 and §11:

  | Rule | What it checks |
  |---|---|
  | R1, R2 | `core` and `shared` never import a feature or `app` |
  | R3 | a feature never imports `app` |
  | R4 | features don't import one another, except the app-wide profile entity and Cubit (§4) |
  | R5–R7 | `presentation` never imports `data`; `domain` never imports `data` or `presentation`; `data` never imports `presentation` |
  | R8, R9 | `domain` is pure Dart: no Flutter, no Flutter-importing file, no package beyond `meta`, `freezed_annotation`, `json_annotation`, `collection`, `clock`, `timezone`, `intl` |
  | R10 | plugins are used only in `core` |
  | R11 | `get_it` is used only in `app` |
  | R12 | `dio` is used only in `core`, `data` and `app` |
  | R13 | each feature file lives in `data`, `domain` or `presentation` |

- The following were read by hand:
  - the composition root (`lib/app/bootstrap.dart`) and the router (`lib/app/router/`);
  - the config (`lib/app/config/app_config.dart`, `config/*.json`);
  - the error types (`lib/core/errors/`);
  - how each bloc reaches its data;
  - where models are turned into entities;
  - where screens navigate.

### The architecture as it is

```mermaid
flowchart TD
  main[main.dart] --> app
  subgraph app["lib/app: composition root"]
    boot[bootstrap.dart<br/>GetIt locator, error handlers]
    router[router/app_router.dart<br/>routes, guards, builds blocs]
    shell[shell/main_shell.dart<br/>3 tabs]
    config[config/app_config.dart<br/>flavor, HTTPS host, slug]
  end
  app --> P & D & DA & core & shared
  subgraph feature["each of 6 features: authentication, verification, history, incidents, profile, retail_users"]
    P[presentation<br/>screens, widgets, bloc/cubit]
    D[domain<br/>entities, repository interfaces, use cases, services<br/>pure Dart]
    DA[data<br/>API services, DTOs, mappers, repository impls]
  end
  P --> D
  DA --> D
  P --> shared[lib/shared<br/>design tokens, widgets, failure text]
  P --> core
  D --> core
  DA --> core
  shared --> core
  subgraph core["lib/core: infrastructure, never imports a feature"]
    net[network<br/>ApiClient, interceptors, error mapper]
    err[errors<br/>AppException, Result, Failure, guard]
    svc[services<br/>plugin wrappers, session, storage, logging]
    misc[pagination, utils, locale, navigation]
  end
```

**A request and its error, end to end:**

```text
Screen ──event──▶ Bloc/Cubit ──▶ UseCase ──▶ Repository (domain interface)
                                                  │ implemented in data by
                                                  ▼
                                    RepositoryImpl ── guard(() …) ──▶ ApiService ──▶ ApiClient (Dio)
                                                                                      │ interceptors:
                                                                                      │ bodiless → auth (bearer, one renewal)
                                                                                      │ → logging (redacted) → [mock routing]
                                                                                      ▼
                                                                                   server
Answer:  envelope → DTO → mapper → entity → Success(entity) → bloc state → screen
Error:   DioException → error_mapper → AppException (sealed, 15 kinds)
         → guard → Err(Failure) → bloc state → Failure.message(l10n) (shared/extensions)
         or the screen's own text first (e.g. lookupFailureMessage) → screen
```

### What is already production grade (keep)
- **The layer rules hold:**
  - R1–R3 and R5–R13 have **0 breaks**;
  - `domain` is pure Dart in every feature;
  - `presentation` never touches `data`;
  - `core` and `shared` never import a feature;
  - every import uses the `package:` style, with no relative imports.
- **The composition root:** one `GetIt` locator, used only in `lib/app/`. Every service is registered against its interface, and features receive interfaces or callbacks.
- **Plugins:** every plugin sits behind a `core/services` interface. No plugin type (for example `MobileScannerController`) leaks out of `core`, and the tests replace them all with fakes.
- **Errors:**
  - one sealed `AppException` set, one `Result`/`Failure`, and one `guard`, which also turns a wrongly shaped answer into a failure, so no screen waits forever;
  - no `throw` in `domain` or `presentation`;
  - the failure text is central in `shared/extensions/failure_message.dart`, with screen-specific text on top.
- **Global error handlers:** `FlutterError.onError` and `PlatformDispatcher.onError` are set in `bootstrap.dart`.
- **Config:**
  - flavor, host and slug are checked at start;
  - only HTTPS is accepted;
  - the `live` placeholder is refused;
  - Postman mock routing is refused outside the `mock` build.
- **Routing:**
  - route paths are known only to `app/router`, and features use `RouteNames`;
  - the redirect logic is a pure, tested `RouteGuard`;
  - permission-gated paths are guarded, the parameterised session path included.

### Findings

#### P-1 (should): the layer rules are not tested automatically
**Evidence:** the rules above were checked with a one-off script. Nothing in `test/` or CI stops a new import from breaking them.

**Proposal:** an architecture test, `test/architecture/layer_rules_test.dart`. It reads `lib/` and fails on any break of R1–R13, with the allowed exceptions listed in the test itself (the app-wide profile entity and Cubit, §4).

**Tests:**
- **normal:** the current tree passes, except the P-2 link, which is marked as known until P-2 is fixed;
- **edge:** a generated file or an `export` line is handled correctly;
- **worst:** sample files that break each rule are each reported with the file and the rule.

**✅ Fixed 2026-11-24:**
- `test/architecture/layer_rules.dart` (the checker) and `layer_rules_test.dart`, as TC-ARCH-001 … -011 (`docs/test-cases/18-architecture.md`), run in CI with the other tests.
- Beyond the proposal:
  - R8 and R9 follow imports through every file, so a domain file cannot reach Flutter through `core` either;
  - R10 finds plugins from each package's own pubspec, so a new plugin is covered without editing the test;
  - a known break that gets fixed fails TC-ARCH-002 until it is taken off the list.
- **Checked:** a data import planted in `history_bloc.dart` failed TC-ARCH-001, naming the rule, the file and the import.

#### P-2 (should): Profile imports History's `CheckTotalsCubit`
**Evidence:**
- `features/profile/presentation/screens/profile_screen.dart:6` imports `features/history/presentation/bloc/check_totals_cubit.dart`;
- it finds the cubit with `context.read` (line 67) and builds it with `BlocBuilder<CheckTotalsCubit, …>` (line 221);
- the router puts the cubit above the screen only for `history:own`.

This is the only feature-to-feature link outside the allowed profile exception (rule R4, `final.md` §4). It also hides the dependency: nothing in the screen's constructor says it needs it.

**Proposal:** the router builds the totals card from History and hands it to `ProfileScreen` as a slot (for example `Widget? totals`). Profile then knows nothing of History.

**Tests:**
- **normal:** with `history:own` the totals show;
- **edge:** without it there is no card and no `GET checks`;
- **worst:** a failed or `429` totals load shows its message, and the rest of Profile still works.

These run alongside the existing Profile flows, and the P-1 test no longer marks the link as known.

**✅ Fixed 2026-11-24:**
- **Tests first.** The Profile count cases had run only as screenshot tests, which CI skips. They now have CI flow tests in `test/flow/profile_totals_flow_test.dart`, all passing on the old code before the change:
  - TC-PROF-036, -037 and -039, under their existing IDs;
  - TC-PROF-046 … -050, new: a pull asks again; without History a pull does nothing; a 429; a failure keeps the counts; pulls and tab changes while loading send one request.
- **The change:**
  - the card moved to History as `CheckTotalsCard` (`features/history/presentation/widgets/check_totals_card.dart`);
  - `ProfileScreen` takes an optional `totals: (card, refresh)` and no longer looks up a History cubit;
  - the router builds `CheckTotalsCubit` and the card only for `history:own`, as before.
- **Checks:**
  - `knownBreaks` is now empty;
  - TC-ARCH-001 guards the rule from here on;
  - the Profile screenshots are unchanged.
- **Found on the way, for the data-layer step:** after a 429 on the counts, **Try again** sends at once. It doesn't wait out the `Retry-After` that §13.10 asks every 429 to wait.

#### P-3 (should): three verification cubits skip their use cases
**Evidence:**
- every bloc in the app reaches data only through use cases, except `ScanSessionCubit`, `SerialStackCubit` and `SessionsCubit`, which take the `VerificationRepository` itself;
- they call `getFormats` and `session` although use cases for them exist (`GetFormats`, `GetSession`, used elsewhere);
- they also call `scan`, `serials`, `endSession` and `sessions`, which have no use case.

**Proposal:**
- add `ScanItem`, `CheckSerials`, `EndSession` and `GetSessions` to `verification_usecases.dart`;
- have the three cubits take only use cases, so all 14 blocs follow one pattern;
- update the router's wiring.

**Tests:**
- **normal:** a unit test for each new use case;
- **edge:** each one passes its arguments unchanged, including a session ID;
- **worst:** each passes a failure through untouched (a `429` with `Retry-After`, a network loss);
- the existing cubit tests and the scanner, stack and sessions flows pass unchanged.

**✅ Fixed 2026-11-24:**
- **Tests first, both red before the change:**
  - TC-ARCH-012 … -014 (`test/features/verification/domain/verification_usecases_test.dart`), 22 tests:
    - each of the six use cases the cubits use makes its one repository call and returns the answer itself;
    - the arguments pass unchanged: the QR value as read, the session ID, the serial list (same object, order and leading zeros kept), the query and page;
    - a 429 or a lost answer comes back as the same failure, with its reference and wait.
  - A new architecture rule, **R14**, "presentation never imports a repository". It found exactly the three cubits.
- **The change:**
  - `ScanItem`, `CheckSerials`, `EndSession` and `GetSessions` were added to `verification_usecases.dart` and registered in `bootstrap.dart`;
  - `ScanSessionCubit`, `SerialStackCubit` and `SessionsCubit` take only use cases (`GetFormats`, `GetSession` and the four new ones);
  - the router wires them.
- **All 14 blocs now follow one pattern.** `final.md` §4 says so ("use cases only") and points to the architecture test.
- **The existing cubit tests** (`many_items_cubits_test`, `list_waits_test`) changed only how they build the cubits. Their assertions are untouched and they pass.

#### P-4 (should): permission keys are plain text in 25 places
**Evidence:**
- `'item:lookup'`, `'item:bulk_lookup'`, `'history:own'` and `'incident:report'` are written out in `app_router.dart` (6), `main_shell.dart` (6), `profile_screen.dart` (8), `verify_screen.dart` (4) and `lookup_result_screen.dart` (1);
- a typo would compile and silently hide a feature.

**Proposal:**
- one list of the keys in the profile domain;
- plain getters on the profile's permissions (`canLookup`, `canBulkLookup`, `canReadHistory`, `canReport`);
- every place reads those.

**Tests:**
- **normal:** each getter for its key;
- **edge:** an empty set grants nothing, and `history:all` and `retail_user:add` grant nothing (§7);
- **worst:** an unknown key, or a key in a different case, grants nothing;
- the permission flows pass unchanged.

**✅ Fixed 2026-11-24:** the permissions are **typed**, going beyond the proposal.
- **Tests first, both red before the change:**
  - TC-ROLE-021 … -023 (`test/features/profile/domain/permission_test.dart`), through the real mapper:
    - each key grants only its own capability;
    - an empty set, the withdrawn keys and a repeated key grant nothing more;
    - keys in another case, with spaces, a suffix, cut short, empty or unknown grant nothing.
  - TC-ARCH-015, "a permission key is written in one place", found the 25.
- **The change:**
  - a `Permission` enum (`lookup`, `bulkLookup`, `ownHistory`, `report`) with each key written once, in `profile.dart`, the profile entity every feature may already import;
  - `Profile.permissions` is a `Set<Permission>`, filled by the mapper with `Permission.fromKey`, so an unknown key is dropped at the data boundary (§7);
  - `Profile.canLookup`, `canBulkLookup`, `canReadHistory` and `canReport`;
  - the route guard, shell, router, Profile, Check and the result screen read these, so a typo no longer compiles.
- **Also changed:** the router's guard input sorted the permissions, which an enum can't do; it now sorts their names. The staging tool (`tool/staging_check`) keys its route table by `Permission`.
- **Checked:**
  - `route_guard_test` and `main_shell_test` changed only their set literals;
  - the Profile permission rows keep their widget keys;
  - `final.md` §7 says where the keys live.
- **For the dead-code step:** `tabPermissionByPath` in `main_shell.dart` still guards `/home/scan`, a route removed on 2026-11-18.

#### P-5 (should): models become entities in two different ways
**Evidence:**
- history, profile and verification convert in `data/mappers/*_mapper(s).dart` (extensions with `toEntity()`);
- incidents, retail_users and authentication build entities inside the repository (for example `incident_repository_impl.dart:40-43`).

**Proposal:** a `data/mappers/` file for each of the three, so repositories only call, guard and return.

**Tests:**
- **normal:** a mapper unit test for each mapper with a full answer;
- **edge:** optional fields missing or `null`;
- **worst:** an unknown status or role value is never shown as a valid one (§3);
- the repository tests pass unchanged.

**✅ Fixed 2026-11-24:**
- **Tests first.**
  - The mapper tests were red before the change, since the mappers did not exist:
    - TC-REP-070 and -071 (`features/incidents/data/incident_mappers_test`): every field; the time in UTC, an offset and fractions; the note exactly as written; optional fields; an empty last page;
    - TC-REP-073 (`features/retail_users/data/retail_user_mappers_test`): the email as masked, order, names and cursor;
    - TC-AUTH-119 (`features/authentication/data/access_request_mappers_test`): order, names and repeats.
  - TC-REP-072, -074 and TC-AUTH-120 go through the real API service and repository. A time that isn't one, a field of the wrong type, a missing field or a missing list each give a failure, never a wait.
- **The change:**
  - `incidents/data/mappers/incident_mappers.dart`, `retail_users/data/mappers/retail_user_mappers.dart` and `authentication/data/mappers/access_request_mappers.dart`;
  - the three repositories now only call, guard and convert;
  - all six features turn models into entities in `data/mappers/`.
- **Deliberately not moved:** the login answer (`AuthRepositoryImpl._apply`). It isn't a conversion: by `status` it either waits for the emailed code or stores both passes in the session (§6), so it stays in the repository, which owns the session.
- **For step 4 (low level):** `AccessRequestApiService` is a concrete class. Every other API service has an interface and a `Dio…` implementation.

#### P-6 (should): `app_router.dart` does too much (641 lines)
**Evidence:** one file holds:
- the route table;
- the bloc for every route, built from the locator (44 `locator` calls);
- the cross-feature callbacks (result, reports, sessions, profile);
- the pushed-page permission check.

That makes it the largest file in `app/`.

**Proposal:**
- split it by area into `app/router/routes/` (auth, check, history, reports, profile and shell);
- `app_router.dart` keeps only the `GoRouter`, the guard and the list of route groups;
- no change in behaviour.

**Tests:**
- **normal:** a new test lists every `RouteNames` value with its path and checks that each resolves;
- **edge:** the parameterised `/history/sessions/:id`;
- **worst:** a deep link to a gated route without the permission goes Home;
- all router, guard and flow tests pass unchanged.

**✅ Fixed 2026-11-24:**
- **Tests first.** TC-NAV-016 … -018 (`test/flow/route_table_flow_test.dart`), 13 tests, all passing on the old router before anything moved:
  - **the table:** exactly the 16 named routes with their full paths, the top-level order, then the three tabs;
  - **edge:** a session's path with an encoded ID; Reset password without its email; a result without its result;
  - **worst:** gated deep links for an auditor and for a role without History; a logged-out link; an unknown address and its **Try again**.
- **The change:** a script moved each block verbatim into `lib/app/router/routes/`:

  | File | Lines | Holds |
  |---|---|---|
  | `auth_routes.dart` | 152 | splash, login and code, forgot and reset password, request access, change password |
  | `check_routes.dart` | 234 | result, scanner mode, serial stack, the Check tab; the many-items result and the History mapping of a resumed session; `allowsResult` |
  | `history_routes.dart` | 89 | a session's checks, the History tab |
  | `report_routes.dart` | 58 | My reports, a new report |
  | `profile_routes.dart` | 74 | the Profile tab |
  | `route_deps.dart` | 17 | the locator, the profile and the session the groups share |

  `app_router.dart` went from 641 to 170 lines: the `GoRouter`, the guard and its refresh, the check of pushed pages, the "Not available" page and the list of groups.
- **Checked:** no behaviour changed. `final.md` §9 says where the routes live.

#### P-7 (nice): seven plugin wrappers keep the interface and the plugin in one file
**Evidence:**
- `connectivity_service.dart`, `app_info_service.dart`, `launcher_service.dart`, `photo_service.dart`, `permission_service.dart`, `scanner_service.dart` and `preferences_service.dart` each hold the interface and the plugin implementation;
- storage, logging and session keep them in separate files;
- the screens that import the interface (for example `verify_screen.dart` → `scanner_service.dart`) therefore also pull in the plugin's library.

**Proposal:** split each into `<x>_service.dart` (the interface) and `<plugin>_<x>_service.dart` (the implementation), like storage. Only `bootstrap.dart` imports the implementations.

**Tests:**
- a P-1 rule, "presentation and shared import no file that imports a plugin", fails before the split and passes after;
- analyze and all tests pass.

**✅ Fixed 2026-11-24:**
- **Tests first: two architecture rules, red before the change.**
  - **R16:** a `core` file that declares an interface imports no plugin. It found the seven wrappers.
  - **R15:** a `presentation`, `data` or `shared` file reaches no plugin through its imports. It found seven: the report bloc and screen, the result screen, scanner mode, the Check tab, the live camera and `shared/widgets/network_status_banner.dart`.
  - Each rule has a sample break in TC-ARCH-008, the allowed pattern in TC-ARCH-007, and TC-ARCH-016 for its edges: chains, the domain left to R9, `main` and `app`, an interface named only in a comment.
- **The change:** a script split each wrapper, moving the implementation verbatim.

  | Interface (kept) | Implementation (new file) |
  |---|---|
  | `connectivity/connectivity_service.dart` | `plus_connectivity_service.dart` |
  | `device/app_info_service.dart` | `package_info_app_info_service.dart` |
  | `launcher/launcher_service.dart` | `url_launcher_service.dart` |
  | `media/photo_service.dart` (with `PhotoSource`, `PhotoProblem`, `PhotoException`, `PreparedPhoto`) | `image_picker_photo_service.dart` |
  | `permission/permission_service.dart` | `permission_handler_service.dart` |
  | `scanner/scanner_service.dart` (with `ScannerProblem`, `ScannerSession`) | `mobile_scanner_service.dart` |
  | `storage/preferences_service.dart` | `shared_preferences_service.dart` |

  Only `app/bootstrap.dart` and `photo_limit_test` (which tests `ImagePickerPhotoService`'s own helpers) import the implementations. `final.md` §2 states the pattern.
- **Two security tests followed the plugins.** Their rules are unchanged:
  - TC-SEC-009: one file uses `shared_preferences`, and it writes only the language with `setString`;
  - TC-SEC-015: one file uses `url_launcher`, and it opens only `mailto:` and `tel:`.

  They name the new files, and TC-SEC-015 now matches the plugin itself (`package:url_launcher/`, `launchUrl`), not any file whose name mentions it. `bootstrap.dart`'s import of `url_launcher_service.dart` had made it look like a second user. The first full run caught both, 2 failures; the second passed all 1,472.

#### P-8 (nice): `core/network` and `core/services/session` depend on each other
**Evidence:**
- `core/network/auth_interceptor.dart` imports the session interface;
- `core/services/session/dio_session_service.dart` (the Dio implementation of renewal and logout) imports `core/network/api_envelope.dart` and `error_mapper.dart`;
- there is no file cycle, but the two folders depend on each other.

**Proposal:** move `dio_session_service.dart` to `core/network/`, so network depends on the session interface and never the other way.

**Tests:**
- a P-1 rule, "no folder cycle inside `core`", fails before and passes after;
- the session tests (renewal, one renewal for many requests, logout) pass unchanged.

**✅ Fixed 2026-11-24:**
- **Tests first.** A new architecture rule, **R17**, "`core` folders depend on each other in a circle", was red before the change with exactly this circle: `core/network/auth_interceptor.dart` → `core/services/session` → `core/network`.
  - Its sample break is in TC-ARCH-008, and the allowed one-way shape in TC-ARCH-007.
  - TC-ARCH-017 covers its edges: a three-folder circle shown in order, a folder with its subfolder, files of one folder, one way, folders outside `core`.
- **The change:** `dio_session_service.dart` moved (with `git mv`, so it keeps its history) to `core/network/`, beside the envelope and the error mapper it uses. `bootstrap.dart` and three network tests import it from there.
  - `core/network` now depends on `core/services/session` (the interface and the state), never the reverse.
  - `final.md` §4 says so.

#### P-9 (nice): screens navigate in two ways
**Evidence:**
- 8 screens call `go_router` themselves with `RouteNames`: login, forgot and reset password, change password, verify, lookup result, my reports, report incident;
- others get callbacks from the router: scanner mode, serial stack, profile;
- both are allowed (§11), but the rule for choosing between them is not written down.

**Proposal (your decision):**
- write the rule down: a screen may push a `RouteNames` route that needs no object from another feature, and anything that needs one goes through a router callback;
- check the 8 screens against it.

No change is needed where they already comply.

**✅ Fixed 2026-11-24 (the recommendation, on "fix P-9"):**
- **The rule,** now in `final.md` §9:
  - a screen opens its own feature's routes itself, and Home (the app's root) from anywhere;
  - a route of another feature comes through a router callback.
- **Checking the 8 screens found 3 jumps into another feature:**
  - the Check tab's **New report** and **My reports**;
  - the result's **Report a problem**.

  The rest stayed inside their feature. Change password's "go Home" is allowed as Home.
- **Tests first:**
  - TC-NAV-019 … -021 (`test/flow/cross_feature_navigation_flow_test.dart`) passed on the old code: each page opens at its path, the camera waits and resumes after Back, the result's report carries its `check_ref`, there are no report buttons without `incident:report`, and opening and closing in turn ends on Check with its camera;
  - architecture rule **R18** was red with exactly the 3 jumps; TC-ARCH-018 checks that its route table names every route and covers its edges.
- **The change:**
  - `VerifyScreen` takes `onNewReport` and `onMyReports`, beside its existing `onOpenProfile`; the camera still waits for the page to close, since the callbacks return its `Future`;
  - `LookupResultScreen` takes `onReport(checkRef)`;
  - `check_routes.dart` wires them.

#### P-10 (must, your decision): no crash reporting in a release build
**Evidence:**
- `core/services/monitoring/crash_reporting_service.dart` has only the interface and `NoOpCrashReportingService`;
- `bootstrap.dart` always uses the no-op one, so in production, crashes caught by the global handlers are only printed to the phone's log and nobody sees them;
- its comment points to "final.md Section 2.2 / 20.3", which no longer exist.

**Proposal:** choose a service (the comment names Firebase Crashlytics, which needs a Firebase project from Ziska), then implement it behind the existing interface for `staging` and `live`, keeping the no-op one for `mock`. It's handled with the monitoring step, after your choice.

**✅ Code ready 2026-11-24 (your choice: "prepare Crashlytics, off"); switching it on waits for Ziska's Firebase project:**
- **Tests first, all red before the change.** 5 cases, 40 tests:

  | Case | What it checks |
  |---|---|
  | TC-SEC-029 … -031 (`test/app/config/crash_reporting_config_test.dart`) | on only for a complete Firebase app in a staging or live release build; off without values, in debug, or on a platform without its app; a half-filled set or any value in the mock build stops the app at start, naming the missing keys, never a value |
  | TC-SEC-032 (`test/core/services/logging/reported_error_test.dart`) | only an error's type leaves the phone, plus an app error's code, status and reference, never its text |
  | TC-SEC-033 (`test/core/services/monitoring/firebase_crash_reporting_test.dart`) | if Firebase cannot start, the service stays silent and tries once |

  TC-SEC-032 failed on the old code. It sent `Bearer eyJ… raw`, `Text("1000001") overflowed…` and a `FormatException` quoting an answer as they were, which would have broken §12 the day crash reporting went on.
- **The change:**
  - `CrashReportingConfig` and `CrashTarget` in the core interface file;
  - `AppConfig` reads the six `FIREBASE_*` values and offers `crashTargetFor(platform, debug:)`;
  - `ReportedError` in the logging interface;
  - `ConsoleLoggerService` sends a `ReportedError`, first, and its console printing can no longer throw: an error whose text cannot be read is printed without it, a bug the worst-case test found;
  - `FirebaseCrashReportingService`, a plugin file of its own (rules R15 and R16 hold);
  - `bootstrap.dart` picks it only for a target;
  - `firebase_core` 5.1.0 and `firebase_crashlytics` 6.0.1.
- **Checked on 2026-11-24:**
  - the full suite passes, 1,504 tests;
  - the staging release APKs build (arm64 28.1 MB, from 27.9 MB);
  - on the emulator, the x86_64 release APK, without any Firebase value, starts logged in onto the Check tab with its camera;
  - logcat shows no crash, only Firebase's own "initialization unsuccessful" for the app, as no Firebase app is set.
  - The build log shows the Kotlin daemon failing to close its caches for `firebase_core`. That is a known Windows issue when the pub cache (C:) and the project (D:) are on different drives; Gradle compiles without the daemon instead, and the build succeeds.
- **What needs the project:** in `docs/release-backlog.md`: the values, the Crashlytics Gradle plugin (the Android build ID), symbol upload, iOS, the privacy notice.

**✅ On for staging, 2026-11-24** (the user's Firebase project `ziska-verify`, its staging Android app; Crashlytics only):
- **Tests first:** TC-SEC-037 … -039 (`test/app/config/flavor_configs_test.dart`) read the real config files.
  - TC-SEC-037 was red until `config/staging.json` held the values: staging's Android target has the right shapes.
  - -038 and -039 pin the rest: mock and live report nothing; only `firebase_core` and `firebase_crashlytics`; no Google Services plugin or file; `/firebase/` ignored by git.
- **The change:**
  - the four staging values were copied by a script from `firebase/google-services.json`, which is git-ignored (commit `d9cac13`), without printing the key;
  - live and iOS stay empty.
- **No Gradle plugin:**
  - the Crashlytics Gradle plugin 3.0.8 was tried. With its mapping upload off (that upload needs the Google Services file), it added only an all-zeros mapping ID;
  - FlutterFire itself sets `com.crashlytics.RequireBuildId` to false;
  - so the plugin was reverted, and the test crash proved Crashlytics works without it.
- **The test crash, from a one-off build never committed:** behind `--dart-define=CRASH_TEST=true` it recorded a non-fatal test error, then called `FirebaseCrashlytics.instance.crash()` after 8 s. On the emulator:
  - "Initializing Firebase Crashlytics 21.0.1 for com.ziskapharma.trackandtrace.staging";
  - the server's settings fetched (`collect_reports: true`);
  - `FATAL EXCEPTION … FirebaseCrashlyticsTestCrash`;
  - the report upload to `crashlyticsreports-pa.googleapis.com` answered **Status Code: 200**.

  The normal staging release was then reinstalled: it starts logged in, with Crashlytics initialised and no crash.
- **The Firebase API key in `config/staging.json`:** it is an identifier Google builds into every app, not a secret. Restrict it in Google Cloud to `com.ziskapharma.trackandtrace.staging` and the signing SHA-1; the debug key for now is `63:52:27:0C:56:7C:A9:BA:55:E4:67:6D:60:07:7A:33:A4:0D:66:88`.
- **The key restricted and verified (2026-11-24).** The user restricted it in Google Cloud: "Android apps, 25 APIs", the staging package and the debug key's SHA-1.
  - **The app:** the saved one-off crash-test APK (no code change) ran on the emulator. It recorded a non-fatal error and crashed twice (two launches). Each report was sent through DataTransport with **Status Code 200**, the second by the reinstalled normal build at its start. Logcat shows no 403, `PERMISSION_DENIED`, key or "blocked" error from any Firebase or transport tag.
  - **The key itself:** that run used Firebase Installations' cached ID and Crashlytics' cached settings (made before the restriction), so the restricted call was made directly, as the Android SDK makes it (`POST firebaseinstallations.googleapis.com/v1/projects/ziska-verify/installations`, a fresh random installation ID, the key never printed):

    | Identity sent | Answer |
    |---|---|
    | the staging package and its SHA-1 | **200**, installation registered, token issued |
    | a wrong package | **403** `PERMISSION_DENIED` |
    | no app identity | **403** `PERMISSION_DENIED` |

    The restriction works for the staging app and refuses anyone else. One extra test installation was left in the project; it is harmless.
  - **Afterwards:** the normal staging release reinstalled: Crashlytics initialised, no crash.
  - **For release:** when the real upload key exists, its SHA-1 must be added to this restriction (and to live's own key), or release builds will be refused.

#### P-12 (must, found 2026-11-24 while fixing P-10): the console log prints errors as they are
**Evidence:**
- `ConsoleLoggerService.warning` and `.error` pass the error object itself to the `logger` package;
- in a release build (level info) it is printed to the phone's log (logcat on Android) with its own text;
- TC-SEC-032's run showed `Bearer eyJ… raw`, `Text("1000001") overflowed…` and a `FormatException` quoting an answer;
- final.md §12: "Never log passwords, emailed codes, phone IDs, passes, lookup values, request bodies, query values".

**Proposal:** for the security step: print an error as a `ReportedError` too (or not at all in release); keep the full error only in debug builds.

**Tests:** normal, edge and worst cases like TC-SEC-032's, on what is printed.

**✅ Fixed 2026-11-24, with a correction:**
- **The evidence above was wrong about release builds.** The `logger` package's default filter (`DevelopmentFilter`) prints only when asserts are on, so a release build printed nothing.
  - This was confirmed twice: by the package source (`logger` 2.8.0) and by P-10's emulator run, where the release app's process wrote no line to logcat.
  - TC-SEC-032 had shown the raw errors in a test, where asserts are on.
- **What was really at risk:**
  1. Release silence rested on that default alone. `Logger.defaultFilter` is a global that any code may change, and one line setting `ProductionFilter` would have printed raw errors in release.
  2. Debug builds, which developers also run against the test server, print errors with their text. That is kept on purpose: developers need it, and it never leaves their machine. Lines stay redacted.
- **Tests first, red before:** TC-SEC-034 … -036 (`test/core/services/logging/console_printing_test.dart`), 7 tests:
  - release prints nothing, while crash reporting still gets its line and type;
  - the package's global default set to print everywhere still prints nothing;
  - debug prints redacted lines, debug lines only when verbose, and never throws.
- **Mutation check:** without the app's switch, the 3 release tests fail and show the raw `FormatException`.
- **The change:**
  - `ConsoleLoggerService` takes `printing` (and an `output` for tests, in place of the unused `logger` parameter) and filters with its own `_Switch`;
  - `bootstrap.dart` passes `printing: kDebugMode`;
  - `final.md` §12 states it.

#### P-11 (should, later): comments point to sections of `final.md` that no longer exist
**Evidence:**
- 197 "Section N.N" references in 116 files of `lib/`;
- about 133 of them name a section that `final.md` no longer has (for example `bootstrap.dart:62`, "Sections 4.2, 5.9"; `final.md` now has §4 and §5 with no subsections);
- the trace from the code to the spec is broken.

**Proposal:** handled in the **comments step**. Each reference is pointed at the current section, or replaced with the backend decision (`D17`, guide §) it really follows.

**✅ Fixed 2026-11-24 (brought forward from the comments step):**
- **Measured:**
  - 217 citations of `final.md` in 117 files, 144 of them (in 86 files) to sections of `final.md` v1.6's numbering (`docs/archive/app-architecture-1.6.md`);
  - 11 audit findings cited without their audit;
  - 2 comments still describing "registrations added per build step";
  - all 55 citations of the app API guide were valid.
- **Test first:** TC-ARCH-019 … -021 (`test/architecture/doc_references_test.dart`, with `doc_references.dart`), red before. They read every comment in `lib/`: `final.md §N` and `Section N`, the API guide, the build guide and the UI audit; bare `§`, lists and ranges.
- **The change:**
  - a script mapped every old number by topic: for example 5.4 Error Flow → §3, 5.7 Feature services → §15, 5.9 Registration → §11, 9.4 Route Guard → §9, 13.1.6 → §13.1, 13.9 Request access → §13.8;
  - it wrote all as `§N` (206 comment lines in 121 files) and named the audit (`UI audit 2026-11-22, N.N`);
  - by hand: three citations split by a line break, 8 lines made too long, the old "Sign up" name in `app_config.dart`, and `bootstrap.dart`'s two build-step comments;
  - 13.3 (now Serial stacks) was checked and is right.
- **Checked:** only comment lines changed (no code line in the diff).

#### P-13 (should, found while fixing P-2): the Profile counts' Try again does not wait out a 429
**Evidence:** after a 429 on `GET checks?limit=1`, **Try again** (and a pull, and the tab coming back) send again at once (`CheckTotalsCubit.load`). final.md §13.10: every 429 waits its own `Retry-After`.

**Proposal:** wait as the lists do (`core/pagination/wait_timer.dart`): nothing is sent during the wait, and it loads once when the wait ends. Without `Retry-After`, a manual retry, with no made-up wait.

**✅ Fixed 2026-11-24:**
- **Tests first:**
  - the cubit's TC-PROF-051 … -053 (`test/features/history/check_totals_cubit_test.dart`) were red: no wait existed;
  - the flow's TC-PROF-051 (`test/flow/profile_totals_flow_test.dart`) was red: **Try again** was on and a pull sent at once;
  - TC-PROF-052 (no `Retry-After`: Try again at once) already passed and pins that case.
- **The change:**
  - `CheckTotalsState` has `retryAt` and `isWaiting`;
  - `CheckTotalsCubit` sends nothing during a wait and asks once when it ends, through `WaitTimer` like the lists; it cancels the timer on close;
  - `CheckTotalsCard`'s **Try again** is off while `RetryCountdown` runs.
- **A timing fix in the new test:** "a second 429 starts a new wait" uses a 300 ms wait, so the check falls well inside the second wait. It passed three runs in a row.

#### P-14 (should, found while fixing P-5): `AccessRequestApiService` has no interface
**Evidence:** every other API service is an `abstract interface class` with a `Dio…` implementation; this one is a concrete class.

**Proposal:** the same pattern, guarded by a new architecture rule.

**✅ Fixed 2026-11-24:**
- **Test first:** architecture rule **R19**, "an API service is an interface with a Dio implementation", was red on `access_request_api_service.dart` alone. It has a sample in TC-ARCH-008, the allowed shape in TC-ARCH-007, and TC-ARCH-022 for its edges.
- **The change:**
  - `AccessRequestApiService` is now the interface (its three routes documented), and `DioAccessRequestApiService` the implementation, unchanged inside;
  - `bootstrap.dart`, two tests, a staging replay test and the staging tool build the `Dio…` class;
  - the repository still takes the interface.

#### P-15 (should, found while fixing P-4): the tab guard still names `/home/scan`
**Evidence:** `tabPermissionByPath` in `app/shell/main_shell.dart` guards `/home/scan`, a route removed on 2026-11-18.

**Proposal:** remove it; a test checks every guarded path is a real route.

**✅ Fixed 2026-11-24:**
- **Tests first,** TC-NAV-022 … -024 (`test/flow/route_table_flow_test.dart`):
  - the guard names real routes only;
  - it guards exactly the seven pages that need a permission;
  - `/home/scan` shows "Not available." for every role.

  All were red: the stale entry sent a role without `item:lookup` to Check instead of "Not available.", while a role with it got "Not available.".
- **The change:** the `/home/scan` entry is removed from `tabPermissionByPath`.

### Noticed for later steps (not architecture)
- `config/live.json` still holds placeholders. The app correctly refuses to start with them, but the live host and slug are needed from the backend (**build and release** step).
- There are empty folders in the working tree, not in git: `features/incidents/data/mappers`, `features/incidents/presentation/widgets` and `features/retail_users/presentation/screens` (**dead code** step).
- The release build is signed with the debug key (**build and release** step).

---

## Step 3: the central API (2026-11-24)

### How it was checked
Read only.
- **Every request the app makes** was taken from the seven `features/*/data/services/*_api_service.dart` files and from `core/network/dio_session_service.dart` (the renewal).
- **The comparison:** with the backend's Postman collection (`docs/protectb-api/ProtectB-mobile-app.postman_collection.json`, parsed by a script: method, path, query and body keys) and with the app API guide (`docs/protectb-api/app-api-guide.md` §1, §3–§7).
- **Also read:** `core/network` (`api_client.dart`, `api_envelope.dart`, `error_mapper.dart`, the interceptors), the wiring in `app/bootstrap.dart`, and `android/app/src/main/res/xml/network_security_config.xml`.

### What is already right (keep)

| Check | Result |
|---|---|
| A. One way to the server | Only the seven API services use `ApiClient`. No `Dio(`, `HttpClient`, `package:http`, server URL or `Uri.parse` of the API exists outside `core/network` and `app/`; rules R10, R12 and R15 guard it. The two other network paths are by design: product pictures (`core/services/picture/picture_images.dart`, `https://` with a host only, never through `ApiClient`, so the picture host never gets the pass) and the mail/phone launcher. The renewal uses a second Dio without interceptors (`dio_session_service.dart`), as it must not pass through the auth interceptor it serves; it uses the same envelope and error mapper. |
| B. Routes against the contract | All **23** routes of the collection are the app's, with the same methods, paths and body keys, and the app calls no other. The nine public routes (login, code, resend, forgot, reset, roles, access code, access request; the renewal separately) go without a pass (`skipAuth`). Query parameters match the guide: `checks` (§5), `lookups/sessions` (§4.5), `incidents` (§6.3), `retail-users` (§7.1). `scope` is never sent (a 400 since 2026-11-15); `kind` is an answer field. |
| E. Error mapping | Every `error.code` of guide §1's table has its exception (`error_mapper.dart`). An unknown code or a page without the envelope is decided by status (400/413/415, 403, 404, 429, 503). `Retry-After` is read in seconds and as an HTTP date; a missing or past one gives no made-up wait. |
| F. Timeouts | Connect 15 s, send 60 s, receive 30 s (`api_client.dart`, `DioFactory`): enough for a 1 MB photo and a slow lookup. A connect timeout is "not sent"; a send or receive timeout is "may be recorded" (`NetworkException`), which the screens tell apart (§13.1). |
| G. Retries | Only two: the request after a renewal (once, `auth_interceptor.dart`) and the serial stack's confirmed 503 (once, after one second). A lookup is never sent twice by itself. |
| I. Interceptors | In order: bodiless → Postman mock routing (mock build only, refused elsewhere by `AppConfig`) → auth → logging. `me/password` alone keeps the login on a 401 (`keepSessionOn401`, guide §3.6). |
| J. Logging | Method, path, status and `request_id` only. Query values sit in `queryParameters`, not the path, and are never logged; bodies and headers never are. A release build prints nothing (P-12). |
| K. Headers | JSON `Content-Type` by default. A GET or a bodiless POST sends no `Content-Type` (`BodilessRequestInterceptor`, guide §1); a photo is sent raw with its type and `Content-Length` (guide §6.2). |
| L. Transport | HTTPS only: `AppConfig` refuses any other address, and Android forbids cleartext and trusts the system's certificates. Certificate pinning is for the security step. |

### Findings

#### P-16 (should, follows up P-11): the citation check misses two cases
**Evidence:**
- TC-ARCH-019 reads one line at a time, so a citation split by a line break escapes it. There are 8 in `lib/`, and 6 of them still name an old section:
  - `core/pagination/paginated_state.dart:34` (10.4, 10.6);
  - `core/services/picture/picture_images.dart:16` (12.1);
  - `features/authentication/presentation/bloc/submit_state.dart:17` (15.4);
  - `features/authentication/presentation/screens/request_access_screen.dart:28` (13.9);
  - `features/verification/presentation/models/result_view.dart:4` and `widgets/result_entry_cards.dart:20` (13.1.4);
  - `shared/widgets/failure_banner.dart:9` (15.4).

  `history_screen.dart:27` (13.4) is right.
- It reads only `lib/`. 39 citations of the old numbering remain in `test/`, `tool/` and the Android XML (for example `AndroidManifest.xml:5`, `network_security_config.xml:2`).

**Proposal:** the checker reads a comment block as one text, and checks `test/`, `tool/`, `android/` and `ios/` too. Then the same mapping fixes those citations.

**Tests:**
- **normal:** a citation within one line;
- **edge:** a citation split across two or three comment lines; XML `<!-- -->` comments;
- **worst:** a split citation of a removed section, reported at its first line.

**✅ Fixed 2026-11-24:**
- **Tests first,** TC-ARCH-023 … -025 in `doc_references_test.dart`, red before:
  - a citation split over lines is read as one (Dart, Kotlin, XML);
  - a `//` inside a string, an example between backticks and a finished line are not citations;
  - "test plan Section N" is checked against `docs/test-plan.md`;
  - a split citation that leads nowhere is reported at the line of its `Section` or `§`.

  TC-ARCH-019 now reads `lib/`, `test/`, `tool/`, `android/` and `ios/`. It found **48**: 7 in `lib/`, 5 in the Android project, 36 in the tests.
- **A bug found by the worst case:** the first join trimmed only line ends, so "Section" + "12.1" became `Section  12.1` and still escaped. Each part is now trimmed on both sides.
- **The change:**
  - a second script used P-11's mapping plus 2.3 → §17, 13.4.1 → §13.4, 18.2 → §18, and the checker's rule (a citation belongs to the last document named before it on its line). Its dry run caught two wrong rewrites of a first version: guide citations after a guide named earlier on the line;
  - it rewrote 45 files, and one more by hand (`picture_images.dart`, a split citation with no document named);
  - two citations whose number still exists but changed topic, 13.9 (once Request access, now Screen rules) in `request_access_screen.dart` and `AndroidManifest.xml`, now say §13.8;
  - ten test comments made too long were rewrapped.
- **Checked:** outside the checker itself, only comment lines changed.

#### P-17 (should): route paths are text in eight files
**Evidence:**
- The paths are typed where they are used: `'auth/login'`, `'lookups/sessions/${Uri.encodeComponent(id)}/end'`, `'incidents/$reportId/photos'` … in the seven services and `dio_session_service.dart`.
- Nothing checks them against the contract. A typo is caught only by the flow tests that reach that route.
- Path IDs are encoded in two ways: a session ID with `Uri.encodeComponent`, a report ID by interpolation (an `int`, so safe today).

**Proposal:**
- one `ApiRoutes` in `core/network/`: each route a constant or a function that encodes its IDs, and the services use it;
- a contract test compares `ApiRoutes` with the Postman collection's 23 routes, both ways: methods and paths.

**Tests:**
- **normal:** every route of the collection is in `ApiRoutes` and the reverse;
- **edge:** an ID with `/`, a space or `%` is encoded once;
- **worst:** a route the backend does not have, or a method changed, fails with its name.

**✅ Fixed 2026-11-24:**
- **Tests first:**
  - TC-ARCH-026 … -028 (`test/core/network/api_routes_test.dart`), red before: `ApiRoutes` did not exist. They check:
    - the app's routes equal the Postman collection's 23 both ways;
    - IDs are encoded once;
    - a route of the wrong method is refused before any request;
    - an empty ID is refused;
    - every route declared is in the list.
  - A new architecture rule, **R20**: an `ApiRoute` is made only in `api_routes.dart`.
- **The change:**
  - `ApiRoute` (method, the path as the contract writes it, the path to send) and `ApiRoutes`: the 23 routes, grouped by guide section, with `session(id)`, `endSession(id)` and `reportPhotos(n)` encoding their IDs;
  - `ApiClient.get`, `post` and `postBytes` take an `ApiRoute`, so a path typed as text no longer compiles;
  - the seven services, the renewal (`dio_session_service.dart`), three test files and the staging tool use `ApiRoutes`.
- **Mutation check:** `auth/login` typed as `auth/logon` failed TC-ARCH-026 with "POST auth/logon" among the routes the backend does not have.

#### P-18 (nice): `ApiClient`'s `cancelToken` is never used
**Evidence:** `get`, `post` and `postBytes` take a `CancelToken` (`api_client.dart:20, 37, 57`), and no caller passes one. Answers that arrive after a screen closes are dropped by the blocs instead (`isClosed`, final.md §8).

**Proposal:** remove the three parameters (dead code). `RequestCancelledException` stays: the login uses it for a given-up code (`auth_repository_impl.dart`) and Dio may still report a cancel.

**Tests:** analyze and every test unchanged; an architecture check that `CancelToken` is not part of `ApiClient`'s interface, if wanted.

**✅ Fixed 2026-11-25:**
- **Tests first** (`test/core/network/api_client_test.dart`):
  - TC-ARCH-029, red before: `ApiClient` names no `CancelToken`, and its public calls are `get`, `post` and `postBytes` only;
  - TC-ARCH-030 and -031 guard what stays: a cancel Dio reports anyway is still `RequestCancelledException` on all three calls, tried once, with no renewal and the login kept.
- **The change:** the `cancelToken` parameter removed from `get`, `post` and `postBytes`. `RequestCancelledException` and its mapping in `error_mapper.dart` stay.

#### P-19 (nice): the "is the answer a map?" check is written 8 times
**Evidence:** `if (data is! Map<String, dynamic>) throw InternalErrorException(message: '…_shape')` appears in:
- `profile`, `history`, `incidents`, `retail_users` and `access_request`;
- two identical private `_map` helpers (`auth_api_service.dart:117`, `verification_api_service.dart:72`);
- a list check for the roles.

**Proposal:** one helper beside the envelope (for example `ApiData.map(data, 'me')` and `ApiData.list(data, 'roles')`), keeping each route's diagnostic name.

**Tests:**
- **normal:** a map and a list pass through;
- **edge:** an empty map or list;
- **worst:** `null`, a string or a list where a map is expected gives `InternalErrorException('<route>_shape')`;
- the services' contract tests pass unchanged.

**✅ Fixed 2026-11-25:**
- **Tests first** (`test/core/network/api_data_test.dart`):
  - TC-ARCH-032 … -034, red before: `ApiData` did not exist, and the services checked shapes by hand;
  - a table of all 17 service calls, each answering text and then the other container, pins every name: it passed on the old code before the swap and passes after;
  - a source check: no service, and not the renewal, writes `is Map` or `is List`.
- **The change:**
  - `ApiData` (`core/network/api_data.dart`), beside the envelope, has `map`, `list` and `intField`;
  - the seven services and the renewal use it. The two `_map` copies and the incidents' `_int` are gone; the verification service keeps a one-line `_map` that passes its name;
  - every name stays as it was: `auth`, `access_roles`, `access_pending`, `me`, `checks`, `reports`, `retail_users`, `incident_id`, `incident_n`, `verification`, `renewal`.
- **Mutation check:** naming the verification answer `verify` failed all six of its rows. The serial stack (`verification_repository_impl.dart`) acts on `verification_shape`, and the report screen on `incident_id_shape`.

---

## Step 4: low-level architecture (2026-11-25)

### How it was checked
Read only. All 197 hand-written files in `lib/` (generated code left out) were read layer by layer:
- **domain and data:** use cases, entities, repositories, domain services, DTOs and mappers;
- **presentation:** blocs, cubits and their states, screens and widgets;
- **`app/` and `core/`:** dependency injection, bootstrap, router, core services, the error model, `Result`, pagination and utilities.

The layer rules (step 2) and the central API (step 3) are already enforced, so they were not checked again. Every piece of evidence below was re-read at the line it cites.

### What is already right (keep)

| Area | Result |
|---|---|
| Repositories | Every method that can fail returns `Result` through `guard` (`core/errors/result.dart`), including the ones that throw inside it. Interfaces are `abstract interface class`; implementations are `…RepositoryImpl`. |
| Purity | Domain and data are pure Dart. No `DateTime.now()` anywhere in `lib/` (all time comes through `package:clock`), no unseeded `Random()`, no static mutable field or top-level `var`. The only global is the `locator`, used only in `lib/app`. |
| Models | Every DTO uses `json_serializable` (`createToJson: false`), with no hand-written `fromJson`. Every mapper is a `toEntity()` extension in `data/mappers`. |
| Use cases | Each has `call()`, a private repository and a `const` constructor. |
| Dependency injection | Blocs are never registered: they are built in the route builders. Use cases are factories; repositories and API services are lazy singletons; stateful core services are singletons, with `dispose:` on the session and `ForbiddenSignal`. |
| Plugin wrappers | Each is an interface plus a `<Plugin>…Service`, and takes its plugin as an optional argument so fakes work. |
| Configuration | `AppConfig` reads every dart-define in one place and validates them (flavor, HTTPS host, slug, placeholders, all-or-nothing Firebase values); `fromValues` exists for tests. |
| Bloc lifecycles | `isClosed`, `emit.isDone` and generation guards after every `await`. Transformers fit their events: `droppable` on lookup, login, code, submit, pick and next page; `restartable` and `debounceRestartable` on search and filters; `sequential` on photo upload. Subscriptions and timers are cancelled in `close()`; every `TextEditingController`, `FocusNode` and `AnimationController` is disposed. |
| `mounted` | Checked after every `await` before navigation or `context.read`, except P-20. |
| Shared widgets | `AppPaginatedList`, `RetryCountdown` and `FailureBanner` are used by every list and form. |

### Findings

#### P-20 (must): `setState` after the logout dialog, without `mounted`
**Evidence:** `profile/presentation/screens/profile_screen.dart:88`: after `await showDialog(...)`, `if (!(confirmed ?? false) || _loggingOut) return; setState(() => _loggingOut = true);`.

**Why:** if the page is removed while the dialog is open (the session ends and the router redirects), `setState` on a disposed `State` throws.

**Proposal:** return when `!mounted` before `setState`.

**Tests:**
- **normal:** logout confirmed: the busy state shows and `onLogout` runs once;
- **edge:** cancelled, or the dialog dismissed: nothing happens;
- **worst:** the page is removed while the dialog is open, then the dialog answers: no exception, and `onLogout` does not run.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-SESS-046 … -048 (`test/features/profile/presentation/profile_logout_test.dart`), the real Profile with its logout dialog:
  - confirmed: the logout runs once;
  - cancelled or dismissed: nothing happens;
  - Profile taken away while the dialog is open, then confirmed. This was red before, with "setState() called after dispose()".
- **The change:** `_confirmLogout` returns when `!mounted` after the dialog (`profile_screen.dart`). The login is already over then, so the logout is not sent again.

#### P-21 (must): Sessions' retry reloads from page 1
**Evidence:** `verification/presentation/widgets/sessions_view.dart:68`: `onRetry: () => unawaited(cubit.load(state.query))`. `AppPaginatedList` shows that same retry in the footer when a later page fails (`shared/widgets/app_paginated_list.dart:98, 137`). `SessionsCubit` has only `load` and `more`.

**Why:** a failed page 2 throws away page 1 and the scroll position. History (`HistoryRetried`), my reports and the retail user picker retry only the failed page.

**Proposal:** `SessionsCubit.retry()`: the next page after a `failureMore`, the first page otherwise.

**Tests:**
- **normal:** a failed first page is asked for again;
- **edge:** a failed page 2 is asked for again with its cursor, and page 1 stays;
- **worst:** a retry during a 429 wait sends nothing.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-MIG-074 … -076 (`test/features/verification/presentation/sessions_cubit_test.dart`):
  - a failed first page is asked for again;
  - a failed page 2 is asked for again with its cursor, and page 1 stays. This was red before: the retry sent page 1 again;
  - a retry during a 429 wait sends nothing;
  - a filter changed during a page-2 wait, then Try again the moment the wait ends, starts the new filter's list from page 1. Run against a naive retry (page 2 whenever it failed), this case was red: it sent All's cursor with Ended.
- **The change:**
  - `SessionsCubit.retry()` follows History: the failed next page, only for the list it belongs to; otherwise the first page; nothing during a wait;
  - the cubit keeps the query its list belongs to, and `more()` sends that query;
  - `sessions_view.dart` calls `retry()`.

#### P-22 (should, a bug): a roles reload clears Request access's 429 waits
**Evidence:** `authentication/presentation/bloc/request_access_cubit.dart:70-79`. The roles-loaded emit builds a new `RequestAccessState(...)` and leaves out `codeRetryAt`, `submitRetryAt` and `busy`; the failure branch (`:90-91`) keeps them. All six emits rebuild the state by hand.

**Why:** the roles are loaded again after a "Role not found" on sending (§13.10), so a running "send code" wait is cleared and the button comes back early.

**Proposal:** a Freezed state with `copyWith`, so an emit changes only what it names.

**Tests:**
- **normal:** roles loaded, with every other field kept;
- **edge:** a reload during a code wait keeps `codeRetryAt`;
- **worst:** a reload while sending keeps `busy`, and a second send is refused.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-AUTH-121 … -123 (`test/features/authentication/access_request_test.dart`):
  - a roles reload changes the roles only;
  - after a code 429 and a "Role not found." 404, the code wait survives the reload and **Send code** sends nothing;
  - the roles answering while a code is on its way keep it busy, and a second tap sends nothing;
  - a failed roles reload never undoes a 429 wait set while it ran.

  The last three were red before.
- **The change:**
  - `RequestAccessState` is Freezed, and every emit is a `copyWith` of the current state that names only what it changes;
  - a failed reload no longer restores the state from before it.
  - Every other field changes exactly as before, case by case: the waits, `busy`, the stage, the address, `codeVersion`, the failure.
- **Also regenerated:** three Freezed files (`submit_state`, `lookup_bloc`, `scan_session_cubit`) were stale since P-16 rewrote their doc comments. Only those comment lines change.

#### P-23 (should): the API error codes are written three times
**Evidence:**
- `core/network/auth_interceptor.dart:64, 103, 109` compares raw strings: `'token_expired'`, `'password_change_required'`, `'forbidden'`;
- `core/network/error_mapper.dart:78, 92, 106` has the same strings again;
- `shared/extensions/failure_message.dart:39-55` has a third copy, `_knownCodes`.

`TokenExpiredException`, `PasswordChangeRequiredException` and `ForbiddenException` are made, but nothing decides by their type.

**Proposal:** one `ApiErrorCodes` in `core/network`, used by all three, with a test that it equals guide §1's table.

**Tests:**
- **normal:** every code of guide §1 maps to its exception;
- **edge:** an unknown code is decided by status;
- **worst:** the list equals the guide's both ways, so a code added on one side fails.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ERR-052 … -054 (`test/core/errors/api_error_codes_test.dart`):
  - the list equals the 15 codes of guide §1's table, both ways;
  - each code maps to its exception;
  - a look-alike (`TOKEN_EXPIRED`, a trailing space) or an unknown code is decided by status;
  - no code is written in quotes anywhere else in `lib/`. This was red before, in the mapper, the interceptor, the failure messages and the scan session.
- **The change:**
  - `ApiErrorCodes` (15 constants and `all`), used by the mapper's 14 cases, the interceptor's 4 checks, the failure messages (replacing `_knownCodes`) and a fourth place found while fixing: `scan_session_cubit.dart` checked `'session_not_yours'`;
  - it lives in `core/errors`, not `core/network` as proposed: the shared failure messages and a cubit read it, and `core/errors` is already theirs to import.
- **Kept on purpose:** three result values spelled like a code: a check's `not_found` result, a lookup's `not_found` outcome, and the mock's counts. The test names them.
- **Mutation check:** leaving `app_preparing` out of the list failed TC-ERR-052, naming it as missing.

#### P-24 (should): internal decisions ride on `message` strings
**Evidence:** `AppException.message` is documented as "the server's message", yet:
- `NetworkException.wasNotSent` is `message == 'not_sent'` (`core/errors/app_exception.dart:172-174`);
- two places act on `<name>_shape`: `report_incident_bloc.dart:377` and `verification_repository_impl.dart:73` (P-19);
- `'serial_input'`, `'serial_stack_size'`, `'serial_stack_mismatch'` and `'scan_input'` are made in `serial_stack_cubit.dart:84, 95, 145`, `scan_session_cubit.dart:263` and `verification_repository_impl.dart:64-109`, and matched in `serial_stack_screen.dart:253-256` and `scan_session_screen.dart:320`.

**Why:** a typo in either place fails silently, and a server message that happened to equal one of these strings would trigger the decision.

**Proposal:** typed reasons: `NetworkException.notSent` as a field, `InternalErrorException.reason` and `ValidationException.reason` as enums. `message` is left for the server's text.

**Tests:**
- **normal:** each reason is made and acted on;
- **edge:** a server message that equals an old string means nothing;
- **worst:** the `<name>_shape` decisions (P-19's table) keep working.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ERR-055 … -057 (`test/core/errors/failure_reason_test.dart`):
  - each reason is typed where it is made, and the log line names the reason, never the server's text;
  - a server text equal to an old reason means nothing;
  - no `message` is compared with a text, and no exception is made with an app-written message, in `lib/` or `tool/`.
- **A real defect behind it:** a serial stack answered 500 whose message read `verification_shape` became "recorded", a different outcome from a server error. Run with the old message check put back, the stack test was red (the 500's status was lost) and so was the source check.
- **The change:**
  - `FailureReason` (`core/errors/failure_reason.dart`) is an interface. `CoreReason` holds the core's own reasons (`answerShape`, `notEnvelope`, `storage`), and `ApiAnswer` the answers of P-19, which `ApiData` now takes in place of a name.
  - Each feature names its own reasons: `AuthReason` (`noChallenge`, `phoneId`, `loginAnswer`) and `VerificationReason` (`sessionMismatch`, `serialInput`, `serialStackSize`, `serialStackMismatch`, `scanInput`, `scanStorage`), in their `domain/entities/failure_reasons.dart`. The core knows neither.
  - `AppException` has a typed `reason`, set by `ValidationException`, `UnauthenticatedException` and `InternalErrorException`. Its `toString()` names the reason, not the server's message.
  - `NetworkException.wasNotSent` is a field, not `message == 'not_sent'`.
  - The seven decisions on text now compare reasons: the report screen, the serial stack repository, cubit and screen, and the scan session screen.
- **Also:** the staging tool's renewal (`tool/staging_check`) read the answer by hand; it uses `ApiData` like the app.
- **For step 5:** the staging tool still posts `'auth/refresh'` as text, not `ApiRoutes.refresh`. R20 checks only `lib/`.

#### P-25 (should): the 404 "what is gone" text is read in presentation
**Evidence:** `incidents/presentation/bloc/report_incident_bloc.dart:364-365`: `text.contains('retail user')`, `text.contains('check')`. `authentication/presentation/screens/request_access_screen.dart:145`: `message?.toLowerCase().contains('role')`.

**Why:** the contract gives one code, `not_found`, so the text ("Check not found.", "Retail user not found.", "Role not found.", guide §3.9 and §6.1) is the only way to tell what is gone (§13.10). That is a fact of the contract, not a defect, but reading server text belongs in the data layer, in one place.

**Proposal:** the error mapper (or the repositories) reads it once into a typed `NotFoundException.what` (`check`, `retailUser`, `role`, `other`); presentation switches on that. Also a backend ask: a distinct code for each.

**Tests:**
- **normal:** each of the three texts gives its `what`;
- **edge:** another case or spacing ("RETAIL USER not found.");
- **worst:** an unknown 404 text is `other` ("Not available"), never a wrong link taken off the report.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-REP-075 … -077 (`test/features/incidents/data/report_not_found_test.dart`), through the real repositories:
  - the three guide texts give `IncidentReason.checkGone`, `retailUserGone` and `AuthReason.roleGone`, with the rest of the answer kept;
  - other case and spaces still match, and a text naming neither is the one link that was sent;
  - with both links or none, an empty text, or another 404 on Request access, no reason ("Not available"), never a wrong link taken off; a 409 is left as it is;
  - no presentation file decides on a message's text.

  On the old repositories, the four cases that should name a reason were red. Run on the old bloc and screen, the source rule flagged both.
- **The change:**
  - `IncidentRepositoryImpl.fileReport` and `AccessRequestRepositoryImpl.submit` read the 404 text, once, into a typed reason;
  - `NotFoundException` carries the reason (`withReason`);
  - the bloc maps the reason to what the screen says (`MissingLink`), and Request access matches `AuthReason.roleGone`;
  - the "one link sent" fallback moved with the text: the repository knows what it sent.
- **TC-REP-058** (the bloc) now starts from the reason; its text half is TC-REP-075 … -077.
- **Also:** six catalogue rows still named P-24's old message strings (`answer_shape`, `access_roles_shape`, `session_mismatch`, `<name>_shape`); they name the reasons now.
- **A backend ask, still open:** a distinct `error.code` for each "not found", so no text has to be read at all.

#### P-26 (should): state equality is mixed
**Evidence:**
- **Freezed states:** `ScanSessionState`, `LookupState`, `SerialStackState`, `ProfileState`, `SubmitState`, `VerifyCodeState`.
- **Hand-written, with no `==`:** `ReportIncidentState` and `ReportPhoto` (`report_incident_bloc.dart:61, 120`), `HistoryState` (`history_bloc.dart:50`), `SessionsState`, `RetailUserPickerState`, `CheckTotalsState`, `RequestAccessState`, and `PaginatedState<T>` (all of `MyReportsBloc`'s state).
- `Failure`, `LookupResult`, `CheckRecord` and `CheckedInput` have no `==` either, so even the Freezed states compare those fields by identity.

**Why:** an emit of equal values still rebuilds. Tests cannot state an expected state, so they use `isA`/`having` instead (23 of 47 `blocTest`s).

**Proposal:** one convention: Freezed for states, and value equality for the entities and `Failure` that states hold. Done per bloc, with no change in behaviour.

**Tests:**
- **normal:** equal states are equal;
- **edge:** a list field compares by value;
- **worst:** bloc tests compare whole states; the existing tests pass unchanged.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-035 … -037 (`test/architecture/state_equality_test.dart`):
  - equal states are equal;
  - lists compare by value;
  - `copyWith(x: null)` clears;
  - an equal state is emitted once;
  - every bloc state is `@freezed`.

  Five were red before. "The same failure twice is two events" passed before and after, and guards what must not change.
- **The change:**
  - `PaginatedState`, `SessionsState`, `RetailUserPickerState`, `CheckTotalsState`, `HistoryState`, `ReportIncidentState` and `ReportPhoto` are Freezed.
  - The report and History states' `copyWith(x: () => …)` closures became plain values. The four "keep, or clear" calls name the kept value. Every plain field was checked never to be passed a null meaning "keep".
- **A real hang the change exposed:**
  - A pull to refresh on a History search that is not sent emits the same state again, now dropped. The screen waited for a next state, so it spun for ever (TC-HIST-057 timed out).
  - Refresh events now carry a `done` completer, completed in a `finally` whatever was emitted: `HistoryRefreshed` and `MyReportsStarted`, used by History, the check picker and My reports. Two tests check that a refresh that changes nothing ends.
- **Kept on purpose:** `Failure` (and `AppException`) keep identity. Each failure is an event: two alike failures in a row must both reach the screen, so a retry that fails again says so.
- **Moved out:** value equality for the entities that states hold is now P-44. It concerns about 25 domain classes, not the states.

#### P-27 (should): paging is written five times, with different 429 behaviour
**Evidence:** `HistoryBloc`, `MyReportsBloc`, `SessionsCubit` and `RetailUserPickerBloc` each repeat the generation counter, first and next page, retry and `WaitTimer`.
- **A load asked for during a 429 wait:** `SessionsCubit` defers it until the wait ends (`sessions_cubit.dart:38-44`); `MyReportsBloc` drops it (`my_reports_bloc.dart:34`).
- **Pull to refresh:** completes on `bloc.stream.firstWhere` in history and my reports, on `await cubit.load()` in sessions.
- **The scan session:** builds its own paging (`scan_session_cubit.dart:531-603`), and `app/router/routes/check_routes.dart:63` asks `limit: 100`, while `core/pagination/page_request.dart:5` says "The app always sends 50".

**Proposal:** one `PagedLoader<T, Q>` in `core/pagination` for every list: first page, next page, retry, the 429 wait, and a load asked for during the wait. One limit, or the 100 documented.

**Tests:**
- **normal:** first page, next page, end of the list;
- **edge:** a filter changed during a 429 wait is loaded once when the wait ends;
- **worst:** an answer of an old generation is dropped, and a failed page 2 keeps page 1 (P-21).

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-MIG-077 … -079 (`test/core/pagination/paged_loader_test.dart`):
  - first, next and the end, and Try again for what failed;
  - a load during a 429 wait is held, shows its query, and the owner is told once when the wait ends;
  - a late answer is dropped, and an owner that is gone gets nothing;
  - nothing is sent during a wait, and a changed query never gets the old cursor;
  - no list builds pages itself.
- **Two bugs it caught, both red before:**
  - **The retail picker:** a search typed during a page-2 429 wait was sent, once the wait ended, with the old list's cursor, the bug P-21 fixed for Sessions. The case needed a wait longer than the picker's 400 ms debounce to show it.
  - **My reports:** a pull during a wait was dropped; now it is sent once after it, as every other list does. TC-MIG-043's test was changed to this rule.
- **The change:**
  - `PagedLoader<T, Q, P>` in `core/pagination` holds the rules: the generation, the list's query, the 429 hold, and the first, next and retry steps.
  - Each list gives it a `PageSink`: how to read its list, put each step (`PagePhase`) in its state, and whether it is still there.
  - History's chip counts and refused searches are its `put` (`PagePhase.refused`, the loader's `refuses`), so a search that is not sent stays unsent on every path, a retry included.
  - `HistoryBloc`, `MyReportsBloc`, `SessionsCubit` and `RetailUserPickerBloc` use it; none keeps a generation or a `WaitTimer`.
- **The limit:** `PageRequest.maxLimit` (100) names the one place that reads more than 50: a resumed scan session's rows. Their own paging did not move onto the loader with P-36 after all: see P-45.

#### P-28 (should): the local-days paging loop is copied
**Evidence:** `history/data/repositories/history_repository_impl.dart:21-57` and `verification/data/repositories/verification_repository_impl.dart:126-172` hold the same loop: `LocalDays.utcDays`, keep the items of the official's days, stop at `beforeFirstDay`, at most `_maxSkippedPages = 50` (defined twice, `:18` and `:176`).

**Proposal:** one generic helper in `core/pagination`, `readLocalDayPages<T>(fetch, at:)`.

**Tests:**
- **normal:** a page within the days;
- **edge:** empty pages are skipped to the next with items;
- **worst:** 50 empty pages end the read, and an item before the first day stops it.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-HIST-058 … -060 (`test/core/pagination/local_day_pages_test.dart`), on plain rows:
  - the UTC days a Bangladesh day overlaps are asked, only its rows kept, and the cursor and limit passed on;
  - pages that keep nothing are read through;
  - a row is kept by one time and the list stopped by another;
  - a row before the first day ends the list;
  - at most 50 empty pages, then the cursor to go on;
  - no repository reads the days itself. This check was red before, in both repositories.
- **The change:**
  - `readLocalDayPages<T>` (`core/pagination/local_day_pages.dart`) takes the fetch, the time a row is kept by (`keptBy`) and the time the list is sorted by (`sortedBy`);
  - the cap is one constant, `localDayPagesCap`.
  - History keeps checks by `at`; the sessions keep by `startedAt` and stop by `lastScanAt`, as before.
  - Both repositories lost their copies, and their tests (TC-HIST-051, -053) pass unchanged.

#### P-29 (should): `verification_usecases.dart` holds four kinds of thing
**Evidence:** `verification/domain/usecases/verification_usecases.dart` (200 lines) holds:
- seven use cases;
- the `PreparedInput`, `ReadyInput` and `RefusedInput` types (`:20-37`);
- `ParsedStack` (`:74`), with the pure `PrepareInput` and `ParseStack`;
- the serial-key functions `sameSerial`, `distinctSerials` and `_serialKey` (`:126-141`).

Data imports this use-case file for `distinctSerials` (`verification_repository_impl.dart:17`). The stack-size rule is checked in the repository (`:62-65`) and in `serial_stack_cubit.dart:95`, not in `CheckSerials`, which only passes the list on.

**Proposal:**
- the serial key moves to `domain/services/serial_key.dart`, and the input and stack types to `domain/entities`;
- one use case per file;
- the size rule goes in `CheckSerials`, and the repository keeps only its answer checks.

**Tests:**
- **normal:** a stack of 1 … 50 distinct serials is sent (`serialStackLimit`);
- **edge:** repeats, by the serial key, are sent once;
- **worst:** 0 or 51 serials are refused before any request.

**✅ Fixed 2026-11-25:**
- **Tests first:**
  - TC-MIG-080 … -082 (`test/features/verification/domain/serial_stack_rule_test.dart`): 1 to 50 serials sent as typed; each item counted once, the first typed kept, so 51 typed with a repeat are 50 items and are sent; a stack of none, of 51, or of `0` and `00` (one item) and 50 more is never sent; and a source check that the limit is read only where it is defined and in the use case. The source check was red before, in the repository, the cubit and the screen.
  - A new layer rule, **R21**: a feature's `data/` never imports its use cases. On the real code it flagged exactly this finding: the repository importing `verification_usecases.dart`.
- **The change:**
  - **`verification_usecases.dart` holds the seven use cases only.**
    - `PreparedInput`, `ReadyInput` and `RefusedInput` moved to `domain/entities/prepared_input.dart`, and `ParsedStack` to `domain/entities/serial_stack.dart`.
    - `PrepareInput`, `ParseStack` and the serial key (`sameSerial`, `distinctSerials`) moved to `domain/services/`.
  - **The stack's rule is `CheckSerials`':** `CheckSerials.refusal(serials)` states it once. The use case enforces it before any request and sends each item once, as a read-only list. The cubit asks the same function for its early message.
  - **The repository** keeps only its answer checks, against the list it was sent.
  - **`ParsedStack.counted` and `tooMany`** give the screen its count and its red, without reading the limit itself.
- **Tests changed to the new home of the rule:**
  - three repository contract tests (de-duplication, empty and oversized stacks, `001` and `1`) now go through `CheckSerials`, as the app sends a stack;
  - TC-ARCH-013's `CheckSerials` case now expects each item once, not the list as given.
- **Kept:** the use cases stay in one file per feature, as in incidents and authentication; one file per use case is the naming drift of P-43.

#### P-30 (should): the router builds the recovered scans
**Evidence:** `app/router/routes/check_routes.dart:60-88` calls `locator<GetChecks>()`, maps `CheckResult` to `LookupOutcome` value by value, and re-wraps `Success`/`Err` by hand (`Result` has no `map`).

**Why:** a mapping between two features' types lives in routing code, with no test of its own.

**Proposal:** a use case (or domain mapper) that returns the recovered scans, and `Result.map`.

**Tests:**
- **normal:** each result maps to its outcome;
- **edge:** an empty page;
- **worst:** `unknown` stays unknown, and a failure passes through unchanged.

**✅ Fixed 2026-11-25:**
- **Not a use case, as first proposed:** the mapping turns History's `CheckResult` into verification's `LookupOutcome`. A use case in either feature would have to import the other, which rule R4 forbids. Only `lib/app`, the composition root, may know both.
- **Tests first:** TC-MIG-083 … -085 (`test/app/bridges/recovered_scans_test.dart`):
  - each result maps to its outcome, with ref, serial and product kept;
  - the session's own checks are asked 100 at a time, by its cursor;
  - an empty page gives no scans and no cursor;
  - `Result.map` maps a value and keeps a failure as it is;
  - an unknown result stays unknown, and a 429 passes through unchanged;
  - no route maps one feature into another itself. This check was red before, on `check_routes.dart`.
- **The change:**
  - `RecoveredScansBridge` (`lib/app/bridges/recovered_scans.dart`) holds the read and the mapping;
  - `Result.map` replaces the hand re-wrapping of `Success` and `Err`;
  - `check_routes.dart` only builds the bridge, and lost five imports, History's entities among them.
- The scan-session resume tests and flows pass unchanged.

#### P-31 (should): requests are built in different layers
**Evidence:**
- **Incidents:** the wire body is built in the repository (`incidents/data/repositories/incident_repository_impl.dart:22-27`, `'check_ref': ?checkRef`), and the service takes an untyped `Future<int> fileReport(Map<String, Object?> body)` (`incident_api_service.dart:12`). Auth, Request access and verification build bodies in the service.
- **Verification:** `scan` and `serials` return raw `Map<String, dynamic>` (`verification_api_service.dart:11-12`), which the repository parses (`ScanResultDto.fromJson`, `(data['items'] as List).cast`). Every other call returns a DTO.

**Proposal:** typed service parameters, with the body built in the service, and a DTO returned by every service call.

**Tests:**
- **normal:** the contract tests: the body keys of each route unchanged;
- **edge:** optional fields left out;
- **worst:** a wrong answer is still a failure, never a wait (TC-REP-072, the serial stack's tests).

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-038 … -040 (`test/architecture/typed_services_test.dart`):
  - a report's documented body, built by the service;
  - a scan's totals and lookup in one DTO, and each stack row with its lookup;
  - the note only when there is no link, and a `not_found` row without an item;
  - no service returns a raw map or takes a raw body, and no repository reads JSON or builds a body. On the old code these checks flagged 5 places in the verification repository, 2 in the incidents repository and 6 in the two services.
- **The change:**
  - `IncidentApiService.fileReport(note:, checkRef:, retailUserId:)` builds its body.
  - `VerificationApiService.scan` and `serials` return `ScanResultDto` and `SerialStackDto`. Their lookup is read from the same object by json_serializable (`@JsonKey(readValue: …)`), so the parsing stays generated.
  - A `SerialStackMapper` gives the stack's entity, like every other DTO's mapper.
- **Kept on purpose:** a 200 whose fields cannot be read is still "recorded", never sent again (TC-MIG-056). The parse now happens inside the service call, so the repository catches it there.
- **The staging tool:** uses the typed calls too. Its one raw read, a session's `kind` that the app's model leaves out, is commented as the tool's own diagnostic.

#### P-32 (should): unknown values from the API are handled four ways
**Evidence:**
- `CheckWay` has no unknown value and is a nullable field (`history/domain/entities/check.dart:47`);
- `CheckResult` has an `unknown('')` sentinel that needs its own guard (`check_mappers.dart:31`);
- `LookupOutcome`, `LookupReason`, `SessionKind` and `ScanStatus` have no wire value and are mapped by inline switches (`verification_mappers.dart:46-61, 88-97`). `ScanStatus` is sent with `.name` (`verification_api_service.dart:62`);
- `Permission` has a static `fromKey` (`profile.dart:29`).

History's reasons stay raw strings (`CheckRecord.reasons`, `List<String>`), which presentation parses (`history/presentation/widgets/check_tile.dart:23-31`); verification maps the same values to `LookupReason`.

**Proposal:** one pattern: every API enum has a `wire` value and `fromWire`, falling back to `unknown`. History's reasons map to `LookupReason` in its mapper.

**Tests:**
- **normal:** each wire value both ways;
- **edge:** case and spacing as the guide allows;
- **worst:** an unknown value is `unknown`, never a valid one (§3).

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-041 … -043 (`test/architecture/wire_values_test.dart`), for each of the seven enums:
  - its known values are the guide's, and each reads back as itself;
  - a value in capitals, with a space, missing, empty, `unknown` or new is `unknown`;
  - no mapper, service or screen switches on an API string, and no service sends an enum's Dart name.

  On the old code the source check matched 19 places: 13 in the verification mapper, 5 in History's check tile, and `status?.name` in a service.
- **The change:**
  - `WireValue` and `fromWireValue` (`core/utils/wire_value.dart`) hold the rule once: a value only counts when written exactly as documented.
  - `CheckResult`, `CheckWay`, `LookupOutcome`, `LookupReason`, `SessionKind` and `ScanStatus` each have `wire` and `fromWire`.
  - The mappers call `fromWire`, and the inline switches and `outcomeFrom` / `reasonFrom` are gone.
  - The sessions' filter is sent as `status?.wire`.
- **History's reasons are typed:** `CheckReason`, with `CheckRecord.reasons` a read-only `List<CheckReason>`. The check tile switches on it, not on strings. History may not import verification's `LookupReason` (rule R4), so it has its own, as it already had `CheckResult` beside `LookupOutcome`.
- **`CheckWay` gained `unknown`:** `CheckRecord.way` is no longer nullable, and an unknown way is still shown as "Other". TC-UI-068 now checks that tile too.
- **Kept on purpose:** `Permission.fromKey` returns `null` for a key it does not know, so the permission is dropped. An unknown permission must grant nothing, so it has no `unknown` member to keep.
- **Tests changed:** two History tests compare typed reasons, and TC-ERR-054's list of the `not_found` result values follows the outcome into the enum.

#### P-33 (should): input is validated in the use case only for Request access
**Evidence:**
- `SendAccessCode` and `SubmitAccessRequest` validate and return a `ValidationException` (`access_request_usecases.dart:17-34`);
- `Login`, `RequestPasswordReset` and `ResetPassword` only trim (`auth_usecases.dart`);
- `FileReport` doesn't check `ReportRules.noteMaxLength`, and `AddReportPhoto` doesn't check the photo count or the hour; the bloc enforces them (`report_incident_bloc.dart:234-238`).

**Proposal:** one rule, written in final.md: the use case validates before the repository; screens may check early for display only.

**Tests:**
- **normal:** valid input reaches the repository;
- **edge:** input exactly at each limit;
- **worst:** invalid input never reaches the repository (a fake that fails if called).

**✅ Fixed 2026-11-25:**
- **The rule, now in final.md §3:** a use case validates its input before the repository; a screen may check first only to say so.
- **Tests first:** TC-ARCH-044 … -046 (`test/architecture/use_case_input_test.dart`), for the seven use cases that take input:
  - valid input reaches the repository once, trimmed;
  - input exactly at a limit is taken: a note of 1,000 characters counted as code points, the code in Bangla digits, a photo of exactly 1 MB, a PNG, and the photo hour at 59:59 and at 1:00:00;
  - invalid input is a `ValidationException`, and nothing is sent.

  Run on the old use cases, five failed: every worst case, and the Bangla code.
- **The change:**
  - `Login`, `VerifyCode`, `ChangePassword`, `RequestPasswordReset` and `ResetPassword` check the email (`looksLikeEmail`), the code (exactly 6 digits, any script's digits read as 0-9) and the new password (`PasswordPolicy`).
  - `FileReport` checks the note (1 to 1,000 code points after trimming).
  - `AddReportPhoto` checks the photo (JPEG or PNG, 1 byte to 1 MB, a real report).
  - The 1 MB limit and the types are `PreparedPhoto`'s, so the photo service and the domain read one number.
- **The photo count and hour** are the report's state, which the bloc holds. Their rule is now `ReportRules.withinPhotoWindow`, which the bloc asks instead of computing itself. Their staying current on screen is P-38.
- No flow relied on invalid input reaching the fake server: the full suite passes unchanged.

#### P-34 (should): three things are never released
**Evidence:**
- `VerificationRepositoryImpl` listens to the session (`verification_repository_impl.dart:22`) and caches the formats, but is registered without `dispose:` (`app/bootstrap.dart:247-249`); its `dispose()` is called only by tests;
- `RouterRefresh` (`app/router/app_router.dart:39`) listens to the session and is never disposed (`App.dispose`, `app/app.dart:79-85`, disposes only the router);
- the two Dio clients (`bootstrap.dart:157, 164`) are never closed.

**Why:** the app lives as long as the process, so the cost is in tests: each test that builds an `App` leaves listeners on the session.

**Proposal:**
- `dispose:` on the repository's registration;
- `buildRouter` returns a dispose with the router;
- `ApiClient.close()`, registered with `dispose:`.

**Tests:**
- **normal:** `locator.reset()` disposes each of them;
- **edge:** disposing twice is harmless;
- **worst:** after many `App`s are pumped and disposed, the session has no listeners left.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-047 … -049 (`test/app/releases_test.dart`), on the app's own registrations:
  - after a reset, the verification repository no longer listens to the session, and both network clients are closed;
  - releasing twice is harmless;
  - five routers built and released leave the session no listener.

  On the old code all three were red: the repository still listened, no client was closed, and the session kept listeners after the routers went. That last case was checked with a single dispose, since the old router cannot be disposed twice.
- **The change:**
  - `buildRouter` returns an `AppRouter`, which owns the `GoRouter`, the refresh helper and the check of pushed pages, and releases all three in `dispose()` (safe twice). `App` uses `_router.config`.
  - `ApiClient.close()` is registered as its dispose.
  - The session's dispose closes the renewal client it owns.
  - The verification repository is registered with a dispose.
- **A hang found on the way:** the flow suite hung once the repository's dispose was waited for. A reset in one widget test waited on the cancel of a listener made in the test before, under its fake clock, and that wait never ended. The listener stops at once, so the reset no longer waits for its clean-up (`unawaited`); the release tests and every flow pass.
- **Noticed:** since P-30, the routes resolve `GetChecks` while the router is built, not on the first resume. This is harmless, as the features are registered first, but a router built without them fails at once.

#### P-35 (should): `bootstrap.dart` does four jobs, and tests overwrite registrations
**Evidence:** `app/bootstrap.dart`:
- sets up crash reporting and the error handlers (`:98-106`);
- builds the network stack: mock routing, two Dio clients, interceptor order, `ForbiddenSignal` (`:150-175`);
- registers everything;
- starts the app.

`registerCore` accepts only `storage` and `httpAdapter` as overrides, so the flow tests reset the locator and set `allowReassignment = true` (`test/flow/harness.dart:603-604`), then register eight services again.

**Why:** `allowReassignment` hides an accidental double registration in tests.

**Proposal:**
- `app/di/` modules: `network_module.dart`, `register.dart`;
- `app/error_handlers.dart`;
- `bootstrap()` only puts them in order;
- the platform services are passed in as named overrides with the real ones as defaults, so tests need no reassignment.

**Tests:**
- **normal:** the flow tests pass without `allowReassignment`;
- **edge:** a single override;
- **worst:** registering twice fails.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-050 … -052 (`test/app/startup_modules_test.dart`):
  - each platform fake handed in is the one used;
  - a single fake replaces that one service only;
  - registering twice fails;
  - no file in `lib/` or `test/` sets `allowReassignment`, which the harness and the release test did;
  - `bootstrap.dart` builds no client, registers nothing and sets no error handler, all of which it did.
- **The change:** `bootstrap.dart` went from 289 lines to 43. It now runs the steps in order:
  - `error_handlers.dart`: `startMonitoring`, `installErrorHandlers`;
  - `di/network_module.dart`: `buildNetwork`, the two clients and the interceptors in order;
  - `di/register.dart`: `registerCore`, `registerFeatures`, `prepareLanguage`;
  - `di/locator.dart`: the locator.

  `PlatformServices` (`di/platform_services.dart`) takes a named override per platform service, with the real one as the default, made when first used.
- **The tests:**
  - the flow harness hands in its nine fakes and no longer resets with reassignment allowed;
  - the release test swaps its session in the open (unregister, then register).
- **Not covered by a test:** the flows start `App` through the harness, not through `bootstrap()` itself. Its steps are the tested modules, and analyze checks the whole.

#### P-36 (should): the scan session's state allows impossible combinations
**Evidence:** `ScanSessionState` (`verification/presentation/bloc/scan_session_cubit.dart:28-87`) has 27 fields, 11 of them bools: `loading`, `busy`, `paused`, `finishing`, `done`, `resumed`, `renewed`, `restarted`, `repeat`, `rowsFailed`, `loadingMore`. "Loading", "finishing", "done" and "start failed" (`id == null`) cannot hold together, but the type allows it, and the screen works out the phase itself (`scan_session_screen.dart:197-229`, `_BottomBar`).

**Proposal:** a `SessionPhase` (`starting`, `startFailed`, `scanning`, `finishing`, `done`). The one-scan notices (`repeat`, `renewed`, `restarted`) become one small value; the rows use P-27's paging.

**Tests:**
- **normal:** each phase change;
- **edge:** a pause while finishing;
- **worst:** the existing scan-session tests pass unchanged.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-MIG-086 … -088 (`many_items_cubits_test`):
  - the phases in order, and Scan more starting again;
  - a start that fails, then Try again;
  - a pause that keeps the phase;
  - a session left mid-way is `closed`, and a scan after it is not sent;
  - an answer brings one notice, and the next replaces it.
- **The change:**
  - `ScanSessionState.phase` (`SessionPhase`: `starting`, `startFailed`, `scanning`, `finishing`, `done`, `closed`) replaces `loading`, `finishing`, `done` and "no `id`, not loading", so impossible combinations cannot be stored;
  - `notice` (`ScanNotice`: `repeat`, `renewed`, `restarted`) replaces three bools;
  - read-only getters keep `loading`, `done`, `repeat` and the rest for readers;
  - the screen's body and bottom bar switch on the phase instead of deriving it.
- **One deliberate choice:** an answer in a session that rolled over shows "renewed", not "repeat". A new session has no earlier scan to repeat. Before, both flags could be set at once.
- **New: `closed`.** A session left before Finish (the screen closing, the login ending) used to look like "start failed" for a frame. It now shows nothing while the screen goes.
- **Not moved: the rows' paging** (P-45). The audit planned it here, but the rows are not a plain server list: a scan puts its row first, and pages are merged without repeating a `ref`. The shared loader does neither.
- The busy, pause and paging fields stay: they are independent of the phase. The existing tests and screenshots pass unchanged.

#### P-37 (should): two very large screens
**Evidence:**
- `verification/presentation/screens/scan_session_screen.dart` is 1,001 lines, with a `build` of about 335 lines (`:157-493`);
- `verify_screen.dart` is 774 lines;
- other long `build` methods: `report_incident_screen.dart:203-394`, `profile_screen.dart:171-344`, `serial_stack_screen.dart:95-320`.

**Proposal:** split, with no change in behaviour.
- **Scan session:** the screen keeps the camera and lifecycle wiring. New widget files:
  - `scanner_viewport.dart`, shared with `LiveQrCamera` (P-40);
  - `session_live_panel.dart`: counters, notices, the latest scan;
  - `session_rows_sliver.dart`;
  - `session_summary_view.dart`;
  - `session_bottom_bar.dart`.
- **Check tab:** the screen keeps camera visibility and the result push. New widget files: `check_header.dart`, `serial_lookup_form.dart`, `tools_section.dart`.
- Best done after P-36, P-38 and P-40, which take logic and duplicates out first.

**Tests:** the screen, flow and screenshot tests pass unchanged.

**✅ Fixed 2026-11-25** (before P-38 … P-40, as asked):
- **Tests first:** TC-ARCH-053 … -055 (`test/architecture/screen_split_test.dart`):
  - each of the two screens holds only itself and its state, in at most 400 and 450 lines;
  - each `build` is at most 150 lines;
  - the nine widgets split out hold no state and never reach a bloc themselves.

  All but the check tab's `build` length were red before.
- **The change** (`presentation/widgets/`), with no change in behaviour:
  - **The scanner screen** went from 1,009 lines to 291. It keeps the camera and lifecycle wiring. Its parts:
    - `ScanCameraArea`, with the camera problem view and the live result;
    - `SessionLivePanel`, new from its `build`: counters, notices, the failure and Scan again, the latest card;
    - `SessionRowsSliver`, new from its `build`;
    - `SessionScanRow`, `SessionSummaryView`, `SessionBottomBar`.
  - **The check tab** went from 774 lines to 413. Its parts are `CheckHeader`, `SerialLookupForm` (with its button pair) and `ToolsSection` (with `ToolTile`).
  - The classes were moved as written and only renamed. The two new widgets take callbacks for what the screen did itself (open the latest, scan again, retry the rows, more).
- **Found by the worst test:** the lookup form asked the bloc for the formats itself. It now takes `onRetryFormats`.
- **Layout:** the live panel's lines sit in a full-width column, so each is centred as before, and the rows in a `SliverMainAxisGroup`. Every screenshot test passes unchanged.
- **Still long, not part of this split:** the `build` methods of `report_incident_screen.dart`, `profile_screen.dart` and `serial_stack_screen.dart`. The camera problem view still exists twice, here and in `LiveQrCamera`: that is P-40.

#### P-38 (should): decisions made in widgets
**Evidence:**
- **The QR read filter:** `verification/presentation/screens/verify_screen.dart:91-106, 171-183` (the same code within 3 s, the 5 s after a result); `ScanSessionCubit` has its own (`:258`).
- **A serial check unlike the domain's:** `history_screen.dart:233-235`, `_trackedSerial` with `RegExp(r'^\d+$')`, while `HistorySearch` uses `^[0-9]{1,64}$`.
- **Parsing in `build`:** `serial_stack_screen.dart:222` runs `ParseStack` there.
- **Form rules:** `request_access_screen.dart` `_valid` checks the password policy and the email.
- **The clock outside state:** `report_incident_screen.dart:326, 345` reads `bloc.canAddPhoto` and `bloc.photoHourOver`. These are clock-based getters, not state, so the page does not rebuild when the photo hour runs out.

**Proposal:**
- a `QrReadFilter` used by both the lookup and the scan session;
- the domain's `HistorySearch` used for the serial check;
- the parse result and the photo hour moved into state, with a timer at the hour's end.

**Tests:**
- **normal:** each rule unit-tested;
- **edge:** the same QR at 2.9 s and at 3.1 s;
- **worst:** the photo hour ends while the page is open, and adding is disabled without a tap.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-056 … -058 (`test/architecture/widget_decisions_test.dart`):
  - each rule on its own: the QR filter (3 s, 5 s after a result, Scan again), a session's filter, History's serial, the form;
  - each at its limits: 2.9 s and 3.1 s; 64 and 65 digits, and Bangla digits; 100 and 101 characters;
  - the photo hour ends with the page open, with no tap;
  - a source check that no screen keeps these rules itself.
- **The change:**
  - **`QrReadFilter`** (`verification/domain/services`) is the one QR filter. The check tab gives it 3 s, and 5 s after a result; a scanner session holds a code until another. `verify_screen.dart` and `ScanSessionCubit` lost their own copies.
  - **History tracks `HistorySearch.read(…).serial`,** the serial the domain reads: 1 to 64 digits, any script's digits read as 0-9. Its own `RegExp` is gone.
  - **The serial stack:** `SerialStackCubit.edit` counts the typed stack in state (`draft`), as the box changes, Clear included, and again once the formats arrive. The screen no longer runs `ParseStack` in `build`. `submitText` decides what Send does.
  - **Request access:** `SubmitAccessRequest.formReady` is the form's rule, used by the use case and to enable Send. The password's hints still show as it is typed.
  - **The report:** `photoHourOver` is state, set by a timer at the hour's end, and `canAddPhoto` is the state's. The screen reads both from state, so it changes by itself. Each photo action still asks the clock, in case the timer comes late.
- **Two test details:**
  - the source check first refused the password hints, which are display, not a rule;
  - the photo-hour widget test hung on `await bloc.close()`: in a widget test, time moves only when pumped. The close is now started, then pumped.
- **Every screenshot test passes unchanged.**

#### P-39 (should): the session summary loads data in a widget
**Evidence:** `verification/presentation/widgets/session_summary_card.dart:31` holds `late Future<...> _session = widget.load()`, and retries with `setState(() => _session = widget.load())` (`:69`).

**Why:** a 429 gets no `Retry-After` countdown, unlike every other load (guide §1).

**Proposal:** a small cubit with `RetryCountdown`, as the other loads have.

**Tests:**
- **normal:** loaded;
- **edge:** a retry after a failure;
- **worst:** a 429 shows its wait and sends nothing until it ends.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-MIG-089 … -091 (`session_summary_cubit_test`):
  - the summary loads;
  - Try again after a failure, and one request for two loads at once;
  - during a 429 wait Try again sends nothing, and after it, it does;
  - the card's Try again is off during the wait and counts it down.
- **The change:**
  - `SessionSummaryCubit` (Freezed state: loading, ready, failed, `retryAt`) loads the summary, refusing a second load while one runs or a wait counts;
  - `SessionSummaryCard` is a view of it: a `RetryCountdown` on Try again, and the loaded summary as before;
  - the session's route creates the cubit, as every route-scoped bloc is.
- **A test detail:** the countdown's "30" shows twice, in the banner's message and on the button. The test looks on the button.

#### P-40 (should): duplicated widgets
**Evidence:**
- `_CameraProblem` appears twice: `scan_session_screen.dart:618` and `live_qr_camera.dart:354`. The camera overlay (frame, hint, frame maths) is in both too.
- `_ToolTile` (`verify_screen.dart`) and `_ActionRow` (`profile_screen.dart`) are the same tile.
- "A row, or a column at large text" is written four times: `verify_screen.dart`, `scan_session_screen.dart`, `check_tile.dart`, `check_totals_card.dart`.
- The two picker sheets (`check_picker_sheet.dart`, `retail_user_picker_sheet.dart`) share their layout.
- The "tab became visible" check through `TickerMode` is repeated in `history_screen.dart`, `profile_screen.dart` and `verify_screen.dart`.

**Proposal:** shared widgets: `ScannerViewport`, `CameraProblemView`, `IconActionTile`, `AdaptivePair`, a generic picker sheet, and a tab-visibility mixin.

**Tests:** each shared widget gets its own test; the screenshot tests pass unchanged.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-059 … -061 (`architecture/shared_widgets_test`):
  - each shared widget does what its copies did: both camera problem layouts, a tile's chevron only with an action, a tab told once each time it is shown or hidden;
  - two buttons side by side at 3 : 2, stacked at a large font in the order asked, and a picker stays above the keyboard;
  - the sources: `TickerMode.valuesOf` in one file only, no `_CameraProblem`, `_ActionRow` or `_ButtonPair` left, and each former copy uses its shared widget.
- **The change:**
  - `CameraProblemView` (`verification/presentation/widgets/`), with a full-screen and an inline layout, replaces the two `_CameraProblem` classes of `LiveQrCamera` and the scanner session. The overlay was already shared (`ScanOverlayPainter`, `ScanFrame`);
  - `IconActionTile` (`shared/widgets/`) is the profile's rows and the check tab's tools;
  - `ButtonPair` (`shared/widgets/`) is the serial lookup's two buttons and the scanner session's bottom bar;
  - `PickerSheetFrame` (`shared/widgets/`) is the frame of the check and retail user pickers, kept above the keyboard;
  - the `TabVisibility` mixin (`shared/widgets/`) tells History, Profile and the check tab when they are shown or hidden.
- **Left as they are:** `check_tile.dart`'s footer and `check_totals_card.dart` also turn a row into a column at a large font, but they are not a pair of buttons: a line of text, and any number of stat cards of one height. One widget for all four would take more options than it saves.
- **Every screenshot test passes unchanged.**

#### P-41 (should): navigation is wired two ways
**Evidence:**
- `VerifyScreen` receives `onNewReport`, but pushes the scanner mode and the result itself (`verify_screen.dart:225, 239`);
- `ScanSessionScreen` receives the same result route as `onOpenResult`;
- `ReportIncidentScreen` receives its pickers but calls `context.pushReplacementNamed(RouteNames.myReports)` itself (`report_incident_screen.dart:377`).

**Proposal:** one rule, written in final.md: a screen pushes routes of its own feature, and receives any route of another feature as a callback from the router.

**Tests:** the router and flow tests pass unchanged; an architecture check that a screen names only its own feature's routes.

**✅ Fixed 2026-11-25:**
- **What was found on re-reading:** the rule was already written in final.md §9 and checked by R18 (P-9): a screen opens its own feature's routes and Home, and gets other features' routes as callbacks. `VerifyScreen` pushing its own scanner mode and result, and `ReportIncidentScreen` replacing itself with My reports, keep that rule. What broke it was the other way around: the router handed `ScanSessionScreen` and `SerialStackScreen` the check feature's own result route as `onOpenResult`, so that route was reached two ways.
- **Tests first:** TC-ARCH-062 … -064 (`architecture/route_callbacks_test`):
  - other features' routes handed in, and a screen's own route opened by itself, are not reported, and on the real router nothing is;
  - the innermost widget counts (the sessions view inside History's screen); Home handed in is reported; comments, routes outside any widget, and widgets not imported are not;
  - a screen's own route handed in directly, or through a helper of the route file, called or torn off, is reported; neither screen takes `onOpenResult`.
  - Before the change, the real router broke the new rule twice: `ScanSessionScreen` and `SerialStackScreen`, each with `RouteNames.lookupResult`.
- **The change:**
  - a new rule, **R22**: the router never hands a feature's widget a route it opens itself, its own feature's or Home;
  - `openResult` (`verification/presentation/models/result_view.dart`) opens the result page, for Check, scanner mode and the serial stack alike; `OpenLookupResult` and the router's `openManyResult` are gone;
  - final.md §9 states both directions.
- **Every screenshot and flow test passes unchanged.**

#### P-42 (nice): small duplicates
- **The `YYYY-MM-DD` formatter:** twice, `history_api_service.dart:46` and `verification_api_service.dart:69`.
- **`retryAt != null && clock.now().isBefore(retryAt)`:** 7 times (`paginated_state.dart`, `request_access_cubit.dart:41-43`, `submit_state.dart`, `check_totals_cubit.dart`, `scan_session_cubit.dart` and others).
- **Two secure random generators:** `active_scan_store.dart:30` calls `Random.secure()` directly, while `phone_id_service.dart:17` takes an injectable one.
- **`SessionQuery`:** no `copyWith`, so it is rebuilt by hand (`verification_repository_impl.dart:137-141`).
- **`lastAt`:** uses `tryParse` (`verification_mappers.dart`), so a bad value becomes `null`, where every other date fails.

**✅ Fixed 2026-11-25:**
- **Tests first:** TC-ARCH-065 … -067 (`architecture/small_duplicates_test`):
  - each helper does what its copies did: a query day; the test server's times; a lookup's last check and batch days; a wait; seeded and secure IDs; a sessions query copied and equal by value;
  - the limits: year 999, a time at +06:00 or to nanoseconds, 29 February, a first check, a wait at its very time;
  - the worst: times without an offset and days not of the documented form fail, a bad `last_at` or batch day too; the sources hold each piece once.
- **The change:**
  - **`ApiDates`** (`core/network/api_dates.dart`) writes a query's days and reads every time and day of an answer: History's and the sessions' services, and the check, report, lookup and session mappers;
  - **one rule for dates:** a time without its offset (it would be read in the phone's zone) and a day not written `YYYY-MM-DD` are a `FormatException`, so a wrong answer under `guard`. That now covers `last_at` and a batch's `made` and `expires`, which were silently dropped. The test server's recorded answers (`test/fixtures/staging/`) all have their offset and `YYYY-MM-DD` days, as the guide's §1 writes them;
  - **`waitsUntil`** (`core/utils/waits_until.dart`) is the one wait check. Re-reading found 16 copies, not 7: four states (paging, a submit, the totals, a session's summary), Request access (three), the serial stack, the lookup (two), a report (two), the code's resend, and three in the scanner session. A bloc with its own clock passes `now`;
  - **`secureBytes`** (`core/utils/secure_random.dart`) is the only `Random.secure()`: the phone ID and a scanner session's ID use it, and tests can seed both;
  - **`SessionQuery`** is Freezed, as `CheckQuery` is: the sessions view and the repository copy it instead of rebuilding it.
- **Every screenshot and flow test passes unchanged.**

#### P-43 (nice): naming and structure drift
- **File naming:** use-case files are one per class (`get_checks.dart`) or grouped (`*_usecases.dart`); DTO and mapper files are singular (`profile_dto.dart`, `profile_mapper.dart`) or plural (`*_dtos.dart`, `*_mappers.dart`).
- **Interface and implementation in one file:** `phone_id_service.dart` and `picture_images.dart` (no `Service` suffix). `logger_service.dart` also holds `LogRedactor` and `ReportedError`.
- **`ActiveScanStore`:** built ad hoc twice with the same key recipe (`app/app.dart:42`, `check_routes.dart:135`).
- **Route paths as literals:**
  - `app/shell/main_shell.dart:44-53` writes `'/history'` and `'/home/result'`;
  - `app/router/route_guard.dart:43` writes `'/history/sessions/'`;
  - `tabPermissionByPath` is a mutable top-level map;
  - its comment says "four tabs" where there are three.
- **The two app-wide cubits are owned differently:** `LocaleCubit` is a locator singleton registered in `prepareLanguage`, which must run after `registerCore`; `ProfileCubit` is built in `App`.
- **`RenewalFailed.error`:** typed `Object` (`core/services/session/session_state.dart:50`); both producers pass an `AppException`.
- **A silent `catchError`:** `app/app.dart:46` drops a failure to clear the stored scan without a log.
- **`Widget _x()` methods:** four remain among widget classes: `history_screen.dart` `_checks()`, `verify_screen.dart` `formsUnavailable()` and `_headerContent()`, `change_password_screen.dart` `_form()`.
- **A side effect in `build`:** `verify_screen.dart:367` creates the scanner session there.
- **Mutable lists on entities:** `CheckRecord.reasons`, `LookupResult.reasons`, `SerialStackResult.items`, `CursorPage.items`.

**✅ Fixed 2026-11-25** (all but the last item, moved to P-44):
- **Tests first:** TC-ARCH-068 … -070 (`architecture/structure_drift_test`):
  - one name and one owner each: the file names, one recipe for a stored scan, the language read before the app with no cubit registered;
  - the guarded paths are exactly the seven `RoutePaths` and cannot be changed; a stored scan that cannot be cleared is logged, without the official's ID;
  - the sources: no drift left in any item below.
- **The change, item by item:**
  - **file naming:** `get_checks.dart`, `get_profile.dart` and `search_retail_users.dart` became `check_usecases.dart`, `profile_usecases.dart` and `retail_user_usecases.dart`; `checks_page_dto.dart`, `profile_dto.dart` and `profile_mapper.dart` became `check_dtos.dart`, `profile_dtos.dart` and `profile_mappers.dart`;
  - **one file each:** `SecurePhoneIdService`, `NetworkPictureImageService` (the interface is now `PictureImageService`, in `picture_image_service.dart`), `LogRedactor`, `ReportedError` and `NoOpCrashReportingService` have their own files. The last one was found by the new check;
  - **`ActiveScanStores`:** one recipe for an official's store, registered once; App and the scanner route use it. Clearing logs a failure (the silent `catchError` in `app.dart` is gone);
  - **route paths:** `routePermissions` (`app/router/route_permissions.dart`) is keyed by `RoutePaths`, with `RoutePaths.sessions` for one session's checks, and is unmodifiable; the guard and the History tab read it; "four tabs" is now three;
  - **app-wide cubits:** `App` makes and closes both the profile's and the language's cubit; `readLanguage` reads the language first, so nothing has to run after `registerCore`;
  - **`RenewalFailed.error`** is an `AppException`;
  - **`Widget` methods:** the header's content, the logo's mark, the lookup form without formats and History's checks are widget classes; the password form, which reads the fields as typed, is the builder's body;
  - **`build` makes nothing:** the check tab makes its camera session in `initState`, or when the profile gains the lookup permission.
- **Moved to P-44:** the mutable lists on entities. Making those entities Freezed (P-44) makes their lists unmodifiable at the entity itself; a wrap in a mapper would cover only that mapper.
- **Left as they are, on purpose:** the crash reporter's own `catchError`s (it cannot log its failures: logging reports to it) and the scanner session's storage chain (the error still reaches the caller).
- **Every screenshot and flow test passes unchanged.**

#### P-44 (nice): entities have no value equality
**Evidence:** of the domain entities, only `CheckQuery` and `Profile` are Freezed. `CheckRecord`, `LookupResult`, `Report`, `RetailUser`, `ScanSessionSummary`, `SessionTotals` and about 20 more compare by identity (found while fixing P-26).

**Why:** a state that holds them is equal only when it holds the same instances. A reloaded page of equal entities still rebuilds, and tests compare entities field by field.

**Proposal:** value equality (Freezed) for the entities, one feature at a time, with their exposed lists unmodifiable (P-43). Refreshes already wait on `done` (P-26), so an equal reload cannot hang a screen.

**Tests:**
- **normal:** each entity built twice is equal;
- **edge:** list fields compare by value;
- **worst:** a reload with equal data ends its refresh, and the existing tests pass unchanged.

**✅ Fixed 2026-11-25** (with P-43's last item, the lists):
- **Tests first:** TC-ARCH-071 … -073 (`architecture/entity_equality_test`):
  - each of the 22 entities, made twice as new objects, is equal with the same hash, and a changed field is not;
  - lists compare by value and in order, and cannot be changed through an entity; the getters and constants the entities carry stay;
  - History reloaded with a new but equal page ends its refresh with an equal state; every entity class is `@freezed`.
- **The change:**
  - every entity is Freezed: `CursorPage`, `RequestableRole`, `AccessRequest`, `CheckRecord`, `CheckTotals`, `CheckPage`, `Report`, `RetailUser`, `CheckedInput`, `CodeFormat`, `InputFormats`, `Product`, `Batch`, `ItemDetails`, `CheckCount`, `LookupResult`, `SessionTotals`, `ScanResult`, `ScanSessionSummary`, `RecoveredScan`, `SerialStackRow`, `SerialStackResult` and `ParsedStack`, as `CheckQuery`, `SessionQuery` and `Profile` were;
  - `LoginOutcome` and `PreparedInput` are sealed Freezed unions. Their cases keep their names (`LoggedIn`, `CodeSent`, `ReadyInput`, `RefusedInput`), so every call and `switch` reads as before; `notProductQr` is an extension on `RefusedInput`;
  - the constructors are unchanged, so no caller changed.
- **Found by the credential guard:** Freezed writes a `toString` that prints every field, so `AccessRequest` would have printed its password and emailed code, and `CodeSent` its challenge, in any log or error that printed one. Nothing prints them today. Both now write their own `toString`: a request names only its name and role, a sent code nothing. A test makes a request and an outcome with made-up secrets and checks none is printed. It also reads every generated `toString` in `lib/` for a password, a pass, a login code, a challenge or the phone ID, and finds none.
- **What value equality does not do:** Freezed wraps a list without copying it, so a caller that keeps the list it passed in could still change it. No caller does: the mappers and blocs build each list for the entity. History's check numbers keep their identity map, on purpose.
- **Every screenshot and flow test passes unchanged**, with no test changed to suit equality.

#### P-45 (nice): the scan session's rows are paged by hand
**Evidence:** `ScanSessionCubit.reloadRows` and `more` keep their own `loadingMore`, `rowsFailed`, `rowsRetryAt` and `nextCursor` (`scan_session_cubit.dart`), apart from `PagedLoader` (P-27). The rows are not a plain server list: each answered scan puts its row first, and later pages are merged without repeating a `ref` (found while fixing P-36).

**Proposal:** either give `PagedLoader` a merge step (a key that ends repeats, and rows put first from outside), or keep this one list by hand and say why in the code.

**Tests:**
- **normal:** pages in order after a resume;
- **edge:** a scanned row that a later page brings again is shown once;
- **worst:** a 429 on the rows is waited out, and scanning goes on meanwhile.

**✅ Fixed 2026-11-25** (the second way: kept by hand, and said why):
- **Why not `PagedLoader`:** a `PagedLoader` list belongs to the server alone, a query and its pages, each answer replacing or extending it. These rows are written by the cubit too (each answered scan first, a later page adding only rows not shown yet), and their first page comes inside the session's resume, with its own failure. A merge step and rows put first from outside would make `PagedLoader` serve this one list at the cost of every other; the rows keep its rules instead, and the cubit says so where they are paged.
- **Tests first:** TC-ARCH-074 … -076 (`session_rows_test`):
  - pages by cursor, in order, and an answered scan first;
  - a row a later page brings again shown once; no request with nothing more to read; a scan answered while Try again reloads the first page;
  - a 429 on the rows: nothing sent during the wait, scanning goes on, the same page asked once after it.
- **A bug the tests found:** Try again on the first page replaced the rows with the page. A scan answered while that page was on its way, and not yet on it, disappeared from the list (it was still counted). The reload now keeps this run's scans that the page does not hold, first.
- **The change:** that fix, and the comment where the rows are paged; final.md §10 names this one list as paged by hand.
- **Every screenshot and flow test passes unchanged.**

### Noticed for step 5 (dead code)
Checked in step 5: see P-47, P-48 and P-50. `sameSerial` turned out to be used by `parse_stack.dart`.

### Suggested order
1. **P-20 and P-21 (the two bugs), then P-22.**
2. **The shared pieces the rest builds on:**
   - P-23 and P-24 (codes and reasons), with P-25;
   - P-27 and P-28 (paging);
   - P-26 (equality).
3. **Domain and data:** P-29 … P-33.
4. **App:** P-34, P-35.
5. **Screens:** P-36, P-38 … P-41, then P-37, the split, last.
6. **P-42 and P-43** at any time.

---

## Step 5: dead code (2026-11-25)

### How it was checked
Read only. Three reviewers searched in parallel, and every finding below was then re-checked by hand at the line it cites (whole-word search over `lib/`, `test/`, `tool/` and `docs/`; generated files left out). Dart has no check for unused public members, so each name was searched for itself:
- **Dart code:** every public class, function, member, constant and parameter in `lib/`, and which files reach it: none, only its own file, only `test/` or only `tool/`;
- **material around the code:** translation keys, assets, `pubspec.yaml` packages, test fakes, fixtures and screenshots, `tool/`, `config/`, the platform folders and the docs;
- **values that never matter:** enum values, failure reasons, error codes, exception classes, routes, state fields, bloc events, branches, design tokens, and analyzer suppressions.

### What is already right (keep)

| Area | Result |
|---|---|
| Comments | No `TODO`, `FIXME` or commented-out code in `lib/`, `test/` or `tool/`. |
| Translations | Both ARB files have the same 334 keys; every key but one (P-48) is used. |
| Values | Every enum value, failure reason, `ApiErrorCodes` code and exception class is produced somewhere; every `RouteNames` and `RoutePaths` entry routes; every bloc event is sent and every public cubit method called. |
| Configuration | Every key of `config/*.json` is read by `AppConfig`; every Android and iOS resource is referenced. |
| Tests | Every fake and helper is imported; every test file has tests. |
| Suppressions | No `unused_*` ignore anywhere; the five ignores that exist hide nothing dead. |
| Kept on purpose | `ApiRoutes.all` and `ApiErrorCodes.internalError` (the lists the contract tests compare); the test seams (`now`, `random`, `PlatformServices`, `httpAdapter`); the mock-routing flavor check (`network_module.dart:33`), which guards configurations built directly; `NetworkException.message`, part of every `AppException`. |

### Findings

#### P-46 (should): packages nothing uses
**Evidence:** in `pubspec.yaml`:
- `flutter_animate` (line 18) and `path_provider` (line 34) are never imported in `lib/`, `test/` or `tool/`;
- dev: `http_mock_adapter` (line 49) is never imported (the tests use `test/fakes/scripted_adapter.dart`), and `integration_test` (line 52) has no `integration_test/` folder.

**Why:** `path_provider` is a plugin, so its native code ships in every build, while `test/core/picture_storage_test.dart:27` already forbids the calls it exists for. Unused packages also widen the supply chain and slow every `pub get`.

**Proposal:** remove the four.

**Tests:**
- **normal:** a check that every package in `pubspec.yaml` is used: runtime ones imported in `lib/`, dev ones in `test/` or `tool/`, or a known build or analysis tool;
- **edge:** `build_runner`, `freezed`, `json_serializable`, `very_good_analysis` and the icon and splash generators are recognised as used;
- **worst:** a package added and never imported fails the check; `flutter build apk --debug --flavor mock` still builds.

**✅ Fixed 2026-11-25:**
- **A correction to the "Why":** `path_provider`'s native code still ships. `flutter_secure_storage` brings its Windows part, `flutter_secure_storage_windows`, which depends on `path_provider`, so `path_provider_android` and `path_provider_foundation` are still built for Android and iOS (`.flutter-plugins-dependencies`). What the removal does: the app no longer declares a package it never uses, and that its own rule forbids it to call.
- **Tests first:** TC-ARCH-077 … -079 (`architecture/package_use_test`, with `package_use.dart`). A package counts as used only with evidence: a runtime one imported in `lib/`; a dev one imported in `test/` or `tool/`, or traced by its generated parts, an `include:`, or its own section in `pubspec.yaml`. No name is excused. On the real project the check found exactly the four packages.
- **The change:** `flutter_animate`, `path_provider`, `http_mock_adapter` and `integration_test` are out of `pubspec.yaml`. `pub get` only removed packages from the lock file (with `flutter_driver`, `flutter_shaders`, `fuchsia_remote_debug_protocol`, `process`, `sync_http` and `webdriver`, which only they needed); `path_provider` stays there as a transitive dependency. No version changed.
- **Checked:** analyze clean, every test passes, and the mock debug APK builds.

#### P-47 (nice): code nothing uses
**Evidence:**
- `lib/shared/widgets/numbered_step_row.dart`: the whole file; nothing imports it;
- `PaginatedState.isLoading` (`paginated_state.dart:42`), `ScanSessionState.loading` (`scan_session_cubit.dart:119`), `VerifyingLoader.isShown` (`verifying_view.dart:22`) and `DisplayTime.withOffset` (`display_time.dart:18`): no reference anywhere;
- `LookupState.formatsLoading` (`lookup_bloc.dart:45`): set at lines 108-116, never read; the form shows its spinner from `formats` and `formatsFailure`;
- `HistoryState.totals` (`history_bloc.dart:65`): written and carried forward (lines 217, 242, 286), but no screen reads it; History shows `chipTotals`.

**Proposal:** remove them.

**Tests:** the suites pass unchanged; a source check that each name is gone.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-080 … -082 (`architecture/unused_code_test`):
  - each piece is gone from `lib/`;
  - what the screens show still comes from where it did: History's chips count the first page, and while the formats load again the lookup form has neither formats nor a failure, so it shows its spinner, then the formats. These two passed before the change and after it;
  - no file in `lib/` or `test/` still names them.
- **The change:** the step row file and the four members are removed. `LookupState.formatsLoading` is gone; Try again still clears the failure, so the spinner shows while the formats load. `HistoryState.totals` is gone: the chips' counts (`chipTotals`) never came from it.
- **The tests that read `totals`:** `history_bloc_test` asserted it in eight places. The three that repeated a `chipTotals` check were dropped; the five others now assert `chipTotals`, which is what the screen shows. The state-equality test clears `chipTotals` instead.
- **Every screenshot and flow test passes unchanged.**

#### P-48 (nice): code kept alive only by its tests
**Evidence:**
- `Profile.canReadHistory` (`profile.dart:57`): only `test/features/profile/domain/permission_test.dart`. The `canReadHistory` the app reads is `ScanSessionCubit`'s;
- `RequestAccessState.waiting` (`request_access_cubit.dart:43`): only `access_request_test.dart`; the screen reads the three waits itself;
- `FirebaseCrashReportingService.attempts` and `.started` (`firebase_crash_reporting_service.dart:18, 22`): only its test;
- `AppColors.successOnDark` (`app_colors.dart:50`): only the token contrast test. Its comment names the Profile role badge, which now uses `success`;
- the `notProductQr` extension on `RefusedInput` (`prepared_input.dart`): only two tests; the app's `notProductQr` is the translation;
- the translation `checkedByLabel` (`app_en.arb:429`, `app_bn.arb:236`): its one use is a test that it is never shown (who made an earlier check is never sent, guide §4.2).

**Proposal:** remove each, and point its tests at what the app does: the crash test through what it reports, the privacy test through the text "Checked before by" itself.

**Tests:**
- **normal:** each rewritten test still proves the same behaviour;
- **worst:** a check that none of these names is left in `lib/`.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-083 … -085 (`architecture/test_only_code_test`):
  - what the app reads: `history:own` opens History through the route permissions, and a QR refused for its form is told as "not a product QR" (`refusedMessage`);
  - crash reporting that cannot start, started twice: both starts complete and nothing throws;
  - none of the six is left in `lib/`, each member checked in its own file (the scanner session has a `canReadHistory` of its own, which is used). Run on the old code, the check was red.
- **The change:** `Profile.canReadHistory`, `RequestAccessState.waiting`, the crash reporter's `attempts` and `started` (a private flag still starts it once), `AppColors.successOnDark`, the `notProductQr` extension and the translation `checkedByLabel` (both languages) are gone.
- **The tests, pointed at what the app does:** the permission test reads the key itself; the 429 test the code's own wait (`codeWaiting`); the crash test that a second start is harmless; the contrast test drops the colour's two rows; the QR test asserts the refused input itself; the "checked by" test looks for the text "Checked before by".
- **What a test can no longer see:** that a second start is not tried. It cost a getter only tests read, and a second try would fail silently too.
- **Stale test cases found:** TC-LOOK-047 and -092 still said "Checked before by" is shown when the server lists `count.by`. Their tests went when the backend stopped sending it (2026-11-17); the rows now describe the card as it is, with TC-UI-064.
- **Every screenshot and flow test passes unchanged.**

#### P-49 (nice): parameters no caller passes
**Evidence:** every call in `lib/` and `test/` leaves these at their default:
- the inputs: `AppTextField.secret`, `.showCounter` and `.suffix`; `AppSearchField.autofocus`; `AppOtpField.errorText`; `AppPasswordField.hint`;
- `NetworkStatusShell.settle` (`network_status_banner.dart:26`) and `VerifyingLoader.delay`;
- `ReasonChip.detail` (`verification_result_card.dart:196`), so its branch at line 234 never runs;
- `PrepareInput`'s `parser`, `normalizer` and `validator`, `LookupBloc.prepareInput`, `ParseStack`'s optional preparer, and `buildRouter(guard:)` (`app_router.dart:35`).

**Why:** each is a branch nobody runs or tests, and an option a reader has to understand.

**Proposal:** remove them and the branches they guard.

**Tests:**
- **normal:** the widgets render as before (every screenshot unchanged);
- **edge:** a password field still turns suggestions off;
- **worst:** a source check that the parameters are gone.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-086 … -088 (`architecture/unpassed_parameters_test`):
  - a text field as before: no counter unless the caller gives one;
  - secrets the keyboard does not learn: a password field is hidden, with no suggestions and no autocorrect; the emailed-code field has no autocorrect, a number keyboard and one-time-code autofill;
  - none of the 16 options is declared any more (red before the change).
- **The change:** the options are removed with what they guarded: the text field's `suffix`, `secret` and `showCounter` (no counter unless the caller gives one, as before); the search field's `autofocus`; the code field's `errorText`; the password field's `hint`; the banner's `settle` and the loader's `delay` (now fixed constants of one second and 300 ms); `ReasonChip.detail` and the line it showed; `PrepareInput`'s three parts, `LookupBloc.prepareInput` and `ParseStack`'s preparer (fixed parts now); `buildRouter(guard:)`.
- **What `secret` was for:** the manual hidden-code field, gone since lookups are by serial or QR only (backend D62). TC-SEC-014 still described that field and named a test that no longer exists; it now covers the secrets the app does take, the passwords and the emailed code, through TC-ARCH-087.
- **Every screenshot and flow test passes unchanged.**

#### P-50 (nice): duplicates and more exposure than needed
**Evidence:**
- `CheckedInput.of` (`checked_input.dart:17`) builds exactly what the constructor builds; it has three callers;
- `CrashReportingService` is registered in the locator (`register.dart:87`), but nothing reads it from there: the logger is given it directly (`error_handlers.dart`);
- `HistorySearch.maxSerialLength` (`history_search.dart:39`) is public but used only in its own file.

**Proposal:** the callers use the constructor; drop the registration; make the constant private.

**Tests:** the startup-modules test no longer expects the crash service in the locator; the suites pass.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-089 … -091 (`architecture/duplicates_exposure_test`):
  - a lookup of a serial with leading zeros shows exactly the value sent, with its way and time;
  - the core registered without crash reporting: the logger is the one handed in, and crash reporting is not in the locator; History's search still takes 64 digits and refuses 65;
  - the sources: no `CheckedInput.of`, no crash reporting in `register.dart`, the serial limit private. Red before the change (`registerCore` still required `crash`).
- **The change:**
  - `CheckedInput.of` is gone; the lookup, the scanner session and the serial stack use the constructor. Its own test, which only checked that `.of` keeps the value, went with it: TC-ARCH-089 checks the same through a lookup;
  - `registerCore` no longer takes crash reporting, and `startMonitoring` returns only the logger, which holds it: the app reaches crash reporting only through the logger. The four test set-ups that handed in a no-op reporter no longer do;
  - `HistorySearch.maxSerialLength` is private.
- **Every screenshot and flow test passes unchanged.**

#### P-51 (nice): test material nothing uses
**Evidence:**
- 21 screenshots in `test/ui/goldens/` that no test produces, all of screens removed earlier (bulk lookup, retail users, the old History list): `big_bulk`, `bulk_list`, `bulk_results`, `bulk_summary`, `details_placeholder`, `screen_add_retail` (four), `screen_added_emailed`, `screen_added_password`, `screen_bulk_*` (six), `screen_history_all`, `screen_retail_confirm`, `screen_retail_users`, `screen_retail_users_empty`;
- 5 recorded test-server answers that no test loads (`test/fixtures/staging/`): `checks_result_valid_200`, `photo_third_201`, `reports_limit1_200`, `reports_page2_200`, `stack_session_200`.

**Proposal:** delete the screenshots. For each answer, replay it in a contract test where it covers something not yet replayed; otherwise delete it.

**Tests:** a check that every screenshot is produced by a test and every recorded answer is loaded, by its literal name.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-092 … -094 (`architecture/test_material_test`, with `test_material.dart`): a screenshot counts as taken when its name is written whole, or as a written prefix with an interpolated suffix (`'bn'` and `'${name}_login'`); a recorded answer when its file name is written. Comments do not count. On the real tests it found exactly the 21 screenshots and the 5 answers.
- **The screenshots:** the 21 are deleted.
- **The answers:** each covered something not yet replayed, so each is now replayed through the whole app:
  - `checks_result_valid_200`: History filtered to valid lists the one real check, and the chips still count every result (TC-STG-026);
  - `photo_third_201`: a third photo is taken and shown as "Photo 3", numbered by the server (TC-STG-043);
  - `reports_limit1_200` and `reports_page2_200`: My reports over two real pages, asked by the cursor, each report once (TC-STG-044);
  - `stack_session_200`: a saved session that is a serial stack starts a new scanner session (TC-STG-039).
- **Every other screenshot still matches.**

#### P-52 (nice): the staging tool
**Evidence:** `tool/staging_check/staging_check.dart`:
- writes `'lookups/sessions/$id/end'` (line 1898), `'auth/logout'` (1906) and `'auth/refresh'` (1916) as text, where `ApiRoutes` has all three; R20 checks only `lib/`;
- its header (lines 8-9) lists 10 steps, while its switch also runs `lengths`, `signup-probe`, `signup-code`, `signup`, `password-probe`, `serial-probe`, `backend-probe` and `history-days`.

**Proposal:** use `ApiRoutes` and list every step.

**Tests:** R20 extended to `tool/`: no API path written as text.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-095 … -097 (`architecture/api_path_literals_test`, with `api_path_literals.dart`). A quoted text that is a route's whole template, an `{id}` written as any interpolation, counts as a path wherever it stands, inside another string's interpolation too; a message that only names a path does not. It reads `tool/` and `lib/` (but `api_routes.dart`, and generated parts, whose texts are JSON keys). The header test holds the tool's header, its usage text and its switch to the same steps.
- **More than the audit listed:** the check found eight paths written by hand, not three:
  - in the staging tool, a fourth: a request counter comparing a path to `'checks'` (line 704);
  - in the app, the Postman mock routing (`core/network/demo/postman_mock_routing.dart`) compared requests to `'lookups'`, `'checks'` and `'auth/verify-phone'`, and rewrote a session's path by hand.
- **The change:** all eight use `ApiRoutes` (the session rewrite uses `ApiRoutes.session` and `ApiRoutes.endSession`). The header lists the 18 steps, as the usage text does. The mock routing's patterns for session and photo IDs stay: a route template does not match an ID.
- **Checked:** analyze compiles the tool; the mock routing's own tests and every other test pass. The tool talks to the test server and is not run here.

#### P-53 (nice): leftovers in the tree
**Evidence:**
- empty folders on disk (not in git): `lib/features/incidents/presentation/widgets/` and `lib/features/retail_users/presentation/screens/`;
- `devtools_options.yaml`, untracked, holding only the DevTools default;
- `docs/test-cases/15-ui.md:278` places `BulkSummaryCard` in `bulk_results_view.dart`, which no longer exists.

**Proposal:** remove the folders; ignore `devtools_options.yaml` in `.gitignore`; correct the test-case line.

**Left as they are:**
- the user's own files that git already ignores: the `bugreport-*.zip` files and `postman/` at the root, and `test/ui/failures/`;
- the dated reports (`docs/*-2026-11-*.md`) and this audit's earlier steps, which keep the paths of their day;
- iOS `RunnerTests.swift` (Flutter's empty template test): for the build-and-release step, as removing it needs Xcode.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-098 … -100 (`architecture/tree_leftovers_test`): no empty folder in `lib/`, `test/` or `tool/`, and `devtools_options.yaml` ignored; every `.dart` file a test case names exists (but one a case names to say it is gone); every screenshot a test case names is in `test/ui/goldens/` (Figma's reference pictures left out). All red before the change.
- **The change:** the two empty folders are removed; `.gitignore` ignores `devtools_options.yaml`; the components inventory says `BulkSummaryCard` went with bulk lookup and names the scanner session's summary instead.
- **More than the audit listed:** 19 UI test cases (TC-UI-069 … -071, -101 … -106, -113, -121 … -129) still said ✅ for bulk lookup, everyone's checks and retail-user administration, which the 2026-11-16 baseline removed. Their tests were gone; each named a screenshot P-51 deleted because nothing took it. They are retired as BULK's and RTL's were: taken out, named once in a note with what covers the scanner summary now, their IDs not reused. The UI area goes from 183 cases to 164 (150 automated), the total from 1,076 to 1,060. Two notes on the bulk screens are marked as history; the test plan's log of past defects keeps its rows.
- **Every test passes, screenshots included.**

**Step 5 is done:** P-46 … P-53 are all fixed.

### Suggested order
1. **P-46** first: it ships native code no one uses.
2. **The app's own code:** P-47 … P-50.
3. **P-51 … P-53** at any time.

---

## Step 6: comments (2026-11-26)

### How it was checked
Read only. Three reviewers searched in parallel, and every finding below was then re-checked by hand at the line it cites. Steps 2 to 5 renamed and removed much of the code, and the 2026-11-16 baseline retired whole features (bulk lookup, retail-user administration, hidden-code input, everyone's checks), so the review looked for comments that still describe them:
- **in `lib/`:** names a comment mentions that no longer exist, comments the code next to them contradicts, counts and lists, and claims made with an audit finding;
- **in `test/`:** the test-case IDs tests cite against the IDs `docs/test-cases/` defines (ranges expanded, IDs built from data tables resolved), headers, and comments the assertions next to them contradict;
- **outside Dart:** `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`, CI, Android and iOS configuration, `tool/`, `README.md` and `AGENTS.md`.

Already enforced, so not checked again: every citation in `lib/`, `test/`, `tool/`, `android/` and `ios/` resolves (`doc_references_test`, P-11 and P-16), and the `comment_references` lint (on through very_good_analysis 10.2.0) catches every `[bracketed]` name that dangles.

### What is already right (keep)

| Area | Result |
|---|---|
| Names | No `[bracketed]` name dangles. None of the names steps 2 to 5 renamed or removed is left in a `lib/` comment. |
| Words | Prose says "pass" for the access and refresh tokens everywhere; "token" means a design token. |
| Numbers | Counts and figures in comments match the code: the 23 routes, the three tabs, the limits, the durations, the photo sizes, the Bangladesh day. |
| Audit claims | The claims comments make with P-12 … P-50 still hold. |
| Platforms | The Android and iOS permission strings match what the app does (the camera for QR codes and report photos, the photo library); no template TODO is left. |
| Tests | The fakes and the flow harness name no removed code; no two tests in a file have the same name. |

### Findings

#### P-54 (should): citations the check never reads
**Evidence:** `doc_references_test` reads `lib/`, `test/`, `tool/`, `android/` and `ios/` only (`readSources`, `doc_references.dart:240`). Outside them, sections that no longer exist are cited:
- `l10n.yaml:7`: "final.md Section 20.3" (§20 has 20.0 … 20.2). The comment also says missing Bangla texts fall back to English, while final.md §16 and `arb_completeness_test` require every one;
- `.github/workflows/ci.yml:37` and `docs/test-cases/11-security.md` (TC-SEC-024 … -026): "final.md §12.1 Supply chain" (§12 has no subsections);
- `analysis_options.yaml:14`: "final.md 5.1" (§5 has none);
- `AGENTS.md:33`: "full branch coverage per `final.md`": final.md has no such rule.

Each is a number of `final.md` v1.6 (`docs/archive/app-architecture-1.6.md`).

**Proposal:** cite the current section, or drop the citation; extend the check to the root YAML files, CI, `README.md`, `AGENTS.md` and `docs/test-cases/`.

**Tests:**
- **normal:** the real files resolve;
- **edge:** a YAML comment and a Markdown table row are read;
- **worst:** a stale section in each kind of file is reported with its line.

**✅ Fixed 2026-11-26** (with `docs/test-cases/` split off as P-60, as decided):
- **Tests first:** TC-ARCH-101 … -103 (`architecture/citations_outside_code_test`): the root YAML files, CI, `README.md` and `AGENTS.md` are read and resolve; a YAML `#` comment is read but a `#` inside a value is not, every Markdown line is, "Guide" counts in any case, and a number right after a document's name (`final.md 5.1`) is a citation while a date is not; a stale section in each kind is reported with its line.
- **The checker** (`doc_references.dart`) reads YAML and Markdown, matches the documents' names in any case, and reads a bare number after a name.
- **Corrected:** `l10n.yaml` (final.md §16: every English text has a Bangla one); `ci.yml` and TC-SEC-024 … -026 (the scan has no section in final.md: they cite the test plan's §12, where its result is kept); `analysis_options.yaml` (§3: small interfaces); `AGENTS.md` (the coverage aim kept, the citation of final.md dropped: final.md has no such rule).
- **Found by the stricter reading, in the code:** eight citations P-11 missed because they were written `final.md 6.6`, lower case or "Audit 4.2": `dio_session_service.dart`, `app_password_field.dart` (v1.6 §6.6 → §6), `check.dart`, `lookup_bloc.dart` (§13.1.5, §8.4 → §13.1), `report.dart`, `photo_limit_test.dart` (§13.5.4, §13.5.2 → §13.5), `text_limits.dart` (its "section 3.9" is the guide's), `lookup_edge_flow_test.dart` ("Audit 4.2" → "UI audit 2026-11-22, 4.2").
- **Every test passes.**

#### P-55 (should): test cases and tests that do not point at each other
**Evidence:** of the 932 automated (✅) test cases:
- **92 are cited by no test** (105 by their literal text; 13 are cited through IDs built from data tables, such as `'TC-AUTH-$id'`). Among them every case from TC-MIG-001 to -029, and 17 AUTH, 12 LOOK, 12 REP, 10 HIST, 6 SESS, 6 ERR, 4 SEC, 3 NAV, 2 PROF, 2 STG and 1 ROLE case. Fourteen test files cite no ID at all (`login_screen_test`, `route_guard_test`, `main_shell_test`, `lookup_bloc_test` and others);
- **5 are cited only by another file** than the one their row names (TC-AUTH-007, TC-HIST-002, TC-LOOK-002, TC-REP-001, TC-REP-006);
- **6 name no test file** (TC-MIG-030, TC-PROF-020, -021, and TC-SEC-024 … -026, which name `ci.yml`).

The other way round:
- **25 IDs tests cite are not defined:** ranges that still span retired cases (`TC-UI-056 … -074`, `-087 … -113` and `-114 … -133` take in the 19 UI cases P-53 retired; `TC-LOOK-023 … -042` and `-094 … -101` take in hidden-code cases);
- **10 manual (✋) cases are cited as if automated** (for example TC-PROF-002 and -006 by name);
- **two IDs lack their `TC-`:** `'MIG-031 …'` (`mobile_migration_flow_test.dart:330`) and "NFR-004" in `profile_a11y_flow_test.dart:7`.

**Why:** a ✅ row says a test proves the case. When nothing names the case, nobody can tell which test that is, and a deleted test leaves the row claiming it passes (as P-53 found for 19 cases).

**Proposal:** cite each automated case in the test that proves it, or correct its file or its status; narrow the ranges to defined IDs; add the missing prefixes. A check keeps it so.

**Tests:**
- **normal:** every ✅ row's ID is cited by the file it names, and every ID a test cites is defined;
- **edge:** ranges, IDs over wrapped comment lines and IDs built from a data table are read;
- **worst:** a ✅ row no test cites, an undefined ID, a ✋ row cited as automated and an ID without `TC-` are each reported.

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-104 … -106 (`architecture/traceability_test`, with `traceability.dart`). A test cites a case by its ID in a name or a comment, a list, a range over wrapped lines, or an ID it builds from a data table; a bare number belongs to the last area named. Every ✅ case must be cited by a file its Auto cell names (a test, or the CI workflow); every ID a test cites must be an automated case; every ID needs its `TC-`. On the real files it found 141 problems.
- **Cited:** 87 cases had a test that proves them but did not name them. Each test now carries the case's ID and title in a comment right above it (97 comments: ten cases are proved in two places) (for example `// TC-AUTH-001: Email is checked before sending.` above `login_screen_test`'s "nothing is sent without a valid email").
- **Retired, as P-53's:** six cases described removed features: TC-AUTH-022 and -083 (Request access before the baseline, sending nothing to the backend), TC-HIST-009, -042, -043 and TC-ROLE-015 (everyone's checks, `history:all`). TC-LOOK-037 (65 characters in the hidden-code field) joins the hidden-code cases withdrawn in `04-lookup.md`. Each file names its retired IDs once; none is reused.
- **Not ✅ after all:** four cases no test proves are now ⏳ (to automate), each saying why: TC-SEC-004 (no test reads the route locations), TC-AUTH-025 and -084 (the "No email app" and "No phone app" messages), TC-AUTH-050 (an old code after a resend: TC-AUTH-049 checks only the new one).
- **Corrected rows:** TC-PROF-002 and -006 have tests named after them and are ✅ (the mail app on a phone stays ✋ for PROF-002); TC-LOOK-002, -054 and TC-MIG-031 name the file that tests them (TC-LOOK-054 no longer mentions the hidden code); TC-MIG-030 names its suites; TC-PROF-020 and -021 were right (a folder with a digit in its name).
- **Ranges and prefixes:** the ranges that spanned retired or manual cases are narrowed (`components_feature_test`, `screens_verify_history_test`, `screens_reports_profile_test`, `device_a11y_flow_test`, `language_flow_test`, `step7_scan_test`, `checked_input_test`, `result_screen_flow_test`; the input-boundaries group relies on its table's IDs); `'MIG-031'` and "NFR-004" have their `TC-`. With them, P-57's headers for the three UI files and `device_a11y_flow_test` are corrected; `history_contract_test`'s "scope only when all" is now "never a scope".
- **The counts, recounted from the files:** 1,059 cases (1,063 before: 7 retired or withdrawn, 3 added); 929 automated (935 before), 4 to automate, 126 manual (128 before).
- **A rule** in the test-cases README: a ✅ case names its test, the test cites its ID.
- **Every test passes.**

#### P-56 (should): stale comments in `lib/`
**Evidence:**
- `history_api_service.dart:29-30`: a broken sentence ("…and so is / No scope parameter is supported."), left when the "everyone's checks" scope went;
- `api_client.dart:105-106`: `DioFactory` "builds the two Dio instances … the renewal one without [interceptors]". It returns options only, and the renewal client has the mock-routing and logging interceptors (`network_module.dart`);
- `app_text_field.dart:53-54`: the focus node serves "the scanner's 'Enter manually'", which no longer exists;
- `profile_cubit.dart:29-30`: "read by the router guard and `PermissionGate`". `PermissionGate` was never built;
- `scan_session.dart:72`: "`GET scan-sessions`". The route is `GET lookups/sessions`;
- `lookup_result_screen.dart:145-146`: "a hidden code stays masked". Hidden-code input is gone;
- `app_search_field.dart:7`: used by "Retail users". That screen is gone; the users are History and the two pickers;
- `route_paths.dart:1` and `route_names.dart:1-2`: paths are used "only inside `app/router/`". `main_shell.dart` reads them too;
- `secure_storage_service.dart:1-2, 9`: storage "for the phone ID and the two passes" and "keys used in secure storage". The scanner session's ID is stored there too, under a key `ActiveScanStore` makes;
- `app_colors.dart:11-12`: `onPrimaryFaint` decorates "the Scan card's QR corner". There is no Scan card; its one use is the Check header;
- `app_button.dart:71-72`: a screen reader hears "Checking 3 items…", a text of bulk lookup;
- `console_logger_service.dart:11-12`: `printing` is set by "`bootstrap`". It is set by `startMonitoring` (P-35, P-50);
- `api_data.dart:16-17`: `guard` reports "`answer_shape`". The reason is `CoreReason.answerShape`;
- `app_exception.dart:40`: `ValidationException` is "400 / 413 / 415 … an app defect, logged". Since P-33 the use cases also give it for input refused on the phone;
- `result_entry_cards.dart:72-75`: a list with an item cut out ("the serial's digits and length, and / scanning the QR code…");
- `event_transformers.dart:7-8`: quotes final.md §8 as "debounce 400 ms + restartable". §8 says only that the search is debounced; the 400 ms is the callers'.

**Proposal:** correct each to what the code does.

**Tests:** a source check that no `lib/` comment names `PermissionGate`, "Enter manually", "hidden code", "Retail users", "Scan card", "scan-sessions" or "answer_shape".

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-107 … -109 (`architecture/stale_comments_test`): the corrected comments name what is there now; two uses stay allowed ("the hidden code as the API sends it", for the masked code an item carries, and the retail users feature's own section in `register.dart`), so the check bans the stale phrases, not the words; none of the 17 phrases is left in a `lib/` comment. Red before the change on all 17.
- **The change:** each comment says what the code does: History sends no scope at all; `DioFactory` gives the options both clients start from; the focus node is the Check tab's; the profile is read by the router, the shell and the screens; the route is `GET lookups/sessions`; the support email carries a serial or a QR value; the search field serves History and the two pickers; route paths are read by the router and the shell's tabs; secure storage also holds a scanner session's ID under `ActiveScanStore`'s key; `onPrimaryFaint` is the honeycomb only; the button's spoken label has no bulk-lookup example; `startMonitoring` turns printing on; `guard` reports `CoreReason.answerShape`; `ValidationException` is also the phone's own refusal; the hints are a serial's digits and the QR; the 400 ms is the callers'.
- **Every test passes.**

#### P-57 (should): stale comments and headers in `test/`
**Evidence:**
- `security_flow_test.dart:15-16`: "a whole session: … a hidden-code lookup … a retail user added". It looks up a serial and adds no retail user;
- headers that name retired areas or span retired cases: `lookup_flow_test.dart:7-8` ("LOOK, BULK", `05-bulk.md`); `reports_retail_flow_test.dart:7` ("REP and RTL", `08-retail-users.md`); `components_feature_test.dart:21-23` ("the bulk views"), `screens_verify_history_test.dart:27-29` ("Bulk lookup") and `screens_reports_profile_test.dart:16-19` ("Retail users, Add retail user"); `device_a11y_flow_test.dart:12-14` places TC-UI-011 in `12-device-a11y-perf.md` (it is in `15-ui.md`);
- comments that claim more than the test asserts: `screens_verify_history_test.dart:141` ("the hidden code's tag": only the serial's is checked), `history_flow_test.dart:186-191` ("the name on every row is the official's": only "Checked by " is), `input_preparation_test.dart:119-120` (a range naming cases its table does not have);
- `test/fakes/roles.dart:1`: "the 7 role profiles". It defines 9;
- screen labels still say "Bulk lookup" for the serial stack (`device_a11y_flow_test.dart:73, 75`, `consistency_fit_test.dart:281, 328`).

**Proposal:** correct each; the ranges with P-55.

**Tests:** P-55's check covers the IDs; a source check that no test header names `05-bulk.md` or `08-retail-users.md`.

**✅ Fixed 2026-11-26** (with P-55, which corrected the three UI headers, `device_a11y_flow_test`'s and the input-boundaries range):
- **Tests first:** TC-ARCH-110 … -112 (`architecture/stale_test_comments_test`): each corrected comment says what its test does; the serial stack's labels name it; no test names a retired area's file, the hidden-code lookup, a retail user added, the old count, or "Bulk lookup" as a label. Red before the change.
- **The change:** `security_flow_test`'s whole session is described as it runs (an access request, a login with a code, a serial lookup, a password change); `lookup_flow_test` covers LOOK and ERR, `reports_retail_flow_test` REP with the retail user picker; the History flow says what it checks (each row says who checked it; the server sends one's own), as the fake backend's officials are the Postman examples', not the role's; the verify screen's field shows the serial's #, a hidden code never being typed; `roles.dart` names the roles of `docs/USER.md` and the test variants, without a count; the device and fit tests' labels say "Serial stack".
- **Every test passes.**

#### P-58 (should): docs that mislead
**Evidence:**
- `README.md:27`: the staging flavor is the test server's client "`demo-pharma`". `config/staging.json` is `ziska-test` (final.md §17);
- `README.md:20-33`: each flavor has its own app ID, and the commands use `--flavor`. That holds on Android only: iOS has one scheme (`Runner.xcscheme`) and no flavors;
- `AGENTS.md:37`: "No commits exist yet";
- test cases that still describe retired features: TC-E2E-001 (a supervisor's day adds a retail user), TC-LOOK-037 ("Paste 65 characters into Hidden code"), TC-LOOK-100 ("from a Bulk lookup row") and TC-NFR-018 (TalkBack on Bulk lookup and Retail users).

**Proposal:** correct the README and AGENTS.md (iOS flavors stay a build-and-release item); rewrite the four cases to the app as it is.

**Tests:** P-54's extended check reads README and AGENTS.md; a check that no test case names Bulk lookup, Retail users or Hidden code as a screen or field.

**✅ Fixed 2026-11-26.** Read row by row, the four cases were many more: the same retired screens stood in 49 case rows, four rows of the request matrix, one of the component table and four of the test plan's roles. TC-LOOK-037 had already been withdrawn with P-55.
- **Tests first:** TC-ARCH-113 … -115 (`architecture/stale_test_cases_test`):
  - the README names the client `ziska-test` and says iOS has no flavors; AGENTS.md has no "No commits exist yet"; each rewritten case says what its test does;
  - nine rows (and this check's own two) keep a retired name on purpose, to say the feature is gone or that the backend still sends it (a hidden code's format, an old check's way, `history:all` granting nothing), and each is checked to still say so; a role with `item:bulk_lookup` only is no retired feature;
  - no case row, request matrix row, component row or role row names bulk lookup, the retail users screens, adding a retail user, everyone's checks or a hidden code typed, and no test is named after them or goes to `/home/bulk-lookup`.
  Red before the change.
- **The change:**
  - **README:** the staging client is `ziska-test`; iOS has one scheme and no flavors, so it runs without `--flavor` (iOS flavors stay a build-and-release item). **AGENTS.md:** "No commits exist yet" removed. **Test plan:** the staging client; the roles of §7 as `test/fakes/roles.dart` has them (no `history:all`; Scanner mode and Serial stack for `item:bulk_lookup`; own checks only).
  - **Automated cases rewritten to their tests:** ROLE-010, -013, -016, -018, -020; NAV-010, -011, -014, -018; LOOK-054, -089, -096, -098 … -100; HIST-014; ERR-015, -037; SEC-002, -007, -013; NFR-011, -013 … -017; E2E-001 … -005; UI-011, -111, -143. Each now lists the screens and requests its test uses (the device tour, for one, opens the serial stack and scanner mode). Five said more than their tests do: E2E-005 expected a cleared field, and the test checks the serial is kept; UI-011 named five screens, and the test checks My reports and History; SEC-013 named Set a new password, which the test does not open, and left out Request access, which it does; LOOK-099's email carried a masked hidden code, and the test checks the reference and the serial; ERR-015 named the bulk list's **Send again**, on a screen that is gone.
  - **The request matrix** loses the three retail-administration requests the app no longer has (`GET retail-roles`, `POST retail-users`, its password), and `POST lookups/bulk` is `POST lookups/serials`. The matrix test never ran them.
  - **Manual cases:** ROLE-019, SEC-008, -010, -012, NFR-005, -007, -018, -021, -022, -024, -027 and E2E-010, -013 describe the serial stack, the picker and the portal. **TC-E2E-011 is retired:** it handed over a password after adding a retail user in the app, which only the office portal does now. Its checklist entry went with it.
  - **The tests:** the tile label `'bulk'` is `'scanner'`; TC-ROLE-004, -013 and -016 are named for what they check; TC-NAV-014 goes to `/home/serial-stack`, a route the app has (the retired `/home/bulk-lookup` proved nothing).
  - **Totals:** E2E 15; ARCH 115; overall 1,067.
- **Every test passes.**
- **Left for P-61:** the manual checklist's own sections for the retired screens, and the test plan's other tables.

#### P-59 (nice): small notes
- `pubspec.yaml:47`: `image` is pinned "for the development-only QR-sheet generator". The QR sheet imports only `pdf`; `image`'s user is `tool/staging_check`;
- `ci.yml:48-49`: an accepted finding "goes in `osv-scanner.toml`", which does not exist (an instruction, but it reads as if the file were there);
- comments that repeat the line below: `verifying_view.dart:22`, `gradient_header.dart:21`, `app_radius.dart:3`, `api_routes.dart:1`;
- "for tests" on code the app uses: `AppConfig.fromValues` (`app_config.dart:48`, called by `fromEnvironment`) and `shrink` (`image_picker_photo_service.dart:50`, called by `prepare`);
- three imprecisions: `retryAfter` is also `null` when the header cannot be read (`app_exception.dart:153`); the interceptor order given is the main client's only (`network_module.dart:21-22`); the screens that use `NavyAppBar` leave out scanner mode (`navy_app_bar.dart:5-6`).

**✅ Fixed 2026-11-26:**
- **Tests first:** TC-ARCH-116 … -118 (`architecture/comment_notes_test`): each note says what is there; `fromValues` and `shrink` are not said to be for tests, while `buildNetwork`'s adapter, which only tests set, still is; the four notes that repeated their line are gone. Red before the change.
- **The change:**
  - `image` is for `tool/staging_check`'s test photos (pdf 3.12 itself takes image up to 5.0, so the pin is not pdf's; the version is unchanged);
  - CI says no scan finding is accepted yet, and how to create `osv-scanner.toml` for one;
  - the loader's `start` says it shows the loader after `delay` unless `stop` comes first;
  - `GradientHeader`'s class doc says the subtitle and the back button are optional, so `onBack` needs no note of its own; `AppRadius` says its unit and what `pill` does; `ApiMethod`'s note is gone;
  - `fromValues` is the configuration from given values (the build's or a test's), and `shrink` the work of `prepare`;
  - `retryAfter` is also `null` when the header cannot be read or is past;
  - `buildNetwork` gives both clients' interceptors, the refresh client having no auth;
  - `NavyAppBar` lists Scanner mode, and the Serial stack by its title (Session checks is the History screen with its own title).
- **Every test passes.**

#### P-60 (should): the test cases cite final.md's old numbering
**Evidence:** found while fixing P-54. Read with the same checker, the test-case documents and the test plan hold 655 citations of sections final.md no longer has: 643 in `docs/test-cases/` (01-auth 118, 04-lookup 93, 15-ui 69, 02-session 62, README 53, 07-reports 46, 10-errors-network 42, 06-history 39, 03-roles-nav 37, 11-security 30, 13-e2e 17, 09-profile 12, 12-device 12, 14-exploratory 8, 16-mobile-migration 4, 17-test-server 1) and 12 in `docs/test-plan.md` (its §10 title cites "final.md §18.3"). Nearly every "Source" cell cites a number of `final.md` v1.6 (`§13.1.4`, `§9.4`, `§12.1`): P-11 renumbered the code's comments only.

**Why:** a case's source is where its expected result comes from (test-cases README, rule 1). A source that leads nowhere cannot be checked against the spec.

**Proposal:** move each citation to the current section, by the v1.6 heading's title (`docs/archive/app-architecture-1.6.md`) where it maps, by hand where it does not; then add `docs/test-cases/` and the test plan to the citation check.

**Tests:**
- **normal:** every citation in the test cases and the test plan resolves;
- **edge:** a Source cell citing two documents ("§13.1; Guide §4.2"), and a range;
- **worst:** a v1.6 section in a test case is reported with its file and line.

**✅ Fixed 2026-11-26.** 648 citations led nowhere when the fix began (655 when P-54 counted them; P-58 had rewritten some of the rows since).
- **Tests first:** TC-ARCH-119 … -121 (`architecture/doc_references_test`):
  - every citation in `docs/test-cases/` and the test plan resolves; the Profile rows do not cite §13.8 nor the Request access rows §13.9, the two numbers v1.6 gave them, which the current final.md still has for other subjects;
  - in a table each cell starts again from final.md; `test-plan §N` is the test plan and `README §N` the cases README, a new document of the check;
  - a v1.6 section, an old number after a guide cell, and a section the plan or the README lacks are each reported with file and line.
  Red before the change.
- **The change:**
  - **558 lines moved by a script** that reads them as the check does. A v1.6 subsection becomes the current section holding it (§6.2 → §6, §13.1.4 → §13.1, §9.3.1 → §9, §15.4 → §15), and repeats in a cell collapse (`§6.1–6.2, §6.6` → `§6`). Four numbers that still exist but changed subject were moved by what the row is about: §13.8 (Profile) → §13.7, except TC-AUTH-121, which already meant access requests; §13.9 (Request access) → §13.8; §13.2 (bulk) → §13.3 for the two serial stack rows; §20.2 → §20.1.
  - **By hand:**
    - v1.6 §18.3 named an acceptance check (`§18.3 Login`); the current §18 has no such list, so the 29 citations are `test plan §10, Login`, the table that kept them;
    - eleven `audit N.N` are `UI audit 2026-11-22, N.N`;
    - three final.md sections written after the guide name final.md;
    - the test plan's references to itself are `test plan §N`, and the cases README's `README §N`;
    - the test plan's scope no longer sends the access request form to v1.6's "future" §20.4 (it is built), and its Spec row names final.md v2.0;
    - the lookup file's Certificate section says it is withdrawn, not "blocked until built"; the offline banner's says it was built on 2026-11-19.
- **Every test passes.**
- **Left for P-61:** the cases README's coverage rows for the certificate and bulk lookup still cite §13.2 and §13.3, which resolve but now mean scanner sessions and serial stacks.

#### P-61 (should): the manual checklist and the test plan still walk retired screens
**Evidence:** found while fixing P-58, whose check reads the case rows only.
- `docs/manual-test-checklist.md`, sections A12 "Bulk lookup" (line 439), A14 "Retail users" (488), C5 "Bulk lookup" (1129), C8 "Retail users" (1183);
- the checklist's steps for cases P-58 rewrote: TC-NFR-005, -007, -018, -021, -022, -024, -027, TC-SEC-008, -010, TC-ROLE-019, TC-E2E-013;
- `docs/test-plan.md`:
  - §1's scope lists "bulk" and "retail users" as build steps;
  - §4.1's mock table answers `POST lookups/bulk` and `GET retail-roles`, which the app no longer sends;
  - §5 makes "bulk" and "retail users" P2 features;
- `docs/test-cases/README.md`'s coverage table rows "Bulk building", "Bulk sending and results" and "Add retail user", which cite retired BULK and RTL IDs.

**Why:** a tester following the checklist looks for screens the app does not have, and the checklist disagrees with its own cases.

**Proposal:**
- rewrite the checklist's steps to the cases as P-58 left them;
- replace A12, A14, C5 and C8 with the serial stack, scanner mode and the picker, or retire them;
- correct §1, §4.1 (against the mock as it answers now) and §5;
- move the coverage rows to the TC-MIG cases that replaced them;
- extend P-58's check to the checklist.

**Tests:**
- **normal:** each checklist entry names the screens its case row names;
- **edge:** the retired-case notes keep their names;
- **worst:** no checklist step opens a retired screen.

**✅ Fixed 2026-11-29.** Widened by the user's choice to the test plan's traceability (§9, §10): it cited retired cases (HIST-009, -042, -043, LOOK-037, ROLE-015, AUTH-022, -083), and its State counts had drifted from the rows ("2. Logging in" claimed 65 ✅, 19 ✋; the rows gave 67 ✅, 12 ✋, 3 ⏳).
- **Tests first:**
  - TC-ARCH-122 … -124 (`architecture/manual_checklist_test`, on the new `architecture/case_tables`):
    - each ✋ case has one checklist entry with its row's title and priority, and each entry is a ✋ case or one of two automated cases kept for their phone part (TC-PROF-002, the mail app; TC-AUTH-095, the test server's logins);
    - the header counts each session, and each State cell of §9 and §10 counts its cases' states;
    - a range over a case that is gone counts it in no state, and a note in parentheses or a charter is no case;
    - no case cited by §9, §10 or the README coverage is gone, and no checklist heading stands over nothing.
  - P-58's TC-ARCH-115 now also reads every checklist line but its migration note, and the test plan's §1, §4, §5, §9 and §10.
  - Red before the change.
- **The change:**
  - **Checklist:**
    - 14 entries walk the app as their rows do: the serial stack (50 serials; on the mock, the "recorded, but not shown" message is correct, as the mock answers its three-serial example), scanner mode, Request access, Change password, and the tiles that appear;
    - 15 titles are their rows';
    - the empty A12, A14, C5 and C8 are gone;
    - TC-PROF-006 left (automated);
    - TC-PROF-032, -034 and TC-ERR-036 are entries in A4 and A15, not a side table;
    - the equipment no longer names BULK-036 or TC-E2E-011;
    - the header counts 118 cases (116 ✋ and the two), 9 charters and nothing blocked, by session 69 / 4 / 45 / 9, and the test server is up.
  - **Test plan:**
    - §1 names the build guide's eight steps as they are;
    - §4.1 points at `docs/postman-mock-setup.md` for what the mock build picks, and its table is checked against the collection (no `lookups/bulk` or `retail-roles`; `lookups/serials` and `lookups/sessions`; History's first page, not an empty one; a lookup's result by the value's last digit);
    - §4.2 has no hidden code, §4.3 cites final.md §20, and §5's P2 is scanner mode and serial stacks, history, reports, the retail user picker and profile;
    - §9 step 4a and step 6 are corrected, and §10's Bulk and Retail users rows are named for what replaced them;
    - every cell holding a retired case is written again without it, and every State cell is recounted.
  - **Cases README §6:** the certificate, bulk building, bulk sending, add retail user and first-password rows give way to one row for many items (MIG-012 … -028, -031), named once in a note; retired IDs leave the other rows, and the stale ⛔ notes go.
- **Every test passes.**

### Suggested order
1. **P-54 and P-55** first: they add the checks that keep the rest honest.
2. **P-56 … P-58**, and **P-60** (a large docs change, best on its own).
3. **P-59** at any time; **P-61** after P-58.

---

## Step 7: security (2026-12-01)

### How it was checked
Read only, in eight passes, one area at a time:
1. secrets, configuration and CI (`config/`, `.gitignore`, `ci.yml`, a search of the whole git history for passwords, keys and passes);
2. the network layer (`core/network/`, `app/di/network_module.dart`, `AppConfig`);
3. storage on the phone (secure storage, preferences, the phone ID);
4. the Android and iOS projects (manifest, network security, backup rules, Gradle signing, `Info.plist`);
5. logging and crash reports (`core/services/logging/`, `monitoring/`, `error_handlers.dart`);
6. input from outside (QR values, launched links, picked photos, product pictures);
7. dependencies (`pubspec.yaml`, `pubspec.lock`, the OSV scan);
8. tools, fixtures and docs (`tool/`, `test/staging/`, the Postman files).

Already covered by TC-SEC-001 … -039, so read but not tested again: HTTPS only, secrets never logged, passes only where they belong, no cookies, only `mailto:` and `tel:` opened, QR safety, picture isolation, crash report content.

**Second round (2026-12-01), one pass at a time:** A0 re-checks P-62 … P-71 against the code; A1 the login and session logic; A2 the network behaviour; A3 where hidden codes and personal data go; A4 the platform as built (merged manifest, release settings); A5 device integrity. New findings are P-72 onwards.
- **A0 (done):** all ten still hold, with the same evidence and severity. Also confirmed, so no finding: `POSTMAN_MOCK_ROUTING` is refused outside the mock build (`AppConfig`); bug reports, `/firebase/`, `/build/`, the keystore and `key.properties` are ignored and untracked; the Postman environments in `docs/protectb-api/` hold no password or code; the copy buttons copy only a request reference and the WeChat ID.
- **A1 (done): login and session.** Already right: one renewal at a time; a generation counter, so a late renewal or code answer never revives a login that ended; a spent refresh pass is never sent again, and goes only to `auth/refresh` on the renewal client (no auth interceptor); a 401 to an older login's pass never ends the login of now, and `keepSessionOn401` is set on `me/password` only; logout deletes the passes whatever the answer and keeps the phone ID; codes and passwords are checked in the use cases before anything is sent, and 429 waits are shown; the logging interceptor writes the method, path, status and `request_id` only; `flutter_secure_storage` 11.2.0 with `first_unlock_this_device` on iOS. Findings: P-72 … P-74.
- **A2 (done): network behaviour.** No new finding. Already right: `API_BASE_URL` must be `https://` and the host alone, with no path, query, user or placeholder, and the slug is checked too (`AppConfig`); every request has timeouts (connect 15 s, send 60 s, receive 30 s, `DioFactory`); Dart's `HttpClient` ignores the phone's proxy setting and nothing bypasses a certificate check, so a refused certificate or handshake is the generic "not sent" error; no retry loops: one retry after a renewal only, and a 429 is a countdown, never a repeat; a body that is not the envelope (a proxy's page) becomes a typed error by its status, and its text is never shown; the only headers are `Authorization` (main client only) and the content type or length, with no device details; product pictures load over `https://` only (`pictureAddress`), never through the API client (so never with the pass), resized before decoding and kept in memory only; the Postman mock routing exists in the mock build only. Still open from the first round: redirects (P-69, fixed the same day) and pinning (P-70, decided: none).
- **A3 (done): hidden codes and personal data.** Already right: API paths hold only session and report IDs, values go in POST bodies, and the log line has the path without the query; app route paths hold no values, the email passes between the password screens as an in-memory `extra`, and there is no state restoration; the phone keeps only the phone ID, the two passes and the active scan session's ID (`ActiveScanStores`, per official, cleared at logout) in secure storage, and the language in preferences, with no files, database or cache; every log line holds error types, request IDs and statuses, and `AppException.toString` leaves the server's message out; crash reports get `ReportedError` (type, code, status, reference) and the stack, and the global handlers pass the error object, never its text; the app never asks for the hidden code, the API sends it masked, and retail users' emails arrive masked too; screenshots and goldens use the fake backend, full-length shots are not kept in the repo, and `staging_check` reads its login from the environment and prints no pass. Finding: P-75.
- **A4 (done): the platform as built.** Read from the merged `stagingRelease` manifest of today's build, which is newer than the last change to `android/` or `pubspec.lock`. No new finding. Already right: the only permissions are `INTERNET`, `CAMERA` (camera not required) and `ACCESS_NETWORK_STATE`, and no plugin adds storage, location or others; the only exported components are `MainActivity` (MAIN/LAUNCHER, no deep links, `taskAffinity=""`, `singleTop`) and AndroidX's `ProfileInstallReceiver`, guarded by the `DUMP` permission; every provider and service is not exported, and the image picker's `FileProvider` grants per URI; `<queries>` lists only `PROCESS_TEXT`, `mailto:` and `tel:`; `allowBackup="false"`; `usesCleartextTraffic="false"` with system CAs only; Firebase's `SessionLifecycleService` is disabled; a release build is not debuggable and R8 shrinks it (Flutter's release defaults); `MainActivity` is a plain `FlutterActivity`; no analytics package, so crash reports are the only data sent off the phone. On iOS: no ATS exception, no URL types, no entitlements (the default Keychain group), `LSApplicationQueriesSchemes` is `mailto` and `tel` only, the camera and photo-library texts match their use, and the deployment target is 13.0.
- **A5 (done): device integrity.** No root, jailbreak, emulator, debugger or overlay check anywhere. What a rooted phone could reach is small: the passes are in the Keystore or Keychain and act only as that official, the API enforces every right, the hidden code is never sent, and nothing else is stored. A release build is AOT-compiled and not debuggable, and the screen reader says only "Hidden Code ending 7K2". Findings: P-76, P-77; also, P-66's question to the client is out of date.

### What is already right (keep)

| Area | Result |
|---|---|
| Transport | HTTPS enforced at start (`AppConfig.validateBaseUrl`); Android refuses cleartext and trusts the system CAs only; iOS has no ATS exception; no certificate check is bypassed anywhere. |
| Passes | Keystore/Keychain (`first_unlock_this_device`); plain preferences hold the language only; the refresh pass goes only to `auth/refresh`, on a client without the auth interceptor; a spent refresh pass is never sent again; a late answer never ends a newer login. |
| Logs | A release build prints nothing (P-12); crash reports get the error's type only (P-10); `AppException.toString` leaves the server's message out; no `print` or `debugPrint`. |
| Android | `allowBackup="false"` with rules excluding everything; `taskAffinity=""`; no deep links; only the launcher activity exported. |
| Input | Only `mailto:` and `tel:` launched; a QR link is never opened; pictures over HTTPS, without the access pass, in memory only; photos re-encoded to JPEG without EXIF, at most 1 MB. |
| Repository | No secret in the git history; the staging login comes from the environment; the keystore and `key.properties` are git-ignored; the Firebase key is restricted (P-10). |
| Dependencies | Current versions; OSV-Scanner on every pull request and push to `main`. |

### Findings

| # | Severity | Issue | Status |
|---|---|---|---|
| P-62 | should | A live release is signed with the debug key when the upload key is missing | ✅ Fixed 2026-12-01 |
| P-63 | should | Release builds are not obfuscated | ✅ Fixed 2026-12-01 |
| P-64 | should | A picked photo stays in the cache, with its location | ✅ Fixed 2026-12-01 |
| P-65 | should | On iOS a reinstall logs straight back in | ✅ Fixed 2026-12-01 |
| P-66 | should | Nothing hides the password and code screens from screenshots and recent apps | ✅ Fixed 2026-12-01 (iOS not yet compiled) |
| P-67 | should | A QR link of any host is accepted | ✅ Closed 2026-12-01: the backend guarantees the host; no change |
| P-68 | nice | The log redactor has gaps | ✅ Fixed 2026-12-01 |
| P-69 | nice | The API client follows redirects | ✅ Fixed 2026-12-01 |
| P-70 | nice | No certificate pinning | Decided: no change |
| P-71 | nice | CI hardening | ✅ Fixed 2026-12-01 (runs at the next push) |
| P-72 | should | A shown password can be learned by the keyboard | ✅ Fixed 2026-12-01 |
| P-73 | nice | Logout deletes the passes only after an `AppException` | ✅ Fixed 2026-12-01 |
| P-74 | nice | No app lock | Decided: no change |
| P-75 | nice | A hidden code is shown exactly as the API sends it | ✅ Fixed 2026-12-01 |
| P-76 | nice | No device-integrity check | Decided: no change |
| P-77 | nice | Overlay taps not filtered on Android 7 … 11 | Decided: no change |

#### P-62 (should): a release build is signed with the debug key without a word
**Evidence:** `android/app/build.gradle.kts` falls back to `signingConfigs.debug` for `release` when `android/key.properties` names no `storeFile`, for every flavor, live included. A live APK made on a PC without the key is debug-signed, and nothing stops it.

**Proposal:** refuse `liveRelease` without the upload key, with a message naming `key.properties` (docs/run.md, "Release signing"); mock and staging keep the fallback for testing.

**Tests:**
- **normal:** a test reading the Gradle file finds the refusal for live;
- **edge:** mock and staging still fall back;
- **worst:** on the PC, `assembleLiveRelease` without the key fails with the message.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-040 (`app/config/flavor_configs_test`), red before the change: the refusal is read from the Gradle file, and the debug-key fallback is still there for mock and staging. TC-SEC-041, run by hand on the build PC, is in the checklist's Session B.
- **The change:** `android/app/build.gradle.kts` stops the build with "A live release needs the upload key: android/key.properties names no storeFile. See docs/run.md, "Release signing"." whenever a live release task is asked for without the key.
- **Decided by the tasks asked for, not the task graph.** A first version matched task names in the graph, and it also refused a staging release: that graph holds Flutter's `compileFlutterBuildLiveRelease` and `preLiveReleaseBuild`. The check now reads `gradle.startParameter.taskNames`, which hold `assembleLiveRelease` or `bundleLiveRelease` for `flutter build apk|appbundle --flavor live`.
- **On the PC (TC-SEC-041), with no `key.properties`:** `assembleLiveRelease` and `bundleLiveRelease` fail with the message; `assembleStagingRelease`, `assembleMockRelease` and `assembleLiveDebug` succeed (all `--dry-run`).
- **Docs:** `docs/run.md` "Release signing" and `docs/release-backlog.md` say a live release refuses without the key.

#### P-63 (should): release builds are not obfuscated
**Evidence:** the release commands in `docs/run.md` (lines 37, 46, 56) have no `--obfuscate --split-debug-info`; TC-SEC-006 expects obfuscated class names.

**Proposal:** add both flags, the symbols written to a git-ignored folder; add the Crashlytics symbol upload to `docs/release-backlog.md`.

**Tests:** a test reading `docs/run.md` finds every release command obfuscated; TC-SEC-006 on a phone.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-042 (`app/config/flavor_configs_test`), all three red before the change. Every `flutter build apk|appbundle … --release` line in `docs/run.md` and the manual checklist has `--obfuscate` and `--split-debug-info=symbols/<its flavor>`; mock, staging and live each have one, none writes under `build/`; `.gitignore` has `/symbols/`.
- **Found on the way:** the checklist's two obfuscated builds wrote their symbols to `build/symbols`, which `flutter clean` (run.md step 4) deletes, and its staging build was not obfuscated. `run.md` had no live command.
- **The change:** run.md's three release builds and the checklist's three obfuscate into `symbols/<flavor>`; run.md says why that folder and to keep each shipped build's symbols; "Release signing" gains the live bundle and APK commands; `.gitignore` ignores `/symbols/`; the release backlog's Crashlytics step 3 names the folder and the upload command.
- **Safe to obfuscate:** no app logic reads a type's name. `ReportedError.of` and a few log lines print `runtimeType` as text, so in a release crash report that type name is obfuscated; the stack becomes readable once the symbols are uploaded.

#### P-64 (should): a picked photo stays in the app's cache with its location
**Evidence:** `ImagePickerPhotoService.pick` reads the `XFile` that `image_picker` wrote (the camera's file, a copy of the gallery's on Android, `tmp` on iOS) and never deletes it. That copy is the original, with its EXIF (location, time, phone model), against final.md §12 and TC-SEC-010.

**Proposal:** delete the file once read, through an injected deleter so tests need no plugin; a failed delete is logged by its type only and never stops the photo.

**Tests:**
- **normal:** after a pick the file is gone;
- **edge:** a cancelled pick deletes nothing;
- **worst:** the delete throws; the photo is still returned and the failure logged.

**✅ Fixed 2026-12-01:**
- **Checked first:** the file is always the plugin's own copy, so deleting it never touches the gallery: `image_picker_android` 0.8.13+17 copies a gallery pick to `cacheDir/<uuid>/` and writes a camera photo to `cacheDir`; `image_picker_ios` 0.8.13+3 writes to `NSTemporaryDirectory()`.
- **Tests first:** TC-SEC-043 (`core/services/media/photo_pick_cleanup_test`), red before the change: a fake picker hands out a real file, with a stub preparer, so no plugin runs. A pick returns the photo and the file is gone; a cancel deletes nothing; a photo too large is still deleted and its error passes on; a failed delete still returns the photo and logs the error's type, never the path.
- **The change:** `ImagePickerPhotoService.pick` deletes the file in a `finally`, through an injected deleter (by default `dart:io`, if the file is there); a failure is a warning by its type. The service takes the `LoggerService` (`register.dart`). Android's empty `cache/<uuid>/` folder stays; it holds nothing.
- TC-SEC-010's expected result now names the picked photo; it stays a manual check on a phone.

#### P-65 (should): on iOS a reinstall logs straight back in
**Evidence:** the Keychain keeps its items when the app is deleted, so `DioSessionService.restore()` finds the old passes after a reinstall and opens the app logged in. On Android the Keystore's data goes with the app.

**Proposal:** an "installed" flag in `PreferencesService` (preferences are deleted with the app); a start without it deletes the passes before `restore()`, then sets it. The phone ID is kept, so the phone stays trusted (final.md §6). *Corrected while fixing:* on iOS only, and the passes only. Android loses its Keystore data with the app, and a flag there would log every staging tester out once after the update. A stored scan session's key holds the official (`scan_session:<client>:<official>`): it is read only after that official logs in again, and the server checks it.

**Tests:**
- **normal:** a first start clears the passes and opens Login;
- **edge:** a later start keeps them;
- **worst:** unreadable preferences wipe nothing and do not crash; a delete that fails still opens Login.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-044 (`flow/reinstall_flow_test`, the real app through `startApp`, iOS by `TargetPlatformVariant`). The normal case and the undeletable Keychain were red before the change (the app opened logged in); the later start, Android and unreadable preferences already passed and still do.
- **The change:** `PreferencesService` gains `installRecorded` and `recordInstall` (`installed`, a bool). On iOS, `prepareSession` (`bootstrap.dart`) calls `SessionService.end()` instead of `restore()` on a start with no record: both passes deleted as far as the phone allows, the phone ID kept, and a pass that could not be deleted never read back. Unreadable preferences say "not new"; a record that cannot be written is logged by type.
- **Not yet on an iPhone:** iOS builds need a Mac (`docs/release-backlog.md`).
- final.md §5's SessionService row says so; its PhotoService row now names the deleted file (P-64).

#### P-66 (should, your decision): nothing hides the screen from the app switcher and screenshots
**Evidence:** spec gap 14 (TC-SEC-012) is still open: a shown password, an emailed code and a result appear in the recent apps' picture and in screenshots. The client's question for it, `docs/decision-sheet.md` Q14, is out of date: its option A names the "… was added" first-password screen, which went with retail-user adding. Fixing P-66 updates Q14 to the options below.

**Options:** `FLAG_SECURE` on Android and a cover on iOS for the password and code screens only (recommended), or the whole app, or leave it.

**Decided (2026-12-01):** the password and code screens only (Login, Verify code, Change password, Forgot and Reset password, Request access); a result can still be screenshotted to share it. Q14 is updated with the fix.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-045 (`flow/screen_privacy_flow_test`, the real app with a fake switch) and TC-SEC-046 (`core/services/privacy/channel_screen_privacy_service_test`, a mocked channel). The four flows were red before the router's listener; the channel's three cases pass on its own code.
- **The change:** `ScreenPrivacyService` (`core/services/privacy/`, the interface apart from the channel implementation, P-7) on the app's own channel `ziska/screen_privacy`, no package. `buildRouter` listens to the router and switches it when the top page enters or leaves `privateLocations`, only on a change. A failure is logged by type and never stops a screen. `PlatformServices.privacy` lets tests hand in the fake.
- **Android:** `MainActivity.kt` sets and clears `FLAG_SECURE`. **On the emulator (mock release, Pixel 7):** a screenshot of Login, Verify code and Change password is all black, and the window's flags show `SECURE`; the Check tab and Profile capture normally, without the flag.
- **iOS:** `AppDelegate.swift` holds `ScreenPrivacy`: while protected, a plain view covers the window when the scene leaves the foreground. iOS cannot block a screenshot. **Never compiled** (no Mac): the release backlog's iOS row says to check it on the first Mac build.
- **Docs:** decision-sheet Q14 decided, with its out-of-date option replaced; spec gap 14 closed in the cases README; TC-SEC-012's expected result; final.md §12.

#### P-67 (should, backend and Ziska's decision): a QR link of any host is accepted
**Evidence:** `QrLinkParser` takes the value after the last `/q/` whatever the host (backend DEC-430). A counterfeit can carry a copied genuine value behind a lookalike site: the official's app says Genuine, while consumers scanning it reach the fake site.

**Proposal:** ask the backend for the client's verification hosts (in `formats` or the config); the app would still check the value but warn about a host not on the list. For now a note in `docs/backend-requests/`; no app change before their answer.

**📨 Asked 2026-12-01:** `docs/backend-requests/2026-12-01-qr-verification-hosts.md` asks for a `qr.hosts` list in `GET formats` (§4.1), with four questions (several hosts, changes, an empty list, `http://`), and says what the app would do once Ziska decides: a warning line on the result for a host not on the list, the check itself unchanged, the link never opened. No app change until both answer.

**✅ Answered 2026-12-01 (backend team): closed, no change.** A client has one host, and it will not change; every QR carries a valid host link, which the backend guarantees, so the app does not check the host (nor `http://`). The QR codes and values used in testing are AI-generated on purpose: nothing is assumed from them. Recorded in the note's Status.

#### P-68 (nice): the log redactor has gaps
**Evidence:** `LogRedactor` misses a pass without "Bearer" (`eyJ…`), digit runs other than six (serials go up to 40 digits), and the keys `serial`, `serials`, `email`, `challenge_id`, `token`, `reset_token`. No log line leaks today; this is a second line of defence.

**Proposal:** add those patterns, leaving `request_id`, statuses and paths readable.

**Tests:** in `log_redactor_test`: each new pattern; a request ID with digits left whole; a line of several secrets at once.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-049 (`core/services/logging/log_redactor_test`), red before the change, including one more gap found while writing it: the old `\b\d{6}\b` also cut a check's reference (`MA-2026-000123` became `MA-2026-***`), because `-` is a word boundary.
- **The change:** the JSON keys `serial`, `email`, `challenge_id`, `token` and `reset_token`; a pass without "Bearer" (`eyJ…`); an email anywhere; a run of 6 or more digits standing alone (`(?<![\w-])\d{6,}(?![\w-])`), so digits inside a request ID, a UUID or a reference stay.
- **Changed on purpose:** an email in a JSON field was kept before (the old test said so); it is now removed, as personal data that reaches the crash log through warning lines.

#### P-69 (nice): the API client follows redirects
**Evidence:** `DioFactory.options` (`core/network/api_client.dart`) keeps Dio's default of up to five redirects on GET. The API never redirects; `dart:io` carries `Authorization` to the same host and its subdomains.

**Proposal:** `followRedirects: false`; a 3xx becomes the generic error with its reference.

**Tests:** a 302 on `GET me` is not followed, no second request is sent, and the error keeps its reference.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-048 (`core/network/redirect_test`), with Dio's real `dart:io` transport against a server on the loopback (no network). All four were red before the change, and the red showed the risk: Dio followed the 302 and the call succeeded with `/elsewhere`'s answer.
- **The change:** `followRedirects: false` in `DioFactory.options`, which both clients start from. A 3xx is a bad response, which `ErrorMapper` already makes the generic error with its status and any `request_id`; no mapper change.

#### P-70 (nice, your decision): no certificate pinning
**Evidence:** the system CAs alone decide. Android's `<pin-set>` would not apply: Dart's `HttpClient` does its own TLS.

**Proposal:** pin only if the backend commits to its key changes: Dio's `validateCertificate` with the SPKI hashes of the staging and live keys and a backup key. A change of key without notice would stop every installed app. Otherwise, record the decision not to pin.

**Decided (2026-12-01):** no pinning. The app keeps trusting the system CAs: HTTPS only, no proxy, no bypassed check. No change; closed.

#### P-71 (nice): CI hardening
**Evidence:** `.github/workflows/ci.yml` has no `permissions:`, so the job gets the repository's default token rights; the dependency scan runs only on a push to `main` or a pull request, so a flaw published later is not seen until the next push, and pushes to `production` are not scanned; third-party actions are pinned by tag, not commit.

**Proposal:** `permissions: contents: read`; a weekly scheduled scan; `production` among the pushed branches; `subosito/flutter-action` and `osv-scanner-action` pinned to commit SHAs; optionally a secret-scan job.

**Tests:** the workflow passes on a branch.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-051 (`app/config/flavor_configs_test`, reading the files), all three red before the change.
- **The change:** `permissions: contents: read`; pushes to `main` and `production`, a weekly run (Monday 03:00 UTC) and a run by hand; the weekly run scans the dependencies only (`check` skips `schedule`); every action pinned to the commit its tag pointed to that day, so nothing else changes:

  | Action | Commit | Release |
  |---|---|---|
  | `actions/checkout` | `11d5960a326750d5838078e36cf38b85af677262` | v4.4.0 (= v4) |
  | `actions/setup-java` | `cf277c60eb25467037889841efdb72551f06f6c3` | v4.9.1 (= v4) |
  | `subosito/flutter-action` | `1a449444c387b1966244ae4d4f8c696479add0b2` | v2.23.0 (= v2) |
  | `google/osv-scanner-action` | `b1d267aea5211fa648d9d442fa64b90dbdcbdd36` | v2.7.0 |

- **New `.github/dependabot.yml`:** weekly pull requests for the actions, so the pins do not go stale.
- **Checked here:** both files parsed with the project's `yaml` package as intended. **Not yet run on GitHub:** it runs at the next push.
- **Not done:** the optional secret-scan job: the whole git history was searched for secrets in Step 7 and holds none.

#### P-72 (should): a shown password can be learned by the keyboard
**Evidence:** `AppTextField` sets `enableSuggestions: !obscureText`, and nothing sets `enableIMEPersonalizedLearning` (true by default). Once "Show" is pressed in `AppPasswordField`, suggestions come back on and the keyboard (Gboard, SwiftKey) may learn the password. The 6-digit code field (`AppOtpField`) never turns learning off either.

**Proposal:** a `secret` flag on `AppTextField`, set by `AppPasswordField` and `AppOtpField`, which forces `enableSuggestions: false` and `enableIMEPersonalizedLearning: false` whether the text is shown or hidden.

**Tests:**
- **normal:** a hidden password's `TextField` has both off;
- **edge:** after "Show", both are still off;
- **worst:** the code field has both off; an ordinary field (email) keeps its suggestions and learning as before.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-014's checks (`architecture/unpassed_parameters_test`, group TC-ARCH-087) now read `enableIMEPersonalizedLearning` too, and a password after "Show". The hidden password, the shown password and the code field were red before the change; TC-ARCH-086 checks an ordinary field keeps suggestions and learning on.
- **The change:** `AppTextField.secret` is back (P-49 removed it when no caller passed it; commit 3f3f248). A hidden or secret field sets `enableSuggestions` and `enableIMEPersonalizedLearning` to false; `AppPasswordField` and `AppOtpField` pass `secret: true`. TC-ARCH-088 no longer lists `this.secret` as gone.
- **iOS:** Flutter's learning flag is Android's `IME_FLAG_NO_PERSONALIZED_LEARNING`; iOS has no such flag and relies on secure entry and autocorrect off.

#### P-73 (nice): logout deletes the passes only after catching `AppException`
**Evidence:** `AuthRepositoryImpl._logout` calls `_session.end()` after `on AppException`. Any other error (a bug in an interceptor, an `ArgumentError`) skips the delete and leaves the official logged in. `ApiClient` maps every Dio error today, so this is a second line of defence.

**Proposal:** `_session.end()` in a `finally`, the `AppException` still logged by its text.

**Tests:**
- **normal:** a 200 logout ends the session;
- **edge:** a 500 still ends it;
- **worst:** the API throws a `StateError`: the passes are still deleted and the state is Unauthenticated.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-050 (`features/authentication/data/auth_repository_test`); the unexpected error was red before the change (it escaped, and the session never ended).
- **The change:** `_logout` also catches any other error, logs it as an error (crash reports get its type only, P-10) and still ends the session. Not a `finally`, as proposed: Profile calls logout unawaited, so an error let through would have become an uncaught one; the official asked to leave, and does.

#### P-74 (nice, your decision): no app lock
**Evidence:** a login lasts 30 days after its last use (a year at most, app API guide §3.3). A lost, unlocked phone opens straight into checks and reports until the client's admin logs out all of the official's phones.

**Options:** leave it, relying on the phone's own lock and the admin's logout (recommended for a work tool), or a biometric or PIN lock after some minutes in the background (`local_auth`). Asked together with P-66.

**Decided (2026-12-01):** no app lock: the phone's own lock and the admin's "log out all phones" are enough. No change; closed.

#### P-75 (nice): a hidden code is shown exactly as the API sends it
**Evidence:** `_hiddenCode` in `verification_result_card.dart` shows `ItemDetails.maskedCode` as received. The contract (app API guide §4: "`*****` and its last 3 characters … The full hidden code is never sent") is the only guard. If the backend ever sent it whole, the anti-counterfeit secret would be on screen, in screenshots and in the app switcher's picture.

**Proposal:** mask it in the app as well, in `verification_mappers.dart`, so every screen gets the masked value: keep the last 3 characters after any leading stars and show `*****` and those 3. A value already masked is unchanged. *Decided while fixing (2026-12-01):* never more than 3 characters; a value of 3 or fewer after its stars is shown as sent, never completed, as the user asked on 2026-11-29 (TC-LOOK-146, -147).

**Tests:**
- **normal:** `*****7K2` stays `*****7K2`;
- **edge:** `7K2` stays `7K2` (never completed); a blank code stays blank (no code row);
- **worst:** a whole code `ABCDEFG7K2` becomes `*****7K2`; `*****ABCD` becomes `*****BCD`.

**✅ Fixed 2026-12-01:**
- **Tests first:** TC-SEC-047 (`features/verification/domain/hidden_code_mask_test`), red before the change: the cases above, plus a lookup answer carrying a whole code mapped to its entity, which holds only `*****7K2`.
- **The change:** `maskHiddenCode` (`verification/domain/services/hidden_code_mask.dart`, pure Dart) cuts a value with more than 3 characters after its stars to `*****` and the last 3, counted by runes; a shorter one is shown as sent, and blank stays blank. TC-LOOK-146's longer code (`*****ABCD`) now shows `*****BCD`; TC-SEC-047 joins the rows that may name the hidden code (TC-ARCH-115). The lookup mapper, the only place a hidden code enters the app, calls it, so the result card, the details card and the spoken "ending 7K2" all get the masked code. `ItemDetails.maskedCode`'s doc says so (Freezed regenerated).

#### P-76 (nice, your decision): no device-integrity check
**Evidence:** no root, jailbreak, emulator, debugger or hooking check anywhere. A rooted phone or a hooking tool (Frida) could read the official's own passes from memory and call the API outside the app, but only with that official's rights.

**Options:**
- **a.** No check in the app (recommended). It is easily bypassed, it flags legitimate phones that are common in the market, and it protects nothing the API does not already enforce.
- **b.** Play Integrity on Android and App Attest on iOS, verified by the backend, so only the genuine app can call the API. This is a backend and Ziska decision; it would become a note in `docs/backend-requests/`.

**Decided (2026-12-01):** a: no check in the app, and no Play Integrity request for now. No change; closed.

#### P-77 (nice, your decision): taps under another app's overlay are not filtered on Android 7 … 11
**Evidence:** no `filterTouchesWhenObscured` on the Flutter view. Android 12 and later already block touches through untrusted overlays; minSdk is 24. The actions that could be tricked (log out, send a report, change the password) are low-impact and visible.

**Options:** leave it (recommended: filtering also blocks blue-light filters and chat bubbles, which officials may use), or set it on the Flutter view in `MainActivity`.

**Decided (2026-12-01):** leave it. No change; closed.

### Noticed for later steps (not security)
- No iOS privacy manifest (`PrivacyInfo.xcprivacy`): the build and release step.
- The release key's SHA-1 must join the Firebase key's restriction (P-10, already in `docs/release-backlog.md`).
- `config/mock.json`'s Postman mock is public; it holds examples only.
- `ITSAppUsesNonExemptEncryption` is missing from `Info.plist`, so App Store Connect asks the encryption question on every upload. The app uses HTTPS only, so the value is `false`. Part of the build and release step.
- minSdk 24 (Android 7) is Flutter's default; the Keystore and TLS work there.

### Suggested order
One finding at a time, each with its tests first:
1. **P-62, P-63:** what a release build ships.
2. **P-64, P-65, P-72:** data left on the phone or in the keyboard.
3. **P-66** (decided): the password and code screens hidden.
4. **P-75, P-69, P-68, P-73, P-71:** hardening.
5. **P-67:** a note to the backend.

P-70, P-74, P-76 and P-77 are decided as no change and closed.

---

## Step 8: page-by-page review (2026-12-02)

### How it is checked
Every page against one checklist, one page or a small group at a time, read first; findings are fixed, tests first, before the next group (the user's choice). A finding is a real issue or a clear win: security, a bug, a missing test, code that is hard to read, extend or fix, a clear performance gain. Newer Dart syntax only where it makes the code simpler, never as a sweep. Steps 2 … 7 are cited, not redone.

**The checklist:**
- **Security:** input limited and checked before it is sent; secrets (passwords, codes) hidden, never kept or logged, never learned by the keyboard (P-72); the screenshot rule (P-66); the server's text never shown raw, except where the guide asks; the route's permission; 429 waits; double sends.
- **Correctness:** every state (loading, empty, error, success); back navigation; late answers.
- **Readability and scaling:** size and one job per class; decisions in the bloc or the domain, not the widget (P-38); duplication; clear names; modern syntax where simpler.
- **Performance:** rebuild scope, `const`, lazy lists, controllers released, work done once.
- **Fixability:** a test for each state (normal, edge, worst), citing its case.

**The pages, in order:**

| Group | Pages | Status |
|---|---|---|
| 1 | Entry: Splash, Login, Verify code | ✅ Checked 2026-12-02: no findings |
| 2 | Passwords: Forgot password, Reset password, Change password | ✅ Checked 2026-12-02: P-78 (fixed) |
| 3 | Sign Up (Request access) | ✅ Checked 2026-12-02: P-79, P-80 (fixed) |
| 4 | The Check tab (Verify screen, verifying view) | ✅ Checked 2026-12-02: P-81 (fixed) |
| 5 | The result (Lookup result) | ✅ Checked 2026-12-02: P-82 (fixed) |
| 6 | Scanner Mode | ✅ Checked 2026-12-02: P-83 (fixed) |
| 7 | Serial Stack | ✅ Checked 2026-12-02: P-84, P-85 (fixed) |
| 8 | Report incident | ✅ Checked 2026-12-02: P-86, P-87 (fixed) |
| 9 | My reports | ✅ Checked 2026-12-02: P-88, P-89 (fixed) |
| 10 | History, a session's checks | ✅ Checked 2026-12-02: P-90 (fixed) |
| 11 | Profile | ✅ Checked 2026-12-02: P-91 (fixed) |
| 12 | The shell, the "not available" page, the shared widgets (banners, buttons, countdowns) | ✅ Checked 2026-12-02: P-92, P-93 (fixed) |

Findings are numbered from P-78, in the usual form (Evidence, Proposal, Tests).

### Group 1: Splash, Login, Verify code (2026-12-02): no findings
- **Login** (`login_screen.dart`, `login_bloc.dart`, `submit_state.dart`):
  - one message for every failed login, so no account can be told apart;
  - a second press is dropped (`droppable`), and none is sent during a 429 wait;
  - the password field is the shared secret field (P-72), and the page is hidden from screenshots by the router (P-66);
  - the controllers are released, and the footer's version is asked once;
  - a sealed event class and a switch expression for the message.
- **Splash** (`splash_screen.dart`):
  - the shared failure wording, with the server's text only for a code the app does not know, as the guide asks;
  - the request reference shown; a 429 counts down and holds Try again;
  - long, but layout only, cleanly split (`_SplashContent`, `_LogoCard`, `_Glow`, `_SplashFailure`).
- **Verify code** (`verify_code_screen.dart`, `verify_code_bloc.dart`):
  - a wrong code has its own message, which also covers an expired one ("wrong or has expired… send the code again"); five wrong codes and a new login are tested (TC-AUTH-051);
  - a new code once a minute and 3 in all, following `Retry-After`, then back to Login;
  - the system back and "Back to Login" both give the challenge up, and a late answer never logs in (TC-AUTH-098);
  - the clock is injected, so the waits are tested without real time.

### Group 2: Forgot, Reset and Change password (2026-12-02): P-78
**Already right:**
- **Forgot:** the same answer whether or not the email has an account; every send goes through `_SubmitCubit.run`, so never twice and never during a 429 wait.
- **Reset:** a wrong code (also after the 10-try lockout, D64) and a broken rule each have their own message; Login on success; "new code" keeps the email.
- **Change:** a wrong current password (`keepSessionOn401`) and a broken rule each have their own message; a forced change blocks back and offers only Log out (which never fails, P-73); a voluntary change pops `true`, so Profile reloads.
- **All three:** secret fields (P-72), hidden from screenshots (P-66), controllers released, one shared `_SubmitCubit`.

#### P-78 (nice): the new-password form is written twice, and Forgot builds its send twice
**Evidence:** `reset_password_screen.dart` and `change_password_screen.dart` each held the same block (a new-password field, `PasswordRules`, a repeat field with "The passwords do not match", and their own `_policy`, `_check`, `_matches`), so a change to the rule or its wording had to be made twice, and the two had drifted (only Change moved on to the repeat with the keyboard). `forgot_password_screen.dart` wrote the cubit call twice, for the keyboard and for the button.

**Proposal:** one `NewPasswordFields` with a static `ready` that alone decides when the form may be sent; Forgot gets one `_submit()`.

**Tests:**
- **normal:** a strong password typed twice is ready, with no error;
- **edge:** no mismatch error before the repeat is typed; the rules follow the new password;
- **worst:** a mismatch says so and is not ready; a weak password typed twice is not ready.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-AUTH-124 (`features/authentication/presentation/new_password_fields_test`), not compiling before the widget existed.
- **The change:** `presentation/widgets/new_password_fields.dart`: the two fields, the rules and the mismatch error, with each screen's own keys (`reset.new`, `change.repeat`…, read by about 40 tests), the keyboard moving on to the repeat on both screens, and `NewPasswordFields.ready`. Reset and Change lose their copies; Forgot's keyboard and button share `_submit()`.
- **Unchanged:** TC-AUTH-015, -018, -101 and -117, every flow and the screen goldens pass as they were.

### Group 3: Sign Up (Request access) (2026-12-02): P-79, P-80
**Already right:**
- **Secrets:** the password is the secret field (P-72), and the page is hidden from screenshots (P-66).
- **Limits:** the name is cut at `nameMaxLength` in UTF-16 units, as the server counts it; the password at 128.
- **The code:** a changed email throws away the code sent to the old address (`emailEdited`); `submit` refuses a request for any other address than the one the code went to.
- **Waits and clean-up:** asking for a code and sending the request each wait out their own 429; the password and code are cleared once the request is sent.
- **Roles:** a role that is gone is cleared, and the roles load again on "Role not found"; the form is ready by `SubmitAccessRequest.formReady` (pinned by `widget_decisions_test`).

#### P-79 (nice, performance): the whole form rebuilds every second during any wait
**Evidence:** `request_access_screen.dart` wrapped the whole page in a `RetryCountdown` on `retryAt` that never read its seconds. The banner, Try again and both send buttons run their own countdowns, so during a 429 the fields, the role list and the rules were rebuilt once a second for nothing.

**Proposal:** build the page once per state; only what counts down ticks.

**Tests:**
- **normal:** the name, password and email fields are under no countdown;
- **edge:** the banner and the code button still count down, and the wait ends;
- **worst:** the send button sits under its own countdown only, not two.

#### P-80 (nice, readability): one 220-line builder, a flag kept outside the state, a bare `6`
**Evidence:** one closure held the failure wording and the loading, pending, no-roles and form views; which request ran was a widget field, `_submitting`, set outside `setState` just before the cubit call; the code length was a literal `6`.

**Proposal:** the state says which request runs (`submitting`); the builder is a switch on the stage, with `_failureText`, `_form`, `_PendingView` and `_NoRolesView`; `AppOtpField.length` for the code.

**Tests:**
- **normal:** a code on its way is busy, not submitting;
- **edge:** the request on its way is busy and submitting;
- **worst:** after either answer, neither.

**✅ Fixed 2026-12-02 (P-79, P-80):**
- **Tests first:** TC-AUTH-125 (`features/authentication/presentation/request_access_screen_test`, a real cubit driven into a 429) was red: the form sat under one countdown, the send button under two. TC-AUTH-126 (`access_request_test`) did not compile before `submitting` existed.
- **The change:** `RequestAccessState.submitting`, set by `sendCode` (false) and `submit` (true), cleared on every answer (Freezed regenerated); the screen's builder switches on the stage and is built once per state; the widget's own flag and the bare `6` are gone.
- **Unchanged:** the layout (the screen goldens pass as they were), the Sign Up flows, TC-AUTH-123 and the architecture rules.

### Group 4: the Check tab (Verify screen, verifying view) (2026-12-02): P-81
**Already right:**
- **Scanning:** a QR is read once per window (`QrReadFilter`: 3 s while scanning, 5 s after its result), and ignored while busy, held, or before the formats are in; the link is never opened; a failed scan waits for Scan again and never resends by itself, so nothing repeats while offline.
- **The camera:** it runs only while it can be seen (the tab shown, the app in front, nothing on top). When the permission is lost, `MobileScanner`'s own dispose stops the controller (mobile_scanner 7.5.0: `autoStart`, then `stop()`), so the camera never runs unseen.
- **Back** waits while the one lookup runs; the scanner session is made outside `build` (P-43).
- **The verifying view:** shown after 300 ms only, removed on every outcome and on dispose, hides the page under it from the screen reader; its painter never repaints.

#### P-81 (nice, readability and a missing test): the no-lookup page is written twice
**Evidence:** `verify_screen.dart` built the `CheckHeader` twice, and the page of a role that may not check one item (its tools, or "No Features Yet") twice: once in the list that scrolls with the header (a large font, landscape), once below the fixed header. Of the four cases, one had no test: no tool at a large font. `_way` was an instance field that never changes.

**Proposal:** the header built once; one `NoLookupPage` widget (`presentation/widgets/no_lookup_page.dart`) for both; `_way` a `static const`.

**Tests:**
- **normal:** a trainee at 3× text sees "No Features Yet";
- **edge:** the header is in the list that scrolls, with no camera;
- **worst:** nothing overflows.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-ROLE-024 (`flow/role_nav_flow_test`) pins the untested case; it passed on the old code and passes on the new.
- **The change:** the header and the no-lookup page are written once (`NoLookupPage`, a widget in `widgets/`, as TC-ARCH-070 and -053 ask), and `_way` is a constant. The layout is the same: the Check tab goldens, TC-E2E-006 and -007, the large-text and landscape flows pass as they were.

### Group 5: the result page (Lookup result) (2026-12-02): P-82
**Already right:**
- **Sensitive data:** the hidden code arrives masked and is cut again by the app if needed (P-75); product pictures load over HTTPS only, never with the pass, in memory only; the route's permission is checked again when the profile changes (`checkPushed`).
- **What is shown:** a Genuine item, its details, picture and distributor; every Invalid result, what was entered, with typing hints only for `not_found`; Report carries the check's reference; from Scanner Mode or a stack only Back to List, so no session or stack is dropped.
- **Contacting support:** the email holds the reference, the way, the value and the server's time, never one the app made up (TC-LOOK-099).

#### P-82 (should, a bug): Contact Support does nothing on a phone without a phone app
**Evidence:** `lookup_result_screen.dart` (`_contactSupport`) called `launcher.call` when the client had only a support phone and ignored its `false`: on a tablet or a phone with no dialler the button did nothing, while Sign Up says "No phone app found. Call …" (TC-AUTH-084) and this screen's own mail path says "No email app found. Write to …". No test set `FakeLauncher.hasDialler` or `hasMailApp` to false. The screen also selected `ProfileCubit` twice.

**Proposal:** say `noPhoneApp(phone)` when the call cannot be made, as Sign Up does; select the profile once.

**Tests:**
- **normal:** support by phone, no phone app: "No phone app found. Call +880 2 0000 0000.";
- **edge:** support by email, no mail app: "No email app found. Write to help@ziska.example.";
- **worst:** never nothing at all.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-LOOK-154 (`flow/result_screen_flow_test`), red before: the call was tried and nothing said.
- **The change:** `_contactSupport` takes the messenger before any wait and says `noPhoneApp` when the call fails; one `select` for the profile, `canReport` read from it. TC-LOOK-099 and the other result flows pass as they were.

### Group 6: Scanner Mode (2026-12-02): P-83
**Already right:**
- **The screen:** the camera is let go on every way out before leaving, so the Check tab can take it (F-2); pausing and resuming the app stops and restarts both the line and the camera; opening one result pauses scanning and starts it again on return; dispose finishes the session.
- **The cubit:** each read is checked against `GET formats` before sending, and a QR that is not a product sends nothing; a read repeated within its window, or already in line, is never sent twice; reads go out one at a time, 500 ms apart, behind any 429 wait, and the pacing timer checks the time again when it fires; a late answer from an older session is dropped by its generation; `session_full` and `session_ended` roll over to a new session, `session_not_yours` starts again; the session ID is stored per official (P-65).

#### P-83 (should, a bug): the torch throws when the camera has not started
**Evidence:** mobile_scanner 7.5.0's `MobileScannerController.toggleTorch()` throws `MobileScannerException(controllerUninitialized)` before the camera starts, and `_MobileScannerSession.toggleTorch` passed it on. Both torch buttons call it `unawaited`: Scanner Mode's was shown in every phase (starting, a failed start, the summary, a refused camera), and the Check tab's can be tapped while the camera is still starting. The tap did nothing visible, and the error went to the global handler and on to crash reporting.

**Proposal:** the session's `toggleTorch` catches `MobileScannerException` and does nothing; Scanner Mode shows its torch only while scanning, as the Check tab shows its own only on the running camera.

**Tests:**
- **normal:** while scanning, the torch is there and one tap toggles it once;
- **edge:** on the summary it is gone;
- **worst:** the torch of a camera never started, tapped twice, throws nothing.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-SEC-052 (`core/services/scanner/mobile_scanner_service_test`), red before: `MobileScannerException`; TC-MIG-098 (`flow/mobile_migration_flow_test`), red before: the torch on the summary.
- **The change:** `_MobileScannerSession.toggleTorch` catches `MobileScannerException`; Scanner Mode's app bar selects the phase and shows the torch only in `SessionPhase.scanning`. The other Scanner Mode flows pass as they were; the four summary goldens (`screen_`, `font2x_`, `bn_scanner_summary`, `scanner_summary_checked`) were redrawn, and differ only by the torch now gone.

### Group 7: Serial Stack (2026-12-02): P-84, P-85
**Already right:**
- **Input:** every value is prepared like one serial before sending, and a bad one is named by its place and value (TC-MIG-037); the 1 to 50 rule is the use case's (`CheckSerials.refusal`, P-29), asked before anything is sent.
- **Sending:** `busy` stops a second send; Back waits while it runs; a 429 or 503 counts down and retries once (`WaitTimer`); a lost answer is never sent again by itself, only once the official confirms (`serials.resend`); a recorded stack whose answer cannot be read is never sent again (TC-MIG-032).
- **Pausing:** the background, or one row's result opened, cancels a planned retry. The server's text goes only through the shared `failure.message`.

#### P-84 (should, a performance bug): a large paste freezes the screen
**Evidence:** `ParseStack` dropped repeats with `serials.any((s) => sameSerial(s, …))`, every value against every one before it, two regexes each: the work grew with the square of the values. It ran on every change to the box, and the controller's listener also fires on a cursor move. The box has no limit, so a pasted column of thousands of serials stalled the screen at each touch: 10,000 took 6.9 s on a desktop. `distinctSerials` already did the same in one pass.

**Proposal:** `ParseStack` keeps each prepared value and drops repeats with `distinctSerials`, the first typed kept as before; `SerialStackCubit.edit` ignores a text that has not changed. The box stays without a limit: cutting a paste could quietly change its last serial.

**Tests:**
- **normal:** 10,000 serials are counted, too many, in under 2 s;
- **edge:** repeats with leading zeros among them are kept once, the first typed;
- **worst:** a bad value after them is named at place 10,001.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-MIG-099 (`features/verification/domain/parse_stack_test`), red before (6.9 s).
- **The change:** one pass with `distinctSerials`; `edit` skips an unchanged text; `sameSerial`, no longer used, removed (its note moved to `distinctSerials`). TC-MIG-061 and -068 pass as they were.

#### P-85 (nice, readability and rebuilds): the screen does more than it needs
**Evidence:** `serial_stack_screen.dart` rebuilt the whole screen on every keystroke (`onChanged: (_) => setState(() {})`, while nothing in `build` reads the text); wrapped the whole form in `RetryCountdown`, so a wait rebuilt it every second though only Send reads the seconds (as P-79); chose the banner's text with a ternary six deep; cleared the box and the stack in three places; and held the result list in a 200-line `build`.

**Proposal:** no `setState`; the countdown round Send only; `_failureText` with a switch; one `_startOver`, `_openRow` and `_send`; the result list in `widgets/serial_stack_results.dart` (`SerialStackResults`).

**Tests:**
- **normal:** after the wait the stack goes once by itself and its rows show;
- **edge:** during the wait Send is disabled and counts down;
- **worst:** the box is never under the countdown.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-MIG-100 (`flow/mobile_migration_flow_test`), red before: the box was under the countdown.
- **The change:** as proposed; the layout is the same, so the stack goldens pass as they were. TC-UI-231 now finds the checked rule in `serial_stack_results.dart`, where the rows moved.

### Group 8: Report incident (2026-12-02): P-86, P-87
**Already right:**
- **Photos:** each is re-encoded to JPEG with no EXIF (no location, time or phone model), 2048 px and 1 MB at most, and the picked file is deleted once read (P-64).
- **The note:** at most 1 000 code points, counted as the server counts them (`CodePointLimit`), and required.
- **Filing:** once (`droppable`, `canEdit`); a lost answer is never filed again and sends the official to My Reports; a 404 names what is gone; a 429 waits; a 409 on a photo shows the server's own text, as the guide asks.
- **Photos after filing:** one at a time, in order, stopping at a 429; the same photo twice is one tile.
- **Leaving:** Back and Done ask before dropping a report not filed or a photo not sent; Back waits while the report files.

#### P-86 (should, a bug): after the phone sleeps, the photo hour ends without a word
**Evidence:** the page learned that the hour after filing was over only from a one-hour `Timer` (`_hour`). Dart's timers stop while an Android phone sleeps, so it fires late. The bloc's guard was right (`_withinWindow` asks the clock at every action), but until the timer came, Add Photo and a failed photo's retry stayed on the page, and a tap opened the sheet and then did nothing: `_onPick` and `_onRetry` returned without a word. TC-REP-009 expects "Not sent; window message"; its test checked only that nothing was sent.

**Proposal:** an action that finds the hour over by the clock tells the page (`photoHourOver`) at once; the timer stays, for a phone that never slept.

**Tests:**
- **normal:** at 59 minutes a photo is added;
- **edge:** at 61 minutes, the timer not fired, a pick says the hour is over and picks nothing;
- **worst:** a retry at 61 minutes says so too and sends nothing.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-REP-078 (`features/incidents/report_incident_bloc_test`), red before.
- **The change:** `_hourOpen(emit)` in place of `_withinWindow` in `_onPick`, `_onRetry` and `_onUpload`; it sets `photoHourOver` when the clock says the hour is over.

#### P-87 (should, memory): each 104 px tile decoded its photo in full
**Evidence:** `_PhotoTile` drew `Image.memory(photo.bytes, fit: BoxFit.cover)` with no size to decode at: a 2048 × 1536 photo is about 12.6 MB of pixels, three of them about 38 MB, kept in the image cache, on the low-memory phones the app is for.

**Proposal:** decode at twice the tile's width in pixels (`cacheWidth`), enough to fill the square for a photo up to 2:1, about 1.2 MB a tile; the tile's side one constant (`_PhotoTile.side`).

**Tests:**
- **normal:** the tile is 104 × 104;
- **edge:** its image is decoded at 2 × 104 × the pixel ratio wide;
- **worst:** never the photo in full (no height given, so its shape is kept).

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-REP-079 (`flow/reports_edge_flow_test`), red before: a plain `MemoryImage`.
- **The change:** `cacheWidth` on the tile's image; `_PhotoTile.side` used by both tiles. The report goldens pass as they were.

### Group 9: My reports (2026-12-02): P-88, P-89
**Already right:**
- **The list:** paged by `PagedLoader` (P-27), with a skeleton, an empty page, Retry, and a 429 that waits and then asks again; pull to refresh keeps the list and waits on its own `done` (P-26), and is ignored while a load runs.
- **A report:** opens in full in a sheet; its photos cannot be downloaded (FR-INC-06); the route's permission is the router's (step 7).
- **New Report:** the list reloads on return; `bloc.add` after the push is safe, since go_router 17.5 completes a push only when it is popped, with My Reports still below.

#### P-88 (should, a navigation bug): Check My Reports put a second My Reports on top
**Evidence:** after a filing whose answer was lost or unreadable, the report offers Check My Reports, which did `pushReplacementNamed(myReports)`. Opened from My Reports' New Report, that replaced the report with a second My Reports above the first: Back showed My Reports again. No test tapped the button (TC-REP-056 stopped at finding it).

**Proposal:** New Report opens the report with `?from=reports`; the route tells the screen (`fromMyReports`), and Check My Reports then goes back to that list, which reloads as it already does on return. From the Check tab or a result, it still replaces the report with My Reports.

**Tests:**
- **normal:** from the Check tab: My Reports, and Back to the tab;
- **edge:** from My Reports: the list reloads;
- **worst:** one My Reports only, and Back leaves it.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-REP-080 (`flow/reports_edge_flow_test`), red before: two My Reports.
- **The change:** `ReportIncidentScreen.fromMyReports`, set by the route from `?from=reports` (`ReportIncidentScreen.from`, `fromMyReportsValue`); Check My Reports pops when it is set.

#### P-89 (nice, duplication): a report's details written twice
**Evidence:** the photo count, check and retail user (`_Meta` three times in a `Wrap`) were written in both the row and the sheet.

**✅ Fixed 2026-12-02:** one `_ReportMeta`, used by both; the layout is the same, and the My Reports goldens pass as they were.

### Group 10: History and a session's checks (2026-12-02): P-90
**Already right:**
- **Search:** typed with a 400 ms pause (`restartable`); only a serial or a reference number is sent, anything else never, and said so (F-4), on a refresh or a retry too (`refuses`).
- **The list:** paged by `PagedLoader` (P-27); a cursor goes back only to the list that gave it; a 429 keeps the filters as tapped and asks once when the wait ends.
- **The chip counts:** asked alongside the first page and dropped when the list changed meanwhile (`generation`); with the phone's days they are the kept checks' (the UTC rule).
- **What a check shows:** its serial, reference, way, session and city, never a hidden code; a tracking log is numbered only for a serial search.
- **A session's checks:** opened by a tap in the app only; the app declares no deep links (the manifest's one intent filter is the launcher's); the route's permission is the router's (step 7). Pull to refresh waits on its own `done` (P-26); Profile's counts wait out a 429 (`WaitTimer`).

#### P-90 (nice, fixability): History's chip and filter rules split between the bloc and the screen
**Evidence:** picking a chip turned Genuine or Invalid into the query in the bloc; which chip shows as picked turned the query back in the screen: one rule in two layers (P-38). Reset rebuilt the query field by field in the widget, so a field added to `CheckQuery` later would be dropped without a word (on a session's checks, its `sessionId`); and the filters badge looked at the way and the first day, not the last.

**Proposal:** on `CheckQuery`: `look` and `withLook` (the chip, both ways), `sheetFiltered`, and `withoutSheetFilters` (a `copyWith`, so every other field stays); the bloc and the screen use them, and `widget_decisions_test` keeps the screen from building them again.

**Tests:**
- **normal:** All, Genuine and Invalid read back as picked;
- **edge:** Reset keeps the search, the chip and the session, and drops the way and the days;
- **worst:** an end day alone counts as filtered.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-HIST-070 (`features/history/check_query_test`), red before: the rules did not exist on the query.
- **The change:** as proposed; the History flows, the chip tests and the goldens pass as they were.

### Group 11: Profile (2026-12-02): P-91
**Already right:**
- **Log out:** asked first, run once (`_loggingOut`), and nothing done when the page is gone by the answer (P-20).
- **Support:** each channel the office set, or "Not set"; with no mail or phone app it says so, through the messenger taken before the wait.
- **Language:** the shared sheet, applied only when it changes.
- **Permissions:** only the four the app knows; an unknown or withdrawn key grants nothing (`Permission.fromKey`), and "None" shows for none.
- **The profile:** loaded again after a 403 and kept until the new one is in; the tabs are reached only with a loaded profile (`app_router.dart`), so this tab is never blank in use. The counts are asked for each time the tab shows and on a pull, for a role with History only.

#### P-91 (nice, fixability): the permission rows a list by hand; the tab rebuilt for nothing
**Evidence:** the permissions card listed its four `(permission, icon, title)` by hand: a fifth `Permission` would be granted by the server and missing from Profile without anything failing. `context.watch<ProfileCubit>()` rebuilt the whole tab on every status change (loading, failure), though only the profile is read. A doc comment from before `TabVisibility` ("Whether the tab was in view…") was left over `_loggingOut`.

**Proposal:** the rows from `Permission.values`, each icon and title from an exhaustive `switch`, so a new permission does not compile without its row; `select` the profile; the comment removed.

**Tests:**
- **normal:** a supervisor sees the four rows by their names;
- **edge:** only what the role has; unknown keys are not shown;
- **worst:** every `Permission` has its row.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-PROF-041 also checks every `Permission.values` has its row (green before and after: it pins the change).
- **The change:** `_permissionRow` with an exhaustive switch; `select` for the profile; the comment gone. The Profile goldens pass as they were.

### Group 12: the shell, the "not available" page, the shared widgets (2026-12-02): P-92, P-93
**Already right:**
- **The shell:** only the tabs the role may use (`routePermissions`); Back on another tab goes to Check; the current tab tapped goes to its first screen.
- **"Not available":** Try Again only, through the Splash guard.
- **`AppPaginatedList`:** every status in one place; the next page is asked for only after a page that arrived, a failed page waits for Retry, and repeats are dropped by the bloc (`droppable`).
- **The banners:** `FailureBanner` over `ErrorBanner`, one layer each (a 429 counts down over the plain banner), with the reference, read as a live region.
- **The offline banner:** follows the link only and sends nothing again; shown after 1 s offline, gone at once online; the tree below is kept.

#### P-92 (should, a race): the offline banner could stick on a stale first answer
**Evidence:** `NetworkStatusShell` listens to the link's changes and also asks once how it is. That first answer applied even when a change had come in before it, though it was older: started offline, the link back (a change: online), then the first answer, read while offline: the banner showed online, until the next change. The other way round, a late "online" hid a real "offline".

**Proposal:** once a change is heard, the first answer changes nothing.

**Tests:**
- **normal:** a first answer "offline" alone: the banner after 1 s;
- **edge:** offline heard, then a late "online": the banner stays;
- **worst:** online heard, then a late "offline": no banner.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-ERR-058 (`shared/widgets/network_status_banner_test`), red before (edge and worst).
- **The change:** `_heard`, set by the stream, and the first answer applied only without it. TC-ERR-037 … -045 pass as they were.

#### P-93 (nice, timing): a countdown ended up to a second late
**Evidence:** `RetryCountdown` ticked every second from its start (`Timer.periodic`), not on the seconds left: a 1.5 s wait showed 1 until 2 s, so Try Again opened up to a second after `Retry-After`. Every wait uses it: the banner, Try Again, Send Again, Check Serials.

**Proposal:** one timer to the moment the number shown next changes (`left % 1000`, or a second), set again each time; early or late (a phone asleep), it counts from the clock again.

**Tests:**
- **normal:** 30 s shows 30, then 29;
- **edge:** 1.5 s shows 2, 1 at 0.5 s, 0 at 1.5 s;
- **worst:** no wait, or one over: 0 at once.

**✅ Fixed 2026-12-02:**
- **Tests first:** TC-ERR-059 (`shared/widgets/retry_countdown_test`), red before: no 1 at 0.5 s.
- **The change:** as proposed; TC-MIG-100, the 429 flows and `RetryButton` pass as they were.

### Step 8 summary (2026-12-02)
All 12 groups checked against one list (security, correctness, readability, performance, tests). 16 findings, P-78 … P-93, all fixed with their tests first:
- **Bugs (7):** P-82 (Contact Support silent without a phone app), P-83 (the torch threw before the camera started), P-84 (a large stack froze the screen), P-86 (the photo hour ended silently after a sleep), P-88 (a second My Reports), P-92 (the offline banner on a stale answer), P-87 (photo tiles decoded in full: memory).
- **Readability, rebuilds and fixability (9):** P-78, P-79, P-80, P-81, P-85, P-89, P-90, P-91, P-93.
- **No security hole** was found in the pages: Step 7's rules held on every page (secrets, screenshots, the server's text, route permissions, 429 waits, double sends).

## Step 9: responsive review (2026-12-02)
The user's phone showed the History search hint "Serial or reference number" on two lines, so its box grew, where a large phone shows one line. It also showed the chips row cut at the screen's edge. The user called this a major issue found all over the app, and asked for every such bug to be found first and fixed later, group by group.

**The rules (the user's decisions of 2026-12-02):**
- **Phones from 320 to 430 dp:** a text that is **one line on a large phone (430 dp)** at a font size up to **1.3×** stays **one line on every phone** at that size. It fits by **shrinking only that text, to 80% at most**; the layout, the spacing and the 48 px touch targets stay. Where 80% is not enough, the wording is shortened (the user approves each), or the layout changes.
- **Groups and rows:** what is all visible on a large phone (a row of chips) is all visible on a small one, and a group of chips keeps the rows it has there.
- **1.5×, 2× and 3× (the accessibility sizes):** text may wrap, so it stays large, but nothing is cut ("…") and nothing overflows.
- **Tablets (600–800 dp, both ways up):** nothing overflows.
- **Languages:** English, Bangla and Chinese.

**How it was found: the sweep (`test/responsive/responsive_sweep_test.dart`, run by `SWEEP=1 flutter test test/responsive`; it reports and never fails):**
- **The scenes:** 43, reached through the app with the flow harness and the Postman examples. They cover the logged-out pages, the Check tab, every kind of result, Scanner Mode, the Serial Stack, Report and My Reports, History and Sessions, Profile, the sheets, the dialogs and the offline banner.
- **The sizes:** each scene in each language at 5 phone widths (430, 412, 393, 360, 320 dp) × 6 font sizes (1.0 to 3.0), plus 3 tablet sizes: 4,257 configurations.
- **What it looks for:**
  - **overflow:** any layout error;
  - **cut:** text past its line limit;
  - **wraps on narrow:** a text, or a group's rows, at one line on 430 dp and more on a narrower phone, at the same font size. Each comes with its **fit**: the share of its one line that has room at 320 dp, which says whether shrinking (80% or more) is enough;
  - **cut sideways:** a scrolling row wider than the screen.
- **The output:** a report and screenshot pairs (430 dp and 320 dp) in `build/responsive/`.
- **Then by eye:** the pairs were looked at, which found what the detectors cannot see (P-109).

**Results:** 178 candidates, grouped by their source below into **18 findings**. The fit is given as at 1.0× / 1.3× at 320 dp.

### Shared components: one fix covers many pages
#### P-94 (must): a search hint takes two lines and the box grows
- **Evidence:** `AppSearchField` has `hintMaxLines: 3` on purpose, so the hint wraps where it does not fit.
  - History: "Serial or reference number" wraps from 412 dp at 1.0× (fit 53% / 59%). There is no room beside the filter button: the user's screenshot.
  - The retail picker: "Part of a name, or a whole email" (86% / 67%).
  - The check picker (95% / 74%).
  - In all three languages.
- **Also:** at 2× and 3× the hint is cut at 3 lines.
- **Proposal:**
  - The hint stays on one line, shrinking to fit.
  - History's hint, at 53%, needs shorter wording ("Serial or reference") or more room: a smaller filter button, or the filter inside the field as its suffix.
  - At 1.5× and above it may wrap, and is never cut.

#### P-95 (must): the History chips are cut at the screen's edge
- **Evidence:** the result chips (`history.chips`, a sideways-scrolling row) are wider than the screen from 393 dp, in all languages: "Invalid 16" is cut. In the filter sheet, the four way chips take two rows from 393 dp (en, zh).
- **Proposal:** the chips share the width and shrink their text to fit, so all three show on every phone. The way chips keep one row.

#### P-96 (should): the counters split onto two rows
- **Evidence:** `SessionCounters` ("0 Scanned · 0 Genuine · 0 Invalid", and "Remaining") wraps to two rows from 360–412 dp. This happens in Scanner Mode, its summary, the Serial Stack's results and each Sessions row, in all languages. The screenshot shows "0 Invalid" alone on a second row at 320 dp, 1.3×.
- **Proposal:** one row on every phone, with each counter shrinking to fit.

#### P-97 (should): a report's details wrap to two rows
- **Evidence:** My Reports' row and sheet put the photo count, the check reference and the retail user on two rows from 412 dp (all languages).
- **Proposal:** one row, shrinking to fit.

#### P-98 (must): an app bar title is cut
- **Evidence:** "Scanner Mode" shows as "Scanner Mo…" at 320 dp, 1.3×, where the torch button takes room.
- **Proposal:** `NavyAppBar`'s title shrinks to fit, and is never cut.

#### P-99 (must): a field's error message is cut at normal size
- **Evidence:** the Check tab's serial field shows "A serial has digits only, up to 19 d…" at **320 dp, 1.0×**; the same happens in Bangla and Chinese at 1.15×. The field allows its error one line.
- **Proposal:** an error is a sentence, so it gets the lines it needs (`errorMaxLines`) and is never cut, in every field.

#### P-100 (should): the role dropdown's hint is cut
- **Evidence:** Sign Up's role field shows "একটি ভূমিকা বেছে নিন" cut at 320 dp, 1.15× (Bangla); English is cut at 2×.
- **Proposal:** the dropdown's hint shrinks to fit, and is never cut.

#### P-101 (must): History's rows wrap their lines
- **Evidence:** `CheckTile` puts the Genuine/Invalid badge beside a column of lines, so the column is narrow.
  - "Paracetamol 500 · Batch B-1042" wraps from 412 dp (fit 58% / 57%).
  - The date (77% / 52%) and "Checked by Asha Rao" (86% / 55%) wrap too.
  - This is in History and the check picker, in all languages.
- **Proposal:** a layout change. The badge stays on the serial's line; the lines below take the card's full width and each shrinks to fit.

#### P-102 (should): a row's result line wraps
- **Evidence:** `ScanResultRow` wraps "Genuine Product · Paracetamol 500" from 360 dp (95% / 74%) in the Serial Stack, Scanner Mode and its summary, in all languages.
- **Proposal:** it shrinks to fit.

#### P-103 (should): row titles wrap
- **Evidence:** `IconActionTile` wraps Profile's rows ("Support Contact", "Change Password", the email) and the Check tab's tools ("Report Incident", "সিরিয়ালের তালিকা") at 320 dp, 1.15–1.3× (87–99%). Profile's counts labels do the same (96% / 85%).
- **Proposal:** they shrink to fit.

### Pages
#### P-104 (must): lines beside a button or badge on the result page and Profile wrap
- **Evidence:**
  - "Karim Supervisor · Supervisor" in the new Checked By box wraps from 412 dp at 1.0× (fit 66%).
  - The consumer check's "Hidden Code Check" beside its badge (69% / 41% in Bangla).
  - The distributor's name beside its icon (69% / 41%).
  - Profile's name (53% at 1.15×).
  - The result card's "Checked Nov 25, 2026 9:14 AM · Dhaka" (88% / 78%).
- **Proposal:**
  - The lines with fit 80% or more shrink.
  - The others need room: the Checked By name on one line and the role in a smaller line below it (the user's choice); the badge or icon above or below its text; or a shorter text.
  - **Asked of the user.**

#### P-105 (should): Sessions' date lines wrap
- **Evidence:** "Last Scan: Nov 10, 2026 4:32 PM", "Started …" and "Scanner Mode" wrap at 320 dp, 1.15–1.3× (83–98%), in all languages.
- **Proposal:** they shrink to fit.

#### P-106 (decision): sentences that are one line on a large phone
- **Evidence:** 40-odd full sentences are one line at 430 dp and two on a narrower phone. Their fit is 65–83%:
  - the not-found hints card;
  - Login's line "Enter your email and password to check products.";
  - the copyright and "Only authorized users…" in the footer;
  - the offline banner;
  - Forgot's "If the address has an account, a code was sent.";
  - the photo note in Report;
  - the stack's count line;
  - empty-state bodies.
- **Proposal:** shrinking them to 65% makes them hard to read, and shortening each costs meaning in three languages. **Asked of the user:** keep them one line (shortened and shrunk), or let full sentences wrap while every label, title, button, chip and row line stays one line.
- **Decided 2026-12-03 (the user):** full sentences wrap; every label, title, button, chip and row line stays one line.

#### P-107 (should): headlines and titles wrap
- **Evidence:** these wrap at 320 dp, 1.15–1.3× (71–91%):
  - "Login to Track & Trace", "Sign Up to Track & Trace";
  - Change Password's headline;
  - the sheet title "Choose a Retail User";
  - the Log Out dialog's title (Bangla);
  - the empty-state titles ("Not a Serial or a Reference Number").
- **Proposal:** they shrink to fit.

#### P-108 (should): buttons and links wrap
- **Evidence:**
  - "Choose a Retail User (optional)" (83% / 73%) and "Link One of Your Checks (optional)" (91% / 73%) on Report;
  - "Scan More" (95% / 88%);
  - "সহায়তায় যোগাযোগ করুন" (99% / 90%).
- **Proposal:**
  - They shrink to fit.
  - At 1.3× the two Report links need 73%, so "(optional)" moves to a smaller line, or is dropped (**asked of the user**).

#### P-109 (must): the camera area at 320 dp
- **Seen in the screenshots:** at 320 dp, 1.3×, Scanner Mode's hint "PLACE THE QR CODE INSIDE THE FRAME" is **clipped at its top** under the app bar, and the Check tab's camera hint wraps (93% / 83%).
- **Also:** the scanning pill "Looking for a QR code · hold steady" wraps at 1.3× (89%), and the camera title "Check Authenticity" is cut at 2×.
- **Proposal:** the camera area keeps room for its title and hint at every size; the hint and pill shrink to fit.

#### P-110 (must): the live result card is cut
- **Evidence:** Scanner Mode's live card cuts "1000311 · Paracetamol 500" at 320 dp, 1.3×, and "Invalid Product" at 2×.
- **Proposal:** each line shrinks to fit at up to 1.3×, and wraps, never cut, above that.

### Larger fonts (1.5× to 3×)
#### P-111 (must): cut or overflowing at the accessibility sizes
- **Evidence:**
  - The retail and check pickers overflow at 3× (Bangla, 16 and 39 px), and the filter sheet's row at 320 dp, 3×.
  - Cut at 2–3×: the Check tab header's "Ziska Pharma", "Choose Dates", the reference in My Reports' row and sheet, and button labels past two lines ("Check Another Item", "Start Another Stack", Bangla "ঘটনা রিপোর্ট করুন").
- **Proposal:** at these sizes text wraps, and sheets and rows grow or scroll. Nothing is cut.

**By design, not a finding:** My Reports' row cuts a report's note at two lines; the row opens the full report.

**Fix order (each after the user's "go", tests first, as in Step 8):**
1. A shared `OneLineText` (`lib/shared/widgets/`): one line, shrinking to fit down to 80%; above 1.3× it wraps instead, never cut. With it, P-94, P-98, P-100, P-102, P-103, P-105 and P-107.
2. The groups: P-95, P-96 and P-97.
3. Messages and errors: P-99.
4. The layouts: P-101, P-104 and P-109, with the user's choices.
5. P-108 and P-110.
6. Large fonts: P-111.
7. The sentences: P-106, as the user decides.

Each group's sweep checks become a real test: one line at 320–430 dp, 1.0–1.3×, three languages.

### Step 9, group 1 fixed (2026-12-02): P-94, P-98, P-100, P-102, P-103, P-105, P-107
- **`OneLineText`** (`lib/shared/widgets/one_line_text.dart`): one line, drawn smaller where it must, to 80% at most; past that it wraps at its full size; above 1.3× it simply wraps; never cut. A render object, so it works in list tiles, in a field's hint and inside `IntrinsicHeight`.
- **Used for:**
  - search and field hints (`AppSearchField`, `AppTextField`); the role dropdown's hint (`AppDropdownField` works out a smaller hint size, since `DropdownMenu` takes a string);
  - `NavyAppBar`'s title;
  - `ScanResultRow`'s lines (with its padding tightened to 16 / 16 / 12, the user's choice);
  - `IconActionTile`'s title and subtitle, and Profile's counts labels;
  - Sessions rows;
  - the titles of `AuthPage`, `GradientHeader` (Change Password), `AppBottomSheet`, `showConfirmDialog` and `AppEmptyState`.
- **History's filters** sit inside its search box (the user's choice), so the hint has room.
- **Shorter wordings (approved by the user):**
  - History's hint "Serial or reference" (Bangla "সিরিয়াল বা রেফারেন্স");
  - the retail picker's "Name or email" (Bangla and Chinese to match);
  - the Bangla Login and Sign Up headlines;
  - the Bangla title "খুচরা ব্যবহারকারী বেছে নিন".
- **Tests:**
  - TC-UI-240, the widget;
  - TC-UI-241, the gate: 15 pages × 3 languages × 5 widths × 3 sizes. It was red on 37 of 46 before the fix and is green now.
- **Screenshots:** 53 goldens redrawn after review: the hint drawn as a widget (sub-pixel), the filter in the box, the tighter rows.

### Step 9, group 2 fixed (2026-12-02): P-95, P-96, P-97, and P-112
**P-112 (should, found by the group detector after group 1):** the Report page's photo tiles and "Add Photo" took two rows from 360 dp, where they are one row on a 430 dp phone.

**The change:**
- **`OneLineGroup`:** the `_OneLine` render object round a `Wrap`. A `Wrap` with no width limit is one row; given the room, it wraps. So a group keeps one row, drawn smaller to 80% at most, and takes two rows past that (the user's choice for History's chips: all visible, never cut, never tiny).
- **Where it is used:** History's chips (they no longer scroll past the screen's edge), the filter sheet's way chips, `SessionCounters` and My Reports' details.
- **`CountChip`:** a little tighter (side padding 12, count badge padding 4), so History's chips fit one row on more phones.
- **At a large font:** a chip's label may wrap inside the chip, never past the screen.
- **Report's photo tiles:** they get smaller, never under the room for three in a row (85 px at 320 dp), rather than being drawn smaller as a whole, so a photo's remove button keeps its size.

**Tests:**
- TC-UI-242, the group widget.
- TC-UI-243, the groups gate: 9 pages × 3 languages × 5 widths × 3 sizes, red on 22 of 27 before, green now. A `RenderWrap`'s intrinsic width leaves out the gaps between its children, so the gate adds them.

**Screenshots:** 19 goldens redrawn after review: History's chips in one row, the counters, My Reports, Scanner Mode.

### Step 9, group 3 fixed (2026-12-02): P-99
- **The change:** the theme gives a field's error and helper up to 10 lines (`errorMaxLines`, `helperMaxLines`; Flutter's default is one, cut with "…"). Every field takes it: `AppTextField`, `AppPasswordField`, `AppDropdownField` (from the theme), Login and the new-password fields. An error is a sentence: it wraps, never cut.
- **Tests:** TC-UI-244: the theme, and the Check tab's refused serial, a failed login and Login sent empty, in three languages, at 430 to 320 dp and 1.0× to 3.0×. It was red before: the serial's error was cut at 320 dp, 1.0×, and Login's errors at large sizes. Green now.
- **Screenshots:** no golden changed: the errors in them already fitted one line.

### Step 9, group 4 fixed (2026-12-02): P-101, P-104, P-109
**The user's choices:** Checked By shows the role on a smaller second line; the consumer check's badge sits below "Hidden Code Check"; the result card's time and city are two lines.

**The change:**
- **History's rows (`CheckTile`, P-101):** the top line holds the number (in a tracking log), the serial and the badge; the product and batch, the time, who checked it and the city each take the card's full width, as `OneLineText`.
- **The result page and Profile (P-104):**
  - `CheckedByCard`: the name, then the role in a grey caption; the `checkedByValue` text is gone.
  - `ConsumerCheckCard`: always the column, the badge below its label (at a large font it already was).
  - `VerificationResultCard`: "Checked {time}" (`resultCheckedWhen`), then the city or "Location unknown" on its own line; `resultCheckedAtPlace` is gone.
  - The distributor's name, Profile's name, My Reports' dates and `LabelValueRow`'s value shrink to fit.
- **The camera (P-109):** the Check tab's and Scanner Mode's hints and `AppPill`'s label (the scanning pill, and every badge) are `OneLineText`. Scanner Mode's hint is no longer clipped at 320 dp, 1.3×: it now takes one line.

**Tests:** TC-UI-245: 10 pages × 3 languages × 5 widths × 3 sizes, plus the three layouts. It was red before ("Paracetamol 500 · Batch B-1042", "Karim Supervisor · Supervisor", "Hidden Code Check" and more wrapped); green now. The tests that read the old one-line texts read the two lines now.

**Screenshots:** 57 goldens redrawn after review: the results, History, Profile, Scanner Mode and the Check tab.

**Sweep:** 88 findings now (115 before this group).

### Step 9, group 5 fixed (2026-12-03): P-108, P-110
**The user's choices:** "(optional)" leaves Report's two links and stands on a small grey line under each; the Bangla "Add Photo" is shortened to "ছবি যোগ".

**The change:**
- **`AppButton`'s label** is a `OneLineText`: one line up to 1.3×, drawn smaller to 80%, then wrapping; above 1.3× it wraps with no limit. It is never cut (it was two lines, then "…").
- **Report's links** (`_OptionalLink`): the link on one line, and `optionalNote` ("(optional)") below it. `reportChooseRetailUser` and `reportChooseCheck` lose "(optional)" in all three languages.
- **Scanner Mode's live card (P-110):** its title and its "serial · product" line are `OneLineText`, so they are never cut.
- **The Add Photo tile's label** is a `OneLineText`; the Bangla label is shortened to fit 85 px at 1.3×.

**Tests:** TC-UI-248: 9 pages × 3 languages × 5 widths × 3 sizes, plus "(optional)" under its link. It was red on 12 before (Scan More, the links, the live card, Add Photo); green now.

**Screenshots:** 55 goldens redrawn after review: every button's text moves by under a pixel; Report's links take two lines each.

### Step 9, group 6 fixed (2026-12-03): P-111
**The rule:** above 1.3× the font, text wraps and keeps its size; nothing is cut and nothing runs over an edge.

**The change:**
- **The Check tab's camera title** ("Check Authenticity") is a `OneLineText`. Above 1.3× it wraps, and the title row is measured on the theme's font for as many lines as it takes, so the hint and the frame move down to make room. It was one line with "…".
- **The Check tab header's organisation name** ("Ziska Pharma"), **"Choose Dates"** (History and Sessions) and **My Reports' meta lines** (photos, retail user) are `OneLineText`; they were one line with "…".
- **The role dropdown's hint** wraps above 1.3× (`hintMaxLines`), and the box grows.
- **The app bar's title:** the bar is one row high, so above 1.3× the title cannot wrap either. It is drawn smaller only as far as it must to fit (`FittedBox`), never cut: the one place where a large font shrinks.
- **The pickers (`AppBottomSheet`, `fill`):** the title and the search share at most 60% of the sheet and scroll there, so the list always keeps the rest. At 3× the Bangla check picker's wrapped title left the search no room (12 px over).

**Tests:** TC-UI-249: the 44 pages of the sweep × 3 languages × 320 and 360 dp × 1.5, 2 and 3×. It was red on 90 before (Ziska Pharma, the camera title, Scanner Mode's title, the dropdown hint, Choose Dates, the picker); green now.

**Screenshots:** 3 goldens redrawn after review: the Bangla Check tab at 1× (the title moves by under a pixel) and at 2× (the title is no longer cut), and the long texts of My Reports (a long retail user wraps instead of "…").

### Step 9, group 7 decided (2026-12-03): P-106
**The user's choice:** a full sentence may wrap on a small phone. Every label, title, button, chip and row line keeps one line.

**The sweep** (`SWEEP=1 flutter test test/responsive/responsive_sweep_test.dart`) now lists two cases apart, by the user's choices, and does not count them as findings:
- **Sentences:** the text ends like a sentence (`.`, `।`, `。`, `!`, `?`) or has 6 words or more (`isSentence`). There are 35: messages, hints, the footer, the offline banner, the photo note, and the stack's count line ("3 of 50 serials · 1 repeated, sent once").
- **Groups at two rows:** a `OneLineGroup` whose one row would need less than 80% (group 2's choice). There are 14: Scanner Mode's and Sessions' counters, History's chips at 320 dp and 1.3×, and the filter sheet's way chips.
- **My Reports' note preview** is cut at two lines on purpose (`isNotePreview`), as in TC-UI-249.

**The count:** 178 findings at the first sweep, 88 after group 4, **0** now. There is no overflow and no cut text at any size, no line that wraps against the rule, and nothing past the screen's edge.
