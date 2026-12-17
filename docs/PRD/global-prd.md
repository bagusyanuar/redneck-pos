# Redneck POS — Global Product Requirements Document (PRD)

> **Status:** Dokumen Baseline Aktif (v0.2)  
> **Pembaruan Terakhir:** 2026-12-12  
> **Referensi Utama:** [ROADMAP.md](../ROADMAP.md) · [DECISIONS.md](../DECISIONS.md) · [Opsi Auth](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md) · [PRD Auth](./auth-prd.md) · [Offline-First Guardrails](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Ringkasan Eksekutif & Visi Produk

**Redneck POS** (`redneck_pos`) adalah aplikasi **Point of Sale (POS) mobile-first dan offline-first** berbasis Flutter untuk **UMKM Food & Beverage (F&B)** di Indonesia.

Banyak pelaku UMKM memulai usaha dari satu smartphone dengan koneksi internet yang tidak stabil atau tanpa internet sama sekali, serta belum mampu membayar biaya langganan cloud di hari pertama. Redneck POS menjawab kebutuhan ini dengan memungkinkan merchant mulai **100% lokal secara gratis (paket Lite)** tanpa ketergantungan server, lalu berkembang mulus ke **sinkronisasi cloud, operasional multi-perangkat, dan manajemen multi-outlet (paket Pro / Enterprise)** tanpa kehilangan data menu maupun riwayat penjualan.

### Pilar Utama Produk
1. **Ergonomi Mobile-First:** Dirancang utama untuk smartphone (checkout di zona jempol, navigasi satu tangan yang cepat), sekaligus tetap adaptif untuk tablet dan desktop.
2. **Keandalan Offline-First Sejati:** Setiap transaksi checkout, open bill, cetak struk, dan pengurangan stok berjalan langsung ke SQLite lokal dalam transaksi atomik—tidak pernah terblokir oleh status jaringan.
3. **Masuk Gratis di Lite, Upgrade Mulus ke Pro:** Lite berjalan murni secara lokal (`$0` biaya server) sambil menyimpan record berbasis UUID yang siap multi-tenant, sehingga saat upgrade ke Pro seluruh riwayat langsung bermigrasi rapi ke PostgreSQL + PowerSync.

---

## 2. Target Pasar & Persona Pengguna

### Pasar Utama
- **F&B UMKM Umum:** Kafe, kedai kopi, warung, bakery, gerobak/kaki lima, hingga restoran kasual yang mendukung alur **Dine-in** dan **Takeaway**.

### Peran Target *(Matriks RBAC detail menyusul)*
| Peran | Tanggung Jawab Utama | Perangkat yang Biasa Dipakai |
| --- | --- | --- |
| **Owner** | Setup toko, menu & harga, manajemen staff, laporan keuangan, upgrade paket | Smartphone / tablet pribadi (on-site atau remote di Pro+) |
| **Manager** | Pengawasan shift, persetujuan PIN untuk void/refund/diskon, penyesuaian stok | Smartphone/tablet kasir bersama |
| **Cashier** | Buka/tutup shift kasir, input pesanan, checkout, catat pembayaran, cetak struk | Smartphone/tablet kasir utama |
| **Waiter / Server** *(Pro/Enterprise)* | Pemilihan meja, catat pesanan Dine-in, kirim tiket ke dapur | Perangkat mobile (tersinkronisasi via PowerSync) |
| **Kitchen / Bar Staff** *(Pro/Enterprise)* | Melihat pesanan masuk / struk tiket dapur, menandai status persiapan | Printer dapur atau perangkat KDS |

---

## 3. Model Tiering & Monetisasi

Redneck POS memakai **capability-based feature flags** (diselesaikan oleh `EntitlementService` terpusat dengan masa tenggang offline 3–7 hari untuk paket berbayar), bukan pengecekan string `plan == 'pro'` yang tersebar.

| Dimensi | **Lite** (Lokal Saja) | **Pro** (Sinkron Cloud) | **Enterprise** (Multi-Outlet) |
| --- | --- | --- | --- |
| **Model Konektivitas** | 100% SQLite Lokal (Tanpa panggilan server) | Offline-first + Sinkron Cloud PowerSync | Offline-first + Sinkron Cloud PowerSync |
| **Perangkat per Outlet** | 1 Perangkat *(TBC)* | Multi-perangkat (Kasir + Waiter/Owner) | Multi-perangkat lintas outlet |
| **Jumlah Outlet** | 1 Outlet | 1 Outlet *(TBC)* | Multi-Outlet |
| **Onboarding Auth** | Nama Toko + PIN Owner (Tanpa email) | Email + Password (atau upgrade dari Lite) | Email + Password + RBAC Terpusat |
| **Matriks Fitur Detail** | *[TBD — Sesi Berikutnya]* | *[TBD — Sesi Berikutnya]* | *[TBD — Sesi Berikutnya]* |

---

## 4. Siklus Hidup Autentikasi & Akun *(Terkunci: Opsi 3 — Hybrid)*

Spesifikasi lengkap: [option-3-hybrid-local-first-claim-on-upgrade.md](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md) dan [auth-prd.md](./auth-prd.md).

### Autentikasi Dua Lapis (Two-Layer Auth)
1. **Lapis 1 — Identitas Tenant / Perangkat:**
   - **`local_anonymous` (Lite):** Onboarding offline instan memakai Nama Toko + PIN Owner 6-digit + **Kode Pemulihan Lokal** (`RDN-XXXX-XXXX`), tanpa email/password dan tanpa panggilan server.
   - **`cloud_linked_lite` (Opsional):** Merchant secara opsional menautkan Email + Password untuk pemulihan PIN via email sambil tetap menonaktifkan PowerSync.
   - **`cloud_synced` (Pro / Enterprise):** Terautentikasi lewat Custom Go Backend (`JWT` + `Refresh Token` + `Entitlement` bertanda tangan) dengan PowerSync aktif.
2. **Lapis 2 — Kunci Harian Staff / Kasir (Semua Paket):**
   - Layar kunci **PIN Staff 4–6 digit** yang berjalan 100% offline untuk membuka kasir, berganti shift, dan persetujuan PIN Manajer (void/refund/diskon).
   - JWT yang kedaluwarsa saat offline **dilarang** mengunci kasir keluar dari UI POS selama masih berada dalam masa tenggang offline (*grace period*).

### Migrasi Upgrade Lite → Pro
- Saat upgrade, aplikasi menjalankan **registrasi akun & klaim tenant lokal satu kali** ke Go backend dengan mempertahankan `tenant_id` UUID asal perangkat.
- Record SQLite historis (katalog, staff, ledger stok, pesanan, pembayaran) diunggah melalui **endpoint migrasi batch yang idempoten dan dapat dilanjutkan** sebelum menginisialisasi PowerSync—mencegah penumpukan antrean `ps_crud` selama pemakaian Lite.

---

## 5. Modul Fungsional & Status Cakupan

> Item bertanda **`[Terkunci]`** adalah baseline arsitektur/produk yang sudah final. Item bertanda **`[TBD]`** akan dirinci menjadi ruang lingkup MVP v1 vs Pro/Enterprise pada sesi perumusan fitur berikutnya.

### 5.1 Onboarding, Auth & Manajemen Shift
- **`[Terkunci]`** Onboarding Hybrid (`local_anonymous` & `cloud_synced`), Kode Pemulihan Lokal, Kunci PIN Dua Lapis (`PBKDF2-HMAC-SHA256`, cooldown persisten 5x salah / 30 detik). *(Fase 1 Lite sudah selesai diimplementasikan — lihat [lite-local-account-prd.md](./lite-local-account-prd.md).)*
- **`[TBD]`** Manajemen shift kasir (buka/tutup modal kasir, kas masuk/keluar, rekonsiliasi uang tunai).

### 5.2 Katalog Menu *(PRD: [catalog-prd.md](./catalog-prd.md))*
- **`[Terkunci]`** Kategori, harga item, foto opsional lokal dengan fallback monogram/ikon, toggle *Habis/Tersedia* (termasuk *long-press* di kasir), dan grid 2 kolom di layar kasir.
- **`[Terkunci]`** Varian harga per item, **Master Data Grup Add-On / Modifier** (*single/multiple*, wajib/opsional), dan catatan dapur per item (*less sugar*, *tanpa es*).

### 5.3 Pengambilan Pesanan, Keranjang & Checkout
- **`[Terkunci]`** Format F&B umum mendukung **Dine-in** dan **Takeaway**.
- **`[TBD]`** Fleksibilitas alur bayar: **Bayar di muka (Pay-first)** vs **Bayar belakangan / Open Bill**.
- **`[TBD]`** Penyesuaian keranjang: diskon item/order (`Rp` / `%`), pengaturan pajak (misal PB1) & service charge, tahan/panggil pesanan (*hold/recall*), void/refund berbasis izin peran.
- **`[TBD]`** Penandaan kanal delivery opsional (GrabFood / GoFood / ShopeeFood).

### 5.4 Operasional Meja & Dapur
- **`[TBD]`** Manajemen status meja (Tersedia, Terisi, Open Bill) untuk Dine-in.
- **`[TBD]`** Cetak tiket dapur/bar vs Kitchen Display System (KDS) untuk Pro/Enterprise.

### 5.5 Pembayaran & Perangkat Keras
- **`[TBD]`** Pencatatan pembayaran manual (Tunai dengan tombol nominal cepat & hitung kembalian, QRIS Statis, EDC/Transfer Bank).
- **`[TBD]`** Integrasi QRIS Dinamis / Payment Gateway (kemungkinan Pro/Enterprise).
- **`[TBD]`** Dukungan printer thermal (Bluetooth / USB / LAN ESC/POS) untuk struk pelanggan & tiket dapur, serta pembuka laci uang RJ11.

### 5.6 Inventori & Ledger Stok
- **`[Terkunci]`** **Ledger pergerakan stok append-only** (`+qty` / `-qty` beserta alasan & reference ID)—penimpaan langsung `stock = stock - qty` dilarang.
- **`[TBD]`** Hitung stok sederhana per menu (MVP) vs pemotongan bahan baku berbasis resep / Bill of Materials (BOM).

### 5.7 Pelaporan & Analitik
- **`[TBD]`** Ringkasan penjualan harian, rincian metode pembayaran, menu terlaris, laporan shift, serta HPP / margin kotor (Pro/Enterprise).

---

## 6. Sistem Desain & Kebutuhan UX *(Terkunci)*

Telah dibangun di `lib/core/theme/` dan `lib/shared/widgets/` (21 widget reusable berawalan `R` + Widgetbook stories):
- **Palet Warna:** Crisp Off-White (`#F8F9FA`) untuk latar dengan kartu putih bersih (`#FFFFFF`), Espresso Charcoal (`#1C1917`) warna gelap utama & dasar dark surfaces, Burnt Terracotta (`#D94E28` Light / `#EF6C45` Dark) aksen CTA utama (`RButtonVariant.primary`), serta Deep Teal (`#0F766E` Light / `#2DD4BF` Dark) sebagai aksen tombol sekunder (`colorScheme.tertiary` / `RButtonVariant.accent`).
- **Aksen Semantik F&B:** Paid Emerald (`#059669`), Open Bill Amber (`#D97706`), Dine-in Cobalt (`#2563EB`), Takeaway Teal (`#0D9488`), Void/Error Crimson (`#DC2626`).
- **Tipografi & Ikon:** `Outfit` untuk judul/display, `Inter` untuk UI/isi dengan `tabularFigures` pada seluruh angka mata uang dan kuantitas (`RMoneyText`), serta `lucide_icons_flutter` untuk ikon.
- **Ergonomi Kasir Mobile & Performa 60/120fps:** Sticky checkout bar di bawah (`RStickyCartBar`), target sentuh besar (`RNumpad`, `RQuantityStepper`), bottom sheet (`RBottomSheet`) & dialog konfirmasi (`RConfirmDialog`), serta aturan rendering bebas patah-patah di `.agents/rules/mobile-pos-ui-ux.md`.
- **Arsitektur Navigasi Kasir (Full-Focus Register):**
  - Setelah PIN terbuka, aplikasi **langsung masuk ke Layar Kasir (Daftar Menu)**—tidak menggunakan dashboard omzet di halaman awal maupun `BottomNavigationBar` agar `RStickyCartBar` menguasai zona jempol bawah sepenuhnya dan menjaga privasi omzet di depan pembeli.
  - AppBar kanan atas Kasir berisi **shortcut 1-tap `Open Bill / Pesanan Aktif`** dan **tombol Hub Menu / Pengaturan** untuk mengakses fitur pendukung (Ringkasan/Dashboard Omzet, Kelola Menu, Stok Ledger, Printer Thermal, Pengaturan Toko/Paket, dan Kunci Kasir).
  - Saat katalog menu masih kosong pada toko baru, layar Kasir menampilkan `REmptyState` dengan CTA langsung **"Tambah Menu Pertama"**.

---

## 7. Arsitektur Teknis & Aturan Wajib *(Terkunci)*

- **Stack Frontend:** Flutter (Dart `^3.14.0`), `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `StreamNotifier`), Feature-First Clean Architecture (`domain`, `data`, `presentation`), batas error `Result<T>` / `Failure`.
- **Stack Data & Sinkronisasi:** SQLite Lokal (`Drift` + `sqlite_async` / `drift_sqlite_async`) + **PowerSync** + **PostgreSQL** + **Custom Go (Golang) Backend**.
- **7 Aturan Wajib (dari [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md)):**
  1. **SQLite Lokal sebagai Sumber Kebenaran Utama:** Baca/tulis POS tidak pernah terblokir panggilan jaringan.
  2. **Skema Siap-Upgrade Sejak Hari Pertama:** Primary key UUID dari klien + kolom `tenant_id`, `outlet_id`, `device_id`, `created_at`, `updated_at` pada setiap tabel tersinkronisasi sejak Lite.
  3. **Pencegahan Konflik Offline:** Ledger stok append-only + prefiks struk per perangkat (`<DEVICE_CODE>-YYMMDD-XXXX`).
  4. **Transaksi Lokal Atomik:** Checkout, pembayaran, mutasi stok, dan update open bill dijalankan dalam satu transaksi DB atomik.
  5. **Go `uploadData` yang Aman & Idempoten:** Validasi `tenant_id`/RBAC di server + `idempotency_key` pada semua write dan migrasi batch Lite → Pro.
  6. **Capability-Based Flags + Offline Grace Period:** `EntitlementService` terpusat dengan masa tenggang offline 3–7 hari untuk paket berbayar.
  7. **Nol Beban Server untuk Lite:** Saat `canCloudSync == false`, aplikasi tidak pernah menginisialisasi PowerSync maupun WebSocket.

---

## 8. Peta Jalan Bertahap (High-Level Roadmap)

| Fase | Fokus | Hasil Utama |
| --- | --- | --- |
| **Fase 0: UI & Guardrails** *(Selesai)* | Sistem desain & standar rekayasa | Token tema, 21 widget `R`-prefixed, Widgetbook, aturan arsitektur, performa & skill |
| **Fase 1: Pondasi Inti & Auth Lite** *(Sedang Berjalan — Core & Auth Lite Selesai)* | Kerangka inti sebelum modul kasir | **Selesai:** `Result`/`Failure`, `AppDatabase` (`Drift` + `sqlite_async`), Auth `local_anonymous` (Setup Toko + PIN 6-digit + Recovery Key + Lock). **Tersisa:** `EntitlementService` |
| **Fase 2: MVP v1 (POS Offline Lite)** *(Berikutnya)* | Operasional F&B harian 1 perangkat | Katalog menu, keranjang & checkout Dine-in/Takeaway, pembayaran manual, cetak struk, laporan lokal dasar, ledger stok |
| **Fase 3: Pro Cloud & Sinkronisasi** | Peluncuran Go backend + PowerSync | Go auth/entitlement/`uploadData`, migrasi batch `register-and-claim`, sinkronisasi multi-perangkat, waitstaff/dapur, laporan jarak jauh |
| **Fase 4: Enterprise & Skala** | Multi-outlet & F&B lanjutan | Manajemen multi-outlet, matriks RBAC penuh, KDS, inventori resep BOM, integrasi pembayaran dinamis |

---

## 9. Keputusan Terbuka (Agenda Brainstorming Berikutnya)

> **Checkpoint Progres:** Onboarding, Auth Lite ([auth-prd.md](./auth-prd.md) & [lite-local-account-prd.md](./lite-local-account-prd.md)), Navigasi Full-Focus Register, dan Katalog Menu ([catalog-prd.md](./catalog-prd.md)) sudah **terkunci**. Sisa topik MVP v1 di bawah ini menjadi titik lanjut sesi berikutnya:

1. **Keranjang, Open Bill, Checkout & Pembayaran Manual:** Alur Pay-first vs Open Bill, aturan Diskon (`Rp`/`%`), Pajak PB1 %, Void/Refund, pembayaran manual (Tunai/QRIS Statis/EDC), dan format nomor struk `<DEVICE_CODE>-YYMMDD-XXXX`.
2. **Stok / Inventori (`stock_movements` Ledger):** Mekanisme `track_stock` per menu, restock/penyesuaian stok, dan perilaku saat stok habis (`0`).
3. **Printer Thermal & Shift Kasir:** Cakupan Bluetooth ESC/POS (`58mm`/`80mm`) di MVP v1 dan sifat fitur Buka/Tutup Shift (opsional vs wajib).
4. **Ringkasan / Dashboard Laporan (di Hub Pengaturan):** Metrik harian/mingguan, rincian metode bayar, dan menu terlaris di Lite.
5. **Matriks Kapabilitas & `EntitlementService`:** Memfinalkan flag kapabilitas (`canCloudSync`, `maxOutlets`, `maxDevices`, `canUseMultiStaffPin`, dll.) untuk `Lite / Pro / Enterprise` setelah poin 1–4 terkunci.
