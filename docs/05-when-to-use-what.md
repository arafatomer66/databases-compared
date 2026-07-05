# When to use what

A decision guide. Start at the top; stop at the first honest "yes."

---

## The 30-second decision tree

```
Is the data relational (entities with relationships) and correctness critical?
│  (orders, payments, users, inventory, bookings…)
├─ YES → Relational SQL.
│        ├─ Want richest types / JSON querying / room to grow / strict correctness?  → PostgreSQL
│        └─ Want simplest, most familiar, or need Vitess-style sharding?             → MySQL
│
└─ NO / not only →
     ├─ Is it a caching / session / rate-limit / leaderboard / queue job,
     │  where latency is THE feature?                                → Redis (alongside your SQL DB)
     │
     ├─ Is the data naturally document-shaped, read as whole objects,
     │  with a flexible/evolving schema?                             → MongoDB
     │
     └─ Do you have massive write volume, always-on, multi-region,
        with well-known access patterns?                            → Cassandra
```

Most production systems answer **"yes" more than once** — that's fine. See "polyglot" below.

---

## Pick-by-scenario cheat sheet

| You're building… | Start with | Why |
|---|---|---|
| SaaS app, e-commerce, marketplace | **PostgreSQL** | Relationships + transactions + can grow into JSON/geo/search |
| WordPress / CMS / classic PHP app | **MySQL** | Ecosystem default, simple, battle-tested |
| Bank ledger, payments, inventory | **PostgreSQL / MySQL** | ACID is non-negotiable |
| Cache / sessions / rate limiting | **Redis** | In-memory, TTLs, atomic counters |
| Real-time leaderboard / feed counts | **Redis** (sorted sets) | Ranked reads in O(log n), instant |
| Product catalog with varied attributes | **MongoDB** or **PG JSONB** | Flexible per-item fields |
| CMS with deeply nested content | **MongoDB** | Document = the content tree |
| Chat / messaging at scale | **Cassandra** | Write-heavy, partition by conversation |
| IoT / telemetry / time-series | **Cassandra** or TimescaleDB(PG) | Huge write throughput |
| Analytics on structured data | **PostgreSQL** | Window funcs, CTEs, rich SQL |
| AI / semantic search | **PostgreSQL + pgvector** | Vectors next to your relational data |
| Geospatial (maps, "near me") | **PostgreSQL + PostGIS** | Best-in-class geo |

---

## Common mistakes

**"NoSQL is newer, so it's better / more scalable."**
No. NoSQL trades guarantees for scale you probably don't have yet. A single Postgres box handles far more than most apps will ever need. Reach for NoSQL for a *reason*, not for fashion.

**"We'll use MongoDB so we don't need a schema."**
You always have a schema — the only question is whether it's enforced by the database or left implicit in your application code (where it drifts). Flexibility is a real benefit; "no schema" is a myth.

**"Redis is our database."**
Redis is usually a *layer*, not a system of record. It's memory-first; treat it as a cache/accelerator in front of a durable store unless you've deliberately configured persistence and accepted the trade-offs.

**"Let's use Cassandra to be web-scale."**
Cassandra makes you pay its modeling tax (query-first tables, no joins, eventual consistency) up front. If you don't have the scale problem it solves, you get the costs without the benefit. Premature Cassandra is a classic over-engineering trap.

**"MySQL vs Postgres — pick whichever, they're the same."**
For a trivial CRUD app, roughly true. But the moment you need JSON querying, arrays, geospatial, full-text, vectors, or strict correctness, Postgres pulls ahead. Choosing MySQL for a data-rich app can mean a painful migration later.

---

## The polyglot reality

Mature systems rarely use one database. A very common, sane stack:

```
PostgreSQL   → source of truth: users, orders, payments (ACID, relationships)
Redis        → cache, sessions, rate limits, real-time counters
Elasticsearch→ full-text / faceted search  (or Postgres FTS to start)
S3 / blob    → files, images
(Cassandra / Mongo → only the one workload that genuinely needs it)
```

The skill isn't picking *the* database — it's knowing which tool each job wants, and keeping the number of them as small as the problem allows. **Start with one relational database. Add a second store only when you can name the specific limitation you're hitting.**

---

## TL;DR

- **Default to relational (Postgres, or MySQL).** It's the safest, most flexible starting point for most software.
- **Postgres over MySQL** for new, data-rich projects; **MySQL** for simplicity or its specific ecosystem.
- **Add Redis** the moment you need caching, sessions, or real-time counters.
- **Add MongoDB** when the domain is truly document-shaped and schema-flexible.
- **Add Cassandra** only when you have proven write-scale/availability needs.
- **Be polyglot on purpose, not by accident.**
