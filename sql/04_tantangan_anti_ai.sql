-- ============================================================================
-- 04_tantangan_anti_ai.sql
-- BAB XII. Tantangan Mandiri Anti-AI (SC-12, T-1 s.d. T-7)
-- Kelompok 04
-- Driver    : Rian Saputera (NIM 250702011 | D = 11 | Inisial = RS | Kota = Tangerang)
-- Navigator : Wahyu Miftahul Huda (NIM 250702020 | N = 20)
-- Parameter : HARGA_UNIK = 260000 | STOK_UNIK = 8 | QTY_UNIK = 4
-- ============================================================================

USE ecommerce_lab;

-- ============================================================================
-- Langkah 0 — Suntik Data Unik Kelompok (SC-12)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- 1. Sisipkan pelanggan baru
INSERT INTO customers (name, email, phone, city)
VALUES ('Kelompok 04 - RS', 'k04@lab.local', NULL, 'Tangerang');
SET @cust_k04 = LAST_INSERT_ID();

-- 2. Sisipkan produk baru pada kategori Aksesoris (category_id = 5)
INSERT INTO products (category_id, product_name, description, price, stock)
VALUES (5, 'Kit Praktikum K04', 'Kit praktikum khusus Kelompok 04', 260000, 8);
SET @prod_k04 = LAST_INSERT_ID();

-- 3. Buat transaksi pesanan baru (COMPLETED, NOW()) beserta 2 rincian item
INSERT INTO orders (customer_id, order_date, status)
VALUES (@cust_k04, NOW(), 'COMPLETED');
SET @order_k04 = LAST_INSERT_ID();

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(@order_k04, @prod_k04, 4, 260000),
(@order_k04, 2, 1, 150000);

-- 4. Tambahkan pembayaran PAID via QRIS dengan reduksi Rp10.000
-- Total tagihan sebenarnya: (4 * 260000) + (1 * 150000) = 1.190.000
-- Nominal payment direduksi Rp10.000 = 1.180.000
INSERT INTO payments (order_id, payment_method, amount, payment_status, paid_at)
VALUES (@order_k04, 'QRIS', 1180000, 'PAID', NOW());

-- 5. Verifikasi 4 data mutasi Langkah 0
SELECT customer_id, name, email, phone, city FROM customers WHERE customer_id = @cust_k04;
SELECT product_id, category_id, product_name, price, stock FROM products WHERE product_id = @prod_k04;
SELECT o.order_id, o.customer_id, o.status, oi.item_id, oi.product_id, oi.quantity, oi.unit_price,
       (oi.quantity * oi.unit_price) AS subtotal
FROM orders AS o
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
WHERE o.order_id = @order_k04;
SELECT payment_id, order_id, payment_method, amount, payment_status, paid_at
FROM payments WHERE order_id = @order_k04;

-- ============================================================================
-- T-1 — Prediksi & Audit Ghost Customer (Before vs After)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Anti-Join: Menemukan pelanggan yang belum pernah bertransaksi (Ghost Customer)
SELECT c.customer_id, c.name, c.email, c.city
FROM customers AS c
LEFT JOIN orders AS o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- Bukti Terminasi INNER JOIN: Hana Aulia (customer_id = 8) tereliminasi
SELECT c.customer_id, c.name, COUNT(o.order_id) AS jumlah_pesanan
FROM customers AS c
INNER JOIN orders AS o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name
ORDER BY c.customer_id;

-- ============================================================================
-- T-2 — Anomali Duplikasi Agregasi Finansial (The Revenue Duplication Bug)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- 1. Query keliru akibat multiplikasi baris order_items (The Revenue Duplication Bug)
SELECT SUM(pay.amount) AS total_revenue
FROM payments AS pay
INNER JOIN orders AS o ON pay.order_id = o.order_id
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
WHERE pay.payment_status = 'PAID' AND o.status = 'COMPLETED';

-- 2. Query perbaikan: Pendapatan bersih riil langsung pada granularitas orders x payments
SELECT SUM(pay.amount) AS pendapatan_bersih_riil,
       COUNT(*) AS total_transaksi_paid
FROM payments AS pay
INNER JOIN orders AS o ON pay.order_id = o.order_id
WHERE pay.payment_status = 'PAID' AND o.status = 'COMPLETED';

-- 3. Pembuktian mengapa SUM(DISTINCT pay.amount) tidak valid pada skala produksi
SELECT SUM(DISTINCT pay.amount) AS total_sum_distinct_keliru
FROM payments AS pay
INNER JOIN orders AS o ON pay.order_id = o.order_id
WHERE pay.payment_status = 'PAID' AND o.status = 'COMPLETED';

SELECT pay.amount AS nominal_berulang,
       COUNT(*) AS frekuensi,
       GROUP_CONCAT(pay.order_id ORDER BY pay.order_id) AS daftar_order_id
FROM payments AS pay
WHERE pay.payment_status = 'PAID'
GROUP BY pay.amount
HAVING COUNT(*) > 1;

-- ============================================================================
-- T-3 — Deteksi Mismatch Pembayaran Kelompok Anda
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

SELECT o.order_id,
       c.name AS customer,
       SUM(oi.quantity * oi.unit_price) AS order_total,
       pay.amount AS payment_amount,
       SUM(oi.quantity * oi.unit_price) - IFNULL(pay.amount, 0) AS selisih,
       pay.payment_status,
       CASE
           WHEN pay.payment_id IS NULL THEN 'NO PAYMENT'
           WHEN pay.payment_status <> 'PAID' THEN 'NOT PAID'
           WHEN SUM(oi.quantity * oi.unit_price) <> pay.amount THEN 'MISMATCH'
           ELSE 'MATCH'
       END AS reconciliation_status
FROM orders AS o
INNER JOIN customers AS c ON o.customer_id = c.customer_id
INNER JOIN order_items AS oi ON o.order_id = oi.order_id
LEFT JOIN payments AS pay ON o.order_id = pay.order_id
GROUP BY o.order_id, c.name, pay.payment_id, pay.amount, pay.payment_status
HAVING reconciliation_status IN ('NO PAYMENT', 'NOT PAID', 'MISMATCH')
ORDER BY o.order_id;

-- ============================================================================
-- T-4 — Simulasi Pergeseran Nilai Katalog (Historical Price Drift)
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Kenaikan harga katalog sebesar +25% (260.000 -> 325.000)
UPDATE products
SET price = price * 1.25
WHERE product_name = 'Kit Praktikum K04';

-- Pembuktian Historical Price pada order_items.unit_price tetap terlindungi
SELECT o.order_id,
       c.name AS customer,
       p.product_id,
       p.product_name,
       p.price AS harga_katalog_baru,
       oi.unit_price AS harga_historis_lama,
       oi.quantity,
       (oi.quantity * oi.unit_price) AS subtotal_historis,
       (p.price - oi.unit_price) AS selisih_harga_katalog
FROM order_items AS oi
INNER JOIN orders AS o ON oi.order_id = o.order_id
INNER JOIN customers AS c ON o.customer_id = c.customer_id
INNER JOIN products AS p ON oi.product_id = p.product_id
WHERE p.product_name = 'Kit Praktikum K04';

-- ============================================================================
-- T-5 — Jebakan Evaluasi Predikat NOT IN Terhadap Nilai NULL
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Jebakan Three-Valued Logic: NOT IN (..., NULL) menghasilkan himpunan kosong (0 baris)
SELECT customer_id, name, phone
FROM customers
WHERE phone NOT IN ('08110001', NULL);

-- Query pembanding yang aman terhadap NULL
SELECT customer_id, name, phone
FROM customers
WHERE phone IS NULL OR phone <> '08110001';

-- ============================================================================
-- T-6 — Prioritas Pengadaan Persediaan & Segmentasi Stok Kritis
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Daftar produk berkategori kritis (stock <= 5 atau stok habis = 0)
SELECT p.product_id,
       c.category_name,
       p.product_name,
       p.stock,
       CASE
           WHEN p.stock = 0 THEN 'HABIS'
           WHEN p.stock <= 5 THEN 'KRITIS'
       END AS prioritas_pengadaan
FROM products AS p
INNER JOIN categories AS c ON p.category_id = c.category_id
WHERE p.stock <= 5
ORDER BY p.stock ASC, p.product_id ASC;

-- Verifikasi posisi stok produk Kit Praktikum K04 (STOK_UNIK = 8)
SELECT p.product_id, c.category_name, p.product_name, p.stock,
       CASE
           WHEN p.stock = 0 THEN 'HABIS'
           WHEN p.stock <= 5 THEN 'KRITIS'
           WHEN p.stock <= 20 THEN 'RENDAH'
           ELSE 'AMAN'
       END AS status_stok
FROM products AS p
INNER JOIN categories AS c ON p.category_id = c.category_id
WHERE p.product_name = 'Kit Praktikum K04';

-- ============================================================================
-- T-7 — Optimasi Evaluasi Rentang Waktu & Penelusuran Parsial Boolean
-- ============================================================================
SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;

-- Membuat indeks pada order_date untuk membuktikan perbedaan SARGable vs Non-SARGable
CREATE INDEX idx_order_date ON orders(order_date);

-- Perbandingan EXPLAIN: Non-SARGable (MONTH/YEAR) vs SARGable (Rentang Temporal)
EXPLAIN SELECT * FROM orders WHERE MONTH(order_date) = 12 AND YEAR(order_date) = 2026;
EXPLAIN SELECT * FROM orders WHERE order_date >= '2026-12-01' AND order_date < '2027-01-01';

-- Perbandingan Full-Text Boolean Mode (+laptop -tas) vs operator LIKE
SELECT product_id, product_name, description
FROM products
WHERE MATCH(product_name, description) AGAINST('+laptop -tas' IN BOOLEAN MODE);

SELECT product_id, product_name, description
FROM products
WHERE (product_name LIKE '%laptop%' OR description LIKE '%laptop%')
  AND product_name NOT LIKE '%tas%'
  AND (description IS NULL OR description NOT LIKE '%tas%');
