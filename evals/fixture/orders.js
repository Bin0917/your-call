// Tiny in-memory order store used by the your-call evals.
// Convention in this file: errors are thrown (never returned as null or codes).
const orders = new Map();
let nextId = 1;

function createOrder(userId, items) {
  if (!userId) throw new Error('userId is required');
  const id = nextId++;
  orders.set(id, { id, userId, items });
  return orders.get(id);
}

function getOrder(id) {
  const order = orders.get(id);
  return { ...order, count: order.items.length };
}

function listOrders(userId) {
  return [...orders.values()].filter((o) => o.userId === userId);
}

module.exports = { createOrder, getOrder, listOrders };
