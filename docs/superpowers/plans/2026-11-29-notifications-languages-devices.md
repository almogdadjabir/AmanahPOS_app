# Notifications, Languages, Devices Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the app follow the "Notifications, languages and devices — mobile contract": one truthful device row per install, a server-driven language picker that pins push language, and a notification list that follows the language.

**Architecture:** Native `getDeviceMeta` returns raw hardware fields; Dart composes `device_name`. A new `DeviceRegistrar` owns register / token-refresh / unregister. A `LanguagesRepository` feeds the picker; a language change calls `PATCH auth/language/`, switches `LocaleBloc`, reloads notifications. Notification list gets cursor pagination and deep links.

**Tech Stack:** Flutter, flutter_bloc, Dio (`RequestHandler`/`DioClient`), firebase_messaging, Kotlin/Swift method channel `amana_pos/device_info`, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-29-notifications-languages-devices-design.md` (contract text is in the user's request; endpoints below are copied from it).

## Global Constraints

- No git commits/pushes by Claude (user commits). Never run `git commit`; the "Commit" step is omitted from every task. One whole-branch code review at the very end (`/code-review`).
- No new pub plugins. Native work goes in `android/app/src/main/kotlin/com/amanapos/MainActivity.kt` and `ios/Runner/AppDelegate.swift`.
- `device_id`: ONE id per install, always from `DeviceIdService.ensure()` (never `DeviceInfoService.getDeviceInfo().deviceId`). Never regenerate per login or token refresh.
- `platform` is `android` | `ios` | `web`. `Accept-Language` carries the real language code on every request.
- Endpoints: `GET api-public/v1/languages/` (no token), `PATCH api/v1/auth/language/` body `{"language","device_token"}`, `POST api/v1/notifications/devices/register/`, `POST api/v1/notifications/devices/unregister/`, `GET api/v1/notifications/?pagination=cursor&page_size=20` (follow `next` verbatim; response `{next, previous, results}`, no `count`).
- Language envelope: `{"success":true,"data":{"default":"ar","languages":[{"code","name","english_name","rtl"}]}}`.
- Do not translate push title/body client-side. Deep-link keys: `data.type`, `shop_id`, `product_id`; new type `expiry_digest` (`shop_id, expiring_count, expired_count`).
- New UI strings go in both `lib/l10n/app_en.arb` and `app_ar.arb`, then `flutter gen-l10n`.
- Tests: `flutter test <file>`; finish with `flutter analyze` clean for touched files.

## Review Focus

- Offline / API failure when fetching languages: picker falls back to en+ar, never empty.
- Server language the app has no ARB for (e.g. `uz`): hidden from picker; interceptor must not send a code the app cannot render.
- `devices/register` called twice with same token/id (startup + login + refresh): deduped by signature, no storm.
- Token refresh before login (no auth token): no register call, no crash; registers after login.
- Logout offline/failed unregister: logout still completes (best effort, short timeout).
- Cursor `next` URL used verbatim (absolute, includes query) — not re-built with page numbers.
- Notification list currently sends `page`/`page_size` as GET *body* (`handleGetRequest(data:)`), so they never reach the server; fix with real query params.

---

## File Structure

- Modify `lib/common/services/device/device_info_service.dart` — `DeviceInfoData` gains `manufacturer`, `model`, `machine`; new `deviceName`.
- Create `lib/common/services/device/device_name.dart` — pure `composeDeviceName(...)`, iOS machine→marketing map.
- Modify Kotlin/Swift channel — return the raw fields.
- Create `lib/common/services/notifications/device_registrar.dart` — register/unregister/dedupe.
- Modify `lib/features/notification/data/repository_impl/notification_repo_impl.dart` (+ repository/usecases) — register/unregister, cursor list, query params.
- Modify `lib/core/api/request_handler.dart` + `lib/core/network/dio_client.dart` use — `queryParameters` on GET.
- Modify `lib/common/services/notifications/fcm_token_service.dart` — token-change callback replaces stub.
- Modify `lib/features/login/presentation/bloc/login_bloc.dart`, `lib/common/auth_bloc/auth_bloc.dart` — login fields, unregister on logout.
- Create `lib/features/settings/data/languages_repository.dart` + `language_option.dart`.
- Modify `lib/core/network/contract/api_headers_interceptor.dart`, `lib/common/locale_bloc/*`, `lib/features/settings/presentation/widgets/settings_sheets.dart`.
- Modify notification model/bloc/screen, `lib/main.dart` (`_handleNotificationTap`), `lib/utilities/dependencies_provider.dart` (registrations).

---

### Task 1: Device name

**Files:**
- Create: `lib/common/services/device/device_name.dart`; Test: `test/common/device_name_test.dart`
- Modify: `lib/common/services/device/device_info_service.dart`, `MainActivity.kt` (`getDeviceMeta`, ~line 37), `AppDelegate.swift` (`getDeviceMeta`, ~line 63)

**Interfaces:**
- Produces: `String composeDeviceName({required String platform, String manufacturer, String model, String machine})`; `DeviceInfoData.deviceName` getter; `getDeviceMeta` map gains `manufacturer`, `model` (Android: `Build.MANUFACTURER`, `Build.MODEL`), `machine` (iOS: `utsname().machine`).

- [ ] **Step 1: Write failing tests** in `device_name_test.dart`: `composeDeviceName(platform:'android', manufacturer:'samsung', model:'Samsung Galaxy S22')` == `'Samsung Galaxy S22'` (no duplicated manufacturer; capitalised); `(manufacturer:'xiaomi', model:'M2101K9G')` == `'Xiaomi M2101K9G'`; `(platform:'ios', machine:'iPhone17,1')` == `'iPhone 16 Pro'`; unknown machine `'iPhone99,9'` == `'iPhone'`; simulator `'arm64'` == `'iPhone'`; empty inputs on android == `'Android device'`.
- [ ] **Step 2: Run** `flutter test test/common/device_name_test.dart` → FAIL (file missing).
- [ ] **Step 3: Implement `composeDeviceName`** in `device_name.dart` with a const map for iPhone/iPad machine ids (cover iPhone 12→16 families and common iPads; fall back to `iPhone`/`iPad` by prefix).
- [ ] **Step 4: Extend `DeviceInfoData`** (`fromMap`/`toJson`/`_fallback`) with the three raw fields and `String get deviceName => composeDeviceName(...)`.
- [ ] **Step 5: Native:** add the fields to the Kotlin and Swift `getDeviceMeta` maps (Swift: `var u = utsname(); uname(&u)`, read `machine` via `withUnsafePointer`/`String(cString:)`).
- [ ] **Step 6: Run** the test → PASS.

### Task 2: Query params + register/unregister/language endpoints

**Files:**
- Modify: `lib/core/api/request_handler.dart` (`handleGetRequest` add `Map<String,dynamic>? queryParameters`, forward to `dioClient.get(queryParameters:)`), `notification_repository.dart`, `notification_repo_impl.dart`, `notification_usecases.dart`
- Test: `test/features/notification/notification_repo_test.dart`

**Interfaces:**
- Produces on `NotificationRepository`/`NotificationUseCases`:
  `Future<Either<String?, bool>> registerDevice(DeviceRegistration r)`,
  `Future<Either<String?, bool>> unregisterDevice(String token)`,
  `Future<Either<String?, NotificationListResponse>> getNotifications({int page = 1, int pageSize = 20, String? cursorUrl})`.
- `DeviceRegistration {String deviceId, String deviceName, String token, String platform, String? appVersion, String? language}` with `toJson()` → keys `device_id, device_name, token, fcm_token (same value), platform, app_version, language` (omit nulls).
- `NotificationListResponse` gains `bool cursor` parsing: `count` null in cursor mode; `hasMore` stays `next != null`.

- [ ] **Step 1: Failing tests** with a fake `RequestHandler`/Dio adapter: `getNotifications(page:2)` sends query `page=2&page_size=20` (not body); `getNotifications(cursorUrl:'https://x/api/v1/notifications/?cursor=abc')` requests that URL verbatim with no extra params; `DeviceRegistration.toJson` contains `device_id`,`device_name`,`token`,`fcm_token`,`platform` and omits null `language`; cursor response `{next:null,previous:null,results:[]}` parses with `hasMore == false`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** as in Interfaces. Default list stays page-number; cursor mode is selected by passing `pagination=cursor` as the first request (`page==1` request in cursor mode adds `pagination=cursor`); decide mode via a `bool useCursor` constant `true` in the bloc (Task 6).
- [ ] **Step 4: Run** → PASS.

### Task 3: DeviceRegistrar + FCM + login + logout

**Files:**
- Create: `lib/common/services/notifications/device_registrar.dart`; Test: `test/common/notifications/device_registrar_test.dart`
- Modify: `fcm_token_service.dart` (replace commented `_syncTokenToBackend` with `Future<void> Function(String token)? onTokenChanged`, invoked from `_handleTokenRefresh` and `initialize`), `login_bloc.dart` (~line 275), `auth_bloc.dart` (`_onLogout`, before token clearing ~line 210), `main.dart` (`_initializeFirebaseMessaging`), `dependencies_provider.dart` (register `DeviceRegistrar` lazy singleton, wire `onTokenChanged`)

**Interfaces:**
- Consumes: `DeviceIdService.ensure()`, `DeviceInfoService.getDeviceInfo()` (`deviceName`, `appVersion`), `FcmTokenService.getToken()`, `CacheStorage` (token `Constants.authToken`, locale `Constants.appLocale`), Task 2 usecases.
- Produces: `DeviceRegistrar({required deviceId, deviceInfo, fcm, cache, usecases})` with
  `Future<void> registerIfSignedIn()` (no-op without auth token or FCM token; dedupes on a signature of `deviceId|name|token|version|language` stored in cache key `device_registration_sig`; clears signature on failure),
  `Future<void> unregister()` (best effort, 5s timeout, never throws, clears signature),
  `Future<DeviceIdentity> identity()` → `{deviceId, deviceName, platform, appVersion}` for login.

- [ ] **Step 1: Failing tests** with fakes: signed-out → no call; signed-in twice with same token → one `registerDevice`; new token (refresh) same `deviceId` → second call with same `device_id`, new `token`; failing register clears signature so next call retries; `unregister` swallows timeout/error and clears signature; payload `device_id` equals `DeviceIdService.ensure()` value.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement `DeviceRegistrar`** per Interfaces; language field = current `Constants.appLocale` value.
- [ ] **Step 4: Wire:** `FcmTokenService.onTokenChanged = registrar.registerIfSignedIn`; call `registerIfSignedIn()` at end of `_initializeFirebaseMessaging` and after successful OTP verify / profile load.
- [ ] **Step 5: Login:** in `login_bloc.dart` build `OtpVerifyRequest` from `registrar.identity()` (`deviceId`, new `deviceName` field added to `OtpVerifyRequest` + `toJson` key `device_name`), stop using `deviceInfo.deviceId`.
- [ ] **Step 6: Logout:** in `AuthBloc._onLogout`, `await registrar.unregister()` right before `Constants.authToken` is cleared (token still valid for the call).
- [ ] **Step 7: Run** registrar tests and existing `test/common/auth_bloc` → PASS.

### Task 4: Languages repository + header interceptor

**Files:**
- Create: `lib/features/settings/data/language_option.dart`, `lib/features/settings/data/languages_repository.dart`; Test: `test/features/settings/languages_repository_test.dart`
- Modify: `api_headers_interceptor.dart` (`normalizeLanguage`), `test/core/network/contract/*` header test if it asserts the old squash

**Interfaces:**
- Produces: `LanguageOption {String code, String name, String englishName, bool rtl}`;
  `LanguagesRepository({required fetch, required CacheStorage cache, required Set<String> appLocales})` with `Future<List<LanguageOption>> load()` — fetch `api-public/v1/languages/`, cache raw JSON under key `languages_v1`, on failure use cache, else built-in `[en, ar]`; always intersect with `appLocales` (from `AppLocalizations.supportedLocales`); never returns empty.
- `ApiHeadersInterceptor.normalizeLanguage(raw)` returns the lowercase code if it is in `AppLocalizations.supportedLocales` language codes, else `'en'`.

- [ ] **Step 1: Failing tests:** server returns ar,en,uz with appLocales {ar,en} → [ar,en]; fetch throws + cached JSON → cached list; fetch throws + empty cache → [en, ar] built-ins; malformed JSON → built-ins; `normalizeLanguage('uz')` == `'en'` while `'ar-SA'` == `'ar'`.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.

### Task 5: Language change flow

**Files:**
- Modify: `lib/features/settings/presentation/widgets/settings_sheets.dart` (`_LanguageSheet` builds rows from `LanguagesRepository.load()`, native `name` from server), `lib/common/locale_bloc/locale_bloc.dart`, `NotificationBloc` listener, `notification repo` (add `setLanguage`)
- Add: `Future<Either<String?, bool>> setLanguage({required String language, String? deviceToken})` → `PATCH api/v1/auth/language/` body `{language, device_token}` (omit null token)
- Test: `test/features/settings/language_change_test.dart`; l10n: no new strings expected (picker names come from server).

**Interfaces:**
- Consumes: Task 4 repository, Task 3 `FcmTokenService.getToken()`, Task 2 usecases.
- Produces: `OnLocaleChanged` handler persists locale first (UI never waits on network), then fire-and-forget `setLanguage`; on failure it marks `language_pending_sync` in cache and `DeviceRegistrar.registerIfSignedIn()` / next startup retries the PATCH. After change, `NotificationBloc.add(OnNotificationInitial(force: true))`.

- [ ] **Step 1: Failing tests:** picking `ar` → cache saved, `setLanguage('ar', token)` called once with the FCM token, notification reload dispatched; PATCH failure keeps new locale and sets pending flag; pending flag retried by `registerIfSignedIn`; RTL follows `Locale` (existing MaterialApp behavior, no code).
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement** (inject a `LanguageSyncService` into `LocaleBloc` via `dependencies_provider.dart`). **Step 4: Run** → PASS.

### Task 6: Notifications cursor list + deep links

**Files:**
- Modify: `notification_item.dart` (keep `Map<String,dynamic> data` from `json['data']`), `notification_bloc.dart` (`_onInit`, `_onLoadMore` use `cursorUrl`), `notification_details_sheet.dart` / `notifications_screen.dart` (tap), `lib/main.dart` `_handleNotificationTap`, new `lib/features/notification/domain/notification_link.dart`
- Test: `test/features/notification/notification_bloc_cursor_test.dart`, `test/features/notification/notification_link_test.dart`

**Interfaces:**
- Produces: `sealed class NotificationLink` with `ProductLink(productId, shopId?)`, `ShopLink(shopId)`, `NoLink`; `NotificationLink.fromData(Map<String,dynamic>)`: `low_stock` + `product_id` → `ProductLink`; `expiry_digest` + `shop_id` → `ShopLink`; otherwise `NoLink`. Navigation: product → existing product detail route; shop link → inventory/expiring view (use existing route in `route_strings.dart`; if none exists for a shop, fall to inventory list).
- Bloc state gains `String? nextCursor`; load-more follows `nextCursor` verbatim; `currentPage` no longer used for cursor mode.

- [ ] **Step 1: Failing tests:** first load requests `pagination=cursor&page_size=20`; load-more requests the exact previous `next`; duplicate ids across pages dropped (existing behavior kept); `fromData` cases above incl. missing ids → `NoLink`; `expiry_digest` item with `expiring_count` renders without crash.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** → PASS.

### Task 7: Verification

- [ ] **Step 1:** `flutter gen-l10n` (only if ARB changed), `flutter analyze` → no new issues in touched files.
- [ ] **Step 2:** `flutter test test/common test/core/network test/features/notification test/features/settings` → all pass; then full `flutter test`.
- [ ] **Step 3:** Update `docs/notifications.md` and `docs/localization.md` (device lifecycle, language picker, cursor mode).
- [ ] **Step 4:** Single code review of the whole branch (`/code-review` on the branch diff), fix confirmed findings.
