# MySQL vs PostgreSQL

Both are open-source relational databases. Both speak SQL. Both have transactions, indexes, foreign keys, replication, and JSON. For a simple CRUD app you often can't tell them apart. The differences show up at the edges — and the edges are where projects live long enough to hit them.

Everything below can be run against the two containers in this repo (`make mysql`, `make pg`).

---

## 1. Type system: Postgres is much richer

MySQL gives you the standard SQL types plus JSON. Postgres gives you those **plus** arrays, `JSONB`, ranges, network types, geometric types, `hstore`, and the ability to define your own types and domains.

**Arrays** — the Postgres seed stores user tags in a single column:

```sql
-- Postgres (make pg)
SELECT name, tags FROM users WHERE 'vip' = ANY(tags);
--  Ayesha Rahman | {vip,early-adopter}
```

In MySQL there is no array type. You'd model this with a separate `user_tags` join table, or stuff a comma-string / JSON array into a column and lose easy indexing.

**Real ENUM as a reusable type** — Postgres:

```sql
CREATE TYPE order_status AS ENUM ('pending','shipped','delivered','cancelled');
-- ...reused by any column, any table.
```

MySQL has `ENUM` too, but it's defined *inline per column* and can't be shared or extended cleanly. Postgres enums are first-class types you `ALTER TYPE ... ADD VALUE`.

**Custom domains, ranges, network/geo types** exist only in Postgres out of the box. Need "IP address", "time range", or "a point on a map"? Postgres has a type. MySQL has `VARCHAR`.

---

## 2. JSON: both have it, only Postgres indexes it well

This is the single most practical difference for modern apps.

MySQL has a `JSON` type. Postgres has `JSON` (text, preserves formatting) and **`JSONB`** (binary, deduplicated, **indexable**).

The Postgres seed puts product attributes in a `JSONB` column with a GIN index:

```sql
-- Postgres: find products whose specs contain {"braided": true}
SELECT name, specs FROM products WHERE specs @> '{"braided": true}';
--  USB-C Cable | {"braided": true, "length_m": 1.5}
```

That `@>` containment query uses the GIN index and stays fast as the table grows. MySQL can filter JSON with `JSON_CONTAINS()` / `->>`, but until you extract a value into a **generated column** and index *that*, the query is a full scan.

```sql
-- MySQL: works, but no index on the raw JSON path
SELECT name FROM products
WHERE JSON_EXTRACT(specs, '$.braided') = true;   -- full scan
```

**Rule of thumb:** if you query *inside* JSON documents, Postgres JSONB is a genuine feature; MySQL JSON is a convenience.

See [`docs/03-json-in-each-engine.md`](03-json-in-each-engine.md) for the cross-engine version.

---

## 3. Standards strictness & correctness defaults

Historically MySQL prioritized "keep going" over "be correct":

- Inserting a too-long string could **silently truncate** it (pre-8.0 / non-strict mode).
- `GROUP BY` used to let you `SELECT` columns not in the group (ambiguous results).
- Zero-dates like `0000-00-00` were allowed.

MySQL 8 with the default `STRICT_TRANS_TABLES` fixed most of this, but the culture difference persists. **Postgres rejects ambiguous or lossy operations by default** — it would rather error than guess. For financial, legal, or integrity-critical data this default matters.

Quick illustration — dividing integers:

```sql
-- Postgres: integer division, but no silent data loss anywhere
SELECT 5 / 2;        -- 2   (both engines: integer math)
SELECT 5 / 2.0;      -- 2.5000000000  (both)
```

The visible behavior converges on modern versions; the *philosophy* (Postgres = strict-by-default, MySQL = lenient-by-heritage) still guides which surprises you'll meet.

---

## 4. Extensions — Postgres has an ecosystem

Postgres was built to be extended. Drop-in extensions turn it into specialized databases:

| Extension | Turns Postgres into… |
|---|---|
| **PostGIS** | A world-class geospatial database |
| **pgvector** | A vector DB for AI/embeddings + similarity search |
| **TimescaleDB** | A time-series database |
| **pg_trgm** | Fuzzy text search / typo-tolerant matching |
| **Foreign Data Wrappers** | Query other databases as if they were tables |

MySQL has plugins and a storage-engine architecture, but nothing like this breadth of first-party, composable extensions. If your app might grow into geo, search, or AI features, "just add an extension" is a real Postgres advantage.

---

## 5. Concurrency model (MVCC), the same idea implemented differently

Both use **MVCC** (Multi-Version Concurrency Control) so readers don't block writers. The implementations differ in ways that leak into ops:

- **Postgres** keeps old row versions in the table itself, so it needs **`VACUUM`** (usually autovacuum) to reclaim space. Long-running transactions can cause "bloat".
- **MySQL/InnoDB** keeps old versions in a separate **undo log**, so tables stay tighter, but long transactions grow the undo log instead.

Neither is strictly better; they're different failure modes to operate around.

---

## 6. Replication & scaling

- **MySQL**: very mature, dead-simple primary→replica async replication; huge install base; tools like ProxySQL, Vitess (used by YouTube, Slack) for sharding at scale.
- **Postgres**: streaming physical replication + **logical replication** (replicate individual tables / do zero-downtime major upgrades). Sharding via Citus extension or app-level.

For "one primary, a few read replicas," both are easy. For massive horizontal sharding, MySQL's Vitess is the more trodden path.

---

## 7. Small syntax differences you'll hit day one

| Task | MySQL | PostgreSQL |
|---|---|---|
| Auto-increment PK | `INT AUTO_INCREMENT` | `GENERATED ALWAYS AS IDENTITY` or `SERIAL` |
| Quote an identifier | `` `backticks` `` | `"double quotes"` |
| String concat | `CONCAT(a, b)` | `a \|\| b` or `CONCAT` |
| Case-insensitive `LIKE` | `LIKE` (often CI by collation) | `ILIKE` |
| Limit + offset | `LIMIT 10 OFFSET 20` | same (both support it) |
| Current timestamp type | `DATETIME` / `TIMESTAMP` | `TIMESTAMPTZ` (timezone-aware) |
| Upsert | `INSERT ... ON DUPLICATE KEY UPDATE` | `INSERT ... ON CONFLICT ... DO UPDATE` |
| Boolean | `TINYINT(1)` (0/1) | real `BOOLEAN` (`true`/`false`) |

The seed files show these live: MySQL uses `AUTO_INCREMENT` + `ENGINE=InnoDB`; Postgres uses `GENERATED ALWAYS AS IDENTITY` + `TIMESTAMPTZ` + arrays.

---

## So which should I pick?

**Reach for MySQL when:**
- You want the simplest, most widely-understood relational DB.
- Your workload is straightforward reads/writes (classic web app, CMS, WordPress).
- Your team/hosting already standardizes on it.
- You may need Vitess-style horizontal sharding down the road.

**Reach for PostgreSQL when:**
- Your data is complex or you value correctness/strictness by default.
- You query JSON heavily, or need arrays / custom types.
- You might grow into geospatial, full-text, time-series, or AI/vector features.
- You want one database that can stretch to many jobs via extensions.

**Honest take for a new project in 2026:** Postgres is the higher-ceiling default — it does everything MySQL does and keeps going where MySQL stops. Pick MySQL when its simplicity, your team's familiarity, or a specific tool in its ecosystem (Vitess, PlanetScale) is the deciding factor.

Next: [why you'd leave SQL entirely →](02-relational-vs-nosql.md)
