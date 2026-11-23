# JOVX Admin v0.12.18 — Simplified Operations UI

## Goal
Turn the Admin app from a feature-oriented control panel into a task-oriented mobile operations tool without changing backend business rules or permissions.

## Navigation
The bottom navigation is reduced to five stable destinations:
1. الرئيسية
2. العمليات
3. الأعضاء
4. الشركاء
5. المزيد

## Home
- Focuses on today's work instead of showing every metric.
- Shows three primary daily numbers: operations, sales, savings.
- Adds a "يحتاج انتباهك الآن" queue for delivery attention, Grocery, Store, membership review and support.
- Keeps total active members/partners and total savings as secondary reference metrics.

## Operations Center
- Store orders
- Dukan Al-Hara operations
- Delivery operations
- Customer support
- Push routing continues to land on the operational destination.

## Members Hub
- Members
- Cards
- Membership review
- Activation codes
- Account deletion

## Commerce Hub
- Partners
- Store catalog
- Dukan Al-Hara management
- Store/Grocery daily orders are intentionally surfaced from Operations instead of catalog management.

## Dukan Al-Hara
Reduced from 8 top-level tabs to 4:
- اليوم: orders + picking/packing
- المنتجات
- المخزون: quantities + purchases/receiving + waste
- الإدارة: store/pickup controls + suppliers

## Delivery
Reduced to three mental models:
- الآن: live routes, attention, map and incidents
- المندوبون: courier accounts, availability and locations
- الإدارة: zones, auto-dispatch, settlements, readiness and technical diagnostics

## More
Contains low-frequency controls only:
- Points/missions
- Daily scratch rewards
- Draws/prizes
- Notifications/campaigns
- JOVX Ads
- Transactions
- Audit Log

## Scope guard
No backend state machine, payment logic, delivery finance logic, permissions, Firebase setup, or Supabase schema was changed in this UI release.
