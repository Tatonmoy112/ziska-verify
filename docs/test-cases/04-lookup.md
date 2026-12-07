# LOOK: Single Lookup and Certificate

> **2026-11-16 baseline:** [16-mobile-migration.md](16-mobile-migration.md) replaces conflicting cases for hidden-code input, bulk submission, everyone scope, retail administration, certificates, and email-only access requests. Historical IDs/counts below remain for traceability; do not execute retired cases as release requirements. Current architecture: ../../final.md.


| Field | Value |
|---|---|
| Spec | final.md §12, §13.1, §13.7 |
| API | `GET formats`, `POST lookups` |
| Automated in | `test/flow/lookup_flow_test.dart`, `input_preparation_test`, `result_card_test`, `verification_contract_test`, `lookup_bloc_test` |
| Format | [Case format and type tags](README.md#3-case-format) |

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-LOOK-001 | Formats load once, and a scan is sent | POS | P1 | MOCK | ✅ `flow/lookup_flow_test` | Mock build | Open the Check tab; scan a product's QR | `GET formats` once, no formats retry; `POST lookups` `{way: qr, value: <the 12 characters>}`; still one `GET formats` | §13.1; the user's decision of 2026-12-06 (QR only) |
| TC-LOOK-006 | Valid result screen | POS | P1 | MOCK | ✅ `flow/lookup_flow_test` | Mock build | Serial `1000001`, **Check** | "Genuine Product"; product, serial, masked code, batch, dates; reference `MA-2026-000123` | §13.1; test plan §10, Lookup |
| TC-LOOK-007 | Every result has its own display | POS | P1 | AUTO + STAGE | ✅ `result_card_test` | Fake backend; Staging build, backend test sheet | Look up the test-sheet item for each result | `valid`: "Genuine Product" (green, the shield); every other result "Invalid Product" (red, the cross), the user's decision of 2026-11-29 | §13.1; test plan §10, Lookup |
| TC-LOOK-008 | Every warning reason shown | POS | P1 | AUTO + STAGE | ✅ `result_card_test` | Fake backend; Staging build, backend test sheet | Items for recalled, expired, damaged, switched_off, and an unknown reason | "Invalid Product", the "Invalid" badge; no reason shown; no check number (backend DEC-431; the user's decision of 2026-11-29) | §13.1 |
| TC-LOOK-009 | Unknown result is never genuine | EDGE | P1 | AUTO | ✅ `result_card_test`, `verification_contract_test` | Fake backend | Result value unknown to the app | "Invalid Product", never Genuine | §13.1 |
| TC-LOOK-010 | Copy the reference | POS | P3 | MOCK | ⛔ blocked while the reference is hidden (N20): `flow/lookup_flow_test` skips it until `ReferenceDisplay.shown` is on | Mock build | Tap the copy icon by the reference | "Copied"; clipboard holds the reference | §13.1 |
| TC-LOOK-011 | Report button only with `incident:report` | POS | P1 | MOCK | ✅ `flow/lookup_flow_test` | Mock build | Result screen as R2, then as R3 | R2: **Report Incident** shown; R3: not shown | §13.5 |
| TC-LOOK-012 | One press, one check | WORST | P1 | AUTO | ✅ `lookup_bloc_test` | Fake backend | Tap Check twice quickly | One `POST lookups` | §8 |
| TC-LOOK-014 | App being prepared | NET | P2 | AUTO | ✅ `verification_contract_test` | Fake backend | Lookup answered `503 app_preparing` | "The app is being prepared. Try again later." | §13.1 |
| TC-LOOK-015 | Scan a product QR | POS | P1 | DEVICE | ✋ | Real phone | Open the Check tab; point the camera at a product QR (no tap) | Result screen; only the value after `/q/` sent | §13.1; test plan §10, Lookup |
| TC-LOOK-016 | Scan a non-product QR | SEC | P1 | DEVICE | ✅ `input_preparation_test` | Real phone | Scan any website QR | "This QR code is not a product code of this company."; nothing sent; the link is not opened | §12 |
| TC-LOOK-017 | Same QR held in front of the camera | WORST | P2 | DEVICE | ✋ | Real phone | Keep the camera on one QR for 5 s | One lookup only | §13.1 |
| TC-LOOK-018 | Camera refused | NEG | P2 | DEVICE | ✋ | Real phone | Deny camera permission | "Camera access is off…" with **Open Settings** | §13.1 |
| TC-LOOK-019 | Torch | POS | P3 | DEVICE | ✋ | Real phone | Tap the torch button in the bottom bar | Torch toggles | §13.1 |
| TC-LOOK-020 | Formats fail to load | NET | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `GET formats` answers `500`; tap **Try Again** after it answers `200` | "Could not load the code formats." with "Something went wrong. Try again." with "Reference: …"; the camera waits; after **Try Again** the formats' retry (`verify.formatsRetry`) is gone | §13.1, §14.2; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-021 | Formats offline | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; no connection | Open the Check tab; then **Try Again** online | "Could not load the code formats." and "No connection. Check the internet and try again."; the form after Try again | §13.1, §15 |
| TC-LOOK-022 | Formats loaded once per session | PERF | P3 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Open Check; go to History and back; do 3 lookups | One `GET formats` | §13.1 |
| TC-LOOK-025 | New formats after the next login | STATE | P3 | STAGE | ✋ | Staging; the backend changes a format | Log out and log in; scan a QR of the new format | Accepted under the new format | §13.1; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-038 | QR link variants | EDGE | P1 | AUTO | ✅ `input_preparation_test` | Fake backend | Scan `https://www.ziskaverify.com/q/Q8F2KD91XA7M`, `http://…/q/Q8F2KD91XA7M`, `https://example.org/q/Q8F2KD91XA7M`, with `?utm=1`, with `#top`, with a trailing `/` | Each sends `{ "way": "qr", "value": "Q8F2KD91XA7M" }`; no link opened | §13.1 |
| TC-LOOK-039 | Two `/q/` in one link | EDGE | P2 | AUTO | ✅ `input_preparation_test` | Fake backend | Scan `https://a.example/q/AAAAAAAAAAAA/q/Q8F2KD91XA7M` | Sends `Q8F2KD91XA7M` (after the last `/q/`) | §13.1 |
| TC-LOOK-040 | QR value one short and one long | BVA | P1 | AUTO | ✅ `input_preparation_test` | Fake backend; QR 12 characters | Scan a link whose value has 11, then 13 characters | "This QR code is not a product code of this company."; nothing sent | §13.1 |
| TC-LOOK-041 | QR value in lowercase | EDGE | P2 | AUTO | ✅ `input_preparation_test` | Fake backend | Scan `https://www.ziskaverify.com/q/q8f2kd91xa7m` | Sent as read, `q8f2kd91xa7m`: a QR in lower case finds the same item, as the server reads it in capitals (guide §4, "Reading a QR"; updated 2026-11-23, TC-LOOK-128) | §13.1; guide §4 |
| TC-LOOK-042 | QR holding only the value | EDGE | P3 | AUTO | ✅ `input_preparation_test` | Fake backend | Scan a QR holding the text `Q8F2KD91XA7M` (no link) | "This QR code is not a product code of this company." (no `/q/`); nothing sent | §13.1 |
| TC-LOOK-043 | Every reason at once | EDGE | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `warning` with all four reasons | "Invalid Product", the "Invalid" badge; none of the reasons shown (the user's decision of 2026-11-29) | §13.1 |
| TC-LOOK-044 | Unknown reason next to known ones | EDGE | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `warning` with reasons `["expired", "new_reason"]` | "Invalid Product": an unknown reason is never taken as fine; neither reason shown | §13.1 |
| TC-LOOK-045 | Warning without reasons | WORST | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `warning` with `reasons: []` | "Invalid Product" (never "Genuine Product"); no crash | §13.1 |
| TC-LOOK-046 | Optional fields `null` | EDGE | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `valid` with `picture_url`, `short_name`, `made`, `expires` all `null` | Result shown without those values; the text "null" never shown; no crash | §13.1 |
| TC-LOOK-047 | Earlier checkers are never shown | POS | P2 | AUTO | ✅ `ui/components_feature_test` | The tracking details of a check made before | Show the card | No "Checked before by" line and no names: who made the earlier checks is never sent (guide §4.2; since 2026-11-17, the tests of `count.by` went with it; production audit P-48) | §13.1 |
| TC-LOOK-048 | First check has no last time | EDGE | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `valid` with `count: { "this_check": 1, "last_at": null }` | No "Last check" text; no crash | API guide §4.2 |
| TC-LOOK-049 | Not found and not in a batch show no item | POS | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers `not_found`; then `unassigned` | "Invalid Product" with its text, both; the reference number (in the top card and in WHAT YOU ENTERED); no product or batch rows | §13.1 |
| TC-LOOK-050 | Very long product name | UI | P3 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answers a 200-character `name` and `generic_name` | Text wraps; no overflow; the reference still shown | §14 |
| TC-LOOK-052 | The check's time in the phone's zone | I18N | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; the tests' phone in Dhaka | `at: "2026-10-12T20:30:00Z"` | "Checked Oct 13, 2026 2:30 AM · Dhaka" in the top card (the phone's time, the next day) | §16; backend DEC-431; the notice of 2026-11-25; the user's decision of 2026-11-30 (N10) |
| TC-LOOK-053 | Expiry on the day itself | EDGE | P2 | STAGE | ✋ | Staging; a batch expiring today (the phone's date) | Look the item up today; again tomorrow | Today: no "Expired"; tomorrow: "Expired" | §13.1 (DEC-330) |
| TC-LOOK-054 | Masked code shown as received | SEC | P2 | AUTO | ✅ `flow/lookup_flow_test` | Fake backend | Look up serial `1000001`; the answer's item has `code: "*****7K2"` | `*****7K2` shown exactly as received | §12, §13.1 |
| TC-LOOK-055 | Unknown fields in the answer | EDGE | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | Lookup answer with extra fields (`"new_field": {}` in `data` and in `item`) | Result shown normally | §13.1 |
| TC-LOOK-056 | Lookup answered 400 | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `POST lookups` answers `400 validation_failed` | "Something went wrong. Try again." with "Reference: …" | §13.1 |
| TC-LOOK-057 | Lookup rate limited | NET | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `POST lookups` answers `429` with `Retry-After: 15` | "Too many attempts. Try again in 15 s." counting down; a lookup is possible again at 0 | §13.1 |
| TC-LOOK-058 | Lookup when the client is switched off | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `POST lookups` answers `404 not_found` | "Not available." | §14.2 |
| TC-LOOK-059 | Lookup answered 500 or 503 | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `500 internal_error`; then `503 service_unavailable` | `500`: "Something went wrong. Try again." with "Reference: …"; `503`: "The service is busy. Try again shortly." | §15 |
| TC-LOOK-060 | Lookup timeout | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; no answer | Check; the request times out | "The answer was lost. This check may already be recorded; checking again counts as another check." (the request was sent, so the check may be recorded; updated 2026-11-23, UI audit 2026-11-22, 4.2) | §13.1 |
| TC-LOOK-061 | Broken lookup answer | WORST | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend | `POST lookups` answers `200` with cut-off JSON, then with `data: null` | An error each time; never a result, never "Genuine Product" | §13.1 |
| TC-LOOK-062 | Camera permanently denied | NEG | P2 | DEVICE | ✋ | Real phone | Deny the camera with "Don't ask again"; open the Check tab; **Open Settings**; allow; return | "Camera access is off. Allow it in Settings to scan QR codes."; settings open; the camera works after returning | §13.1 |
| TC-LOOK-063 | Phone without a camera | EDGE | P3 | DEVICE | ✋ | Device or emulator without a camera | Open the Check tab | "This phone cannot scan QR codes." (nothing to type instead: QR only) | §13.1 |
| TC-LOOK-064 | Damaged QR | EDGE | P3 | DEVICE | ✋ | Real phone; a printed QR with a corner covered | Point the camera at it | Nothing sent until the code reads; never a wrong value | §13.1 |
| TC-LOOK-065 | Two QR codes in view | EDGE | P3 | DEVICE | ✋ | Real phone; two product QR codes side by side | Point the camera at both | One lookup; one result screen | §8 |
| TC-LOOK-066 | Scan while offline | NET | P2 | DEVICE | ✋ | Real phone; airplane mode | Scan a product QR | "Unable to check. Check the connection and try again." | §13.1 |
| TC-LOOK-067 | Leave the scanner and return | STATE | P3 | DEVICE | ✋ | Real phone | Open Scan; press back; open Scan again; switch to another app and back | The camera starts each time; no leftover lookup | §13.1 |

## Result Screen, Loader, and Product Picture

The result screen after every lookup, the verification loader, and the product picture (final.md §13.1, decisions 46–49). TC-LOOK-089 … -117.

| ID | Title | Type | Pri | Run on | Auto | Pre-conditions / Data | Steps | Expected | Source |
|---|---|---|---|---|---|---|---|---|---|
| TC-LOOK-089 | Every path opens the same result screen | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | Scan a QR on the Check tab; scan one in Scanner Mode and open its row | The same result screen both times, with the top card, the details, and the picture card | §13.1, decision 46; the user's decision of 2026-12-06 (QR only) |
| TC-LOOK-090 | Genuine: product details and picture | POS | P1 | AUTO | ✅ `ui/components_feature_test`, `ui/screens_verify_history_test` | Fake backend (`startApp`) | Lookup answered `valid` with every field | **PRODUCT DETAILS**: name, generic name, short name, batch, made, expires, serial, masked code; then **PRODUCT IMAGE** | §13.1 |
| TC-LOOK-091 | No check number, no uses limit | POS | P1 | AUTO | ✅ `ui/screens_verify_history_test` | Fake backend (`startApp`) | A `warning` item (recalled, expired, damaged, switched off) | "Invalid Product", what was entered; no check number, no previous check, no uses limit, no network address, no "do not purchase"; no reason (backend DEC-431; the user's decision of 2026-11-29) | §13.1, backend D16, D31 |
| TC-LOOK-092 | No "Checked before by" row | EDGE | P2 | AUTO | ✅ `ui/components_feature_test` | A found item | Show TRACKING DETAILS | No "Checked before by" row, no check number, no previous check (guide §4.2; production audit P-48; backend DEC-431) | §13.1 |
| TC-LOOK-093 | A warning without `checked_before` | POS | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend (`startApp`) | `warning` with `expired` and a reason the app does not know | "Invalid Product"; **WHAT YOU ENTERED**, no product details; no reason shown | §13.1 |
| TC-LOOK-094 | Not found: what you entered | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | Serial `1000999` answered `not_found` | **WHAT YOU ENTERED**: Serial, `1000999`, "Not found", the reference; the check's time and place are the top card's, not a row here | §13.1, decision 49 |
| TC-LOOK-098 | Try again returns to the running camera | STATE | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | `not_found` from a scan; **Try Again**; scan another pack | The Check tab's camera again, running; the next pack is sent at once | §13.1, §12; the user's decision of 2026-12-06 (QR only) |
| TC-LOOK-099 | Contact support only when set | POS | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | `not_found` with the profile's support email set; then with support `null` | Set: **Contact Support** opens an email to the support address, the reference in its subject, and in its body the serial and the server's time of the check (`at`, in the phone's zone); phone only: it calls; `null`: no button | §13.1, §13.7 |
| TC-LOOK-100 | Back to Check | POS | P3 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | `not_found` from a scan; tap **Back to Check** | The Check tab's camera | §13.1; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-101 | Not in a batch and unknown use the same layout | POS | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend (`startApp`) | `unassigned`; then an unknown `result` | What you entered and the actions, with no hints; both "Invalid Product" (the user's decision of 2026-11-29); never the genuine look | §13.1 |
| TC-LOOK-102 | A slow lookup shows the loader | STATE | P1 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); lookup answered after 2 s | Check a serial | After 300 ms the loader: "Checking the Item…"; **Code Format** ticked; **Item Record** pending; no **Check Count** step (the app no longer counts checks: backend DEC-431, the user's request of 2026-11-29); the bottom bar covered | §13.1, decision 48 |
| TC-LOOK-103 | A fast lookup never shows the loader | STATE | P2 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); lookup answered at once | Check a serial | Straight to the result; the loader never drawn | §13.1 |
| TC-LOOK-104 | The result replaces the loader | STATE | P1 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); lookup answered after 2 s | Check; wait; press back on the result | The result screen; back returns to the Check tab, not to the loader | §13.1 |
| TC-LOOK-105 | A failure closes the loader | NET | P1 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); lookup answered `429` (30 s) after 2 s; then `500` | Check a serial each time | The loader closes; the Check tab shows the countdown banner, then the error with its reference | §13.1 |
| TC-LOOK-106 | Back blocked during the check | WORST | P2 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); lookup answered after 2 s | Check; press Android back on the loader | The loader stays; one `POST lookups`; the result follows | §13.1, §8 |
| TC-LOOK-107 | The loader from the scanner | STATE | P2 | AUTO | ✅ `flow/verifying_flow_test` | Fake backend (`startApp`); fake camera; lookup answered after 2 s | Scan a product QR | The loader, then the result | §13.1 |
| TC-LOOK-108 | The picture is shown whole | POS | P1 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`); the fake picture service returns a test picture | Genuine result with `picture_url` set | **PRODUCT IMAGE** shows the picture in a 4:3 box, uncropped (`BoxFit.contain`) | §13.1, decision 47 |
| TC-LOOK-109 | A skeleton while the picture loads | STATE | P2 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`); the picture arrives late | Open a genuine result | A skeleton in the picture box, then the picture | §13.1 |
| TC-LOOK-110 | A picture that fails, then Try again | NET | P1 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`); the picture fails once | Open a genuine result; tap **Try Again** | Placeholder and "The picture could not be loaded"; then the picture | §13.1 |
| TC-LOOK-111 | No picture | EDGE | P1 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`) | `picture_url` `null` | The placeholder and "No picture for this product"; nothing requested | §13.1 |
| TC-LOOK-112 | A picture address that is not HTTPS | SEC | P1 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`) | `picture_url` `http://pictures.example.com/1.jpg` | Treated as no picture; the picture service is never asked | §12, §13.1 |
| TC-LOOK-113 | The picture full screen | POS | P2 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`) | Tap the picture; pinch; tap **Close** | A full-screen view that zooms; Close returns to the result | §13.1 |
| TC-LOOK-114 | The picture read by TalkBack | A11Y | P2 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`) | Semantics on; a genuine result | The picture is read as "Picture of Paracetamol 500"; the full-screen Close has a label | §13.1, §12 |
| TC-LOOK-115 | No picture card without an item | EDGE | P2 | AUTO | ✅ `ui/screens_verify_history_test` | Fake backend (`startApp`) | `not_found` and `unassigned` | No **PRODUCT IMAGE** card | §13.1 |
| TC-LOOK-116 | A real picture on a phone | NET | P1 | DEVICE + STAGE | ✋ | Real phone, staging build; a test-sheet product with a 5 MB picture | Look the item up on Wi-Fi, then on slow 3G; zoom; rotate | The picture loads over HTTPS (skeleton first on 3G), zooms sharp, and the app stays smooth | §13.1, decision 47 |
| TC-LOOK-117 | The picture decoded at the size shown | PERF | P3 | AUTO | ✅ `ui/product_picture_test` | Fake backend (`startApp`) | A genuine result | The picture is decoded at the box width × the pixel ratio (`cacheWidth`), not at its full size | §13.1 |
| TC-LOOK-118 | A Genuine item shows every field | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a `valid` item | Look up | Product, generic, short name, batch, made, expires, serial, masked code; no check number | SRS FR-LKP-06 |
| TC-LOOK-119 | A missing field of a Genuine item is blank | POS | P2 | AUTO | ✅ `flow/result_screen_flow_test`, `ui/consistency_fit_test` | Fake backend; a `valid` item with `made: null` | Look up | Made shows "—"; no check number | SRS FR-LKP-06 |
| TC-LOOK-120 | A formats failure keeps the camera and the tools | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; `formats` offline once | Open Check; **Try Again** | The serial form shows the error and **Try Again**; Scan QR code and Scanner mode stay | final.md §13.7 |
| TC-LOOK-121 | Scan again after a failed QR lookup | NET | P1 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; the first lookup offline | Scan a QR; **Scan Again**; scan the same QR | **Scan Again** above the bottom bar; the same QR is sent again and answers | Guide §4.6 |
| TC-LOOK-122 | The camera shows a formats failure | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; `GET formats` offline once | Open the Check tab; **Try Again** | The camera says "Scanning waits for the code formats." (no spinner); the card under it has the error and **Try Again**; then a scan is sent | Guide §1, build guide §4.4 |
| TC-LOOK-123 | A 429 on the formats counts down | NET | P2 | AUTO | ✅ `flow/lookup_edge_flow_test` | Fake backend; `GET formats` 429 with `Retry-After: 20` | Check tab; tap **Try Again** before and after 20 s | "Too many attempts. Try again in 20 s." on the button; nothing sent before the end; one request after | Guide §1 |
| TC-LOOK-124 | A scan on the Check tab is sent at once | POS | P1 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Fake backend; fake camera | Log in; show a QR to the camera (no tap) | One `POST lookups {"way":"qr","value":"Q8F2KD91XA7M"}`; the result; back: the camera runs again | Guide §4.2, final.md §13.10 |
| TC-LOOK-125 | The camera runs only while seen | STATE | P1 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Fake backend; fake camera | Switch to History and back; open Scanner mode and back; app to the background and back | Stopped on another tab, under a tool, and in the background; running again on return; a stopped camera reads nothing | final.md §13.10 |
| TC-LOOK-126 | Camera refused on the Check tab | NEG | P2 | AUTO | ✅ `flow/check_tab_camera_flow_test`, `ui/screens_verify_history_test` (TC-UI-095) | Fake camera answering "denied" | Open the Check tab; show it a QR | "Camera access is off…" with **Open Settings**; no text field; nothing is sent | §13.1; the user's decision of 2026-12-06 (QR only) |
| TC-LOOK-127 | No camera without item:lookup | ROLE | P2 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Role with `incident:report` only | Log in | No camera is made or shown; the tools only | §7, §13.7 |
| TC-LOOK-128 | A QR in lower case is sent as read | EDGE | P2 | AUTO | ✅ `input_preparation_test`, `flow/check_tab_camera_flow_test` | Fake backend; formats' characters A–Z and 0–9 | Scan `…/q/q8f2kd91xa7m` on the Check tab and in Scanner mode; also `Q8f2Kd91xA7m`, a value one short, one with `!` or `_`, one with the ligature `ﬆ` | Lower and mixed case sent as read (with the `session_id` in Scanner mode); a wrong length, a symbol, or a character whose capitals are two letters still refused before sending | guide §4 ("Reading a QR") |
| TC-LOOK-129 | Back from a result: the same QR is not checked again | NEG | P1 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Fake backend; the camera still sees the same pack | Scan a QR; go Back from the result; the camera reads the same QR again after 1 s, after 6 s; a different QR | The same QR within 5 s of coming back is not sent (one `POST lookups`); after 6 s it is sent (a check on purpose); a different QR is sent at once; Scan again after a failure still sends the same QR (TC-LOOK-121) | guide §4.3 ("Do not send the same QR twice in a row while it stays in front of the camera") |
| TC-LOOK-130 | A scan without an answer: lost or never sent | NET | P1 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Fake backend; `POST lookups` times out, or there is no connection | Scan a QR on the Check tab | Timed out after sending: "The answer was lost. This check may already be recorded; checking again counts as another check."; never sent: "Unable to check. Check the connection and try again." | final.md §13.10; UI audit 2026-11-22, 4.2 |
| TC-LOOK-131 | Back from Scanner mode: the Check tab camera runs | STATE | P1 | AUTO | ✅ `flow/check_tab_camera_flow_test` | Fake backend; fake camera that, as the plugin, lets one session hold the phone's one camera | Open Scanner mode, leave by Android Back, by the back arrow, and by Done after Finish | Scanner mode lets its camera go before it leaves; the Check tab holds the camera, no start is refused, no "The camera could not start.", and a QR is read and sent | final.md §13.1, §13.2; emulator run 2026-11-23, finding F-2 |
| TC-LOOK-133 | A QR link with the verification page's path | POS | P1 | AUTO | ✅ `input_preparation_test`, `flow/check_tab_camera_flow_test` | Fake backend; the camera reads `https://www.ziska.com/verify/q/Q8F2KD91XA7M` | Scan it on the Check tab | `POST lookups` sends `qr` `Q8F2KD91XA7M`; the result shows | guide §4.2; backend DEC-430 |
| TC-LOOK-134 | A deeper path, its case, and what follows the value | EDGE | P2 | AUTO | ✅ `input_preparation_test` | Links with several path parts in either case, a `/Q/` part before `/q/`, a trailing `/`, a query, a fragment | Read each | The value after the last `/q/`, without what follows it | guide §4.2; backend DEC-430 |
| TC-LOOK-135 | A path that is not a product link | WORST | P2 | AUTO | ✅ `input_preparation_test` | `/q/` twice in the link; the page's path alone; `/q/` with nothing after it; `/Q/` only; `/q` at the end | Read each | The last `/q/` holds the value; the others are no product QR (nothing sent) | guide §4.2; backend DEC-430 |
| TC-LOOK-136 | Every answer has its time and city | POS | P1 | AUTO | ✅ `features/verification/data/lookup_answer_test` | The Postman examples: `valid`, `warning: expired`, `not_found`, `unassigned`, a scanner scan | Look each up | `at` 25 Nov 2026 03:14:09.512 UTC and `city` "Dhaka" on every one; no check count; `consumer` not read | guide §4.2, §4.3, §4.7; backend DEC-431; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-137 | What the answer may leave out | EDGE | P2 | AUTO | ✅ `features/verification/data/lookup_answer_test` | `city: null`; an older answer with `count` and `checked_before` | Read each | The city unknown; `count` not read, `checked_before` read as an old repeat, shown Genuine | guide §4.2; backend DEC-431 |
| TC-LOOK-138 | An answer of the wrong shape is refused | WORST | P1 | AUTO | ✅ `features/verification/data/lookup_answer_test` | `at` without its zone, `at` that is no time, `at` as a number; then `consumer` of any shape (missing `times`, text for a number, a time that is no time, not an object) | Look it up | A time of the wrong form: refused as the wrong shape (`CoreReason.answerShape`), never shown as a wrong time (no `at` at all is accepted: TC-LOOK-151); any `consumer`: not read, never a refusal (the user's decision of 2026-11-29) | guide §4.2; backend DEC-431 |
| TC-LOOK-139 | When and where; consumers as a status only | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a genuine item checked at 03:14 UTC in Dhaka, whose code consumers checked 3 times | Check | "Checked Nov 25, 2026 9:14 AM · Dhaka" in the top card; the Consumer Check card; no consumer count, no first or last time | §13.1; guide §4.2; backend DEC-431; the user's decision of 2026-11-30 (N14) |
| TC-LOOK-140 | A city not known; a not-found result | EDGE | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; `city: null`; a `not_found` answer | Check each | "… · Location unknown"; a not-found result has its time and place too | §13.1; guide §4.2; backend DEC-431 |
| TC-LOOK-141 | A long city | WORST | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a 200-character city | Check | The city wraps in the top card; no overflow | §13.1; backend DEC-431 |
| TC-LOOK-142 | Only Genuine or Invalid | POS | P1 | AUTO | ✅ `features/verification/domain/result_look_test`, `flow/result_screen_flow_test` | Fake backend; `valid`; `warning` with each of recalled, expired, damaged, switched_off; `not_found`; `unassigned`; an unknown result | Check each | `valid`: "Genuine Product" with its details; every other one "Invalid Product", the "Invalid" badge, what you entered: no product details, no picture, no reason | §13.1; the user's decision of 2026-11-29 |
| TC-LOOK-143 | An old repeat is Genuine | EDGE | P1 | AUTO | ✅ `features/verification/domain/result_look_test`, `flow/result_screen_flow_test` | Fake backend; `warning` with `checked_before` only (twice); with `checked_before` and `expired`; with `checked_before` and an unknown reason | Check each | `checked_before` alone: Genuine, with its details; with a real or an unknown reason: Invalid | §13.1; the user's decision of 2026-11-29 |
| TC-LOOK-144 | Never Genuine by default; Invalid's actions | WORST | P1 | AUTO | ✅ `features/verification/domain/result_look_test`, `flow/result_screen_flow_test` | A `warning` without reasons; `checked_before` on `not_found`, `unassigned` or an unknown result; a recalled item | Map each; check the recalled one | Invalid every time; the recalled item: no hints, **Try Again** and **Contact Support**, one request | §13.1; the user's decision of 2026-11-29 |
| TC-LOOK-145 | A Genuine result shows its hidden code, masked | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; `valid` with `item.code` `*****7K2`; Scanner Mode, a `valid` scan | Check; scan | "Hidden Code: *****7K2" above "Checked … · Dhaka", centred, in `caption`; a screen reader hears "Hidden Code ending 7K2"; the same line in Scanner Mode's live result | §13.1; guide §4; the user's request of 2026-11-29 |
| TC-LOOK-146 | An old repeat, a longer code, a blank one | EDGE | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; `warning` with `checked_before` only; `code` `*****ABCD`; `code` blank | Check each | The line on the old repeat; `*****ABCD` cut to `*****BCD`, never more than the last 3 characters (P-75, decided 2026-12-01); no line for a blank code, the time line still there | §13.1; guide §4; the user's request of 2026-11-29 |
| TC-LOOK-147 | Never on an Invalid result, never unmasked | WORST | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a recalled `warning` with an item and a code; `not_found`; `code` `7K2` | Check each | No hidden-code line and no part of the code on Invalid; none for not found; `7K2` shown as sent, never completed or unmasked | §13.1; guide §4; the user's request of 2026-11-29 |
| TC-LOOK-151 | The test server's answer of today is read | POS | P1 | AUTO | ✅ `features/verification/data/lookup_answer_test`, `flow/result_screen_flow_test` | An answer before the change reaches the test server: `valid`, no `at`, no `city`, a `count` | Look it up | Genuine, with no time: no "Checked … · …" line, no made-up time or "Location unknown"; the hidden code, details and reference as usual | §13.1; the notice of 2026-11-25; the user's decision of 2026-11-30 |
| TC-LOOK-152 | An old answer, each part | EDGE | P2 | AUTO | ✅ `features/verification/data/lookup_answer_test`, `flow/result_screen_flow_test` | No `at`: `warning` with `checked_before` only, then with `expired`; `at` without `city`; `at: null`; a `not_found` | Read each; Contact Support | The old repeat Genuine, the real reason Invalid; the time kept with no city; no time is `null`; not found shows no time line, and the support mail says "Checked at: —" | §13.1; the notice of 2026-11-25; the user's decision of 2026-11-30 |
| TC-LOOK-153 | A scan of today | WORST | P1 | AUTO | ✅ `features/verification/data/lookup_answer_test` | A scanner scan without `at` | Send it | Answered (the scan counted), with no time; never refused for the missing time | §13.2, §13.3; the notice of 2026-11-25; the user's decision of 2026-11-30; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-154 | Contact support with no app to use | WORST | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a not-found result; support by phone only and no phone app; then support by email and no mail app | Tap Contact Support | "No phone app found. Call +880 2 0000 0000."; then "No email app found. Write to help@ziska.example."; never nothing at all | §13.1; production audit P-82 |
| TC-LOOK-155 | Checked By on every result | POS | P1 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a field inspector, then a supervisor; text at 1× and 2× on a 320 px phone | Scan a QR | "CHECKED BY" with the logged-in official's name and role from `GET me` ("Asha Rao · Field inspector"), above the result card, on every result; another official's name never; it wraps at 2×, nothing over an edge | §13.1; §19 N18; final.md N26 (QR only, 2026-12-06) |
| TC-LOOK-156 | Save Screenshot | EDGE | P2 | AUTO | ✅ `flow/result_screen_flow_test` | Fake backend; a fake gallery that saves, refuses access, or fails | Tap Save Screenshot; then with no access; then when saving fails, and a second tap while saving | One PNG of the whole page, named `TrackTrace-<reference>-<date>-<time>`, and "Saved to gallery."; with no access nothing saved and how to allow it; a failure says so; the button is hidden while the picture is taken, so it is never in it, and one tap is one save | §13.1; §19 N18 |
| TC-LOOK-157 | The distributor from every lookup kind | POS | P1 | AUTO | ✅ `features/verification/data/distributor_answer_test` | The Postman examples of one item, a scan (first and repeat) and a stack | Look each up | A genuine item given to a distributor has its name and WhatsApp (the parts the page shows; phone, email, region and contact person not kept); one given to nobody, `not_found` and `unassigned` have none; a scan and each serial of a stack carry theirs | Guide §4.2, §4.3, §4.7; backend D67, DEC-432; final.md §19 N25 |
| TC-LOOK-158 | What a distributor may leave out; one contact | EDGE | P2 | AUTO | ✅ `features/verification/data/distributor_answer_test` | Distributors with WeChat only, WhatsApp only, both, neither; one with blank parts; the test server's answers of today, which have no `distributor` | Read each | The contact shown: WeChat; WhatsApp; WeChat (never both); none; a blank part is none and text is trimmed; no `distributor` at all is no distributor, the item read as before | Guide §4.2; the user's decision of 2026-12-06 (N25) |
| TC-LOOK-159 | A malformed distributor never refuses the answer | WORST | P1 | AUTO | ✅ `features/verification/data/distributor_answer_test` | A `distributor` that is text, a number, a list, an empty object, one with no name or a blank name; WhatsApp numbers not `+` and 8 to 15 digits | Look the item up | The lookup succeeds with its item and no distributor; a WhatsApp number of the wrong form is dropped (no chat opens with it) | Guide §4.2; final.md §13.1 (fail safe), §19 N25 |

## Certificate

**Withdrawn:** the backend removed certificates (SRS v1.2), and `final.md` v2.0 has none; only v1.6 described one. TC-LOOK-068 … -088 are listed with the withdrawn cases below.

## Spec gaps in this file

See [README §7](README.md#7-open-questions-spec-gaps): 1 (the certificate, withdrawn), 16 (a certificate that cannot be made), 17 (the certificate's language).

## Withdrawn by the backend (2026-11-16)

Not counted and not run: kept so the IDs stay traceable. IDs are not reused.

**Certificates: withdrawn (SRS v1.2 FR-LKP-13).**

- TC-LOOK-068 · Certificate from a valid result
- TC-LOOK-069 · Certificate from a warning lists its reasons
- TC-LOOK-070 · No certificate for not found or not in a batch
- TC-LOOK-071 · Certificate time with its offset
- TC-LOOK-072 · Certificate file removed after sharing
- TC-LOOK-073 · Certificate restored without its result
- TC-LOOK-074 · The official's name on the certificate
- TC-LOOK-075 · Check time on a phone in another time zone
- TC-LOOK-076 · Optional fields missing
- TC-LOOK-077 · Long names wrap on the page
- TC-LOOK-078 · Bangla and symbols print
- TC-LOOK-079 · Only the masked code
- TC-LOOK-080 · Every reason, and an unknown one
- TC-LOOK-081 · Reference printed exactly
- TC-LOOK-082 · Share cancelled
- TC-LOOK-083 · The PDF cannot be made
- TC-LOOK-084 · Certificate needs `item:lookup`
- TC-LOOK-085 · One press, one certificate
- TC-LOOK-086 · Opens and prints on a phone
- TC-LOOK-087 · The client's layout
- TC-LOOK-088 · Certificate language

**The check number: withdrawn (backend DEC-431, 2026-11-29: a genuine item is genuine on every check, and `count` is no longer sent).**

- TC-LOOK-051 · Very high check number

**Typing or looking up a hidden code: withdrawn (backend D62; `way: hidden_code` answers 400).**

- TC-LOOK-004 · Wrong hidden code refused
- TC-LOOK-005 · Spaces and dashes in a hidden code
- TC-LOOK-013 · Hidden code cleared after use
- TC-LOOK-023 · Several hidden-code formats
- TC-LOOK-033 · Hidden code one short and one long
- TC-LOOK-037 · Value over 64 characters, pasted into the hidden-code field (withdrawn 2026-11-26, production audit P-55)
- TC-LOOK-034 · Hidden code in lowercase
- TC-LOOK-035 · Hidden code with a character outside its format
- TC-LOOK-036 · Hidden code pasted with a line break or tab
- TC-LOOK-095 · Not found by hidden code: masked only

## Withdrawn (the user's decision of 2026-12-06)

Not counted and not run: kept so the IDs stay traceable. IDs are not reused.

**The typed-serial card: removed (the user's decision of 2026-12-06: the app checks products by QR code only). The Check tab has no field to type a serial in; its tests and golden images are deleted.**

- TC-LOOK-002 · Serial accepts digits only
- TC-LOOK-003 · Too-long serial refused
- TC-LOOK-024 · Serial length comes from the formats
- TC-LOOK-026 · Serial of 1 digit
- TC-LOOK-027 · Serial of exactly the maximum
- TC-LOOK-028 · Serial with leading zeros
- TC-LOOK-029 · Serial pasted with spaces or dashes
- TC-LOOK-030 · Serial pasted with a letter
- TC-LOOK-031 · Empty input
- TC-LOOK-032 · Serial `0`
- TC-LOOK-096 · Hints from the formats
- TC-LOOK-097 · The QR hint only when not scanned
- TC-LOOK-132 · A refused serial's message goes with the text
- TC-LOOK-148 · A scanned QR not found is told to type the serial
- TC-LOOK-149 · Hints without the formats
- TC-LOOK-150 · Never a hint for the other way
