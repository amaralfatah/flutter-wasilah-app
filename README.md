# Sararia Portfolio

Aplikasi pelacak portofolio investasi pribadi, offline-first.

## Fitur

- Catat transaksi seperti di CoinMarketCap: Beli, Jual, dan Dividen (kas memakai Setor dan Tarik). Posisi, harga rata-rata, dan untung/rugi dihitung dari transaksi
- Harga pasar otomatis dari Yahoo Finance. Aset tanpa harga pasar bisa diberi harga manual
- Beranda dengan grafik nilai portofolio harian (24H sampai ALL), total untung/rugi, dan tabel aset
- Return bulanan dan tahunan
- Perbandingan return dengan IHSG, S&P 500, dan Bitcoin
- Target alokasi per kategori
- Backup dan restore database ke Google Drive (folder appdata)
- Bahasa Indonesia dan Inggris

## Arsitektur singkat

- Penyimpanan tunggal: SQLite via drift (raw SQL). Transaksi adalah sumber data; posisi dihitung ulang dari transaksi
- State: Riverpod; navigasi: go_router
- Struktur per fitur: `lib/features/<feature>/{data,providers,presentation}`

## Pengembangan

```bash
flutter pub get
dart run build_runner build --force-jit
flutter analyze
flutter test
flutter run
```

Lihat `CLAUDE.md` untuk konvensi proyek dan perintah regenerasi ikon/splash.
