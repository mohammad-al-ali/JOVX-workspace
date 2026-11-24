# Admin weekly records — 2026-10-04

Registers use Saturday 00:00 through Friday 23:59:59.999999 in the Syria
reporting zone (UTC+3), matching the existing grocery stock register.
Shared record timestamp formatting uses the same zone, independent of the phone.

## Coverage

- Financial transactions and each member's transaction history.
- Administrative audit and partner activity.
- Store orders, partner store orders and grocery orders.
- Product review queues, rejections and decision history.
- Membership applications, renewal requests/history and account deletion requests.
- Support ticket lists, notification campaigns and advertising campaigns.
- Draw cycles/results, past daily reward campaigns and daily reward activity.
- Grocery stock movement dates continue to follow its server-side weekly report.

Weekly cards display date boundaries and record counts. The latest available
week opens initially; older weeks can be expanded. Weeks containing pending work
also open automatically, including when refresh adds a new pending item.
Search/status filters run before grouping. Existing row actions are preserved.
Records without usable timestamps remain accessible under an undated group.
Grouping preserves all supplied rows and removes the extra presentation caps
of 12/20/40 records from embedded histories.

## Data scope

This is a presentation change. Existing endpoint history limits and pagination
remain in force; existing load-more actions continue to append records before
regrouping. Card counts describe available records, not certified full-period
totals. Financial summary labels explicitly refer to displayed records. The
grocery weekly stock report retains its server-owned full-period calculations.
Product/member inventories and configuration summaries are not event histories.

## Verification

114 tests passed, including Friday/Saturday boundaries, year changes, leap dates,
time-zone offsets, missing dates, stable ordering, 250-record preservation,
older pending work, expansion actions and searching an older week.
Strict Flutter analysis passed. An Arabic phone-width register render was checked.
No APK build, backend migration or backend deployment was performed.
