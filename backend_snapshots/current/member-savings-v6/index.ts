import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

function out(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

function envKey(jsonKey, legacyKey) {
  const raw = Deno.env.get(jsonKey);
  if (raw) {
    try {
      const parsed = JSON.parse(raw);
      if (parsed?.default) return parsed.default;
    } catch (_) {}
  }
  return Deno.env.get(legacyKey) ?? "";
}

function n(value) {
  const parsed = Number(value ?? 0);
  return Number.isFinite(parsed) ? parsed : 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "GET") return out({ error: "METHOD_NOT_ALLOWED" }, 405);

  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return out({ error: "AUTH_REQUIRED" }, 401);

  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const pub = envKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  const secret = envKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !pub || !secret) return out({ error: "SERVER_CONFIGURATION" }, 500);

  try {
    const caller = createClient(url, pub, { auth: { persistSession: false, autoRefreshToken: false } });
    const admin = createClient(url, secret, { auth: { persistSession: false, autoRefreshToken: false } });

    const { data: userData, error: userError } = await caller.auth.getUser(auth.slice(7));
    if (userError || !userData.user) return out({ error: "INVALID_SESSION" }, 401);
    const userId = userData.user.id;

    const { data: membership, error: membershipError } = await admin
      .from("memberships")
      .select("id,member_number,status,expires_at,membership_kind,primary_membership_id")
      .eq("user_id", userId)
      .eq("status", "active")
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle();
    if (membershipError) throw membershipError;
    if (!membership) return out({ error: "MEMBERSHIP_NOT_FOUND" }, 404);

    const { data: family, error: familyError } = await admin.rpc("service_family_wallet_snapshot", {
      p_actor_user_id: userId,
    });
    if (familyError) throw familyError;

    const actorIds = [];
    if (membership.membership_kind === "primary") {
      actorIds.push(membership.id);
      const { data: children, error: childrenError } = await admin
        .from("memberships")
        .select("id")
        .eq("primary_membership_id", membership.id)
        .eq("membership_kind", "family");
      if (childrenError) throw childrenError;
      for (const child of children ?? []) actorIds.push(String(child.id));
    } else {
      actorIds.push(membership.id);
    }

    const [partnerResult, storeResult, groceryResult] = await Promise.all([
      admin
        .from("transactions")
        .select("id,member_id,partner_id,gross_syp,discount_syp,net_syp,status,confirmed_at,partner:partners(name),branch:branches(name)")
        .in("member_id", actorIds)
        .order("confirmed_at", { ascending: false })
        .limit(500),
      admin
        .from("store_orders")
        .select("id,membership_id,order_number,status,payment_status,items_total_syp,delivery_total_syp,total_syp,savings_total_syp,created_at,paid_at,completed_at")
        .in("membership_id", actorIds)
        .eq("status", "completed")
        .gt("savings_total_syp", 0)
        .order("completed_at", { ascending: false })
        .limit(500),
      admin
        .from("grocery_orders")
        .select("id,membership_id,order_number,status,payment_method,items_subtotal_final_syp,items_subtotal_estimated_syp,savings_final_syp,savings_estimated_syp,delivery_fee_syp,final_total_syp,estimated_total_syp,created_at,delivered_at")
        .in("membership_id", actorIds)
        .eq("status", "delivered")
        .gt("savings_final_syp", 0)
        .order("delivered_at", { ascending: false })
        .limit(500),
    ]);

    if (partnerResult.error) throw partnerResult.error;
    if (storeResult.error) throw storeResult.error;
    if (groceryResult.error) throw groceryResult.error;

    const partnerRows = partnerResult.data ?? [];
    const storeOrders = storeResult.data ?? [];
    const groceryOrders = groceryResult.data ?? [];

    const completedOrderIds = storeOrders.map((order) => order.id);
    let sellerNames = new Map();
    if (completedOrderIds.length) {
      const { data: subs, error: subsError } = await admin
        .from("store_suborders")
        .select("order_id,seller_id")
        .in("order_id", completedOrderIds);
      if (subsError) throw subsError;
      const sellerIds = [...new Set((subs ?? []).map((sub) => sub.seller_id).filter(Boolean))];
      const sellerResult = sellerIds.length
        ? await admin.from("store_sellers").select("id,name").in("id", sellerIds)
        : { data: [], error: null };
      if (sellerResult.error) throw sellerResult.error;
      const sellerMap = new Map((sellerResult.data ?? []).map((seller) => [seller.id, String(seller.name ?? "")]));
      const grouped = new Map();
      for (const sub of subs ?? []) {
        const name = sellerMap.get(sub.seller_id) ?? "";
        if (!name) continue;
        const names = grouped.get(sub.order_id) ?? [];
        if (!names.includes(name)) names.push(name);
        grouped.set(sub.order_id, names);
      }
      sellerNames = new Map(
        [...grouped.entries()].map(([id, names]) => [
          id,
          names.length === 1 ? names[0] : names.length > 1 ? `${names[0]} +${names.length - 1}` : "متجر JOVX",
        ]),
      );
    }

    const partnerTransactions = partnerRows.map((row) => {
      const partnerName = Array.isArray(row.partner) ? row.partner[0]?.name ?? null : row.partner?.name ?? null;
      const branchName = Array.isArray(row.branch) ? row.branch[0]?.name ?? null : row.branch?.name ?? null;
      return {
        id: row.id,
        source: "partner",
        actor_membership_id: row.member_id,
        partner_id: row.partner_id,
        partner_name: partnerName ?? "شريك JOVX",
        merchant_name: partnerName ?? "شريك JOVX",
        branch_name: branchName ?? "",
        reference: "",
        gross_syp: n(row.gross_syp),
        discount_syp: n(row.discount_syp),
        net_syp: n(row.net_syp),
        status: String(row.status ?? ""),
        occurred_at: row.confirmed_at,
        confirmed_at: row.confirmed_at,
        reversed_at: null,
      };
    });

    const storeTransactions = storeOrders.map((order) => {
      const items = n(order.items_total_syp);
      const savings = n(order.savings_total_syp);
      const sellerName = sellerNames.get(order.id) ?? "متجر JOVX";
      return {
        id: order.id,
        source: "store",
        actor_membership_id: order.membership_id,
        partner_id: "",
        partner_name: sellerName,
        merchant_name: sellerName,
        branch_name: "",
        category: "متجر JOVX",
        reference: String(order.order_number ?? ""),
        order_number: String(order.order_number ?? ""),
        gross_syp: items + savings,
        discount_syp: savings,
        net_syp: items,
        delivery_syp: n(order.delivery_total_syp),
        paid_total_syp: n(order.total_syp),
        status: "confirmed",
        occurred_at: order.completed_at ?? order.paid_at ?? order.created_at,
        confirmed_at: order.completed_at ?? order.paid_at ?? order.created_at,
        reversed_at: null,
      };
    });

    const groceryTransactions = groceryOrders.map((order) => {
      const items = n(order.items_subtotal_final_syp ?? order.items_subtotal_estimated_syp);
      const savings = n(order.savings_final_syp ?? order.savings_estimated_syp);
      return {
        id: order.id,
        source: "store",
        actor_membership_id: order.membership_id,
        partner_id: "",
        partner_name: "دكان الحارة",
        merchant_name: "دكان الحارة",
        branch_name: "",
        category: "متجر JOVX",
        reference: String(order.order_number ?? ""),
        order_number: String(order.order_number ?? ""),
        gross_syp: items + savings,
        discount_syp: savings,
        net_syp: items,
        delivery_syp: n(order.delivery_fee_syp),
        paid_total_syp: n(order.final_total_syp ?? order.estimated_total_syp),
        status: "confirmed",
        occurred_at: order.delivered_at ?? order.created_at,
        confirmed_at: order.delivered_at ?? order.created_at,
        reversed_at: null,
      };
    });

    const confirmedPartners = partnerTransactions.filter((row) => row.status !== "reversed");
    const reversedPartners = partnerTransactions.filter((row) => row.status === "reversed");
    const storeLikeTransactions = [...storeTransactions, ...groceryTransactions];
    const allConfirmed = [...confirmedPartners, ...storeLikeTransactions];

    const now = new Date();
    const monthStart = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
    const monthRows = allConfirmed.filter((row) => row.occurred_at && new Date(row.occurred_at) >= monthStart);
    const history = [...partnerTransactions, ...storeLikeTransactions]
      .sort((a, b) => new Date(b.occurred_at ?? 0).getTime() - new Date(a.occurred_at ?? 0).getTime())
      .slice(0, 100);

    const walletSavings = n(family?.wallet?.savings_syp);
    const personalSavings = n(family?.current_member?.savings_syp);
    const isFamily = membership.membership_kind === "family";
    const storeSavings = storeLikeTransactions.reduce((sum, row) => sum + row.discount_syp, 0);

    return out({
      ok: true,
      member_number: membership.member_number,
      membership_status: membership.status,
      days_remaining: membership.expires_at
        ? Math.max(0, Math.ceil((new Date(membership.expires_at).getTime() - Date.now()) / 86400000))
        : 0,
      total_savings: isFamily ? personalSavings : walletSavings,
      family_total_savings: walletSavings,
      personal_savings: personalSavings,
      is_family: isFamily,
      is_primary: !isFamily,
      wallet_shared: isFamily || n(family?.wallet?.household_size) > 1,
      household_size: n(family?.wallet?.household_size),
      wallet_member_number: String(family?.wallet?.member_number ?? ""),
      summary: {
        confirmed_count: allConfirmed.length,
        reversed_count: reversedPartners.length,
        partner_confirmed_count: confirmedPartners.length,
        store_completed_count: storeLikeTransactions.length,
        gross_total_syp: allConfirmed.reduce((sum, row) => sum + row.gross_syp, 0),
        net_total_syp: allConfirmed.reduce((sum, row) => sum + row.net_syp, 0),
        partner_savings_syp: confirmedPartners.reduce((sum, row) => sum + row.discount_syp, 0),
        store_savings_syp: storeSavings,
        month_savings_syp: monthRows.reduce((sum, row) => sum + row.discount_syp, 0),
        month_transactions: monthRows.length,
      },
      rows: history,
    });
  } catch (error) {
    console.error("member-savings", error);
    return out({ error: "SAVINGS_LOAD_FAILED" }, 500);
  }
});
