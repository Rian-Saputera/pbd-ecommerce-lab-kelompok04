# Praktikum Perancangan Basis Data — Relational Database Engineering with MySQL

Repositori resmi **Kelompok 04** untuk praktikum **Perancangan Basis Data (E-Commerce Order Management System)** pada Program Studi Teknologi Informasi, Universitas Yarsi Pratama.

---

## 1. Identitas Kelompok & Parameter Personalisasi

### Anggota Kelompok & Alokasi Peran
- **Nomor Kelompok (`K`)**: `04`
- **Anggota 1 (Driver Awal Menit 00–60 / Navigator Menit 60–120)**: `Rian Saputera` — NIM `250702011` (`Inisial: RS`, `Kota: Tangerang`)
- **Anggota 2 (Navigator Awal Menit 00–60 / Driver Menit 60–120)**: `Wahyu Miftahul Huda` — NIM `250702020`

### Tabel Parameter Terhitung (BAB I.4)

| Simbol | Definisi Parameter | Rumus / Asal | Nilai Riil Kelompok 04 |
| :--- | :--- | :--- | :--- |
| `K` | Nomor Kelompok | Identitas Kelompok | `04` |
| `D` | 2 Digit Terakhir NIM Driver | `250702011` | `11` |
| `N` | 2 Digit Terakhir NIM Navigator | `250702020` | `20` |
| `HARGA_UNIK` | Harga satuan produk unik | `(D + 15) * 10000` | `260000` (Rp260.000) |
| `STOK_UNIK` | Stok awal produk unik | `(N MOD 15) + 3` | `8` (8 unit) |
| `QTY_UNIK` | Kuantitas pembelian produk unik | `(D MOD 3) + 2` | `4` (4 unit) |

---

## 2. Spesifikasi Lingkungan Eksekusi

- **DBMS Engine**: `MySQL Community Server 8.4.9 (GPL)` (`InnoDB`, Charset `utf8mb4`, Collation `utf8mb4_unicode_ci`)
- **Sistem Operasi**: `Microsoft Windows 11`
- **Antarmuka Eksekusi**: `Windows Command Prompt` & `MySQL Command Line Client (mysql -u root -p)` (tanpa GUI)
- **Repositori GitHub Resmi**: [https://github.com/Rian-Saputera/pbd-ecommerce-lab-kelompok04](https://github.com/Rian-Saputera/pbd-ecommerce-lab-kelompok04)
- **Watermark Terminal**:
  ```sql
  SELECT 'KELOMPOK_04 | 250702011 - 250702020' AS identitas, NOW() AS waktu;
  ```

---

## 3. Struktur Repositori

```text
pbd-ecommerce-lab-kelompok04/
├── README.md
├── sql/
│   ├── 01_schema_ddl.sql
│   ├── 02_seed_data.sql
│   ├── 03_guided_lab.sql
│   └── 04_tantangan_anti_ai.sql
├── screenshots/
│   ├── SC-1.png ... SC-12.png
│   └── T-1.png ... T-7.png
└── laporan/
    └── Laporan_Kelompok04.pdf
```

---

## 4. Ringkasan Hasil Tantangan Mandiri Anti-AI (T-1 s.d. T-7)

| Kode | Topik Tantangan | Hasil Eksekusi & Perbandingan Angka Kelompok 04 |
| :--- | :--- | :--- |
| **SC-12** | Suntik Data Unik Kelompok (Langkah 0) | Pelanggan `customer_id = 11` (`Kelompok 04 - RS`, `k04@lab.local`, `Tangerang`), Produk `product_id = 13` (`Kit Praktikum K04`, Rp260.000, stok 8), Pesanan `order_id = 14` (`COMPLETED`, tagihan `4×260.000 + 1×150.000 = Rp1.190.000`), Pembayaran `payment_id = 10` (`QRIS`, `PAID`, direduksi Rp10.000 menjadi `Rp1.180.000`). |
| **T-1** | Prediksi & Audit Ghost Customer | **Prediksi: 1 pelanggan** (`Hana Aulia`, `customer_id = 8`). `LEFT JOIN ... WHERE o.order_id IS NULL` menemukan tepat **1 baris** (`Hana Aulia`). Pada `INNER JOIN orders`, `Hana Aulia` tereliminasi karena terminasi inner join hanya mempertahankan pasangan dengan `c.customer_id = o.customer_id` yang cocok. |
| **T-2** | The Revenue Duplication Bug | **Angka Keliru**: `Rp25.150.000` (`25150000.00`) vs **Pendapatan Riil**: `Rp12.575.000` (`12575000.00`) dari 8 pesanan `COMPLETED & PAID`. Setiap pesanan memiliki 2 item di `order_items` sehingga join menyebabkan duplikasi 2× (`12.575.000 × 2`). `SUM(DISTINCT pay.amount)` juga **keliru** menghasilkan `Rp12.200.000` (meleset Rp375.000) karena nominal `375000.00` muncul 2 kali pada `order_id = 3` dan `10`. |
| **T-3** | Deteksi Mismatch Pembayaran | Terdeteksi 4 transaksi anomali: `order_id = 4` (`NOT PAID` / `FAILED`), `order_id = 6` (`NOT PAID` / `UNPAID`), `order_id = 9` (`NO PAYMENT`), dan transaksi kelompok `order_id = 14` (`Kelompok 04 - RS`) terisolasi sebagai **`MISMATCH`** (`order_total = 1.190.000`, `payment_amount = 1.180.000`, selisih tepat **`Rp10.000`**). |
| **T-4** | Historical Price Drift (+25%) | Setelah `UPDATE products SET price = price * 1.25`, harga katalog `Kit Praktikum K04` naik menjadi **`Rp325.000`** (`325000.00`), sedangkan `order_items.unit_price` pada `order_id = 14` tetap terjaga di **`Rp260.000`** (`260000.00`, subtotal historis `Rp1.040.000`). |
| **T-5** | Jebakan `NOT IN (..., NULL)` | **Prediksi: 0 baris (`Empty set`)**. Terbukti `WHERE phone NOT IN ('08110001', NULL)` menghasilkan `Empty set` karena dalam Three-Valued Logic SQL, `phone <> NULL` selalu bernilai `UNKNOWN`, sehingga `TRUE AND UNKNOWN = UNKNOWN` dan tidak ada baris yang lolos `WHERE`. Query pembanding aman (`IS NULL OR phone <> '08110001'`) mengembalikan **8 baris**. |
| **T-6** | Segmentasi Stok Kritis (`<= 5`) | Daftar kritis (`stock <= 5`): `Teh Hijau` (`0` / `HABIS`), `Headset Gaming` (`0` / `HABIS`), `Tas Laptop` (`5` / `KRITIS`). **`Kit Praktikum K04` tidak muncul (`Tidak`)** karena `STOK_UNIK = 8 > 5` (kategori `RENDAH`). |
| **T-7** | Optimasi Rentang Waktu & Boolean FTS | `EXPLAIN` filter Desember 2026: `MONTH(order_date)=12 AND YEAR(order_date)=2026` menghasilkan **`type: ALL`** (`key: NULL`, `rows: 12`), sedangkan rentang temporal `>= '2026-12-01' AND < '2027-01-01'` menghasilkan **`type: range`** (`key: idx_order_date`, `key_len: 5`, `rows: 3`). Pencarian `MATCH() ... AGAINST('+laptop -tas' IN BOOLEAN MODE)` dan pola `LIKE` sama-sama mengembalikan `Laptop Pro`, dengan keunggulan indeks `FULLTEXT` tanpa full table scan. |

---

## 5. Galeri Verifikasi Terminal

### A. Guided Lab (SC-1 s.d. SC-11)

#### SC-1 — Inisialisasi Terminal, Versi MySQL 8.4.9, & Database `ecommerce_lab`
![SC-1](screenshots/SC-1.png)

#### SC-2 — Verifikasi 6 Tabel Utama & `DESCRIBE`
![SC-2](screenshots/SC-2.png)

#### SC-3 — Validasi Kardinalitas Dataset Awal via `UNION ALL` (8, 5, 12, 10, 17, 9)
![SC-3](screenshots/SC-3.png)

#### SC-4 — Presedensi Operator Logika, Three-Valued Logic `NULL`, DML Aman, & 3 Produk Termurah
![SC-4](screenshots/SC-4.png)

#### SC-5 — `CASE`, Non-Destructive `IFNULL()`, & Simulasi Diskon 12% Elektronik
![SC-5](screenshots/SC-5.png)

#### SC-6 — Agregasi, `WHERE` + `GROUP BY` + `HAVING`, & Kota Populasi > 1
![SC-6](screenshots/SC-6.png)

#### SC-7 — JOIN 6 Tabel, Anti-Join, `CROSS JOIN` (40 Baris), & `SELF JOIN`
![SC-7](screenshots/SC-7.png)

#### SC-8 — Dashboard Penjualan Bulanan (Rp11.395.000 / 7 Pesanan) & Rekonsiliasi Awal
![SC-8](screenshots/SC-8.png)

#### SC-9 — Pengujian Integritas Constraint (Error 1062, 3819, 1452, 1451), `CASCADE` + `ROLLBACK`, & `ALTER TABLE`
![SC-9](screenshots/SC-9.png)

#### SC-10 — Profiling Index, `EXPLAIN` Non-SARGable vs SARGable, & Full-Text Search
![SC-10](screenshots/SC-10.png)

#### SC-11 — Pengujian Transaksi ACID (`FOR UPDATE`, `ROW_COUNT = 1`, & Pemulihan Stok 28 → 30 via `ROLLBACK`)
![SC-11](screenshots/SC-11.png)

---

### B. Tantangan Mandiri Anti-AI (SC-12, T-1 s.d. T-7)

#### SC-12 — Langkah 0: Suntik 4 Data Unik Kelompok 04
![SC-12](screenshots/SC-12.png)

#### T-1 — Prediksi & Audit Ghost Customer (Before vs After)
![T-1](screenshots/T-1.png)

#### T-2 — Anomali Duplikasi Agregasi Finansial (The Revenue Duplication Bug)
![T-2](screenshots/T-2.png)

#### T-3 — Deteksi Mismatch Pembayaran Kelompok 04 (Selisih Rp10.000)
![T-3](screenshots/T-3.png)

#### T-4 — Simulasi Pergeseran Nilai Katalog (+25%) & Preservasi Historical Price
![T-4](screenshots/T-4.png)

#### T-5 — Jebakan Evaluasi Predikat `NOT IN (..., NULL)`
![T-5](screenshots/T-5.png)

#### T-6 — Prioritas Pengadaan Persediaan & Segmentasi Stok Kritis
![T-6](screenshots/T-6.png)

#### T-7 — Optimasi Evaluasi Rentang Waktu & Penelusuran Parsial Boolean
![T-7](screenshots/T-7.png)
