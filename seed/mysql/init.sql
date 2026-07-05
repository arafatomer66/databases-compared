-- MySQL 8 seed — classic normalized relational model.
-- Runs automatically on first container boot.

CREATE TABLE users (
  id         INT PRIMARY KEY AUTO_INCREMENT,
  name       VARCHAR(100) NOT NULL,
  email      VARCHAR(255) NOT NULL UNIQUE,
  city       VARCHAR(100),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE products (
  id       INT PRIMARY KEY AUTO_INCREMENT,
  name     VARCHAR(150) NOT NULL,
  category VARCHAR(80),
  price    DECIMAL(10,2) NOT NULL,   -- BDT
  stock    INT NOT NULL DEFAULT 0
) ENGINE=InnoDB;

CREATE TABLE orders (
  id         INT PRIMARY KEY AUTO_INCREMENT,
  user_id    INT NOT NULL,
  status     ENUM('pending','shipped','delivered','cancelled') DEFAULT 'pending',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- The join table that models a many-to-many between orders and products.
CREATE TABLE order_items (
  order_id   INT NOT NULL,
  product_id INT NOT NULL,
  quantity   INT NOT NULL,
  PRIMARY KEY (order_id, product_id),
  FOREIGN KEY (order_id)   REFERENCES orders(id),
  FOREIGN KEY (product_id) REFERENCES products(id)
) ENGINE=InnoDB;

INSERT INTO users (id, name, email, city) VALUES
  (1, 'Ayesha Rahman', 'ayesha@example.com', 'Dhaka'),
  (2, 'Karim Hossain', 'karim@example.com',  'Chittagong'),
  (3, 'Nadia Islam',   'nadia@example.com',  'Sylhet');

INSERT INTO products (id, name, category, price, stock) VALUES
  (101, 'Mechanical Keyboard', 'Electronics', 4500.00, 12),
  (102, 'USB-C Cable',         'Electronics',  350.00, 200),
  (103, 'Notebook',            'Stationery',   120.00, 500),
  (104, 'Coffee Mug',          'Kitchen',      450.00, 80);

INSERT INTO orders (id, user_id, status, created_at) VALUES
  (1001, 1, 'shipped',   '2026-06-01 10:00:00'),
  (1002, 1, 'delivered', '2026-06-15 14:30:00'),
  (1003, 2, 'pending',   '2026-06-20 09:15:00');

INSERT INTO order_items (order_id, product_id, quantity) VALUES
  (1001, 101, 1),
  (1001, 102, 2),
  (1002, 103, 3),
  (1003, 104, 1),
  (1003, 102, 1);
