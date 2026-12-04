# Rencana: portofolio berbasis transaksi (model CoinMarketCap)

Status: selesai 2026-12-04 (tahap 1-9 sudah dikerjakan; tabel `holdings` dihapus di v13). Branch: `feat/portfolio-transaksi`. Aplikasi untuk pemakaian pribadi (satu pengguna).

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

## Navigasi dan tampilan (disetujui 2026-12-04)

### Keputusan

- Tab bawah tinggal tiga: **Beranda · Portofolio · Target**. Setelan sudah dipindah ke ikon gerigi di kanan atas Beranda (rute biasa `/settings`, bukan tab). Tab Histori dilebur ke Beranda di tahap 7.
- Beranda hanya punya satu grafik nilai, yaitu grafik harian (24H / 7D / 30D / 90D / 1Y / ALL) yang bisa digeser untuk melihat nilai per tanggal. Angka 24 jam di bawah nilai total tidak ikut berubah saat periode grafik diganti.
- Tombol bagikan di Beranda cukup satu.
- Tabel return bulanan dan tahunan dipindah ke halaman sendiri, dibuka lewat baris "Return bulanan & tahunan" di bawah grafik. Nilai per bulan diambil dari nilai akhir bulan pada grafik harian, dan return per bulan dihitung dengan `periodReturn`.
- Rincian untung/rugi: Belum terealisasi, Terealisasi, dan Dividen tetap terpisah. Baris bernilai 0 disembunyikan. Rincian bisa dilipat (tertutup secara bawaan), dan tanda ⌄ hanya muncul kalau ada dua baris atau lebih.
- Bagian terbaik/terburuk 24 jam dihapus, karena tidak berguna untuk investasi jangka panjang.
- Kartu "Target tercapai" pindah dari Beranda ke bagian paling atas tab Target.
- Kartu "Dibanding pasar" di Beranda selalu menghitung sejak awal, tidak ikut periode grafik. Isinya persentase saja.
- Bagian yang datanya masih kosong disembunyikan: kartu perbandingan baru muncul setelah ada Beli pertama, dan kartu target baru muncul setelah ada target.

### Beranda

```
┌────────────────────────────────────────┐
│ Sararia Portfolio              [↗] [⚙] │
├────────────────────────────────────────┤
│ Nilai Portofolio                    👁 │
│ Rp125.450.000                          │
│ +Rp1.230.000 (+0,99%)  24 jam          │
│           [ grafik nilai harian ]      │
│  24H   7D   30D   90D   1Y   ALL       │
│ Return bulanan & tahunan             › │
├────────────────────────────────────────┤
│ Total untung/rugi     +Rp15.450.000  ⌄ │
│ Modal Rp110.000.000            +14,0%  │
│ ────────────────────────────────────── │  ← saat dibuka
│ Belum terealisasi       +Rp11.200.000  │
│ Terealisasi              +Rp2.750.000  │
│ Dividen                  +Rp1.500.000  │
├────────────────────────────────────────┤
│ Dibanding pasar · sejak awal         › │
│ Portofolio saya                 +14,0% │
│ IHSG                             +6,2% │
│ S&P 500                         +18,5% │
│ Bitcoin                         +31,0% │
├────────────────────────────────────────┤
│ Aset            Nilai      Untung/rugi │
│ BBCA          45,2 jt           +18,2% │
│ ...                                    │
│             Lihat semua ›              │
├────────────────────────────────────────┤
│   Beranda      Portofolio      Target  │
└────────────────────────────────────────┘
```

### Return bulanan & tahunan

```
┌────────────────────────────────────────┐
│ ‹              Return                  │
├────────────────────────────────────────┤
│ [Bulanan]  [Tahunan]                   │
│ Periode        Nilai            Return │
│ Des 2026       125,4 jt          +1,0% │
│ Nov 2026       124,2 jt          +2,1% │
└────────────────────────────────────────┘
```

### Perbandingan

```
┌────────────────────────────────────────┐
│ ‹           Perbandingan               │
├────────────────────────────────────────┤
│   [ grafik garis return dalam persen ] │
│   30D     90D     1Y     ALL           │
│ [✓ IHSG]  [✓ S&P 500]  [✓ Bitcoin]     │
├────────────────────────────────────────┤
│                                 Return │
│ Portofolio saya                 +14,0% │
│ IHSG                             +6,2% │
│ S&P 500                         +18,5% │
│ Bitcoin                         +31,0% │
└────────────────────────────────────────┘
```

Garis portofolio berwarna hijau (aksen), dan tiap pembanding punya warna sendiri. Chip menyalakan atau mematikan garisnya. Tidak ada 24H dan 7D.

### Target

Urutan dari atas: kartu "Target tercapai" (persen dan progress bar), diagram alokasi, ringkasan rebalancing, lalu daftar alokasi target. Tab Portofolio tidak berubah.

### Cara menghitung perbandingan

- Pembanding: IHSG `^JKSE`, S&P 500 `^GSPC`, Bitcoin `BTC-USD`, memakai cache harga harian dari tahap 3. Pembanding dalam USD dikonversi ke rupiah dengan kurs harian.
- Simulasinya meniru transaksi: setiap Beli non-kas membeli pembanding senilai modal IDR yang sama pada tanggal yang sama. Setiap Jual non-kas menjual unit pembanding sebanyak porsi modal yang terjual (`modal terjual / modal non-kas saat itu`), supaya unit tidak pernah negatif.
- Return pembanding memakai rumus yang sama dengan portofolio: sejak awal = (nilai sekarang + hasil jual − modal beli) ÷ `totalBoughtIdr`. Return per periode memakai `periodReturn`. Kas tidak ikut dihitung.
- Dividen tidak ditiru, karena IHSG dan S&P 500 di Yahoo adalah indeks harga. Tulis catatan ini di halaman Perbandingan.
- Hanya persentase yang ditampilkan, tanpa nilai rupiah hasil simulasi.

## Tahap

1. Domain murni + tes (paralel dengan 2).
2. Skema v12 + migrasi + tes migrasi & restore backup lama (paralel dengan 1).
3. Cache harga harian Yahoo (`fetchDaily`, `getDailyCloses`) + tes. Setelah 2.
4. Repository & controller transaksi (validasi, undo). Setelah 1 dan 2.
5. Alihkan jalur baca ke replay, v13 drop `holdings`, hapus halaman Catat nilai, provider catatan bulanan otomatis, seeder demo.
6. Form transaksi + daftar transaksi di detail aset. Setelah 5.
7. Beranda gabungan (ringkasan, 24 jam, grafik harian, rincian untung/rugi, baris aset) + halaman Return bulanan & tahunan + hapus tab Histori + pindah kartu target ke tab Target. Lihat "Navigasi dan tampilan". Paralel dengan 6, setelah 3 dan 5.
8. Perbandingan dengan IHSG, S&P 500, dan Bitcoin: domain simulasi + tes, kartu di Beranda, halaman Perbandingan. Setelah 7.
9. Bersih-bersih + l10n + analyze/test.

Setiap tahap harus meninggalkan `flutter analyze` bersih dan `flutter test` lulus. Jangan jalankan build ini di HP berisi data asli sampai tahap 9 selesai.
