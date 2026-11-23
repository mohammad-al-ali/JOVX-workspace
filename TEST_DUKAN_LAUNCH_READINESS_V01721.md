# Test Checklist — Dukan Member v0.17.21+1721

1. Open دكان الحارة while production orders are disabled: closed-state wording should be clean and contain no "نسخة اختبار" label.
2. After Admin later makes Dukan launch-ready and opens orders, verify product images/fallbacks.
3. Add items and open cart.
4. Choose a supported Hasakah area: delivery fee + ETA + expected total should appear before confirmation.
5. Enter an unsupported area: checkout must refuse confirmation.
6. Change cart quantities: quote/expected total should refresh.
7. Confirm a valid order: order should appear once only and delivery price must match the server-created order.
