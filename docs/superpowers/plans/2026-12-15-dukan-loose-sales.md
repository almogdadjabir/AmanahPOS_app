# Dukan Loose Sales Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a dukan sell kg products by money or by weight from one sheet, with sack pricing by profit %, fully offline.

**Architecture:** Pure-Dart `LooseSaleMath` (exact decimals) feeds a new cart-line shape (decimal kg + effective unit price) that flows through the existing sale draft/stock/sync path, which already carries decimal quantities. A per-device setting gates all UI.

**Tech Stack:** Flutter, flutter_bloc, amana_design_system, existing `ExactDecimal` (`lib/features/pos/domain/sale_math.dart`), `LocalStorage` prefs, ARB l10n (en + ar).

**Spec:** `docs/superpowers/specs/2026-12-15-dukan-loose-sales-design.md` (mockup `docs/ui-revamp/phase9-dukan-loose-sales-mockup.html`)

## Global Constraints
- No git commits by Claude: user commits and pushes (memory rule). Steps say "stage" at most when asked.
- Arabic copy: standard Arabic, no Sudanese slang. No emoji anywhere; icons from the design system.
- App bar and bottom docks come from the design system (blur docks), never custom.
- Money and quantity are decimal strings, never doubles, in anything stored or sent. Quantity max 3 decimals.
- Rounding constants: gram step 5 g (by money, round down), money step 50 (by weight, round to nearest). One constants home: `LooseSaleMath`.
- Nothing visible changes when the setting is off.
- Verify with flutter analyze + full tests run in foreground (memory rule); no screenshots, inspect render tree.

## Review Focus
- Money 0 or less than 5 g of product: Add button disabled, no zero-weight line.
- Requested weight/money above stock: stock-limit notice with remaining kg, same as today.
- Price per kg empty or 0 on the product: sheet shows "set a price" and cannot add.
- Product with `trackInventory == false`: no stock cap.
- Same loose product added twice: two merges into one line (weights add) or edits the line; never a fractional `int` crash.
- Returning part of a loose line (0.250 kg of 0.555): returns screen handles decimal quantity.
- RTL: numbers stay LTR, keypad stays LTR.

---

### Task 1: LooseSaleMath (pure core)

**Files:**
- Create: `lib/features/pos/domain/loose_sale_math.dart`
- Test: `test/features/pos/domain/loose_sale_math_test.dart`

**Interfaces:**
- Produces:
  - `class LooseSale { final String kg; final String money; final String unitPrice; }` (kg: 3 dp, money: 2 dp, unitPrice: 2 dp)
  - `abstract final class LooseSaleMath` with static members:
    - `const int gramStep = 5; const int moneyStep = 50;`
    - `String costPerKg({required String packKg, required String packCost})`
    - `String priceFromProfit({required String costPerKg, required String profitPct})`
    - `String profitPctFromPrice({required String costPerKg, required String pricePerKg})`
    - `LooseSale? fromMoney({required String pricePerKg, required String money})` (null if kg rounds to 0)
    - `LooseSale? fromGrams({required String pricePerKg, required int grams})` (null if grams <= 0 or price <= 0)
    - `int gramsOf(String kg)`

- [ ] **Step 1: Write failing tests** (worked example: pack 50 kg, cost 150000, profit 20%)
  - `costPerKg(50,150000) == '3000.00'`; `priceFromProfit(3000.00,20) == '3600.00'`; `profitPctFromPrice(3000.00,3600.00) == '20.00'`
  - `fromMoney(3600.00,'2000')`: kg `'0.555'`, money `'2000.00'`; and `(Decimal(kg)*Decimal(unitPrice)).toFixed(2) == '2000.00'` using `ExactDecimal`
  - `fromMoney(3600.00,'10')` (2.7 g -> 0 g step) returns null
  - `fromGrams(3600.00,15)`: money `'50.00'` (54 rounded to step 50), kg `'0.015'`, `kg*unitPrice` rounds to `'50.00'`
  - `fromGrams(3600.00,1000)`: money `'3600.00'`, unitPrice `'3600.00'`
  - `fromGrams('0',100)` null; `gramsOf('0.555') == 555`
- [ ] **Step 2: Run** `flutter test test/features/pos/domain/loose_sale_math_test.dart` -> FAIL (file missing)
- [ ] **Step 3: Implement** with `ExactDecimal`/`BigInt` only (no double). By-money: grams = floor(money / pricePerKg * 1000 / gramStep) * gramStep; unitPrice = round2(money / kg). By-grams: money = round(kg*price / moneyStep) * moneyStep, but if that rounds to 0 use kg*price exact 2 dp; unitPrice = round2(money / kg).
- [ ] **Step 4: Run test** -> PASS

### Task 2: Gate setting

**Files:**
- Create: `lib/features/settings/domain/loose_sales_setting.dart`
- Modify: `lib/features/settings/presentation/app_settings_screen.dart`, `lib/main.dart` (init), `lib/l10n/app_en.arb`, `lib/l10n/app_ar.arb`
- Test: `test/features/settings/loose_sales_setting_test.dart`

**Interfaces:**
- Produces: `abstract final class LooseSalesSetting { static final ValueNotifier<bool> enabled; static Future<void> load(); static Future<void> set(bool v); static bool isLoose(ProductData p) }` where `isLoose` = `enabled.value && p.unit?.trim() == 'kg'`. Key `loose_sales_enabled` in `LocalStorage` (bool).

- [ ] **Step 1: Test** default false; `set(true)` then a fresh `load()` reads true; `isLoose` true only for unit kg and enabled; false for `pcs`.
- [ ] **Step 2: Run** -> FAIL. **Step 3: Implement**, load in startup next to `LocalStorage.preloadPrefs`, add a switch row "Sell by weight and amount" in App settings using the design-system row. Arabic: "البيع بالوزن وبالمبلغ", helper "يفعّل بيع المنتجات المقدّرة بالكيلو بالوزن أو بمبلغ معيّن". **Step 4: Run** -> PASS.

### Task 3: Sack pricing helper in product form

**Files:**
- Modify: `lib/features/products/presentation/product_form_screen.dart` (new section visible when `LooseSalesSetting.enabled` and `_unit == 'kg'`)
- Create: `lib/features/products/presentation/widgets/pack_pricing_section.dart`
- Test: `test/features/products/pack_pricing_section_test.dart`

**Interfaces:**
- Consumes: `LooseSaleMath.costPerKg/priceFromProfit/profitPctFromPrice`.
- Produces: `PackPricingSection({required void Function(String costPerKg, String pricePerKg) onApply})` stateful widget: fields sack size (kg), sack cost, profit % OR price per kg (segmented), live example table (1 kg, 0.5 kg, 15 g, 20,000 buys X kg, profit per sack).

- [ ] **Step 1: Widget test:** entering 50 / 150000 / 20% shows `3,600` for 1 kg and calls `onApply('3000.00','3600.00')`; switching to price-per-kg 3600 shows 20%.
- [ ] **Step 2-4:** run FAIL, implement (writes the form's `_costCtrl` and `_priceCtrl` via `onApply`), run PASS. Existing form tests must stay green. Arabic: "حجم الكيس", "سعر شراء الكيس", "نسبة الربح", "سعر الكيلو".

### Task 4: Cart line and bloc for loose lines

**Files:**
- Modify: `lib/features/pos/data/model/pos_cart_item.dart`, `lib/features/pos/presentation/bloc/pos_bloc.dart` (+ event/state parts), `lib/features/pos/data/repository_impl/pos_repo_impl.dart:96-125`
- Test: `test/features/pos/loose_cart_test.dart`

**Interfaces:**
- Consumes: `LooseSale`.
- Produces: `PosCartItem` gains `final String? looseKg; final String? looseUnitPrice;` plus `bool get isLoose`; when loose, `quantity` stays `1` for counting, `price` returns `looseUnitPrice`, `lineGross = price * kgAsDouble`, grossCents derived from `ExactDecimal(kg*unitPrice)` (not double). New events `PosAddLoose({required ProductData product, required LooseSale sale, bool ignoreStockLimit})` (replaces an existing loose line of that product) and `PosEditLoose` is the same event. `_draftLine` sends `quantity: looseKg`, `unitPrice: looseUnitPrice`, snapshot keeps shelf `price`. Stock check `kg <= stockLevel` when tracked.

- [ ] **Step 1: Tests:** add loose line 0.555 kg @ 3603.60 -> `lineTotal == 2000.0`, `grossCents == 200000`; re-adding replaces; over-stock emits `PosIssue.stockLimit`; `_draftLine` yields quantity `'0.555'`; normal items unchanged (existing pos tests stay green).
- [ ] **Step 2-4:** FAIL, implement, PASS. `PosDecrementItem` on a loose line removes it; `lastSoldQuantities` keeps `int` for normal items, loose excluded.

### Task 5: Sell sheet, list tap, cart line, receipt

**Files:**
- Create: `lib/features/pos/presentation/widgets/loose_sale_sheet.dart`
- Modify: `lib/features/pos/presentation/widgets/pos_product_list.dart` (tap, badge, "per kg" price), `lib/features/cart/presentation/cart_line.dart`, `lib/features/pos/presentation/widgets/sale_receipt_sheet.dart`
- Test: `test/features/pos/loose_sale_sheet_test.dart`

**Interfaces:**
- Consumes: `LooseSaleMath`, `PosAddLoose`, `LooseSalesSetting.isLoose`.
- Produces: `Future<void> showLooseSaleSheet(BuildContext, {required ProductData product, PosCartItem? editing})`.

- [ ] **Step 1: Widget tests** (follow `docs/ui-revamp` mockup): default tab "بالمبلغ"; keypad `2000` shows "555 جرام"; tab "بالوزن" chip "ربع كيلو" sets 250 and shows the money; Add disabled at 0; tap on loose product row opens the sheet and does NOT add 1; normal product still adds 1; setting off -> loose product adds 1 as before.
- [ ] **Step 2-4:** FAIL, implement. Sheet = blurred dock (design system), tabs, entry, chips (money 500/1000/2000/5000/10000; weight 50 g/100 g/ربع كيلو/نصف كيلو/كيلو), yellow answer box, keypad forced LTR, Add button. Cart line shows "555 جرام" and reopens the sheet on tap; receipt prints grams (kg below 1 shows grams, 1 and above shows kg with up to 3 dp). PASS.

### Task 6: Returns, stock display, l10n and full verification

**Files:**
- Modify: returns quantity formatting if it assumes `int` (find with `grep -rn "int.parse\|toInt()" lib/features/returns lib/features/sales_history`), `lib/l10n/app_en.arb`, `lib/l10n/app_ar.arb`
- Test: extend existing returns tests with a decimal-quantity case

- [ ] **Step 1:** write a returns test with a 0.555 kg line returning 0.250 kg; run to see if it fails; fix only what fails.
- [ ] **Step 2:** `flutter gen-l10n`; every new key exists in en and ar (ar checked for MSA, no slang).
- [ ] **Step 3:** `flutter analyze` (zero new issues) and `flutter test` full suite, foreground. Expected: all pass.
- [ ] **Step 4:** report device-test checklist to the user (not device-tested by me).
