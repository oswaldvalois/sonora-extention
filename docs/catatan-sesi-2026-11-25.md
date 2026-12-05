# Catatan sesi — 25 November 2026

Dokumen ini merangkum sesi kerja yang berakhir pada 25 November 2026 agar pekerjaan bisa
dilanjutkan tanpa membaca ulang seluruh percakapan.

## Status terakhir

| Item | Nilai |
|---|---|
| Versi app | `1.2.0` (`versionCode 2003`) |
| Commit terakhir | `fa5d9f6` — mosaic mengikuti lengkung kartu |
| APK | `~/Downloads/sonora-1.2.0-arm64.apk` (22 MB), `sonora-1.2.0-arm32.apk` (20 MB) |
| Tanda tangan | sertifikat debug `04feda74…`, sama sejak 1.0.0 → update tanpa uninstall |
| Verifikasi | `flutter analyze` bersih, `flutter test` 71 lulus |

## Pekerjaan yang selesai di sesi ini

1. **Home berbasis playlist** — grid 2 kolom berisi semua playlist (mosaic cover 2×2, nama,
   jumlah lagu). Tap kartu membuka detail playlist. Search lagu tetap tersedia.
2. **Empty state** — bila belum ada playlist sama sekali, tampil teks `Add Your Own Now!`
   dengan tombol `Create playlist`.
3. **Tab Playlist** — tidak lagi diblok oleh library kosong; playlist selalu terlihat.
4. **Seluruh UI berbahasa Inggris** — termasuk pesan galat di lapisan data, dialog, tooltip,
   dan snackbar. Kunci internal (`off/one/all`, `available`) tetap.
5. **Perbaikan layout** — `PlaylistMosaic` sekarang memakai Column/Row 2×2 dengan
   `ClipRRect`, jadi tidak meluber keluar kartu pada grid.
6. **Konvensi APK** — setiap hasil build disalin ke `~/Downloads/sonora-<versi>-<abi>.apk`
   (tercatat di README bagian Build dan pemasangan).

## Aturan yang berlaku mulai sekarang

- **Jangan eksekusi perubahan apa pun sebelum pengguna mengetik "gas".** Fase sekarang hanya
  brainstorming; dokumen/spec boleh, kode tidak.
- APK hasil build selalu ditaruh di `~/Downloads`, bukan `~/Unduhan/sonora-apk`.
- Setelah build rilis: perbarui `~/Downloads`, jalankan `flutter analyze` + `flutter test`,
  dan commit terpisah untuk perubahan kode vs dokumentasi.

## Rencana besar (masih berjalan)

Langkah pertama — playlist builder dan wajah baru Home — sudah dieksekusi di 1.3.0.
Pertanyaan arah sisanya masih terbuka:

1. Tetap offline-only, atau boleh online (streaming/unduh)?
2. Data lama harus selamat (perlu migrasi) atau boleh mulai dari skema bersih?
3. Identitas visual: pertahankan Premium Dark Aurora atau ganti total?
4. Target pemakaian: pemutar musik pribadi, pemutar video, atau pengelola koleksi?

## Pembaruan 26 November 2026 — versi 1.3.0

- **Playlist builder dari Home**: satu sheet berisi tiga pilihan — cari lagu secara universal
  di seluruh library (multi-pilih), impor tautan Spotify/YouTube, atau mulai dari playlist
  kosong.
- **Home ekspresif**: latar aurora bergerak (berhenti saat Reduce Motion), judul bergradasi,
  chip urutan Recent/A–Z/Most songs, kartu playlist dengan scrim + tombol putar, rak
  Recently played, dan empty state berbingkai gradasi.
- **Aurora untuk semua tab** lewat `AppShell`; widget baru di `lib/src/widgets/aurora.dart`,
  alur pembuatan playlist di `lib/src/screens/playlist_flow.dart`.
- Versi `1.3.0+4`, commit `fcf5627`, 72 pengujian lulus, APK di
  `~/Downloads/sonora-1.3.0-arm64.apk` dan `-arm32.apk`.
- Catatan online: izin `INTERNET` hanya dipakai membaca daftar judul dari halaman
  Spotify/YouTube. Pencarian universal saat ini menelusuri library lokal; streaming atau
  pencarian katalog online belum diimplementasikan (butuh arsitektur dan keputusan hukum
  tersendiri).

## Cara melanjutkan

- Sesi asli tersimpan otomatis di
  `~/.omp/agent/sessions/-tmp/2026-11-25T07-15-21-925Z_01a2118f-1ec5-7250-b428-995672571dcc.jsonl`
  (judul: “oprek sonora”).
- Repo: `~/Documents/Projects/sonora`, branch `main`, working tree bersih.
- Flutter SDK: `/home/castro/development/flutter/bin/flutter`.
- Build: `flutter build apk --release --split-per-abi`.
- Uji cepat di emulator: `emulator -avd qrgen36 -no-snapshot-save`, lalu
  `flutter build apk --debug --target-platform android-x64` dan `adb install -r`.

## Pembaruan 27 November 2026 — versi 1.3.2

- **Updater in-app**: Settings → App updates mengecek GitHub Releases
  (`oswaldvalois/sonora-extention`), memilih APK sesuai ABI perangkat, mengunduh dengan
  progres, lalu membuka installer Android. Data dipertahankan karena package dan signing
  key sama.
- **Repo baru**: `https://github.com/oswaldvalois/sonora-extention` (remote `origin`);
  `Ellbaayy/sonora` disimpan sebagai remote `upstream` (hanya baca).
- **Rilis**: `v1.3.1` dan `v1.3.2` berisi APK arm64, armeabi-v7a, x86_64, dan universal.
  Signing memakai debug keystore yang sama (`04feda74…`) dan disimpan sebagai secret
  Actions agar build CI tetap bisa menimpa instalasi lama.
- **Workflow CI** ada di `tool/release-workflow.yml`; untuk mengaktifkannya jalankan
  `gh auth refresh -s workflow`, salin ke `.github/workflows/release.yml`, lalu push.
- Verifikasi di emulator: 1.3.1 → cek pembaruan → unduh 23 MB → installer → 1.3.2 terpasang;
  playlist “Keep Me” tetap ada.

## Pembaruan 27 November 2026 — versi 1.3.3 (animasi)

- Staggered reveal kartu playlist, press scale 0.97, hero cover Home → detail playlist,
  judul reaktif scroll, gradasi tombol utama bergeser (8 dtk), statistik bertransisi.
- Semua animasi menghormati Reduce Motion dan `AuroraBackdrop.animationsEnabled`
  (dimatikan di widget test agar `pumpAndSettle` tidak menunggu animasi tak berhenti).
- Rilis `v1.3.3` di GitHub; APK arm64/arm32 di `~/Downloads/sonora-1.3.3-*`.
- Verifikasi emulator: Home, hero flight, dan mode Reduce Motion; 75 tes lulus.

## Pembaruan 27 November 2026 — versi 1.3.4 (intro)

- **Intro pembuka**: logo SONORA skala elastis + glow di atas gradasi ungu–putih yang
  bergerak (CustomPainter), wordmark + tagline menyusul, lalu fade ke beranda. Ketuk untuk
  melewati; Reduce Motion memakai versi 900 ms tanpa gerak.
- **Ikon launcher** digenerate dari `BrandMark` (golden test sementara) untuk semua density;
  native splash Android memakai gradasi senada tanpa ikon Flutter.
- **Status bar** intro memakai ikon gelap; setelah intro kembali ke ikon terang.
- Verifikasi emulator lewat screenrecord; rilis `v1.3.4`; 75 tes lulus.

## Pembaruan 5 Desember 2026 — versi 1.3.5 (ikon baru)

- Ikon aplikasi diganti dari `~/Downloads/sonora-icon.png`: seluruh density mipmap,
  adaptive icon (`mipmap-anydpi-v26` + foreground 432 px), dan aset Flutter
  `assets/images/sonora-icon.png` untuk logo intro.
- Native splash ikut memakai ikon baru; intro menampilkan artwork yang sama.
- Rilis `v1.3.5` diunggah lewat REST API (gh sempat 401); aset arm64, armeabi-v7a,
  x86_64, universal lengkap. Verifikasi launcher + splash di emulator.

## Pembaruan 5 Desember 2026 — versi 1.4.0 (katalog Jamendo)

- Migrasi DB v2: kolom `source`, `external_id`, `stream_url`, `artwork_url`, `license_url`
  pada `media_items`; data lama otomatis `local`.
- Tab **Online** di Library: cari Jamendo, streaming via `just_audio`, tambah ke antrean/
  playlist, unduh untuk offline. Client ID diisi di Settings (atau `--dart-define`).
- Remote item memakai ID stabil `jamendo-<id>`; saat diunduh berubah jadi `local` tanpa
  memutus referensi playlist/antrean.
- Perbaikan: dialog client ID sekarang memiliki controller sendiri (menghindari assertion
  `_dependents.isEmpty` saat dialog ditutup lalu pindah tab).
- 83 tes lulus; rilis `v1.4.0`.

## Rombak UI — 1.5.0

- Font display **Bebas Neue** (OFL) ditambahkan untuk judul layar besar.
- **Home**: judul raksasa bertumpuk "Your playlists" dengan gradasi putih→violet→cyan, label sapaan berhuruf kapital, kartu playlist dengan gradasi scrim, tombol play overlay, header paralaks ringan saat scroll.
- **Player**: cover besar dengan glow violet + radial gradient di belakangnya, badge LIVE cyan saat memutar, bayangan bawah yang dalam.
- **Header layar** (Library / Playlist / Video / Settings): ganti judul `headlineMedium` menjadi `displayLarge` Bebas Neue uppercase 44pt.
- Tes ekspektasi teks header diperbarui (uppercase), 83 tes lulus.
- Tidak mengubah perilaku data, playback, atau impor.
