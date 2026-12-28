// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get navDashboardLabel => 'Beranda';

  @override
  String get settingsTitle => 'Setelan';

  @override
  String get settingsDisplaySection => 'Tampilan';

  @override
  String get settingsBackupSection => 'Backup';

  @override
  String get settingsAppSection => 'Aplikasi';

  @override
  String get settingsAboutApp => 'Tentang aplikasi';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get settingsDarkMode => 'Tema';

  @override
  String get settingsLanguageLabel => 'Bahasa';

  @override
  String get languageIndonesian => 'Indonesia';

  @override
  String get languageEnglish => 'English';

  @override
  String get dialogCancel => 'Batal';

  @override
  String get commonSaveChanges => 'Simpan perubahan';

  @override
  String get commonDelete => 'Hapus';

  @override
  String get commonAsset => 'Aset';

  @override
  String get commonCategoryLabel => 'Kategori';

  @override
  String get commonCurrentValueLabel => 'Nilai saat ini';

  @override
  String get commonReturnLabel => 'Return';

  @override
  String get profitLossGainLabel => 'Untung';

  @override
  String get profitLossLossLabel => 'Rugi';

  @override
  String get commonEmptyAssetsTitle => 'Belum ada aset';

  @override
  String get commonAddAssetLabel => 'Tambah aset';

  @override
  String get commonAddTargetLabel => 'Tambah target';

  @override
  String get commonEmptyTargetsTitle => 'Belum ada target alokasi';

  @override
  String get commonEmptyHistoryTitle => 'Belum ada histori';

  @override
  String get allFilterLabel => 'Semua';

  @override
  String get assetNotFoundTitle => 'Aset tidak ditemukan';

  @override
  String get assetNotFoundMessage => 'Data aset yang Anda buka tidak tersedia.';

  @override
  String get totalCostLabel => 'Total modal';

  @override
  String get allocationLabel => 'Alokasi portofolio';

  @override
  String get lastUpdatedLabel => 'Terakhir diperbarui';

  @override
  String get editAssetTooltip => 'Ubah aset';

  @override
  String get targetNotFoundMessage => 'Target tidak ditemukan.';

  @override
  String get allCategoriesHaveTargetMessage =>
      'Semua kategori sudah punya target.';

  @override
  String get editTargetTitle => 'Ubah target';

  @override
  String get addTargetTitle => 'Tambah target';

  @override
  String get targetAllocationLabel => 'Target alokasi';

  @override
  String get deleteTargetButton => 'Hapus target';

  @override
  String get targetPercentageRequired => 'Target alokasi belum diisi.';

  @override
  String get targetPercentageInvalid =>
      'Isi target alokasi dengan angka saja, tanpa huruf.';

  @override
  String get targetPercentageRange => 'Isi target alokasi antara 0 dan 100%.';

  @override
  String get targetSaveFailedMessage =>
      'Target belum berhasil disimpan. Coba lagi.';

  @override
  String get deleteTargetTitle => 'Hapus target?';

  @override
  String deleteTargetMessage(String category) {
    return 'Target $category akan dihapus.';
  }

  @override
  String get targetDeleteFailedMessage =>
      'Target belum berhasil dihapus. Coba lagi.';

  @override
  String get targetPercentageExceededMessage =>
      'Total target alokasi tidak boleh lebih dari 100%.';

  @override
  String get restoreTitle => 'Pulihkan dari backup';

  @override
  String get backupListLoadFailedTitle => 'Daftar backup belum bisa dimuat';

  @override
  String get emptyBackupTitle => 'Belum ada backup';

  @override
  String get emptyBackupMessage => 'Backup pertama Anda akan muncul di sini.';

  @override
  String get restoreDataTitle => 'Pulihkan data ini?';

  @override
  String restoreDataMessage(String date) {
    return 'Data portofolio Anda saat ini akan diganti dengan backup $date. Langkah ini tidak bisa dibatalkan.';
  }

  @override
  String get restoreLabel => 'Pulihkan';

  @override
  String get restoreSuccessMessage => 'Data berhasil dipulihkan.';

  @override
  String get restoreFailedMessage =>
      'Data belum bisa dipulihkan. Coba lagi, atau pilih backup lain.';

  @override
  String get assetNotFoundFormMessage => 'Aset tidak ditemukan.';

  @override
  String get editAssetTitle => 'Ubah aset';

  @override
  String get addAssetTitle => 'Tambah aset';

  @override
  String get assetNameLabel => 'Nama aset';

  @override
  String get assetNameRequired => 'Nama aset belum diisi.';

  @override
  String get assetCodeLabel => 'Kode aset';

  @override
  String get assetCodeRequired => 'Kode aset belum diisi.';

  @override
  String get deleteAssetButton => 'Hapus aset';

  @override
  String get deleteAssetTitle => 'Hapus aset?';

  @override
  String deleteAssetMessage(String assetName) {
    return '$assetName akan dihapus dari daftar aset.';
  }

  @override
  String get assetSaveFailedMessage =>
      'Aset belum berhasil disimpan. Coba lagi.';

  @override
  String get targetDetailTitle => 'Detail target';

  @override
  String get editTargetTooltip => 'Ubah target';

  @override
  String get targetNotFoundTitle => 'Target tidak ditemukan';

  @override
  String get targetNotFoundDetailMessage =>
      'Data target yang Anda buka tidak tersedia.';

  @override
  String get targetValueLabel => 'Nilai target';

  @override
  String assetsInCategoryTitle(String category) {
    return 'Aset $category';
  }

  @override
  String get emptyAssetsInCategoryMessage =>
      'Belum ada aset pada kategori ini.';

  @override
  String get reasonableRangeTitle => 'Batas wajar';

  @override
  String toleranceInfoText(String lower, String upper, String tolerance) {
    return '$lower – $upper (toleransi ±$tolerance)';
  }

  @override
  String get toleranceRuleExplanation =>
      'Aturan 5/25: alokasi dianggap melenceng jika selisihnya lebih dari 5 poin persen atau 25% dari target, mana yang lebih kecil.';

  @override
  String get addAssetTooltip => 'Tambah aset';

  @override
  String get targetTitle => 'Target';

  @override
  String get addTargetTooltip => 'Tambah target';

  @override
  String get emptyTargetsMessage =>
      'Tentukan porsi ideal tiap kategori aset supaya progres portofolio bisa dihitung.';

  @override
  String get connectGoogleMessage =>
      'Hubungkan akun Google supaya data portofolio Anda bisa di-backup.';

  @override
  String get connectGoogleButton => 'Hubungkan akun Google';

  @override
  String get connectedAccountFallback => 'Akun Google terhubung';

  @override
  String get disconnectButton => 'Putuskan';

  @override
  String get autoBackupLabel => 'Backup otomatis';

  @override
  String get restoringMessage => 'Sedang memulihkan data...';

  @override
  String get neverBackedUpMessage => 'Belum pernah backup.';

  @override
  String lastBackupMessage(String date) {
    return 'Backup terakhir: $date';
  }

  @override
  String get backupNowButton => 'Backup sekarang';

  @override
  String get restoreFromBackupButton => 'Pulihkan dari backup';

  @override
  String get confirmBackupTitle => 'Backup sekarang?';

  @override
  String get confirmBackupMessage =>
      'Data portofolio Anda akan disalin ke Google Drive. Jadwal backup otomatis berikutnya dihitung ulang dari sekarang.';

  @override
  String get backupLabel => 'Backup';

  @override
  String get confirmDisconnectTitle => 'Putuskan akun Google?';

  @override
  String get confirmDisconnectMessage =>
      'Backup otomatis akan berhenti dan aplikasi tidak lagi punya akses ke Google Drive. Data di perangkat dan backup yang sudah ada tidak dihapus.';

  @override
  String get connectFailedMessage =>
      'Akun Google belum bisa dihubungkan. Coba lagi.';

  @override
  String get backupFailedMessage => 'Backup belum berhasil. Coba lagi nanti.';

  @override
  String get googleNotConnectedMessage => 'Hubungkan akun Google Anda dulu.';

  @override
  String get googleAuthorizationRequiredMessage =>
      'Izinkan aplikasi mengakses Google Drive Anda, lalu coba lagi.';

  @override
  String get invalidBackupFileMessage =>
      'File ini tidak bisa dipakai sebagai backup. Pilih backup lain.';

  @override
  String get autoBackupFailedMessage =>
      'Backup otomatis terakhir gagal. Coba backup sekarang.';

  @override
  String get incompatibleBackupVersionMessage =>
      'Backup ini dibuat versi aplikasi yang lebih baru. Perbarui aplikasi dulu.';

  @override
  String get outdatedBackupVersionMessage =>
      'Backup ini terlalu lama dan tidak bisa dipulihkan lagi. Pilih backup yang lebih baru.';

  @override
  String get restoreVerificationFailedMessage =>
      'File backup rusak. Data sebelumnya sudah dikembalikan.';

  @override
  String backupStaleMessage(int days) {
    return 'Backup terakhir sudah lebih dari $days hari lalu.';
  }

  @override
  String get dashboardCapitalLabel => 'Investasi';

  @override
  String get assetTableCodeHeader => 'Kode';

  @override
  String get assetTableAllocationHeader => 'Alokasi';

  @override
  String get assetTableValueHeader => 'Nilai';

  @override
  String get assetTableCurrentPriceHeader => 'Harga kini';

  @override
  String get assetTableProfitLossHeader => 'U/R';

  @override
  String assetSemanticValueAllocation(String value, String allocation) {
    return 'Nilai $value, alokasi $allocation';
  }

  @override
  String assetSemanticCostProfitLoss(
    String cost,
    String profitLossWord,
    String amount,
  ) {
    return 'Modal $cost, $profitLossWord $amount';
  }

  @override
  String targetProgressSemanticLabel(
    String label,
    String percentage,
    String subtitle,
  ) {
    return '$label $percentage persen. $subtitle';
  }

  @override
  String categoryDonutSemanticItem(String category, String percentage) {
    return '$category $percentage persen';
  }

  @override
  String categoryDonutSemanticLabel(String summary) {
    return 'Grafik alokasi aktual per kategori: $summary';
  }

  @override
  String categoryDonutCategoryCount(int count) {
    return '$count kategori';
  }

  @override
  String targetAllocationActualOfTarget(String actual, String target) {
    return 'Aktual $actual dari target $target';
  }

  @override
  String get targetStatusOnTrack => 'Sesuai';

  @override
  String get targetStatusBelow => 'Kurang';

  @override
  String get targetStatusAbove => 'Lebih';

  @override
  String get targetDifferenceLabel => 'Selisih';

  @override
  String get targetSummaryToAdd => 'Perlu ditambah';

  @override
  String get targetSummaryToTrim => 'Perlu dikurangi';

  @override
  String get targetAllocationListTitle => 'Alokasi per kategori';

  @override
  String get targetSummaryOffTrackLabel => 'Di luar batas';

  @override
  String get targetActualAllocationLabel => 'Alokasi aktual';

  @override
  String get targetDifferencePercentLabel => 'Selisih alokasi';

  @override
  String get targetStatusLabel => 'Status';

  @override
  String targetAllocationTargetValue(String target) {
    return 'Target $target';
  }

  @override
  String get targetHeroFromTarget => 'dari target';

  @override
  String get holdingDetailTitle => 'Detail aset';

  @override
  String get historyMonthlyLabel => 'Bulanan';

  @override
  String get historyYearlyLabel => 'Tahunan';

  @override
  String get appErrorDefaultTitle => 'Data belum bisa dimuat.';

  @override
  String get appErrorDefaultMessage =>
      'Ada masalah saat membuka data Anda. Coba lagi.';

  @override
  String get appErrorRetryButtonLabel => 'Coba lagi';

  @override
  String get marketPriceTitle => 'Harga pasar';

  @override
  String get marketSymbolLabel => 'Simbol Yahoo Finance (opsional)';

  @override
  String get marketSymbolHelper => 'Contoh: BMRI.JK · BTC-USD · SPY';

  @override
  String get marketOfflineChip => 'Offline';

  @override
  String get marketUpdatingPrices => 'Memperbarui harga pasar…';

  @override
  String get marketUnavailableShort => 'Harga tidak tersedia';

  @override
  String marketSymbolNotFound(String symbol) {
    return 'Simbol $symbol tidak ditemukan di Yahoo Finance.';
  }

  @override
  String get marketUnavailable =>
      'Harga belum bisa dimuat. Tarik untuk coba lagi.';

  @override
  String get marketChartEmpty => 'Grafik belum tersedia.';

  @override
  String get marketStatsTitle => 'Data perdagangan';

  @override
  String get statPrevClose => 'Penutupan sebelumnya';

  @override
  String get statDayHigh => 'Tertinggi hari ini';

  @override
  String get statDayLow => 'Terendah hari ini';

  @override
  String get statVolume => 'Volume';

  @override
  String get statFiftyTwoWeekHigh => 'Tertinggi 52 minggu';

  @override
  String get statFiftyTwoWeekLow => 'Terendah 52 minggu';

  @override
  String get editAssetButton => 'Ubah aset';

  @override
  String get chartRange1D => '1D';

  @override
  String get chartRange1W => '1W';

  @override
  String get chartRange1M => '1M';

  @override
  String get chartRange3M => '3M';

  @override
  String get chartRangeYTD => 'YTD';

  @override
  String get chartRange1Y => '1Y';

  @override
  String get chartRangeAll => 'All';

  @override
  String get chartPeriodToday => 'Hari ini';

  @override
  String get chartPeriodPast24Hours => '24 jam terakhir';

  @override
  String get chartPeriodPastWeek => '1 minggu terakhir';

  @override
  String get chartPeriodPastMonth => '1 bulan terakhir';

  @override
  String get chartPeriodPastThreeMonths => '3 bulan terakhir';

  @override
  String get chartPeriodYearToDate => 'Sejak awal tahun';

  @override
  String get chartPeriodAll => 'Sepanjang waktu';

  @override
  String get chartPeriodPastYear => '1 tahun terakhir';

  @override
  String get avgBuyPriceLabel => 'Harga rata-rata beli';

  @override
  String get quantityLabel => 'Jumlah unit';

  @override
  String get assetHasHoldingMessage =>
      'Aset ini sudah punya transaksi. Hapus semua transaksinya dulu, lalu hapus asetnya.';

  @override
  String get portfolioTitle => 'Portofolio';

  @override
  String get masterAssetsTitle => 'Daftar aset';

  @override
  String get settingsDataSection => 'Data';

  @override
  String get emptyMasterAssetsMessage =>
      'Tambahkan aset (mis. saham, kripto, kas) ke daftar ini. Pembelian dan penjualannya dicatat sebagai transaksi.';

  @override
  String get emptyPortfolioTitle => 'Portofolio masih kosong';

  @override
  String get categoryCrypto => 'Kripto';

  @override
  String get categoryStock => 'Saham';

  @override
  String get categoryMutualFund => 'Reksa Dana';

  @override
  String get categoryIndexEtf => 'Indeks / ETF';

  @override
  String get categoryPreciousMetal => 'Logam Mulia';

  @override
  String get categoryCash => 'Kas';

  @override
  String get categoryOther => 'Lainnya';

  @override
  String get valueRequiredMessage => 'Nilai aset belum diisi.';

  @override
  String get valueInvalidMessage =>
      'Isi nilai aset dengan angka saja, tanpa huruf.';

  @override
  String get valueNegativeMessage => 'Nilai aset tidak boleh kurang dari nol.';

  @override
  String get assetRequiredMessage => 'Anda belum memilih aset.';

  @override
  String get dateRequiredMessage => 'Anda belum memilih tanggal.';

  @override
  String noteTooLongMessage(int max) {
    return 'Catatan maksimal $max karakter.';
  }

  @override
  String get txAddTitle => 'Tambah transaksi';

  @override
  String get txEditTitle => 'Ubah transaksi';

  @override
  String get txTypeBuy => 'Beli';

  @override
  String get txTypeSell => 'Jual';

  @override
  String get txTypeDividend => 'Dividen';

  @override
  String get txTypeDeposit => 'Setor';

  @override
  String get txTypeWithdraw => 'Tarik';

  @override
  String get txAssetNew => 'Buat aset baru';

  @override
  String get txQuantityLabel => 'Jumlah';

  @override
  String get txCashAmountLabel => 'Jumlah uang';

  @override
  String get txLotSuffix => 'lot';

  @override
  String txHeldHelper(String amount) {
    return 'Anda punya $amount';
  }

  @override
  String get txSellAll => 'Jual semua';

  @override
  String get txWithdrawAll => 'Tarik semua';

  @override
  String get txPriceLabel => 'Harga per unit';

  @override
  String get txPricePerShareLabel => 'Harga per lembar';

  @override
  String get txDividendAmountLabel => 'Jumlah dividen';

  @override
  String get txFxLabel => 'Kurs ke rupiah';

  @override
  String txFxHelper(String currency) {
    return '1 $currency sama dengan berapa rupiah';
  }

  @override
  String get txFeeLabel => 'Biaya (opsional)';

  @override
  String get txTaxLabel => 'Pajak (opsional)';

  @override
  String get txDateLabel => 'Tanggal dan jam';

  @override
  String get txNoteLabel => 'Catatan (opsional)';

  @override
  String get deleteTransactionButton => 'Hapus transaksi';

  @override
  String get txSaveButton => 'Simpan';

  @override
  String get txTotalPaidLabel => 'Total dibayar';

  @override
  String get txTotalReceivedLabel => 'Total diterima';

  @override
  String get txNetDividendLabel => 'Dividen bersih';

  @override
  String get txEstimatedRealizedLabel => 'Perkiraan untung terealisasi';

  @override
  String txApproxIdr(String amount) {
    return 'Sekitar $amount';
  }

  @override
  String get txDeleteTitle => 'Hapus transaksi?';

  @override
  String get txDeleteMessage =>
      'Transaksi ini akan dihapus. Jumlah dan modal aset Anda dihitung ulang.';

  @override
  String get txDeleted => 'Transaksi dihapus';

  @override
  String get txUndo => 'Urungkan';

  @override
  String txErrorOversold(String available) {
    return 'Jumlah yang dijual melebihi yang Anda punya pada tanggal itu (tersedia $available).';
  }

  @override
  String txErrorOversoldCash(String available) {
    return 'Saldo kas Anda pada tanggal itu tidak cukup (tersedia $available).';
  }

  @override
  String get txErrorOversoldOther =>
      'Perubahan ini membuat penjualan lain melebihi jumlah yang Anda punya. Periksa tanggal dan jumlahnya.';

  @override
  String get txErrorDeleteOversold =>
      'Transaksi ini belum bisa dihapus, karena penjualan sesudahnya akan melebihi jumlah yang Anda punya. Ubah atau hapus penjualan itu dulu.';

  @override
  String get txErrorInvalid =>
      'Transaksi belum bisa disimpan. Periksa lagi isian Anda.';

  @override
  String get txErrorGeneric => 'Transaksi belum bisa disimpan. Coba lagi.';

  @override
  String get txQuantityRequired => 'Isi jumlahnya dulu.';

  @override
  String get txQuantityInvalid => 'Isi jumlah dengan angka lebih dari nol.';

  @override
  String get txPriceRequired => 'Isi harganya dulu.';

  @override
  String get txPriceInvalid => 'Isi harga dengan angka, tidak boleh negatif.';

  @override
  String get txFxInvalid => 'Isi kurs dengan angka lebih dari nol.';

  @override
  String get txFeeInvalid => 'Isi dengan angka, tidak boleh negatif.';

  @override
  String get txAmountRequired => 'Isi jumlah dividennya dulu.';

  @override
  String get txAmountInvalid =>
      'Isi jumlah dividen dengan angka lebih dari nol.';

  @override
  String get txDateFuture => 'Tanggal dan jam tidak boleh di masa depan.';

  @override
  String get txSemanticsPrice => 'harga';

  @override
  String get txSectionTitle => 'Transaksi';

  @override
  String get txTableActionHeader => 'Aksi';

  @override
  String get txTableQuantityHeader => 'Jumlah';

  @override
  String get txTablePriceHeader => 'Harga';

  @override
  String get txTableDateHeader => 'Tanggal';

  @override
  String get txTableTotalHeader => 'Total';

  @override
  String get txSemanticsQuantity => 'jumlah';

  @override
  String get txSemanticsTotal => 'total';

  @override
  String get txEmptyMessage => 'Belum ada transaksi untuk aset ini.';

  @override
  String txTaxInline(String amount) {
    return 'Pajak $amount';
  }

  @override
  String get realizedPnlLabel => 'Untung terealisasi';

  @override
  String get dividendsReceivedLabel => 'Dividen diterima';

  @override
  String get manualPriceTitle => 'Perbarui harga';

  @override
  String get manualPriceLabel => 'Harga per unit sekarang';

  @override
  String get manualPriceLatestLabel => 'Harga terakhir';

  @override
  String manualPriceLatestAt(String date) {
    return 'Dicatat $date';
  }

  @override
  String get manualPriceNone =>
      'Anda belum mencatat harga. Nilai aset dihitung dari harga transaksi terakhir.';

  @override
  String get soldAssetsLabel => 'Sudah dijual';

  @override
  String soldAssetSummary(String amount) {
    return 'Terealisasi $amount';
  }

  @override
  String soldAssetsCount(int count) {
    return '$count aset';
  }

  @override
  String get emptyPortfolioTransactionMessage =>
      'Catat pembelian pertama Anda, lalu portofolio akan terisi.';

  @override
  String get settingsAssetsLabel => 'Daftar aset';

  @override
  String get restoreInProgressMessage =>
      'Backup atau pemulihan sedang berjalan. Tunggu sampai selesai.';

  @override
  String assetCreatedMessage(String assetName) {
    return '$assetName ditambahkan';
  }

  @override
  String get currencyLabel => 'Mata uang';

  @override
  String get displayCurrencyLabel => 'Tampilkan dalam';

  @override
  String convertedAtTodayRateNote(String currency, String rate) {
    return 'Dihitung dengan kurs hari ini, 1 $currency = $rate';
  }

  @override
  String get screenshotFillButton => 'Isi dari screenshot';

  @override
  String get screenshotReadingLabel => 'Membaca screenshot...';

  @override
  String get screenshotFilledMessage =>
      'Angka dari screenshot sudah diisi. Periksa lagi sebelum menyimpan.';

  @override
  String screenshotNotFoundMessage(String asset) {
    return '$asset tidak ditemukan di screenshot ini. Coba screenshot lain dari Stockbit, Bibit, GoTrade, atau Tokocrypto.';
  }

  @override
  String get screenshotReadFailedMessage =>
      'Screenshot belum bisa dibaca. Periksa koneksi internet Anda, lalu coba lagi.';

  @override
  String get screenshotPickFailedMessage =>
      'Galeri tidak bisa dibuka. Coba lagi.';

  @override
  String screenshotPartlyFilledMessage(String feedback) {
    return 'Sebagian angka sudah diisi. $feedback';
  }

  @override
  String screenshotUnusableMessage(String asset) {
    return 'Angka di screenshot ini tidak cocok untuk $asset. Silakan isi sendiri.';
  }

  @override
  String get assetSearchButton => 'Cari saham, ETF, atau kripto';

  @override
  String get assetSearchButtonHint =>
      'Nama, kode, dan simbol akan terisi sendiri.';

  @override
  String get assetSearchHint => 'Ketik kode atau nama, mis. BBCA atau Bitcoin';

  @override
  String get assetSearchEmptyMessage =>
      'Tidak ada aset yang cocok. Coba kata lain, atau isi datanya sendiri di form.';

  @override
  String get assetSearchFailedMessage =>
      'Pencarian butuh koneksi internet. Coba lagi, atau isi datanya sendiri di form.';

  @override
  String get screenshotQuotaMessage =>
      'Jatah baca screenshot hari ini sudah habis. Silakan isi angkanya sendiri, atau coba lagi besok.';

  @override
  String get screenshotBusyMessage =>
      'Layanan pembaca screenshot sedang sibuk. Tunggu sebentar lalu coba lagi, atau isi angkanya sendiri.';

  @override
  String get assetSearchTabAll => 'Semua';

  @override
  String get hideSmallHoldingsLabel => 'Sembunyikan aset di bawah 1 USD';

  @override
  String get hideSmallHoldingsSubtitle =>
      'Disembunyikan dari daftar Portofolio, tetap dihitung dalam total.';

  @override
  String get hiddenBalanceSemantic => 'disembunyikan';

  @override
  String get shareActionTooltip => 'Bagikan';

  @override
  String get shareButtonLabel => 'Bagikan';

  @override
  String get shareSaveButtonLabel => 'Simpan';

  @override
  String get shareSavedMessage => 'Kartu disimpan ke galeri.';

  @override
  String get shareSaveFailedMessage =>
      'Kartu belum bisa disimpan ke galeri. Coba lagi.';

  @override
  String get shareSavePermissionDeniedMessage =>
      'Izin galeri ditolak. Aktifkan di pengaturan perangkat.';

  @override
  String get shareSheetTitle => 'Bagikan kartu';

  @override
  String get shareFailedMessage => 'Gambar belum bisa dibagikan. Coba lagi.';

  @override
  String get shareTabPerformance => 'Performa';

  @override
  String get shareTabByCategory => 'Kategori';

  @override
  String get shareTabByAsset => 'Aset';

  @override
  String get shareSizeSmall => 'Kecil';

  @override
  String get shareSizeLarge => 'Besar';

  @override
  String get shareShowNominalLabel => 'Tampilkan nominal';

  @override
  String get sharePerfTitle => 'Performa portofolio';

  @override
  String get shareAllTimeLabel => 'Sepanjang waktu';

  @override
  String get shareReturnLabel => 'Return';

  @override
  String shareSinceLabel(String monthYear) {
    return 'Sejak $monthYear';
  }

  @override
  String shareBuyingSinceLabel(String monthYear) {
    return 'Mulai beli $monthYear';
  }

  @override
  String get shareInvestedLabel => 'Modal';

  @override
  String get shareCurrentValueLabel => 'Nilai kini';

  @override
  String get shareProfitLabel => 'Untung';

  @override
  String get shareLossLabel => 'Rugi';

  @override
  String get shareDurationLabel => 'Lama investasi';

  @override
  String get shareAssetsLabel => 'Aset';

  @override
  String get shareTopGainerLabel => 'Paling cuan';

  @override
  String get shareAvgPriceLabel => 'Harga rata-rata';

  @override
  String get shareCurrentPriceLabel => 'Harga kini';

  @override
  String get shareWeightLabel => 'Porsi';

  @override
  String get shareValueLabel => 'Nilai';

  @override
  String get shareAllocCategoryTitle => 'Alokasi per kategori';

  @override
  String get shareAllocAssetTitle => 'Alokasi per aset';

  @override
  String get shareCategoriesWord => 'kategori';

  @override
  String get shareAssetsWord => 'aset';

  @override
  String shareOthersLabel(int count) {
    return 'Lainnya ($count)';
  }

  @override
  String shareDurationYearsMonths(int years, int months) {
    return '$years thn $months bln';
  }

  @override
  String shareDurationYears(int years) {
    return '$years thn';
  }

  @override
  String shareDurationMonths(int months) {
    return '$months bln';
  }

  @override
  String get shareDurationUnderMonth => '< 1 bln';

  @override
  String get homeValueTitle => 'Nilai portofolio';

  @override
  String get hideBalanceTooltip => 'Sembunyikan saldo';

  @override
  String get showBalanceTooltip => 'Tampilkan saldo';

  @override
  String get chartIncompleteCaption => 'Data belum lengkap';

  @override
  String get portfolioChartSemanticLabel => 'Grafik nilai portofolio';

  @override
  String get returnsEmptyMessage =>
      'Perubahan nilai muncul setelah Anda mencatat transaksi pertama.';

  @override
  String get dashboardAssetsHeader => 'Aset';

  @override
  String get dashboardAddTransactionLabel => 'Tambah transaksi';

  @override
  String get emptyPortfolioHomeMessage =>
      'Catat pembelian pertama Anda, lalu nilai portofolio muncul di sini.';

  @override
  String get assetTableAvgPriceHeader => 'Harga rata-rata';

  @override
  String get comparisonPortfolioLabel => 'Portofolio saya';

  @override
  String get comparisonIhsgLabel => 'IHSG';

  @override
  String get comparisonSp500Label => 'S&P 500';

  @override
  String get comparisonBitcoinLabel => 'Bitcoin';

  @override
  String get comparisonSectionTitle => 'Return kumulatif';

  @override
  String get comparisonChartSemanticLabel =>
      'Grafik return dalam persen: portofolio dibanding pasar';

  @override
  String comparisonSummarySemantic(String range, String summary) {
    return 'Return $range: $summary';
  }

  @override
  String get comparisonNoData => 'Belum ada data';

  @override
  String get comparisonEmptyMessage =>
      'Perbandingan muncul setelah Anda mencatat pembelian pertama.';

  @override
  String get comparisonChartEmpty => 'Datanya belum cukup untuk digambar.';

  @override
  String get comparisonMethodNote =>
      'Persen ini hanya mengikuti naik-turunnya harga, jadi pembelian, penjualan, dan setoran tidak mengubahnya. Saldo kas ikut dihitung sebagai bagian portofolio. Kartu share memakai persen yang sama. Persen di bawah Nilai portofolio bisa berbeda, karena persen itu dihitung dari untung/rugi Anda dibagi modal.';

  @override
  String get comparisonDividendNote =>
      'Dividen tidak ikut dihitung pada pembanding, karena IHSG dan S&P 500 hanya mengukur harga.';

  @override
  String get comparisonInfoTooltip => 'Tentang angka ini';

  @override
  String get comparisonIncompleteNote =>
      'Sebagian data pembanding baru ada setelah catatan pertama Anda, jadi angkanya perkiraan.';

  @override
  String get rebuildTitle => 'Susun ulang riwayat';

  @override
  String get rebuildSettingsSubtitle =>
      'Dari catatan bulanan sebelum ada transaksi';

  @override
  String get rebuildIntro =>
      'Saat aplikasi beralih ke catatan transaksi, setiap aset hanya mendapat satu transaksi Saldo awal. Aplikasi bisa menyusun riwayatnya lagi dari catatan bulanan Anda. Transaksi yang Anda catat sendiri tidak diubah.';

  @override
  String rebuildTxCount(int count, int records) {
    return '$count transaksi dari $records catatan bulanan';
  }

  @override
  String get rebuildBecomesFund =>
      'Nilainya tumbuh setiap bulan, jadi aset ini dipindah ke kategori Reksa Dana supaya imbal hasilnya terhitung.';

  @override
  String get rebuildProblemsHeader => 'Perlu Anda periksa';

  @override
  String get rebuildProblemMissingCost =>
      'Modal di catatan lama kosong. Isi modalnya di transaksi Saldo awal.';

  @override
  String get rebuildProblemMissingPrices =>
      'Harga penutupan pada tanggal catatan belum tersedia. Buka lagi halaman ini saat online.';

  @override
  String get rebuildProblemInconsistent =>
      'Catatan lama tidak cocok dengan jumlah yang Anda pegang, jadi riwayatnya tidak disusun otomatis.';

  @override
  String get rebuildProblemUnsupportedCurrency =>
      'Aset berharga manual dalam mata uang asing belum bisa disusun otomatis.';

  @override
  String get rebuildEditOpening => 'Ubah Saldo awal';

  @override
  String rebuildApply(int count) {
    return 'Susun ulang $count aset';
  }

  @override
  String get rebuildConfirmTitle => 'Susun ulang riwayat?';

  @override
  String get rebuildConfirmMessage =>
      'Transaksi Saldo awal akan diganti dengan transaksi per bulan. Pastikan backup terbaru sudah ada, supaya Anda bisa kembali bila hasilnya tidak sesuai.';

  @override
  String get rebuildConfirmLabel => 'Susun ulang';

  @override
  String get rebuildDone => 'Riwayat sudah disusun ulang.';

  @override
  String get rebuildEmptyTitle => 'Tidak ada yang perlu disusun ulang';

  @override
  String get rebuildEmptyMessage =>
      'Semua aset sudah memakai riwayat transaksi.';

  @override
  String get txFundFromCash => 'Bayar dari kas';

  @override
  String get txSettleToCash => 'Masukkan hasilnya ke kas';

  @override
  String get txTransferToCash => 'Pindahkan ke kas lain';

  @override
  String get txCashAccountLabel => 'Akun kas';

  @override
  String txCashBalance(String balance) {
    return 'Saldo $balance';
  }

  @override
  String get txNoCashAccount =>
      'Anda belum punya aset kas. Tambahkan dulu di Daftar aset.';

  @override
  String txCashLegBuy(String code) {
    return 'Beli $code';
  }

  @override
  String txCashLegSell(String code) {
    return 'Jual $code';
  }

  @override
  String txErrorCashShort(String available) {
    return 'Saldo kas tidak cukup untuk ini (tersedia $available). Kurangi jumlahnya atau matikan Bayar dari kas.';
  }

  @override
  String get txCashLegEditHint =>
      'Transaksi ini tercatat otomatis dari pembelian atau penjualan. Ubah transaksi asalnya.';

  @override
  String get txEnterTotalPaid => 'Isi total yang dibayar';

  @override
  String get txEnterTotalReceived => 'Isi total yang diterima';

  @override
  String get txEnterPrice => 'Isi harga per unit';

  @override
  String get txTotalRequired => 'Isi totalnya dulu.';

  @override
  String get txTotalInvalid => 'Total harus lebih dari biaya.';

  @override
  String get manualPriceSaveFailed => 'Harga belum bisa disimpan. Coba lagi.';

  @override
  String get returnChangeHeader => 'Perubahan';

  @override
  String get totalReturnTitle => 'Perubahan nilai portofolio';

  @override
  String get totalReturnInfoNote =>
      'Selisih nilai portofolio dari periode sebelumnya. Setoran dan penarikan ikut terhitung, jadi angka ini bukan untung/rugi. Untung/rugi tanpa setoran ada di bagian atas Beranda dan di Return kumulatif.';

  @override
  String get historyDailyLabel => 'Harian';

  @override
  String get returnRangeTitle => 'Rentang waktu';

  @override
  String get returnRangePastThreeYears => '3 tahun terakhir';

  @override
  String get returnShowAllTooltip => 'Tampilkan semua';

  @override
  String get returnShowLessTooltip => 'Tampilkan lebih sedikit';

  @override
  String get allocationTitle => 'Alokasi portofolio';

  @override
  String get allocationCategoryLabel => 'Kategori';

  @override
  String allocationAssetCount(int count) {
    return '$count aset';
  }
}
