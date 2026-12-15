# Dukan loose sales (sell by amount / by weight) - design

Approved mockup: `docs/ui-revamp/phase9-dukan-loose-sales-mockup.html` (approved 2026-12-15 with two copy rules: standard Arabic, no emoji).

## Intent
A small dukan buys a 50 kg sack and sells 15 g, or "20,000 worth", to each customer. The cashier (often 60+, little schooling) must know instantly how many grams to weigh, or how much money to ask for. Works fully offline.

## Goals
- Sell a kg product by money ("بالمبلغ") or by weight ("بالوزن") from one bottom sheet.
- Owner prices a sack by profit % or by price per kg; the app derives price and cost per kg.
- Zero change for phone shops, pharmacies and restaurants.

## Non-goals / anti-goals
- No new backend fields, no schema migration, no new product type.
- No scale/Bluetooth hardware. No typed decimals for the cashier.
- Must not slow or complicate the normal one-tap sell path.

## Key decisions (mine, from code recon)
- A **loose product = product with `unit == 'kg'`** (already in `kUnitsShop`). Price and cost are per kg. Quantity is a decimal string with at most 3 decimals (1 g), stock already REAL. Sales/returns/sync already carry decimal quantity (`Decimal3`).
- Feature gate = a **per-device setting "Sell by weight and amount"** (default off, App settings). The owner turns it on for a dukan; when off, no UI changes anywhere.
- Pack pricing (sack size, sack cost, profit %) is a **form-only helper** that fills price/cost per kg; nothing extra is stored.
- Money exactness: a loose line stores the exact money as an effective unit price (`unitPrice = money / kg`, 2 dp) so `kg x unitPrice` rounds to the money the customer pays. The shelf price stays in the line snapshot.
- Rounding: by-money -> kg rounded down to 5 g; by-weight -> money rounded to nearest 50 SDG. Both are constants in one place (settings UI for the step is out of scope).

## Approaches considered
1. Store stock/qty in grams with price per gram: needs decimal price (3.6) on the server, rejected.
2. Kg with decimal quantity (chosen): uses what the stack already supports.
3. New "loose product" flag/column: needs backend and migration, rejected.

## Left to the builder
Exact widget layout inside the design system, Arabic strings (MSA, no slang), icons from the design system.
