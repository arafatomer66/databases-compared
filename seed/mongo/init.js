// MongoDB 7 seed — document model. Runs on first boot from initdb.d.
//
// The key modelling difference: instead of an order_items join table, each order
// EMBEDS its line items as an array of sub-documents. One read returns the whole
// order — no join. The trade-off (duplicated product names, harder global updates)
// is discussed in docs/02-relational-vs-nosql.md.

db = db.getSiblingDB('shop');

db.users.insertMany([
  { _id: 1, name: 'Ayesha Rahman', email: 'ayesha@example.com', city: 'Dhaka',      tags: ['vip', 'early-adopter'], createdAt: new Date('2026-05-01') },
  { _id: 2, name: 'Karim Hossain', email: 'karim@example.com',  city: 'Chittagong', tags: ['wholesale'],            createdAt: new Date('2026-05-03') },
  { _id: 3, name: 'Nadia Islam',   email: 'nadia@example.com',  city: 'Sylhet',     tags: [],                       createdAt: new Date('2026-05-10') }
]);

// Products kept as their own collection (referenced by id) — catalog data that
// changes independently and is read on its own.
db.products.insertMany([
  { _id: 101, name: 'Mechanical Keyboard', category: 'Electronics', price: 4500, stock: 12,  specs: { switch: 'brown', layout: '60%' } },
  { _id: 102, name: 'USB-C Cable',         category: 'Electronics', price: 350,  stock: 200, specs: { lengthM: 1.5, braided: true } },
  { _id: 103, name: 'Notebook',            category: 'Stationery',  price: 120,  stock: 500, specs: { pages: 200, ruled: true } },
  { _id: 104, name: 'Coffee Mug',          category: 'Kitchen',     price: 450,  stock: 80,  specs: { volumeMl: 350 } }
]);

// Orders EMBED their items. Product name is denormalized (copied in) so the order
// is self-contained even if the catalog later renames the product.
db.orders.insertMany([
  {
    _id: 1001, userId: 1, status: 'shipped', createdAt: new Date('2026-06-01T10:00:00+06:00'),
    items: [
      { productId: 101, name: 'Mechanical Keyboard', price: 4500, quantity: 1 },
      { productId: 102, name: 'USB-C Cable',         price: 350,  quantity: 2 }
    ]
  },
  {
    _id: 1002, userId: 1, status: 'delivered', createdAt: new Date('2026-06-15T14:30:00+06:00'),
    items: [
      { productId: 103, name: 'Notebook', price: 120, quantity: 3 }
    ]
  },
  {
    _id: 1003, userId: 2, status: 'pending', createdAt: new Date('2026-06-20T09:15:00+06:00'),
    items: [
      { productId: 104, name: 'Coffee Mug',  price: 450, quantity: 1 },
      { productId: 102, name: 'USB-C Cable', price: 350, quantity: 1 }
    ]
  }
]);

// Indexes: email lookups, orders-by-user, and a multikey index into embedded items.
db.users.createIndex({ email: 1 }, { unique: true });
db.orders.createIndex({ userId: 1, createdAt: -1 });
db.orders.createIndex({ 'items.productId': 1 });

print('mongo seed loaded: ' +
  db.users.countDocuments() + ' users, ' +
  db.products.countDocuments() + ' products, ' +
  db.orders.countDocuments() + ' orders');
