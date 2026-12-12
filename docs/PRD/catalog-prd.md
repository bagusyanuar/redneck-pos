# Feature PRD: Katalog Menu, Varian & Master Data Add-On

> **Status:** Ruang Lingkup Terkunci (Fase 2 MVP v1 — Siap Perencanaan & Implementasi)  
> **PRD Induk:** [global-prd.md](./global-prd.md)  
> **Aturan Teknis:** [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md) · [mobile-pos-ui-ux.md](../../.agents/rules/mobile-pos-ui-ux.md)  
> **Lokasi Modul Fitur:** `lib/features/catalog/`

---

## 1. Tujuan

Membangun fondasi **Katalog Menu F&B Offline-First** pada **Redneck POS Lite** yang sekaligus menjadi **layar utama kasir (*Full-Focus Register*)** setelah membuka PIN. Merchant dapat mengelola kategori, item menu, varian harga, serta **Master Data Add-On / Modifier** yang dapat dipakai ulang ke banyak menu sekaligus—dengan interaksi tap super cepat di smartphone.

---

## 2. Keputusan Produk (Terkunci)

| Topik | Keputusan | Alasan |
| --- | --- | --- |
| **Layar Landing Pasca-PIN** | **Langsung ke Katalog Kasir (`Grid 2 Kolom`)**, tanpa Bottom Navigation | Kasir langsung bekerja saat jam ramai tanpa melewati dashboard omzet; `RStickyCartBar` menguasai zona jempol bawah sepenuhnya. |
| **Varian Item** | **Per-item** (`menu_variants`, pilihan tunggal dengan harga masing-masing + preset cepat *"Hot / Ice"*, *"S / M / L"*) | Harga varian (misal Hot Rp 18.000 vs Ice Rp 20.000) umumnya berbeda di setiap menu F&B. |
| **Add-On / Modifier** | **Master Data terpisah** (`modifier_groups` + `modifier_options`) yang ditempelkan ke menu via join table | Pemilik usaha cukup membuat grup (*"Level Gula"*, *"Topping"*) satu kali dan menempelkannya ke puluhan menu tanpa ketik ulang. |
| **Foto Menu** | **Opsional** (path file lokal offline via `path_provider`) + **fallback monogram/ikon kategori tonal hangat** | UMKM bisa langsung jualan tanpa wajib foto; jika memakai foto, tetap aman 100% offline dan hemat memori. |
| **Tata Letak Kasir** | **Grid 2 Kolom** di HP portrait (adaptif 3–4 kolom di tablet) | Visual seimbang, muat ~6–8 kartu menu nyaman di satu layar smartphone dengan target sentuh luas (`>= 48dp`). |
| **Interaksi Tap vs Long-Press** | **Tap 1x** menu polos → langsung masuk keranjang; **Tap 1x** menu bervarian/add-on → buka `RBottomSheet`; **Long-press** → sheet aksi cepat | Menjaga kecepatan checkout harian sekaligus memberi akses instan untuk **Tandai Habis / Tersedia** dan **Tambah dengan Catatan** tanpa salah pencet. |
| **Toko Baru (Katalog Kosong)** | `REmptyState` di Kasir dengan CTA **"Tambah Menu Pertama"** | Merchant baru pasca-setup langsung diarahkan mengisi menu pertama tanpa bingung mencari menu pengaturan. |

---

## 3. Skema SQLite Lokal (`AppDatabase` — Siap-Upgrade ke Pro)

Seluruh tabel katalog memakai **client-generated UUID primary key (`TEXT`)**, kolom multi-tenant/sync (`tenant_id`, `outlet_id`, `device_id`), timestamp **UTC ISO-8601** (`created_at`, `updated_at`), serta **`deleted_at` (soft-delete nullable)** agar data histori pesanan masa lalu tidak rusak saat disinkronkan via PowerSync di Fase 3:

1. **`categories`**
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `name` (TEXT, wajib, trimmed)
   - `sort_order` (INTEGER, default `0`)
   - `is_active` (BOOLEAN, default `true`)
   - `deleted_at` (TEXT nullable), `created_at`, `updated_at`
2. **`menu_items`**
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `category_id` (UUID, terindeks)
   - `name` (TEXT, wajib, trimmed)
   - `description` (TEXT nullable)
   - `base_price` (INTEGER, satuan Rupiah tanpa desimal; default harga jika tidak punya varian)
   - `image_path` (TEXT nullable — path relatif/lokal file gambar)
   - `is_available` (BOOLEAN, default `true` — toggle *"Habis / Tersedia"*)
   - `track_stock` (BOOLEAN, default `false` — terhubung ke ledger stok di fase berikutnya)
   - `sort_order` (INTEGER, default `0`)
   - `deleted_at` (TEXT nullable), `created_at`, `updated_at`
3. **`menu_variants`** *(Per Menu Item)*
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `menu_item_id` (UUID, terindeks)
   - `name` (TEXT, wajib — misal `"Hot"`, `"Ice"`, `"Large"`)
   - `price` (INTEGER, harga jual varian dalam Rupiah)
   - `is_default` (BOOLEAN, default `false`)
   - `is_available` (BOOLEAN, default `true`)
   - `sort_order` (INTEGER, default `0`)
   - `deleted_at` (TEXT nullable), `created_at`, `updated_at`
4. **`modifier_groups`** *(Master Data Add-On)*
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `name` (TEXT, wajib — misal `"Level Gula"`, `"Ekstra Topping"`)
   - `selection_mode` (TEXT: `'single'` | `'multiple'`, default `'multiple'`)
   - `is_required` (BOOLEAN, default `false`)
   - `min_selections` (INTEGER, default `0`)
   - `max_selections` (INTEGER nullable — `null` berarti tanpa batas di mode `'multiple'`)
   - `sort_order` (INTEGER, default `0`)
   - `deleted_at` (TEXT nullable), `created_at`, `updated_at`
5. **`modifier_options`** *(Opsi di Dalam Master Grup Add-On)*
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `modifier_group_id` (UUID, terindeks)
   - `name` (TEXT, wajib — misal `"Less Sugar"`, `"Keju Parut"`)
   - `price_delta` (INTEGER, tambahan harga dalam Rupiah, default `0`)
   - `is_available` (BOOLEAN, default `true`)
   - `sort_order` (INTEGER, default `0`)
   - `deleted_at` (TEXT nullable), `created_at`, `updated_at`
6. **`menu_item_modifier_groups`** *(Relasi Menu ↔ Master Grup Add-On)*
   - `id` (UUID PK), `tenant_id`, `outlet_id`, `device_id`
   - `menu_item_id` (UUID, terindeks)
   - `modifier_group_id` (UUID, terindeks)
   - `sort_order` (INTEGER, default `0`)
   - `created_at`, `updated_at`

---

## 4. Alur Layar & Pemetaan `R`-Kit

```mermaid
flowchart TD
    A["PinLockPage (PIN Valid)"] --> B["CashierCatalogPage (Grid 2 Kolom)"]
    B -->|"Katalog Kosong"| B1["REmptyState: Tambah Menu Pertama"]
    B1 --> E["MenuItemFormPage"]

    B -->|"Tap 1x: Menu Polos"| C["Masuk Keranjang / RStickyCartBar"]
    B -->|"Tap 1x: Punya Varian / Add-On"| D["MenuOptionSheet (Varian + Add-On + Catatan)"]
    D --> C

    B -->|"Long-Press Kartu"| D2["QuickActionSheet (RBottomSheet)"]
    D2 -->|"Tandai Habis / Tersedia"| B
    D2 -->|"Tambah dengan Catatan"| D

    B -->|"Pojok Kanan Atas: Hub Pengaturan"| F["StoreHubPage"]
    F --> G["CatalogManagementPage (Menu, Kategori, Master Add-On)"]
    G --> H["CategoryManagementPage"]
    G --> I["ModifierMasterPage"]
    G --> E
```

### 4.1 `CashierCatalogPage` (Layar Utama Kasir)
- **AppBar:** Nama Toko dari sesi aktif (`Outfit` bold), shortcut **Open Bill** *(saat modul order aktif)*, dan tombol **Hub Menu / Pengaturan** (`LucideIcons.settings`) di pojok kanan atas.
- **Area Filter:** `RTextField` pencarian cepat (*"Cari menu..."*) + strip horizontal `RChip` kategori (*Semua* + kategori aktif berurutan).
- **Grid 2 Kolom (`SliverGrid` / `GridView.builder`):**
  - Setiap kartu dibungkus `RepaintBoundary` dengan `RCard`.
  - Thumbnail gambar lokal memakai `Image.file(..., cacheWidth: ..., cacheHeight: ...)` atau fallback **monogram/ikon kategori** berlatar tonal hangat (`surfaceContainerLow` / `primaryContainer`).
  - Nama menu maksimal 2 baris (`TextOverflow.ellipsis`), harga memakai `RMoneyText` (`tabularFigures`), dan badge ringkas jika memiliki varian (`"Varian"`) atau sedang habis (`RBadge("Habis", tone: RBadgeTone.error)`).
- **Zona Bawah:** `RStickyCartBar` (muncul/aktif saat ada item di keranjang; tanpa `BottomNavigationBar`).

### 4.2 `MenuOptionSheet` (`RBottomSheet`)
- Ditampilkan saat kasir tap menu bervarian/add-on atau memilih *"Tambah dengan Catatan"* dari menu *long-press*.
- Menampilkan:
  - Header nama item + harga dasar/terpilih (`RMoneyText` real-time).
  - Seksi **Varian** (`RRadio` / chip pilihan tunggal, wajib jika item memiliki varian).
  - Seksi **Master Add-On** per grup terpasang (`RRadio` untuk mode `'single'`, `RCheckbox` untuk mode `'multiple'`, dilengkapi `RBadge` `"Wajib"` / `"Opsional"` dan validasi batas `min_selections`/`max_selections`).
  - `RTextField` **Catatan Dapur** (opsional, misal *"less sugar, tanpa es"*).
  - `RQuantityStepper` jumlah + `RButton` utama **Tambah • Rp XX.XXX** di bawah.

### 4.3 `StoreHubPage` & Halaman Kelola Katalog (`Back-Office`)
- **`StoreHubPage`:** Hub terpusat dari ikon kanan atas Kasir (menampung: **Kelola Menu & Add-On**, **Ringkasan / Laporan**, **Stok**, **Printer**, **Pengaturan Toko**, dan **Kunci Kasir**).
- **`CatalogManagementPage`:** Daftar seluruh menu per kategori dengan pencarian, status aktif/habis, dan tab/akses ke **Kategori** & **Master Data Add-On**.
- **`CategoryManagementPage`:** Tambah/ubah/hapus-lunak kategori dan atur urutan tampil (`sort_order`).
- **`ModifierMasterPage`:** Kelola **Master Grup Add-On** beserta daftar opsi & harga tambahannya (`+Rp`), siap dipakai ulang di menu mana saja.
- **`MenuItemFormPage`:** Form tambah/ubah menu (`Nama`, `Kategori`, `Harga Dasar`, `Foto Opsional` dengan preview & tombol hapus foto, accordion/seksi `Varian` dengan tombol preset *"Hot / Ice"* & *"S / M / L"*, serta checklist tempel **Master Grup Add-On**).

---

## 5. Aturan Arsitektur & Performa

- Ikuti `lib/features/catalog/` (`domain` → `data` → `presentation`) dengan `MockFlags.catalog` (`MockDataSource` + `LocalDataSource` Drift).
- Gunakan **reactive `.watch()` streams** dari Drift SQLite sehingga perubahan status *"Habis"* (via *long-press*) atau penambahan menu baru langsung memperbarui grid kasir secara otomatis.
- Terapkan aturan performa di [mobile-pos-ui-ux.md](../../.agents/rules/mobile-pos-ui-ux.md) & [dart-flutter-standards.md](../../.agents/rules/dart-flutter-standards.md):
  - Form `MenuItemFormPage` & `ModifierMasterPage` dilarang memakai `LayoutBuilder` + `IntrinsicHeight` + `Spacer()` di dalam scroll view.
  - Gunakan `GridView.builder` / `ListView.builder` + `RepaintBoundary` + `cacheWidth`/`cacheHeight` pada thumbnail gambar lokal + `ref.watch(...select(...))`.
- Cerminkan unit & widget test di `test/features/catalog/` (validasi varian/modifier wajib, perhitungan harga varian + add-on, mapper ACL, CRUD + soft-delete Drift SQLite, dan widget test interaksi Grid + Long-press + Option Sheet).
