-- PostgreSQL 16 seed — same model as MySQL, but leaning on Postgres-native types.
-- Note the differences vs the MySQL file: SERIAL/IDENTITY, a real ENUM type via
-- CHECK, a TEXT[] array column, and a JSONB column. These have no MySQL equivalent
-- and are the heart of docs/01-mysql-vs-postgres.md.

CREATE TABLE users (
  id         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- SQL-standard identity
  name       TEXT NOT NULL,
  email      TEXT NOT NULL UNIQUE,
  city       TEXT,
  tags       TEXT[] DEFAULT '{}',          -- native array — no join table needed
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE products (
  id       INT PRIMARY KEY,
  name     TEXT NOT NULL,
  category TEXT,
  price    NUMERIC(10,2) NOT NULL,
  stock    INT NOT NULL DEFAULT 0,
  specs    JSONB DEFAULT '{}'              -- flexible attributes, indexable with GIN
);

CREATE TYPE order_status AS ENUM ('pending','shipped','delivered','cancelled');

CREATE TABLE orders (
  id         INT PRIMARY KEY,
  user_id    INT NOT NULL REFERENCES users(id),
  status     order_status DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE order_items (
  order_id   INT NOT NULL REFERENCES orders(id),
  product_id INT NOT NULL REFERENCES products(id),
  quantity   INT NOT NULL,
  PRIMARY KEY (order_id, product_id)
);

-- users.id is IDENTITY, so we let it auto-assign but pin the values we reference.
INSERT INTO users (name, email, city, tags) OVERRIDING SYSTEM VALUE VALUES
  ('Ayesha Rahman', 'ayesha@example.com', 'Dhaka',      ARRAY['vip','early-adopter']),
  ('Karim Hossain', 'karim@example.com',  'Chittagong', ARRAY['wholesale']),
  ('Nadia Islam',   'nadia@example.com',  'Sylhet',     ARRAY[]::TEXT[]);

INSERT INTO products (id, name, category, price, stock, specs) VALUES
  (101, 'Mechanical Keyboard', 'Electronics', 4500.00, 12,  '{"switch":"brown","layout":"60%"}'),
  (102, 'USB-C Cable',         'Electronics',  350.00, 200, '{"length_m":1.5,"braided":true}'),
  (103, 'Notebook',            'Stationery',   120.00, 500, '{"pages":200,"ruled":true}'),
  (104, 'Coffee Mug',          'Kitchen',      450.00, 80,  '{"volume_ml":350}');

INSERT INTO orders (id, user_id, status, created_at) VALUES
  (1001, 1, 'shipped',   '2026-06-01 10:00:00+06'),
  (1002, 1, 'delivered', '2026-06-15 14:30:00+06'),
  (1003, 2, 'pending',   '2026-06-20 09:15:00+06');

INSERT INTO order_items (order_id, product_id, quantity) VALUES
  (1001, 101, 1),
  (1001, 102, 2),
  (1002, 103, 3),
  (1003, 104, 1),
  (1003, 102, 1);

-- A GIN index makes containment queries on JSONB fast (see docs/03).
CREATE INDEX idx_products_specs ON products USING GIN (specs);
