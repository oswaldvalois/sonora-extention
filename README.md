<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/sonora-logo.png">
    <img src="docs/assets/sonora-logo-light.png" alt="SONORA" width="360">
  </picture>
</p>

<p align="center">
  <a href="#teknologi"><img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47.8-02569B?style=flat-square&logo=flutter&logoColor=white"></a>
  <a href="#teknologi"><img alt="Dart" src="https://img.shields.io/badge/Dart-3.13-0175C2?style=flat-square&logo=dart&logoColor=white"></a>
  <a href="#teknologi"><img alt="Android Studio" src="https://img.shields.io/badge/Android%20Studio-2026.2-3DDC84?style=flat-square&logo=androidstudio&logoColor=white"></a>
  <a href="#teknologi"><img alt="SQLite" src="https://img.shields.io/badge/SQLite-drift%202.35-003B57?style=flat-square&logo=sqlite&logoColor=white"></a>
  <a href="#teknologi"><img alt="AGP" src="https://img.shields.io/badge/AGP-9.1.0-3DDC84?style=flat-square&logo=gradle&logoColor=white"></a>
  <a href="#teknologi"><img alt="Kotlin" src="https://img.shields.io/badge/Kotlin-2.4.0-7F52FF?style=flat-square&logo=kotlin&logoColor=white"></a>
</p>

<p align="center">
  <a href="#status-110--mvp-lengkap"><img alt="Status" src="https://img.shields.io/badge/status-1.1.0-00B4D8?style=flat-square"></a>
  <a href="#teknologi"><img alt="Android" src="https://img.shields.io/badge/Android-minSdk%2024-3DDC84?style=flat-square&logo=android&logoColor=white"></a>
  <a href="#pengujian"><img alt="Tes" src="https://img.shields.io/badge/tes-71%20lulus-2ea44f?style=flat-square"></a>
  <a href="LICENSE"><img alt="Lisensi" src="https://img.shields.io/badge/lisensi-MIT-F5C518?style=flat-square"></a>
</p>

# SONORA

<p align="center">
  <a href="#status-110--mvp-lengkap">Fitur</a> ·
  <a href="#tangkapan-layar">Tangkapan layar</a> ·
  <a href="#teknologi">Teknologi</a> ·
  <a href="#arsitektur">Arsitektur</a> ·
  <a href="#pengujian">Pengujian</a> ·
  <a href="#log-perubahan">Log perubahan</a>
</p>

SONORA adalah pemutar musik dan video **lokal** untuk Android dengan tema **Premium Dark Aurora**. Proyek ini menggunakan Flutter dan Dart. Pemutaran berjalan offline; internet hanya dipakai untuk membaca tautan Spotify/YouTube dan mengecek pembaruan APK. Tidak ada akun, unggahan media, atau telemetri.

## Tangkapan layar

Layar 1–7 diambil dari emulator Android 16 (1080 × 2400) pada 23 November 2026, layar 8–11
pada 25 November 2026, memakai aplikasi versi 1.0.0 dengan media hasil impor.

| | | |
|:---:|:---:|:---:|
| <img src="docs/assets/screenshots/01-beranda.png" width="240" alt="Beranda"> | <img src="docs/assets/screenshots/02-pustaka.png" width="240" alt="Pustaka musik"> | <img src="docs/assets/screenshots/03-pemutar.png" width="240" alt="Now Playing"> |
| **Beranda** — sapaan, pencarian, dan rak terbaru | **Pustaka musik** — tab lagu, artis, album | **Now Playing** — kontrol lengkap dan volume |
| <img src="docs/assets/screenshots/04-antrean.png" width="240" alt="Antrean"> | <img src="docs/assets/screenshots/05-playlist.png" width="240" alt="Playlist"> | <img src="docs/assets/screenshots/06-video.png" width="240" alt="Ruang video"> |
| **Antrean** — trek aktif dan urutan berikutnya | **Playlist** — koleksi tersimpan per suasana | **Ruang video** — pustaka video lokal |
| <img src="docs/assets/screenshots/07-pengaturan.png" width="240" alt="Pengaturan"> | <img src="docs/assets/screenshots/08-impor-tautan.png" width="240" alt="Impor dari tautan"> | <img src="docs/assets/screenshots/09-hasil-spotify.png" width="240" alt="Hasil baca tautan Spotify"> |
| **Pengaturan** — tema, aksen, Reduce Motion, isi library | **Impor dari tautan** — tempel tautan Spotify/YouTube | **Hasil Spotify** — 50 lagu dibaca, 1 cocok |
| <img src="docs/assets/screenshots/10-hasil-youtube.png" width="240" alt="Hasil baca tautan YouTube"> | <img src="docs/assets/screenshots/11-playlist-tautan.png" width="240" alt="Playlist hasil impor tautan"> | |
| **Hasil YouTube** — judul video dicocokkan ke lagu lokal | **Playlist hasil tautan** — berisi lagu yang cocok | |

## Status: 1.4.0 — katalog Jamendo

Seluruh butir MVP pada PRD (`~/Unduhan/prd.md`) sudah diimplementasikan: impor media dari perangkat, pemutaran MP3 dan MP4, antrean dan playlist yang tersimpan, notifikasi media, serta pemulihan posisi terakhir.

Yang tersedia:

- **Impor media** melalui pemilih berkas sistem (Storage Access Framework) untuk audio
  (MP3, M4A, AAC, WAV, FLAC, OGG, OPUS) dan video (MP4, M4V, MKV, WEBM, 3GP), dengan
  ringkasan hasil: berhasil, duplikat, dan tidak didukung. Salinan yang kosong atau
  terpotong ditolak sebagai berkas tidak didukung, dan satu berkas gagal tidak membatalkan
  berkas lain dalam satu kali impor.
- **Metadata lokal**: judul, artis, album, durasi, dan cover di dalam berkas dibaca
  langsung di perangkat. Bila tag tidak ada, nama berkas dipakai sebagai judul.
- **Pemutaran audio** dengan play/pause, seek, volume, previous/next, shuffle, dan repeat
  (`off` berhenti di ujung antrean, `all` kembali ke awal, `one` mengulang trek aktif).
- **Pemutaran background** dengan notifikasi media, kontrol headset, dan kontrol layar kunci
  (`audio_service` + `just_audio`).
- **Pemutar video** dengan play/pause, seek, volume, dan mode layar penuh. Musik dijeda
  otomatis ketika video diputar agar hanya ada satu sumber audio.
- **Library** dengan pencarian, pengurutan, dan pengelompokan per artis/album.
- **Playlist** dengan buat, ubah nama, hapus, tambah/hapus lagu, dan ubah urutan (drag).
- **Pembuatan playlist dari Home**: satu lembar berisi tiga pilihan — mulai kosong, cari lagu
  secara universal di seluruh library (judul/artis/album) dengan pilihan banyak lagu, atau
  tempel tautan Spotify/YouTube.
- **Tampilan ekspresif**: latar aurora bergerak pelan, judul bergradasi, kartu playlist
  dengan scrim dan tombol putar, chip pengurutan Recent/A–Z/Most songs, serta rak
  Recently played di Home.
- **Intro pembuka**: logo SONORA muncul dengan skala elastis dan glow di atas gradasi
  ungu–putih yang bergerak; wordmark dan tagline menyusul, lalu memudar ke beranda.
  Ketuk untuk melewati. Native splash Android memakai ikon SONORA dan gradasi yang sama.
- **Animasi antarmuka**: kartu playlist muncul berurutan (fade + naik), umpan balik tekan
  3%, hero cover dari Home ke detail playlist, judul mengecil/memudar saat digulir, gradasi
  tombol utama bergeser pelan, dan angka statistik bertransisi. Semua animasi berhenti saat
  Reduce Motion aktif.
- **Katalog Jamendo**: tab **Online** di Library untuk mencari musik Creative Commons,
  memutar streaming, menambah ke antrean/playlist, dan mengunduhnya agar bisa diputar
  offline. Butuh client ID Jamendo gratis yang diisi di Settings; atribusi lisensi
  ditampilkan pada hasil.
- **Impor playlist dari tautan**: tempel tautan playlist/album/lagu Spotify atau playlist/video
  YouTube, SONORA membaca daftar judul beserta artisnya, mencocokkannya dengan lagu yang sudah
  ada di library, lalu membuat playlist dari lagu yang dicentang. Audio **tidak** diunduh dan
  tidak diputar dari internet; pemutaran tetap memakai berkas lokal.
- **Antrean** persisten dengan tambah, hapus, ubah urutan, dan kosongkan.
- **Persistensi**: media, playlist, antrean, riwayat putar, favorit, dan preferensi
  (aksen, Reduce Motion, repeat, shuffle, volume, posisi terakhir) bertahan setelah
  aplikasi ditutup.
- **Navigasi dynamic island**: kapsul mengambang dengan item aktif yang mengembang,
  mini player menempel di atasnya, dan label otomatis ringkas pada layar sempit atau
  skala teks besar.
- Empty state, status impor, dan pesan kesalahan yang spesifik, seluruhnya berbahasa Inggris.

Batas yang masih berlaku (jujur, bukan bug):

- Video belum menampilkan thumbnail dari frame video; kartu video memakai artwork
  prosedural. Posisi video tidak dilanjutkan setelah keluar dari pemutar.
- Tidak ada Picture-in-Picture, equalizer, atau lirik. Tidak ada streaming, akun, atau
  sinkronisasi cloud (di luar cakupan MVP menurut PRD bagian 4).
- Impor tautan hanya membaca **judul dan artis**. Lagu dari tautan yang belum ada di library
  tidak bisa diputar; impor berkasnya lebih dulu. Playlist Spotify dibaca maksimal 100 trek
  (batas halaman embed) dan daftar YouTube dipotong pada 500 lagu.
- Pembacaan tautan memakai halaman publik Spotify/YouTube, bukan API resmi. Bila struktur
  halaman berubah, impor tautan menampilkan pesan kesalahan, bukan hasil keliru.
- APK yang dihasilkan sudah **release** (R8 + tree-shaking ikon), tetapi masih ditandatangani
  kunci debug dan belum disiapkan untuk distribusi Play Store (butuh keystore rilis + AAB).

## Keputusan penting

- **Salinan berkas saat impor.** Pemilih berkas Android memberi akses sementara, sehingga
  SONORA menyalin berkas terpilih ke penyimpanan aplikasi (`<app support>/media`). Tanpa
  salinan, media tidak dapat diputar lagi setelah pemilih ditutup atau perangkat dimulai
  ulang. Berkas **asli tidak pernah dipindahkan, diubah, atau dihapus**.
- **Salinan diverifikasi setelah disalin.** Ukuran salinan dibandingkan dengan ukuran berkas
  sumber; salinan nol byte atau tidak utuh dihapus dan dilaporkan sebagai berkas tidak
  didukung. Penyedia dokumen kadang mengembalikan stream kosong tanpa galat, dan tanpa
  pemeriksaan ini baris library tercatat "tersedia" padahal berkasnya tidak bisa diputar.
- **Ketersediaan diperiksa saat aplikasi dibuka.** Salinan milik SONORA yang berkasnya sudah
  hilang ditandai tidak tersedia pada startup, sehingga library menampilkan "Berkas tidak
  ditemukan" tanpa menunggu pengguna menekan putar. URI di luar direktori media aplikasi
  tidak diperiksa.
- **Hapus dari library** menghapus baris database, salinan aplikasi, dan cover hasil
  ekstraksi. Berkas asli di perangkat tetap utuh.
- **Duplikat** dikenali dari isi berkas (SHA-256), bukan dari namanya. Berkas yang sama
  dengan nama berbeda — misalnya `lagu.mp3` lalu `lagu (1).mp3` — tetap ditolak, sedangkan
  dua berkas berbeda yang kebetulan bernama dan berukuran sama tetap diterima. Pembandingan
  hanya dilakukan terhadap baris yang ukurannya sama, dan berkas yang sudah hilang
  dibandingkan lewat nama sebagai cadangan agar impor ulang tetap mungkin.
- **Impor ganda tidak mungkin terjadi.** Baris library dan salinan berkas baru dibuat setelah
  pemeriksaan duplikat, dan salinan untuk berkas yang ditolak langsung dihapus, sehingga tidak
  ada salinan yatim yang menumpuk.
- **Shuffle** memakai urutan deterministik yang stabil: item yang sudah ada mempertahankan
  posisinya, item baru masuk di belakang, dan tidak ada item yang hilang.
- **Pemulihan posisi** tidak memutar otomatis. Aplikasi membuka trek terakhir dalam keadaan
  dijeda agar tidak mengejutkan pengguna.
- **Tombol putar video** memeriksa posisi lebih dulu: bila video sudah berada di ujung,
  pemutaran dimulai lagi dari awal; bila belum, pemutaran berlanjut dari posisi terakhir.
- **Izin**: aplikasi hanya meminta izin notifikasi (Android 13+) saat pemutaran pertama.
  Akses berkas memakai pemilih sistem sehingga tidak meminta izin seluruh penyimpanan.

## Arsitektur

```text
lib/
├── main.dart                      # startup: audio service, backend, state, MaterialApp
└── src/
    ├── app_state.dart             # SonoraState: library, playlist, antrean, pemutaran
    ├── app_shell.dart             # lima layar + dynamic island + mini player
    ├── theme.dart                 # token warna, tipografi, transisi (Reduce Motion)
    ├── artwork.dart               # monogram, artwork prosedural, ilustrasi, equalizer
    ├── data/
    │   ├── database.dart          # skema Drift (PRD bagian 7)
    │   ├── repositories.dart      # media, playlist, antrean, playback state, settings
    │   ├── backend.dart           # pembuka database + pemilik repository
    │   └── models.dart            # MediaDraft, ImportReport, PlaylistSummary
    ├── import/
    │   ├── link_playlist.dart     # pembaca tautan Spotify/YouTube
    │   └── link_match.dart        # pencocokan judul/artis ke library
    ├── media/
    │   ├── media_item.dart        # model media untuk UI
    │   ├── media_library.dart     # picker, penyimpanan aplikasi, alur impor/hapus
    │   └── media_metadata.dart    # pembaca tag ID3/Vorbis/MP4
    ├── playback/
    │   ├── audio_engine.dart      # kontrak mesin audio + implementasi tiruan
    │   ├── audio_handler.dart     # audio_service handler + adapter just_audio
    │   └── notification_permission.dart
    ├── screens/                   # home, library, playlists, videos, player, settings,
    │                              # link_import
    └── widgets/
        ├── shared.dart            # komponen bersama + alur impor
        └── dynamic_island_nav.dart
```

"Backend" pada aplikasi ini berarti lapisan layanan dan penyimpanan **lokal**, bukan
server; PRD bagian 11 menyatakan server tidak diperlukan untuk MVP.

### Skema database

`media_items`, `playlists`, `playlist_items`, `playback_state`, `queue_items`,
`app_settings` — foreign key aktif, constraint di level SQL, dan `schemaVersion` untuk
migrasi. Regenerasi kode Drift setelah mengubah skema:

```bash
dart run build_runner build
```

## Teknologi

Versi diambil dari `pubspec.yaml`, `android/settings.gradle.kts`, dan `flutter --version`
pada 23 November 2026.

| Lapisan | Teknologi | Versi | Dipakai untuk |
|---|---|---|---|
| Bahasa & UI | Flutter / Dart | 3.47.8 / SDK ^3.13.7 | seluruh antarmuka dan logika aplikasi |
| Pemutaran audio | `just_audio` | 0.10.6 | MP3, M4A, AAC, WAV, FLAC, OGG, OPUS |
| Latar belakang | `audio_service` | 0.18.19 | foreground service, `MediaSession`, notifikasi media, tombol headset |
| Fokus audio | `audio_session` | 0.2.4 | mengalah pada panggilan/audio lain |
| Pemutaran video | `video_player` | 2.14.1 | MP4, M4V, MKV, WEBM, 3GP (ExoPlayer) |
| Basis data | `drift` + `drift_flutter` | 2.35.3 / 0.3.1 | SQLite bertipe dengan migrasi skema |
| Metadata | `audio_metadata_reader` | 1.8.1 | tag ID3/Vorbis/MP4 dan cover |
| Pemilih berkas | `file_picker` | 13.3.0 | Storage Access Framework |
| Izin runtime | `permission_handler` | 12.0.0 | `POST_NOTIFICATIONS` saat pemutaran pertama |
| Direktori aplikasi | `path_provider` | 2.1.6 | `<app support>/media` dan lokasi basis data |
| Identitas | `uuid` | 4.6.0 | ID media, playlist, dan antrean |
| Android | AGP / Kotlin / JVM | 9.1.0 / 2.4.0 / 17 | `minSdk` 24, `targetSdk` 36, `applicationId` `id.sonora.sonora` |
| IDE | Android Studio | 2026.2 (AI-262) | menjalankan emulator dan profiler |
| Tipografi | Manrope | dibundel | lisensi SIL OFL, `assets/fonts/OFL.txt` |

Tidak ada SDK iklan, analitik, atau layanan awan. Satu-satunya akses jaringan adalah impor
playlist dari tautan (`dart:io` `HttpClient`, tanpa paket tambahan) yang mengambil halaman
publik Spotify/YouTube untuk dibaca judul lagunya. Tidak ada media yang diunggah atau diunduh.

## Menjalankan pemeriksaan

```bash
cd ~/Documents/Projects/sonora
export JAVA_HOME=/opt/android-studio/jbr
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$HOME/.local/opt/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Build dan pemasangan

```bash
flutter build apk --release --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
adb shell am start -n id.sonora.sonora/.MainActivity
```

APK: `build/app/outputs/flutter-apk/app-{arm64-v8a,armeabi-v7a,x86_64}-release.apk`,
atau satu APK universal lewat `flutter build apk --release`.

Setiap APK hasil build disalin ke `~/Downloads/sonora-<versi>-<abi>.apk` supaya langsung
bisa dipindahkan ke HP; jangan menaruhnya di folder lain.

### Pembaruan aplikasi

Rilis dipublikasikan di `https://github.com/oswaldvalois/sonora-extention/releases`.
**Pengaturan → App updates** memanggil GitHub API `releases/latest`, membandingkan versi,
mengunduh aset `sonora-<versi>-universal.apk`, lalu membuka installer Android. Proses ini
tidak menghapus data: Android memasang APK sebagai pembaruan selama `applicationId` dan
tanda tangannya sama.

- Tag rilis harus berbentuk `v<major>.<minor>.<patch>` (mis. `v1.3.2`) dan `version` di
  `pubspec.yaml` harus lebih tinggi dari versi terpasang.
- Updater memilih APK split sesuai ABI perangkat (`arm64`, `armeabi`, `x86_64`); aset
  universal dipakai hanya bila ABI tidak dikenali.
- Workflow rilis tersedia sebagai `tool/release-workflow.yml`. Salin ke
  `.github/workflows/release.yml` setelah token GitHub memiliki scope `workflow`
  (`gh auth refresh -s workflow`). Workflow membuat GitHub Release berisi tiga APK split +
  satu APK universal. Secret yang dibutuhkan: `ANDROID_KEYSTORE_BASE64`,
  `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- Build lokal memakai `key.properties` bila ada; jika tidak, jatuh ke kunci debug agar
  instalasi lama tetap bisa diperbarui. Untuk rilis ke publik, buat release keystore
  sendiri dan simpan cadangannya — mengganti kunci memaksa pengguna uninstall sekali.

Konfigurasi Android: `minSdk 24`, `targetSdk 36`, `applicationId id.sonora.sonora`.
Manifest memuat `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`,
`POST_NOTIFICATIONS` untuk pemutaran background, `INTERNET` untuk tautan Spotify/YouTube
dan pengecekan pembaruan, serta `REQUEST_INSTALL_PACKAGES` untuk memasang APK unduhan.
Service `com.ryanheise.audioservice.AudioService` dan receiver tombol media tetap dipakai.

## Pengujian

`flutter test` menjalankan 71 pengujian:

- `test/data_repository_test.dart` — constraint, duplikat, transaksi, dan urutan posisi.
- `test/app_state_test.dart` — antrean/repeat/shuffle, riwayat, impor, hapus media,
  persistensi antrean + playlist + posisi, dan pencarian.
- `test/duplicate_test.dart` — duplikat berbasis isi: berkas sama dengan nama berbeda
  ditolak, berkas berbeda dengan ukuran atau nama sama tetap diterima, dan berkas lama yang
  sudah hilang tidak menggagalkan impor.
- `test/media_storage_test.dart` — verifikasi ukuran salinan saat impor (nol byte dan
  terpotong ditolak, sisa berkas dibersihkan), satu berkas gagal tidak membatalkan berkas
  lain, dan pemeriksaan ketersediaan salinan saat startup.
- `test/preferences_test.dart` — pemulihan preferensi dan fallback.
- `test/link_playlist_test.dart` — pembacaan tautan Spotify (playlist, album, lagu tunggal,
  batas 100 trek), YouTube (playlist berlanjut lewat continuation, video tunggal), penolakan
  domain lain, serta pencocokan judul/artis ke library.
- `test/link_import_screen_test.dart` — layar impor tautan: lagu cocok tercentang, lagu yang
  tidak ada di library dilaporkan, lalu playlist tersimpan.
- `test/screens_test.dart` — lima layar, Now Playing, antrean, playlist, dynamic island,
  pencarian, serta anti-overflow pada lebar 360 dan skala teks 1.3.
- `test/video_player_test.dart` — posisi mulai pemutaran video: melanjutkan dari posisi
  terakhir, kembali ke awal bila sudah di ujung (termasuk toleransi beberapa milidetik),
  dan aman saat durasi belum diketahui.
- `test/widget_test.dart` — smoke test aplikasi penuh.

Widget test memakai `FakeAudioEngine` dan database di memori, sehingga tidak membutuhkan
perangkat maupun plugin native.

## Privasi dan aset

Seluruh data berada di perangkat. Tidak ada unggahan media, akun, atau telemetri.
Artwork diambil dari cover di dalam berkas bila tersedia; bila tidak, aplikasi menggambar
artwork sendiri. Font Manrope dibundel dengan lisensi SIL Open Font License
(`assets/fonts/OFL.txt`). Kode proyek memakai lisensi MIT (`LICENSE`).

## Bahasa implementasi

Aplikasi tetap ditulis dengan Flutter. Usulan menulis ulang SONORA sepenuhnya dalam Rust sudah
dikaji pada 23 November 2026 dan ditolak: MediaSession, foreground service, pemilih SAF, dan
permukaan video tetap membutuhkan Kotlin, sehingga "full Rust" tidak tercapai. Bukti dan jalur
alternatifnya ada di [`docs/rust-feasibility.md`](docs/rust-feasibility.md) dan
[`docs/adr-0001-rust.md`](docs/adr-0001-rust.md).

## Log perubahan

Riwayat proyek, terbaru di atas. Daftar ini disusun dari `git log` pada 25 November 2026 dan
diperbarui saat ada perubahan baru, pada commit yang sama dengan perubahannya.

| Tanggal | Commit | Perubahan |
|---|---|---|
| 5 Des 2026 | *(commit ini)* | Katalog Jamendo: tab Online, streaming, antrean/playlist, unduh offline, client ID di Settings; versi 1.4.0 |
| 5 Des 2026 | `8ea82ad` | Ikon aplikasi baru dari `sonora-icon.png` (semua density + aset desain); versi 1.3.5 |
| 27 Nov 2026 | `12e570c` | Intro logo animasi di gradasi ungu–putih live, ikon launcher SONORA, native splash senada; versi 1.3.4 |
| 27 Nov 2026 | `c9d521e` | Paket animasi: stagger kartu, press scale, hero cover, judul reaktif scroll, gradasi bergerak, statistik animasi; versi 1.3.3 |
| 27 Nov 2026 | `b1738ad` | Pembaruan in-app dari GitHub Releases, APK sesuai ABI, repo `sonora-extention`, versi 1.3.2 |
| 26 Nov 2026 | `2a052f0` | Updater, pemilih APK per ABI, signing opsional lewat `key.properties`, versi 1.3.1 |
| 26 Nov 2026 | `fcf5627` | Playlist builder (cari universal / tautan / kosong), Home aurora ekspresif, versi 1.3.0 |
| 25 Nov 2026 | `fa5d9f6` | Home berbasis playlist dengan empty state “Add Your Own Now!”, seluruh antarmuka berbahasa Inggris, versi 1.2.0 |
| 25 Nov 2026 | `cc37b5e` | Impor playlist dari tautan Spotify/YouTube dengan pencocokan ke library |
| 23 Nov 2026 | `3f40f24` | Duplikat dikenali dari isi berkas (SHA-256), bukan nama |
| 23 Nov 2026 | `e3ed9bd` | Perbaikan: salinan impor diverifikasi, ketersediaan media diperiksa saat aplikasi dibuka |
| 23 Nov 2026 | `983890a` | Tangkapan layar tujuh layar dan tabel teknologi di README |
| 23 Nov 2026 | `a15c4b8` | Studi kelayakan Rust dan ADR yang menetapkan Flutter sebagai bahasa implementasi |
| 30 Okt 2026 | `5bba87b` | README: jumlah pengujian dan perilaku tombol putar video |
| 30 Okt 2026 | `c133484` | Perbaikan: tombol putar memulai ulang video yang sudah selesai |
| 30 Okt 2026 | `6f7db5d` | **MVP 1.0.0** — impor media, pemutaran audio/video, persistensi penuh |
| 27 Okt 2026 | `828f819` | Lapisan data lokal SQLite dan persistensi preferensi |
| 27 Okt 2026 | `f607950` | Frontend pratinjau SONORA dengan data contoh berlabel |
| 25 Okt 2026 | `6e6d135` | Inisialisasi repositori proyek Flutter |

Perubahan berikutnya ditambahkan ke tabel ini pada commit yang sama dengan perubahannya, supaya
log tidak tertinggal dari kode.
