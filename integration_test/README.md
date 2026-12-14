# QA automation

Real-backend end-to-end flow on an Android emulator/device.

    flutter test integration_test/qa_flow_test.dart -d <emulator-id> --dart-define=QA_AUTOMATION=true

`QA_AUTOMATION=true` only skips the Android system push-permission box (a
Flutter test cannot tap it). Accounts: Sudani 912776979, UAE 544097335, OTP
123456, test PIN 1234. It creates real test sales on those accounts.

What it checks: sign-in, cash / Bankak / split sales, Home equals the local
database, "Split" never a payment row, sign-out, other account shows none of the
first account's data, switch back, timings printed under `=== QA TIMINGS ===`.
