# JOVX Pair Consistency v0.15.2

- JOVX Delivery auto-dispatch waits for partner ready.
- Partner Store uses the unified v2 state machine through the backend.
- Partner cannot mark JOVX Delivery out_for_delivery/completed; courier + OTP owns post-ready states.
- Partner fulfillment strip follows the Delivery Job state for JOVX delivery.
- Member searching-for-courier message is shown only after ready.
- Cash-on-delivery wording points to courier collection.
- Courier earning is copied from delivery zone into the delivery job for settlements.
