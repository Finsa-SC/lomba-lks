# Latihan Praktikum T-SQL: Operasi Dasar CRUD (`learn_user`)

Panduan ini berisi spesifikasi tabel `dbo.Users` serta tugas mandiri untuk melatih perintah dasar SQL (**INSERT**, **SELECT**, **UPDATE**, dan **DELETE**) menggunakan database `learn_user`.

---

## 1. Spesifikasi & Aturan Kolom Tabel `dbo.Users`

Sebelum mulai mengisi atau mengubah data, pahami aturan setiap kolom di bawah ini agar tidak terkena error *constraint*:

| Nama Kolom | Tipe Data | Wajib Diisi? | Aturan & Keterangan Input |
| :--- | :--- | :--- | :--- |
| **`Id`** | `INT` | **Otomatis** | *Primary Key* dengan `IDENTITY(1,1)`. **Jangan diisi manual** saat `INSERT`, database akan mengisi angkanya secara otomatis. |
| **`Username`** | `NVARCHAR(50)` | **Wajib** | Maksimal 50 karakter dan bersifat **`UNIQUE`** (tidak boleh sama dengan user lain). Gunakan huruf kecil tanpa spasi (contoh: `tok_dalang`). |
| **`DisplayName`** | `NVARCHAR(100)` | **Wajib** | Nama lengkap atau nama tampilan karakter, maksimal 100 karakter (contoh: `Tok Dalang`). |
| **`Email`** | `NVARCHAR(150)` | **Wajib** | Alamat email valid, maksimal 150 karakter, dan bersifat **`UNIQUE`** (tidak boleh kembar dengan baris lain). |
| **`PasswordHash`** | `NVARCHAR(255)` | **Wajib** | String representasi password (untuk latihan ini gunakan format `hash_<nama>_123`, contoh: `hash_tokdalang_123`). |
| **`Role`** | `NVARCHAR(20)` | Opsional | Default: `'user'`. **Wajib** salah satu dari 3 pilihan berikut: `'admin'`, `'moderator'`, atau `'user'`. Input selain ketiga nilai ini akan ditolak (`CHECK constraint`). |
| **`IsActive`** | `BIT` | Opsional | Status aktif akun. Default: `1`. Isi dengan `1` (Aktif) atau `0` (Nonaktif). |
| **`CreatedAt`** | `DATETIME2(0)` | Opsional | Waktu data dibuat. Default otomatis menggunakan waktu UTC saat ini (`SYSUTCDATETIME()`), boleh dikosongkan saat `INSERT`. |
| **`UpdatedAt`** | `DATETIME2(0)` | Opsional | Waktu terakhir data diubah. Default `NULL`. Sebaiknya diisi saat melakukan perintah `UPDATE` (contoh: `SYSUTCDATETIME()`). |

---

## 2. Tugas Praktikum Mandiri

Jalankan skrip `init` terlebih dahulu hingga database `learn_user` dan 10 data awal karakter Upin & Ipin tersedia. Setelah itu, kerjakan 4 langkah berikut secara berurutan menggunakan query T-SQL:

### Tugas 1: Tambah Karakter Baru (`INSERT`)
Tambahkan **2 karakter baru** dari semesta Upin & Ipin ke dalam tabel `dbo.Users` dengan ketentuan:
1. **Karakter 1 — Tok Dalang:**
   * `Username`: `'tokdalang'`
   * `DisplayName`: `'Tok Dalang Ranggi'`
   * `Email`: `'tokdalang@kampungdurianruntuh.my'`
   * `PasswordHash`: `'hash_tokdalang_123'`
   * `Role`: `'moderator'`
   * `IsActive`: `1`
2. **Karakter 2 — Cikgu Melati (atau Cikgu Jasmin):**
   * `Username`: `'cikgumelati'`
   * `DisplayName`: `'Cikgu Melati'`
   * `Email`: `'cikgumelati@kampungdurianruntuh.my'`
   * `PasswordHash`: `'hash_cikgumelati_123'`
   * `Role`: `'user'`
   * `IsActive`: `1`

> **Catatan:** Pastikan tidak menyertakan kolom `Id` di dalam daftar kolom `INSERT`.

---

### Tugas 2: Ubah Data Karakter ke-10 (`UPDATE`)
Pada data *seed* awal, karakter ke-10 adalah **Susanti** (`username = 'susanti'`) yang statusnya masih nonaktif (`IsActive = 0`). Lakukan `UPDATE` pada data Susanti dengan perubahan berikut:
* Ubah `IsActive` menjadi `1` (aktifkan kembali).
* Ubah `Role` menjadi `'moderator'`.
* Ubah `DisplayName` menjadi `'Susanti (Pindahan Jakarta)'`.
* Isi kolom `UpdatedAt` dengan waktu saat ini menggunakan fungsi `SYSUTCDATETIME()`.

> **Peringatan:** Selalu gunakan klausa `WHERE` yang spesifik (misalnya `WHERE Username = N'susanti'`) agar tidak mengubah seluruh baris di tabel!

---

### Tugas 3: Hapus Karakter (`DELETE`)
Hapus **1 karakter** dari tabel `dbo.Users`, yaitu **Fizi** (`username = 'fizi'`).
* Pastikan hanya baris milik Fizi yang terhapus dengan memeriksa jumlah baris yang terpengaruh (`1 row affected`).

---

### Tugas 4: Tampilkan Data dengan Filter (`SELECT`)
Buat query `SELECT` untuk menampilkan daftar karakter dengan kriteria berikut:
* **Hanya menampilkan kolom:** `Id`, `Username`, `DisplayName`, `Role`, dan `IsActive`.
* **Filter kondisi:** Hanya tampilkan karakter yang statusnya aktif (`IsActive = 1`) **DAN** memiliki `Role` sebagai `'admin'` atau `'moderator'`.
* **Urutan:** Urutkan hasilnya berdasarkan `Role` secara menaik (`ASC`), kemudian berdasarkan `Username` secara menaik (`ASC`).

---

## 3. Cara Mengumpulkan
Simpan seluruh query jawaban (Tugas 1 sampai Tugas 4) dalam satu file `.sql` dengan format nama `tugas_crud_<nama_kamu>.sql` dan pastikan setiap query sudah diuji tanpa error sebelum dikumpulkan. Kirim ke group WA LKS 2027
