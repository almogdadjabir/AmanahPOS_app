# Phase 6: Sales history, returns, refunds, cancellations

Status key: PASS = automated test executed; SOURCE = read in code only; NOT TESTED = no evidence.
Emulator observations are listed below.

## Refund destination matrix (the rule, enforced in `RefundPolicy` + `RefundService`)

| Sale paid with | Refund allowed? | Method sent | Evidence |
|---|---|---|---|
| cash / bankak / card / bank_transfer / mobile_wallet | yes | the sale's own method only | PASS `refund_destination_test` |
| split (cash + bankak ...) | yes, merchant picks ONE of its real parts | chosen part; capped at that part minus earlier refunds | PASS |
| split without saved allocations | blocked | none | PASS |
| credit, or any split with a credit part | blocked | none | PASS |
| loyalty_points / unknown | blocked | none | PASS |

Source for the credit rule: desktop issues #65/#66 (`docs/ui-revamp/phase5-onaccount-mockup.html`,
`docs/superpowers/plans/2026-11-26-mobile-parity-phases.md`): a sale with an on-account part is
refused for refund. `DebtStore` never counts refunds, so allowing it would corrupt debts.
The check is in `RefundService` (authoritative, inside the write transaction), mirrored in
`ReturnsBloc` so the screen never offers what the writer would refuse.

## Findings

1. Credit/split fell back to cash (`ReturnsBloc._methodFor`): FIXED. Fallback removed. PASS.
2. Customer name/phone search: FIXED in `LocalSalesHistory.page` (name LIKE, phone tail match
   across `+249`, `0`, spaces, Arabic-Indic digits; tenant scoping kept). PASS `customer_search_test`.
3. Walk-in for known customers: FIXED. Names resolved with ONE query per page. Unresolved id shows
   "Customer", never "Walk-in". PASS.
4. Split allocations: detail screen shows `SalePaymentBreakdownCard` from persisted
   `sale_payments` only; credit listed apart; a note when none were saved. SOURCE (no widget test yet).
5. Damaged returns: server always restocks (`RefundService` doc). The screen now says so and tells
   the merchant to reduce stock with a count. No local stock deduction (would double-count). SOURCE.
6. Offline stock timing: all return copy now says stock is restored once it syncs. SOURCE.
7. Receipt prefix: list rows show `shortRef` (last 10 chars); detail keeps the full copyable ref. SOURCE.

Also: tapping a return line selects ONE unit (whole remainder for kg/m lines); cancelling a credit
sale whose customer already paid is refused (`CancelOutcome.debtAlreadyPaid`) so no negative
balance appears; cancel text explains it moves no money; filters gained Split and On account.

## Backend work (amanaPOS-be, same `development` branch, uncommitted)

Done in this round, with tests (`apps/sales/tests/test_refund_destination.py`, 8 tests):
- **Refund method is validated by the server.** A refund may only go back by a method the sale was paid with; a split sale is capped per
  part across all its refunds. New codes `REFUND_METHOD_NOT_ALLOWED` and `REFUND_EXCEEDS_METHOD_PART` (catalog en/ar).
  The phone already enforced this; the server now refuses a bad old queued item instead of recording it.
- **Inventory disposition.** New optional `disposition` (`restock` | `damaged` | `expired`). Damaged returns refund the money and do not
  restock. The phone sends `damaged` when the Damaged reason is picked; the screen note now says so.
- Documented in the BE `docs/sync-contract-deviations.md` item 46.
- BE suite: 1578 of 1580 pass. The 2 errors are login tests that need Redis (Celery broker, port 6379), which is not running here.

Still not built (needs a product decision, not invented):
- Refunds of sales with an on-account part: the server keeps its debt-ledger behaviour, the phone still blocks them (desktop rule).
- A rejected-after-cash-handover reconciliation workflow.
- The missing split allocations on the 175.31 sale: not a bug in the phone. `SaleApplier` stores `payments[]` whenever the feed sends them and the server serializes them; that sale has no payment rows on the server, so it is legacy data from before parts were saved. The amounts cannot be reconstructed; the screen says so honestly and the refund stays blocked.

## Emulator QA (emulator-5554, debug build, AlHawi shop, Dec 17 2026)

Observed on device (screenshots in the session scratchpad only, not saved to the repo):
- PASS: list rows show customer names (`ali`, `خلودي`) instead of Walk-in, and the receipt tail.
- PASS: search "ali" returns 18 sales (name match; also matched "khalid" as a substring).
- PASS: search by receipt tail finds the sale and "No sales found" + Clear filters shows for no match.
- PASS: split sale 175.31 shows "Payment breakdown was not saved" (this sale has no allocation rows on the phone), and Return items shows the blocked notice; the Refund button stays disabled even with the line ticked.
- PASS: on-account sale 810.44 (A4 paper 5kg x2): detail shows customer + "On account"; Return items shows the on-account block notice and a disabled button. Damaged reason shows the stock note.
- Note: the finding-4 sale really has no saved allocations, so the 100 + 75.31 example could not be shown. The device never had them stored; the root cause of that missing data (feed vs local write) is not investigated.
- Minor UI: lines stay tickable on a blocked sale (harmless, button disabled).
- NOT TESTED on device: actually submitting any refund or cancel (would mutate the merchant's data and no isolated QA sales were created), Arabic, dark mode, large text, IStore merchant, offline mode, printing.

## Not verified / not done

- Dark mode, 130-200% text, tablet widths, Arabic and print/PDF checks.
- No widget test for the new detail breakdown card or the return screen's blocked/split states.
- Performance at 10k-50k sales: search uses `LIKE` + a customers subquery; not measured.
- Permission changes while the return screen is open; shift/report reconciliation after returns
  (existing dashboard tests pass; nothing new added).
- Outbox crash-injection beyond existing tests; `rtOneUnitHint` string added but unused.
