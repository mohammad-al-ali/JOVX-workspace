# JOVX Delivery Stage 6 — Auto Dispatch & SLA
- Auto-dispatch cron runs every minute.
- Assigns nearest available JOVX courier with fresh GPS and no active job.
- Assignment timeout triggers safe requeue/reassignment before pickup only.
- Never auto-reassigns after pickup flow starts.
- Pickup and delivery SLA breaches create attention flags and automatic incidents.
- Member UI shows searching/late states; Admin UI shows SLA/reassignment indicators.
