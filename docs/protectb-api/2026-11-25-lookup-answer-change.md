# Change notice: the lookup answer (2026-11-25)

**From:** the ProtectB backend team. **To:** the mobile app team.
**Status:** agreed and built on our side (2026-11-26), not yet on the test server. We tell you when it reaches the test server; until then the server answers as today.

## What changes, in short

1. **A genuine item is always "genuine".** A repeat check of a genuine item answers `result: "valid"`, exactly like its first check. The reason `checked_before` is gone.
2. **`count` leaves the answer.** We still count every check on our side; the number is not sent.
3. **New `at`:** the time of this check, in UTC.
4. **New `city`:** where this check was made, from the phone's internet address.
5. **New `consumer`:** whether consumers checked this code on the client's verification website, how many times, and when.

It applies to every answer that carries a lookup: one item (`POST lookups`), a scan in a scanner session, each entry of a stack of serials (`POST lookups/serials`), and the history (`GET checks`).

## 1. One item: `POST lookups`

The request is unchanged. A genuine item, checked for the 4th time:

```json
{ "success": true, "message": "Lookup done.",
  "data": { "ref": "MA-2026-000123",
            "result": "valid",
            "at": "2026-11-25T03:14:09Z",
            "city": "Dhaka",
            "consumer": { "checked": true, "times": 3,
                          "first_at": "2026-11-02T08:40:00Z", "last_at": "2026-11-20T14:05:12Z" },
            "item": { "serial": "1000001", "code": "*****7K2",
                      "product": { "name": "Paracetamol 500", "generic_name": "Paracetamol",
                                   "short_name": "PCM500", "picture_url": "https://…" },
                      "batch": { "number": "B-1042", "made": "2026-01-10", "expires": "2026-09-30" } } } }
```

- **`result`**:
  - `valid` for a genuine item with nothing wrong, on every check;
  - `warning` only for a real problem;
  - `not_found` and `unassigned` as today.
- **`reasons`** comes with `warning` only. It holds one or more of `recalled`, `expired`, `damaged` and `switched_off`. `checked_before` is never sent again.
- **`at`** is always UTC, as an ISO 8601 time such as `2026-11-25T03:14:09.512+00:00`. Show it in the phone's own time zone, with the date: that is 25 Nov 2026, 09:14 in Dhaka. `first_at` and `last_at` below come in the same form.
- **`city`**:
  - it is worked out from the phone's internet address, so on mobile data it may be a nearby city;
  - it is `null` when unknown: show "Location unknown";
  - the app sends nothing new and needs no location permission.
- **`consumer`**: what consumers did on the client's verification website.
  - `checked`: `true` when consumers checked this code at least once.
  - `times`: how many times.
  - `first_at` and `last_at`: when they first and last checked it, in UTC. Show them in the phone's time zone, like `at`.
  - Never checked: `{ "checked": false, "times": 0, "first_at": null, "last_at": null }`.
  - Only consumer checks that counted for the code are counted. One that was not counted for the consumer, for example on a recalled code or past the client's limit, does not show here.
  - When our staff reset a code's count, the consumer count starts again from 0.
  - Officials' checks never count here, and checking in the app never uses up a consumer's attempts.
- **`count` is removed.** Do not read it. Until the change reaches the server it is still sent: ignore it already.

A genuine item with a real problem:

```json
"result": "warning",
"reasons": ["expired"],
```

The other fields are as above.

Not found or unassigned: no `item` and no `consumer`.

```json
"data": { "ref": "MA-2026-000124", "result": "not_found", "at": "2026-11-25T03:15:40Z", "city": "Dhaka" }
```

## 2. A scan in a scanner session

The answer of §1, plus `repeat` and `session` as today.

The session's totals count a genuine repeat check under `valid`, no longer under `warning`.

## 3. A stack of serials: `POST lookups/serials`

Each entry is the answer of §1 for its serial, without `count`.

## 4. The history: `GET checks`

Each check gains `city`:

```json
{ "ref": "MA-2026-000123", "at": "2026-11-25T03:14:09Z", "way": "qr",
  "result": "valid", "serial": "1000001", "product": "Paracetamol 500", "batch": "B-1042",
  "city": "Dhaka", "official": "Asha Rao", "session_id": null }
```

- A repeat check is now kept as `valid`, and `totals` counts it there.
- **Checks made before the change are brought to the same rule** when we install it: an old repeat of a genuine item shows as `valid`, and an old check that also had a real problem keeps that reason only. `checked_before` never appears again, not even in old entries.
- `city` is `null` when unknown, as above.

## What you change in the app

- [ ] Stop reading `count` and stop showing "checked N times".
- [ ] Show `valid` as "Genuine" on every check. Stop using `checked_before` to choose the result screen.
- [ ] Show the check's date and time from `at`, in the phone's time zone, and its place from `city`.
- [ ] Show the consumer block: "Checked by consumers: 3 times, first on …, last on …", or "Not checked by consumers yet".
- [ ] In the history, show `city`. You can drop any handling of `checked_before`.

## How you check it on the test server

When we tell you it is there:
1. Check the same genuine item twice: both answers say `valid`, with no `count`.
2. Check an item whose code was checked on the verification website: `consumer.checked` is `true` and `times` matches.
3. Check an item never checked by consumers: `checked: false`, `times: 0`.
4. Check that `at` shows in the phone's time and `city` shows your city.

## Also (2026-11-24)

A QR link may now have a path before `/q/`, for example `https://www.ziska.com/verify/q/Q8F2KD91XA7M`. You already take the part after the last `/q/`, so nothing changes for you. The guide's §4 "Reading a QR" says so.

The full rules go into `mobileApp/app-api-guide.md` when we build it.
