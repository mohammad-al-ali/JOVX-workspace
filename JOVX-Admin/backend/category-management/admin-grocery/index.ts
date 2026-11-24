import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.111.0";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

function envKey(jsonKey: string, legacyKey: string) {
  const raw = Deno.env.get(jsonKey);
  if (raw) {
    try {
      const parsed = JSON.parse(raw);
      if (parsed?.default) return parsed.default;
    } catch (_) {}
  }
  return Deno.env.get(legacyKey) ?? "";
}

function out(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json", "Cache-Control": "private, no-store, max-age=0" },
  });
}

function text(v: unknown) { return String(v ?? "").trim(); }
function num(v: unknown, fallback = 0) {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
}
function int(v: unknown, fallback = 0) { return Math.round(num(v, fallback)); }
function uuidOrNull(v: unknown) { const s = text(v); return s || null; }
function decodeJpegDataUri(v: unknown) {
  const raw = text(v);
  const match = raw.match(/^data:image\/jpeg;base64,([A-Za-z0-9+/=]+)$/);
  if (!match) return null;
  try {
    const binary = atob(match[1]);
    if (!binary.length || binary.length > 2 * 1024 * 1024) return null;
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index++) bytes[index] = binary.charCodeAt(index);
    if (bytes.length < 4 || bytes[0] !== 0xFF || bytes[1] !== 0xD8 || bytes[bytes.length - 2] !== 0xFF || bytes[bytes.length - 1] !== 0xD9) return null;
    return bytes;
  } catch (_) {
    return null;
  }
}
function isAllowedRole(role: string) { return ["super_admin", "admin"].includes(role); }

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (!["GET", "POST"].includes(req.method)) return out({ error: "METHOD_NOT_ALLOWED" }, 405);

  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return out({ error: "AUTH_REQUIRED" }, 401);

  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const secret = envKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  const publishable = envKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  if (!url || !secret || !publishable) return out({ error: "SERVER_CONFIGURATION" }, 500);

  const caller = createClient(url, publishable, { auth: { persistSession: false, autoRefreshToken: false } });
  const admin = createClient(url, secret, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: userData, error: userError } = await caller.auth.getUser(auth.slice(7));
  if (userError || !userData.user) return out({ error: "INVALID_SESSION" }, 401);

  const userId = userData.user.id;
  const { data: staff } = await admin.from("jovx_staff").select("role,active").eq("user_id", userId).maybeSingle();
  if (!staff?.active || !isAllowedRole(String(staff.role))) return out({ error: "ADMIN_ROLE_FORBIDDEN" }, 403);

  const audit = async (action: string, entityType: string, entityId: unknown, payload: unknown = {}) => {
    const { error } = await admin.from("audit_log").insert({ actor_user_id: userId, action, entity_type: entityType, entity_id: String(entityId ?? ""), payload });
    if (error) console.error("AUDIT_WRITE_FAILED", { action, entityType, entityId: String(entityId ?? ""), detail: error.message });
  };

  const { data: store, error: storeError } = await admin.from("grocery_stores").select("*").eq("code", "dukan_al_hara").maybeSingle();
  if (storeError || !store) return out({ error: "GROCERY_STORE_NOT_FOUND" }, 500);
  const storeId = store.id;

  const launchReadiness = async (overrides: { active?: boolean; city?: string } = {}) => {
    const active = overrides.active ?? Boolean(store.active);
    const metadata = store.metadata && typeof store.metadata === "object" && !Array.isArray(store.metadata) ? store.metadata : {};
    const pickup = metadata.pickup_address && typeof metadata.pickup_address === "object" && !Array.isArray(metadata.pickup_address) ? metadata.pickup_address : {};
    const pickupReady = Boolean(
      text(pickup.phone) && text(pickup.city) && text(pickup.area) && text(pickup.street) &&
      Number.isFinite(Number(pickup.latitude)) && Number.isFinite(Number(pickup.longitude))
    );
    const readinessCity = text(overrides.city) || text(pickup.city) || text(store.city);
    const [activeProductsResult, zonesResult] = await Promise.all([
      admin.from("grocery_products").select("id").eq("store_id", storeId).eq("status", "active"),
      readinessCity
        ? admin.from("delivery_zones").select("id", { count: "exact", head: true }).eq("active", true).eq("provider_type", "jovx_delivery").is("seller_id", null).ilike("city", readinessCity)
        : admin.from("delivery_zones").select("id", { count: "exact", head: true }).eq("id", "00000000-0000-0000-0000-000000000000"),
    ]);
    if (activeProductsResult.error || zonesResult.error) throw activeProductsResult.error ?? zonesResult.error;
    const activeIds = (activeProductsResult.data ?? []).map((row: any) => String(row.id));
    let stockIds = new Set<string>();
    let priceIds = new Set<string>();
    if (activeIds.length) {
      const [stockResult, priceResult] = await Promise.all([
        admin.from("grocery_inventory_stock").select("product_id,available_quantity").in("product_id", activeIds).gt("available_quantity", 0),
        admin.from("grocery_product_prices").select("product_id,list_price_syp").in("product_id", activeIds).eq("active", true).is("effective_to", null).lte("effective_from", new Date().toISOString()),
      ]);
      if (stockResult.error || priceResult.error) throw stockResult.error ?? priceResult.error;
      stockIds = new Set((stockResult.data ?? []).map((row: any) => String(row.product_id)));
      priceIds = new Set((priceResult.data ?? []).filter((row: any) => Number(row.list_price_syp ?? 0) > 0).map((row: any) => String(row.product_id)));
    }
    const orderableProducts = activeIds.filter((id: string) => stockIds.has(id) && priceIds.has(id)).length;
    const blockers: string[] = [];
    if (!active) blockers.push("STORE_INACTIVE");
    if (!pickupReady) blockers.push("PICKUP_ADDRESS_MISSING");
    if (!activeIds.length) blockers.push("NO_ACTIVE_PRODUCTS");
    if (activeIds.length && !orderableProducts) blockers.push("NO_ORDERABLE_PRODUCTS");
    if (!(zonesResult.count ?? 0)) blockers.push("NO_DELIVERY_ZONES_FOR_STORE_CITY");
    return {
      launch_ready: blockers.length === 0,
      pickup_ready: pickupReady,
      active_products: activeIds.length,
      orderable_products: orderableProducts,
      delivery_zones: zonesResult.count ?? 0,
      delivery_city: readinessCity,
      blockers,
    };
  };

  try {
    if (req.method === "GET") {
      const u = new URL(req.url);
      const section = u.searchParams.get("section") || "overview";
      const q = text(u.searchParams.get("q"));

      if (section === "overview") {
        const [products, stock, suppliers, lots, waste] = await Promise.all([
          admin.from("grocery_products").select("id,status", { count: "exact" }).eq("store_id", storeId),
          admin.from("grocery_inventory_snapshot").select("product_id,on_hand_quantity,reserved_quantity,available_quantity,needs_reorder").eq("store_id", storeId),
          admin.from("grocery_suppliers").select("id", { count: "exact", head: true }).eq("store_id", storeId).eq("active", true),
          admin.from("grocery_inventory_lots").select("id,expiry_date,on_hand_quantity").eq("store_id", storeId).gt("on_hand_quantity", 0),
          admin.from("grocery_waste_records").select("quantity,cost_value_syp,created_at").eq("store_id", storeId).gte("created_at", new Date(Date.now() - 30*86400000).toISOString()),
        ]);
        const overviewError = products.error ?? stock.error ?? suppliers.error ?? lots.error ?? waste.error;
        if (overviewError) return out({ error: "GROCERY_OVERVIEW_QUERY_FAILED", detail: overviewError.message }, 500);
        const rows = stock.data ?? [];
        const lotRows = lots.data ?? [];
        const now = Date.now();
        const expiringSoon = lotRows.filter((x: any) => x.expiry_date && new Date(x.expiry_date).getTime() >= now && new Date(x.expiry_date).getTime() <= now + 3*86400000).length;
        const expiredOpen = lotRows.filter((x: any) => x.expiry_date && new Date(x.expiry_date).getTime() < now).length;
        return out({
          ok: true,
          store,
          readiness: await launchReadiness(),
          stats: {
            products_total: products.count ?? 0,
            products_active: (products.data ?? []).filter((x: any) => x.status === "active").length,
            suppliers_active: suppliers.count ?? 0,
            stock_on_hand: rows.reduce((a: number, x: any) => a + Number(x.on_hand_quantity ?? 0), 0),
            stock_reserved: rows.reduce((a: number, x: any) => a + Number(x.reserved_quantity ?? 0), 0),
            reorder_count: rows.filter((x: any) => x.needs_reorder).length,
            expiring_3d_count: expiringSoon,
            expired_open_count: expiredOpen,
            waste_30d_syp: (waste.data ?? []).reduce((a: number, x: any) => a + Number(x.cost_value_syp ?? 0), 0),
          },
        });
      }

      if (section === "products") {
        // Admin must include drafts and unpriced products so setup can be completed.
        let query = admin.from("grocery_products").select("*").eq("store_id", storeId).is("metadata->>removed_at", null).order("sort_order", { ascending: true }).order("name_ar", { ascending: true }).limit(250);
        if (q) query = query.ilike("name_ar", `%${q}%`);
        const [productsResult, categoriesResult] = await Promise.all([
          query,
          admin.from("grocery_categories").select("id,code,name_ar,sort_order,active").eq("store_id", storeId).order("sort_order", { ascending: true }),
        ]);
        const productsError = productsResult.error ?? categoriesResult.error;
        if (productsError) return out({ error: "GROCERY_PRODUCTS_QUERY_FAILED", detail: productsError.message }, 500);
        const products = productsResult.data ?? [];
        const categories = categoriesResult.data ?? [];
        const ids = products.map((x: any) => x.id);
        let prices: any[] = [];
        let costs: any[] = [];
        if (ids.length) {
          const now = new Date().toISOString();
          const [priceResult, costResult] = await Promise.all([
            admin.from("grocery_product_prices").select("product_id,list_price_syp,member_price_syp,effective_from")
              .in("product_id", ids).eq("active", true).lte("effective_from", now)
              .or(`effective_to.is.null,effective_to.gt.${now}`).order("effective_from", { ascending: false }),
            admin.from("grocery_product_costs").select("product_id,cost_price_syp,effective_from")
              .in("product_id", ids).eq("active", true).is("effective_to", null)
              .order("effective_from", { ascending: false }),
          ]);
          const error = priceResult.error ?? costResult.error;
          if (error) return out({ error: "GROCERY_PRODUCTS_QUERY_FAILED", detail: error.message }, 500);
          prices = priceResult.data ?? [];
          costs = costResult.data ?? [];
        }
        const latestByProduct = (rows: any[]) => {
          const result = new Map<string, any>();
          for (const row of rows) if (!result.has(row.product_id)) result.set(row.product_id, row);
          return result;
        };
        const priceMap = latestByProduct(prices);
        const costMap = latestByProduct(costs);
        const categoryMap = new Map<string, any>(categories.map((x: any) => [x.id, x]));
        return out({ ok: true, categories, rows: products.map((x: any) => ({
          ...x,
          category_code: categoryMap.get(x.category_id)?.code ?? null,
          category_name_ar: categoryMap.get(x.category_id)?.name_ar ?? null,
          list_price_syp: priceMap.get(x.id)?.list_price_syp ?? null,
          member_price_syp: priceMap.get(x.id)?.member_price_syp ?? null,
          price_effective_from: priceMap.get(x.id)?.effective_from ?? null,
          current_cost_syp: costMap.get(x.id)?.cost_price_syp ?? null,
        })) });
      }

      if (section === "weekly_register") {
        const week = text(u.searchParams.get("week_start"));
        const offset = Number(u.searchParams.get("offset") ?? 0);
        if ((week && !/^\d{4}-\d{2}-\d{2}$/.test(week)) || !Number.isInteger(offset) || offset < 0)
          return out({ error: "REGISTER_FIELDS_INVALID" }, 400);
        const { data, error } = await admin.rpc("grocery_weekly_register_v1", {
          p_store_id: storeId, p_actor_user_id: userId, p_week_start: week || null,
          p_kind: text(u.searchParams.get("kind")) || "all", p_offset: offset,
        });
        if (error) return out({ error: "GROCERY_REGISTER_FAILED", detail: error.message }, 400);
        return out(data);
      }

      if (section === "inventory") {
        const [inventoryResult, lotsResult, movementsResult] = await Promise.all([
          admin.from("grocery_inventory_snapshot").select("*").eq("store_id", storeId).order("needs_reorder", { ascending: false }).order("name_ar", { ascending: true }),
          admin.from("grocery_inventory_lots").select("id,product_id,batch_code,on_hand_quantity,reserved_quantity,available_quantity,unit_cost_syp,expiry_date,received_at").eq("store_id", storeId).gt("on_hand_quantity", 0).order("expiry_date", { ascending: true, nullsFirst: false }).limit(150),
          admin.from("grocery_inventory_movements").select("id,product_id,movement_type,quantity,on_hand_before,on_hand_after,reserved_before,reserved_after,reference_type,reason,created_at").eq("store_id", storeId).order("created_at", { ascending: false }).limit(80),
        ]);
        const inventoryError = inventoryResult.error ?? lotsResult.error ?? movementsResult.error;
        if (inventoryError) return out({ error: "GROCERY_INVENTORY_QUERY_FAILED", detail: inventoryError.message }, 500);
        return out({ ok: true, rows: inventoryResult.data ?? [], lots: lotsResult.data ?? [], movements: movementsResult.data ?? [] });
      }

      if (section === "suppliers") {
        const { data, error } = await admin.from("grocery_suppliers").select("*").eq("store_id", storeId).order("active", { ascending: false }).order("name", { ascending: true });
        if (error) return out({ error: "GROCERY_SUPPLIERS_QUERY_FAILED", detail: error.message }, 500);
        return out({ ok: true, rows: data ?? [] });
      }

      if (section === "purchases") {
        const [ordersResult, itemsResult, suppliersResult, purchaseProductsResult] = await Promise.all([
          admin.from("grocery_purchase_orders").select("*").eq("store_id", storeId).order("created_at", { ascending: false }).limit(100),
          admin.from("grocery_purchase_order_items").select("*").eq("store_id", storeId).order("created_at", { ascending: true }),
          admin.from("grocery_suppliers").select("id,name").eq("store_id", storeId),
          admin.from("grocery_products").select("id,name_ar,sku,unit_code").eq("store_id", storeId),
        ]);
        const purchasesError = ordersResult.error ?? itemsResult.error ?? suppliersResult.error ?? purchaseProductsResult.error;
        if (purchasesError) return out({ error: "GROCERY_PURCHASES_QUERY_FAILED", detail: purchasesError.message }, 500);
        const orders = ordersResult.data ?? [];
        const items = itemsResult.data ?? [];
        const suppliers = suppliersResult.data ?? [];
        const products = purchaseProductsResult.data ?? [];
        const sm = new Map(suppliers.map((x: any) => [x.id, x.name]));
        const pm = new Map(products.map((x: any) => [x.id, x]));
        return out({ ok: true, rows: orders.map((o: any) => ({ ...o, supplier_name: sm.get(o.supplier_id) ?? null, items: items.filter((i: any) => i.purchase_order_id === o.id).map((i: any) => ({ ...i, product: pm.get(i.product_id) ?? null })) })) });
      }

      if (section === "waste") {
        const [wasteResult, wasteProductsResult] = await Promise.all([
          admin.from("grocery_waste_records").select("*").eq("store_id", storeId).order("created_at", { ascending: false }).limit(150),
          admin.from("grocery_products").select("id,name_ar,sku,unit_code").eq("store_id", storeId),
        ]);
        const wasteError = wasteResult.error ?? wasteProductsResult.error;
        if (wasteError) return out({ error: "GROCERY_WASTE_QUERY_FAILED", detail: wasteError.message }, 500);
        const waste = wasteResult.data ?? [];
        const products = wasteProductsResult.data ?? [];
        const pm = new Map(products.map((x: any) => [x.id, x]));
        return out({ ok: true, rows: waste.map((w: any) => ({ ...w, product: pm.get(w.product_id) ?? null })) });
      }

      return out({ error: "UNKNOWN_SECTION" }, 400);
    }

    let body: any = {};
    try { body = await req.json(); } catch (_) { return out({ error: "INVALID_REQUEST" }, 400); }
    const action = text(body.action);

    if (action === "set_store_state") {
      const patch: any = { updated_at: new Date().toISOString() };
      if (body.active !== undefined) patch.active = Boolean(body.active);
      if (body.active === false) patch.accepts_orders = false;
      if (body.accepts_orders !== undefined) patch.accepts_orders = Boolean(body.accepts_orders);
      if (body.city !== undefined) patch.city = text(body.city);
      if (body.area !== undefined) patch.area = text(body.area);
      if (patch.accepts_orders === true) {
        const readiness = await launchReadiness({ active: patch.active === undefined ? undefined : Boolean(patch.active), city: patch.city });
        if (!readiness.launch_ready) return out({ error: "GROCERY_LAUNCH_NOT_READY", readiness }, 409);
      }
      const { data, error } = await admin.from("grocery_stores").update(patch).eq("id", storeId).select("*").single();
      if (error) return out({ error: "GROCERY_STORE_UPDATE_FAILED", detail: error.message }, 400);
      await audit("grocery.store.updated", "grocery_store", storeId, patch);
      return out({ ok: true, store: data });
    }

    if (action === "set_pickup_address") {
      const pickupName = text(body.name) || text(store.name_ar) || "دكان الحارة";
      const phone = text(body.phone);
      const city = text(body.city);
      const area = text(body.area);
      const street = text(body.street);
      const latitude = Number(body.latitude);
      const longitude = Number(body.longitude);
      if (!phone || !city || !area || !street || !Number.isFinite(latitude) || !Number.isFinite(longitude) || latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
        return out({ error: "GROCERY_PICKUP_ADDRESS_INVALID" }, 400);
      }
      const oldMetadata = store.metadata && typeof store.metadata === "object" && !Array.isArray(store.metadata) ? store.metadata : {};
      const pickupAddress = {
        name: pickupName.slice(0, 120),
        phone: phone.slice(0, 40),
        city: city.slice(0, 80),
        area: area.slice(0, 120),
        street: street.slice(0, 240),
        latitude,
        longitude,
      };
      const metadata = { ...oldMetadata, pickup_address: pickupAddress };
      const { data, error } = await admin.from("grocery_stores").update({
        city,
        area,
        metadata,
        updated_at: new Date().toISOString(),
      }).eq("id", storeId).select("*").single();
      if (error) return out({ error: "GROCERY_PICKUP_ADDRESS_SAVE_FAILED", detail: error.message }, 400);
      await audit("grocery.pickup.updated", "grocery_store", storeId, pickupAddress);
      return out({ ok: true, store: data });
    }

    if (action === "delete_category") {
      const categoryId = text(body.category_id);
      if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(categoryId)) {
        return out({ error: "CATEGORY_ID_INVALID" }, 400);
      }
      const categoryResult = await admin.from("grocery_categories")
        .select("id,name_ar").eq("id", categoryId).eq("store_id", storeId).maybeSingle();
      if (categoryResult.error) return out({ error: "CATEGORY_READ_FAILED" }, 500);
      if (!categoryResult.data) return out({ error: "CATEGORY_NOT_FOUND" }, 404);
      // Include all product states. The database FK also protects concurrent inserts.
      const products = await admin.from("grocery_products")
        .select("id", { count: "exact", head: true }).eq("store_id", storeId).eq("category_id", categoryId);
      if (products.error) return out({ error: "CATEGORY_READ_FAILED" }, 500);
      if ((products.count ?? 0) > 0) return out({ error: "CATEGORY_NOT_EMPTY" }, 409);
      const result = await admin.from("grocery_categories").delete()
        .eq("id", categoryId).eq("store_id", storeId).select("id").maybeSingle();
      if (result.error) return out({ error: result.error.code === "23503" ? "CATEGORY_NOT_EMPTY" : "CATEGORY_DELETE_FAILED" }, result.error.code === "23503" ? 409 : 500);
      if (!result.data) return out({ error: "CATEGORY_NOT_FOUND" }, 404);
      await audit("grocery.category.deleted", "grocery_category", categoryId, { name_ar: categoryResult.data.name_ar });
      return out({ ok: true, category_id: categoryId });
    }

    if (action === "create_category") {
      const name = typeof body.name_ar === "string" ? body.name_ar.trim() : "";
      const code = typeof body.code === "string" ? body.code.trim() : "";
      if (!name || name.length > 120 || !/^category_[0-9]{1,24}$/.test(code)) {
        return out({ error: "INVALID_CATEGORY" }, 400);
      }
      // The authenticated server selects the store; never accept body.store_id.
      // A stable client code makes retries safe after an uncertain response.
      const { error: insertError } = await admin.from("grocery_categories").upsert({
        store_id: storeId, code, name_ar: name, active: true, sort_order: 0,
      }, { onConflict: "store_id,code", ignoreDuplicates: true });
      if (insertError) return out({ error: "CATEGORY_SAVE_FAILED" }, 400);
      const { data: category, error: readError } = await admin.from("grocery_categories")
        .select("id,code,name_ar,sort_order,active").eq("store_id", storeId).eq("code", code).single();
      if (readError || !category) return out({ error: "CATEGORY_READ_FAILED" }, 500);
      if (category.name_ar !== name) return out({ error: "CATEGORY_CODE_CONFLICT" }, 409);
      await audit("grocery.category.create_requested", "grocery_category", category.id, { code });
      return out({ ok: true, category });
    }

    if (action === "remove_product") {
      const productId = text(body.product_id);
      if (!productId) return out({ error: "GROCERY_PRODUCT_REQUIRED" }, 400);
      const { data, error } = await admin.rpc("grocery_remove_product_v1", {
        p_store_id: storeId, p_product_id: productId, p_actor_user_id: userId,
      });
      if (error) {
        const code = ["PRODUCT_HAS_STOCK", "PRODUCT_HAS_OPEN_ORDERS", "ADMIN_ROLE_FORBIDDEN"].find(x => error.message.includes(x));
        return out({ error: code ?? "GROCERY_PRODUCT_REMOVE_FAILED" }, code === "ADMIN_ROLE_FORBIDDEN" ? 403 : 409);
      }
      return out(data);
    }

    if (action === "save_product") {
      const id = uuidOrNull(body.product_id);
      if (id) {
        const check = await admin.from("grocery_products").select("metadata").eq("id", id).eq("store_id", storeId).maybeSingle();
        if (check.error) throw check.error;
        if (check.data?.metadata?.removed_at) return out({ error: "PRODUCT_REMOVED" }, 409);
      }
      const name = text(body.name_ar);
      const categoryId = text(body.category_id);
      const sku = text(body.sku);
      const saleType = text(body.sale_type || "piece");
      const rawUnitCode = text(body.unit_code || (saleType === "weight" ? "kg" : "piece"));
      const unitCode = rawUnitCode === "gram" ? "g" : rawUnitCode;
      const rawStatus = text(body.status || "draft");
      const productStatus = rawStatus === "inactive" ? "paused" : rawStatus;
      if (!name || !categoryId || !sku) return out({ error: "GROCERY_PRODUCT_FIELDS_REQUIRED" }, 400);
      if (!["piece", "weight", "pack"].includes(saleType)) return out({ error: "GROCERY_SALE_TYPE_INVALID" }, 400);
      if (!["piece", "kg", "g", "pack", "bottle", "box", "liter", "ml", "tray", "bundle"].includes(unitCode) || (saleType === "weight" && !["kg", "g"].includes(unitCode))) return out({ error: "GROCERY_UNIT_INVALID" }, 400);
      if (!["draft", "active", "paused", "archived"].includes(productStatus)) return out({ error: "GROCERY_PRODUCT_STATUS_INVALID" }, 400);
      const categoryCheck = await admin.from("grocery_categories").select("id").eq("id", categoryId).eq("store_id", storeId).maybeSingle();
      if (!categoryCheck.data) return out({ error: "GROCERY_CATEGORY_INVALID" }, 400);
      if (productStatus === "active") {
        if (!id) return out({ error: "GROCERY_ACTIVE_PRODUCT_PRICE_REQUIRED" }, 409);
        const priceCheck = await admin.from("grocery_product_prices").select("id,list_price_syp").eq("product_id", id).eq("active", true).is("effective_to", null).lte("effective_from", new Date().toISOString()).gt("list_price_syp", 0).limit(1).maybeSingle();
        if (priceCheck.error || !priceCheck.data) return out({ error: "GROCERY_ACTIVE_PRODUCT_PRICE_REQUIRED" }, 409);
      }
      const patch: any = {
        store_id: storeId,
        category_id: categoryId,
        sku,
        name_ar: name,
        sale_type: saleType,
        unit_code: unitCode,
        status: productStatus,
        updated_at: new Date().toISOString(),
      };
      // For edits, preserve fields the dialog did not touch (especially image_url,
      // barcode, featured, min stock and sort order). New rows rely on DB defaults.
      if (body.barcode !== undefined) patch.barcode = uuidOrNull(body.barcode);
      if (body.description_ar !== undefined) patch.description_ar = uuidOrNull(body.description_ar);
      if (body.quantity_step !== undefined) patch.quantity_step = Math.max(0.001, num(body.quantity_step, saleType === "weight" ? 0.5 : 1));
      if (body.weight_tolerance_percent !== undefined) patch.weight_tolerance_percent = Math.min(50, Math.max(0, num(body.weight_tolerance_percent, 10)));
      if (body.track_inventory !== undefined) patch.track_inventory = Boolean(body.track_inventory);
      if (body.track_expiry !== undefined) patch.track_expiry = Boolean(body.track_expiry);
      if (body.perishable !== undefined) patch.perishable = Boolean(body.perishable);
      if (body.allow_substitution !== undefined) patch.allow_substitution = Boolean(body.allow_substitution);
      if (body.min_stock !== undefined) patch.min_stock = Math.max(0, num(body.min_stock, 0));
      if (body.reorder_level !== undefined) patch.reorder_level = Math.max(0, num(body.reorder_level, 0));
      if (body.featured !== undefined) patch.featured = Boolean(body.featured);
      if (body.sort_order !== undefined) patch.sort_order = int(body.sort_order, 0);
      if (body.image_url !== undefined) patch.image_url = uuidOrNull(body.image_url);
      let result;
      if (id) result = await admin.from("grocery_products").update(patch).eq("id", id).eq("store_id", storeId).is("metadata->>removed_at", null).select("*").maybeSingle();
      else result = await admin.from("grocery_products").insert(patch).select("*").single();
      if (result.error || !result.data) return out({ error: "GROCERY_PRODUCT_SAVE_FAILED", detail: result.error?.message }, 400);
      await audit(id ? "grocery.product.updated" : "grocery.product.created", "grocery_product", result.data.id, { sku, name_ar: name });
      return out({ ok: true, product: result.data }, id ? 200 : 201);
    }


    if (action === "upload_product_image") {
      const productId = text(body.product_id);
      const bytes = decodeJpegDataUri(body.image_base64);
      if (!productId || !bytes) return out({ error: "GROCERY_IMAGE_INVALID" }, 400);
      const productResult = await admin.from("grocery_products").select("id,image_url,metadata").eq("id", productId).eq("store_id", storeId).maybeSingle();
      if (productResult.error || !productResult.data) return out({ error: "GROCERY_PRODUCT_NOT_FOUND" }, 404);
      const product = productResult.data;
      const oldMetadata = product.metadata && typeof product.metadata === "object" && !Array.isArray(product.metadata) ? product.metadata : {};
      const oldPath = text(oldMetadata.image_storage_path);
      const prefix = `grocery/dukan_al_hara/${productId}/`;
      const objectPath = `${prefix}${Date.now()}-${crypto.randomUUID()}.jpg`;
      const upload = await admin.storage.from("store-products").upload(objectPath, bytes, {
        contentType: "image/jpeg",
        cacheControl: "31536000",
        upsert: false,
      });
      if (upload.error) return out({ error: "GROCERY_IMAGE_UPLOAD_FAILED", detail: upload.error.message }, 400);
      const publicUrl = admin.storage.from("store-products").getPublicUrl(objectPath).data.publicUrl;
      const metadata = {
        ...oldMetadata,
        image_storage_bucket: "store-products",
        image_storage_path: objectPath,
        image_updated_at: new Date().toISOString(),
      };
      const update = await admin.from("grocery_products").update({ image_url: publicUrl, metadata, updated_at: new Date().toISOString() }).eq("id", productId).eq("store_id", storeId).select("id,image_url").maybeSingle();
      if (update.error || !update.data) {
        await admin.storage.from("store-products").remove([objectPath]);
        return out({ error: "GROCERY_IMAGE_SAVE_FAILED", detail: update.error?.message }, 400);
      }
      if (oldPath.startsWith(prefix) && oldPath !== objectPath) {
        await admin.storage.from("store-products").remove([oldPath]);
      }
      await audit("grocery.product.image.updated", "grocery_product", productId, { path: objectPath });
      return out({ ok: true, product: update.data });
    }

    if (action === "delete_product_image") {
      const productId = text(body.product_id);
      if (!productId) return out({ error: "GROCERY_PRODUCT_REQUIRED" }, 400);
      const productResult = await admin.from("grocery_products").select("id,metadata").eq("id", productId).eq("store_id", storeId).maybeSingle();
      if (productResult.error || !productResult.data) return out({ error: "GROCERY_PRODUCT_NOT_FOUND" }, 404);
      const oldMetadata = productResult.data.metadata && typeof productResult.data.metadata === "object" && !Array.isArray(productResult.data.metadata) ? productResult.data.metadata : {};
      const oldPath = text(oldMetadata.image_storage_path);
      const prefix = `grocery/dukan_al_hara/${productId}/`;
      const metadata = { ...oldMetadata };
      delete metadata.image_storage_bucket;
      delete metadata.image_storage_path;
      metadata.image_updated_at = new Date().toISOString();
      const update = await admin.from("grocery_products").update({ image_url: null, metadata, updated_at: new Date().toISOString() }).eq("id", productId).eq("store_id", storeId).select("id,image_url").maybeSingle();
      if (update.error || !update.data) return out({ error: "GROCERY_IMAGE_DELETE_FAILED", detail: update.error?.message }, 400);
      if (oldPath.startsWith(prefix)) await admin.storage.from("store-products").remove([oldPath]);
      await audit("grocery.product.image.deleted", "grocery_product", productId, {});
      return out({ ok: true, product: update.data });
    }

    if (action === "set_price") {
      const productId = text(body.product_id);
      const listPrice = int(body.list_price_syp, -1);
      const memberPrice = body.member_price_syp === null || body.member_price_syp === "" ? null : int(body.member_price_syp, -1);
      const costPrice = body.cost_price_syp === undefined || body.cost_price_syp === null || body.cost_price_syp === "" ? null : int(body.cost_price_syp, -1);
      if (!productId || listPrice <= 0 || (memberPrice !== null && (memberPrice < 0 || memberPrice > listPrice)) || (costPrice !== null && costPrice < 0)) return out({ error: "GROCERY_PRICE_INVALID" }, 400);
      const productCheck = await admin.from("grocery_products").select("id").eq("id", productId).eq("store_id", storeId).maybeSingle();
      if (productCheck.error || !productCheck.data) return out({ error: "GROCERY_PRODUCT_NOT_FOUND" }, 404);
      const { data, error } = await admin.rpc("grocery_set_product_pricing_v2", {
        p_store_id: storeId, p_product_id: productId, p_list_price_syp: listPrice, p_member_price_syp: memberPrice,
        p_cost_price_syp: costPrice, p_effective_from: new Date().toISOString(), p_actor_user_id: userId,
      });
      if (error) return out({ error: "GROCERY_PRICE_SAVE_FAILED", detail: error.message }, 400);
      await audit("grocery.price.updated", "grocery_product", productId, { list_price_syp: listPrice, member_price_syp: memberPrice, cost_price_syp: costPrice });
      return out({ ok: true, result: data });
    }

    if (action === "save_supplier") {
      const id = uuidOrNull(body.supplier_id);
      const name = text(body.name);
      if (!name) return out({ error: "GROCERY_SUPPLIER_NAME_REQUIRED" }, 400);
      const patch: any = { store_id: storeId, code: uuidOrNull(body.code), name, phone: uuidOrNull(body.phone), contact_name: uuidOrNull(body.contact_name), category_hint: uuidOrNull(body.category_hint), payment_terms: uuidOrNull(body.payment_terms), active: body.active === undefined ? true : Boolean(body.active), updated_at: new Date().toISOString() };
      const result = id ? await admin.from("grocery_suppliers").update(patch).eq("id", id).eq("store_id", storeId).select("*").maybeSingle() : await admin.from("grocery_suppliers").insert(patch).select("*").single();
      if (result.error || !result.data) return out({ error: "GROCERY_SUPPLIER_SAVE_FAILED", detail: result.error?.message }, 400);
      await audit(id ? "grocery.supplier.updated" : "grocery.supplier.created", "grocery_supplier", result.data.id, { name });
      return out({ ok: true, supplier: result.data }, id ? 200 : 201);
    }

    if (action === "create_purchase_order") {
      const supplierId = text(body.supplier_id);
      const rawItems = Array.isArray(body.items) ? body.items : [];
      if (!supplierId || rawItems.length === 0) return out({ error: "GROCERY_PURCHASE_FIELDS_REQUIRED" }, 400);
      const poNumber = text(body.po_number) || `PO-${Date.now().toString().slice(-8)}`;
      const { data, error } = await admin.rpc("grocery_create_purchase_order_v2", {
        p_store_id: storeId, p_supplier_id: supplierId, p_po_number: poNumber, p_expected_at: uuidOrNull(body.expected_at),
        p_notes: uuidOrNull(body.notes), p_items: rawItems, p_actor_user_id: userId,
      });
      if (error) return out({ error: "GROCERY_PURCHASE_CREATE_FAILED", detail: error.message }, 400);
      await audit("grocery.purchase.created", "grocery_purchase_order", data?.purchase_order_id ?? "", { po_number: poNumber, supplier_id: supplierId, item_count: data?.item_count ?? rawItems.length });
      return out({ ok: true, result: data }, 201);
    }

    if (action === "delete_receipt") {
      const lotId = text(body.lot_id);
      if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(lotId)) return out({ error: "RECEIPT_NOT_FOUND" }, 400);
      const { data, error } = await admin.rpc("grocery_delete_receipt_v1", {
        p_store_id: storeId, p_lot_id: lotId, p_actor_user_id: userId,
      });
      if (error) {
        const known = ["RECEIPT_NOT_FOUND", "RECEIPT_RESERVED", "RECEIPT_ALREADY_USED", "RECEIPT_LINK_INVALID", "ADMIN_ROLE_FORBIDDEN"];
        return out({ error: known.find(code => error.message.includes(code)) ?? "RECEIPT_DELETE_FAILED" }, 400);
      }
      return out({ ok: true, result: data });
    }

    if (action === "adjust_lot") {
      const expected = Number(body.expected_quantity), quantity = Number(body.quantity);
      const kind = text(body.kind);
      if (body.expected_quantity == null || body.quantity == null || !Number.isFinite(expected) ||
          !Number.isFinite(quantity) || expected < 0 || quantity < 0 ||
          !["correction","supplier_return","waste","damaged","expired"].includes(kind)) {
        return out({ error: "CORRECTION_FIELDS_INVALID" }, 400);
      }
      const result = await admin.rpc("grocery_adjust_lot_v1", {
        p_store_id: storeId, p_lot_id: uuidOrNull(body.lot_id),
        p_expected_quantity: expected, p_quantity: quantity, p_kind: kind,
        p_note: text(body.note), p_actor_user_id: userId,
      });
      if (result.error) {
        const known = ["STOCK_CHANGED_REFRESH","QUANTITY_BELOW_RESERVED","LOT_NOT_FOUND","CORRECTION_FIELDS_INVALID","ADMIN_ROLE_FORBIDDEN"];
        return out({error: known.find(code => result.error.message.includes(code)) ?? "GROCERY_CORRECTION_FAILED"}, 400);
      }
      return out({ok: true, result: result.data});
    }

    if (action === "correct_lot" || action === "cancel_purchase") {
      const reason = text(body.reason);
      if (reason.length < 3) return out({ error: "CORRECTION_REASON_REQUIRED" }, 400);
      let result;
      if (action === "correct_lot") {
        const expected = Number(body.expected_quantity);
        const target = Number(body.new_quantity);
        if (body.expected_quantity == null || body.new_quantity == null || !Number.isFinite(expected) || !Number.isFinite(target) || expected < 0 || target < 0) {
          return out({ error: "CORRECTION_FIELDS_INVALID" }, 400);
        }
        result = await admin.rpc("grocery_correct_lot_v1", {
          p_store_id: storeId, p_lot_id: uuidOrNull(body.lot_id),
          p_expected_quantity: expected, p_new_quantity: target,
          p_reason: reason, p_actor_user_id: userId,
        });
      } else {
        result = await admin.rpc("grocery_cancel_purchase_v1", {
          p_store_id: storeId, p_order_id: uuidOrNull(body.order_id),
          p_reason: reason, p_actor_user_id: userId,
        });
      }
      if (result.error) {
        const known = ["STOCK_CHANGED_REFRESH", "QUANTITY_BELOW_RESERVED", "PURCHASE_ALREADY_RECEIVED", "LOT_NOT_FOUND", "PURCHASE_NOT_FOUND", "CORRECTION_FIELDS_INVALID"];
        const code = known.find((item) => result.error.message.includes(item));
        return out({ error: code ?? "GROCERY_CORRECTION_FAILED" }, 400);
      }
      return out({ ok: true, result: result.data });
    }

    if (action === "receive_stock") {
      const productId = text(body.product_id);
      const qty = num(body.quantity, 0);
      const cost = int(body.unit_cost_syp, -1);
      if (!productId || qty <= 0 || cost < 0) return out({ error: "GROCERY_RECEIVE_FIELDS_INVALID" }, 400);
      const { data, error } = await admin.rpc("grocery_receive_stock", { p_store_id: storeId, p_product_id: productId, p_quantity: qty, p_unit_cost_syp: cost, p_supplier_id: uuidOrNull(body.supplier_id), p_expiry_date: uuidOrNull(body.expiry_date), p_batch_code: uuidOrNull(body.batch_code), p_purchase_order_item_id: uuidOrNull(body.purchase_order_item_id), p_note: uuidOrNull(body.note) });
      if (error) return out({ error: "GROCERY_RECEIVE_FAILED", detail: error.message }, 400);
      await audit("grocery.stock.received", "grocery_product", productId, { quantity: qty, unit_cost_syp: cost, supplier_id: body.supplier_id ?? null });
      return out({ ok: true, result: data });
    }

    if (action === "record_waste") {
      const productId = text(body.product_id);
      const qty = num(body.quantity, 0);
      const reason = text(body.reason);
      if (!productId || qty <= 0 || !["expired", "spoiled", "damaged", "quality_rejected", "other"].includes(reason)) return out({ error: "GROCERY_WASTE_FIELDS_INVALID" }, 400);
      const { data, error } = await admin.rpc("grocery_record_waste", { p_store_id: storeId, p_product_id: productId, p_quantity: qty, p_reason: reason, p_lot_id: uuidOrNull(body.lot_id), p_note: uuidOrNull(body.note) });
      if (error) return out({ error: "GROCERY_WASTE_SAVE_FAILED", detail: error.message }, 400);
      await audit("grocery.waste.recorded", "grocery_product", productId, { quantity: qty, reason });
      return out({ ok: true, result: data });
    }

    if (action === "cleanup_orphan_product_images") {
      const { data: refs, error: refsError } = await admin.from("grocery_products").select("id,metadata").eq("store_id", storeId);
      if (refsError) return out({ error: "GROCERY_IMAGE_CLEANUP_QUERY_FAILED", detail: refsError.message }, 500);
      let removed = 0;
      for (const product of refs ?? []) {
        const metadata = product.metadata && typeof product.metadata === "object" && !Array.isArray(product.metadata) ? product.metadata : {};
        const keep = text(metadata.image_storage_path);
        const prefix = `grocery/dukan_al_hara/${product.id}`;
        const listed = await admin.storage.from("store-products").list(prefix, { limit: 100, sortBy: { column: "created_at", order: "desc" } });
        if (listed.error) { console.error("GROCERY_IMAGE_CLEANUP_LIST_FAILED", { productId: product.id, detail: listed.error.message }); continue; }
        const orphaned = (listed.data ?? []).map((x: any) => `${prefix}/${x.name}`).filter((path: string) => path !== keep);
        if (orphaned.length) {
          const deletion = await admin.storage.from("store-products").remove(orphaned);
          if (deletion.error) console.error("GROCERY_IMAGE_CLEANUP_DELETE_FAILED", { productId: product.id, detail: deletion.error.message });
          else removed += orphaned.length;
        }
      }
      await audit("grocery.product.images.cleanup", "grocery_store", storeId, { removed });
      return out({ ok: true, removed });
    }

    return out({ error: "UNKNOWN_ACTION" }, 400);
  } catch (error) {
    console.error(error);
    return out({ error: "INTERNAL_ERROR" }, 500);
  }
});



