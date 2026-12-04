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

  /// Pilihan bahasa mengikuti sistem
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get languageSystem;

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

  /// Judul state kosong histori
  ///
  /// In id, this message translates to:
  /// **'Belum ada histori'**
  String get commonEmptyHistoryTitle;

  /// Judul halaman histori portofolio
  ///
  /// In id, this message translates to:
  /// **'Histori'**
  String get historyTitle;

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
  /// **'Belum ada data untuk filter ini'**
  String get noFilteredDataTitle;

  /// Pesan state kosong hasil filter
  ///
  /// In id, this message translates to:
  /// **'Coba pilih tahun lain.'**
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
  /// **'Target alokasi belum diisi.'**
  String get targetPercentageRequired;

  /// Validasi target alokasi tidak valid
  ///
  /// In id, this message translates to:
  /// **'Isi target alokasi dengan angka saja, tanpa huruf.'**
  String get targetPercentageInvalid;

  /// Validasi rentang target alokasi
  ///
  /// In id, this message translates to:
  /// **'Isi target alokasi antara 0 dan 100%.'**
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
  /// **'Daftar backup belum bisa dimuat'**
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
  /// **'Data portofolio Anda saat ini akan diganti dengan backup {date}. Langkah ini tidak bisa dibatalkan.'**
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
  /// **'Data belum bisa dipulihkan. Coba lagi, atau pilih backup lain.'**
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
  /// **'Nama aset belum diisi.'**
  String get assetNameRequired;

  /// Label field kode aset
  ///
  /// In id, this message translates to:
  /// **'Kode aset'**
  String get assetCodeLabel;

  /// Validasi kode aset wajib diisi
  ///
  /// In id, this message translates to:
  /// **'Kode aset belum diisi.'**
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
  /// **'Aturan 5/25: alokasi dianggap melenceng jika selisihnya lebih dari 5 poin persen atau 25% dari target, mana yang lebih kecil.'**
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
  /// **'Hubungkan akun Google supaya data portofolio Anda bisa di-backup.'**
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
  /// **'Data portofolio Anda akan disalin ke Google Drive. Jadwal backup otomatis berikutnya dihitung ulang dari sekarang.'**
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
  /// **'Akun Google belum bisa dihubungkan. Coba lagi.'**
  String get connectFailedMessage;

  /// Pesan error backup gagal
  ///
  /// In id, this message translates to:
  /// **'Backup belum berhasil. Coba lagi nanti.'**
  String get backupFailedMessage;

  /// Pesan error akun Google belum terhubung
  ///
  /// In id, this message translates to:
  /// **'Hubungkan akun Google Anda dulu.'**
  String get googleNotConnectedMessage;

  /// Pesan error otorisasi Google Drive dibutuhkan
  ///
  /// In id, this message translates to:
  /// **'Izinkan aplikasi mengakses Google Drive Anda, lalu coba lagi.'**
  String get googleAuthorizationRequiredMessage;

  /// Pesan error file backup tidak valid
  ///
  /// In id, this message translates to:
  /// **'File ini tidak bisa dipakai sebagai backup. Pilih backup lain.'**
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
  /// **'Tambahkan aset Anda, lalu catat pembelian pertamanya untuk melihat ringkasan.'**
  String get emptyAssetsDashboardMessage;

  /// Pesan kartu belum ada target di dashboard
  ///
  /// In id, this message translates to:
  /// **'Buat target alokasi dulu, supaya progres portofolio Anda bisa dihitung.'**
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
  /// **'Jumlah aset'**
  String get dashboardAssetCountLabel;

  /// Label metrik untung/rugi di kartu ringkasan dashboard, meniru istilah aplikasi sekuritas
  ///
  /// In id, this message translates to:
  /// **'Untung/rugi'**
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
  /// **'Harga kini'**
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
  /// **'Target alokasi'**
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
  /// **'{count} kategori'**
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

  /// Judul tabel perubahan nilai portofolio per bulan/tahun di halaman histori
  ///
  /// In id, this message translates to:
  /// **'Perubahan nilai'**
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
  /// **'6M'**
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

  /// Label return di chart histori bila dihitung sejak snapshot pertama
  ///
  /// In id, this message translates to:
  /// **'Sejak awal'**
  String get historyReturnSinceStart;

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
  /// **'Data belum bisa dimuat.'**
  String get appErrorDefaultTitle;

  /// Pesan default tampilan error generik
  ///
  /// In id, this message translates to:
  /// **'Ada masalah saat membuka data Anda. Coba lagi.'**
  String get appErrorDefaultMessage;

  /// Label tombol coba lagi pada tampilan error generik
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get appErrorRetryButtonLabel;

  /// Judul kartu/section harga pasar Yahoo Finance
  ///
  /// In id, this message translates to:
  /// **'Harga pasar'**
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

  /// Label aksesibilitas garis progres saat harga pasar holding sedang diambil dari Yahoo
  ///
  /// In id, this message translates to:
  /// **'Memperbarui harga pasar…'**
  String get marketUpdatingPrices;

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
  /// **'Grafik belum tersedia.'**
  String get marketChartEmpty;

  /// Judul section statistik perdagangan Yahoo Finance
  ///
  /// In id, this message translates to:
  /// **'Data perdagangan'**
  String get marketStatsTitle;

  /// Label statistik penutupan hari sebelumnya
  ///
  /// In id, this message translates to:
  /// **'Penutupan sebelumnya'**
  String get statPrevClose;

  /// Label statistik harga tertinggi hari ini
  ///
  /// In id, this message translates to:
  /// **'Tertinggi hari ini'**
  String get statDayHigh;

  /// Label statistik harga terendah hari ini
  ///
  /// In id, this message translates to:
  /// **'Terendah hari ini'**
  String get statDayLow;

  /// Label statistik volume perdagangan
  ///
  /// In id, this message translates to:
  /// **'Volume'**
  String get statVolume;

  /// Label statistik harga tertinggi 52 minggu
  ///
  /// In id, this message translates to:
  /// **'Tertinggi 52 minggu'**
  String get statFiftyTwoWeekHigh;

  /// Label statistik harga terendah 52 minggu
  ///
  /// In id, this message translates to:
  /// **'Terendah 52 minggu'**
  String get statFiftyTwoWeekLow;

  /// Tombol menuju halaman edit aset
  ///
  /// In id, this message translates to:
  /// **'Edit aset'**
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
  /// **'1M'**
  String get chartRange1M;

  /// Label tab rentang chart 3 bulan
  ///
  /// In id, this message translates to:
  /// **'3M'**
  String get chartRange3M;

  /// Label tab rentang chart sejak awal tahun
  ///
  /// In id, this message translates to:
  /// **'YTD'**
  String get chartRangeYTD;

  /// Label tab rentang chart 1 tahun
  ///
  /// In id, this message translates to:
  /// **'1Y'**
  String get chartRange1Y;

  /// Label tab rentang chart 3 tahun
  ///
  /// In id, this message translates to:
  /// **'3Y'**
  String get chartRange3Y;

  /// Label tab rentang chart 5 tahun
  ///
  /// In id, this message translates to:
  /// **'5Y'**
  String get chartRange5Y;

  /// Label periode perubahan harga rentang 1 hari
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get chartPeriodToday;

  /// Label periode perubahan harga rentang 1 minggu
  ///
  /// In id, this message translates to:
  /// **'1 minggu terakhir'**
  String get chartPeriodPastWeek;

  /// Label periode perubahan harga rentang 1 bulan
  ///
  /// In id, this message translates to:
  /// **'1 bulan terakhir'**
  String get chartPeriodPastMonth;

  /// Label periode perubahan harga rentang 3 bulan
  ///
  /// In id, this message translates to:
  /// **'3 bulan terakhir'**
  String get chartPeriodPastThreeMonths;

  /// Label periode perubahan harga sejak awal tahun
  ///
  /// In id, this message translates to:
  /// **'Sejak awal tahun'**
  String get chartPeriodYearToDate;

  /// Label periode perubahan harga rentang 1 tahun
  ///
  /// In id, this message translates to:
  /// **'1 tahun terakhir'**
  String get chartPeriodPastYear;

  /// Label periode perubahan harga rentang 3 tahun
  ///
  /// In id, this message translates to:
  /// **'3 tahun terakhir'**
  String get chartPeriodPastThreeYears;

  /// Label periode perubahan harga rentang 5 tahun
  ///
  /// In id, this message translates to:
  /// **'5 tahun terakhir'**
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

  /// Helper saat kurs konversi sedang dimuat
  ///
  /// In id, this message translates to:
  /// **'Mengambil kurs…'**
  String get fxRateLoadingMessage;

  /// Kurs yang dipakai pada satu baris histori aset
  ///
  /// In id, this message translates to:
  /// **'1 {currency} = {rate}'**
  String fxRateHistoryLabel(String currency, String rate);

  /// Pemisahan master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Aset ini sudah punya transaksi. Hapus semua transaksinya dulu, lalu hapus asetnya.'**
  String get assetHasHoldingMessage;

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
  /// **'Tambahkan aset (mis. saham, kripto, kas) ke daftar ini. Pembelian dan penjualannya dicatat sebagai transaksi.'**
  String get emptyMasterAssetsMessage;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Portofolio masih kosong'**
  String get emptyPortfolioTitle;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Tambahkan aset di daftar aset, lalu catat pembelian pertama Anda.'**
  String get emptyPortfolioMessage;

  /// Pemisahan halaman master aset & portofolio
  ///
  /// In id, this message translates to:
  /// **'Buka daftar aset'**
  String get openAssetListLabel;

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
  /// **'Nilai aset belum diisi.'**
  String get valueRequiredMessage;

  /// Validasi nilai aset tidak valid
  ///
  /// In id, this message translates to:
  /// **'Isi nilai aset dengan angka saja, tanpa huruf.'**
  String get valueInvalidMessage;

  /// Validasi nilai aset negatif
  ///
  /// In id, this message translates to:
  /// **'Nilai aset tidak boleh kurang dari nol.'**
  String get valueNegativeMessage;

  /// Validasi aset belum dipilih
  ///
  /// In id, this message translates to:
  /// **'Anda belum memilih aset.'**
  String get assetRequiredMessage;

  /// Validasi tanggal belum dipilih
  ///
  /// In id, this message translates to:
  /// **'Anda belum memilih tanggal.'**
  String get dateRequiredMessage;

  /// Validasi panjang catatan
  ///
  /// In id, this message translates to:
  /// **'Catatan maksimal {max} karakter.'**
  String noteTooLongMessage(int max);

  /// Judul form transaksi baru; juga label tombol tambah transaksi
  ///
  /// In id, this message translates to:
  /// **'Tambah transaksi'**
  String get txAddTitle;

  /// Judul form ubah transaksi
  ///
  /// In id, this message translates to:
  /// **'Ubah transaksi'**
  String get txEditTitle;

  /// Jenis transaksi: beli
  ///
  /// In id, this message translates to:
  /// **'Beli'**
  String get txTypeBuy;

  /// Jenis transaksi: jual
  ///
  /// In id, this message translates to:
  /// **'Jual'**
  String get txTypeSell;

  /// Jenis transaksi: dividen, bunga, atau kupon
  ///
  /// In id, this message translates to:
  /// **'Dividen'**
  String get txTypeDividend;

  /// Jenis transaksi kas: setor
  ///
  /// In id, this message translates to:
  /// **'Setor'**
  String get txTypeDeposit;

  /// Jenis transaksi kas: tarik
  ///
  /// In id, this message translates to:
  /// **'Tarik'**
  String get txTypeWithdraw;

  /// Pilihan di daftar aset form transaksi untuk membuat aset baru
  ///
  /// In id, this message translates to:
  /// **'Buat aset baru'**
  String get txAssetNew;

  /// Label field jumlah transaksi
  ///
  /// In id, this message translates to:
  /// **'Jumlah'**
  String get txQuantityLabel;

  /// Label field jumlah pada transaksi kas
  ///
  /// In id, this message translates to:
  /// **'Jumlah uang'**
  String get txCashAmountLabel;

  /// Satuan lot di ujung field jumlah saham IDX
  ///
  /// In id, this message translates to:
  /// **'lot'**
  String get txLotSuffix;

  /// Teks bantu jumlah yang dipegang di form jual
  ///
  /// In id, this message translates to:
  /// **'Anda punya {amount}'**
  String txHeldHelper(String amount);

  /// Pintasan mengisi seluruh jumlah yang dipegang
  ///
  /// In id, this message translates to:
  /// **'Jual semua'**
  String get txSellAll;

  /// Pintasan mengisi seluruh saldo kas
  ///
  /// In id, this message translates to:
  /// **'Tarik semua'**
  String get txWithdrawAll;

  /// Label field harga per unit
  ///
  /// In id, this message translates to:
  /// **'Harga per unit'**
  String get txPriceLabel;

  /// Label field harga per lembar saham
  ///
  /// In id, this message translates to:
  /// **'Harga per lembar'**
  String get txPricePerShareLabel;

  /// Label field jumlah dividen kotor
  ///
  /// In id, this message translates to:
  /// **'Jumlah dividen'**
  String get txDividendAmountLabel;

  /// Label field kurs
  ///
  /// In id, this message translates to:
  /// **'Kurs ke rupiah'**
  String get txFxLabel;

  /// Teks bantu field kurs
  ///
  /// In id, this message translates to:
  /// **'1 {currency} sama dengan berapa rupiah'**
  String txFxHelper(String currency);

  /// Label field biaya transaksi
  ///
  /// In id, this message translates to:
  /// **'Biaya (opsional)'**
  String get txFeeLabel;

  /// Label field pajak dividen
  ///
  /// In id, this message translates to:
  /// **'Pajak (opsional)'**
  String get txTaxLabel;

  /// Label field tanggal dan jam
  ///
  /// In id, this message translates to:
  /// **'Tanggal dan jam'**
  String get txDateLabel;

  /// Label field catatan transaksi
  ///
  /// In id, this message translates to:
  /// **'Catatan (opsional)'**
  String get txNoteLabel;

  /// Tombol simpan form transaksi
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get txSaveButton;

  /// Ringkasan total beli
  ///
  /// In id, this message translates to:
  /// **'Total dibayar'**
  String get txTotalPaidLabel;

  /// Ringkasan total jual
  ///
  /// In id, this message translates to:
  /// **'Total diterima'**
  String get txTotalReceivedLabel;

  /// Ringkasan dividen setelah pajak
  ///
  /// In id, this message translates to:
  /// **'Dividen bersih'**
  String get txNetDividendLabel;

  /// Ringkasan untung dari penjualan
  ///
  /// In id, this message translates to:
  /// **'Perkiraan untung terealisasi'**
  String get txEstimatedRealizedLabel;

  /// Padanan rupiah dari total bermata uang asing
  ///
  /// In id, this message translates to:
  /// **'Sekitar {amount}'**
  String txApproxIdr(String amount);

  /// Judul dialog hapus transaksi
  ///
  /// In id, this message translates to:
  /// **'Hapus transaksi?'**
  String get txDeleteTitle;

  /// Isi dialog hapus transaksi
  ///
  /// In id, this message translates to:
  /// **'Transaksi ini akan dihapus dan posisi aset dihitung ulang.'**
  String get txDeleteMessage;

  /// Snackbar setelah transaksi dihapus
  ///
  /// In id, this message translates to:
  /// **'Transaksi dihapus'**
  String get txDeleted;

  /// Aksi snackbar untuk membatalkan hapus
  ///
  /// In id, this message translates to:
  /// **'Urungkan'**
  String get txUndo;

  /// Error jual melebihi jumlah dipegang
  ///
  /// In id, this message translates to:
  /// **'Jumlah yang dijual melebihi yang Anda punya pada tanggal itu (tersedia {available}).'**
  String txErrorOversold(String available);

  /// Error tarik kas melebihi saldo
  ///
  /// In id, this message translates to:
  /// **'Saldo kas Anda pada tanggal itu tidak cukup (tersedia {available}).'**
  String txErrorOversoldCash(String available);

  /// Error ubah transaksi yang membuat transaksi lain jual berlebih
  ///
  /// In id, this message translates to:
  /// **'Perubahan ini membuat penjualan lain melebihi jumlah yang Anda punya. Periksa tanggal dan jumlahnya.'**
  String get txErrorOversoldOther;

  /// Error hapus transaksi yang membuat jual berlebih
  ///
  /// In id, this message translates to:
  /// **'Transaksi ini belum bisa dihapus, karena penjualan sesudahnya akan melebihi jumlah yang Anda punya. Ubah atau hapus penjualan itu dulu.'**
  String get txErrorDeleteOversold;

  /// Error input transaksi tidak sah dari repository
  ///
  /// In id, this message translates to:
  /// **'Transaksi belum bisa disimpan. Periksa lagi isian Anda.'**
  String get txErrorInvalid;

  /// Error umum simpan transaksi
  ///
  /// In id, this message translates to:
  /// **'Transaksi belum bisa disimpan. Coba lagi.'**
  String get txErrorGeneric;

  /// Validasi jumlah kosong
  ///
  /// In id, this message translates to:
  /// **'Isi jumlahnya dulu.'**
  String get txQuantityRequired;

  /// Validasi jumlah tidak sah
  ///
  /// In id, this message translates to:
  /// **'Jumlah harus berupa angka lebih dari nol.'**
  String get txQuantityInvalid;

  /// Validasi harga kosong
  ///
  /// In id, this message translates to:
  /// **'Isi harganya dulu.'**
  String get txPriceRequired;

  /// Validasi harga tidak sah
  ///
  /// In id, this message translates to:
  /// **'Harga harus berupa angka, tidak boleh negatif.'**
  String get txPriceInvalid;

  /// Validasi kurs tidak sah
  ///
  /// In id, this message translates to:
  /// **'Kurs harus berupa angka lebih dari nol.'**
  String get txFxInvalid;

  /// Validasi biaya atau pajak tidak sah
  ///
  /// In id, this message translates to:
  /// **'Isi dengan angka, tidak boleh negatif.'**
  String get txFeeInvalid;

  /// Validasi jumlah dividen kosong
  ///
  /// In id, this message translates to:
  /// **'Isi jumlah dividennya dulu.'**
  String get txAmountRequired;

  /// Validasi jumlah dividen tidak sah
  ///
  /// In id, this message translates to:
  /// **'Jumlah dividen harus berupa angka lebih dari nol.'**
  String get txAmountInvalid;

  /// Validasi tanggal transaksi
  ///
  /// In id, this message translates to:
  /// **'Tanggal dan jam tidak boleh di masa depan.'**
  String get txDateFuture;

  /// Judul bagian daftar transaksi di detail aset
  ///
  /// In id, this message translates to:
  /// **'Transaksi'**
  String get txSectionTitle;

  /// Daftar transaksi kosong
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi untuk aset ini.'**
  String get txEmptyMessage;

  /// Keterangan pajak di baris dividen
  ///
  /// In id, this message translates to:
  /// **'Pajak {amount}'**
  String txTaxInline(String amount);

  /// Metrik untung dari penjualan
  ///
  /// In id, this message translates to:
  /// **'Untung terealisasi'**
  String get realizedPnlLabel;

  /// Metrik total dividen
  ///
  /// In id, this message translates to:
  /// **'Dividen diterima'**
  String get dividendsReceivedLabel;

  /// Judul dan tombol perbarui harga manual
  ///
  /// In id, this message translates to:
  /// **'Perbarui harga'**
  String get manualPriceTitle;

  /// Label field harga manual
  ///
  /// In id, this message translates to:
  /// **'Harga per unit sekarang'**
  String get manualPriceLabel;

  /// Label harga manual terakhir
  ///
  /// In id, this message translates to:
  /// **'Harga terakhir'**
  String get manualPriceLatestLabel;

  /// Tanggal pencatatan harga manual
  ///
  /// In id, this message translates to:
  /// **'Dicatat {date}'**
  String manualPriceLatestAt(String date);

  /// Penjelasan saat harga manual kosong
  ///
  /// In id, this message translates to:
  /// **'Anda belum mencatat harga. Nilai aset dihitung dari harga transaksi terakhir.'**
  String get manualPriceNone;

  /// Judul bagian aset yang sudah terjual habis
  ///
  /// In id, this message translates to:
  /// **'Sudah dijual'**
  String get soldAssetsLabel;

  /// Ringkasan aset terjual habis
  ///
  /// In id, this message translates to:
  /// **'Untung terealisasi {amount}'**
  String soldAssetSummary(String amount);

  /// Pesan portofolio kosong dengan ajakan catat transaksi
  ///
  /// In id, this message translates to:
  /// **'Catat pembelian pertama Anda, lalu portofolio akan terisi.'**
  String get emptyPortfolioTransactionMessage;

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

  /// Snackbar setelah aset baru dibuat dari daftar aset
  ///
  /// In id, this message translates to:
  /// **'{assetName} ditambahkan'**
  String assetCreatedMessage(String assetName);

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
  /// **'Kartu belum bisa disimpan ke galeri. Coba lagi.'**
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
  /// **'Gambar belum bisa dibagikan. Coba lagi.'**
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
  /// **'Performa portofolio'**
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
  /// **'Alokasi per kategori'**
  String get shareAllocCategoryTitle;

  /// Judul kartu share alokasi per aset
  ///
  /// In id, this message translates to:
  /// **'Alokasi per aset'**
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

  /// Judul nilai total di Beranda
  ///
  /// In id, this message translates to:
  /// **'Nilai Portofolio'**
  String get homeValueTitle;

  /// Tooltip tombol mata saat saldo terlihat
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan saldo'**
  String get hideBalanceTooltip;

  /// Tooltip tombol mata saat saldo disembunyikan
  ///
  /// In id, this message translates to:
  /// **'Tampilkan saldo'**
  String get showBalanceTooltip;

  /// Keterangan perubahan nilai dalam 24 jam di bawah nilai total
  ///
  /// In id, this message translates to:
  /// **'24 jam'**
  String get dayChangeLabel;

  /// Rentang grafik nilai portofolio: 24 jam
  ///
  /// In id, this message translates to:
  /// **'24H'**
  String get portfolioRange24H;

  /// Rentang grafik nilai portofolio: 7 hari
  ///
  /// In id, this message translates to:
  /// **'7D'**
  String get portfolioRange7D;

  /// Rentang grafik nilai portofolio: 30 hari
  ///
  /// In id, this message translates to:
  /// **'30D'**
  String get portfolioRange30D;

  /// Rentang grafik nilai portofolio: 90 hari
  ///
  /// In id, this message translates to:
  /// **'90D'**
  String get portfolioRange90D;

  /// Rentang grafik nilai portofolio: 1 tahun
  ///
  /// In id, this message translates to:
  /// **'1Y'**
  String get portfolioRange1Y;

  /// Rentang grafik nilai portofolio: semua
  ///
  /// In id, this message translates to:
  /// **'ALL'**
  String get portfolioRangeAll;

  /// Keterangan kecil di bawah grafik bila sebagian harga memakai perkiraan
  ///
  /// In id, this message translates to:
  /// **'Data belum lengkap'**
  String get chartIncompleteCaption;

  /// Label aksesibilitas grafik nilai portofolio
  ///
  /// In id, this message translates to:
  /// **'Grafik nilai portofolio'**
  String get portfolioChartSemanticLabel;

  /// Baris di Beranda yang membuka halaman return
  ///
  /// In id, this message translates to:
  /// **'Return bulanan & tahunan'**
  String get returnsRowTitle;

  /// Judul halaman return bulanan dan tahunan
  ///
  /// In id, this message translates to:
  /// **'Return'**
  String get returnsPageTitle;

  /// Judul kolom periode di tabel return
  ///
  /// In id, this message translates to:
  /// **'Periode'**
  String get returnsPeriodHeader;

  /// Pesan kosong halaman return
  ///
  /// In id, this message translates to:
  /// **'Return muncul setelah Anda mencatat transaksi pertama.'**
  String get returnsEmptyMessage;

  /// Judul kartu total untung/rugi
  ///
  /// In id, this message translates to:
  /// **'Total untung/rugi'**
  String get totalPnlTitle;

  /// Modal beli di kartu total untung/rugi
  ///
  /// In id, this message translates to:
  /// **'Modal {amount}'**
  String totalPnlCapital(String amount);

  /// Baris untung/rugi yang belum terealisasi
  ///
  /// In id, this message translates to:
  /// **'Belum terealisasi'**
  String get pnlUnrealizedLabel;

  /// Baris untung/rugi yang sudah terealisasi
  ///
  /// In id, this message translates to:
  /// **'Terealisasi'**
  String get pnlRealizedLabel;

  /// Baris dividen
  ///
  /// In id, this message translates to:
  /// **'Dividen'**
  String get pnlDividendsLabel;

  /// Tooltip membuka rincian untung/rugi
  ///
  /// In id, this message translates to:
  /// **'Lihat rincian'**
  String get totalPnlExpandTooltip;

  /// Tooltip menutup rincian untung/rugi
  ///
  /// In id, this message translates to:
  /// **'Tutup rincian'**
  String get totalPnlCollapseTooltip;

  /// Judul kolom aset di tabel Beranda
  ///
  /// In id, this message translates to:
  /// **'Aset'**
  String get dashboardAssetsHeader;

  /// Tombol di Beranda yang masih kosong
  ///
  /// In id, this message translates to:
  /// **'Tambah transaksi'**
  String get dashboardAddTransactionLabel;

  /// Pesan Beranda saat belum ada transaksi
  ///
  /// In id, this message translates to:
  /// **'Catat pembelian pertama Anda, lalu nilai portofolio muncul di sini.'**
  String get emptyPortfolioHomeMessage;

  /// Harga rata-rata beli di baris aset
  ///
  /// In id, this message translates to:
  /// **'Rata-rata {price}'**
  String assetRowAvgPrice(String price);

  /// Judul kartu perbandingan di Beranda
  ///
  /// In id, this message translates to:
  /// **'Dibanding pasar · sejak awal'**
  String get comparisonCardTitle;

  /// Baris portofolio sendiri di perbandingan
  ///
  /// In id, this message translates to:
  /// **'Portofolio saya'**
  String get comparisonPortfolioLabel;

  /// Nama pembanding IHSG
  ///
  /// In id, this message translates to:
  /// **'IHSG'**
  String get comparisonIhsgLabel;

  /// Nama pembanding S&P 500
  ///
  /// In id, this message translates to:
  /// **'S&P 500'**
  String get comparisonSp500Label;

  /// Nama pembanding Bitcoin
  ///
  /// In id, this message translates to:
  /// **'Bitcoin'**
  String get comparisonBitcoinLabel;

  /// Judul halaman perbandingan
  ///
  /// In id, this message translates to:
  /// **'Perbandingan'**
  String get comparisonPageTitle;

  /// Label aksesibilitas grafik perbandingan
  ///
  /// In id, this message translates to:
  /// **'Grafik return dalam persen: portofolio dibanding pasar'**
  String get comparisonChartSemanticLabel;

  /// Ringkasan return untuk pembaca layar; {range} nama rentang, {summary} daftar nama dan persen
  ///
  /// In id, this message translates to:
  /// **'Return {range}: {summary}'**
  String comparisonSummarySemantic(String range, String summary);

  /// Nilai pembanding yang datanya belum ada
  ///
  /// In id, this message translates to:
  /// **'Belum ada data'**
  String get comparisonNoData;

  /// Pesan kosong halaman perbandingan
  ///
  /// In id, this message translates to:
  /// **'Perbandingan muncul setelah Anda mencatat pembelian pertama.'**
  String get comparisonEmptyMessage;

  /// Pesan di grafik perbandingan bila titik kurang
  ///
  /// In id, this message translates to:
  /// **'Datanya belum cukup untuk digambar.'**
  String get comparisonChartEmpty;

  /// Catatan di halaman perbandingan
  ///
  /// In id, this message translates to:
  /// **'Dividen tidak ikut dihitung pada pembanding, karena IHSG dan S&P 500 adalah indeks harga.'**
  String get comparisonDividendNote;

  /// Catatan bila data pembanding mulai setelah pembelian pertama
  ///
  /// In id, this message translates to:
  /// **'Sebagian data pembanding baru ada setelah pembelian pertama Anda, jadi angkanya perkiraan.'**
  String get comparisonIncompleteNote;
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
