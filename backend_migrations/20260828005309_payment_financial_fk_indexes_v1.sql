-- Applied live: 20260828005309 payment_financial_fk_indexes_v1
create index if not exists delivery_jobs_settlement_id_idx on public.delivery_jobs(settlement_id) where settlement_id is not null;
create index if not exists courier_settlements_created_by_idx on public.courier_settlements(created_by) where created_by is not null;
create index if not exists courier_settlements_cancelled_by_idx on public.courier_settlements(cancelled_by) where cancelled_by is not null;
