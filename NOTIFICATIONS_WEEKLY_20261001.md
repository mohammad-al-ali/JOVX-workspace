# Weekly notification history

- Default: current Monday–Sunday week in Syria time (UTC+3), consistent with the existing order history selector.
- Earlier weeks remain available; no records are deleted or automatically marked read.
- Fetch 30 notifications per page, merging four sources with a stable timestamp + prefixed-ID cursor. Each source reads at most 31 candidates; preserve timestamp microseconds.
- Filter by authenticated owner and week on the server. Support ownership uses the ticket join, avoiding the old 100-ticket cutoff. Family accounts cannot list prize notifications.
- The bell count remains global. The global bulk action is explicitly labelled “قراءة كل الأسابيع”.
- Weekly loading is opt-in through week_offset, preserving old clients and existing notification actions. JWT verification remains enabled.
- Photos/card changes from the previous commit remain included.

Validation: executable backend test passed for Syria week boundaries, 152 same-timestamp notifications across four sources with no loss/duplication, owner query constraints, family exclusions, bounded pages and invalid cursors. Node syntax checks and Dart grammar parsing passed. Live member-notifications version 10 verified against deployed sources; read-only weekly queries confirmed the current DB window. Flutter analysis/build and device UI testing were not available in this environment.
