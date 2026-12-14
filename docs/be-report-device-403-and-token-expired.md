# Mobile to backend: two issues from the 2026-12-14 server logs

## Issue 1: `POST /api/v1/sync/devices/` returns 403 "Device id is not available."

### Evidence (from the server logs)

| | Android | iOS |
|---|---|---|
| Time | Dec 14, 2026 13:56:01 | Dec 13, 2026 17:05:55 |
| Request ID | `req_8d5639587326` | `req_015a85d19924` |
| User | Moaz Jabir Ahmed | Moaz Jabir Ahmed (same) |
| Business | iStore Phone Shop | iStore Phone Shop (same) |
| `device_id` sent | `dd669c2f-08f9-54e5-bf56-4b170d2a4c99` | `F9A4C485-61E6-48B2-B9F9-6C87E9B04490` |
| Response | 403 `forbidden`, "Device id is not available." | same |

Same user and same business on both, on two different phones. So this is **not** a tenant-switch case.

Request body (Android):

```json
{
  "name": "android BP2A.250605.031.A3.A736BXXSCGZK3",
  "platform": "android",
  "device_id": "dd669c2f-08f9-54e5-bf56-4b170d2a4c99",
  "fcm_token": "***",
  "app_version": "1.0.0"
}
```

Response:

```json
{
  "error": { "code": "forbidden", "details": null, "message": "Device id is not available." },
  "success": false
}
```

### What the app sends

- **Body:** `{device_id, name, platform, app_version, fcm_token?}` as JSON. Name is clipped to 120 characters, platform to 20, app_version to 30.
- **Headers on every sync call:** `Authorization: Bearer`, `X-Tenant-ID`, `X-Device-ID`. `X-Device-ID` carries the same value as the body `device_id`.
- **Device id format:** the sync API takes UUIDs only.
  - iOS sends its UUID as is.
  - Android's stored id is the 16-hex `ANDROID_ID`, so it is mapped to a stable UUID v5: `uuid5(NAMESPACE_URL, "amanapos:device:<androidId>")`. That is why the Android id above has version 5 (`-54e5-`).
  - The mapping is deterministic: the same phone always sends the same id. The id never changes per install.

### When the app calls it

Once per distinct signature of (user, tenant, app version, FCM token, device name, platform): first run, after each login, after an app update, after an FCM token change. A failure stores nothing, so it **retries at every app start**. It is best-effort: sync works without it.

### Why I suspect the backend, not the app

The ids are stable per install and the app has no other id to send. The 403 comes from the server's "available" check.

### Please check (backend)

1. **Uniqueness rule.** Is `device_id` unique globally, per tenant, or per (user, device)? The error looks like the id is already taken by another row.
2. **Overlap with the push-notification device list.** The app also registers devices for push notifications (a separate registrar, "one row per (user, device_id)") using the same device ids. Do the two registries share a table or a unique index, so the second one conflicts?
3. **Revoked or reserved ids.** Are these two ids marked revoked or reserved?
4. **Same-owner re-registration.** If the id already belongs to the same user and tenant, `POST` should be an idempotent upsert (200/201), not 403. That is what the client expects.
5. **Error wording.** "Not available" is unclear. If the cause is "belongs to another tenant" or "revoked", please return a distinct error code. The app cannot tell the cases apart today.

### Impact if not fixed

- The owner's "revoke a lost phone" feature does not work for these devices.
- No "last seen" per device, and no sync wake-up pushes through the sync device list.
- Sync itself is **not** affected.
- The 403 repeats on every app start.

---

## Issue 2: many requests logged as `token_expired`, user shown as "—"

### Evidence

`req_243728478964`, Dec 14, 2026 13:52:16, Android device `5120c8c4-a5ab-5136-a0ec-ddf2e29bc5a2`. It is a sync pull answered with 401:

```json
{ "limit": "500", "cursor": "djE6NjU5Nw" }
```

```json
{
  "error": { "code": "token_expired", "details": null, "message": "Access token expired." },
  "success": false
}
```

The user is "—" because an expired token cannot be identified.

### Cause (client side, now fixed)

The app sent the old access token first, got `token_expired`, and only then refreshed and retried once. Every sync call that found the token expired, including each paged pull, produced one error line on the server. Several callers (sync engine, bootstrap, image upload) each hit it separately before one refresh finished.

### Fix in the app

The sync HTTP client now reads the JWT `exp` claim before each authenticated request.

- If the token is expired or within 30 seconds of expiring, it refreshes first and sends the request with the new token.
- After a failed refresh (for example offline) it waits 20 seconds before trying again, so requests do not stall.
- The old refresh-on-401 path is kept as a fallback.

Code: `lib/core/sync/transport/sync_auth_interceptor.dart`. Test: `test/core/sync/http_sync_transport_test.dart` (an expired token is refreshed before the request; a valid token triggers no second refresh). The sync test suite passes (986 tests).

### Still produces `token_expired` lines

The OS background sync worker. It builds its own HTTP client and does not use the early refresh yet.

### What to expect after the next app build

Far fewer `token_expired` lines from foreground use. A few can still appear (a token that expires mid-flight, or the background worker). Those are normal.

### Backend ask (optional)

Consider not logging `token_expired` on sync endpoints at error level. One per refresh cycle is normal client behavior.

---

## Not verified

- I have not seen the server code. The causes in Issue 1 are guesses from the request and response only.
- I have not run the app against the server with the fix. The tests use a fake HTTP adapter.
