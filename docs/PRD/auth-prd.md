# Feature PRD: Autentikasi, Siklus Hidup Akun Hybrid & Kunci PIN Dua Lapis

> **Status:** Basis Arsitektur Terkunci (Fase 1 Selesai & Terverifikasi; Fase 3 Pro Ditunda)  
> **PRD Induk:** [global-prd.md](./global-prd.md)  
> **Irisan Fase 1 (Lite):** [lite-local-account-prd.md](./lite-local-account-prd.md)  
> **Referensi Arsitektur Hybrid:** [option-3-hybrid-local-first-claim-on-upgrade.md](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md)  
> **Aturan Teknis (Guardrails):** [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md)  
> **Lokasi Modul Fitur:** `lib/features/auth/`

---

## 1. Tujuan

Menetapkan spesifikasi lengkap **Autentikasi & Kontrol Akses** untuk **Redneck POS** di seluruh paket langganan (**Lite / Pro / Enterprise**), menerapkan **Opsi 3 (Hybrid)** dengan pola **Autentikasi Dua Lapis (Two-Layer Auth)**:

1. **Lapis 1 — Identitas Tenant & Perangkat:** Memungkinkan onboarding offline tanpa server berbiaya `$0` (`local_anonymous`) pada paket Lite, sekaligus menyediakan jalur upgrade mulus ke backend Go + PowerSync (`cloud_synced`) tanpa membuat ulang UUID atau kehilangan riwayat penjualan lokal.
2. **Lapis 2 — Kunci PIN Harian Staff / Kasir:** Berjalan **100% offline di seluruh tier** agar kasir dan pemilik dapat membuka aplikasi POS, berganti shift, serta menyetujui aksi manajer tanpa bergantung pada jaringan atau terblokir saat JWT kedaluwarsa ketika offline.

---

## 2. Status Siklus Hidup Akun (Account Lifecycle States)

| Status | Paket | Identitas & Kredensial | Kebutuhan Jaringan | PowerSync |
| --- | --- | --- | --- | --- |
| **`local_anonymous`** *(Fase 1 — Aktif)* | **Lite** | `tenant_id` lokal (UUID) + PIN 6-digit Owner + Kode Pemulihan Lokal sekali pakai (`RDN-XXXX-XXXX`) | **Tidak perlu (100% offline)** | **Nonaktif** (biaya server `$0`) |
| **`cloud_linked_lite`** *(Opsional Mendatang)* | **Lite** | Email + Password terhubung ke Go Backend untuk pemulihan PIN via email | Online 1x saat menautkan akun | **Nonaktif** |
| **`cloud_synced`** *(Fase 3 — Ditunda)* | **Pro / Enterprise** | Email + Password + JWT/Refresh Token + `Entitlement` bertanda tangan | Online 1x saat login/upgrade + refresh berkala | **Aktif** (setelah migrasi batch idempoten) |

---

## 3. Keputusan Keamanan & UX Lintas-Fase (Terkunci)

| Topik | Keputusan | Alasan |
| --- | --- | --- |
| **Lokasi Modul Fitur** | `lib/features/auth/` | Menampung akun lokal Lite + kunci PIN harian sekarang, serta siap berkembang ke login Pro, `register-and-claim`, dan multi-PIN staff di Fase 3 tanpa memindah-mindahkan folder. |
| **Algoritma Hashing PIN** | **PBKDF2-HMAC-SHA256** (`15.000` iterasi, salt acak 16-byte dari `Random.secure()`) | SHA-256 satu putaran pada PIN 6-digit (ruang $10^6$ kombinasi) sangat mudah di-*brute-force* jika file SQLite diambil. PBKDF2 lewat `package:crypto` tanpa dependency native FFI tambahan, berjalan ~15–40 ms di `Isolate.run`, dan kompatibel langsung dengan Go (`golang.org/x/crypto/pbkdf2`) di Fase 3. |
| **Versi Format Hash** | `pbkdf2_sha256$<iterasi>$<base64_digest>` disimpan di kolom `pin_hash` / `recovery_key_hash` | Memudahkan peningkatan jumlah iterasi atau algoritma di masa depan sambil tetap memverifikasi hash lama tanpa memaksa reset PIN. |
| **Perbandingan Constant-Time** | Perbandingan byte-per-byte dengan XOR panjang tetap | Mencegah kebocoran *timing side-channel* saat verifikasi PIN dan Kode Pemulihan. |
| **Kebijakan PIN Lemah** | **Peringatan lunak saja (soft warning)** untuk pola berurutan/berulang (misal `123456`, `654321`, `000000`, `111111`) | Mengedukasi pemilik UMKM soal PIN yang mudah ditebak tanpa menghambat kecepatan onboarding maupun kebiasaan kasir. |
| **Proteksi Brute-Force (Persisten)** | **5x salah berturut-turut → jeda cooldown 30 detik**, disimpan di SQLite (`failed_pin_attempts`, `pin_locked_until`) | Penyimpanan di `staff_profiles` mencegah bypass cooldown dengan cara *force-close* aplikasi. Disertai pengaman selisih jam perangkat (sisa waktu kunci dibatasi maksimal 30 detik). |
| **Simpan Atomik Setup Awal** | Simpan tabel `tenants`, `outlets`, `devices`, dan `staff_profiles` **hanya setelah** konfirmasi Kode Pemulihan dicentang di `RecoveryKeyPage` | Mencegah akun terkunci permanen bila user menutup aplikasi di tengah setup sebelum melihat dan mencatat Kode Pemulihan. |
| **Rotasi Kode Pemulihan Sekali Pakai** | Generate `RDN-XXXX-XXXX` (menghindari karakter rancu `0/O/1/I/L`); **rotasi otomatis** ke kode baru setelah `PinRecoveryPage` mereset PIN | Langsung menghanguskan kode pemulihan yang sudah terpakai/terekspos dan menampilkan kode baru untuk dikonfirmasi sebelum masuk ke kasir. |
| **Perilaku Kunci / Logout** | Kembali ke `PinLockPage` (mereset status sesi terbuka) **tanpa menghapus data SQLite lokal** | Melindungi POS antar-shift/istirahat; penghapusan total data perangkat hanya boleh dilakukan lewat menu reset khusus di Pengaturan. |

---

## 4. Arsitektur Autentikasi Dua Lapis & Alur Navigasi

```mermaid
flowchart TD
    A["SplashPage: Cek Status Auth Lokal"] -->|"Belum Setup"| B["OnboardingPage"]
    B -->|"Mulai Sekarang / Lewati"| C["StoreSetupPage: Nama Toko + Pengaturan Lanjutan"]
    C -->|"Lanjut Buat PIN"| D["CreatePinPage: PIN 6-Digit 2 Tahap"]
    D -->|"Cocok: Buat Draft UUID + Kode"| E["RecoveryKeyPage: Tampil, Salin & Centang Konfirmasi"]
    E -->|"Masuk ke Kasir (Simpan Atomik SQLite)"| F["POS Home / Kasir"]

    A -->|"Sudah Terkonfigurasi (local_anonymous)"| G["PinLockPage: Nama Toko + Badge + RNumpad 6-Dot"]
    G -->|"PIN Benar (Reset Counter Salah)"| F
    G -->|"5x PIN Salah"| G2["Cooldown Persisten 30 Detik"]
    G2 --> G
    G -->|"Lupa PIN?"| H["PinRecoveryPage: Verifikasi Kode Pemulihan"]
    H -->|"Kode Valid"| I["Buat PIN Baru 6-Digit (2 Tahap)"]
    I -->|"Rotasi Kode & Update Hash PIN"| E2["RecoveryKeyPage: Konfirmasi Kode Baru"]
    E2 -->|"Masuk ke Kasir"| F

    F -->|"Kunci Kasir / Lock"| G
```

---

## 5. Kontrak Skema SQLite Lokal (`AppDatabase`)

Seluruh tabel auth/tenant memakai **primary key UUID (`TEXT`) yang dibuat di klien** serta **timestamp UTC ISO-8601** (`created_at`, `updated_at`) agar data Lite dapat bermigrasi mulus ke PostgreSQL + PowerSync saat upgrade ke Pro:

1. **`tenants`**
   - `id` (UUID PK, merepresentasikan `tenant_id`)
   - `store_name` (TEXT, wajib)
   - `plan_tier` (TEXT, default `'lite'`)
   - `auth_state` (TEXT, default `'local_anonymous'`)
   - `created_at`, `updated_at` (TEXT UTC ISO-8601)
2. **`outlets`**
   - `id` (UUID PK, merepresentasikan `outlet_id`)
   - `tenant_id` (UUID, terindeks)
   - `name` (TEXT, default `'Outlet Utama'`)
   - `created_at`, `updated_at` (TEXT UTC ISO-8601)
3. **`devices`**
   - `id` (UUID PK, merepresentasikan `device_id`)
   - `tenant_id` (UUID), `outlet_id` (UUID) — indeks komposit
   - `device_code` (TEXT, default `'K1'`) — prefiks penomoran struk offline (`<DEVICE_CODE>-YYMMDD-XXXX`)
   - `created_at`, `updated_at` (TEXT UTC ISO-8601)
4. **`staff_profiles`**
   - `id` (UUID PK)
   - `tenant_id` (UUID), `outlet_id` (UUID)
   - `name` (TEXT, default `'Owner'`)
   - `role` (TEXT, default `'owner'`)
   - `pin_hash` (TEXT, PBKDF2-HMAC-SHA256 bersalt)
   - `pin_salt` (TEXT, salt acak 16-byte)
   - `recovery_key_hash` (TEXT, PBKDF2-HMAC-SHA256 bersalt dari kode yang dinormalisasi)
   - `recovery_key_salt` (TEXT, salt acak 16-byte)
   - `failed_pin_attempts` (INTEGER, default `0`)
   - `pin_locked_until` (TEXT nullable UTC ISO-8601)
   - `created_at`, `updated_at` (TEXT UTC ISO-8601)

---

## 6. Pembagian Ruang Lingkup per Fase

### Fase 1: Akun Lokal Lite & Kunci PIN Pemilik *(Siap Implementasi — lihat [lite-local-account-prd.md](./lite-local-account-prd.md))*
- `StoreSetupPage` (Nama Toko wajib; accordion opsional `"Pengaturan Lanjutan (Opsional)"` untuk Nama Outlet default `'Outlet Utama'` dan Kode Perangkat default `'K1'`).
- `CreatePinPage` (PIN 6-digit 2 tahap + peringatan lunak PIN lemah).
- `RecoveryKeyPage` (`RDN-XXXX-XXXX`, tombol salin, checkbox konfirmasi, simpan atomik ke SQLite).
- `PinLockPage` (menampilkan Nama Toko tersimpan, badge `"Mode Lite • Lokal"` / `"Owner"`, auto-submit di digit ke-6, cooldown 30 detik persisten setelah 5x salah, `"Lupa PIN?"`).
- `PinRecoveryPage` (verifikasi kode pemulihan tidak peka huruf besar/kecil, input PIN baru 2 tahap, rotasi otomatis Kode Pemulihan baru).
- Tombol `"Lewati"` & `"Mulai Sekarang"` di `OnboardingPage` menuju `StoreSetupPage`; `SplashPage` langsung ke `PinLockPage` jika sudah setup atau ke `OnboardingPage` saat instalasi baru.

### Fase 3: Autentikasi Cloud Pro / Enterprise & Migrasi *(Ditunda)*
- Endpoint backend Go: `POST /api/v1/auth/register-and-claim`, `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/migration/batch` (idempoten & dapat dilanjutkan), `POST /api/v1/migration/complete`.
- `EntitlementService` dengan cache lokal bertanda tangan & masa tenggang offline (*grace period*) 3–7 hari (JWT kedaluwarsa tidak boleh mengunci kasir keluar dari POS selama masih dalam masa tenggang).
- Profil multi-staff (`owner`, `manager`, `cashier`, `waiter`, `kitchen`), pengalih shift kasir, dan modal persetujuan PIN Manajer untuk void/refund/diskon.
- Pemulihan PIN berbasis email dan layar Pengaturan "Upgrade ke Pro" / "Reset Data Lokal".
