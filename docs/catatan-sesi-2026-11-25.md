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

## Rencana berikutnya (belum dieksekusi)

Pengguna ingin merombak hampir seluruh APK: menambah fitur baru dan menghapus fitur lama yang
tidak sesuai selera. Brainstorming dimulai dari pertanyaan arah:

1. Tetap offline-only, atau boleh online (streaming/unduh)?
2. Data lama harus selamat (perlu migrasi) atau boleh mulai dari skema bersih?
3. Identitas visual: pertahankan Premium Dark Aurora atau ganti total?
4. Target pemakaian: pemutar musik pribadi, pemutar video, atau pengelola koleksi?

## Cara melanjutkan

- Sesi asli tersimpan otomatis di
  `~/.omp/agent/sessions/-tmp/2026-11-25T07-15-21-925Z_01a2118f-1ec5-7250-b428-995672571dcc.jsonl`
  (judul: “🎵 SONO: Rework home screen to show playlists”).
- Repo: `~/Documents/Projects/sonora`, branch `main`, working tree bersih.
- Flutter SDK: `/home/castro/development/flutter/bin/flutter`.
- Build: `flutter build apk --release --split-per-abi`.
- Uji cepat di emulator: `emulator -avd qrgen36 -no-snapshot-save`, lalu
  `flutter build apk --debug --target-platform android-x64` dan `adb install -r`.
