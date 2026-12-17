# Redneck POS (`redneck_pos`)

Aplikasi **F&B Point of Sale (POS)** mobile-first dan offline-first berbasis Flutter untuk UMKM (Dine-in & Takeaway), dengan paket berjenjang **Lite / Pro / Enterprise**.

- **Arsitektur:** Feature-First Clean Architecture (`domain` → `data` → `presentation`), `flutter_riverpod`, dan shared UI kit berawalan `R` (`lib/shared/widgets/`).
- **Data & Sinkronisasi:** SQLite lokal (`Drift` + `drift_sqlite_async`) sebagai sumber kebenaran utama agar operasional kasir tetap berjalan 100% offline. Paket **Lite** berjalan murni lokal (`$0` biaya server), sedangkan **Pro/Enterprise** mendukung sinkronisasi cloud (**PowerSync + PostgreSQL + Go backend**).
- **Target Dart SDK:** `^3.14.0`

---

## Quick Start (`Makefile`)

Proyek ini menyediakan [Makefile](./Makefile) untuk mempermudah proses menjalankan aplikasi, codegen, build, dan pengecekan kualitas kode. Jalankan `make` atau `make help` untuk melihat daftar lengkap perintah.

### 1. Persiapan Awal
```bash
make get
```

### 2. Menjalankan Aplikasi
```bash
make dev           # Run debug mode
make dev-release   # Run release mode
make widgetbook    # Preview shared R-kit components (widgetbook/main.dart)
```

> **Catatan Environment (`.env.<env>.json`):**  
> Pada mode **Lite** saat ini (tanpa panggilan server), aplikasi langsung berjalan tanpa file `.env.*.json`.  
> Saat konfigurasi server **Pro/Enterprise** sudah digunakan, `make dev` / `make staging` / `make prod` (serta target `build-*`) akan otomatis meneruskan `--dart-define-from-file=.env.<env>.json` apabila file tersebut tersedia di root proyek (sudah di-ignore di [.gitignore](./.gitignore)).

| Perintah | Fungsi |
| --- | --- |
| `make dev` / `make dev-release` | Menjalankan aplikasi (debug / release), memakai `.env.dev.json` jika ada |
| `make staging` / `make prod` | Menjalankan aplikasi dengan `.env.staging.json` / `.env.prod.json` jika ada |
| `make build-dev` / `make build-staging` | Build release APK (`.apk`) |
| `make build-prod` | Build release Android AppBundle (`.aab`) untuk Google Play Store |
| `make widgetbook` | Menjalankan preview komponen `R`-kit (`widgetbook/main.dart`) |
| `make gen` | Menjalankan `dart run build_runner build --delete-conflicting-outputs` (Drift) |
| `make format` / `make format-check` | Merapikan format Dart / cek format tanpa mengubah file |
| `make analyze` | Menjalankan `flutter analyze` |
| `make test` | Menjalankan `flutter test` |
| `make check` | Menjalankan `format` + `analyze` + `test` |
| `make verify` | Pengecekan ketat pra-commit (`format-check` + `analyze` + `test`) |
| `make get` / `make clean` | Menjalankan `flutter pub get` / `flutter clean` |

---

## Verifikasi Sebelum Commit

Pastikan pemeriksaan berikut lulus bersih tanpa error:
```bash
make verify
```
*(Setara dengan menjalankan `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, dan `flutter test`.)*

---

## Dokumentasi Proyek

- **Roadmap & Checkpoint Terkini:** [docs/ROADMAP.md](./docs/ROADMAP.md)
- **Log Keputusan Arsitektur & Produk:** [docs/DECISIONS.md](./docs/DECISIONS.md)
- **Global PRD:** [docs/PRD/global-prd.md](./docs/PRD/global-prd.md)
- **Panduan Rilis Android & Update Play Store:** [docs/deployment/android-play-store.md](./docs/deployment/android-play-store.md)
