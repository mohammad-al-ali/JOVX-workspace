# Smart Merchant Publish Pipeline — Member 0.17.17+1717

- Smart Merchant acceptance creates a partner product draft only.
- Draft inherits fulfillment, delivery fee and ETA from active seller settings.
- Partner product review state is server-owned.
- Rejected products show the admin review note to the partner.
- Editing a rejected draft resubmits it through the existing review trigger.
- Partner products must be approved before store-catalog exposes them.
- No automatic product publishing was added.

Backend functions paired with this RC:
- smart-merchant-review v8
- admin-product-review v3
- store-catalog v6
