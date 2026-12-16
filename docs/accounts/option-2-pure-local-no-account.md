# Opsi 2: Murni Lokal Tanpa Akun Email / Password untuk Lite

> **Status:** Bahan Referensi / Kandidat Brainstorming  
> **Konteks Terkait:** [ROADMAP.md](../ROADMAP.md) · [DECISIONS.md](../DECISIONS.md) · [Offline-First Guardrails](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Konsep Utama

Pada **Opsi 2**, jalur onboarding **Lite** dan **Pro/Enterprise** dipisah total:
- **Tier Lite (`canCloudSync == false`):** Benar-benar **tanpa server dan anonim**. Merchant install aplikasi, isi Nama Toko + buat PIN Owner lokal, lalu langsung jualan—**nol internet, nol daftar email/password, nol panggilan ke Go backend**.
- **Tier Pro / Enterprise (`canCloudSync == true`):** Wajib daftar/login pakai **Email + Password** ke **Custom Go Backend**, menautkan perangkat ke tenant cloud, lalu mengaktifkan **PowerSync** (memakai model Two-Layer Auth: Pairing Online + PIN Staff Offline).

---

## 2. Model Autentikasi per Tier

| Tier | Onboarding Awal | Login Kasir Harian | Keterlibatan Server |
| --- | --- | --- | --- |
| **Lite** | Nama Toko + PIN Owner Lokal (100% Offline) | PIN Staff Lokal (100% Offline) | **Tidak ada ($0 biaya server)** |
| **Pro / Enterprise** | Email + Password via Go Backend (Online 1x) + Sync Awal PowerSync | PIN Staff Lokal (100% Offline) | Go Backend + PostgreSQL + PowerSync |

---

## 3. Alur Lengkap (End-to-End)

### A. Onboarding Lite (Nol Internet, Nol Server)

```mermaid
sequenceDiagram
    actor Owner
    participant App as Aplikasi POS Flutter
    participant SQLite as SQLite Lokal

    Owner->>App: Buka aplikasi pertama kali
    App-->>Owner: Tampilkan "Setup Lokal Cepat" (Nama Toko + Nama Outlet + PIN Owner 6 digit)
    Owner->>App: Submit Nama Toko + PIN
    App->>SQLite: Generate UUID buatan client (tenant_id, outlet_id, device_id, owner_id)
    App->>SQLite: Simpan profil Owner + hash PIN + Recovery Key lokal
    App-->>Owner: Tampilkan Kode Pemulihan Lokal 1x (ingatkan user untuk simpan/screenshot)
    App-->>Owner: Langsung siap jualan (100% Offline)
```

### B. Onboarding Pro / Enterprise

- Sama seperti onboarding cloud standar: Owner login dengan **Email + Password** → Go backend kirim JWT + entitlement → PowerSync sync data awal → operasional harian tetap offline pakai PIN Staff.

### C. Operasional Harian (Semua Tier)

- **100% Offline:** Staff pilih profil lalu buka layar menggunakan **PIN 4–6 digit** yang dicocokkan ke SQLite lokal.
- Semua transaksi, open bill, penomoran struk (`<KODE_DEVICE>-YYMMDD-XXXX`), dan catatan keluar-masuk stok (stock ledger) berjalan dalam satu transaksi SQLite lokal yang atomik.

### D. Lupa PIN / HP Hilang

- **Di Mode Lite (Tanpa Email):**
  - **Tidak bisa reset lewat email** karena memang tidak ada akun di server mana pun.
  - Pemulihan hanya mengandalkan **Kode Pemulihan Lokal (Recovery Key)** yang dibuat saat setup awal (user menyimpan/men-screenshot kode 8–12 karakter), atau fitur **export/backup file lokal** (misal file backup ke penyimpanan HP / Google Drive pribadi).
  - Jika PIN dan Recovery Key sama-sama hilang, satu-satunya jalan adalah reset data aplikasi (data lokal yang belum di-backup ikut hilang).
- **Di Mode Pro / Enterprise:**
  - Reset password standar via email + data aman tersimpan di PostgreSQL.

### E. Alur Upgrade Tier (Lite → Pro / Enterprise)

Karena user Lite **belum punya akun cloud sama sekali**, proses upgrade membutuhkan alur **Registrasi Akun & Klaim Tenant Lokal**:

1. Merchant menekan tombol **"Upgrade ke Pro"** (wajib online).
2. Merchant mendaftarkan akun **Email + Password** baru ke Go backend (dan menyelesaikan pembayaran/langganan).
3. Aplikasi mengirim request **`POST /api/v1/migration/claim-local-tenant`** berisi:
   - `tenant_id`, `outlet_id`, dan `device_id` (UUID lokal yang sudah dipakai selama ini)
   - Seluruh data SQLite lokal (kategori, menu, staff, riwayat order, pembayaran, stock ledger) secara bertahap/batch yang idempotent.
4. Go backend membuat akun + tenant baru di PostgreSQL sambil mempertahankan UUID lama (memastikan tidak ada tabrakan `tenant_id`), menyimpan seluruh histori transaksi, lalu mengirim JWT + entitlement `Pro`.
5. Aplikasi mengaktifkan **PowerSync** dan sinkronisasi berjalan normal seterusnya.

---

## 4. Dampak ke Data & Skema

- Walaupun Lite murni lokal, **Guardrail #2 tetap wajib dipatuhi dari hari pertama**:
  - Semua tabel wajib memakai **UUID buatan client** sebagai primary key.
  - Semua tabel yang kelak bisa di-sync wajib tetap punya kolom `tenant_id`, `outlet_id`, `device_id`, `created_at`, dan `updated_at`.
  - Tanpa ini, proses migrasi Lite → Pro nanti bakal sangat rumit karena harus menulis ulang seluruh relasi ID di database.
- **Mekanisme Pemulihan Lokal:**
  - Tabel konfigurasi lokal menyimpan `recovery_key_hash` bersama `owner_pin_hash`, agar Owner tetap bisa reset PIN secara offline jika masih menyimpan kode pemulihannya.

---

## 5. Kelebihan, Kekurangan & Risiko

### Kelebihan
- **Onboarding tercepat (15–30 detik):** Tanpa daftar email, tanpa OTP, langsung jalan di warung/kedai meski tidak ada sinyal sama sekali.
- **Biaya server benar-benar `$0` untuk Lite:** Go backend dan PostgreSQL murni hanya melayani pelanggan berbayar (Pro/Enterprise).
- **Privasi & kemandirian penuh:** User gratisan tidak merasa dipaksa membuat akun hanya untuk mencoba aplikasi kasir offline.

### Kekurangan & Risiko
- **Risiko lupa PIN & kehilangan data:** Jika user Lite lupa PIN sekaligus kehilangan Kode Pemulihan, atau HP rusak/hilang sebelum di-backup, datanya hilang permanen.
- **Kompleksitas migrasi saat upgrade:** Harus membangun dan menguji pipeline **klaim tenant anonim + upload massal (bulk migration)** di sisi Flutter maupun Go backend.
- **Tidak ada database kontak/lead:** Kamu tidak punya email atau data user Lite selama mereka belum menekan tombol upgrade.
- **Kontrol promo/trial terbatas:** Sulit membatasi "1x trial gratis per toko" karena belum ada identitas akun unik di server.

---

## 6. Ringkasan Kecocokan

Pilih **Opsi 2** jika **Lite** memang diposisikan murni sebagai **"aplikasi kasir offline instan tanpa syarat akun"** dengan biaya infrastruktur nol mutlak—dan kamu siap menyediakan UX Kode Pemulihan lokal + jalur migrasi khusus saat user ingin naik ke Pro.
