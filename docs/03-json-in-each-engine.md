# JSON in each engine

"Can it store JSON?" is almost meaningless today — nearly everything can. The real questions are: **can you query inside it, and can you index it?** Here's where each engine lands, using the `products.specs` field from the seed data.

Run these against the live containers.

---

## PostgreSQL — JSONB is a real, indexable type

Postgres stores `specs` as `JSONB` (binary, indexed with GIN in the seed):

```sql
-- make pg
-- Read a nested value:
SELECT name, specs->>'switch' AS switch FROM products WHERE id = 101;

-- Containment — uses the GIN index, stays fast at scale:
SELECT name FROM products WHERE specs @> '{"braided": true}';

-- Does a key exist?
SELECT name FROM products WHERE specs ? 'pages';

-- Update one key inside the document:
UPDATE products SET specs = specs || '{"warranty_months": 12}' WHERE id = 101;
```

**Verdict:** Postgres treats JSON as a first-class citizen. You can build a semi-schemaless column inside a fully relational table and still index/query it properly. This is the sweet spot for "mostly structured, some flexible fields."

---

## MySQL — JSON works, indexing needs a workaround

MySQL has a `JSON` type with a full function set:

```sql
-- make mysql
SELECT name, specs->>'$.switch' AS switch FROM products WHERE id = 101;
SELECT name FROM products WHERE JSON_EXTRACT(specs, '$.braided') = true;   -- full scan
```

To index a JSON path you extract it into a **generated column** and index that:

```sql
ALTER TABLE products
  ADD COLUMN braided BOOL AS (JSON_EXTRACT(specs, '$.braided')) STORED,
  ADD INDEX (braided);
```

*(The seed keeps MySQL's model plain relational — no JSON column — precisely because JSON is where it's weaker; add the above yourself to experiment.)*

**Verdict:** capable, but JSON is a convenience feature, not a querying powerhouse. If you index inside JSON a lot, you'll wish you were on Postgres.

---

## MongoDB — the whole database *is* JSON

There's no "JSON column" because every document is already a JSON (BSON) tree. Querying inside is the native, primary mode:

```js
// make mongo
db.products.find({ 'specs.braided': true })          // dot-path, indexable
db.products.find({ 'specs.lengthM': { $gte: 1 } })
db.products.createIndex({ 'specs.braided': 1 })      // index any nested field
db.products.updateOne({ _id: 101 }, { $set: { 'specs.warrantyMonths': 12 } })
```

**Verdict:** if your data is fundamentally document-shaped and JSON querying is the main event, this is what Mongo is *for*. The cost is everything in [doc 02](02-relational-vs-nosql.md) — weaker cross-entity integrity and joins.

---

## Redis — JSON only via a module

Core Redis has no JSON type; you'd store JSON as an opaque string (no querying) or shred it into a hash. The **RedisJSON** module (in Redis Stack) adds a real JSON type with path access:

```
JSON.SET product:101 $ '{"switch":"brown","layout":"60%"}'
JSON.GET product:101 $.switch
```

*(Not enabled in this repo's plain `redis:7` image.)*

**Verdict:** JSON is bolted on, not core. Redis is about data structures and speed, not document querying.

---

## Cassandra — no JSON type; it's for shaping, not storing

CQL has no native JSON column. You can *accept* JSON as a convenience on insert/select:

```sql
-- make cassandra
INSERT INTO products JSON '{"id":105,"name":"Mousepad","category":"Electronics","price":300,"stock":40}';
SELECT JSON * FROM products WHERE id = 105;
```

…but that just maps JSON onto the fixed columns — you can't query *inside* an arbitrary JSON blob. For structured nested data you use UDTs (like the `line_item` type in the seed), not JSON documents.

**Verdict:** JSON is an I/O format here, not a data model.

---

## Summary

| Engine | JSON storage | Query inside? | Index inside? | JSON is… |
|---|---|---|---|---|
| **PostgreSQL** | `JSONB` (native) | ✅ rich operators | ✅ GIN | a first-class feature |
| **MySQL** | `JSON` (native) | ✅ functions | ⚠️ via generated column | a convenience |
| **MongoDB** | every document | ✅ native | ✅ any path | the entire model |
| **Redis** | module only | ⚠️ RedisJSON | ⚠️ RediSearch | an add-on |
| **Cassandra** | none (I/O helper) | ❌ | ❌ | just a format |

**Takeaway:** if you want "relational rows *plus* a flexible JSON field I can actually query," **Postgres JSONB** is the standout. If your data is JSON *all the way down*, that's **MongoDB**. MySQL's JSON is fine for storing blobs you rarely filter on.
