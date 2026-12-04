# Rencana: portofolio berbasis transaksi (model CoinMarketCap)

Status: disetujui 2026-12-04. Branch: `feat/portfolio-transaksi`. Aplikasi untuk pemakaian pribadi (satu pengguna).

## Keputusan produk

- Transaksi adalah satu-satunya sumber data. Jenis: `buy`, `sell`, `dividend` (dividen, bunga, kupon). Tidak ada transfer.
- Setiap transaksi tampil di detail aset dan bisa diedit atau dihapus (hapus punya "Urungkan").
- Posisi dihitung ulang dari transaksi saat dibaca (tabel `holdings` dihapus di tahap 5): jumlah, harga rata-rata, modal, untung terealisasi, dividen, untung belum terealisasi, total untung/rugi.
- Metode modal: rata-rata (seperti broker Indonesia). Jual mengurangi modal secara proporsional, harga rata-rata tetap. Jumlah ≤ 1e-9 dianggap 0 dan modal direset.
- Total untung/rugi = terealisasi + belum terealisasi + dividen. Persentase sejak awal = total untung/rugi ÷ total modal beli (`totalBoughtIdr`) tanpa kas.
- Transaksi yang membuat jumlah jual melebihi yang dipegang (termasuk lewat edit/hapus) ditolak.
- Aset tanpa harga pasar: pengguna mencatat harga per unit manual (`manual_prices`).
- Kas: kuantitas = saldo IDR, harga tetap 1. Beli = setor, Jual = tarik. Tanpa biaya, tanpa dividen, tidak ikut persentase return. Kas hanya IDR.
- Dividen tidak otomatis menambah saldo kas.
- Saham IDX (`.JK`): kuantitas dalam lot, harga per lembar; faktor lot diturunkan dari `market_symbol` (`lotToShareFactor`), tidak disimpan.
- Grafik nilai portofolio harian: 24H / 7D / 30D / 90D / 1Y / ALL. 24H memakai jumlah unit hari ini × seri intraday. Hari sebelum transaksi pertama memakai `portfolio_snapshots` lama.
- Data lama: setiap holding menjadi satu transaksi Beli "Saldo awal"; snapshot lama tetap disimpan.

## Uang

- BUY: modal IDR = `(amount + fee) * fx`. `amount = quantity * lotFactor * price_per_unit` (mata uang harga).
- SELL: hasil IDR = `(amount - fee) * fx`. Untung terealisasi = hasil − porsi modal yang terjual.
- DIVIDEND: `quantity = 0`, `price_per_unit = 0`, `amount` = nilai kotor, `fee` = pajak. Pemasukan IDR = `(amount - fee) * fx`.
- Nilai pasar memakai kurs saat ini; modal memakai kurs saat transaksi.

## Skema v12 (migrasi `from < 12`)

```sql
CREATE TABLE transactions (
  id TEXT PRIMARY KEY NOT NULL,
  asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
  type TEXT NOT NULL CHECK (type IN ('buy','sell','dividend')),
  quantity REAL NOT NULL CHECK (quantity >= 0),
  price_per_unit REAL NOT NULL CHECK (price_per_unit >= 0),
  price_currency TEXT NOT NULL DEFAULT 'IDR',
  fx_rate_to_idr REAL NOT NULL DEFAULT 1 CHECK (fx_rate_to_idr > 0),
  fee REAL NOT NULL DEFAULT 0 CHECK (fee >= 0),
  amount REAL NOT NULL,
  occurred_at INTEGER NOT NULL,   -- unix detik
  note TEXT,
  created_at INTEGER NOT NULL
);
CREATE INDEX transactions_asset_time_idx ON transactions (asset_id, occurred_at, created_at);
CREATE INDEX transactions_time_idx ON transactions (occurred_at);

CREATE TABLE manual_prices (
  id TEXT PRIMARY KEY NOT NULL,
  asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE CASCADE,
  price REAL NOT NULL CHECK (price >= 0),
  currency TEXT NOT NULL DEFAULT 'IDR',
  recorded_at INTEGER NOT NULL
);
CREATE INDEX manual_prices_asset_time_idx ON manual_prices (asset_id, recorded_at DESC);

-- Cache harga penutupan harian (termasuk kurs, mis. USDIDR=X).
-- `day` = tanggal bursa setempat (pakai gmtoffset/timezone dari respons Yahoo),
-- disimpan sebagai yyyymmdd INTEGER, BUKAN tanggal UTC.
CREATE TABLE price_history (
  symbol TEXT NOT NULL,
  day INTEGER NOT NULL,
  close REAL NOT NULL,
  currency TEXT NOT NULL,
  PRIMARY KEY (symbol, day)
) WITHOUT ROWID;

CREATE TABLE price_history_meta (
  symbol TEXT PRIMARY KEY NOT NULL,
  covered_from INTEGER NOT NULL,  -- yyyymmdd
  covered_to INTEGER NOT NULL,    -- yyyymmdd
  fetched_at INTEGER NOT NULL     -- unix detik
);
```

Migrasi v12 hanya MENYALIN holdings ke transaksi; `holdings` baru di-drop di v13 (tahap 5).

| Bentuk holding | Transaksi Beli pembuka | Baris tambahan |
|---|---|---|
| Kas | qty = `current_value`, harga 1, IDR | – |
| qty & `avg_buy_price` ada | qty, harga = `avg_buy_price`, mata uang = `price_currency`; fx = `total_cost / (qty*lot*avg)` bila `total_cost` ada, selain itu 1 untuk IDR / kurs dari `asset_snapshots.fx_rate` terakhir bila ada | aset non-pasar: `manual_prices` = `current_value/(qty*lot)` IDR, tanggal `last_updated_at` |
| qty tanpa `avg_buy_price` | harga = `total_cost/(qty*lot)` IDR, atau `current_value/(qty*lot)` bila modal kosong | sama |
| hanya nilai (qty null) | qty = 1, harga = `total_cost` bila ada, selain itu `current_value` (IDR) | `manual_prices` = `current_value` |

Tanggal transaksi pembuka: `asset_snapshots.recorded_at` paling awal untuk aset itu, atau `holdings.last_updated_at`. id = `'open_' || asset_id`, note = `Saldo awal`. `created_at` = waktu migrasi.

## Lapisan domain murni (`lib/features/portfolio/domain/`)

- `TxType`, `Tx`, `Position`, `TxIssue`, `DayPrice`, `ManualPrice`, `DailyPoint`.
- `Position replay(List<Tx> txs, {double lotFactor = 1, bool isCash = false})` — urut `occurredAt`, lalu buy < dividend < sell, lalu `createdAt`, lalu `id`.
- `List<TxIssue> validateTimeline(List<Tx> txs, {double lotFactor = 1})`.
- `List<DailyPoint> dailyValueSeries(...)` — per hari: Σ qty akhir hari × harga × fx. Harga: close pasar ≤ hari → harga manual terakhir ≤ hari → harga transaksi terakhir. Kurs: close fx ≤ hari → fx transaksi terakhir. `incomplete = true` bila memakai fallback.

## Tahap

1. Domain murni + tes (paralel dengan 2).
2. Skema v12 + migrasi + tes migrasi & restore backup lama (paralel dengan 1).
3. Cache harga harian Yahoo (`fetchDaily`, `getDailyCloses`) + tes. Setelah 2.
4. Repository & controller transaksi (validasi, undo). Setelah 1 dan 2.
5. Alihkan jalur baca ke replay, v13 drop `holdings`, hapus halaman Catat nilai, provider catatan bulanan otomatis, seeder demo.
6. Form transaksi + daftar transaksi di detail aset. Setelah 5.
7. Beranda (ringkasan, 24 jam, terbaik/terburuk) + grafik harian + baris aset. Paralel dengan 6, setelah 3 dan 5.
8. Bersih-bersih + l10n + analyze/test.

Setiap tahap harus meninggalkan `flutter analyze` bersih dan `flutter test` lulus. Jangan jalankan build ini di HP berisi data asli sampai tahap 8 selesai.
