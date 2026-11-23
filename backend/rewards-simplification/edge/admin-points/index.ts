import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

function out(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...cors,
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    },
  });
}

function envKey(jsonName: string, legacyName: string) {
  const raw = Deno.env.get(jsonName);
  if (raw) {
    try {
      const value = JSON.parse(raw);
      if (value?.default) return String(value.default);
    } catch {
      // Fall through to the legacy single-key variable.
    }
  }
  return Deno.env.get(legacyName) ?? "";
}

function number(value: unknown, fallback = 0) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function code(error: unknown, fallback: string) {
  const message = String((error as { message?: unknown })?.message ?? error);
  return message.match(/JOVX_[A-Z0-9_]+/)?.[0] ?? fallback;
}

function publicPoints(rawLedgerUnits: unknown) {
  return Math.round((number(rawLedgerUnits) / 10) * 10) / 10;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (!['GET', 'POST'].includes(req.method)) {
    return out({ error: "METHOD_NOT_ALLOWED" }, 405);
  }

  try {
    const auth = req.headers.get("Authorization") ?? "";
    if (!auth.startsWith("Bearer ")) return out({ error: "AUTH_REQUIRED" }, 401);
    const url = Deno.env.get("SUPABASE_URL") ?? "";
    const secret = envKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
    const publishable = envKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
    if (!url || !secret || !publishable) {
      return out({ error: "SERVER_CONFIGURATION" }, 500);
    }

    const caller = createClient(url, publishable, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const admin = createClient(url, secret, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: userResult, error: userError } = await caller.auth.getUser(
      auth.slice(7),
    );
    if (userError || !userResult.user) return out({ error: "INVALID_SESSION" }, 401);
    const userId = userResult.user.id;
    const { data: staff, error: staffError } = await admin
      .from("jovx_staff")
      .select("role,active")
      .eq("user_id", userId)
      .maybeSingle();
    if (staffError) throw staffError;
    if (!staff?.active) return out({ error: "ADMIN_ACCESS_DENIED" }, 403);
    if (!['super_admin', 'admin', 'finance'].includes(String(staff.role))) {
      return out({ error: "ADMIN_ROLE_FORBIDDEN" }, 403);
    }

    if (req.method === "POST") {
      let body: Record<string, unknown>;
      try {
        body = await req.json();
      } catch {
        return out({ error: "INVALID_REQUEST" }, 400);
      }
      const action = String(body.action ?? "");
      if (action === "save_config") {
        const { data, error } = await admin.rpc("service_save_points_config_v2", {
          p_actor_user_id: userId,
          p_enabled: body.enabled === true,
          p_daily_login_enabled: false,
          p_daily_login_points: 0,
        });
        if (error) return out({ error: code(error, "POINTS_CONFIG_SAVE_FAILED") }, 400);
        return out(data);
      }
      if (action === "set_rollout") {
        if (staff.role !== "super_admin") {
          return out({ error: "SUPER_ADMIN_REQUIRED" }, 403);
        }
        const { data, error } = await admin.rpc("service_set_points_rollout_v2", {
          p_actor_user_id: userId,
          p_partner_purchase_enabled: body.partner_purchase_enabled === true,
          p_store_purchase_enabled: body.store_purchase_enabled === true,
          p_redemption_enabled: body.redemption_enabled === true,
          p_acknowledge_economy_version: Math.trunc(
            number(body.acknowledge_economy_version),
          ),
        });
        if (error) return out({ error: code(error, "POINTS_ROLLOUT_SAVE_FAILED") }, 409);
        return out(data);
      }
      if (['create_campaign', 'toggle_campaign'].includes(action)) {
        return out({ error: "POINTS_PROMOTIONS_DEFERRED" }, 409);
      }
      return out({ error: "ACTION_NOT_SUPPORTED" }, 400);
    }

    async function allRows(makeQuery: () => any) {
      const result: Record<string, unknown>[] = [];
      for (let offset = 0; offset < 100000; offset += 1000) {
        const page = await makeQuery().range(offset, offset + 999);
        if (page.error) throw page.error;
        const rows = (page.data ?? []) as Record<string, unknown>[];
        result.push(...rows);
        if (rows.length < 1000) return result;
      }
      throw new Error("JOVX_POINTS_REPORT_TOO_LARGE");
    }

    const { data: settingRows, error: settingsError } = await admin
      .from("system_settings")
      .select("key,value,updated_at")
      .in("key", ["points_economy_v2", "operational_epoch_v1", "store_handoff_v1"]);
    if (settingsError) throw settingsError;
    const settings = new Map(
      (settingRows ?? []).map((row: any) => [String(row.key), row]),
    );
    const config = settings.get("points_economy_v2")?.value ?? {};
    const epoch = String(
      settings.get("operational_epoch_v1")?.value?.started_at ??
        "1970-01-01T00:00:00Z",
    );
    const accrualStartedAt = String(config.accrual_started_at ?? epoch);
    const handoffReady =
      settings.get("store_handoff_v1")?.value?.enabled === true;

    const [ledger, balances, fundingRows, partners, sellers] = await Promise.all([
      allRows(() =>
        admin
          .from("points_ledger")
          .select("direction,points,source_type,created_at")
          .gte("created_at", epoch)
      ),
      allRows(() => admin.from("member_balances").select("points_balance")),
      allRows(() =>
        admin
          .from("points_purchase_funding_ledger_v2")
          .select(
            "direction,funder_type,partner_id,eligible_sales_minor_syp,funding_minor_syp,public_points,created_at",
          )
          .gte("created_at", accrualStartedAt)
          .order("created_at", { ascending: true })
      ),
      allRows(() =>
        admin
          .from("partners")
          .select("id,name,status,image_url,category")
          .eq("status", "active")
          .order("name")
      ),
      allRows(() =>
        admin
          .from("store_sellers")
          .select("id,name,status,partner_id,seller_type")
          .eq("status", "active")
          .order("name")
      ),
    ]);
    const [{ count: activeMembers, error: membersError }, rewardResult] =
      await Promise.all([
        admin
          .from("memberships")
          .select("id", { count: "exact", head: true })
          .eq("status", "active"),
        admin
          .from("store_products")
          .select("id,seller_id,list_price_syp,member_price_syp,stock_qty,points_price,status,fulfillment,specs")
          .eq("status", "published")
          .gt("stock_qty", 0)
          .gt("points_price", 0),
      ]);
    if (membersError || rewardResult.error) throw membersError ?? rewardResult.error;
    const jovxSellerIds = new Set(
      sellers
        .filter((row: any) => row.seller_type === "jovx" && row.status === "active")
        .map((row: any) => String(row.id)),
    );
    const rewardProducts = (rewardResult.data ?? []).filter(
      (row: any) =>
        row.specs?.reward_only === true &&
        number(row.list_price_syp) === 0 && row.member_price_syp == null &&
        ["pickup", "digital"].includes(String(row.fulfillment ?? "")) &&
        jovxSellerIds.has(String(row.seller_id)),
    ).length;

    let issued = 0;
    let redeemed = 0;
    const bySource: Record<string, number> = {};
    for (const row of ledger as any[]) {
      const points = publicPoints(row.points);
      if (row.direction === "credit") {
        issued += points;
        bySource[String(row.source_type)] =
          (bySource[String(row.source_type)] ?? 0) + points;
      } else {
        redeemed += points;
      }
    }
    const outstanding = balances.reduce(
      (total, row: any) => total + number(row.points_balance),
      0,
    );

    const partnerRows = partners.map((row: any) => ({
      id: row.id,
      name: row.name,
      image_url: row.image_url ?? "",
      subtitle: row.category ?? "",
    }));
    const partnerMap = new Map(partnerRows.map((row: any) => [String(row.id), row]));
    const storeRows = sellers.map((row: any) => ({
      id: row.id,
      name: row.name,
      image_url: partnerMap.get(String(row.partner_id))?.image_url ?? "",
      subtitle: row.seller_type === "partner" ? "متجر شريك" : "JOVX Store",
    }));

    const fundingMap = new Map<string, any>();
    let partnerFunding = 0;
    let jovxFunding = 0;
    let partnerSales = 0;
    let jovxSales = 0;
    for (const row of fundingRows as any[]) {
      const sign = row.direction === "debit" ? -1 : 1;
      const amount = number(row.funding_minor_syp) * sign;
      const sales = number(row.eligible_sales_minor_syp) * sign;
      const points = number(row.public_points) * sign;
      if (row.funder_type === "partner" && row.partner_id) {
        const id = String(row.partner_id);
        const partner = fundingMap.get(id) ?? {
          partner_id: id,
          partner_name: partnerMap.get(id)?.name ?? "شريك",
          eligible_sales_syp: 0,
          funding_syp: 0,
          points: 0,
          entries: 0,
        };
        partner.eligible_sales_syp += sales;
        partner.funding_syp += amount;
        partner.points += points;
        partner.entries += 1;
        fundingMap.set(id, partner);
        partnerFunding += amount;
        partnerSales += sales;
      } else {
        jovxFunding += amount;
        jovxSales += sales;
      }
    }

    return out({
      ok: true,
      role: staff.role,
      config: {
        ...config,
        economy_version: 2,
        earn_current_syp_per_point: 100,
        earn_minor_syp_per_point: 10000,
        redemption_current_syp_per_point: 1,
        redemption_minor_syp_per_point: 100,
        public_units_per_point: 10,
        purchase_reward_percent: 1,
        partner_funding_percent: 1,
        promotional_points_enabled: false,
      },
      gates: {
        store_handoff_ready: handoffReady,
        reward_products: rewardProducts,
        can_enable_store_purchase: handoffReady,
        can_enable_redemption: rewardProducts > 0,
        promotions_deferred: true,
      },
      stats: {
        issued_points: issued,
        redeemed_points: redeemed,
        outstanding_points: outstanding,
        outstanding_value_syp: outstanding * 100,
        redemption_rate: issued > 0 ? redeemed / issued : 0,
        active_members: activeMembers ?? 0,
      },
      sources: Object.entries(bySource)
        .map(([source, points]) => ({ source, points }))
        .sort((a, b) => b.points - a.points),
      campaigns: [],
      targets: { partners: partnerRows, stores: storeRows },
      funding: {
        rule: {
          purchase_reward_percent: 1,
          partner_funding_percent: 1,
          delivery_excluded: true,
          starts_from_activation: true,
        },
        stats: {
          partner_funding_syp: partnerFunding,
          jovx_funding_syp: jovxFunding,
          partner_eligible_sales_syp: partnerSales,
          jovx_eligible_sales_syp: jovxSales,
          entries: fundingRows.length,
        },
        partners: [...fundingMap.values()].sort(
          (a, b) => b.funding_syp - a.funding_syp,
        ),
      },
      operational_epoch: epoch,
      accrual_started_at: accrualStartedAt,
    });
  } catch (error) {
    console.error("admin-points", error);
    return out({ error: code(error, "POINTS_OVERVIEW_FAILED") }, 503);
  }
});

