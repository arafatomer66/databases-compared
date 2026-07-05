<div align="center">

# 🗄️ databases-compared

### **NoSQL vs MySQL vs PostgreSQL** — not just explained, *demonstrated.*

The same dataset, loaded into **five** live databases. The same question, answered **five different ways**. One `make demo` away.

<br>

![MySQL](https://img.shields.io/badge/MySQL-8-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-7-47A248?style=for-the-badge&logo=mongodb&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-7-DC382D?style=for-the-badge&logo=redis&logoColor=white)
![Cassandra](https://img.shields.io/badge/Cassandra-5-1287B1?style=for-the-badge&logo=apachecassandra&logoColor=white)

![Docker Compose](https://img.shields.io/badge/one%20command-docker%20compose-2496ED?style=flat-square&logo=docker&logoColor=white)
![No setup](https://img.shields.io/badge/setup-zero%20config-success?style=flat-square)
![Verified](https://img.shields.io/badge/every%20claim-run%20against%20live%20containers-brightgreen?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-black?style=flat-square)

<br>

**[Quick start](#-quick-start)** · **[SQL vs NoSQL](#-the-core-split-sql-vs-nosql)** · **[MySQL vs Postgres](#-but-mysql-and-postgres-are-both-sql--so-what-differs)** · **[Same query 5 ways](#-same-question-five-ways)** · **[Docs](#-the-full-docs)**

</div>

---

<div align="center">

> ### Most tutorials *tell* you databases differ. <br> This repo makes you *watch* it happen.

</div>

Every claim in the docs below can be checked against a running container. Boot the stack, run one command, and see MySQL join three tables while Redis walks hand-built keys and Cassandra reads a single partition — all answering the identical business question.

---

## ⚡ Quick start

```bash
git clone https://github.com/arafatomer66/databases-compared
cd databases-compared

docker compose up -d     # boot all five (MySQL/PG/Mongo self-seed on first boot)
make seed                # load Redis + Cassandra too
make demo                # ▶ run "user 1's orders" against every engine at once
```

<table>
<tr><td>

**Then jump into any engine directly:**

</td></tr>
<tr><td>

```bash
make mysql      # 🐬  mysql shell
make pg         # 🐘  psql shell
make mongo      # 🍃  mongosh shell
make redis      # 🟥  redis-cli
make cassandra  # 🔷  cqlsh shell
```

</td></tr>
</table>

Tear it all down with `make down` · list every target with `make help`.

---

## 🧭 The five engines, at a glance

| | Engine | Family | The one-liner |
|:--:|---|---|---|
| 🐬 | **MySQL 8** | Relational · SQL | The web's default relational DB. Simple, fast, everywhere. |
| 🐘 | **PostgreSQL 16** | Relational · SQL | The *"does everything"* relational DB — richer types, extensions, stricter standards. |
| 🍃 | **MongoDB 7** | Document · NoSQL | Stores JSON-like documents; **embed** related data instead of joining. |
| 🟥 | **Redis 7** | Key-value · NoSQL | In-memory structures keyed by exact access pattern. Blazing fast, no queries. |
| 🔷 | **Cassandra 5** | Wide-column · NoSQL | Model tables **around queries**; scales writes across a cluster. |

---

## 🔀 The core split: SQL vs NoSQL

> Everything else is detail hanging off this one distinction.

<table>
<tr>
<th align="left" width="50%">🟦 SQL / Relational <br><sub>MySQL · Postgres</sub></th>
<th align="left" width="50%">🟩 NoSQL <br><sub>Mongo · Redis · Cassandra</sub></th>
</tr>
<tr>
<td valign="top">

- Rows in tables, **fixed schema**
- Relationships via **foreign keys + JOINs** at read time
- **SQL** — declarative, ad-hoc, powerful
- **ACID** transactions across tables, always
- Vertical scaling first; sharding is hard
- **Best when:** relationships + integrity + ad-hoc queries

</td>
<td valign="top">

- Documents / key-value / wide rows, **flexible schema**
- **Embed or denormalize** — you pre-join at write time
- Varies: Mongo API, Redis commands, CQL
- Weaker / tunable transactional guarantees
- **Horizontal** scaling by design
- **Best when:** known access patterns + scale + flexible data

</td>
</tr>
</table>

<div align="center">

> **💡 The mental model** <br>
> Relational DBs optimize for **writing data once, cleanly, then asking *any* question later** — joins figure it out. <br>
> NoSQL DBs optimize for **answering a *known* question fast** — and make you shape (and often duplicate) the data up front to pay for it.

</div>

📖 Full treatment → **[`docs/02-relational-vs-nosql.md`](docs/02-relational-vs-nosql.md)**

---

## 🐬 vs 🐘 But MySQL and Postgres are *both* SQL — so what differs?

*(The question you actually asked.)*

| | 🐬 MySQL 8 | 🐘 PostgreSQL 16 |
|---|---|---|
| **Reputation** | Fast, simple, everywhere | Powerful, correct, extensible |
| **Rich types** | JSON | JSON**B**, arrays, ranges, geometry, **real ENUM/domain types**, custom types |
| **JSON** | Functional, weak indexing | **JSONB is indexable** (GIN) — query *inside* documents, fast |
| **Standards** | Historically lax | Strict, standards-first |
| **Extensions** | Limited | **PostGIS · pgvector · TimescaleDB** — a whole ecosystem |
| **Full-text / vector** | Basic | Built-in FTS; AI vectors via pgvector |
| **Typical pick** | Read-heavy web apps, CMS, simple CRUD | Complex data, analytics, geo, *"we might need X later"* |

The two seed files make it concrete — compare **[`seed/mysql/init.sql`](seed/mysql/init.sql)** with **[`seed/postgres/init.sql`](seed/postgres/init.sql)**: the Postgres one uses arrays, a GIN-indexed `JSONB` column, and a native `ENUM` type with no clean MySQL equivalent.

📖 Full walk-through with runnable examples → **[`docs/01-mysql-vs-postgres.md`](docs/01-mysql-vs-postgres.md)**

---

## 🎯 Same question, five ways

> **"Show user 1's orders with each product and quantity."** Same answer. Five completely different paths. `make demo` runs them all live.

<table>
<tr><td width="55%" valign="top">

**🐬🐘 MySQL / Postgres** — join three normalized tables
```sql
SELECT o.id, p.name, oi.quantity
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.user_id = 1;
```

**🍃 MongoDB** — no join; items embedded in the order
```js
db.orders.find({ userId: 1 }, { items: 1, status: 1 })
```

</td><td width="45%" valign="top">

**🟥 Redis** — walk keys you designed for this
```
ZREVRANGE user:1:orders 0 -1   → order ids
HGETALL   order:1001:items     → productId→qty
HGET      product:101 name      → resolve name
```

**🔷 Cassandra** — one partition read, pre-sorted
```sql
SELECT * FROM orders_by_user
WHERE user_id = 1;
```

</td></tr>
</table>

<details>
<summary><b>▶ What <code>make demo</code> actually prints</b> (click to expand)</summary>

```
===== MySQL — a 3-table JOIN =====
+----------+-----------+---------------------+----------+------------+
| order_id | status    | product             | quantity | line_total |
+----------+-----------+---------------------+----------+------------+
|     1001 | shipped   | Mechanical Keyboard |        1 |    4500.00 |
|     1001 | shipped   | USB-C Cable         |        2 |     700.00 |
|     1002 | delivered | Notebook            |        3 |     360.00 |
+----------+-----------+---------------------+----------+------------+

===== MongoDB — items are embedded in each order =====
order 1001  shipped  Mechanical Keyboard  x1  = 4500
order 1001  shipped  USB-C Cable  x2  = 700
order 1002  delivered  Notebook  x3  = 360

===== Redis — no query engine: navigate keys you designed =====
order 1002  delivered  Notebook  x3  = 360
order 1001  shipped  Mechanical Keyboard  x1  = 4500
order 1001  shipped  USB-C Cable  x2  = 700

===== Cassandra — one partition read, items embedded + sorted =====
 order_id | status    | items
----------+-----------+-----------------------------------------------
     1001 |   shipped | [{product_id: 101, ...}, {product_id: 102, ...}]
     1002 | delivered | [{product_id: 103, name: 'Notebook', ...}]
```

</details>

The trade-offs behind each — why Mongo duplicates the product name, why Redis needs several round trips, why Cassandra stores orders in a table *named after the query* — are in **[`examples/same-query-5-ways.md`](examples/same-query-5-ways.md)**.

---

## 📚 The full docs

<table>
<tr>
<td width="33%" valign="top">

### 🐬🐘 Relational deep-dives
- **[01 · MySQL vs PostgreSQL](docs/01-mysql-vs-postgres.md)** <br><sub>types, JSON, strictness, extensions, syntax</sub>
- **[03 · JSON in each engine](docs/03-json-in-each-engine.md)** <br><sub>who can *query inside* it, and index it</sub>

</td>
<td width="33%" valign="top">

### 🔀 The big picture
- **[02 · Relational vs NoSQL](docs/02-relational-vs-nosql.md)** <br><sub>document · key-value · wide-column</sub>
- **[04 · Transactions & consistency](docs/04-transactions-and-consistency.md)** <br><sub>ACID · CAP · eventual consistency</sub>

</td>
<td width="33%" valign="top">

### 🧭 Decisions
- **[05 · When to use what](docs/05-when-to-use-what.md)** <br><sub>decision tree + scenario cheat sheet</sub>
- **[Same query, 5 ways](examples/same-query-5-ways.md)** <br><sub>the demo, walked through</sub>

</td>
</tr>
</table>

---

## 🗂️ Repo layout

```
databases-compared/
├── 🐳 docker-compose.yml        five engines, one file
├── 🛠️  Makefile                  up · seed · demo · per-engine shells
├── ▶️  scripts/demo.sh           the same query against all five
├── 🌱 seed/
│   ├── mysql/init.sql           normalized relational
│   ├── postgres/init.sql        relational + arrays / JSONB / ENUM
│   ├── mongo/init.js            document model (embedded items)
│   ├── redis/seed.redis         key-value + data structures
│   └── cassandra/init.cql       query-first wide-column
├── 📖 docs/                      01–05 explained
└── 🎯 examples/                  same-query-5-ways.md
```

---

<div align="center">

### 🚀 New here?

**Whole topic new to you?** → [Relational vs NoSQL](docs/02-relational-vs-nosql.md)  
**Here for MySQL vs Postgres?** → [Doc 01](docs/01-mysql-vs-postgres.md)  
**Choosing for a real project?** → [When to use what](docs/05-when-to-use-what.md)

<br>

*Every claim in these docs was verified against a running container.* <br>
*If something surprises you — `make <engine>` and try it yourself.*

<br>

**⭐ Star it if it made the difference click.**

</div>
