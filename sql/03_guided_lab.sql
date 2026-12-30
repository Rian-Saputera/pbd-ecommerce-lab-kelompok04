-- ============================================================================
-- 03_guided_lab.sql
-- Guided Lab: BAB IV s.d. BAB XI (SC-4 s.d. SC-11)
-- Kelompok 04 | Driver: Rian Saputera (250702011) | Navigator: Wahyu Miftahul Huda (250702020)
-- ============================================================================

USE ecommerce_lab;

-- ============================================================================
-- BAB IV. Data Retrieval, Filtering, dan DML Aman (SC-4)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Query retrieval predikatif
SELECT product_name AS nama_produk, price AS harga, stock AS stok
FROM products
WHERE (category_id = 1 OR category_id = 4) AND stock > 0
ORDER BY price DESC, product_id ASC
LIMIT 5;

SELECT * FROM customers WHERE city IN ('Bekasi', 'Jakarta');
SELECT * FROM products WHERE price BETWEEN 50000 AND 200000;
SELECT * FROM products WHERE product_name LIKE '%Laptop%';
SELECT * FROM customers WHERE phone IS NULL;
SELECT * FROM customers WHERE phone = NULL;

-- Eksperimen DML aman (entitas sementara)
INSERT INTO customers (name, email, city) VALUES ('Customer Testing', 'test@example.com', 'Bekasi');
SELECT LAST_INSERT_ID();
UPDATE customers SET city = 'Jakarta' WHERE email = 'test@example.com';
DELETE FROM customers WHERE email = 'test@example.com';
SELECT COUNT(*) FROM customers;

-- Latihan BAB IV:
-- 1. Perbandingan presedensi AND vs OR (tanpa tanda kurung vs dengan tanda kurung)
SELECT product_name AS nama_produk, category_id, price AS harga, stock AS stok
FROM products
WHERE category_id = 1 OR category_id = 4 AND stock > 0
ORDER BY price DESC, product_id ASC;

-- 2. Three-Valued Logic NULL (IS NULL vs = NULL)
SELECT customer_id, name, phone FROM customers WHERE phone IS NULL;
SELECT customer_id, name, phone FROM customers WHERE phone = NULL;

-- 3. 3 produk termurah dengan stock > 0 dan description IS NOT NULL
SELECT product_id, product_name, price, stock, description
FROM products
WHERE stock > 0 AND description IS NOT NULL
ORDER BY price ASC
LIMIT 3;

-- ============================================================================
-- BAB V. SQL Functions, CASE, dan IFNULL (SC-5)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

SELECT DISTINCT city FROM customers;
SELECT product_name, price, stock, price * stock AS inventory_value FROM products;
SELECT name, UPPER(name), LENGTH(name), CHAR_LENGTH(name), CONCAT(name, ' - ', city) FROM customers;
SELECT TRIM('  Belajar SQL  '), REPLACE('Belajar MySQL', 'MySQL', 'Database'), SUBSTRING('DATABASE ENGINEERING', 1, 8);
SELECT order_id, DATE_FORMAT(order_date, '%Y-%m') AS periode, DATEDIFF('2026-12-16', order_date) AS usia_hari FROM orders;

SELECT product_name, stock,
CASE
    WHEN stock = 0 THEN 'HABIS'
    WHEN stock <= 5 THEN 'KRITIS'
    WHEN stock <= 20 THEN 'RENDAH'
    ELSE 'AMAN'
END AS stock_status
FROM products;

SELECT name, IFNULL(phone, 'Belum Diisi') AS phone_display FROM customers;

-- Latihan BAB V:
-- 1. Pembuktian IFNULL() tidak mengubah data fisik di disk
SELECT name, phone FROM customers;

-- 2. Simulasi diskon 12% khusus kategori Elektronik (category_id = 1) dengan ROUND(..., 2)
SELECT product_id, product_name, price AS harga_awal,
       ROUND(price * 0.88, 2) AS harga_diskon_12_persen
FROM products
WHERE category_id = 1;

-- ============================================================================
-- BAB VI. Aggregate Function, GROUP BY, dan HAVING (SC-6)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

SELECT COUNT(*) AS total, COUNT(phone) AS with_phone, COUNT(DISTINCT city) AS cities FROM customers;
SELECT SUM(stock) AS total_stock, SUM(price * stock) AS inventory_value FROM products;
SELECT AVG(price) AS avg_price, MIN(price) AS min_price, MAX(price) AS max_price FROM products;

SELECT category_id, COUNT(*) AS total_products, AVG(price) AS avg_price
FROM products
WHERE stock > 0
GROUP BY category_id
HAVING AVG(price) > 100000;

-- Latihan BAB VI: Kota pelanggan dengan populasi > 1 orang, diurutkan DESC
SELECT city, COUNT(*) AS total_customers
FROM customers
GROUP BY city
HAVING COUNT(*) > 1
ORDER BY total_customers DESC;

-- ============================================================================
-- BAB VII. Relational Query dan JOIN (SC-7)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Query Relasional Melibatkan 6 Tabel
SELECT
    o.order_id, c.name AS customer, cat.category_name, p.product_name,
    oi.quantity, oi.unit_price, oi.quantity * oi.unit_price AS subtotal,
    o.status AS order_status, pay.payment_method, pay.payment_status
FROM orders AS o
INNER JOIN customers AS c ON o.customer_id = c.customer_id
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
INNER JOIN products AS p ON oi.product_id = p.product_id
INNER JOIN categories AS cat ON p.category_id = cat.category_id
LEFT JOIN payments AS pay ON o.order_id = pay.order_id
ORDER BY o.order_id, oi.item_id;

-- Deteksi Pelanggan Pasif (Ghost Customer) via Anti-Join
SELECT c.customer_id, c.name
FROM customers AS c
LEFT JOIN orders AS o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- Deteksi Produk Tidak Terjual
SELECT p.product_id, p.product_name
FROM products AS p
LEFT JOIN order_items AS oi ON p.product_id = oi.product_id
WHERE oi.item_id IS NULL;

-- Analisis Kombinatorik Cartesian (CROSS JOIN: 8 Pelanggan x 5 Kategori = 40 Baris)
SELECT COUNT(*) AS cross_rows FROM customers CROSS JOIN categories;

-- SELF JOIN: Pemetaan Pasangan Pelanggan Sekota Tanpa Duplikasi Simetris
SELECT c1.name AS customer_1, c2.name AS customer_2, c1.city
FROM customers AS c1
INNER JOIN customers AS c2
    ON c1.city = c2.city AND c1.customer_id < c2.customer_id;

-- ============================================================================
-- BAB VIII. Business Intelligence dan Rekonsiliasi Pembayaran (SC-8)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Laporan Agregasi Penjualan Bulanan
SELECT YEAR(o.order_date) AS tahun, MONTH(o.order_date) AS bulan,
       COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM orders AS o
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
INNER JOIN payments AS pay ON o.order_id = pay.order_id
WHERE o.status = 'COMPLETED' AND pay.payment_status = 'PAID'
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY tahun, bulan;

-- Audit Rekonsiliasi Finansial Transaksi
SELECT o.order_id, SUM(oi.quantity * oi.unit_price) AS order_total,
       pay.amount AS payment_amount, pay.payment_status,
       CASE
           WHEN pay.payment_id IS NULL THEN 'NO PAYMENT'
           WHEN pay.payment_status <> 'PAID' THEN 'NOT PAID'
           WHEN SUM(oi.quantity * oi.unit_price) <> pay.amount THEN 'MISMATCH'
           ELSE 'MATCH'
       END AS reconciliation_status
FROM orders AS o
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
LEFT JOIN payments AS pay ON o.order_id = pay.order_id
GROUP BY o.order_id, pay.payment_id, pay.amount, pay.payment_status;

-- ============================================================================
-- BAB IX. Pengujian Integritas Database & ALTER TABLE (SC-9)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- 1. Pelanggaran Batasan Keunikan (UNIQUE Constraint Violation - Expected ERROR 1062)
INSERT INTO customers (name, email, city) VALUES ('Ahmad Duplicate', 'ahmad@example.com', 'Bekasi');

-- 2. Pelanggaran Batasan Nilai Domain (CHECK Constraint Violation - Expected ERROR 3819)
INSERT INTO products (category_id, product_name, price, stock) VALUES (1, 'Produk Invalid', -10000, 10);
UPDATE products SET stock = -5 WHERE product_id = 1;

-- 3. Pelanggaran Referensi Asosiasi (FOREIGN KEY Constraint Violation - Expected ERROR 1452)
INSERT INTO orders (customer_id, status) VALUES (999, 'PENDING');

-- 4. Perlindungan Dependensi Baris (ON DELETE RESTRICT Violation - Expected ERROR 1451)
DELETE FROM customers WHERE customer_id = 1;

-- 5. Propagasi Penghapusan Berjenjang (ON DELETE CASCADE Verification)
START TRANSACTION;
INSERT INTO orders (customer_id, status) VALUES (8, 'PENDING');
SET @test_order_id = LAST_INSERT_ID();
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES (@test_order_id, 2, 1, 150000);
DELETE FROM orders WHERE order_id = @test_order_id;
SELECT * FROM order_items WHERE order_id = @test_order_id;
ROLLBACK;

-- 6. Modifikasi Skema Struktural via ALTER TABLE
ALTER TABLE customers ADD CONSTRAINT chk_customer_name CHECK (CHAR_LENGTH(TRIM(name)) > 0);

-- ============================================================================
-- BAB X. Index, EXPLAIN, dan Full-Text Search (SC-10)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Profiling Eksekusi Indeks Standar
SHOW INDEX FROM products;
EXPLAIN SELECT * FROM products WHERE product_name = 'Buku SQL';
CREATE INDEX idx_product_name ON products(product_name);
EXPLAIN SELECT * FROM products WHERE product_name = 'Buku SQL';
DROP INDEX idx_product_name ON products;

-- Analisis SARGable Indeks Komposit: Query Non-SARGable (A) vs Query SARGable (B)
CREATE INDEX idx_order_status_date ON orders(status, order_date);
EXPLAIN SELECT * FROM orders WHERE status = 'COMPLETED' AND MONTH(order_date) = 11 AND YEAR(order_date) = 2026;
EXPLAIN SELECT * FROM orders WHERE status = 'COMPLETED' AND order_date >= '2026-11-01' AND order_date < '2026-12-01';

-- Penelusuran Mesin Pencari Berbasis FULLTEXT INDEX
ALTER TABLE products ADD FULLTEXT INDEX idx_product_search (product_name, description);
SELECT product_name, description,
       MATCH(product_name, description) AGAINST('laptop' IN NATURAL LANGUAGE MODE) AS relevance_score
FROM products
WHERE MATCH(product_name, description) AGAINST('laptop' IN NATURAL LANGUAGE MODE)
ORDER BY relevance_score DESC;

SELECT product_name, description
FROM products
WHERE MATCH(product_name, description) AGAINST('+laptop -tas' IN BOOLEAN MODE);

-- ============================================================================
-- BAB XI. Transaction Management (SC-11)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

START TRANSACTION;
SELECT product_id, price, stock FROM products WHERE product_id = 2 FOR UPDATE;
INSERT INTO orders (customer_id, status) VALUES (8, 'PENDING');
SET @new_order_id = LAST_INSERT_ID();
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT @new_order_id, product_id, 2, price FROM products WHERE product_id = 2;
UPDATE products SET stock = stock - 2 WHERE product_id = 2 AND stock >= 2;
SELECT ROW_COUNT() AS updated_rows;
SELECT product_name, stock FROM products WHERE product_id = 2;
ROLLBACK;
SELECT product_name, stock FROM products WHERE product_id = 2;
