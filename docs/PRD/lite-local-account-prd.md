# Feature PRD: Akun Lokal Lite, Setup Toko & Kunci PIN 6-Digit

> **Status:** Selesai Diimplementasikan & Terverifikasi (Fase 1 Lite — 41/41 Test Pass)  
> **PRD Induk:** [global-prd.md](./global-prd.md) · **PRD Auth:** [auth-prd.md](./auth-prd.md) · **Referensi Auth:** [Opsi 3 (Hybrid)](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md)  
> **Aturan Teknis (Guardrails):** [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md)  
> **Lokasi Modul Fitur:** `lib/features/auth/`

---

## 1. Tujuan

Mengimplementasikan alur **Fase 1 (`local_anonymous`)** untuk pembuatan akun lokal, setup toko, dan kunci PIN harian pada **Redneck POS Lite**. Pemilik usaha dapat menyiapkan tokonya sekali saja secara **100% offline**—tanpa panggilan server dan tanpa hambatan daftar email/password—sambil tetap menyimpan UUID siap-upgrade (`tenant_id`, `outlet_id`, `device_id`) untuk migrasi ke Pro Cloud di masa depan.

---

## 2. Keputusan Produk (Terkunci)

| Topik | Keputusan | Alasan |
| --- | --- | --- |
| **Mode Akun** | `local_anonymous` (Hybrid Opsi 3 — Fase 1) | Biaya server `$0` dan langsung jalan offline; bisa upgrade ke Pro kapan saja lewat `register-and-claim`. |
| **Cakupan Staff di Lite v1** | **1 Profil Owner saja** | Sesuai profil target UMKM / warung kecil di mana pemilik mengelola penjualan dan pembukuan langsung. Multi-PIN staff ditunda ke fase berikutnya. |
| **Format PIN** | **PIN angka 6-digit** (dengan 1x konfirmasi saat setup) | Cukup kuat untuk mengunci POS namun tetap cepat diketik di `RNumpad`. |
| **Field Toko & Outlet** | **Nama Toko** wajib; Outlet default `"Outlet Utama"`; `device_code` default `"K1"` | Membuat onboarding sangat cepat sambil mendukung format nomor struk offline `<DEVICE_CODE>-YYMMDD-XXXX`. |
| **Pemulihan PIN** | **Kode Pemulihan Lokal sekali pakai** (misal `RDN-XXXX-XXXX`) | Memungkinkan reset PIN secara offline ketika belum ada akun email/cloud. |
| **Tombol Login Pro** | **Disembunyikan** di halaman setup/onboarding pada Fase Lite | Menghindari tombol buntu *"segera hadir"* saat pertama kali membuka aplikasi; info paket diletakkan halus di Pengaturan nantinya. |
| **Perilaku Kunci / Logout** | Kembali ke **Layar Kunci PIN** tanpa menghapus data lokal | Melindungi POS antar-sesi; penghapusan data lokal membutuhkan alur reset khusus di Pengaturan. |

---

## 3. Navigasi & State Machine

```mermaid
flowchart TD
    A["SplashPage: Cek Status Toko Lokal"] --> B{"Toko & PIN Owner Sudah Ada?"}
    B -->|"Belum: Instalasi Baru"| C["OnboardingPage"]
    C --> D["StoreSetupPage: Nama Toko + Pengaturan Lanjutan"]
    D --> E["CreatePinPage: PIN 6-Digit + Konfirmasi"]
    E --> F["RecoveryKeyPage: Tampil, Konfirmasi & Simpan Atomik"]
    F --> G["POS Home / Kasir"]

    B -->|"Sudah: local_anonymous"| H["PinLockPage: Nama Toko + PIN 6-Digit"]
    H -->|"PIN Benar"| G
    H -->|"Lupa PIN"| I["PinRecoveryPage: Verifikasi Kode Pemulihan"]
    I -->|"Kode Valid"| E2["Reset PIN 6-Digit"]
    E2 -->|"Rotasi Kode Pemulihan"| F2["RecoveryKeyPage: Konfirmasi Kode Baru"]
    F2 --> G

    G -->|"Kunci Kasir / Logout"| H
```

### Aturan Utama
- **Setup Sekali Saja:** Alur `OnboardingPage` (`Mulai Sekarang` & `Lewati`) → `StoreSetupPage` → `CreatePinPage` → `RecoveryKeyPage` hanya berjalan **satu kali** pada instalasi baru.
- **Simpan Atomik Setelah Konfirmasi:** Data toko/outlet/perangkat/owner disimpan ke SQLite secara atomik hanya setelah pengguna mencentang konfirmasi dan menekan `"Masuk ke Kasir"` di `RecoveryKeyPage`.
- **Peluncuran Berikutnya:** `SplashPage` melewati onboarding/setup dan langsung mengarahkan ke `PinLockPage`.
- **Identitas di Layar Kunci:** `PinLockPage` otomatis menampilkan **Nama Toko** tersimpan dan label **Owner**—pengguna tidak perlu mengetik ulang nama toko saat membuka atau mengunci kasir.

---

## 4. Spesifikasi Layar & Pemetaan `R`-Kit

### 4.1 `StoreSetupPage`
- **Input:**
  - `Nama Toko` (`RTextField`, wajib, di-trim, validasi tidak boleh kosong; contoh: *"Kedai Kopi Senja"*).
  - Bagian lipat (*collapsible*) `"Pengaturan Lanjutan (Opsional)"` (tertutup secara default) berisi `Nama Outlet` (default `"Outlet Utama"`) dan `Kode Perangkat` (default `"K1"`).
- **Aksi:** `RButton` utama (`"Lanjut Buat PIN"`) → lanjut ke `CreatePinPage`.

### 4.2 `CreatePinPage` (Input PIN 2 Tahap)
- **Tahap 1:** *"Buat PIN Pemilik (6 Digit)"* dengan indikator 6-titik bertopeng + `RNumpad` di zona jempol bawah. Tampilkan peringatan lunak (*non-blocking*) jika PIN berpola mudah ditebak (misal `123456`, `000000`).
- **Tahap 2:** *"Konfirmasi PIN Pemilik"* — masukkan ulang 6 digit.
  - Jika tidak cocok: animasi getar halus/pesan galat inline + `RToast` peringatan, lalu kosongkan input konfirmasi untuk mencoba lagi.
  - Jika cocok: buat draft UUID klien + Kode Pemulihan (`RDN-XXXX-XXXX`) dan lanjut ke `RecoveryKeyPage`.

### 4.3 `RecoveryKeyPage`
- Menampilkan **Kode Pemulihan Lokal** yang digenerate (contoh `RDN-4K9P-7M2X`, menghindari karakter rancu `0/O/1/I/L`) di dalam `RCard` berkontras tinggi.
- Menyediakan aksi **"Salin Kode"** (salin ke clipboard + umpan balik `RToast`).
- Mewajibkan centang `RCheckbox` (*"Saya sudah mencatat atau menyimpan kode pemulihan ini"*) sebelum mengaktifkan `RButton` utama (`"Masuk ke Kasir"`), yang menyimpan hash toko/PIN/kode pemulihan secara atomik ke SQLite (atau menyelesaikan rotasi kode saat pemulihan PIN).

### 4.4 `PinLockPage`
- **Header:** **Nama Toko** tersimpan (`Outfit` tebal) + `RBadge` (`"Mode Lite • Lokal"` / `"Owner"`).
- **Isi:** Indikator PIN 6-titik + `RNumpad` (target sentuh `>= 48dp`).
- **Verifikasi:** Otomatis memeriksa pada digit ke-6 terhadap `pin_hash` lokal (`PBKDF2-HMAC-SHA256`, 15.000 iterasi).
- **Proteksi Brute-Force:** Setelah 5x salah PIN berturut-turut, simpan `failed_pin_attempts` + `pin_locked_until` di SQLite dan terapkan jeda cooldown 30 detik dengan hitung mundur yang jelas.
- **Tautan Bawah:** Tombol teks halus `"Lupa PIN?"` → menuju `PinRecoveryPage`.

### 4.5 `PinRecoveryPage`
- Input `RTextField` untuk Kode Pemulihan (tidak peka huruf besar/kecil, otomatis di-trim dan dinormalisasi).
- Memverifikasi terhadap `recovery_key_hash`. Jika valid, masuk ke alur **"Buat PIN Baru (6 Digit)"** (PIN 2 tahap + konfirmasi), melakukan rotasi ke Kode Pemulihan sekali pakai yang **baru**, memperbarui `pin_hash`, `recovery_key_hash`, mereset penghitung gagal PIN, lalu menampilkan `RecoveryKeyPage` untuk konfirmasi kode baru sebelum masuk ke POS Home.

---

## 5. Kebutuhan Data & Keamanan

### Entitas Penyimpanan Lokal (UUID Siap-Upgrade)
- **Profil Tenant / Toko:**
  - `tenant_id` (UUID v4, primary key)
  - `store_name` (TEXT, wajib)
  - `plan_tier` (`'lite'`), `auth_state` (`'local_anonymous'`)
  - `created_at`, `updated_at` (UTC ISO-8601)
- **Profil Outlet & Perangkat:**
  - `outlet_id` (UUID), `tenant_id` (UUID), `outlet_name` (default `'Outlet Utama'`)
  - `device_id` (UUID), `device_code` (default `'K1'`)
- **Profil Owner / Staff Lokal:**
  - `id` (UUID), `tenant_id` (UUID), `outlet_id` (UUID)
  - `name` (default `'Owner'`), `role` (`'owner'`)
  - `pin_hash` (PBKDF2-HMAC-SHA256 bersalt, 15.000 iterasi, **dilarang** plain-text)
  - `pin_salt` (salt acak 16-byte per record)
  - `recovery_key_hash` (PBKDF2-HMAC-SHA256 bersalt dari Kode Pemulihan yang dinormalisasi, **dilarang** plain-text)
  - `recovery_key_salt` (salt acak 16-byte per record)
  - `failed_pin_attempts` (INTEGER, default `0`) & `pin_locked_until` (nullable UTC ISO-8601)

### Catatan Clean Architecture & Pengujian
- Ikuti struktur `lib/features/auth/` (`domain` → `data` → `presentation`) dengan switch `MockFlags` (`MockDataSource` + `LocalDataSource`).
- Lapis `domain/` wajib pure Dart (validasi PIN/kode pemulihan, abstraksi hashing, `Result<T>`/`Failure`).
- Cerminkan unit test untuk pembuatan/ketidakcocokan PIN, verifikasi Kode Pemulihan, perilaku cooldown, dan widget test untuk seluruh alur layar di bawah `test/`.

---

## 6. Di Luar Ruang Lingkup (Ditunda)

- Login/registrasi email + password & migrasi Pro `register-and-claim` (Fase Pro).
- Multi-akun staff & pengalih Role-Based Access Control / RBAC (Fase Pro / Enterprise).
- Menu Pengaturan "Reset Data Perangkat Lokal" & layar "Upgrade ke Pro" (PRD fitur terpisah).
