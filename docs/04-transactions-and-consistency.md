# Transactions & consistency

This is where the SQL/NoSQL divide bites hardest in production. The question: **if two things must both happen (or neither), can the database guarantee it?**

---

## ACID — the relational guarantee

Relational databases give you **ACID** transactions:

- **A**tomicity — all statements commit or none do.
- **C**onsistency — constraints (FKs, uniques, checks) always hold.
- **I**solation — concurrent transactions don't corrupt each other.
- **D**urability — once committed, it survives a crash.

The classic example — moving stock and recording a sale must both succeed:

```sql
-- make pg  (identical in MySQL)
BEGIN;
  UPDATE products SET stock = stock - 1 WHERE id = 101 AND stock > 0;
  INSERT INTO orders (id, user_id, status) VALUES (2001, 1, 'pending');
  INSERT INTO order_items (order_id, product_id, quantity) VALUES (2001, 101, 1);
COMMIT;   -- all three, or (on ROLLBACK / crash) none
```

If the insert fails, the stock decrement is rolled back too. **You never sell inventory you didn't record.** Both MySQL (InnoDB) and Postgres do this across any number of rows and tables, always. This is the single biggest reason to default to relational for anything involving money, inventory, or bookings.

---

## The NoSQL spectrum

NoSQL databases traded some of ACID for scale/availability. Where each lands:

### MongoDB — atomic per document, transactions across documents (with cost)
A single document update is **always atomic** — which is exactly why embedding items in an order is powerful: updating the whole order is one atomic write, no transaction needed.

```js
// Atomic: the entire order document updates as one unit.
db.orders.updateOne({ _id: 1001 }, { $set: { status: 'delivered' } });
```

Since 4.0 Mongo also supports **multi-document ACID transactions**, but they carry overhead and are a sign you might be fighting the document model:

```js
const s = db.getMongo().startSession();
s.startTransaction();
// ...multiple updates across collections...
s.commitTransaction();
```

**Takeaway:** model so that "one business action = one document" and you rarely need transactions. When you do, they exist.

### Redis — atomic commands, limited transactions
Every single Redis command is atomic (it's single-threaded). For "several commands as a unit" there's `MULTI/EXEC` and Lua scripts — but **no rollback**: `MULTI` queues commands and runs them without interruption; it does not undo on error like SQL.

```
MULTI
  DECR product:101:stock
  LPUSH orders 2001
EXEC          # runs atomically, but a logical error won't auto-rollback
```

**Takeaway:** atomicity yes, true transactional rollback no. Fine for counters/queues, not for financial invariants.

### Cassandra — eventual consistency by default
Cassandra's headline trade is **availability over consistency** (AP in CAP terms). By default a write is acknowledged before every replica has it, so a read *right after* might see stale data. You **tune** this per query with consistency levels:

```sql
-- Demand a quorum of replicas agree (stronger, slower):
CONSISTENCY QUORUM;
SELECT * FROM orders_by_user WHERE user_id = 1;
```

It offers **lightweight transactions** (`IF NOT EXISTS`, compare-and-set) via Paxos for the rare case you need it — but they're expensive and not general-purpose.

```sql
INSERT INTO users (id, name, email) VALUES (4, 'Test', 't@x.com') IF NOT EXISTS;
```

**Takeaway:** Cassandra assumes you can tolerate eventual consistency in exchange for always-on writes at scale. Don't build a bank ledger on it.

---

## CAP theorem, briefly

Under a network partition a distributed database can be **C**onsistent *or* **A**vailable, not both:

- **Cassandra** chooses **AP** — stays up, may serve stale reads.
- **MongoDB** leans **CP** — the primary steps down during a partition rather than serve conflicting writes.
- **Single-node MySQL/Postgres** sidestep CAP (no partition within one node); their *replication* setups then make the same trade-offs.

CAP is about *distributed* behavior. It's why "just scale horizontally" isn't free: horizontal scale forces the consistency/availability choice that a single relational node never had to make.

---

## Summary

| Engine | Transaction scope | Consistency default | Rollback? |
|---|---|---|---|
| **PostgreSQL** | Full ACID, any rows/tables | Strong | ✅ |
| **MySQL (InnoDB)** | Full ACID, any rows/tables | Strong | ✅ |
| **MongoDB** | Atomic per doc; multi-doc ACID available | Strong on primary | ✅ (within tx) |
| **Redis** | Atomic per command; MULTI/Lua | Strong (single-threaded) | ❌ no rollback |
| **Cassandra** | Per-partition; LWT for CAS | **Eventual** (tunable) | ❌ |

**The rule:** if correctness under concurrency is non-negotiable — money, stock, seats, votes — start relational. Adopt a NoSQL store for the parts of the system where you can *articulate* why weaker guarantees are acceptable.
