/// Tabel `holdings` seperti pada skema v8-v12 (dihapus di v13). Dipakai tes
/// migrasi untuk membangun database lama.
const legacyHoldingsTableSql = '''
  CREATE TABLE holdings (
    asset_id TEXT PRIMARY KEY NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
    current_value REAL NOT NULL,
    total_cost REAL,
    quantity REAL,
    avg_buy_price REAL,
    price_currency TEXT,
    last_updated_at INTEGER NOT NULL
  );
''';
