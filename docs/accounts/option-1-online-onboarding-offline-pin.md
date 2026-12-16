# Opsi 1: Onboarding Akun Online (1x di Awal) + PIN Staff Offline

> **Status:** Bahan Referensi / Kandidat Brainstorming  
> **Konteks Terkait:** [ROADMAP.md](../ROADMAP.md) · [DECISIONS.md](../DECISIONS.md) · [Offline-First Guardrails](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Konsep Utama

Pada **Opsi 1**, **setiap merchant (termasuk tier Lite)** tetap mendaftar dan login satu kali menggunakan **Email + Password** ke **Custom Go Backend** saat setup perangkat pertama kali.

Namun, **cloud sync tetap dimatikan untuk tier Lite**:
- **Tier Lite (`canCloudSync == false`):** Login sekali secara online untuk mendapatkan JWT dan *entitlement* `lite`, lalu setelah itu beroperasi **100% di SQLite lokal**. **PowerSync / WebSocket tidak pernah dijalankan**, sehingga beban server tetap nyaris nol.
- **Tier Pro / Enterprise (`canCloudSync == true`):** Memakai alur onboarding yang sama persis, lalu mengaktifkan **PowerSync** untuk sinkronisasi ke PostgreSQL serta fitur multi-device / multi-outlet.

Untuk operasional harian, buka/tutup shift, dan pergantian kasir di **semua tier**, aplikasi berjalan **100% offline** lewat pola **Two-Layer Auth** (Autentikasi 2 Lapis).

---

## 2. Model Autentikasi 2 Lapis (Two-Layer Auth)

| Lapisan | Kredensial | Kebutuhan Internet | Fungsi |
| --- | --- | --- | --- |
| **Lapis 1: Sesi Tenant / Perangkat** | Email + Password (lewat Go Backend) | **Online 1x** saat setup awal perangkat (+ refresh berkala saat online) | Mengidentifikasi `tenant_id` / `outlet_id`, memverifikasi paket/tier, menerbitkan JWT (wajib untuk PowerSync di Pro+), dan mengamankan akses perangkat. |
| **Lapis 2: Kunci Staff / Kasir** | PIN 4–6 digit (diverifikasi ke hash lokal di SQLite) | **100% Offline** | Login harian yang cepat, ganti shift kasir, pilih waiter, dan otorisasi Manager (void, refund, diskon manual) tanpa butuh internet. |

---

## 3. Alur Lengkap (End-to-End)

### A. Onboarding Pertama Kali (Setup Perangkat Baru)

```mermaid
sequenceDiagram
    actor Owner
    participant App as Aplikasi POS Flutter
    participant SQLite as SQLite Lokal
    participant Go as Go Backend
    participant PS as PowerSync

    Owner->>App: Daftar / Login (Email + Password)
    App->>Go: POST /auth/login atau /register
    Go-->>App: JWT + Refresh Token + Entitlement (plan, kapabilitas) + Profil Tenant/Outlet
    App->>SQLite: Simpan sesi, cache entitlement, dan hash PIN Owner lokal

    alt Tier == Lite (canCloudSync == false)
        App-->>Owner: Siap jualan (Murni SQLite Lokal; PowerSync TIDAK dijalankan)
    else Tier == Pro / Enterprise (canCloudSync == true)
        App->>PS: Inisialisasi & connect(JWT)
        PS-->>SQLite: Sync awal (menu, staff, meja, konfigurasi)
        App-->>Owner: Siap jualan (Offline-first dengan cloud sync)
    end
```

### B. Operasional Harian & Ganti Shift Kasir (100% Offline)

1. Aplikasi dibuka dan membaca `device_session` + `cached_entitlement` lokal.
2. Meskipun **internet mati total**, POS langsung menampilkan **Layar PIN Staff** (daftar kasir/staff yang tersimpan lokal).
3. Kasir memilih namanya dan memasukkan **PIN 4–6 digit**.
4. Aplikasi mencocokkan PIN dengan `staff.pin_hash` di SQLite lokal.
5. Kasir buka shift, menerima order, cetak struk, dan tutup shift secara lokal.
6. Ganti shift di siang hari: Kasir A kunci layar → Kasir B masukkan PIN-nya → transaksi otomatis tercatat atas nama Kasir B (`cashier_id`) tanpa menyentuh jaringan.

### C. Penanganan Token & Masa Tenggang Offline (Offline Grace Period)

- **Pisahkan urusan PowerSync dari layar kasir:** Meskipun JWT kedaluwarsa saat perangkat sedang offline, **aplikasi POS tidak boleh menendang kasir keluar ke layar login online**.
- **Grace Period Pro / Enterprise:** Cache entitlement tetap berlaku offline selama masa tenggang (misalnya 3–7 hari). Saat internet kembali menyala, aplikasi otomatis me-refresh token ke Go backend dan PowerSync kembali mengirim antrean transaksi (`uploadData`).
- **Kebijakan untuk Lite:** Karena Lite sifatnya lokal/gratis, sebaiknya Lite punya **masa tenggang offline tanpa batas** setelah aktivasi awal (atau jangka waktu sangat panjang), agar pedagang di daerah susah sinyal tidak pernah terkunci dari datanya sendiri.

### D. Lupa Password / Lupa PIN

- **Lupa Password Akun:** Alur reset standar lewat email (Go backend kirim OTP / link reset).
- **Lupa PIN Staff:**
  - **Owner / Manager** bisa me-reset PIN kasir secara lokal di perangkat (atau lewat dashboard cloud di Pro+).
  - Jika **Owner** lupa PIN-nya sendiri, Owner bisa reset dengan login ulang **Email + Password** saat online.

### E. Alur Upgrade Tier (Lite → Pro / Enterprise)

Karena merchant **sudah punya akun dan `tenant_id` terdaftar di Go backend** sejak awal, proses upgrade sangat mulus:

1. Merchant berlangganan / upgrade ke **Pro** (online).
2. Aplikasi me-refresh entitlement dari Go backend → `canCloudSync` berubah dari `false` menjadi `true`.
3. Aplikasi menjalankan **1x upload data awal (idempotent)** untuk mengirim histori data Lite (menu, staff, order, stock ledger) ke Go backend dengan UUID dan `tenant_id` yang sudah ada.
4. Aplikasi mengaktifkan **PowerSync** (`connect`) dan sinkronisasi berjalan otomatis ke semua perangkat.

---

## 4. Dampak ke Data & Skema

- **State Auth Lokal (`device_auth_state` / tabel khusus lokal):**
  - `tenant_id` (UUID dari backend), `outlet_id`, `device_id`
  - `access_token`, `refresh_token` (disimpan di penyimpanan aman seperti `flutter_secure_storage`, bukan SQLite polos)
  - `entitlement_json` + `entitlement_verified_at` + `grace_until`
- **Tabel Staff (`staff_members`, ikut sync di Pro+):**
  - `id` (UUID), `tenant_id`, `outlet_id`, `name`, `role`, `pin_hash` (hash + salt), `is_active`, `updated_at`
- **Kebersihan Antrean `ps_crud` di Mode Lite:**
  - Selama `canCloudSync == false`, PowerSync tidak boleh dibiarkan menumpuk log perubahan (`ps_crud`) berbulan-bulan. Penulisan selama Lite cukup dilakukan sebagai data lokal biasa lalu dimigrasikan bersih saat upgrade.

---

## 5. Kelebihan, Kekurangan & Risiko

### Kelebihan
- **Satu alur kode yang seragam:** Model akun Lite, Pro, dan Enterprise sama persis—tidak perlu bikin logika khusus untuk "tenant anonim lokal".
- **Upgrade Lite → Pro paling simpel:** `tenant_id` dan akun user sudah ada di server sejak hari pertama; tidak perlu proses *linking* atau pemetaan ulang ID.
- **Pemulihan akun aman:** Lupa password/PIN bisa di-reset lewat email bahkan untuk user Lite.
- **Data bisnis tercatat:** Kamu punya database user/lead UMKM di PostgreSQL (bagus untuk analitik, penawaran trial Pro, dan promo upgrade) dengan biaya PowerSync `$0` untuk user Lite.

### Kekurangan & Risiko
- **Wajib internet 1x saat pertama kali buka:** Merchant Lite yang baru install di lokasi tanpa sinyal sama sekali belum bisa pakai POS sebelum dapat koneksi 1x untuk daftar/login.
- **Ada sedikit beban server auth dari user Lite:** Meski PowerSync mati, Go backend tetap melayani request `/auth/register`, `/auth/login`, dan email reset password untuk user gratis.
- **Risiko salah konfigurasi grace period:** Jika Lite sampai ikut dibatasi masa offline yang pendek, user bisa merasa terkunci padahal memakai versi lokal.

---

## 6. Ringkasan Kecocokan

Pilih **Opsi 1** jika prioritas utamamu adalah **jalur SaaS yang rapi dan cepat dikembangkan** (1 pintu autentikasi, recovery email langsung jalan, upgrade paling minim bug), dan kamu merasa syarat "wajib online 1x saat daftar awal" masih wajar bagi target UMKM.
