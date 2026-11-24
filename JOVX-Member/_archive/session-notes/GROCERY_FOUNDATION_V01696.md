# JOVX Member v0.16.96 — Dukan Al Hara Grocery Foundation

## Goal
Establish a first-party grocery backend for **دكان الحارة** without mixing its inventory/fulfillment rules with the existing partner marketplace.

## Live backend foundation
Created an isolated `grocery_*` domain containing:
- store and category master data
- grocery staff roles
- suppliers and purchase orders
- products with piece / weight / pack sale types
- customer prices and JOVX member prices with price history
- internal cost history separated from customer catalog data
- aggregate stock (`on_hand`, `reserved`, generated `available`)
- lot/batch inventory with expiry dates and FEFO-ready indexing
- immutable-style inventory movement ledger
- waste records with cost impact
- customer-safe catalog view
- staff inventory snapshot view

## Seed state
`دكان الحارة` exists but is intentionally **closed**:
- `active=false`
- `accepts_orders=false`

Seeded categories:
1. خضار وفواكه
2. خبز
3. فروج
4. لحوم
5. ألبان وأجبان
6. بيض
7. مواد غذائية
8. احتياجات المنزل

## Inventory engine rules
- Numeric quantities support weighted products.
- Every stock-changing operation is lot-backed to keep lot totals and aggregate totals consistent.
- Stock cannot become negative.
- Reserved quantity cannot exceed on-hand quantity.
- Receiving creates a lot, updates aggregate stock, records the movement and refreshes current purchase cost.
- Waste deducts stock and records a cost-valued waste event.
- Product pricing is versioned; changing a price closes the previous open price first.

## Security
- RLS enabled across grocery business tables.
- Member-facing reads are restricted to active store/category/product/current-price data.
- Costs, suppliers, purchase orders, stock, lots, movement history and waste are restricted to authorized grocery operations roles or JOVX super-admin/admin.
- Inventory mutation is performed through role-checked RPCs.
- The public catalog view excludes internal cost and supplier data.

## Validation
A live transactional smoke test was executed and rolled back. It verified:
1. weighted product creation
2. price creation
3. receipt of 20 kg stock
4. reserve 2 kg
5. release 0.5 kg
6. consume 1.5 kg reserved stock
7. record 0.5 kg spoilage
8. final aggregate and lot stock both equal 18 kg with zero reserved stock
9. exactly five inventory ledger movements were generated

The smoke test passed and left no test data because the transaction was rolled back.

## Scope boundary
No member-facing grocery screen, grocery cart, grocery checkout, picker UI or delivery workflow is enabled in this release. The next implementation stage is **Admin Inventory**: products, suppliers, purchasing, pricing, stock and waste controls.
