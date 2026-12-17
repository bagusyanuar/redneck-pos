# Feature PRD: Katalog Menu, Varian & Master Data Add-On

> **Status:** Ruang Lingkup Terkunci · Mock Slicing Kelola Menu & Hub Selesai (`50/50` test lulus)  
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
| **Layar Landing Pasca-PIN** | **Langsung ke Katalog Kasir (`1 Kolom Kartu Horizontal` di HP)**, tanpa Bottom Navigation | Kasir langsung bekerja saat jam ramai tanpa melewati dashboard omzet; `RStickyCartBar` menguasai zona jempol bawah sepenuhnya. |
| **Varian Item** | **One-to-many per item** (`menu_variants`, input *free text* nama + harga, bukan master data) + preset cepat (*"Hot / Ice"*, *"Regular / Large"*, *"S / M / L"*, *"Biasa / Jumbo"*) & saran nama varian lokal | Harga & makna varian (misal Hot/Ice, Paha/Dada) unik per menu; tidak membebani UMKM dengan master varian terpisah. Saat mode varian aktif, input Harga Dasar disembunyikan. |
| **Add-On / Modifier** | **Master Data terpisah** (`modifier_groups` + `modifier_options`) yang ditempelkan ke menu via join table | Pemilik usaha cukup membuat grup (*"Level Gula"*, *"Topping"*) satu kali dan menempelkannya ke puluhan menu tanpa ketik ulang. |
| **Navigasi Kelola Menu (`Back-Office`)** | **1 layar `CatalogManagementPage` ber-3 Underline Tab** (`Menu`, `Kategori`, `Add-On`) + swipeable `TabBarView` + contextual solid primary pill (`32 dp`, touch target `48 dp`) di kanan `AppBar` | Menghindari kotak pill bertumpuk; indikator terracotta & badge solid brand terinterpolasi 1:1 saat tap/swipe, sementara pill `+ Menu` / `+ Kategori` / `+ Add-On` di header menjaga area list bebas dari FAB mengambang dan tidak menabrak drag handle/`RSwitch` kartu terakhir. |
| **Gaya Bahasa (*UX Writing*)** | **Conversational & Akrab** (*"partner jualan UMKM"*) | Tombol & badge tetap singkat dan lugas untuk kecepatan kerja; empty state, helper, toast, dan dialog konfirmasi memakai bahasa Indonesia hangat (*yuk, nih, sip, tenang*). |
| **Foto Menu** | **Opsional** (path file lokal offline via `path_provider`) + **fallback asset gambar placeholder** (`assets/images/menu_placeholder.png`) di layar kasir | UMKM bisa langsung jualan tanpa wajib foto; menghindari banner gradien monogram besar di kasir sekaligus tetap aman 100% offline. |
| **Tata Letak Kasir** | **1 Kolom Kartu Horizontal** di HP portrait (adaptif 2–3 kolom di tablet/desktop) | Nama menu 1–2 baris terbaca lega tanpa terpotong, muat ~6 item per layar smartphone, dan tombol bulat `+` / `${qty}x` di kanan bawah nyaman dijangkau jempol. |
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
    A["PinLockPage (PIN Valid)"] --> B["CashierCatalogPage (1 Kolom Horizontal / Adaptif Tablet)"]
    B -->|"Katalog Kosong"| B1["REmptyState: Tambah Menu Pertama"]
    B1 --> E["MenuItemFormPage"]

    B -->|"Tap 1x: Menu Polos"| C["Masuk Keranjang / RStickyCartBar"]
    B -->|"Tap 1x: Punya Varian / Add-On"| D["MenuOptionSheet (Varian + Add-On + Catatan)"]
    D --> C

    B -->|"Long-Press Kartu"| D2["QuickActionSheet (RBottomSheet)"]
    D2 -->|"Tandai Habis / Tersedia"| B
    D2 -->|"Tambah dengan Catatan"| D

    B -->|"Pojok Kanan Atas: Hub Pengaturan"| F["StoreHubPage"]
    F --> G["CatalogManagementPage (Underline Tab: Menu | Kategori | Add-On)"]
    G -->|"Tab Kategori"| H["CategoryFormSheet (RBottomSheet)"]
    G -->|"Tab Add-On"| I["ModifierGroupFormPage"]
    G -->|"Tab Menu / Pill +"| E["MenuItemFormPage"]
    E -->|"Buat Kategori Inline"| H
    E -->|"Buat Grup Add-On Inline"| I
```

### 4.1 `CashierCatalogPage` (Layar Utama Kasir)
- **AppBar:** Nama Toko dari sesi aktif (`Outfit` bold), shortcut **Open Bill** *(saat modul order aktif)*, dan tombol **Hub Menu / Pengaturan** (`LucideIcons.settings`) di pojok kanan atas.
- **Area Filter:** `RTextField` pencarian cepat (*"Cari menu..."*) + strip horizontal `RChip` kategori (*Semua* + kategori aktif berurutan).
- **Daftar / Grid Menu Adaptif (`GridView.builder` — 1 Kolom HP, 2–3 Kolom Tablet):**
  - Setiap kartu horizontal (`~108 dp`) dibungkus `RepaintBoundary` dengan `RCard` (`elevated` default, `outlined` aksen Terracotta saat `cartQty > 0`).
  - Thumbnail kiri (`88×88 dp`, rounded `12 dp`) memakai foto lokal `Image.file(..., cacheWidth: ..., cacheHeight: ...)` atau fallback gambar placeholder `assets/images/menu_placeholder.png`.
  - Konten kanan menampilkan nama menu maks 2 baris (`TextOverflow.ellipsis`), metadata ringkas opsional (varian/add-on/deskripsi), harga `RMoneyText` (`tabularFigures`) di kiri bawah, serta tombol bulat kanan bawah (`+` gelap saat `qty == 0`, lingkaran Terracotta `${qty}x` saat ada di keranjang, atau `RBadge("Habis")` saat tidak tersedia).
- **Zona Bawah:** `RStickyCartBar` berbentuk **floating Espresso pill** (`#1C1917` + tombol `Bayar` Terracotta) yang tersembunyi saat keranjang kosong dan muncul halus di atas list begitu ada item di keranjang; tanpa `BottomNavigationBar`.

### 4.2 `MenuOptionSheet` (`RBottomSheet`)
- Ditampilkan saat kasir tap menu bervarian/add-on atau memilih *"Tambah dengan Catatan"* dari menu *long-press*.
- Menampilkan:
  - Header nama item + harga dasar/terpilih (`RMoneyText` real-time).
  - Seksi **Varian** (`RRadio` / chip pilihan tunggal, wajib jika item memiliki varian).
  - Seksi **Master Add-On** per grup terpasang (`RRadio` untuk mode `'single'`, `RCheckbox` untuk mode `'multiple'`, dilengkapi `RBadge` `"Wajib"` / `"Opsional"` dan validasi batas `min_selections`/`max_selections`).
  - `RTextField` **Catatan Dapur** (opsional, misal *"less sugar, tanpa es"*).
  - `RQuantityStepper` jumlah + `RButton` utama **Tambah • Rp XX.XXX** di bawah.

### 4.3 `StoreHubPage` & Halaman Kelola Katalog (`Back-Office`)
- **`StoreHubPage`:** Hub terpusat dari ikon kanan atas Kasir (menampung: **Kelola Menu & Add-On**, **Ringkasan / Laporan**, **Stok**, **Printer**, **Tema Gelap**, dan **Kunci Kasir**).
- **`CatalogManagementPage`:** Layar kelola terpadu dengan 3 **Underline Tab** (`Menu`, `Kategori`, `Add-On`) beserta counter badge solid brand (`colorScheme.primary`) yang terinterpolasi 1:1 bersama garis indikator `TabController.animation`, dipasangkan dengan swipeable `TabBarView` dan contextual solid primary pill (`+ Menu`, `+ Kategori`, `+ Add-On`, tinggi `32 dp` di dalam touch target `48 dp`) pada `AppBar`.
  - **Tab `Menu` (`CatalogMenuTabSection`):** Search Bar `RTextFieldSize.small` (`~42 dp`, `outlined`) + tombol filter status `42 dp` (`RBottomSheet`: *Semua Status / Yang Tersedia Aja / Yang Lagi Habis*) + strip chip kategori `RChipSize.compact` (`32 dp`, `RChipVariant.solid`, tanpa `count`) + list vertikal kartu menu dengan `RSwitchSize.small` (`38×22 dp` visual, `48×48 dp` area sentuh).
  - **Tab `Kategori` (`CatalogCategoryTabSection` & `CategoryFormSheet`):** Daftar kategori dengan subteks ramah (`"Ada X menu"` / `"Belum ada menu"`), drag-and-drop `ReorderableListView` via drag handle `LucideIcons.gripVertical` (`48×48 dp`), `CatalogInfoBanner` berlatar *info tint* (`"Mau atur urutan kategori?"`) yang muncul saat kategori `> 1` dan otomatis hilang setelah 1× geser atau ditutup manual (`×`), serta `CategoryFormSheet` (`showCloseButton: false`, ikon hapus `LucideIcons.trash2` di `headerTrailing`, footer fokus 1 tombol full-width `Simpan Perubahan` / `Simpan Kategori`) dengan proteksi hapus bila kategori masih berisi menu.
  - **Tab `Add-On` (`CatalogModifierTabSection`):** `CatalogInfoBanner` bernuansa brand (`"Bahan lagi habis?"`) + daftar kartu grup Add-On yang memfokuskan tengah kartu pada compact interactive `RBadge` (`~26–28 dp`) untuk langsung menandai pilihan habis/tersedia lintas menu, serta footer berpemisah tipis untuk aturan bahasa alami (`"Wajib pilih 1"`, `"Bebas pilih (maks. X)"`) dan status pemakaian (`"Belum dipakai"` / `"Dipakai X menu"`).
- **`MenuItemFormPage`:** Form tambah/ubah menu (`DETAIL MENU`, `Nama`, `Kategori` + shortcut **Buat Kategori Baru** inline, preview foto opsional beraksen `outlined` Terracotta & pilihan warna monogram, `HARGA & VARIAN` dengan switch **Menu ini punya varian?**, preset cepat + saran `Sering dipakai` + penanda `Default` + `+ Tambah Varian` `outlined` Terracotta, `PILIHAN ADD-ON` + shortcut **Buat Grup Baru** inline, `STATUS & STOK MENU` dengan switch ketersediaan & preview `Pantau Stok Menu` berbadge `Segera`, serta hapus menu aman via `RConfirmDialog`).
- **`ModifierGroupFormPage`:** Form tambah/ubah Grup Add-On (`INFO & ATURAN ADD-ON`, `Nama Grup Add-On`, kartu pilihan 2 kolom beraksen brand `Pilih 1` / `Pilih Banyak` lengkap dengan contoh, switch `Wajib dipilih?`, `Maksimal Boleh Pilih`, serta `DAFTAR PILIHAN` dengan kartu dinamis `Nama`, `Tambah Harga`, status `Tersedia/Habis`, dan `+ Tambah Pilihan` `outlined` Terracotta di bawah daftar).

---

## 5. Aturan Arsitektur & Performa

- Ikuti `lib/features/catalog/` (`domain` → `data` → `presentation`) dengan `MockFlags.catalog` (`MockDataSource` + `LocalDataSource` Drift).
- Gunakan **reactive `.watch()` streams** dari Drift SQLite sehingga perubahan status *"Habis"* (via *long-press* atau `RSwitch`) atau penambahan menu baru langsung memperbarui grid kasir secara otomatis.
- Terapkan aturan performa di [mobile-pos-ui-ux.md](../../.agents/rules/mobile-pos-ui-ux.md) & [dart-flutter-standards.md](../../.agents/rules/dart-flutter-standards.md):
  - `CatalogManagementPage` memakai `Scaffold(resizeToAvoidBottomInset: false)` (search bar berada di atas sehingga aman dari keyboard, mencegah *re-layout* `TabBarView` dan `ListView` di setiap frame animasi keyboard) + `ScrollViewKeyboardDismissBehavior.onDrag` pada daftar menu.
  - Setiap tab `TabBarView` dibungkus `AutomaticKeepAliveClientMixin` + `RepaintBoundary` agar geseran tab horizontal berjalan halus tanpa membongkar-pasang kartu ulang.
  - Form `MenuItemFormPage` & `ModifierGroupFormPage` dilarang memakai `LayoutBuilder` + `IntrinsicHeight` + `Spacer()` di dalam scroll view.
  - Gunakan `GridView.builder` / `ListView.separated` + `RepaintBoundary` + `cacheWidth`/`cacheHeight` pada thumbnail gambar lokal + `ref.watch(...select(...))`.
- Cerminkan unit & widget test di `test/features/catalog/` (validasi varian/modifier wajib, perhitungan harga varian + add-on, mapper ACL, CRUD + soft-delete Drift SQLite, dan widget test interaksi Kelola Menu, Grid, Long-press, & Option Sheet).
