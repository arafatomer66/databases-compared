# Relational (SQL) vs NoSQL

"NoSQL" isn't one thing — it's an umbrella for databases that gave up the relational model to buy something else (scale, flexibility, or raw speed). To compare fairly you have to look at the *families*. This repo runs one of each:

| Family | Example here | Data unit |
|---|---|---|
| Document | **MongoDB** | a JSON-like document |
| Key-value | **Redis** | a value at a key |
| Wide-column | **Cassandra** | a row in a query-shaped table |

Against the relational baseline of **MySQL / PostgreSQL** (rows in tables joined by keys).

---

## The one idea that explains all the differences

> **Relational databases join at *read* time. NoSQL databases join at *write* time (or not at all).**

In a relational DB you store each fact **once**, normalized, and reconstruct any shape you need later with a `JOIN`. The database does the work at query time, and you can ask questions you never anticipated.

In NoSQL you decide **up front** how you'll read the data, and store it already in that shape — embedded, denormalized, or keyed for exactly that access. Reads are then cheap and scalable, but:

- You often **duplicate** data (the same product name lives in every order that contains it).
- Changing that data means updating it in many places.
- Questions you didn't design for become hard or impossible without a scan.

Our order model shows it directly:

- **SQL**: `orders` + `order_items` + `products`, joined at read time. Rename a product → change one row, every order reflects it.
- **Mongo/Cassandra**: each order **embeds** its items *including the product name*. Reads are one document/partition. Rename a product → you must rewrite every order that embedded the old name (or accept the historical snapshot, which is often what you actually want for orders!).

Neither is "right." They optimize for opposite things.

---

## Family 1 — Document stores (MongoDB)

**Data model:** collections of documents (JSON/BSON). No fixed schema; two documents in a collection can have different fields.

**Strengths**
- Store an object graph as *one* document — no shredding across tables, no join to reassemble.
- Schema flexibility: add a field to new documents without a migration.
- Natural fit for hierarchical data (a blog post with comments, an order with items).
- Rich query API, secondary indexes, aggregation pipeline (its version of GROUP BY/joins).

**Weaknesses**
- Cross-document relationships are awkward — `$lookup` exists but joins aren't the point.
- Denormalized data can drift out of sync.
- Schema flexibility becomes schema *chaos* without discipline.

**Query feel** (`make mongo`):
```js
db.orders.find({ userId: 1 })                 // whole orders, items included
db.products.find({ category: 'Electronics' }) // filter on any field
db.orders.aggregate([{ $unwind: '$items' },   // "join"-ish analytics
  { $group: { _id: '$items.productId', sold: { $sum: '$items.quantity' } } }])
```

**Use when:** your data is naturally document-shaped, your access patterns read whole objects, and you value iteration speed / flexible schema. Content, catalogs, user profiles, event payloads.

---

## Family 2 — Key-value stores (Redis)

**Data model:** a giant dictionary. A **key** maps to a **value**, where the value is a typed data structure — string, hash, list, set, sorted set, stream. Everything lives in **RAM** (with optional persistence).

**Strengths**
- Microsecond reads/writes — it's memory.
- Perfect data structures for specific jobs: sorted sets for leaderboards, sets for tags, streams for queues, hashes for objects, TTLs for caches/sessions.
- Dead simple to reason about.

**Weaknesses**
- **No query language.** You can only fetch by key (or by a structure you built for that access). Want "all orders over 500 BDT"? There's no such query unless you maintained an index yourself.
- Dataset is bounded by RAM (though it scales out).
- Relationships are entirely your problem.

**Query feel** (`make redis`) — notice you navigate *keys you designed*:
```
HGETALL user:1                 # a user (stored as a hash)
GET     email-to-user:ayesha@example.com   # secondary index you maintain by hand
ZREVRANGE user:1:orders 0 -1   # this user's orders, newest first (a sorted set)
ZREVRANGE product-sales 0 2 WITHSCORES     # top-3 best sellers — instant leaderboard
```

**Use when:** speed is the feature — caching, sessions, rate limiting, real-time counters/leaderboards, queues, pub/sub. Very often Redis sits *in front of* a relational DB rather than replacing it.

---

## Family 3 — Wide-column (Cassandra)

**Data model:** tables with rows and columns *that look SQL-ish* but obey completely different rules. The primary key is `(partition key, clustering columns)`: the partition key decides **which node** stores the row; clustering columns decide **sort order** within a partition.

**Strengths**
- **Linear horizontal scale + no single point of failure.** Add nodes, get more capacity; every node can take writes. Built for many datacenters.
- Tunable consistency (per-query: how many replicas must ack).
- Enormous write throughput.

**Weaknesses**
- **You must model tables around queries.** No ad-hoc `WHERE`, no joins, no `GROUP BY`. Need to read the data two ways? Store it in two tables.
- Getting the data model wrong is expensive to fix.
- Overkill unless you actually have the scale problem it solves.

**Query feel** (`make cassandra`):
```sql
-- Works: user_id is the partition key.
SELECT * FROM orders_by_user WHERE user_id = 1;

-- Fails: status is not part of the key. Cassandra refuses ad-hoc filters.
SELECT * FROM orders_by_user WHERE status = 'pending';   -- needs ALLOW FILTERING / a new table
```

That refusal is the whole philosophy: Cassandra won't let you write a query that wouldn't scale.

**Use when:** you have write-heavy, always-on, geographically distributed workloads at large scale — telemetry, messaging, feeds, IoT, time-series at billions of rows.

---

## Side-by-side summary

| | SQL (MySQL/PG) | Document (Mongo) | Key-value (Redis) | Wide-column (Cassandra) |
|---|---|---|---|---|
| **Read model** | Join at read time | Embed / read whole doc | Fetch by key | Read by partition |
| **Schema** | Fixed, enforced | Flexible per-doc | None | Fixed per-table, query-shaped |
| **Ad-hoc queries** | Excellent | Good | None | Very limited |
| **Joins** | First-class | Discouraged (`$lookup`) | None | None |
| **Transactions** | Full ACID | Per-doc, multi-doc (with cost) | Limited (MULTI/Lua) | Very limited (lightweight tx) |
| **Scale-out writes** | Hard | Good (sharding) | Good | Excellent |
| **Speed ceiling** | Fast | Fast | Fastest (RAM) | Fast at huge scale |
| **You give up** | Easy horizontal scale | Cross-entity integrity | Querying | Flexibility |
| **You gain** | Integrity + any query | Flexibility + object reads | Latency | Scale + availability |

---

## The honest conclusion

**SQL is the right default for most applications.** Relational databases with ACID transactions, enforced integrity, and ad-hoc queries handle the overwhelming majority of software correctly and are the least likely to paint you into a corner. Postgres or MySQL should be your starting assumption.

**Reach for NoSQL when you have a specific reason:**
- A genuinely document-shaped domain and a need for schema flexibility → **document (Mongo)**.
- A need for extreme low latency on a known access pattern → **key-value (Redis)**, usually *alongside* SQL.
- A need for massive write scale + high availability across regions → **wide-column (Cassandra)**.

Most real systems are **polyglot**: Postgres as the source of truth, Redis for cache/sessions, and a document or wide-column store for the one workload that needs it. "SQL vs NoSQL" is rarely a fight to the death — it's picking the right tool per job.

Next: [how each engine handles JSON →](03-json-in-each-engine.md) · [when to use what →](05-when-to-use-what.md)
