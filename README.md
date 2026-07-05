# databases-compared

**NoSQL vs MySQL vs PostgreSQL — explained, and demonstrated with the same data in every engine.**

This repo answers a question most tutorials hand-wave: *what actually differs* between MySQL, PostgreSQL, and the NoSQL families — and *when does it matter*. It does this three ways:

1. **Prose** in [`docs/`](docs/) that explains each difference in plain language.
2. **The same toy e-commerce dataset** (`users`, `products`, `orders`) loaded into **five** live databases via `docker compose`.
3. **`make demo`** — runs the *identical* business question against all five and shows you how each one gets there.

No prior setup beyond Docker.

---

## The five engines, in one line each

| Engine | Family | One-liner |
|---|---|---|
| **MySQL 8** | Relational (SQL) | The web's default relational DB. Simple, fast, ubiquitous. |
| **PostgreSQL 16** | Relational (SQL) | The "does everything" relational DB — richer types, extensions, stricter standards. |
| **MongoDB 7** | Document (NoSQL) | Stores JSON-like documents; embed related data instead of joining. |
| **Redis 7** | Key-value (NoSQL) | In-memory data structures keyed by exact access pattern. Blazing fast, no queries. |
| **Cassandra 5** | Wide-column (NoSQL) | Model tables around queries; scales writes horizontally across a cluster. |

---

## Quick start

```bash
docker compose up -d     # boot all five (MySQL/PG/Mongo self-seed on first boot)
make seed                # load Redis + Cassandra too
make demo                # run "user 1's orders" against every engine
```

Then poke at any one directly:

```bash
make mysql     # mysql shell
make pg        # psql shell
make mongo     # mongosh shell
make redis     # redis-cli
make cassandra # cqlsh
```

Tear down with `make down` (deletes all data). `make help` lists every target.

---

## The core split: SQL vs NoSQL

Everything else is detail hanging off this one distinction.

| | **SQL / Relational** (MySQL, Postgres) | **NoSQL** (Mongo, Redis, Cassandra) |
|---|---|---|
| **Data shape** | Rows in tables with a fixed schema | Documents / key-value / wide rows; flexible schema |
| **Relationships** | Foreign keys + **JOINs** at read time | **Embed** or **denormalize** — you pre-join at write time |
| **Schema** | Defined up front; `ALTER TABLE` to change | Often schema-on-read; each record can differ |
| **Query language** | SQL — declarative, ad-hoc, powerful | Varies: Mongo query API, Redis commands, CQL |
| **Transactions** | ACID across many rows/tables, always | Varies — often per-document or limited |
| **Scaling** | Vertical first; sharding is manual/hard | Horizontal — designed to add nodes |
| **Best when** | Relationships + integrity + ad-hoc queries | Known access patterns + scale + flexible data |

> **The mental model:** relational databases optimize for **writing data once, cleanly, then asking any question later** (joins figure it out). NoSQL databases optimize for **answering a known question fast**, and make you pay for that by shaping the data — and often duplicating it — up front.

See [`docs/02-relational-vs-nosql.md`](docs/02-relational-vs-nosql.md) for the full treatment.

---

## But MySQL and Postgres are *both* SQL — so what differs?

This is the question you actually asked. Short version:

| | MySQL 8 | PostgreSQL 16 |
|---|---|---|
| **Reputation** | Fast, simple, everywhere | Powerful, correct, extensible |
| **Rich types** | JSON | JSON**B**, arrays, `hstore`, ranges, geometry, custom types, **real ENUM/domain types** |
| **JSON** | Functional, no JSON indexing to speak of | **JSONB is indexable** (GIN) — query inside documents fast |
| **Standards** | Historically lax (silent truncation, loose defaults) | Strict, standards-first |
| **Extensions** | Limited | **PostGIS, pgvector, TimescaleDB…** — a whole ecosystem |
| **Full-text / search** | Basic | Built-in full-text; vector search via pgvector |
| **Window funcs / CTEs** | Yes (8.0+) | Yes, and more complete |
| **Replication** | Mature, simple primary/replica | Mature; logical + physical |
| **Typical pick** | Read-heavy web apps, WordPress, simple CRUD | Complex data, analytics, geospatial, "we might need X later" |

Full walk-through with runnable examples: [`docs/01-mysql-vs-postgres.md`](docs/01-mysql-vs-postgres.md).

The two seed files make this concrete — compare [`seed/mysql/init.sql`](seed/mysql/init.sql) with [`seed/postgres/init.sql`](seed/postgres/init.sql): the Postgres one uses arrays, a JSONB column with a GIN index, and a native `ENUM` type that have no clean MySQL equivalent.

---

## Same question, five ways

The demo asks: **"Show user 1's orders with each product and quantity."** Here's the essence of each answer (`make demo` runs them all live):

**MySQL / Postgres** — join three normalized tables:
```sql
SELECT o.id, p.name, oi.quantity
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.user_id = 1;
```

**MongoDB** — no join; items are embedded in the order:
```js
db.orders.find({ userId: 1 }, { items: 1, status: 1 })
```

**Redis** — walk keys you designed for this exact question:
```
ZREVRANGE user:1:orders 0 -1     → order ids, newest first
HGETALL   order:1001:items       → productId → quantity
HGET      product:101 name       → resolve each name
```

**Cassandra** — one partition read; items embedded and pre-sorted:
```sql
SELECT * FROM orders_by_user WHERE user_id = 1;
```

The trade-offs behind each — why Mongo duplicates the product name, why Redis needs three round-trips, why Cassandra stores orders in a table named after the query — are in [`examples/same-query-5-ways.md`](examples/same-query-5-ways.md).

---

## Repo layout

```
databases-compared/
├── docker-compose.yml        five engines, one file
├── Makefile                  up / seed / demo / per-engine shells
├── scripts/demo.sh           the same query against all five
├── seed/
│   ├── mysql/init.sql        normalized relational
│   ├── postgres/init.sql     relational + arrays/JSONB/ENUM
│   ├── mongo/init.js         document model (embedded items)
│   ├── redis/seed.redis      key-value + data structures
│   └── cassandra/init.cql    query-first wide-column
├── docs/
│   ├── 01-mysql-vs-postgres.md
│   ├── 02-relational-vs-nosql.md
│   ├── 03-json-in-each-engine.md
│   ├── 04-transactions-and-consistency.md
│   └── 05-when-to-use-what.md
└── examples/
    └── same-query-5-ways.md
```

## Read next

- New to the whole topic? → [`docs/02-relational-vs-nosql.md`](docs/02-relational-vs-nosql.md)
- Here specifically for **MySQL vs Postgres**? → [`docs/01-mysql-vs-postgres.md`](docs/01-mysql-vs-postgres.md)
- Deciding what to use for a real project? → [`docs/05-when-to-use-what.md`](docs/05-when-to-use-what.md)

---

*Every claim in the docs can be checked against a running container. If something surprises you, `make <engine>` and try it.*
