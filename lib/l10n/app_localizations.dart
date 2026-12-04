import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// Label navigasi bawah untuk beranda
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navDashboardLabel;

  /// Judul halaman setelan
  ///
  /// In id, this message translates to:
  /// **'Setelan'**
  String get settingsTitle;

  /// Judul seksi tema tampilan
  ///
  /// In id, this message translates to:
  /// **'Tampilan'**
  String get settingsDisplaySection;

  /// Judul seksi pilihan bahasa
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get settingsLanguageSection;

  /// Judul seksi backup
  ///
  /// In id, this message translates to:
  /// **'Backup'**
  String get settingsBackupSection;

  /// Judul seksi informasi aplikasi
  ///
  /// In id, this message translates to:
  /// **'Aplikasi'**
  String get settingsAppSection;

  /// Label tentang aplikasi
  ///
  /// In id, this message translates to:
  /// **'Tentang aplikasi'**
  String get settingsAboutApp;

  /// Pilihan tema mengikuti sistem
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// Pilihan tema terang
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get themeLight;

  /// Pilihan tema gelap
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get themeDark;

  /// Label baris pilihan tema (sistem/terang/gelap)
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get settingsDarkMode;

  /// Label baris pemilih bahasa
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get settingsLanguageLabel;

  /// Pilihan bahasa Indonesia
  ///
  /// In id, this message translates to:
  /// **'Indonesia'**
  String get languageIndonesian;

  /// Pilihan bahasa Inggris
  ///
  /// In id, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Label default tombol batal pada dialog konfirmasi
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get dialogCancel;

  /// Label tombol simpan generik
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get commonSave;

  /// Label tombol simpan perubahan generik
  ///
  /// In id, this message translates to:
  /// **'Simpan perubahan'**
  String get commonSaveChanges;

  /// Label tombol hapus generik
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get commonDelete;

  /// Label tombol tutup generik
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get commonClose;

  /// Kata 'Aset' generik, dipakai sebagai label field/fallback nama
  ///
  /// In id, this message translates to:
  /// **'Aset'**
  String get commonAsset;

  /// Label field kategori
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get commonCategoryLabel;

  /// Label field tanggal pencatatan
  ///
  /// In id, this message translates to:
  /// **'Tanggal pencatatan'**
  String get commonRecordedAtLabel;

  /// Placeholder saat tanggal belum dipilih
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal'**
  String get commonSelectDatePlaceholder;

  /// Label nilai aset saat ini
  ///
  /// In id, this message translates to:
  /// **'Nilai saat ini'**
  String get commonCurrentValueLabel;

  /// Label generik 'Return' (persentase imbal hasil)
  ///
  /// In id, this message translates to:
  /// **'Return'**
  String get commonReturnLabel;

  /// Kata 'Untung' untuk label/status untung
  ///
  /// In id, this message translates to:
  /// **'Untung'**
  String get profitLossGainLabel;

  /// Kata 'Rugi' untuk label/status rugi
  ///
  /// In id, this message translates to:
  /// **'Rugi'**
  String get profitLossLossLabel;

  /// Judul state kosong daftar aset
  ///
  /// In id, this message translates to:
  /// **'Belum ada aset'**
  String get commonEmptyAssetsTitle;

  /// Label tombol tambah aset
  ///
  /// In id, this message translates to:
  /// **'Tambah aset'**
  String get commonAddAssetLabel;

  /// Label tombol tambah target
  ///
  /// In id, this message translates to:
  /// **'Tambah target'**
  String get commonAddTargetLabel;

  /// Judul state kosong target alokasi
  ///
  /// In id, this message translates to:
  /// **'Belum ada target alokasi'**
  String get commonEmptyTargetsTitle;

  /// Judul dialog konfirmasi hapus histori
  ///
  /// In id, this message translates to:
  /// **'Hapus histori?'**
  String get commonDeleteHistoryTitle;

  /// Pesan dialog konfirmasi hapus histori
  ///
  /// In id, this message translates to:
  /// **'Entri histori bulan ini akan dihapus.'**
  String get commonDeleteHistoryMessage;

  /// Snackbar sukses hapus histori
  ///
  /// In id, this message translates to:
  /// **'Histori dihapus.'**
  String get commonHistoryDeletedMessage;

  /// Snackbar gagal hapus histori
  ///
  /// In id, this message translates to:
  /// **'Gagal menghapus histori.'**
  String get commonDeleteHistoryFailedMessage;

  /// Judul state kosong histori
  ///
  /// In id, this message translates to:
  /// **'Belum ada histori'**
  String get commonEmptyHistoryTitle;

  /// Judul halaman update nilai aset
  ///
  /// In id, this message translates to:
  /// **'Catat nilai aset'**
  String get updateAssetValueTitle;

  /// Label dropdown pemilihan aset
  ///
  /// In id, this message translates to:
  /// **'Aset'**
  String get assetDropdownLabel;

  /// Opsi tipe pembaruan: menimpa nilai
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get updateTypeOverride;

  /// Opsi tipe pembaruan: menambah nilai
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get updateTypeIncrement;

  /// Label field total nilai aset (mode ubah)
  ///
  /// In id, this message translates to:
  /// **'Total nilai aset'**
  String get totalValueFieldLabel;

  /// Label field penambahan nilai (mode tambah)
  ///
  /// In id, this message translates to:
  /// **'Penambahan nilai'**
  String get incrementValueFieldLabel;

  /// Label field catatan opsional
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get noteFieldLabel;

  /// Judul kartu preview
  ///
  /// In id, this message translates to:
  /// **'Preview'**
  String get previewLabel;

  /// Label baris preview tambahan nilai
  ///
  /// In id, this message translates to:
  /// **'Tambahan nilai'**
  String get addedValueLabel;

  /// Label baris preview nilai terbaru
  ///
  /// In id, this message translates to:
  /// **'Nilai terbaru'**
  String get latestValueLabel;

  /// Label baris preview modal saat ini
  ///
  /// In id, this message translates to:
  /// **'Modal saat ini'**
  String get currentCostLabel;

  /// Label baris preview modal terbaru
  ///
  /// In id, this message translates to:
  /// **'Modal terbaru'**
  String get latestCostLabel;

  /// Snackbar sukses update nilai aset
  ///
  /// In id, this message translates to:
  /// **'Nilai {assetName} berhasil diperbarui.'**
  String assetValueUpdatedMessage(String assetName);

  /// Snackbar gagal update nilai aset
  ///
  /// In id, this message translates to:
  /// **'Pembaruan nilai aset belum berhasil. Coba lagi.'**
  String get updateAssetValueFailedMessage;

  /// Judul halaman histori portofolio
  ///
  /// In id, this message translates to:
  /// **'Histori'**
  String get historyTitle;

  /// Label time-weighted return kumulatif seluruh histori
  ///
  /// In id, this message translates to:
  /// **'Return sejak awal'**
  String get historyTwrSinceStartLabel;

  /// Label time-weighted return untuk satu tahun
  ///
  /// In id, this message translates to:
  /// **'Return {year}'**
  String historyTwrYearLabel(String year);

  /// Label time-weighted return yang disetahunkan
  ///
  /// In id, this message translates to:
  /// **'Per tahun'**
  String get historyTwrAnnualizedLabel;

  /// Keterangan singkat arti TWR di halaman histori
  ///
  /// In id, this message translates to:
  /// **'Time-weighted return: tidak terpengaruh setoran, mengukur hasil strategi'**
  String get historyTwrCaption;

  /// Pesan state kosong histori portofolio
  ///
  /// In id, this message translates to:
  /// **'Histori muncul setelah nilai aset dicatat.'**
  String get emptyHistoryMessage;

  /// Label chip filter semua tahun
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get allFilterLabel;

  /// Judul state kosong hasil filter
  ///
  /// In id, this message translates to:
  /// **'Tidak ada data pada filter ini'**
  String get noFilteredDataTitle;

  /// Pesan state kosong hasil filter
  ///
  /// In id, this message translates to:
  /// **'Pilih tahun lain.'**
  String get noFilteredDataMessage;

  /// Label perubahan untuk snapshot pertama
  ///
  /// In id, this message translates to:
  /// **'Data awal'**
  String get initialDataLabel;

  /// Judul state aset tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Aset tidak ditemukan'**
  String get assetNotFoundTitle;

  /// Pesan state aset tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Data aset yang Anda buka tidak tersedia.'**
  String get assetNotFoundMessage;

  /// Label metrik total modal
  ///
  /// In id, this message translates to:
  /// **'Total modal'**
  String get totalCostLabel;

  /// Label metrik alokasi portofolio
  ///
  /// In id, this message translates to:
  /// **'Alokasi portofolio'**
  String get allocationLabel;

  /// Aksi mencatat nilai pasar semua holding ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'Catat nilai pasar'**
  String get recordMarketValuesTooltip;

  /// Aksi mencatat nilai pasar semua holding ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'Catat nilai pasar?'**
  String get recordMarketValuesTitle;

  /// Aksi mencatat nilai pasar semua holding ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'Nilai {count} aset dari harga pasar terkini dicatat ke histori {month}. Nilai bulan itu untuk aset tersebut diganti; modal, jumlah unit, dan catatan tetap.'**
  String recordMarketValuesMessage(int count, String month);

  /// Catatan di dialog catat nilai pasar: jumlah holding yang dilewati karena harganya hanya dari cache
  ///
  /// In id, this message translates to:
  /// **'{count} aset belum punya harga terkini (offline atau gagal dimuat) sehingga tidak dicatat.'**
  String recordMarketValuesStaleExcluded(int count);

  /// Aksi mencatat nilai pasar semua holding ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'Catat'**
  String get recordMarketValuesButton;

  /// Aksi mencatat nilai pasar semua holding ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'Nilai pasar {count} aset dicatat'**
  String recordMarketValuesSuccess(int count);

  /// Keterangan nilai holding yang dihitung dari harga pasar terkini
  ///
  /// In id, this message translates to:
  /// **'Harga pasar {time}'**
  String marketValueAsOf(String time);

  /// Label metrik terakhir diperbarui
  ///
  /// In id, this message translates to:
  /// **'Terakhir diperbarui'**
  String get lastUpdatedLabel;

  /// Tombol menuju halaman update nilai
  ///
  /// In id, this message translates to:
  /// **'Catat nilai'**
  String get updateValueButton;

  /// Judul seksi histori nilai aset
  ///
  /// In id, this message translates to:
  /// **'Histori nilai'**
  String get historySectionTitle;

  /// Pesan state kosong histori aset
  ///
  /// In id, this message translates to:
  /// **'Histori muncul setelah nilai diperbarui.'**
  String get emptyAssetHistoryMessage;

  /// Judul default halaman detail aset
  ///
  /// In id, this message translates to:
  /// **'Detail aset'**
  String get defaultAssetDetailTitle;

  /// Tooltip tombol edit aset
  ///
  /// In id, this message translates to:
  /// **'Edit aset'**
  String get editAssetTooltip;

  /// Pesan target tidak ditemukan (form)
  ///
  /// In id, this message translates to:
  /// **'Target tidak ditemukan.'**
  String get targetNotFoundMessage;

  /// Pesan saat semua kategori sudah punya target (form tambah)
  ///
  /// In id, this message translates to:
  /// **'Semua kategori sudah punya target.'**
  String get allCategoriesHaveTargetMessage;

  /// Judul halaman edit target
  ///
  /// In id, this message translates to:
  /// **'Edit target'**
  String get editTargetTitle;

  /// Judul halaman tambah target
  ///
  /// In id, this message translates to:
  /// **'Tambah target'**
  String get addTargetTitle;

  /// Label field target alokasi
  ///
  /// In id, this message translates to:
  /// **'Target alokasi'**
  String get targetAllocationLabel;

  /// Tombol hapus target
  ///
  /// In id, this message translates to:
  /// **'Hapus target'**
  String get deleteTargetButton;

  /// Validasi target alokasi wajib diisi
  ///
  /// In id, this message translates to:
  /// **'Target alokasi wajib diisi.'**
  String get targetPercentageRequired;

  /// Validasi target alokasi tidak valid
  ///
  /// In id, this message translates to:
  /// **'Target alokasi tidak valid.'**
  String get targetPercentageInvalid;

  /// Validasi rentang target alokasi
  ///
  /// In id, this message translates to:
  /// **'Target alokasi harus di antara 0 sampai 100%.'**
  String get targetPercentageRange;

  /// Snackbar gagal simpan target
  ///
  /// In id, this message translates to:
  /// **'Target belum berhasil disimpan. Coba lagi.'**
  String get targetSaveFailedMessage;

  /// Judul dialog konfirmasi hapus target
  ///
  /// In id, this message translates to:
  /// **'Hapus target?'**
  String get deleteTargetTitle;

  /// Pesan dialog konfirmasi hapus target
  ///
  /// In id, this message translates to:
  /// **'Target {category} akan dihapus.'**
  String deleteTargetMessage(String category);

  /// Snackbar gagal hapus target
  ///
  /// In id, this message translates to:
  /// **'Target belum berhasil dihapus. Coba lagi.'**
  String get targetDeleteFailedMessage;

  /// Validasi total target alokasi melebihi 100%
  ///
  /// In id, this message translates to:
  /// **'Total target alokasi tidak boleh lebih dari 100%.'**
  String get targetPercentageExceededMessage;

  /// Judul halaman restore backup
  ///
  /// In id, this message translates to:
  /// **'Pulihkan dari backup'**
  String get restoreTitle;

  /// Judul error saat daftar backup gagal dimuat
  ///
  /// In id, this message translates to:
  /// **'Daftar backup gagal dimuat'**
  String get backupListLoadFailedTitle;

  /// Judul state kosong daftar backup
  ///
  /// In id, this message translates to:
  /// **'Belum ada backup'**
  String get emptyBackupTitle;

  /// Pesan state kosong daftar backup
  ///
  /// In id, this message translates to:
  /// **'Backup pertama Anda akan muncul di sini.'**
  String get emptyBackupMessage;

  /// Judul dialog konfirmasi restore
  ///
  /// In id, this message translates to:
  /// **'Pulihkan data ini?'**
  String get restoreDataTitle;

  /// Pesan dialog konfirmasi restore
  ///
  /// In id, this message translates to:
  /// **'Data portofolio saat ini akan diganti dengan backup {date}. Tindakan ini tidak dapat dibatalkan.'**
  String restoreDataMessage(String date);

  /// Label tombol pulihkan
  ///
  /// In id, this message translates to:
  /// **'Pulihkan'**
  String get restoreLabel;

  /// Snackbar sukses restore
  ///
  /// In id, this message translates to:
  /// **'Data berhasil dipulihkan.'**
  String get restoreSuccessMessage;

  /// Snackbar gagal restore
  ///
  /// In id, this message translates to:
  /// **'Pemulihan gagal. Coba lagi.'**
  String get restoreFailedMessage;

  /// Pesan aset tidak ditemukan (form)
  ///
  /// In id, this message translates to:
  /// **'Aset tidak ditemukan.'**
  String get assetNotFoundFormMessage;

  /// Judul halaman edit aset
  ///
  /// In id, this message translates to:
  /// **'Edit aset'**
  String get editAssetTitle;

  /// Judul halaman tambah aset
  ///
  /// In id, this message translates to:
  /// **'Tambah aset'**
  String get addAssetTitle;

  /// Label field nama aset
  ///
  /// In id, this message translates to:
  /// **'Nama aset'**
  String get assetNameLabel;

  /// Validasi nama aset wajib diisi
  ///
  /// In id, this message translates to:
  /// **'Nama aset wajib diisi.'**
  String get assetNameRequired;

  /// Label field kode aset
  ///
  /// In id, this message translates to:
  /// **'Kode aset'**
  String get assetCodeLabel;

  /// Validasi kode aset wajib diisi
  ///
  /// In id, this message translates to:
  /// **'Kode aset wajib diisi.'**
  String get assetCodeRequired;

  /// Helper text total modal opsional
  ///
  /// In id, this message translates to:
  /// **'Total dana yang disetor, untuk menghitung untung/rugi.'**
  String get totalCostOptionalHelper;

  /// Tombol hapus aset
  ///
  /// In id, this message translates to:
  /// **'Hapus aset'**
  String get deleteAssetButton;

  /// Judul dialog konfirmasi hapus aset
  ///
  /// In id, this message translates to:
  /// **'Hapus aset?'**
  String get deleteAssetTitle;

  /// Pesan dialog konfirmasi hapus aset
  ///
  /// In id, this message translates to:
  /// **'{assetName} akan dihapus dari daftar aset.'**
  String deleteAssetMessage(String assetName);

  /// Snackbar gagal simpan aset
  ///
  /// In id, this message translates to:
  /// **'Aset belum berhasil disimpan. Coba lagi.'**
  String get assetSaveFailedMessage;

  /// Judul halaman detail target
  ///
  /// In id, this message translates to:
  /// **'Detail target'**
  String get targetDetailTitle;

  /// Tooltip tombol edit target
  ///
  /// In id, this message translates to:
  /// **'Edit target'**
  String get editTargetTooltip;

  /// Judul state target tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Target tidak ditemukan'**
  String get targetNotFoundTitle;

  /// Pesan state target tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Data target yang Anda buka tidak tersedia.'**
  String get targetNotFoundDetailMessage;

  /// Label metrik nilai aktual
  ///
  /// In id, this message translates to:
  /// **'Nilai aktual'**
  String get actualValueLabel;

  /// Label metrik nilai target
  ///
  /// In id, this message translates to:
  /// **'Nilai target'**
  String get targetValueLabel;

  /// Judul seksi aset dalam kategori tertentu
  ///
  /// In id, this message translates to:
  /// **'Aset {category}'**
  String assetsInCategoryTitle(String category);

  /// Pesan state kosong aset dalam kategori
  ///
  /// In id, this message translates to:
  /// **'Belum ada aset pada kategori ini.'**
  String get emptyAssetsInCategoryMessage;

  /// Judul dialog info toleransi alokasi
  ///
  /// In id, this message translates to:
  /// **'Batas wajar'**
  String get reasonableRangeTitle;

  /// Teks rentang toleransi alokasi
  ///
  /// In id, this message translates to:
  /// **'{lower} - {upper} (toleransi ±{tolerance})'**
  String toleranceInfoText(String lower, String upper, String tolerance);

  /// Penjelasan aturan 5/25 toleransi alokasi
  ///
  /// In id, this message translates to:
  /// **'Mengikuti aturan 5/25: penyesuaian baru diperlukan saat alokasi melewati 5 poin persen atau 25% dari target, mana yang lebih kecil.'**
  String get toleranceRuleExplanation;

  /// Tooltip FAB tambah aset
  ///
  /// In id, this message translates to:
  /// **'Tambah aset'**
  String get addAssetTooltip;

  /// Label seksi aset nonaktif/arsip
  ///
  /// In id, this message translates to:
  /// **'Aset nonaktif'**
  String get inactiveAssetsLabel;

  /// Judul halaman daftar target
  ///
  /// In id, this message translates to:
  /// **'Target'**
  String get targetTitle;

  /// Tooltip FAB tambah target
  ///
  /// In id, this message translates to:
  /// **'Tambah target'**
  String get addTargetTooltip;

  /// Pesan state kosong daftar target
  ///
  /// In id, this message translates to:
  /// **'Tentukan porsi ideal tiap kategori aset supaya progres portofolio bisa dihitung.'**
  String get emptyTargetsMessage;

  /// Pesan ajakan hubungkan akun Google
  ///
  /// In id, this message translates to:
  /// **'Hubungkan akun Google untuk mem-backup data portofolio Anda.'**
  String get connectGoogleMessage;

  /// Tombol hubungkan akun Google
  ///
  /// In id, this message translates to:
  /// **'Hubungkan akun Google'**
  String get connectGoogleButton;

  /// Fallback teks saat email akun tidak tersedia
  ///
  /// In id, this message translates to:
  /// **'Akun Google terhubung'**
  String get connectedAccountFallback;

  /// Tombol putuskan akun Google
  ///
  /// In id, this message translates to:
  /// **'Putuskan'**
  String get disconnectButton;

  /// Label switch backup otomatis
  ///
  /// In id, this message translates to:
  /// **'Backup otomatis'**
  String get autoBackupLabel;

  /// Status sedang memulihkan data
  ///
  /// In id, this message translates to:
  /// **'Sedang memulihkan data...'**
  String get restoringMessage;

  /// Status belum pernah backup
  ///
  /// In id, this message translates to:
  /// **'Belum pernah backup.'**
  String get neverBackedUpMessage;

  /// Status waktu backup terakhir
  ///
  /// In id, this message translates to:
  /// **'Backup terakhir: {date}'**
  String lastBackupMessage(String date);

  /// Tombol backup sekarang
  ///
  /// In id, this message translates to:
  /// **'Backup sekarang'**
  String get backupNowButton;

  /// Tombol menuju halaman restore
  ///
  /// In id, this message translates to:
  /// **'Pulihkan dari backup'**
  String get restoreFromBackupButton;

  /// Judul dialog konfirmasi backup
  ///
  /// In id, this message translates to:
  /// **'Backup sekarang?'**
  String get confirmBackupTitle;

  /// Pesan dialog konfirmasi backup
  ///
  /// In id, this message translates to:
  /// **'Salinan data portofolio saat ini akan diunggah ke Google Drive dan menghitung ulang jadwal backup otomatis berikutnya.'**
  String get confirmBackupMessage;

  /// Label tombol konfirmasi backup
  ///
  /// In id, this message translates to:
  /// **'Backup'**
  String get backupLabel;

  /// Judul dialog konfirmasi putuskan akun
  ///
  /// In id, this message translates to:
  /// **'Putuskan akun Google?'**
  String get confirmDisconnectTitle;

  /// Pesan dialog konfirmasi putuskan akun
  ///
  /// In id, this message translates to:
  /// **'Backup otomatis akan berhenti dan aplikasi tidak lagi punya akses ke Google Drive. Data di perangkat dan backup yang sudah ada tidak dihapus.'**
  String get confirmDisconnectMessage;

  /// Pesan error gagal menghubungkan akun Google
  ///
  /// In id, this message translates to:
  /// **'Gagal menghubungkan akun Google.'**
  String get connectFailedMessage;

  /// Pesan error backup gagal
  ///
  /// In id, this message translates to:
  /// **'Backup gagal. Coba lagi nanti.'**
  String get backupFailedMessage;

  /// Pesan error akun Google belum terhubung
  ///
  /// In id, this message translates to:
  /// **'Akun Google belum terhubung.'**
  String get googleNotConnectedMessage;

  /// Pesan error otorisasi Google Drive dibutuhkan
  ///
  /// In id, this message translates to:
  /// **'Otorisasi Google Drive dibutuhkan.'**
  String get googleAuthorizationRequiredMessage;

  /// Pesan error file backup tidak valid
  ///
  /// In id, this message translates to:
  /// **'File backup tidak valid.'**
  String get invalidBackupFileMessage;

  /// Pesan saat auto-backup terakhir gagal
  ///
  /// In id, this message translates to:
  /// **'Backup otomatis terakhir gagal. Coba backup sekarang.'**
  String get autoBackupFailedMessage;

  /// Pesan restore ditolak karena skema backup lebih baru
  ///
  /// In id, this message translates to:
  /// **'Backup ini dibuat versi aplikasi yang lebih baru. Perbarui aplikasi dulu.'**
  String get incompatibleBackupVersionMessage;

  /// Pesan restore ditolak karena skema backup terlalu lama
  ///
  /// In id, this message translates to:
  /// **'Backup ini terlalu lama dan tidak bisa dipulihkan lagi. Pilih backup yang lebih baru.'**
  String get outdatedBackupVersionMessage;

  /// Pesan restore gagal diverifikasi dan data lama dipulihkan
  ///
  /// In id, this message translates to:
  /// **'File backup rusak. Data sebelumnya sudah dikembalikan.'**
  String get restoreVerificationFailedMessage;

  /// Peringatan backup sudah lama tidak berjalan
  ///
  /// In id, this message translates to:
  /// **'Backup terakhir sudah lebih dari {days} hari lalu.'**
  String backupStaleMessage(int days);

  /// Pesan state kosong dashboard
  ///
  /// In id, this message translates to:
  /// **'Catat nilai aset pertama untuk melihat ringkasan.'**
  String get emptyAssetsDashboardMessage;

  /// Pesan kartu belum ada target di dashboard
  ///
  /// In id, this message translates to:
  /// **'Buat target alokasi dulu agar progres portofolio bisa dihitung dengan benar.'**
  String get noTargetsCardMessage;

  /// Judul seksi aset utama dashboard
  ///
  /// In id, this message translates to:
  /// **'Aset utama'**
  String get mainAssetsTitle;

  /// Label aksi lihat semua aset
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get viewAllLabel;

  /// Validasi nilai aset tidak boleh negatif
  ///
  /// In id, this message translates to:
  /// **'Nilai aset tidak boleh kurang dari nol.'**
  String get invalidCurrentValueMessage;

  /// Validasi total modal tidak boleh negatif
  ///
  /// In id, this message translates to:
  /// **'Total modal tidak boleh kurang dari nol.'**
  String get invalidTotalCostMessage;

  /// Label metrik total nilai portofolio (kas + investasi) di kartu ringkasan dashboard
  ///
  /// In id, this message translates to:
  /// **'Total Ekuitas'**
  String get dashboardPortfolioValueLabel;

  /// Label metrik total aset kategori kas di kartu ringkasan dashboard
  ///
  /// In id, this message translates to:
  /// **'Kas'**
  String get dashboardCashLabel;

  /// Label singkat 'Modal', dipakai di kartu ringkasan dan header tabel aset
  ///
  /// In id, this message translates to:
  /// **'Investasi'**
  String get dashboardCapitalLabel;

  /// Label metrik jumlah aset di kartu ringkasan dashboard
  ///
  /// In id, this message translates to:
  /// **'Jumlah Aset'**
  String get dashboardAssetCountLabel;

  /// Label metrik untung/rugi di kartu ringkasan dashboard, meniru istilah aplikasi sekuritas
  ///
  /// In id, this message translates to:
  /// **'P&L'**
  String get dashboardProfitLossLabel;

  /// Label baris pintasan ke halaman histori dari kartu ringkasan
  ///
  /// In id, this message translates to:
  /// **'Lihat histori'**
  String get dashboardViewHistoryLabel;

  /// Bagian awal label screen-reader kartu ringkasan portofolio
  ///
  /// In id, this message translates to:
  /// **'Total portofolio {totalValue}. Kas {cash}'**
  String dashboardTotalPortfolioSemantic(String totalValue, String cash);

  /// Bagian untung/rugi label screen-reader kartu ringkasan portofolio
  ///
  /// In id, this message translates to:
  /// **'Modal {cost}. {profitLossLabel} {amount}'**
  String dashboardProfitLossSemantic(
    String cost,
    String profitLossLabel,
    String amount,
  );

  /// Header kolom kode aset pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'Kode'**
  String get assetTableCodeHeader;

  /// Header kolom nama aset pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get assetTableNameHeader;

  /// Header kolom alokasi pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'Alokasi'**
  String get assetTableAllocationHeader;

  /// Header kolom nilai pada tabel daftar aset, juga dipakai sebagai label legenda grafik histori
  ///
  /// In id, this message translates to:
  /// **'Nilai'**
  String get assetTableValueHeader;

  /// Header kolom tanggal diperbarui pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'Diperbarui'**
  String get assetTableUpdatedHeader;

  /// Header kolom harga pasar terkini pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'Harga Kini'**
  String get assetTableCurrentPriceHeader;

  /// Header kolom untung/rugi (disingkat) pada tabel daftar aset
  ///
  /// In id, this message translates to:
  /// **'U/R'**
  String get assetTableProfitLossHeader;

  /// Bagian nilai dan alokasi pada label screen-reader baris aset
  ///
  /// In id, this message translates to:
  /// **'Nilai {value}, alokasi {allocation}'**
  String assetSemanticValueAllocation(String value, String allocation);

  /// Bagian modal dan untung/rugi pada label screen-reader baris aset
  ///
  /// In id, this message translates to:
  /// **'Modal {cost}, {profitLossWord} {amount}'**
  String assetSemanticCostProfitLoss(
    String cost,
    String profitLossWord,
    String amount,
  );

  /// Label screen-reader grafik histori saat ada garis modal
  ///
  /// In id, this message translates to:
  /// **'Grafik nilai dan modal {startMonth} sampai {endMonth}, terendah {minValue}, tertinggi {maxValue}'**
  String historyChartSemanticLabelWithCost(
    String startMonth,
    String endMonth,
    String minValue,
    String maxValue,
  );

  /// Label screen-reader grafik histori saat hanya ada garis nilai
  ///
  /// In id, this message translates to:
  /// **'Grafik nilai {startMonth} sampai {endMonth}, terendah {minValue}, tertinggi {maxValue}'**
  String historyChartSemanticLabelValueOnly(
    String startMonth,
    String endMonth,
    String minValue,
    String maxValue,
  );

  /// Pesan placeholder grafik histori saat data kurang dari dua titik
  ///
  /// In id, this message translates to:
  /// **'Grafik muncul setelah ada minimal dua pencatatan nilai.'**
  String get historyChartPlaceholderMessage;

  /// Label screen-reader badge alokasi aset
  ///
  /// In id, this message translates to:
  /// **'Alokasi {percentage} dari portofolio'**
  String allocationBadgeSemanticLabel(String percentage);

  /// Label default kartu progres target alokasi
  ///
  /// In id, this message translates to:
  /// **'Target Alokasi'**
  String get targetProgressDefaultLabel;

  /// Subjudul default kartu progres target alokasi
  ///
  /// In id, this message translates to:
  /// **'Alokasi portofolio ideal'**
  String get targetProgressDefaultSubtitle;

  /// Label screen-reader kartu progres target alokasi
  ///
  /// In id, this message translates to:
  /// **'{label} {percentage} persen. {subtitle}'**
  String targetProgressSemanticLabel(
    String label,
    String percentage,
    String subtitle,
  );

  /// Satu item ringkasan screen-reader grafik donat kategori
  ///
  /// In id, this message translates to:
  /// **'{category} {percentage} persen'**
  String categoryDonutSemanticItem(String category, String percentage);

  /// Label screen-reader grafik donat alokasi per kategori
  ///
  /// In id, this message translates to:
  /// **'Grafik alokasi aktual per kategori: {summary}'**
  String categoryDonutSemanticLabel(String summary);

  /// Jumlah kategori di tengah grafik donat alokasi
  ///
  /// In id, this message translates to:
  /// **'{count} Kategori'**
  String categoryDonutCategoryCount(int count);

  /// Teks aktual vs target pada item alokasi target
  ///
  /// In id, this message translates to:
  /// **'Aktual {actual} dari target {target}'**
  String targetAllocationActualOfTarget(String actual, String target);

  /// Label screen-reader progres alokasi per kategori
  ///
  /// In id, this message translates to:
  /// **'Progres alokasi {category}'**
  String targetAllocationProgressSemanticLabel(String category);

  /// Status alokasi dalam batas wajar
  ///
  /// In id, this message translates to:
  /// **'Sesuai'**
  String get targetStatusOnTrack;

  /// Status alokasi di bawah batas wajar
  ///
  /// In id, this message translates to:
  /// **'Kurang'**
  String get targetStatusBelow;

  /// Status alokasi di atas batas wajar
  ///
  /// In id, this message translates to:
  /// **'Lebih'**
  String get targetStatusAbove;

  /// Label selisih nilai aktual terhadap target
  ///
  /// In id, this message translates to:
  /// **'Selisih'**
  String get targetDifferenceLabel;

  /// Label total nilai yang perlu ditambah ke kategori yang kurang
  ///
  /// In id, this message translates to:
  /// **'Perlu ditambah'**
  String get targetSummaryToAdd;

  /// Label total nilai yang perlu dikurangi dari kategori yang lebih
  ///
  /// In id, this message translates to:
  /// **'Perlu dikurangi'**
  String get targetSummaryToTrim;

  /// Judul daftar alokasi target per kategori
  ///
  /// In id, this message translates to:
  /// **'Alokasi per kategori'**
  String get targetAllocationListTitle;

  /// Label jumlah kategori di luar batas wajar
  ///
  /// In id, this message translates to:
  /// **'Di luar batas'**
  String get targetSummaryOffTrackLabel;

  /// Label persen alokasi aktual di detail target
  ///
  /// In id, this message translates to:
  /// **'Alokasi aktual'**
  String get targetActualAllocationLabel;

  /// Label selisih persen alokasi di detail target
  ///
  /// In id, this message translates to:
  /// **'Selisih alokasi'**
  String get targetDifferencePercentLabel;

  /// Label status alokasi di detail target
  ///
  /// In id, this message translates to:
  /// **'Status'**
  String get targetStatusLabel;

  /// Judul kolom tanggal tabel histori
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get historyTableDateHeader;

  /// Judul kolom perubahan tabel histori
  ///
  /// In id, this message translates to:
  /// **'Perubahan'**
  String get historyTableChangeHeader;

  /// Judul seksi return (TWR) dan tabel histori portofolio
  ///
  /// In id, this message translates to:
  /// **'Return Portofolio'**
  String get historyReturnSectionTitle;

  /// Keterangan periode perubahan nilai di hero histori
  ///
  /// In id, this message translates to:
  /// **'sejak {date}'**
  String historySinceLabel(String date);

  /// Persen target di bawah bar alokasi
  ///
  /// In id, this message translates to:
  /// **'Target {target}'**
  String targetAllocationTargetValue(String target);

  /// Keterangan selisih di kepala detail target
  ///
  /// In id, this message translates to:
  /// **'dari target'**
  String get targetHeroFromTarget;

  /// Judul halaman detail holding
  ///
  /// In id, this message translates to:
  /// **'Detail aset'**
  String get holdingDetailTitle;

  /// Tab periode 6 bulan
  ///
  /// In id, this message translates to:
  /// **'6B'**
  String get chartRange6M;

  /// Chip tabel histori per bulan
  ///
  /// In id, this message translates to:
  /// **'Bulanan'**
  String get historyMonthlyLabel;

  /// Chip tabel histori per tahun
  ///
  /// In id, this message translates to:
  /// **'Tahunan'**
  String get historyYearlyLabel;

  /// Legenda garis nilai portofolio di chart histori
  ///
  /// In id, this message translates to:
  /// **'Portofolio'**
  String get historyPortfolioLegend;

  /// Tautan lihat semua di kepala kartu
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get viewAllShortLabel;

  /// Tooltip tombol info pada header seksi
  ///
  /// In id, this message translates to:
  /// **'Info'**
  String get sectionHeaderInfoTooltip;

  /// Judul default tampilan error generik
  ///
  /// In id, this message translates to:
  /// **'Data belum dapat dimuat.'**
  String get appErrorDefaultTitle;

  /// Pesan default tampilan error generik
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan saat membaca data. Coba lagi.'**
  String get appErrorDefaultMessage;

  /// Label tombol coba lagi pada tampilan error generik
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get appErrorRetryButtonLabel;

  /// Judul kartu/section harga pasar Yahoo Finance
  ///
  /// In id, this message translates to:
  /// **'Harga Pasar'**
  String get marketPriceTitle;

  /// Label field simbol Yahoo Finance pada form aset
  ///
  /// In id, this message translates to:
  /// **'Simbol Yahoo Finance (opsional)'**
  String get marketSymbolLabel;

  /// Helper text field simbol Yahoo Finance
  ///
  /// In id, this message translates to:
  /// **'Contoh: BMRI.JK · BTC-USD · SPY'**
  String get marketSymbolHelper;

  /// Waktu harga pasar terakhir diperbarui
  ///
  /// In id, this message translates to:
  /// **'per {dateTime}'**
  String marketAsOf(String dateTime);

  /// Chip penanda harga pasar dari cache (offline)
  ///
  /// In id, this message translates to:
  /// **'Offline'**
  String get marketOfflineChip;

  /// Status memuat harga pasar
  ///
  /// In id, this message translates to:
  /// **'Memuat harga…'**
  String get marketLoading;

  /// Pesan singkat harga pasar gagal dimuat (tile ringkas)
  ///
  /// In id, this message translates to:
  /// **'Harga tidak tersedia'**
  String get marketUnavailableShort;

  /// Pesan simbol pasar tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Simbol {symbol} tidak ditemukan di Yahoo Finance.'**
  String marketSymbolNotFound(String symbol);

  /// Pesan harga pasar gagal dimuat, tanpa cache
  ///
  /// In id, this message translates to:
  /// **'Harga belum bisa dimuat. Tarik untuk coba lagi.'**
  String get marketUnavailable;

  /// Placeholder chart harga pasar tanpa data cukup
  ///
  /// In id, this message translates to:
  /// **'Data chart belum tersedia.'**
  String get marketChartEmpty;

  /// Judul section statistik perdagangan Yahoo Finance
  ///
  /// In id, this message translates to:
  /// **'Data Perdagangan'**
  String get marketStatsTitle;

  /// Label statistik penutupan hari sebelumnya
  ///
  /// In id, this message translates to:
  /// **'Penutupan Sebelumnya'**
  String get statPrevClose;

  /// Label statistik harga tertinggi hari ini
  ///
  /// In id, this message translates to:
  /// **'Tertinggi Hari Ini'**
  String get statDayHigh;

  /// Label statistik harga terendah hari ini
  ///
  /// In id, this message translates to:
  /// **'Terendah Hari Ini'**
  String get statDayLow;

  /// Label statistik volume perdagangan
  ///
  /// In id, this message translates to:
  /// **'Volume'**
  String get statVolume;

  /// Label statistik harga tertinggi 52 minggu
  ///
  /// In id, this message translates to:
  /// **'Tertinggi 52 Minggu'**
  String get statFiftyTwoWeekHigh;

  /// Label statistik harga terendah 52 minggu
  ///
  /// In id, this message translates to:
  /// **'Terendah 52 Minggu'**
  String get statFiftyTwoWeekLow;

  /// Tombol menuju halaman edit aset
  ///
  /// In id, this message translates to:
  /// **'Edit Aset'**
  String get editAssetButton;

  /// Label tab rentang chart 1 hari
  ///
  /// In id, this message translates to:
  /// **'1D'**
  String get chartRange1D;

  /// Label tab rentang chart 1 minggu
  ///
  /// In id, this message translates to:
  /// **'1W'**
  String get chartRange1W;

  /// Label tab rentang chart 1 bulan
  ///
  /// In id, this message translates to:
  /// **'1B'**
  String get chartRange1M;

  /// Label tab rentang chart 3 bulan
  ///
  /// In id, this message translates to:
  /// **'3B'**
  String get chartRange3M;

  /// Label tab rentang chart sejak awal tahun
  ///
  /// In id, this message translates to:
  /// **'YTD'**
  String get chartRangeYTD;

  /// Label tab rentang chart 1 tahun
  ///
  /// In id, this message translates to:
  /// **'1T'**
  String get chartRange1Y;

  /// Label tab rentang chart 3 tahun
  ///
  /// In id, this message translates to:
  /// **'3T'**
  String get chartRange3Y;

  /// Label tab rentang chart 5 tahun
  ///
  /// In id, this message translates to:
  /// **'5T'**
  String get chartRange5Y;

  /// Label periode perubahan harga rentang 1 hari
  ///
  /// In id, this message translates to:
  /// **'Hari Ini'**
  String get chartPeriodToday;

  /// Label periode perubahan harga rentang 1 minggu
  ///
  /// In id, this message translates to:
  /// **'1 Minggu Terakhir'**
  String get chartPeriodPastWeek;

  /// Label periode perubahan harga rentang 1 bulan
  ///
  /// In id, this message translates to:
  /// **'1 Bulan Terakhir'**
  String get chartPeriodPastMonth;

  /// Label periode perubahan harga rentang 3 bulan
  ///
  /// In id, this message translates to:
  /// **'3 Bulan Terakhir'**
  String get chartPeriodPastThreeMonths;

  /// Label periode perubahan harga sejak awal tahun
  ///
  /// In id, this message translates to:
  /// **'Sejak Awal Tahun'**
  String get chartPeriodYearToDate;

  /// Label periode perubahan harga rentang 1 tahun
  ///
  /// In id, this message translates to:
  /// **'1 Tahun Terakhir'**
  String get chartPeriodPastYear;

  /// Label periode perubahan harga rentang 3 tahun
  ///
  /// In id, this message translates to:
  /// **'3 Tahun Terakhir'**
  String get chartPeriodPastThreeYears;

  /// Label periode perubahan harga rentang 5 tahun
  ///
  /// In id, this message translates to:
  /// **'5 Tahun Terakhir'**
  String get chartPeriodPastFiveYears;

  /// Label metrik/field harga rata-rata beli per unit
  ///
  /// In id, this message translates to:
  /// **'Harga rata-rata beli'**
  String get avgBuyPriceLabel;

  /// Label metrik jumlah unit
  ///
  /// In id, this message translates to:
  /// **'Jumlah unit'**
  String get quantityLabel;

  /// Helper field nilai non-IDR: hasil konversi ke Rupiah
  ///
  /// In id, this message translates to:
  /// **'≈ {idrValue} (1 {currency} = {rate})'**
  String foreignValueHelper(String idrValue, String currency, String rate);

  /// Helper saat kurs konversi sedang dimuat
  ///
  /// In id, this message translates to:
  /// **'Mengambil kurs…'**
  String get fxRateLoadingMessage;

  /// Pesan saat kurs konversi ke IDR gagal dimuat
  ///
  /// In id, this message translates to:
  /// **'Kurs tidak tersedia. Isi kurs manual atau pilih IDR.'**
  String get fxRateUnavailableMessage;

  /// Label field kurs manual pada form update nilai
  ///
  /// In id, this message translates to:
  /// **'Kurs 1 {currency} (Rp)'**
  String fxRateFieldLabel(String currency);

  /// Helper field kurs saat kurs Yahoo gagal dimuat
  ///
  /// In id, this message translates to:
  /// **'Kurs pasar tidak tersedia. Isi kurs secara manual.'**
  String get fxRateManualHint;

  /// Kurs yang dipakai pada satu baris histori aset
  ///
  /// In id, this message translates to:
  /// **'1 {currency} = {rate}'**
  String fxRateHistoryLabel(String currency, String rate);

  /// Pemisahan master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Aset masih ada di portofolio. Keluarkan dari portofolio dulu sebelum menghapus.'**
  String get assetHasHoldingMessage;

  /// Pemisahan master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Keluarkan dari portofolio'**
  String get removeFromPortfolioButton;

  /// Pemisahan master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Keluarkan dari portofolio?'**
  String get removeFromPortfolioTitle;

  /// No description provided for @removeFromPortfolioMessage.
  ///
  /// In id, this message translates to:
  /// **'Nilai dan histori {assetName} akan dihapus dari portofolio. Asetnya tetap ada di daftar aset.'**
  String removeFromPortfolioMessage(String assetName);

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Portofolio'**
  String get portfolioTitle;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Daftar aset'**
  String get masterAssetsTitle;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Data'**
  String get settingsDataSection;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Nama, kode, kategori, dan simbol pasar'**
  String get masterAssetsSettingsSubtitle;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Tambahkan aset (mis. saham, kripto, kas) ke daftar ini. Nilainya dicatat di Portofolio.'**
  String get emptyMasterAssetsMessage;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Portofolio masih kosong'**
  String get emptyPortfolioTitle;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Pilih aset atau tambahkan aset baru, lalu catat nilainya.'**
  String get emptyPortfolioMessage;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Catat nilai aset'**
  String get addToPortfolioLabel;

  /// Label field nilai untuk aset yang nilainya mengikuti harga pasar
  ///
  /// In id, this message translates to:
  /// **'Total nilai aset (opsional)'**
  String get totalValueOptionalFieldLabel;

  /// Helper field nilai kosong pada aset pasar
  ///
  /// In id, this message translates to:
  /// **'Kosongkan untuk pakai harga pasar: {value}'**
  String autoMarketValueHelper(String value);

  /// Helper field nilai aset pasar saat tanggal di luar bulan berjalan
  ///
  /// In id, this message translates to:
  /// **'Harga pasar hanya untuk bulan ini; isi nilai bulan yang dipilih.'**
  String get manualValueRequiredHelper;

  /// Error field nilai aset pasar kosong saat tanggal di luar bulan berjalan
  ///
  /// In id, this message translates to:
  /// **'Isi total nilai untuk bulan yang dipilih.'**
  String get manualValueRequiredMessage;

  /// Label pratinjau: nilai tercatat terakhir sebelum update
  ///
  /// In id, this message translates to:
  /// **'Nilai tercatat'**
  String get recordedValueLabel;

  /// Helper field nominal kosong: nilai yang dipakai otomatis
  ///
  /// In id, this message translates to:
  /// **'Otomatis: {value}'**
  String autoValueHelper(String value);

  /// Tombol kecil pengisi field nominal dari hasil hitung field lain
  ///
  /// In id, this message translates to:
  /// **'Isi otomatis: {value}'**
  String autofillButton(String value);

  /// Validasi minimal satu field nilai terisi
  ///
  /// In id, this message translates to:
  /// **'Isi minimal salah satu: jumlah unit, harga beli, modal, atau nilai.'**
  String get atLeastOneValueMessage;

  /// Validasi angka tidak valid
  ///
  /// In id, this message translates to:
  /// **'Angka tidak valid.'**
  String get invalidNumberMessage;

  /// Pesan saat nilai total tidak bisa diturunkan dari field lain
  ///
  /// In id, this message translates to:
  /// **'Nilai aset belum bisa dihitung. Isi nilai total atau jumlah unit.'**
  String get valueUnresolvedMessage;

  /// Label kategori aset: kripto
  ///
  /// In id, this message translates to:
  /// **'Kripto'**
  String get categoryCrypto;

  /// Label kategori aset: saham
  ///
  /// In id, this message translates to:
  /// **'Saham'**
  String get categoryStock;

  /// Label kategori aset: reksa dana
  ///
  /// In id, this message translates to:
  /// **'Reksa Dana'**
  String get categoryMutualFund;

  /// Label kategori aset: indeks/ETF
  ///
  /// In id, this message translates to:
  /// **'Indeks / ETF'**
  String get categoryIndexEtf;

  /// Label kategori aset: logam mulia
  ///
  /// In id, this message translates to:
  /// **'Logam Mulia'**
  String get categoryPreciousMetal;

  /// Label kategori aset: kas
  ///
  /// In id, this message translates to:
  /// **'Kas'**
  String get categoryCash;

  /// Label kategori aset: lainnya
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get categoryOther;

  /// Validasi nilai aset kosong
  ///
  /// In id, this message translates to:
  /// **'Nilai aset wajib diisi.'**
  String get valueRequiredMessage;

  /// Validasi nilai aset tidak valid
  ///
  /// In id, this message translates to:
  /// **'Nilai aset tidak valid.'**
  String get valueInvalidMessage;

  /// Validasi nilai aset negatif
  ///
  /// In id, this message translates to:
  /// **'Nilai aset tidak boleh kurang dari nol.'**
  String get valueNegativeMessage;

  /// Validasi aset belum dipilih
  ///
  /// In id, this message translates to:
  /// **'Aset wajib dipilih.'**
  String get assetRequiredMessage;

  /// Validasi tanggal belum dipilih
  ///
  /// In id, this message translates to:
  /// **'Tanggal wajib dipilih.'**
  String get dateRequiredMessage;

  /// Validasi panjang catatan
  ///
  /// In id, this message translates to:
  /// **'Catatan maksimal {max} karakter.'**
  String noteTooLongMessage(int max);

  /// Baris setelan menuju daftar master aset
  ///
  /// In id, this message translates to:
  /// **'Daftar aset'**
  String get settingsAssetsLabel;

  /// Snackbar saat restore diminta ketika backup/restore lain masih berjalan
  ///
  /// In id, this message translates to:
  /// **'Backup atau pemulihan sedang berjalan. Tunggu sampai selesai.'**
  String get restoreInProgressMessage;

  /// Tombol singkat di bar bawah detail untuk mencatat pembelian
  ///
  /// In id, this message translates to:
  /// **'Beli'**
  String get recordPurchaseButton;

  /// Judul sheet catat pembelian
  ///
  /// In id, this message translates to:
  /// **'Catat pembelian'**
  String get recordPurchaseTitle;

  /// Field total uang yang dibayar untuk satu pembelian, fee termasuk
  ///
  /// In id, this message translates to:
  /// **'Total dibayar'**
  String get purchasePaidLabel;

  /// Helper field total dibayar
  ///
  /// In id, this message translates to:
  /// **'Termasuk fee, salin dari riwayat transaksi'**
  String get purchasePaidHelper;

  /// Field jumlah unit/lot yang didapat dari satu pembelian
  ///
  /// In id, this message translates to:
  /// **'Jumlah didapat'**
  String get purchaseQuantityLabel;

  /// Satuan lot saham IDX
  ///
  /// In id, this message translates to:
  /// **'lot'**
  String get lotUnit;

  /// Pesan saat posisi lama belum cukup lengkap untuk menghitung rata-rata
  ///
  /// In id, this message translates to:
  /// **'Isi jumlah unit dan harga rata-rata beli dulu lewat Edit portofolio di menu ⋮.'**
  String get purchaseIncompleteMessage;

  /// Snackbar sukses catat pembelian
  ///
  /// In id, this message translates to:
  /// **'Pembelian {assetName} dicatat.'**
  String purchaseRecordedMessage(String assetName);

  /// Snackbar gagal catat pembelian
  ///
  /// In id, this message translates to:
  /// **'Pembelian belum tercatat. Coba lagi.'**
  String get purchaseFailedMessage;

  /// Tombol di form catat nilai untuk membuat aset baru lalu langsung memilihnya
  ///
  /// In id, this message translates to:
  /// **'Aset baru'**
  String get newAssetButton;

  /// Keterangan pemilih aset di form catat nilai saat daftar aset kosong
  ///
  /// In id, this message translates to:
  /// **'Belum ada aset. Tambahkan aset baru dulu.'**
  String get noAssetsYetHelper;

  /// Snackbar setelah aset baru dibuat dari daftar aset
  ///
  /// In id, this message translates to:
  /// **'{assetName} ditambahkan'**
  String assetCreatedMessage(String assetName);

  /// Tooltip menu titik tiga di AppBar
  ///
  /// In id, this message translates to:
  /// **'Aksi lain'**
  String get moreActionsTooltip;

  /// Baris di tab Portofolio: holding bernilai pasar yang belum dicatat ke histori bulan ini
  ///
  /// In id, this message translates to:
  /// **'{count} aset belum dicatat bulan ini'**
  String marketValuesPendingMessage(int count);

  /// Penjelasan singkat di atas form catat nilai
  ///
  /// In id, this message translates to:
  /// **'Isi kondisi aset per tanggal catat. Untuk pembelian baru, pakai Catat beli di detail aset.'**
  String get updateValueIntro;

  /// Tombol memunculkan field catatan di form catat nilai
  ///
  /// In id, this message translates to:
  /// **'Tambah catatan'**
  String get addNoteButton;

  /// Tombol singkat di bar bawah detail untuk mencatat penjualan
  ///
  /// In id, this message translates to:
  /// **'Jual'**
  String get sellButton;

  /// Judul sheet catat penjualan
  ///
  /// In id, this message translates to:
  /// **'Catat penjualan'**
  String get recordSaleTitle;

  /// Field total uang yang diterima dari satu penjualan, setelah fee
  ///
  /// In id, this message translates to:
  /// **'Total diterima'**
  String get saleReceivedLabel;

  /// Helper field total diterima
  ///
  /// In id, this message translates to:
  /// **'Setelah dipotong fee, salin dari riwayat transaksi'**
  String get saleReceivedHelper;

  /// Field jumlah unit/lot yang dijual
  ///
  /// In id, this message translates to:
  /// **'Jumlah dijual'**
  String get saleQuantityLabel;

  /// Tombol mengisi jumlah dijual dengan seluruh jumlah yang dimiliki
  ///
  /// In id, this message translates to:
  /// **'Jual semua'**
  String get sellAllButton;

  /// Validasi jumlah dijual lebih besar dari jumlah dimiliki
  ///
  /// In id, this message translates to:
  /// **'Melebihi jumlah yang dimiliki ({quantity})'**
  String saleExceedsMessage(String quantity);

  /// Pesan saat holding belum punya jumlah unit sehingga penjualan tak bisa dihitung
  ///
  /// In id, this message translates to:
  /// **'Isi jumlah unit dulu lewat Edit portofolio di menu ⋮.'**
  String get saleIncompleteMessage;

  /// Baris pratinjau untung/rugi dari penjualan
  ///
  /// In id, this message translates to:
  /// **'Untung/rugi terealisasi'**
  String get realizedProfitLabel;

  /// Snackbar setelah penjualan dicatat
  ///
  /// In id, this message translates to:
  /// **'Penjualan {assetName} dicatat.'**
  String saleRecordedMessage(String assetName);

  /// Snackbar gagal catat penjualan
  ///
  /// In id, this message translates to:
  /// **'Penjualan belum tercatat. Coba lagi.'**
  String get saleFailedMessage;

  /// Item menu ⋮ di detail aset untuk mengoreksi jumlah unit, harga beli, modal, dan nilai
  ///
  /// In id, this message translates to:
  /// **'Edit portofolio'**
  String get editPortfolioMenu;

  /// Label pilihan mata uang tampilan di kartu metrik detail aset
  ///
  /// In id, this message translates to:
  /// **'Tampilkan dalam'**
  String get displayCurrencyLabel;

  /// Keterangan di kartu metrik saat angka dikonversi ke mata uang lain
  ///
  /// In id, this message translates to:
  /// **'Dihitung dengan kurs hari ini, 1 {currency} = {rate}'**
  String convertedAtTodayRateNote(String currency, String rate);

  /// Label switch catat nilai pasar otomatis di Setelan
  ///
  /// In id, this message translates to:
  /// **'Catat nilai pasar otomatis'**
  String get autoRecordMarketValuesLabel;

  /// Penjelasan switch catat nilai pasar otomatis
  ///
  /// In id, this message translates to:
  /// **'Saham, kripto, dan ETF dicatat bulanan saat aplikasi dibuka.'**
  String get autoRecordMarketValuesSubtitle;

  /// Snackbar setelah nilai pasar dicatat otomatis
  ///
  /// In id, this message translates to:
  /// **'Nilai pasar {count} aset untuk bulan ini sudah dicatat otomatis'**
  String autoRecordMarketValuesSuccess(int count);

  /// Tombol memilih screenshot aplikasi investasi untuk mengisi form otomatis
  ///
  /// In id, this message translates to:
  /// **'Isi dari screenshot'**
  String get screenshotFillButton;

  /// Label tombol isi dari screenshot saat screenshot sedang dibaca
  ///
  /// In id, this message translates to:
  /// **'Membaca screenshot...'**
  String get screenshotReadingLabel;

  /// Snackbar setelah form terisi dari screenshot
  ///
  /// In id, this message translates to:
  /// **'Angka dari screenshot sudah diisi. Periksa lagi sebelum menyimpan.'**
  String get screenshotFilledMessage;

  /// Snackbar saat aset tidak terbaca di screenshot
  ///
  /// In id, this message translates to:
  /// **'{asset} tidak ditemukan di screenshot ini. Coba screenshot lain dari Stockbit, Bibit, GoTrade, atau Tokocrypto.'**
  String screenshotNotFoundMessage(String asset);

  /// Snackbar saat pembacaan screenshot gagal (jaringan/kuota)
  ///
  /// In id, this message translates to:
  /// **'Screenshot belum bisa dibaca. Periksa koneksi internet Anda, lalu coba lagi.'**
  String get screenshotReadFailedMessage;

  /// Snackbar saat galeri gagal dibuka
  ///
  /// In id, this message translates to:
  /// **'Galeri tidak bisa dibuka. Coba lagi.'**
  String get screenshotPickFailedMessage;

  /// Pesan di bawah tombol screenshot saat hanya sebagian angka terbaca; feedback = penjelasan dari AI
  ///
  /// In id, this message translates to:
  /// **'Sebagian angka sudah diisi. {feedback}'**
  String screenshotPartlyFilledMessage(String feedback);

  /// Pesan saat angka terbaca tapi tidak bisa dipakai (mis. mata uang tidak didukung)
  ///
  /// In id, this message translates to:
  /// **'Angka di screenshot ini tidak cocok untuk {asset}. Silakan isi sendiri.'**
  String screenshotUnusableMessage(String asset);

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Cari saham, ETF, atau kripto'**
  String get assetSearchButton;

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Nama, kode, dan simbol akan terisi sendiri.'**
  String get assetSearchButtonHint;

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Ketik kode atau nama, mis. BBCA atau Bitcoin'**
  String get assetSearchHint;

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Cari saham, indeks, ETF, atau kripto yang ingin Anda tambahkan.'**
  String get assetSearchIntro;

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Tidak ada aset yang cocok. Coba kata lain, atau isi datanya sendiri di form.'**
  String get assetSearchEmptyMessage;

  /// Pencarian saham & kripto di form aset
  ///
  /// In id, this message translates to:
  /// **'Pencarian butuh koneksi internet. Coba lagi, atau isi datanya sendiri di form.'**
  String get assetSearchFailedMessage;

  /// Pesan saat kuota harian Gemini habis di semua model
  ///
  /// In id, this message translates to:
  /// **'Jatah baca screenshot hari ini sudah habis. Silakan isi angkanya sendiri, atau coba lagi besok.'**
  String get screenshotQuotaMessage;

  /// Tab semua hasil di halaman cari aset
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get assetSearchTabAll;

  /// Label switch sembunyikan holding bernilai kecil di Setelan
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan aset di bawah 1 USD'**
  String get hideSmallHoldingsLabel;

  /// Penjelasan switch sembunyikan holding bernilai kecil
  ///
  /// In id, this message translates to:
  /// **'Disembunyikan dari daftar Portofolio, tetap dihitung dalam total.'**
  String get hideSmallHoldingsSubtitle;

  /// Kata pengganti nominal uang pada pembaca layar saat mode sembunyikan saldo aktif
  ///
  /// In id, this message translates to:
  /// **'disembunyikan'**
  String get hiddenBalanceSemantic;

  /// Tooltip tombol bagikan di AppBar
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get shareActionTooltip;

  /// Label tombol utama bagikan di sheet preview
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get shareButtonLabel;

  /// Label tombol simpan kartu ke galeri di sheet preview
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get shareSaveButtonLabel;

  /// Snackbar setelah kartu berhasil disimpan ke galeri
  ///
  /// In id, this message translates to:
  /// **'Kartu disimpan ke galeri.'**
  String get shareSavedMessage;

  /// Snackbar saat simpan ke galeri gagal
  ///
  /// In id, this message translates to:
  /// **'Gagal menyimpan ke galeri. Coba lagi.'**
  String get shareSaveFailedMessage;

  /// Snackbar saat izin penyimpanan galeri ditolak
  ///
  /// In id, this message translates to:
  /// **'Izin galeri ditolak. Aktifkan di pengaturan perangkat.'**
  String get shareSavePermissionDeniedMessage;

  /// Judul sheet preview kartu bagikan
  ///
  /// In id, this message translates to:
  /// **'Bagikan kartu'**
  String get shareSheetTitle;

  /// Snackbar saat gagal mengekspor atau membagikan kartu
  ///
  /// In id, this message translates to:
  /// **'Gagal membagikan gambar. Coba lagi.'**
  String get shareFailedMessage;

  /// Tab jenis kartu performa portofolio
  ///
  /// In id, this message translates to:
  /// **'Performa'**
  String get shareTabPerformance;

  /// Tab jenis kartu alokasi per kategori
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get shareTabByCategory;

  /// Tab jenis kartu alokasi per aset
  ///
  /// In id, this message translates to:
  /// **'Aset'**
  String get shareTabByAsset;

  /// Opsi ukuran kartu kecil 16:10
  ///
  /// In id, this message translates to:
  /// **'Kecil'**
  String get shareSizeSmall;

  /// Opsi ukuran kartu besar 73:100
  ///
  /// In id, this message translates to:
  /// **'Besar'**
  String get shareSizeLarge;

  /// Switch tampilkan nominal uang pada kartu share
  ///
  /// In id, this message translates to:
  /// **'Tampilkan nominal'**
  String get shareShowNominalLabel;

  /// Judul kartu share performa portofolio
  ///
  /// In id, this message translates to:
  /// **'Performa Portofolio'**
  String get sharePerfTitle;

  /// Label periode sepanjang waktu di kartu share
  ///
  /// In id, this message translates to:
  /// **'Sepanjang waktu'**
  String get shareAllTimeLabel;

  /// Label angka utama return di kartu share
  ///
  /// In id, this message translates to:
  /// **'Return'**
  String get shareReturnLabel;

  /// Subjudul sejak bulan mulai investasi di kartu share
  ///
  /// In id, this message translates to:
  /// **'Sejak {monthYear}'**
  String shareSinceLabel(String monthYear);

  /// Subjudul mulai beli aset di kartu share satu aset
  ///
  /// In id, this message translates to:
  /// **'Mulai beli {monthYear}'**
  String shareBuyingSinceLabel(String monthYear);

  /// Label kolom modal di kartu share
  ///
  /// In id, this message translates to:
  /// **'Modal'**
  String get shareInvestedLabel;

  /// Label kolom nilai kini di kartu share
  ///
  /// In id, this message translates to:
  /// **'Nilai kini'**
  String get shareCurrentValueLabel;

  /// Label untung di kartu share
  ///
  /// In id, this message translates to:
  /// **'Untung'**
  String get shareProfitLabel;

  /// Label rugi di kartu share
  ///
  /// In id, this message translates to:
  /// **'Rugi'**
  String get shareLossLabel;

  /// Label lama investasi di kartu share
  ///
  /// In id, this message translates to:
  /// **'Lama investasi'**
  String get shareDurationLabel;

  /// Label jumlah aset di kartu share
  ///
  /// In id, this message translates to:
  /// **'Aset'**
  String get shareAssetsLabel;

  /// Label aset paling cuan di kartu share
  ///
  /// In id, this message translates to:
  /// **'Paling cuan'**
  String get shareTopGainerLabel;

  /// Label harga rata-rata beli di kartu share
  ///
  /// In id, this message translates to:
  /// **'Harga rata-rata'**
  String get shareAvgPriceLabel;

  /// Label harga kini di kartu share
  ///
  /// In id, this message translates to:
  /// **'Harga kini'**
  String get shareCurrentPriceLabel;

  /// Label porsi alokasi aset di kartu share
  ///
  /// In id, this message translates to:
  /// **'Porsi'**
  String get shareWeightLabel;

  /// Label nilai pasar aset di kartu share
  ///
  /// In id, this message translates to:
  /// **'Nilai'**
  String get shareValueLabel;

  /// Judul kartu share alokasi per kategori
  ///
  /// In id, this message translates to:
  /// **'Alokasi per Kategori'**
  String get shareAllocCategoryTitle;

  /// Judul kartu share alokasi per aset
  ///
  /// In id, this message translates to:
  /// **'Alokasi per Aset'**
  String get shareAllocAssetTitle;

  /// Kata kategori di tengah donat alokasi
  ///
  /// In id, this message translates to:
  /// **'kategori'**
  String get shareCategoriesWord;

  /// Kata aset di tengah donat alokasi
  ///
  /// In id, this message translates to:
  /// **'aset'**
  String get shareAssetsWord;

  /// Label kelompok aset lainnya di kartu alokasi per aset
  ///
  /// In id, this message translates to:
  /// **'Lainnya ({count})'**
  String shareOthersLabel(int count);

  /// Durasi investasi tahun dan bulan
  ///
  /// In id, this message translates to:
  /// **'{years} thn {months} bln'**
  String shareDurationYearsMonths(int years, int months);

  /// Durasi investasi tahun genap
  ///
  /// In id, this message translates to:
  /// **'{years} thn'**
  String shareDurationYears(int years);

  /// Durasi investasi kurang dari setahun
  ///
  /// In id, this message translates to:
  /// **'{months} bln'**
  String shareDurationMonths(int months);

  /// Durasi investasi kurang dari sebulan
  ///
  /// In id, this message translates to:
  /// **'< 1 bln'**
  String get shareDurationUnderMonth;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
