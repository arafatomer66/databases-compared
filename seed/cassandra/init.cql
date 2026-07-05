-- Cassandra 5 seed — wide-column model. Loaded by `make seed` once the node is up.
--
-- The golden rule of Cassandra: MODEL TABLES AROUND QUERIES, not entities. There
-- are no joins and no ad-hoc WHERE clauses. If you need to read the data two ways,
-- you store it twice, in two tables with two different partition keys. The primary
-- key is (partition_key, clustering_columns): the partition decides which node
-- holds the row, the clustering columns decide the sort order within it.

CREATE KEYSPACE IF NOT EXISTS shop
  WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1};

USE shop;

-- Query 1: "get a user by id"
CREATE TABLE users (
  id         int PRIMARY KEY,
  name       text,
  email      text,
  city       text,
  tags       set<text>
);

-- Query 2: "get a product by id"
CREATE TABLE products (
  id       int PRIMARY KEY,
  name     text,
  category text,
  price    decimal,
  stock    int
);

-- Query 3: "list a user's orders, newest first".
-- Partition by user_id (all of one user's orders live together), cluster by
-- created_at DESC so they come back already sorted. Items are a frozen UDT list
-- embedded in the row — Cassandra's answer to the join table.
CREATE TYPE line_item (product_id int, name text, price decimal, quantity int);

CREATE TABLE orders_by_user (
  user_id    int,
  created_at timestamp,
  order_id   int,
  status     text,
  items      list<frozen<line_item>>,
  PRIMARY KEY (user_id, created_at, order_id)
) WITH CLUSTERING ORDER BY (created_at DESC);

INSERT INTO users (id, name, email, city, tags) VALUES (1, 'Ayesha Rahman', 'ayesha@example.com', 'Dhaka', {'vip','early-adopter'});
INSERT INTO users (id, name, email, city, tags) VALUES (2, 'Karim Hossain', 'karim@example.com', 'Chittagong', {'wholesale'});
INSERT INTO users (id, name, email, city, tags) VALUES (3, 'Nadia Islam', 'nadia@example.com', 'Sylhet', {});

INSERT INTO products (id, name, category, price, stock) VALUES (101, 'Mechanical Keyboard', 'Electronics', 4500, 12);
INSERT INTO products (id, name, category, price, stock) VALUES (102, 'USB-C Cable', 'Electronics', 350, 200);
INSERT INTO products (id, name, category, price, stock) VALUES (103, 'Notebook', 'Stationery', 120, 500);
INSERT INTO products (id, name, category, price, stock) VALUES (104, 'Coffee Mug', 'Kitchen', 450, 80);

INSERT INTO orders_by_user (user_id, created_at, order_id, status, items) VALUES
  (1, '2026-06-01 10:00:00', 1001, 'shipped',
   [{product_id:101, name:'Mechanical Keyboard', price:4500, quantity:1},
    {product_id:102, name:'USB-C Cable', price:350, quantity:2}]);

INSERT INTO orders_by_user (user_id, created_at, order_id, status, items) VALUES
  (1, '2026-06-15 14:30:00', 1002, 'delivered',
   [{product_id:103, name:'Notebook', price:120, quantity:3}]);

INSERT INTO orders_by_user (user_id, created_at, order_id, status, items) VALUES
  (2, '2026-06-20 09:15:00', 1003, 'pending',
   [{product_id:104, name:'Coffee Mug', price:450, quantity:1},
    {product_id:102, name:'USB-C Cable', price:350, quantity:1}]);
