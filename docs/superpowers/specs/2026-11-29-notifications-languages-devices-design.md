# Notifications, languages, devices — design (approved 2026-11-29)

Intent: app conforms to the "Notifications, languages and devices — mobile contract" so pushes arrive in the user's language and the device list is truthful.

Goals: stable single device_id + device_name on login/register; register/refresh/unregister lifecycle; server-driven language picker + PATCH /auth/language/; notification list follows language, cursor pagination, expiry_digest/low_stock deep links.
Non-goals: translating app UI to ru/uz; server work. Anti-goal: a second device identity or per-login new device_id.
Approaches: (A) native channel + own services, no new plugins [chosen]; (B) device_info_plus plugin — rejected, native channel already exists.
Design:
1. DeviceInfoService/getDeviceMeta gains deviceName (Android manufacturer+model capitalised; iOS utsname.machine -> marketing name). All callers use DeviceIdService.ensure().
2. DeviceRegistrar: login fields (device_id, device_name, fcm_token, platform), POST devices/register, re-register on onTokenRefresh/after login, devices/unregister on logout. Replaces stubbed FcmTokenService sync.
3. Languages: GET api-public/v1/languages/ cached; picker = server list ∩ locales with ARB strings, en/ar offline fallback; on pick PATCH auth/language/ {language, device_token}, change LocaleBloc, reload notifications. Interceptor passes real code (no ar/en squash).
4. Notifications: ?pagination=cursor&page_size=20 following opaque next; expiry_digest + low_stock deep links.
Left to builder: file naming, test layout. No git commits by Claude; one whole-branch code review at the end.
