# The client's verification hosts, for QR links (2026-12-01)

**From:** the mobile app team. **To:** the ProtectB backend team.
**Your docs checked:** `ProtectB-DOCS` at commit c754f5c (`app-api-guide.md` §4, "Reading a QR", and §4.1, `GET formats`).

## What this is

One question and one small addition to `GET formats`, found in the app's security review (production audit P-67). Nothing is built yet: the app follows your guide as it is today.

| # | Ask | Kind | Priority | Status |
|---|---|---|---|---|
| 1 | Send the client's verification hosts in `GET formats` | Code, small | Medium | Answered 2026-12-01: not needed |
| 2 | Four questions on how hosts work | Answer | Medium | Answered 2026-12-01 |

**Replying:** please reply by item number.

---

## What we saw

Your guide (§4, "Reading a QR") says a QR holds a link such as:
- `https://www.ziskaverify.com/q/Q8F2KD91XA7M`, or
- `https://www.ziska.com/verify/q/Q8F2KD91XA7M` (DEC-430, since 2026-11-24).

The app takes the part after the last `/q/` and sends it, **whatever the host**. It never opens the link.

**The risk, in one case:**
1. A counterfeiter copies a genuine pack's QR value (`Q8F2KD91XA7M`).
2. They print it behind a lookalike site: `https://www.ziska-verify.com/q/Q8F2KD91XA7M`.
3. An official scans it with the app: the value is genuine, so the app shows **Genuine**.
4. A consumer scans the same QR with a phone camera: they land on the fake site, which says whatever the counterfeiter wants.

The official had the fake pack in hand and was told it was fine. The app cannot warn, because it does not know which hosts are the client's.

## 1. Send the client's verification hosts

**Suggestion:** add a list to the `qr` part of `GET formats` (§4.1). The app already reads that answer for each client's input rules:

```json
{ "success": true, "message": "Formats fetched successfully.",
  "data": { "serial": { "max_digits": 19 },
            "qr": { "length": 12, "characters": "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789",
                    "hosts": ["www.ziskaverify.com", "www.ziska.com"] } } }
```

- `hosts`: the host names a genuine QR of this client may carry, lower case, without `https://`.
- Optional: if a host only ever uses one path before `/q/` (for example `/verify`), you could send that too, so a link to another page of the same site also stands out.

**Why there:** it is per client, it can change without a new app, and the app already fetches it before every check. A new route would also work; tell us if you prefer one.

## 2. Questions

1. Can a client have **several** hosts? (Your examples show two for Ziska.)
2. Can the hosts **change**? How much warning do we get?
3. Should an **empty or missing** `hosts` mean "any host" (today's behaviour)? We suggest yes, so older servers keep working.
4. Is a QR link ever **`http://`**, without the `s`? We would treat that as not genuine unless you say otherwise.

## What the app would do

This is for the client (Ziska) to decide, not you; we list it so you see how the field would be used:
- **The check itself is unchanged:** the value is still sent and the server's answer is shown as today.
- **A warning:** a link whose host is not on the list adds one line to the result: "This QR's link is not Ziska's verification site." The result's colour does not change.
- **No list, no warning:** when `hosts` is missing or empty, nothing changes.
- **The link is never opened**, as today.

## How we would check

Once the field is on the test server (`ziska-test`), we would test:
- a link on each listed host gives no warning;
- a link on another host gives the warning;
- an answer without `hosts` gives none;
- a host written in capitals counts as the same host.

---

## Status

- **2026-12-01:** asked. No app change until you answer and Ziska decides.
- **2026-12-01: answered** by the backend team:
  1. A client has one host, not several.
  2. It will not change.
  3. A QR code always carries a valid host link; the backend makes sure of it.
  4. The app does not need to check the host (or `http://`): the backend guarantees a valid link to the
     verification site.

  They added that the QR codes and values the app is tested with are AI-generated on purpose: nothing is to be
  assumed from them, and the backend provides valid, proper QR codes for genuine products.

  **Closed:** no `qr.hosts`, no app change. The app keeps taking the value after the last `/q/` (guide §4).
