# Conversion groups

Every group follows `CONVERSION.md`, uses the components in `COMPONENTS.md`, and checks its own folders with `tool/ds_gate.sh`. Each group owns only its folders (code and tests under `test/features/<same>`). New strings go to `docs/design-system/new-strings-<group>.txt`.

| # | Group | Owns | Notes |
|---|---|---|---|
| 1 | auth | features/login, pin, splash, registration, pairing, approval, devices | Also create `DsPhoneField` (new file `ds_phone_field.dart` in the package + one appended export line), porting `lib/widgets/phone_number_field.dart` and `login_country.dart`. Keep auth UX: large title, auto-submit code screen, passcode pad with haptics, Face ID. |
| 2 | sell | features/pos, cart, receipt, shifts, debts | Keep Sell flow: list with inline stepper, Charge dock, ticket sheet, Cash/Bankak, change due, keypad + custom amount PageView. PDF/print code may keep `pdf` package widgets. |
| 3 | products | features/products, category, stockcount | Keep products-v2 design. Delete unreferenced old files (single `rm` each, grep first). |
| 4 | inventory | features/inventory | Includes update_stock_screen.dart. Delete unreferenced old inventory views. |
| 5 | sales | features/sales_history, returns, reports_share | Delete the 12 old reports files listed in the ui-revamp-workflow memory if unreferenced. fl_chart allowed, colours/text/sizes from tokens. |
| 6 | business | features/business, dashboard, main_screen | main_screen = tab shell on `DsBottomNav`; keep tab order and role logic. Manage tile fills become accent tokens. |
| 7 | people | features/customers, users, settings, notification, sync | |
| 8 | shared | lib/core, lib/common, lib/barcode_scanner, lib/utilities, lib/config (not router) | GlobalSnackBar must wrap `DsNotification`, same public API. Do this group last in the dependency sense: do not delete `lib/widgets` or `lib/theme` (the main session does after all groups report). |

Report format: files converted, gate result per folder, anything blocked by a missing package component, tests run.
