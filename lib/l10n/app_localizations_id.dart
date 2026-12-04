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
  String get settingsLanguageSection => 'Bahasa';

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
  String get commonSave => 'Simpan';

  @override
  String get commonSaveChanges => 'Simpan perubahan';

  @override
  String get commonDelete => 'Hapus';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonAsset => 'Aset';

  @override
  String get commonCategoryLabel => 'Kategori';

  @override
  String get commonRecordedAtLabel => 'Tanggal pencatatan';

  @override
  String get commonSelectDatePlaceholder => 'Pilih tanggal';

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
  String get commonDeleteHistoryTitle => 'Hapus histori?';

  @override
  String get commonDeleteHistoryMessage =>
      'Catatan bulan ini akan dihapus dari histori.';

  @override
  String get commonHistoryDeletedMessage => 'Histori dihapus.';

  @override
  String get commonDeleteHistoryFailedMessage =>
      'Histori belum berhasil dihapus. Coba lagi.';

  @override
  String get commonEmptyHistoryTitle => 'Belum ada histori';

  @override
  String get updateAssetValueTitle => 'Catat nilai aset';

  @override
  String get assetDropdownLabel => 'Aset';

  @override
  String get updateTypeOverride => 'Ubah';

  @override
  String get updateTypeIncrement => 'Tambah';

  @override
  String get totalValueFieldLabel => 'Total nilai aset';

  @override
  String get incrementValueFieldLabel => 'Penambahan nilai';

  @override
  String get noteFieldLabel => 'Catatan';

  @override
  String get previewLabel => 'Pratinjau';

  @override
  String get addedValueLabel => 'Tambahan nilai';

  @override
  String get latestValueLabel => 'Nilai terbaru';

  @override
  String get currentCostLabel => 'Modal saat ini';

  @override
  String get latestCostLabel => 'Modal terbaru';

  @override
  String assetValueUpdatedMessage(String assetName) {
    return 'Nilai $assetName berhasil diperbarui.';
  }

  @override
  String get updateAssetValueFailedMessage =>
      'Pembaruan nilai aset belum berhasil. Coba lagi.';

  @override
  String get historyTitle => 'Histori';

  @override
  String get emptyHistoryMessage =>
      'Histori muncul setelah nilai aset dicatat.';

  @override
  String get allFilterLabel => 'Semua';

  @override
  String get noFilteredDataTitle => 'Belum ada data untuk filter ini';

  @override
  String get noFilteredDataMessage => 'Coba pilih tahun lain.';

  @override
  String get initialDataLabel => 'Data awal';

  @override
  String get assetNotFoundTitle => 'Aset tidak ditemukan';

  @override
  String get assetNotFoundMessage => 'Data aset yang Anda buka tidak tersedia.';

  @override
  String get totalCostLabel => 'Total modal';

  @override
  String get allocationLabel => 'Alokasi portofolio';

  @override
  String get recordMarketValuesTooltip => 'Catat nilai pasar';

  @override
  String get recordMarketValuesTitle => 'Catat nilai pasar?';

  @override
  String recordMarketValuesMessage(int count, String month) {
    return 'Aplikasi akan mencatat harga pasar terkini $count aset ke histori $month. Nilai aset itu di bulan tersebut diganti; modal, jumlah unit, dan catatan tidak berubah.';
  }

  @override
  String recordMarketValuesStaleExcluded(int count) {
    return '$count aset belum punya harga terkini (offline atau gagal dimuat), jadi tidak dicatat.';
  }

  @override
  String get recordMarketValuesButton => 'Catat';

  @override
  String recordMarketValuesSuccess(int count) {
    return 'Nilai pasar $count aset dicatat';
  }

  @override
  String marketValueAsOf(String time) {
    return 'Harga pasar $time';
  }

  @override
  String get lastUpdatedLabel => 'Terakhir diperbarui';

  @override
  String get updateValueButton => 'Catat nilai';

  @override
  String get historySectionTitle => 'Histori nilai';

  @override
  String get emptyAssetHistoryMessage =>
      'Histori muncul setelah nilai diperbarui.';

  @override
  String get defaultAssetDetailTitle => 'Detail aset';

  @override
  String get editAssetTooltip => 'Edit aset';

  @override
  String get targetNotFoundMessage => 'Target tidak ditemukan.';

  @override
  String get allCategoriesHaveTargetMessage =>
      'Semua kategori sudah punya target.';

  @override
  String get editTargetTitle => 'Edit target';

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
  String get editAssetTitle => 'Edit aset';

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
  String get totalCostOptionalHelper =>
      'Total dana yang disetor, untuk menghitung untung/rugi.';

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
  String get editTargetTooltip => 'Edit target';

  @override
  String get targetNotFoundTitle => 'Target tidak ditemukan';

  @override
  String get targetNotFoundDetailMessage =>
      'Data target yang Anda buka tidak tersedia.';

  @override
  String get actualValueLabel => 'Nilai aktual';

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
    return '$lower - $upper (toleransi ±$tolerance)';
  }

  @override
  String get toleranceRuleExplanation =>
      'Aturan 5/25: alokasi dianggap melenceng jika selisihnya lebih dari 5 poin persen atau 25% dari target, mana yang lebih kecil.';

  @override
  String get addAssetTooltip => 'Tambah aset';

  @override
  String get inactiveAssetsLabel => 'Aset nonaktif';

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
  String get emptyAssetsDashboardMessage =>
      'Catat nilai aset pertama Anda untuk melihat ringkasan.';

  @override
  String get noTargetsCardMessage =>
      'Buat target alokasi dulu, supaya progres portofolio Anda bisa dihitung.';

  @override
  String get mainAssetsTitle => 'Aset utama';

  @override
  String get viewAllLabel => 'Lihat semua';

  @override
  String get invalidCurrentValueMessage =>
      'Nilai aset tidak boleh kurang dari nol.';

  @override
  String get invalidTotalCostMessage =>
      'Total modal tidak boleh kurang dari nol.';

  @override
  String get dashboardPortfolioValueLabel => 'Total Ekuitas';

  @override
  String get dashboardCashLabel => 'Kas';

  @override
  String get dashboardCapitalLabel => 'Investasi';

  @override
  String get dashboardAssetCountLabel => 'Jumlah aset';

  @override
  String get dashboardProfitLossLabel => 'Untung/rugi';

  @override
  String get dashboardViewHistoryLabel => 'Lihat histori';

  @override
  String dashboardTotalPortfolioSemantic(String totalValue, String cash) {
    return 'Total portofolio $totalValue. Kas $cash';
  }

  @override
  String dashboardProfitLossSemantic(
    String cost,
    String profitLossLabel,
    String amount,
  ) {
    return 'Modal $cost. $profitLossLabel $amount';
  }

  @override
  String get assetTableCodeHeader => 'Kode';

  @override
  String get assetTableNameHeader => 'Nama';

  @override
  String get assetTableAllocationHeader => 'Alokasi';

  @override
  String get assetTableValueHeader => 'Nilai';

  @override
  String get assetTableUpdatedHeader => 'Diperbarui';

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
  String historyChartSemanticLabelWithCost(
    String startMonth,
    String endMonth,
    String minValue,
    String maxValue,
  ) {
    return 'Grafik nilai dan modal $startMonth sampai $endMonth, terendah $minValue, tertinggi $maxValue';
  }

  @override
  String historyChartSemanticLabelValueOnly(
    String startMonth,
    String endMonth,
    String minValue,
    String maxValue,
  ) {
    return 'Grafik nilai $startMonth sampai $endMonth, terendah $minValue, tertinggi $maxValue';
  }

  @override
  String get historyChartPlaceholderMessage =>
      'Grafik muncul setelah ada minimal dua pencatatan nilai.';

  @override
  String allocationBadgeSemanticLabel(String percentage) {
    return 'Alokasi $percentage dari portofolio';
  }

  @override
  String get targetProgressDefaultLabel => 'Target alokasi';

  @override
  String get targetProgressDefaultSubtitle => 'Alokasi portofolio ideal';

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
  String targetAllocationProgressSemanticLabel(String category) {
    return 'Progres alokasi $category';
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
  String get historyTableDateHeader => 'Tanggal';

  @override
  String get historyTableChangeHeader => 'Perubahan';

  @override
  String get historyReturnSectionTitle => 'Perubahan nilai';

  @override
  String historySinceLabel(String date) {
    return 'sejak $date';
  }

  @override
  String targetAllocationTargetValue(String target) {
    return 'Target $target';
  }

  @override
  String get targetHeroFromTarget => 'dari target';

  @override
  String get holdingDetailTitle => 'Detail aset';

  @override
  String get chartRange6M => '6M';

  @override
  String get historyMonthlyLabel => 'Bulanan';

  @override
  String get historyYearlyLabel => 'Tahunan';

  @override
  String get historyPortfolioLegend => 'Portofolio';

  @override
  String get historyReturnSinceStart => 'Sejak awal';

  @override
  String get viewAllShortLabel => 'Lihat semua';

  @override
  String get sectionHeaderInfoTooltip => 'Info';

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
  String marketAsOf(String dateTime) {
    return 'per $dateTime';
  }

  @override
  String get marketOfflineChip => 'Offline';

  @override
  String get marketLoading => 'Memuat harga…';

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
  String get editAssetButton => 'Edit aset';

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
  String get chartRange3Y => '3Y';

  @override
  String get chartRange5Y => '5Y';

  @override
  String get chartPeriodToday => 'Hari ini';

  @override
  String get chartPeriodPastWeek => '1 minggu terakhir';

  @override
  String get chartPeriodPastMonth => '1 bulan terakhir';

  @override
  String get chartPeriodPastThreeMonths => '3 bulan terakhir';

  @override
  String get chartPeriodYearToDate => 'Sejak awal tahun';

  @override
  String get chartPeriodPastYear => '1 tahun terakhir';

  @override
  String get chartPeriodPastThreeYears => '3 tahun terakhir';

  @override
  String get chartPeriodPastFiveYears => '5 tahun terakhir';

  @override
  String get avgBuyPriceLabel => 'Harga rata-rata beli';

  @override
  String get quantityLabel => 'Jumlah unit';

  @override
  String foreignValueHelper(String idrValue, String currency, String rate) {
    return '≈ $idrValue (1 $currency = $rate)';
  }

  @override
  String get fxRateLoadingMessage => 'Mengambil kurs…';

  @override
  String get fxRateUnavailableMessage =>
      'Kurs tidak tersedia. Isi kurs manual atau pilih IDR.';

  @override
  String fxRateFieldLabel(String currency) {
    return 'Kurs 1 $currency (Rp)';
  }

  @override
  String get fxRateManualHint =>
      'Kurs pasar tidak tersedia. Isi kurs secara manual.';

  @override
  String fxRateHistoryLabel(String currency, String rate) {
    return '1 $currency = $rate';
  }

  @override
  String get assetHasHoldingMessage =>
      'Aset masih ada di portofolio. Keluarkan dari portofolio dulu sebelum menghapus.';

  @override
  String get removeFromPortfolioButton => 'Keluarkan dari portofolio';

  @override
  String get removeFromPortfolioTitle => 'Keluarkan dari portofolio?';

  @override
  String removeFromPortfolioMessage(String assetName) {
    return 'Nilai dan histori $assetName akan dihapus dari portofolio. Asetnya tetap ada di daftar aset.';
  }

  @override
  String get portfolioTitle => 'Portofolio';

  @override
  String get masterAssetsTitle => 'Daftar aset';

  @override
  String get settingsDataSection => 'Data';

  @override
  String get masterAssetsSettingsSubtitle =>
      'Nama, kode, kategori, dan simbol pasar';

  @override
  String get emptyMasterAssetsMessage =>
      'Tambahkan aset (mis. saham, kripto, kas) ke daftar ini. Nilainya dicatat di Portofolio.';

  @override
  String get emptyPortfolioTitle => 'Portofolio masih kosong';

  @override
  String get emptyPortfolioMessage =>
      'Pilih aset atau tambahkan aset baru, lalu catat nilainya.';

  @override
  String get addToPortfolioLabel => 'Catat nilai aset';

  @override
  String get totalValueOptionalFieldLabel => 'Total nilai aset (opsional)';

  @override
  String autoMarketValueHelper(String value) {
    return 'Kosongkan untuk pakai harga pasar: $value';
  }

  @override
  String get manualValueRequiredHelper =>
      'Harga pasar hanya berlaku untuk bulan ini. Isi nilai untuk bulan yang Anda pilih.';

  @override
  String get manualValueRequiredMessage =>
      'Isi total nilai untuk bulan yang dipilih.';

  @override
  String get recordedValueLabel => 'Nilai tercatat';

  @override
  String autoValueHelper(String value) {
    return 'Otomatis: $value';
  }

  @override
  String autofillButton(String value) {
    return 'Isi otomatis: $value';
  }

  @override
  String get atLeastOneValueMessage =>
      'Isi minimal salah satu: jumlah unit, harga beli, modal, atau nilai.';

  @override
  String get invalidNumberMessage => 'Isi angka saja, tanpa huruf.';

  @override
  String get valueUnresolvedMessage =>
      'Nilai aset belum bisa dihitung. Isi nilai total atau jumlah unit.';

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
  String get settingsAssetsLabel => 'Daftar aset';

  @override
  String get restoreInProgressMessage =>
      'Backup atau pemulihan sedang berjalan. Tunggu sampai selesai.';

  @override
  String get recordPurchaseButton => 'Beli';

  @override
  String get recordPurchaseTitle => 'Catat pembelian';

  @override
  String get purchasePaidLabel => 'Total dibayar';

  @override
  String get purchasePaidHelper => 'Termasuk fee, salin dari riwayat transaksi';

  @override
  String get purchaseQuantityLabel => 'Jumlah didapat';

  @override
  String get lotUnit => 'lot';

  @override
  String get purchaseIncompleteMessage =>
      'Isi jumlah unit dan harga rata-rata beli dulu lewat Edit portofolio di menu ⋮.';

  @override
  String purchaseRecordedMessage(String assetName) {
    return 'Pembelian $assetName dicatat.';
  }

  @override
  String get purchaseFailedMessage => 'Pembelian belum tercatat. Coba lagi.';

  @override
  String get newAssetButton => 'Aset baru';

  @override
  String get noAssetsYetHelper => 'Belum ada aset. Tambahkan aset baru dulu.';

  @override
  String assetCreatedMessage(String assetName) {
    return '$assetName ditambahkan';
  }

  @override
  String get moreActionsTooltip => 'Aksi lain';

  @override
  String marketValuesPendingMessage(int count) {
    return '$count aset belum dicatat bulan ini';
  }

  @override
  String get updateValueIntro =>
      'Isi kondisi aset pada tanggal pencatatan. Untuk pembelian baru, tekan Beli di detail aset.';

  @override
  String get addNoteButton => 'Tambah catatan';

  @override
  String get sellButton => 'Jual';

  @override
  String get recordSaleTitle => 'Catat penjualan';

  @override
  String get saleReceivedLabel => 'Total diterima';

  @override
  String get saleReceivedHelper =>
      'Setelah dipotong fee, salin dari riwayat transaksi';

  @override
  String get saleQuantityLabel => 'Jumlah dijual';

  @override
  String get sellAllButton => 'Jual semua';

  @override
  String saleExceedsMessage(String quantity) {
    return 'Melebihi jumlah yang dimiliki ($quantity)';
  }

  @override
  String get saleIncompleteMessage =>
      'Isi jumlah unit dulu lewat Edit portofolio di menu ⋮.';

  @override
  String get realizedProfitLabel => 'Untung/rugi terealisasi';

  @override
  String saleRecordedMessage(String assetName) {
    return 'Penjualan $assetName dicatat.';
  }

  @override
  String get saleFailedMessage => 'Penjualan belum tercatat. Coba lagi.';

  @override
  String get editPortfolioMenu => 'Edit portofolio';

  @override
  String get displayCurrencyLabel => 'Tampilkan dalam';

  @override
  String convertedAtTodayRateNote(String currency, String rate) {
    return 'Dihitung dengan kurs hari ini, 1 $currency = $rate';
  }

  @override
  String get autoRecordMarketValuesLabel => 'Catat nilai pasar otomatis';

  @override
  String get autoRecordMarketValuesSubtitle =>
      'Saham, kripto, dan ETF dicatat bulanan saat aplikasi dibuka.';

  @override
  String autoRecordMarketValuesSuccess(int count) {
    return 'Nilai pasar $count aset untuk bulan ini sudah dicatat otomatis';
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
  String get assetSearchIntro =>
      'Cari saham, indeks, ETF, atau kripto yang ingin Anda tambahkan.';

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
}
