# Sistem Toko Handphone (`toko-handphone`) — Panduan Alur & Aturan Data

## 1. Mau Buat Apa?
Kita sedang membangun fondasi aplikasi **Toko Handphone & Aksesoris** berbasis database **SQL Server (`toko-handphone`)** untuk latihan alur aplikasi kasir/inventori ala lomba ITSSB.

Secara garis besar, aplikasi ini dipakai untuk:
- Mengelola **hak akses & akun pengguna** (`Admin`, `Kasir`, `Gudang`).
- Mengelola **katalog produk** (handphone, charger/power, audio, pelindung/case) beserta **harga beli, harga jual, batas stok minimum, dan stok terkini**.
- Mencatat **mutasi stok** (`IN`, `OUT`, `ADJUST`) agar setiap perubahan jumlah barang punya jejak riwayat yang jelas.
- Mengelola **data pelanggan** (opsional/walk-in atau terdaftar) dan **transaksi penjualan** (nota transaksi + rincian item yang dibeli) sambil otomatis mengurangi stok produk.

---

## 2. Komponen Utama (Tabel & Relasi)

Urutan relasi tabel dirancang bertahap dari master data ke transaksi:

1. **`roles`** — Daftar peran pengguna (`Admin`, `Kasir`, `Gudang`).
2. **`users`** — Akun login dan petugas toko (`username`, `password_hash`, `full_name`, `phone`, `is_active`), terhubung ke `roles`.
3. **`brands`** — Merek produk (`Samsung`, `Xiaomi`, `Apple`, `OPPO`, `Anker`, dll.).
4. **`categories`** — Kategori produk (`Smartphone`, `Charger & Power`, `Audio & Wearables`, `Pelindung & Case`).
5. **`products`** — Data barang (`sku`, `product_name`, `cost_price`, `sell_price`, `stock_qty`, `min_stock_qty`, `is_active`), terhubung ke `brands` dan `categories`.
6. **`stock_movements`** — Log riwayat perubahan stok (`movement_type`, `qty_change`, `stock_before`, `stock_after`, `reference_code`, `notes`), terhubung ke `products` dan `users`.
7. **`customers`** — Data pembeli (`customer_code`, `full_name`, `phone`, `email`, `address`).
8. **`transactions`** — Header nota penjualan (`invoice_no`, `cashier_user_id`, `customer_id`, `transaction_date`, `payment_method`, `subtotal_amount`, `discount_amount`, `grand_total`, `paid_amount`, `change_amount`, `status`).
9. **`transaction_items`** — Detail barang per transaksi (`transaction_id`, `product_id`, `qty`, `unit_price`, `discount_per_item`, `line_total`), terhubung ke `transactions` dan `products`.

---

## 3. Aturan & Integritas Data

Supaya data tetap konsisten dan aplikasi tidak gampang rusak saat dipakai:

- **Nama Database Bertanda Hubung:** Karena nama database memakai tanda `-`, penulisan di T-SQL wajib memakai tanda kurung siku `[toko-handphone]`.
- **Keunikan Kode / Identitas:**
  - `roles.role_name`, `users.username`, `brands.brand_name`, `categories.category_name`, `products.sku`, `customers.customer_code`, dan `transactions.invoice_no` harus **unik** (`UNIQUE`).
- **Stok Tidak Boleh Minus:**
  - `products.stock_qty` dan `stock_movements.stock_after` memiliki batas `>= 0`.
  - Setiap transaksi penjualan (`OUT`) harus memastikan stok cukup sebelum dikurangi, dan mencatat `stock_before` serta `stock_after` di `stock_movements`.
- **Jumlah & Harga Valid:**
  - `transaction_items.qty` wajib lebih dari `0` (`> 0`).
  - Harga beli, harga jual, subtotal, diskon, total akhir, jumlah bayar, dan kembalian tidak boleh negatif (`>= 0`).
  - `discount_amount` tidak boleh melebihi `subtotal_amount`.
- **Pilihan Nilai Terbatas (Enum-like via `CHECK`):**
  - `stock_movements.movement_type`: hanya boleh `'IN'`, `'OUT'`, atau `'ADJUST'`.
  - `transactions.payment_method`: hanya boleh `'CASH'`, `'TRANSFER'`, `'QRIS'`, atau `'DEBIT'`.
  - `transactions.status`: hanya boleh `'COMPLETED'` atau `'VOID'`.
- **Relasi & Penghapusan Aman:**
  - Foreign key menjaga agar data tidak yatim (misalnya transaksi tidak bisa menunjuk ke `user` atau `product` yang tidak ada).
  - Menghapus header `transactions` akan menghapus `transaction_items` terkait (`ON DELETE CASCADE`), namun data master seperti `products` atau `users` yang sudah dipakai transaksi tidak boleh dihapus sembarangan.
- **Transaksi Atomik Saat Proses Tulis Data:**
  - Operasi yang mengubah banyak tabel sekaligus (seperti menyimpan transaksi + detail item + potong stok + catat mutasi stok) wajib dijalankan dalam transaksi (`BEGIN TRY ... COMMIT / ROLLBACK`) agar tidak setengah jalan saat terjadi error.
