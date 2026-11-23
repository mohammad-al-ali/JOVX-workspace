import test from 'node:test';
import assert from 'node:assert/strict';
import {inheritedPrice, resolvePricing, canManageSeller, requiresReview, requestPublicCode} from './partner_store_policy.mjs';

test('Farhan prices round trip without removing or adding zeroes', () => {
  assert.equal(inheritedPrice(240000,1500),204000);
  assert.equal(inheritedPrice(360000,1500),306000);
  assert.equal(inheritedPrice(6000,1500),5100);
  assert.equal(inheritedPrice(1,1500),1);
  assert.equal(inheritedPrice(1000000000000,1500),850000000000);
});
test('inherited price follows list price changes; explicit price stays explicit', () => {
  assert.deepEqual(resolvePricing({list:1200,bps:1500,mode:'inherit',member:850}),{mode:'inherit',member:1020});
  assert.deepEqual(resolvePricing({list:1200,bps:1500,mode:'custom',member:800}),{mode:'custom',member:800});
});
test('clearing an old client member price restores the agreed discount', () => {
  assert.deepEqual(resolvePricing({list:1000,bps:1500,member:null}),{mode:'inherit',member:850});
});
test('partner cannot weaken agreed discount; unchanged legacy override survives unrelated edit', () => {
  assert.throws(()=>resolvePricing({list:1000,bps:1500,mode:'custom',member:900}),/MEMBER_DISCOUNT_BELOW_PARTNER/);
  assert.equal(resolvePricing({list:1000,bps:1500,mode:'custom',member:900,previous:{list_price_syp:1000,member_price_syp:900}}).member,900);
  assert.throws(()=>resolvePricing({list:1000,bps:1500,mode:'custom',member:null}),/PRODUCT_NUMBER_INVALID/);
  assert.throws(()=>resolvePricing({list:1000,bps:1500,mode:'custom',member:1001}),/MEMBER_PRICE_ABOVE_LIST/);
});
test('no discount and full discount boundaries remain valid', () => {
  assert.equal(inheritedPrice(1000,0),null);
  assert.equal(inheritedPrice(1000,10000),0);
  assert.throws(()=>inheritedPrice(1000,10001),/PRODUCT_PRICE_INVALID/);
});
test('owner of A who is cashier at B can manage only A', () => {
  const sellers=[{id:'a',partner_id:'pa'},{id:'b',partner_id:'pb'}];
  const staff=[{active:true,partner_id:'pa',role:'owner'},{active:true,partner_id:'pb',role:'cashier'}];
  assert.equal(canManageSeller(staff,sellers,'a'),true);
  assert.equal(canManageSeller(staff,sellers,'b'),false);
  assert.equal(canManageSeller([{active:false,partner_id:'pa',role:'owner'}],sellers,'a'),false);
});
test('inventory changes never downgrade published content; price/content changes do', () => {
  assert.equal(requiresReview('published',[]),false);
  assert.equal(requiresReview('published',['stock_qty']),false);
  assert.equal(requiresReview('published',['inventory_mode','pricing_mode']),false);
  assert.equal(requiresReview('published',['stock_qty','list_price_syp']),true);
  assert.equal(requiresReview('published',['description']),true);
  assert.equal(requiresReview('draft',['description']),false);
});
test('create retry identity is stable and scoped to actor and seller', () => {
  const key='5cc8c1a2-51fb-4562-8f3b-024598710fe5';
  assert.equal(requestPublicCode('u','a',key),requestPublicCode('u','a',key));
  assert.notEqual(requestPublicCode('u','a',key),requestPublicCode('u','b',key));
  assert.notEqual(requestPublicCode('u','a',key),requestPublicCode('other','a',key));
  assert.throws(()=>requestPublicCode('u','a','invalid'),/PRODUCT_REQUEST_ID_INVALID/);
});
