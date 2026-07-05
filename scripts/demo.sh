#!/usr/bin/env bash
# The SAME business question — "show user 1's orders with line items" — asked of
# all five engines back to back, so you can eyeball how differently each one gets
# there. Run with:  make demo   (after  make seed)
set -euo pipefail

hr() { printf '\n\033[1;36m===== %s =====\033[0m\n' "$1"; }

hr "MySQL — a 3-table JOIN"
docker exec -i dbc-mysql mysql -uroot -proot shop -t <<'SQL'
SELECT o.id AS order_id, o.status, p.name AS product, oi.quantity,
       (p.price * oi.quantity) AS line_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.user_id = 1
ORDER BY o.created_at, p.name;
SQL

hr "PostgreSQL — same JOIN (portable SQL)"
docker exec -i dbc-postgres psql -U postgres -d shop <<'SQL'
SELECT o.id AS order_id, o.status, p.name AS product, oi.quantity,
       (p.price * oi.quantity) AS line_total
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
JOIN products p     ON p.id = oi.product_id
WHERE o.user_id = 1
ORDER BY o.created_at, p.name;
SQL

hr "MongoDB — no join: items are embedded in each order"
docker exec dbc-mongo mongosh --quiet shop --eval '
db.orders.find({ userId: 1 }, { _id: 1, status: 1, items: 1 }).forEach(o => {
  o.items.forEach(it =>
    print(`order ${o._id}  ${o.status}  ${it.name}  x${it.quantity}  = ${it.price * it.quantity}`));
});'

hr "Redis — no query engine: you navigate keys you designed up front"
docker exec -i dbc-redis sh -c '
for oid in $(redis-cli ZREVRANGE user:1:orders 0 -1); do
  status=$(redis-cli HGET order:$oid status)
  redis-cli HGETALL order:$oid:items | paste - - | while read pid qty; do
    name=$(redis-cli HGET product:$pid name)
    price=$(redis-cli HGET product:$pid price)
    echo "order $oid  $status  $name  x$qty  = $((price * qty))"
  done
done'

hr "Cassandra — one partition read, items already embedded + sorted"
docker exec -i dbc-cassandra cqlsh -k shop <<'CQL'
SELECT order_id, status, items FROM orders_by_user WHERE user_id = 1;
CQL

echo
echo "Same answer, five very different paths. See docs/examples for the walk-through."
