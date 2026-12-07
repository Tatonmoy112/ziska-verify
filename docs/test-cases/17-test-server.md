# STG: Integration with the backend's test server

| Field | Value |
|---|---|
| Spec | final.md §17 (environments), §15 (contract); app API guide |
| Server | `https://testapp.protecb.com`, client `ziska-test` (the staging build, `config/staging.json`) |
| Automated in | `test/staging/` (the server's real answers, saved by `tool/staging_check` and replayed offline from `test/fixtures/staging/`), `test/app/config/app_config_test.dart` |
| Record | [staging-integration-2026-11-22.md](../staging-integration-2026-11-22.md) |
| Format | [Case format and type tags](README.md#3-case-format) |

The integration runs one step at a time. For each step, the cases come first (normal, edge, worst), then the checker against the server, then tests on its real answers, then the screens on the emulator.

## Step 1. Connection and errors

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-001 | The public roles as the server sends them | POS | P1 | AUTO | ✅ `staging/step1_connection_test` | The server's real `roles/requestable` answer | Read it with the app's Request access service | Distributor (2) and Retail seller (1), in the server's order | Guide §3.9 |
| TC-STG-002 | A route needing a login, asked without one | NEG | P1 | AUTO | ✅ `staging/step1_connection_test` | The server's real `401` answer for `formats` | Read it with the app's client | "Not logged in" (`unauthenticated`), status 401, with its reference | Guide §1 |
| TC-STG-003 | An unknown route | NEG | P2 | AUTO | ✅ `staging/step1_connection_test` | The server's real `404` answer | Read it with the app's client | "Not available" (`not_found`) with its reference | Guide §1 |
| TC-STG-004 | Request access offers the server's roles | POS | P1 | AUTO | ✅ `staging/step1_connection_test` | The real roles answer through the whole app | Login → Request access → open the role list | Distributor and Retail seller offered | Guide §3.9 |
| TC-STG-005 | The server address: host alone, https | WORST | P1 | AUTO | ✅ `app/config/app_config_test` | `API_BASE_URL` as the whole API address, with a path, a query, a fragment, a login, a placeholder, no scheme; with spaces, two slashes, capitals, a port | Start a build | The whole API address refused with a message naming the host to use and `CLIENT_SLUG`; the other bad ones refused; the good ones read as `https://host[:port]` | final.md §12, §17 |
| TC-STG-006 | The client name | WORST | P1 | AUTO | ✅ `app/config/app_config_test` | `CLIENT_SLUG` `ziska-test`, `ziska`; then with capitals, a space, `/`, `_`, a leading `-`, empty, a placeholder; with surrounding spaces | Start a build | Lower-case letters, digits and `-` accepted (spaces around removed); the rest refused at start (the server answers 404 for any other name) | Backend review 2026-11-18 |
| TC-STG-007 | The staging app on a phone reaches the server | E2E | P1 | DEVICE | ✋ | Staging build on the emulator or a phone | Open the app; Login → Sign Up | Login shows; Sign Up's role list comes from the server (Distributor, Retail seller) | final.md §17 |

## Step 2. Login and staying logged in

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-008 | A new phone: login, the emailed code, in | POS | P1 | AUTO | ✅ `staging/step2_login_session_test` | The server's real answers: login `code_sent`, verify-phone `logged_in`, `me`, `formats` | Log in; enter the code | The login sends email, password and phone ID only; the code goes with the server's challenge and the same phone ID; both passes stored; the Check tab with the official's name | Guide §3.1, §3.2 |
| TC-STG-009 | A trusted phone logs in without a code | POS | P1 | AUTO | ✅ `staging/step2_login_session_test` | The real `logged_in` answer of a login on a trusted phone | Log in | Straight in: no code screen, no verify-phone | Guide §3.1 |
| TC-STG-010 | Renewal with the real answer | STATE | P1 | AUTO | ✅ `staging/step2_login_session_test` | A request answering `token_expired`; the real `auth/refresh` answer | Open History | One renewal; both new passes stored; the request sent once more with the new pass | Guide §3.4 |
| TC-STG-011 | Logout as the server accepts it | NET | P1 | AUTO | ✅ `staging/step2_login_session_test` | The real logout answers: bare → 200, empty JSON body → `400 validation_failed` | Log out | Sent with no body and no type; Login; passes deleted, the phone ID kept; the 400 read as a validation error | Guide §3.5; data-flow Q4 |
| TC-STG-012 | A used refresh pass is refused | WORST | P1 | AUTO | ✅ `staging/step2_login_session_test` | The real `401` for a refresh pass already used | A request expires | Login; passes deleted; the phone ID kept | Guide §3.4 |
| TC-STG-013 | A pass ended elsewhere | WORST | P1 | AUTO | ✅ `staging/step2_login_session_test` | The real `401` after a logout | Open History | Login | Guide §3.3 |
| TC-STG-014 | Login, restart, logout and login again on a phone | E2E | P1 | DEVICE | ✋ | Staging build on the emulator or a phone; the test login; its inbox | Log in (code from the email); close and reopen the app; log out; log in again | In with the code; still in after the restart (the server's name and organisation shown); Login after logout; the next login needs no code | Guide §3 |

## Step 3. Profile and permissions

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-015 | Profile shows the server's profile | POS | P1 | AUTO | ✅ `staging/step3_profile_test` | The real `GET me` (name and email replaced): Supervisor, four permissions, organisation, support with both values `null`, no `password_change_pending` | Open Profile | Name, role, organisation, email; the four permissions by name; "Not set by your office"; no password reminder | Guide §3.8 |
| TC-STG-016 | A new account's counts | EDGE | P2 | AUTO | ✅ `staging/step3_profile_test` | The real empty `GET checks` (totals all 0) | Open Profile | 0, 0, 0: never blank, never the error | Guide §5 |
| TC-STG-017 | The tabs and tools the permissions open | ROLE | P1 | AUTO | ✅ `staging/step3_profile_test` | The real profile and empty lists | Look at Check; open History | Check, History and Profile tabs; the camera, Scanner mode, Report incident and My reports; no text field and no stack tile (N26); History opens without an error | Guide §4; final.md N26 (QR only, 2026-12-06) |
| TC-STG-018 | Profile and tools on a phone | E2E | P1 | DEVICE | ✋ | Staging build, logged in with the test login | Open Profile; open Check and scroll | The server's name, role, organisation, email; counts 0; the four permissions; support not set; every tool on Check | Guide §3.8, §4 |

## Step 4. One check

The app checks by QR code only (final.md N26, 2026-12-06), and the test server's items have no QR codes yet. STG-019 … -022 replay the real answers recorded for typed serials on 2026-11-22 to a scan; an answer's shape does not depend on the way (guide §4.2).

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-019 | Genuine: every field as sent | POS | P1 | AUTO | ✅ `staging/step4_lookup_test` | The real `valid` answer recorded for serial `1` on 2026-11-22, replayed for a scan (the test server has no QR codes yet; an answer's shape does not depend on the way, guide §4.2) (Napa Extra 500, batch ZT-2509-001, no picture) | Scan a QR | `{way: qr, value: <the code>}` sent; "Genuine Product"; the reference; product, generic and short name, batch, made and expiry dates, masked code; "No picture for this product" | Guide §4.2 |
| TC-STG-020 | A genuine item checked again is genuine | POS | P1 | AUTO | ✅ `staging/step4_lookup_test` | The real answer to a second check, once `warning` / `checked_before`, edited to backend DEC-431's answer (to re-record when the test server has it); replayed for a scan (the test server has no QR codes yet; an answer's shape does not depend on the way, guide §4.2) | Scan a QR | "Genuine Product"; no check number; never Invalid | Guide §4.2; backend DEC-431 |
| TC-STG-021 | Not in a batch: no item | EDGE | P1 | AUTO | ✅ `staging/step4_lookup_test` | The real `unassigned` answer (only `ref` and `result`), recorded for serial `1000001`, replayed for a scan (the test server has no QR codes yet; an answer's shape does not depend on the way, guide §4.2) | Scan a QR | "Invalid Product"; the reference; no error | Guide §4.2 |
| TC-STG-022 | Not found | NEG | P1 | AUTO | ✅ `staging/step4_lookup_test` | The real `not_found` answer, recorded for serial `1234567890`, replayed for a scan (the test server has no QR codes yet; an answer's shape does not depend on the way, guide §4.2) | Scan a QR | "Invalid Product"; the reference; what was scanned | Guide §4.2 |
| TC-STG-023 | A QR from the camera | POS | P1 | AUTO | ✅ `staging/step4_lookup_test` | The real `not_found` answer for a QR | Show the link `https://www.ziskaverify.com/q/Q8F2KD91XA7M` to the camera | `{way: qr, value: Q8F2KD91XA7M}` sent; "Invalid Product" | Guide §4 |
| TC-STG-024 | What the app never sends | NEG | P3 | AUTO | ✅ `staging/step4_lookup_test` | The real answers: the hidden-code way → 400; letters in a serial → 200 `not_found` | Read them | The 400 is a validation error with its reference; the 200 is read as not found (the app refuses letters before sending) | Guide §4; B5 |
| TC-STG-025 | One scan of each result on a phone | E2E | P1 | DEVICE | ⛔ blocked until the test server's items have QR codes (`docs/backend-requests/2026-12-06-qr-only.md`) | Staging build, logged in; the QR codes of the test server's items | Scan each | Genuine every time (a repeat too, since backend DEC-431); Invalid for not in a batch and for not found; each with the server's reference and fields; the loader while it waits | Guide §4.2; final.md N26 (QR only, 2026-12-06) |

## Step 5. History and the sessions list

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-026 | The real first page | POS | P1 | AUTO | ✅ `staging/step5_history_test` | The real first page: 13 checks, totals 3 / 0 / 5 / 5 (the official's name replaced; the two checked-before checks edited to genuine, backend DEC-431, to re-record) | Open History | The chip counts 13, 3, 0, 5, 5; a not-found row titled by its reference; "Checked by …"; the newest at 12:36 PM (Dhaka). With the real `result=valid` page: its one recorded check listed, the chips still 13 and 3 | Guide §5; backend DEC-431 |
| TC-STG-027 | The real pages and cursors | STATE | P1 | AUTO | ✅ `staging/step5_history_test` | The real pages of 5 (cursors `9`, `4`, then none) | Scroll to the end | Cursors sent as text in order: none, `9`, `4`; the oldest check reached; no error | Guide §5 |
| TC-STG-028 | A serial search: the tracking log | POS | P1 | AUTO | ✅ `staging/step5_history_test` | The real answer to `search=1` (3 checks) | Search `1` | The tracking log of serial 1, "Your checks of serial 1" read by TalkBack, the product | Guide §5; final.md §13.4 |
| TC-STG-029 | No sessions yet | EDGE | P2 | AUTO | ✅ `staging/step5_history_test` | The real empty sessions list | History → Sessions | "No sessions found."; one request | Guide §4.5 |
| TC-STG-030 | History on a phone | E2E | P1 | DEVICE | ✋ | Staging build, logged in, with checks made | History; Valid; Sessions | The server's checks newest first with counts, time and "Checked by"; Valid shows only the genuine ones; Sessions empty until a session exists | Guide §5, §4.5 |

## Step 6. Serial stacks

Withdrawn: not counted and not run; the IDs are not reused.

**Serial Stack: removed (the user's decision of 2026-12-06: the app checks products by QR code only). The app no longer sends `POST lookups/serials` (app API guide §4.7). Its tests, fixtures and golden images are deleted.**

- TC-STG-031 · The real stack of three
- TC-STG-032 · `001` and `1` on the real server
- TC-STG-033 · 51 serials
- TC-STG-034 · The stack in History
- TC-STG-035 · A stack on a phone

## Step 7. Scanner sessions

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-036 | Real scans in a session | POS | P1 | AUTO | ✅ `staging/step7_scan_test` | The real answers to QR A, QR B, then QR A again | Scan them; Finish | One session for all three; the repeat shows as its first scan, with its reference; Scanned 2, Invalid 2, Remaining 4998; "2 products scanned"; the end sent once | Guide §4.3, §4.4 |
| TC-STG-037 | A real answer for another session | WORST | P1 | AUTO | ✅ `staging/step7_scan_test` | The real scan answer, with the checker's session | Scan in another session | Refused (`VerificationReason.sessionMismatch`), never counted | Guide §4.3 |
| TC-STG-038 | The real `session_ended` | NET | P1 | AUTO | ✅ `staging/step7_scan_test` | The real 409, the real answer in a new session | Scan in an ended session | A new session, the scan sent again in it, nothing asked; the real 404 and both real summaries read | Guide §4.3, §4.5 |
| TC-STG-039 | After a crash, the real saved session | WORST | P1 | AUTO | ✅ `staging/step7_scan_test` | The real summary (open, ended, a serial stack) or 404, and the real checks | Open Scanner mode with the session saved | Open: its totals and its two scans back, the next scan in it. Ended, a serial stack or 404: a new session | Guide §4.6 |
| TC-STG-040 | Scanner mode on a phone | E2E | P1 | DEVICE | ✋ | Staging build, logged in; the checker's sessions on the server | Open Scanner mode; Back; History → Sessions; open a session | The camera, the frame, counters at 0, Finish off; the sessions with their counts; a session's checks | Guide §4.3, §4.5 |

## Step 8. Reports, photos and retail users

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-041 | A report and its photo on the real answers | POS | P1 | AUTO | ✅ `staging/step8_report_test` | The real 201s for a report and its first photo | File a note with spaces around it and a photo | The note sent trimmed; "Report 3 filed."; "Photo 1"; the photo sent as `image/jpeg` | Guide §6.1, §6.2 |
| TC-STG-042 | The real 404s on filing | NEG | P1 | AUTO | ✅ `staging/step8_report_test` | The real "Check not found." and "Retail user not found." | File | Each names what is gone | Guide §6.1 |
| TC-STG-043 | The real refusals of a photo | NEG | P1 | AUTO | ✅ `staging/step8_report_test` | The real 409 for a 4th photo; the real 400s, 415 and 404; the real answer for a 3rd photo | Add the photo; read each answer | "The report has 3 photos already." with its reference, the report not filed again; every refusal of its kind; a 3rd photo taken as "Photo 3" | Guide §6.2 |
| TC-STG-044 | My reports from the real list | POS | P1 | AUTO | ✅ `staging/step8_report_test` | The real list of three reports; the same reports over two real pages (`limit=1`, then its cursor) | Open My reports; open the newest; scroll through the pages | Newest first; "3 photos", the check, the whole note of 1,000 characters; over the pages each report once, asked by the cursor | Guide §6.3 |
| TC-STG-045 | The picker with the real empty list | EDGE | P2 | AUTO | ✅ `staging/step8_report_test` | The server has no retail users | Open the picker; search | "No retail user found", before and after a search | Guide §7.1 |
| TC-STG-046 | A report on a phone | E2E | P1 | DEVICE | ✋ | Staging build, logged in | Note with spaces around it; link a check; the picker; a camera photo; file; My reports | The counter leaves out the spaces; the picker empty; filed with its photo; My reports shows it with "1 photo" and its check | Guide §6, §7 |

## Step 9. Request access

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-047 | The real 401 for a used code | NEG | P1 | AUTO | ✅ `staging/step9_signup_test` | The server's real answer to a code already used | Send the request | "The code is wrong or expired…"; the code step stays, with "Send a New Code"; not "Your request was sent" | Guide §3.9 |
| TC-STG-048 | The real 404 "Role not found." | NEG | P2 | AUTO | ✅ `staging/step9_signup_test` | The real 404 | Send the request | "This role is no longer available. Choose another role." | Guide §3.9 |
| TC-STG-049 | The real 400s for a name | NEG | P2 | AUTO | ✅ `staging/step9_signup_test` | The real 400s for 101 letters, and for 99 letters and an emoji | Read them | Validation errors (the app refuses both before sending: TC-MIG-065) | Guide §3.9; B5 |
| TC-STG-050 | Sign Up on a phone | E2E | P1 | DEVICE | ✋ | Staging build, logged out; a new address; its emailed code | Fill the form; Send Code; type the code; Sign Up | "A code was sent to the address."; then "Your request was sent…" | Guide §3.9 |

## Step 10. Password reset and change

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-051 | The real 401 for a wrong current password | NEG | P1 | AUTO | ✅ `staging/step10_password_test` | The server's real answer | Change the password with a wrong current one | "The current password is incorrect." with its reference; still logged in | Guide §3.6 |
| TC-STG-052 | The real forgot and the real wrong reset code | NEG | P1 | AUTO | ✅ `staging/step10_password_test` | The real 200 of forgot; the real 401 of reset | Forgot; reset with a wrong code | The code screen; "The code is wrong or has expired…"; the code step stays | Guide §3.7 |
| TC-STG-053 | The real 403 for a reset password | NEG | P2 | AUTO | ✅ `staging/step10_password_test` | The real 403 | Reset with a password the server refuses | "The password does not meet the rules above."; sent once | Guide §3.6, §3.7 |
| TC-STG-054 | Reset and change on a phone | E2E | P1 | DEVICE | ✋ | Staging build; the test login; its emailed codes | Forgot; reset to the same password; log in; change the password, first with a wrong current one | Back to Login; the next login asks for a code; the wrong current password said so; the change keeps this phone logged in | Guide §3.6, §3.7 |

## Recheck against ProtectB-DOCS (5d96a91)

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-STG-056 | Serial `0`, and serial 1 in 41 characters | EDGE | P3 | AUTO | ✅ `staging/recheck_dec371_test` | The real answers | Look them up | `not_found`, never refused | Guide §4.2; DEC-371 |

**Withdrawn with Serial Stack (2026-12-06):** TC-STG-057 · A stack with `0`, and one with a padded serial.

**Withdrawn with the typed-serial card (2026-12-06: QR only):** TC-STG-055 · Serial 1 typed with 19 zeros.

**Withdrawn with the docs (2026-12-06, final.md N26):** TC-STG-058 · A padded serial on a phone.
