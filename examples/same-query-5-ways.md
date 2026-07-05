# Same query, five ways

One question — **"Show user 1's orders with each product name and quantity"** — answered by all five engines. This is the single best way to *feel* the differences, because the question is trivial but the paths are wildly different.

`make demo` runs all of these live. Below is the walk-through with the *why*.

---

## MySQL / PostgreSQL — join three tables

The data is normalized: orders, the products, and the `order_items` bridge between them are separate. Read time reassembles it.

```sql
SELECT o.id AS order_id, o.status, p.name AS product, oi.quantity,
       (p.price * oi.quantity) AS line_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.user_id = 1
ORDER BY o.created_at, p.name;
```

```
+----------+-----------+---------------------+----------+------------+
| order_id | status    | product             | quantity | line_total |
+----------+-----------+---------------------+----------+------------+
|     1001 | shipped   | Mechanical Keyboard |        1 |    4500.00 |
|     1001 | shipped   | USB-C Cable         |        2 |     700.00 |
|     1002 | delivered | Notebook            |        3 |     360.00 |
+----------+-----------+---------------------+----------+------------+
```

- **Product name is stored once** (in `products`). Rename it → every order reflects the change instantly.
- The database computes `line_total` and the join on the fly.
- You could pivot to *any* other question — "top products", "orders by city" — with a different query, **no data changes**. That flexibility is the whole point of relational.
- Cost: three tables to touch, and joins get expensive across huge, sharded datasets.

MySQL and Postgres run the **identical** SQL here — for standard joins they're interchangeable.

---

## MongoDB — no join, items are embedded

The order document already contains its items. One read returns everything.

```js
db.orders.find({ userId: 1 }, { _id: 1, status: 1, items: 1 })
```

```js
{ _id: 1001, status: 'shipped', items: [
    { productId: 101, name: 'Mechanical Keyboard', price: 4500, quantity: 1 },
    { productId: 102, name: 'USB-C Cable',         price: 350,  quantity: 2 } ] }
{ _id: 1002, status: 'delivered', items: [
    { productId: 103, name: 'Notebook', price: 120, quantity: 3 } ] }
```

- **One document read**, no join, no bridge table. Fast and simple for "show me this order."
- The product **name is copied into every order** (denormalized). Rename the product in the catalog → old orders keep the old name unless you rewrite them. *For orders this is often correct* — you want the name as it was at purchase time.
- "Top products across all users" needs an aggregation pipeline (`$unwind` + `$group`) — doable, but it's not the natural grain.

---

## Redis — navigate keys you designed for exactly this

There is no query. You built keys up front so this specific read is cheap.

```
ZREVRANGE user:1:orders 0 -1     # → 1002, 1001  (sorted set, newest first)
HGET      order:1001 status      # → shipped
HGETALL   order:1001:items       # → 101 1  102 2   (productId → qty)
HGET      product:101 name       # → Mechanical Keyboard
HGET      product:101 price      # → 4500
```

- Every read is O(1)/O(log n) and microsecond-fast.
- But it took **five+ round trips** and logic *in your application* to assemble what SQL did in one statement — because Redis has no joins and no query planner.
- Ask a question you *didn't* pre-index (e.g. "orders containing product 102") and there's simply no key for it — you'd have to have built a `product:102:orders` set at write time.
- This is the key-value bargain: unbeatable latency on the paths you designed, nothing on the paths you didn't.

---

## Cassandra — one partition read, pre-sorted, items embedded

The table `orders_by_user` is *named after the query*. Its partition key is `user_id`, so all of user 1's orders live together on one node, already sorted by date, with items embedded in each row.

```sql
SELECT order_id, status, items FROM orders_by_user WHERE user_id = 1;
```

```
 order_id | status    | items
----------+-----------+-------------------------------------------------------------
     1002 | delivered | [{product_id:103, name:'Notebook', price:120, quantity:3}]
     1001 | shipped   | [{product_id:101, ...}, {product_id:102, ...}]
```

- **One partition read** — the fastest possible access, and it scales linearly across a cluster.
- Items are embedded (a `list<line_item>` UDT), like Mongo — no join.
- But `WHERE user_id = 1` is the *only* cheap filter. To answer "orders by status" you'd create a **second table** `orders_by_status`, writing each order twice. Query-first modeling in action.

---

## What this teaches

| Engine | Round trips | Joins? | Product name stored | Flexible to new questions? |
|---|---|---|---|---|
| MySQL / PG | 1 query | ✅ | once (normalized) | ✅ any query |
| MongoDB | 1 read | ❌ (embedded) | per order (copied) | ⚠️ aggregation needed |
| Redis | many | ❌ | once, resolved manually | ❌ only pre-built paths |
| Cassandra | 1 partition | ❌ (embedded) | per order (copied) | ❌ new table per query |

**The pattern:** relational databases put the smarts at **read** time (ask anything, joins sort it out). NoSQL databases push the work to **write** time and to **you** (shape the data for the read you know you'll do). You trade flexibility for speed and scale — and whether that's a good trade depends entirely on whether you know your access patterns in advance.

Now go run `make demo` and watch it happen. Then open `make pg` and try to ask a question the Redis and Cassandra models *can't* answer — that's the difference made tangible.
