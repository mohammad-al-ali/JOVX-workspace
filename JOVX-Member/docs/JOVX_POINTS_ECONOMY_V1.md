# JOVX Points Economy v1

Status: Candidate / experimental.

## Core rules
- Only an active JOVX membership can earn or redeem points.
- Inactive/expired memberships keep their balance frozen; no deletion.
- Points are not cash and are not user-to-user transferable in V1.
- All meaningful credits/debits are server-side and written to points_ledger.
- Reversed source transactions must reverse linked points.

## Initial economic values
- Earn baseline at partners: 1 point per 1,000 SYP of eligible gross spend.
- Redemption reference value: 1 point = 10 SYP of JOVX in-network use value.
- Baseline economic return: 1% before campaign bonuses.
- Both values are server settings; clients must not authoritatively calculate balances.

## Planned earn rules
- Partner verified transaction: baseline rule above.
- JOVX Store purchase: funded from commerce margin; rate configured per product/category.
- Successful paid referral: fixed campaign reward; never on link/share alone.
- Membership renewal: fixed renewal bonus.
- Rewarded ad: tiny capped amount only, advertiser-funded.
- Verified review / missions: capped campaign points.
- App open / low-value engagement: maximum 1 point per eligible daily event; global micro-earn cap required before activation.

## Funding
Every issued point must carry a funding source: JOVX, partner, advertiser, or commerce margin.

## Wallet states
- active: earn + redeem.
- frozen: balance retained, earn/redeem disabled.

## V1 redemption
- Store rewards with a points_price may be redeemed through the authenticated member-points endpoint.
- Server validates active membership, balance, stock, product eligibility, and writes the debit to points_ledger.

## Next implementation step
Add admin economy controls: redemption value, earning ratios, micro-earn cap, partner campaign multipliers, liability dashboard, and funding-source reporting.
