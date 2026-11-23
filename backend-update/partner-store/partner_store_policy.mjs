// Shared by the deployed edge function and executable Node tests.
// Prices remain whole store API units. No currency conversion happens here.
export function inheritedPrice(list, bps) {
  if (!Number.isSafeInteger(list) || list <= 0 || !Number.isInteger(bps) || bps < 0 || bps > 10000) throw new Error('PRODUCT_PRICE_INVALID');
  return bps === 0 ? null : Number((BigInt(list) * BigInt(10000 - bps) + 5000n) / 10000n);
}

export function resolvePricing({list, bps, mode, member, previous = null}) {
  const ceiling = inheritedPrice(list, bps);
  // A missing mode from older clients preserves their explicit prices.
  const selected = mode ?? (member == null ? 'inherit' : previous?.specs?.jovx_pricing_mode ?? 'custom');
  if (!['inherit', 'custom'].includes(selected)) throw new Error('PRODUCT_PRICING_MODE_INVALID');
  if (selected === 'inherit') return {mode: selected, member: ceiling};
  if (!Number.isSafeInteger(member) || member < 0) throw new Error('PRODUCT_NUMBER_INVALID');
  if (member > list) throw new Error('MEMBER_PRICE_ABOVE_LIST');
  // Existing administrator prices are retained on unrelated edits. A changed
  // partner price cannot weaken the agreed partner discount.
  const unchanged = previous && Number(previous.list_price_syp) === list && Number(previous.member_price_syp) === member;
  if (!unchanged && ceiling != null && member > ceiling) throw new Error('MEMBER_DISCOUNT_BELOW_PARTNER');
  return {mode: selected, member};
}

export function canManageSeller(staff, sellers, sellerId) {
  const seller = sellers.find(s => s.id === sellerId);
  return Boolean(seller && staff.some(s => s.active && s.partner_id === seller.partner_id && ['owner', 'manager'].includes(s.role)));
}

export function requiresReview(status, changed) {
  return status !== 'archived' && changed.length > 0;
}

export function requestPublicCode(userId, sellerId, requestId) {
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(requestId)) throw new Error('PRODUCT_REQUEST_ID_INVALID');
  return `partner-${userId}-${sellerId}-${requestId}`;
}


export const partnerProductCategories = ["وجبات", "مأكولات سريعة", "مأكولات ومشروبات", "مشروبات", "حلويات", "مكسرات", "ملابس", "أحذية وحقائب", "هواتف وإلكترونيات", "أجهزة منزلية", "منزل ومفروشات", "زهور وهدايا", "تجميل وعناية", "رياضة ولياقة", "خدمات طبية", "خدمات أسنان", "عناية بالسيارات", "دورات لغات", "دورات دراسية", "خدمات أخرى", "منتجات أخرى"];
