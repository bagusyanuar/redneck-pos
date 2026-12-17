# Android Play Store Deployment & App Update Guide

> **Jenis Dokumen:** Referensi *On-Demand* (Rilis Android & Strategi Update)  
> **Referensi Terkait:** [ROADMAP.md](../ROADMAP.md) · [DECISIONS.md](../DECISIONS.md) · [Platform & Security Rules](../../.agents/rules/platform-and-security.md) · [Android Build Check Skill](../../.agents/skills/android-build-check/SKILL.md)

Dokumen ini merangkum persiapan rilis Android ke Google Play Store untuk **redneck_pos**, alur *release tracks* (sebelum publish ke publik), serta mitigasi mekanisme notifikasi update agar tetap aman bagi operasional kasir offline-first.

---

## Status Repo Saat Ini (Pre-Release TODOs)

Sebelum rilis pertama ke Play Console, perhatikan kondisi konfigurasi Android saat ini:
- **`android/app/build.gradle.kts`:**
  - `applicationId` dan `namespace` masih memakai `"com.example.redneck_pos"` (wajib diganti sebelum publish; Play Store menolak `com.example.*` dan `applicationId` tidak bisa diubah setelah rilis pertama).
  - `buildTypes.release` masih memakai `signingConfig = signingConfigs.getByName("debug")` (wajib diganti dengan release upload signing).
- **`android/app/src/main/AndroidManifest.xml`:**
  - `android:label` masih `"redneck_pos"` (sesuaikan ke nama tampil aplikasi, misal `"Redneck POS"`).
  - Pastikan semua `<uses-permission>` (termasuk izin Bluetooth printer saat modul printer diimplementasikan) sesuai kebutuhan SDK target.
- **`.gitignore`:**
  - Saat ini belum mencantumkan aturan ignore untuk file signing (`android/key.properties`, `*.jks`, `*.keystore`). Wajib ditambahkan sebelum membuat file keystore lokal.

---

## 1. Signing, `applicationId`, dan Keamanan Keystore

1. **Tetapkan `applicationId` final** di `android/app/build.gradle.kts` (misal domain terbalik milik sendiri, bukan `com.example.*`).
2. **Buat Upload Keystore (`upload-keystore.jks`)** menggunakan `keytool` dan simpan di luar folder yang ikut ter-commit.
3. **Konfigurasi `android/key.properties`** (hanya lokal / CI secret, **dilarang keras** di-commit ke Git):
   - Tambahkan `*.jks`, `*.keystore`, dan `**/key.properties` ke `.gitignore` sebelum file dibuat.
   - Simpan cadangan *upload keystore* + password-nya di password manager / backup aman terenkripsi.
4. **Aktifkan Play App Signing** di Google Play Console (standar wajib untuk aplikasi baru), sehingga Google mengelola *app signing key* utama dan keystore lokal berperan sebagai *upload key*.

---

## 2. Versioning & Release Tracks (Play Console)

### Aturan Versioning (`pubspec.yaml`)
- Format: `version: <versionName>+<versionCode>` (saat ini `1.0.0+1`).
- **`versionCode` (angka setelah `+`) wajib selalu naik** untuk setiap file `.aab` baru yang di-upload ke Play Console (tidak boleh sama atau mundur).
- Git tag boleh memakai pola Release Candidate (misal `v1.0.0-rc.1`, `v1.0.0-rc.2`, `v1.0.0`), tetapi setiap build `.aab` RC tetap wajib menaikkan `versionCode` (misal `1.0.0+1` → `1.0.0+2`).

### Alur Track (Analog dengan `dev -> staging -> production`)
1. **Internal Testing** *(QA / Tim Sendiri)*
   - Tersembunyi dari pencarian Play Store publik; hanya akun Gmail yang terdaftar di daftar tester yang bisa install/update lewat link undangan.
   - Tersedia cepat (hitungan menit, tanpa menunggu review publik yang panjang).
2. **Closed Testing** *(Staging / Tester Terbatas)*
   - Masih privat untuk grup tester tertentu.
   - *Catatan:* Untuk akun developer **Personal** baru di Play Console, Google mewajibkan melewati Closed Testing dengan jumlah tester & durasi tertentu sebelum tombol rilis ke Production dibuka.
3. **Production** *(Rilis Publik)*
   - Gunakan fitur **Promote release** di Play Console untuk menaikkan `.aab` yang sudah lolos uji dari *Internal Testing* / *Closed Testing* ke *Production* tanpa perlu build ulang.

---

## 3. Pemisahan Environment (`Lite` vs `Pro/Enterprise`)

Track Play Store hanya mengatur **siapa yang bisa mengunduh aplikasi**, tidak otomatis mengganti URL server atau database.
- **Lite Tier:** Berjalan 100% di SQLite lokal (`$0` biaya server), sehingga tidak bergantung pada environment server.
- **Pro / Enterprise Tier:** Saat Go backend & PowerSync aktif, pisahkan konfigurasi build *staging* (untuk Internal/Closed Testing) dan *production* menggunakan `--dart-define` (atau `--dart-define-from-file` yang di-ignore dari Git) atau Flutter *flavors* agar build testing tidak pernah mengirim data ke server production.

---

## 4. Mitigasi Pemberitahuan Update (`In-App Update` untuk POS Offline-First)

### Mekanisme Hybrid yang Dipakai
1. **Default — Google Play `in_app_update` (Mode `Flexible`):**
   - Menggunakan Play Core API langsung ke Google Play Store di perangkat user (**`$0` server cost** — ideal untuk Lite dan umum dipakai semua tier).
   - Update di-download di background sementara kasir tetap bisa berjualan.
2. **Darurat / Breaking Change — Mode `Immediate` (+ Cek `min_supported_version` di Pro+):**
   - Hanya dipakai jika ada bug transaksi fatal atau perubahan skema/kontrak API yang memutus kompatibilitas.
   - Untuk **Pro/Enterprise**, Go backend dapat mengembalikan `min_supported_version` (saat auth / sync / refresh entitlement) untuk memicu dialog wajib update atau `Immediate` update sebelum PowerSync berjalan.

### Aturan Wajib UX Kasir & Keamanan Data Lokal
- **Jangan pernah memotong transaksi aktif:** Lakukan pengecekan update hanya di titik aman (saat *cold start* sebelum masuk layar kasir, atau di `StoreHubPage` / Pengaturan dengan badge *"Update tersedia"*).
- **Tahan *Install & Restart* saat sibuk:** Pada mode `Flexible`, setelah download selesai, tunda prompt/aksi `completeUpdate()` (restart app) sampai keranjang belanja kosong / kasir tidak sedang memproses pembayaran.
- **Fail silently saat offline:** Jika perangkat sedang offline atau Play Store API gagal/timeout, abaikan error secara diam-diam. Operasional kasir lokal **tidak boleh** terblokir hanya karena gagal cek update.
- **Keamanan migrasi SQLite (`Drift`):** Setiap rilis yang mengubah skema tabel wajib memiliki `MigrationStrategy` yang teruji agar data lokal kasir (katalog, open bill, transaksi, dan antrean `ps_crud` yang belum sempat tersinkron) tetap utuh setelah app ter-update.

---

## 5. Cara Menguji Pemberitahuan Update Sebelum Publish ke Publik

### A. Mode Development Lokal (`flutter run` / Debug APK)
API `in_app_update` dari Google Play Store **tidak akan muncul** pada build yang di-install langsung via `flutter run` atau sideload APK (`adb install`), karena Play Core memverifikasi bahwa app ter-install langsung dari Google Play Store dengan *release signing key* yang cocok.

Untuk pengujian harian saat coding:
- Bungkus pemanggilan Play Store di balik abstraksi **`AppUpdateService`** (dan Riverpod provider, sejalan dengan pola `MockFlags`).
- Gunakan override provider / mock flag di mode debug & widget test untuk memverifikasi seluruh skenario:
  - `noUpdate`
  - `flexibleAvailable`
  - `flexibleReadyToInstall` (uji perilaku saat keranjang terisi vs kosong)
  - `immediateRequired`
  - `offlineOrError` (pastikan *fail silently* dan alur kasir tetap lancar)

### B. Pengujian Real Play Store Sebelum Rilis Publik
Gunakan track **Internal Testing** di Play Console:
1. Upload build `.aab` versi lama (misal `1.0.0+1`) ke **Internal Testing**.
2. Install aplikasi di HP tester **melalui link Play Store Internal Testing** (jangan ditimpa dengan `flutter run`).
3. Naikkan versi di `pubspec.yaml` menjadi `1.0.0+2`, build `.aab` baru, lalu upload ke **Internal Testing**.
4. Buka kembali app `1.0.0+1` di HP tester tersebut → Google Play Store akan mendeteksi `1.0.0+2` dan memicu dialog *In-App Update* asli persis seperti di *Production*, sementara aplikasi tetap tersembunyi dari publik.

---

## 6. Checklist Pra-Build Rilis

Sebelum membuat `.aab` untuk di-upload ke Play Console, jalankan seluruh langkah di [android-build-check/SKILL.md](../../.agents/skills/android-build-check/SKILL.md):
1. `dart format --output=none --set-exit-if-changed .`
2. `flutter analyze` (wajib `No issues found!`)
3. `flutter test` (seluruh test wajib lulus)
4. Audit `pubspec.yaml`, `AndroidManifest.xml`, `build.gradle.kts`, dan pastikan tidak ada secret/credential di repo.
5. `flutter build appbundle --release`
