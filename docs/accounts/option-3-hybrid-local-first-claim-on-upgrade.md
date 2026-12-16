# Opsi 3: Hybrid (Mulai Lokal Tanpa Server + Tautkan Akun / Migrasi saat Upgrade)

> **Status:** Bahan Referensi / Kandidat Utama  
> **Konteks Terkait:** [ROADMAP.md](../ROADMAP.md) · [DECISIONS.md](../DECISIONS.md) · [Offline-First Guardrails](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Konsep Utama

**Opsi 3 (Hybrid)** menggabungkan kemudahan mulai instan dari Opsi 2 dengan kemampuan cloud sync & pemulihan akun dari Opsi 1:

- **Mulai sebagai Lite (Gratis, Tanpa Server, Full Offline):** Customer baru bisa install `redneck_pos` dan langsung jualan **secara offline** cukup dengan Nama Toko + PIN lokal—**tanpa daftar email/password** dan **tanpa perlu sewa/sentuh server**.
- **Bebas Tautkan Akun / Upgrade Kapan Saja:** Kapan pun usaha customer sudah berkembang dan ingin **backup cloud**, **reset PIN lewat email**, **multi-HP / multi-kasir**, atau naik ke **Pro / Enterprise**, mereka tinggal daftar/tautkan **Email + Password**, lalu seluruh data SQLite lama (menu, staff, histori transaksi, stock ledger) ikut naik ke PostgreSQL + PowerSync tanpa ada yang hilang.

---

## 2. Fase Hidup Akun (Lifecycle States)

Dalam model Hybrid, satu toko/perangkat bisa berada di salah satu dari 3 status berikut:

| Status | Identitas | Koneksi Internet | Status PowerSync | Kemampuan |
| --- | --- | --- | --- | --- |
| **1. `local_anonymous` (Lite)** | `tenant_id` lokal (UUID) + PIN Owner + Kode Pemulihan Lokal | **Tidak perlu** (100% offline) | **MATI** (tidak diinisialisasi) | POS lokal penuh, cetak struk, laporan lokal, multi-PIN staff lokal |
| **2. `cloud_linked_lite` (Opsional: Lite + Akun)** | Email + Password terhubung ke Go Backend | Online 1x saat menautkan akun | **MATI** (PowerSync tetap off) | Sama seperti Lite + bisa reset PIN/password lewat email + siap upgrade 1 klik ke Pro |
| **3. `cloud_synced` (Pro / Enterprise)** | Email + Password + Langganan Aktif | Online 1x saat aktivasi/upgrade + refresh berkala | **AKTIF** (`PowerSync` menyala) | POS offline-first + sync multi-perangkat, pantau laporan dari jauh, multi-outlet |

> **Catatan:** Status `2` (`cloud_linked_lite`) sifatnya **opsional**. Merchant bisa langsung loncat dari `1` (`local_anonymous`) ke `3` (`cloud_synced`) saat upgrade ke Pro; atau jika merchant dari awal langsung beli Pro, dia langsung masuk ke status `3`.

---

## 3. Alur Lengkap (End-to-End)

### A. Hari Pertama Pakai (Lite — Full Offline)

```mermaid
flowchart LR
    A[Install Aplikasi] --> B{Pilih Mode Mulai}
    B -->|Mulai Offline / Lite| C[Isi Nama Toko + Buat PIN Owner]
    C --> D[Generate UUID Lokal & Kode Pemulihan]
    D --> E[Langsung Jualan - 100% Offline, Biaya Server $0]
    B -->|Sudah Punya Akun Pro| F[Login Email + Password Online]
    F --> G[Sync Awal PowerSync]
    G --> E2[Jualan Offline-First + Cloud Sync]
```

### B. Operasional Kasir Harian (Semua Status — 100% Offline)

- Perilakunya **sama persis** di `local_anonymous`, `cloud_linked_lite`, maupun `cloud_synced`:
  - Kasir/staff membuka layar POS dengan **PIN 4–6 digit lokal**.
  - Semua checkout, open bill, dan pengurangan stok berjalan dalam transaksi SQLite lokal yang atomik.
  - Penomoran struk per perangkat (`<KODE_DEVICE>-YYMMDD-XXXX`) memastikan nomor struk tidak pernah bentrok bahkan setelah nanti naik ke multi-device Pro.

### C. Alur Upgrade & Migrasi Data (Lite `local_anonymous` → Pro `cloud_synced`)

Ini inti utama dari model Hybrid—memastikan **seluruh menu, daftar staff, riwayat transaksi, dan ledger stok** yang dibuat selama masa Lite ikut berpindah aman ke cloud:

```mermaid
sequenceDiagram
    actor Owner
    participant App as Aplikasi POS Flutter
    participant SQLite as SQLite Lokal
    participant Go as Go Backend
    participant PG as PostgreSQL
    participant PS as PowerSync

    Owner->>App: Klik "Upgrade ke Pro" (Saat Online)
    Owner->>App: Daftar Email + Password & Aktifkan Paket Pro
    App->>Go: POST /api/v1/auth/register-and-claim (email, password, tenant_id lokal, outlet_id, device_id)
    Go->>PG: Buat akun + tenant baru (mempertahankan UUID lokal)
    Go-->>App: JWT + Refresh Token + Entitlement (canCloudSync = true)

    Note over App,Go: Migrasi Batch Sekali Jalan (Idempotent)
    loop Per kategori data (Katalog, Staff, Stock Ledger, Orders, Payments)
        App->>Go: POST /api/v1/migration/batch (idempotency_key, records[])
        Go->>PG: Simpan dalam transaksi DB (abaikan duplikat via idempotency_key / UUID)
        Go-->>App: Konfirmasi Batch Berhasil
    end

    App->>Go: POST /api/v1/migration/complete
    Go-->>App: Migrasi Terverifikasi
    App->>SQLite: Bersihkan antrean sync lama & ubah status = cloud_synced
    App->>PS: Inisialisasi & connect(JWT)
    PS-->>SQLite: Sinkronkan state terbaru ke semua perangkat
    App-->>Owner: Upgrade selesai! Semua data masa Lite kini hidup di cloud.
```

---

## 4. Aturan Teknis Wajib agar Hybrid Aman

1. **UUID & Kolom Multi-Tenant Sejak Jam Nol:**
   - Bahkan di status `local_anonymous`, setiap baris data wajib memakai `id` (UUID), `tenant_id`, `outlet_id`, `device_id`, `created_at`, dan `updated_at`.
   - Saat proses klaim di Go backend, **pertahankan `tenant_id` UUID asal dari HP**. Ini mencegah keharusan menulis ulang ribuan foreign key di SQLite lokal.
2. **Jangan Tumpuk Antrean `ps_crud` Selama di Lite:**
   - Jangan biarkan log perubahan PowerSync (`ps_crud`) menumpuk berbulan-bulan selama user masih di mode Lite. Mengirim puluhan ribu operasi CRUD satu per satu saat upgrade akan lambat dan rapuh.
   - Solusinya: matikan PowerSync total selama di Lite, gunakan **endpoint migrasi batch yang idempotent** (`/api/v1/migration/batch`) saat upgrade, dan baru nyalakan PowerSync **setelah** seluruh data historis aman masuk ke PostgreSQL.
3. **Migrasi Bisa Dilanjutkan Jika Koneksi Putus (Resumable):**
   - Koneksi HP di UMKM sering tidak stabil. Jika internet putus di tengah upload 2.000 histori transaksi saat upgrade, aplikasi harus menyimpan progres batch terakhir dan bisa mengulang dengan aman memakai `idempotency_key` tanpa membuat order ganda atau memotong stok dua kali.
4. **Cegah Klaim Ganda / Klaim Ilegal:**
   - Endpoint `register-and-claim` hanya boleh berhasil jika `tenant_id` tersebut memang belum pernah dimiliki akun cloud mana pun. Jangan pernah mengizinkan user baru mengklaim `tenant_id` yang sudah terdaftar.
5. **Pengaman Lupa PIN Saat Masih Lite:**
   - Wajib tampilkan **Kode Pemulihan Lokal (Recovery Key)** saat setup awal offline, serta beri info halus di Pengaturan bahwa menautkan email membuat akun dan data jauh lebih aman.
6. **Eksekusi Bisa Bertahap (Phased Rollout):**
   - **Tahap 1 (Rilis Lite dulu):** Cukup bangun mode `local_anonymous` + pastikan skema SQLite sudah patuh UUID & `tenant_id`. Belum perlu bikin Go backend maupun endpoint migrasi dulu.
   - **Tahap 2 (Saat Rilis Pro):** Baru bangun Go backend, PowerSync, dan alur `register-and-claim` + migrasi batch.

---

## 5. Kelebihan, Kekurangan & Risiko

### Kelebihan
- **Adopsi UMKM paling mulus:** Customer bisa coba gratis selamanya secara full offline dengan biaya server `$0`, lalu naik ke Pro kapan saja tanpa input ulang menu dan tanpa kehilangan histori penjualan.
- **Efisiensi biaya infrastruktur:** Kamu hanya menanggung biaya cloud & PowerSync untuk customer yang benar-benar upgrade ke paket berbayar.
- **Selaras penuh dengan arsitektur awal:** Memanfaatkan langsung aturan UUID, `tenant_id`, dan idempotency yang memang sudah dirancang untuk `redneck_pos`.

### Kekurangan & Risiko
- **Kompleksitas teknis paling tinggi di antara 3 opsi:** Harus merawat dua mode (`local_anonymous` vs `cloud_synced`), UX Kode Pemulihan lokal, dan mekanisme migrasi batch saat upgrade.
- **Kasus tepi jika user bikin 2 akun terpisah:** Misalnya owner sudah pakai Lite di HP A, lalu saat beli Pro malah install dan daftar akun baru di HP B alih-alih klik "Upgrade" dari HP A. Perlu edukasi jelas di layar Upgrade agar proses dilakukan dari perangkat utama yang menyimpan data Lite.
- **Risiko HP hilang sebelum upgrade:** Selama belum menautkan akun/upgrade, jika HP rusak/hilang data lokal ikut hilang (bisa dikurangi dengan fitur export backup manual).

---

## 6. Ringkasan Kecocokan

**Opsi 3 (Hybrid)** adalah pilihan paling ideal untuk `redneck_pos` jika strateginya adalah **menggaet UMKM sebanyak mungkin lewat versi Lite gratis tanpa beban server, lalu mengonversi mereka menjadi pelanggan Pro seiring bisnisnya membesar**.
