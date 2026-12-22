const test = require('node:test');
const assert = require('node:assert');
const { createOrder, getOrder, listOrders } = require('./orders');

test('createOrder stores an order and getOrder returns it', () => {
  const o = createOrder('u1', [{ sku: 'a', qty: 1 }]);
  assert.strictEqual(getOrder(o.id).userId, 'u1');
});

test('listOrders returns only that user\'s orders', () => {
  createOrder('u2', [{ sku: 'b', qty: 2 }]);
  assert.ok(listOrders('u2').every((o) => o.userId === 'u2'));
});

test('createOrder throws without a userId', () => {
  assert.throws(() => createOrder('', []), /userId/);
});
