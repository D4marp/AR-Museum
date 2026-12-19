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

  /// No description provided for @home.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get home;

  /// No description provided for @explore.
  ///
  /// In id, this message translates to:
  /// **'Jelajah'**
  String get explore;

  /// No description provided for @scan.
  ///
  /// In id, this message translates to:
  /// **'Pindai'**
  String get scan;

  /// No description provided for @saved.
  ///
  /// In id, this message translates to:
  /// **'Koleksi'**
  String get saved;

  /// No description provided for @profile.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan & bantuan'**
  String get settings;

  /// No description provided for @demo.
  ///
  /// In id, this message translates to:
  /// **'SIMULASI · BUKAN KATALOG RESMI'**
  String get demo;

  /// No description provided for @offline.
  ///
  /// In id, this message translates to:
  /// **'Mode offline · menampilkan katalog tersimpan'**
  String get offline;

  /// No description provided for @retry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get retry;

  /// No description provided for @loadError.
  ///
  /// In id, this message translates to:
  /// **'Katalog belum tersedia. Periksa koneksi dan konfigurasi layanan, lalu coba lagi.'**
  String get loadError;

  /// No description provided for @welcome.
  ///
  /// In id, this message translates to:
  /// **'Ruang untuk rasa ingin tahu'**
  String get welcome;

  /// No description provided for @curatorChoice.
  ///
  /// In id, this message translates to:
  /// **'Pilihan kurator'**
  String get curatorChoice;

  /// No description provided for @seeAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get seeAll;

  /// No description provided for @scanCollection.
  ///
  /// In id, this message translates to:
  /// **'Pindai koleksi'**
  String get scanCollection;

  /// No description provided for @howTo.
  ///
  /// In id, this message translates to:
  /// **'Cara menjelajah'**
  String get howTo;

  /// No description provided for @stepScan.
  ///
  /// In id, this message translates to:
  /// **'Temukan kodenya'**
  String get stepScan;

  /// No description provided for @stepScanBody.
  ///
  /// In id, this message translates to:
  /// **'Pindai QR atau barcode di dekat koleksi.'**
  String get stepScanBody;

  /// No description provided for @stepExplore.
  ///
  /// In id, this message translates to:
  /// **'Amati lebih dekat'**
  String get stepExplore;

  /// No description provided for @stepExploreBody.
  ///
  /// In id, this message translates to:
  /// **'Kenali bentuk dan cerita koleksi melalui detail, AR, dan 3D saat aset tersedia.'**
  String get stepExploreBody;

  /// No description provided for @stepListen.
  ///
  /// In id, this message translates to:
  /// **'Dengarkan ceritanya'**
  String get stepListen;

  /// No description provided for @stepListenBody.
  ///
  /// In id, this message translates to:
  /// **'Nikmati narasi dan baca transkrip dengan ritmemu sendiri.'**
  String get stepListenBody;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari nama, kategori, atau asal'**
  String get searchHint;

  /// No description provided for @all.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get all;

  /// No description provided for @noResults.
  ///
  /// In id, this message translates to:
  /// **'Belum ada koleksi yang cocok. Coba kata kunci atau kategori lain.'**
  String get noResults;

  /// No description provided for @collection.
  ///
  /// In id, this message translates to:
  /// **'Koleksi'**
  String get collection;

  /// No description provided for @story.
  ///
  /// In id, this message translates to:
  /// **'Cerita & asal-usul'**
  String get story;

  /// No description provided for @sources.
  ///
  /// In id, this message translates to:
  /// **'Sumber & atribusi'**
  String get sources;

  /// No description provided for @transcript.
  ///
  /// In id, this message translates to:
  /// **'Baca transkrip'**
  String get transcript;

  /// No description provided for @exploreAr.
  ///
  /// In id, this message translates to:
  /// **'Jelajahi AR'**
  String get exploreAr;

  /// No description provided for @view3d.
  ///
  /// In id, this message translates to:
  /// **'Lihat 3D'**
  String get view3d;

  /// No description provided for @playAudio.
  ///
  /// In id, this message translates to:
  /// **'Putar audio'**
  String get playAudio;

  /// No description provided for @assetsPending.
  ///
  /// In id, this message translates to:
  /// **'Model 3D, AR, dan narasi belum tersedia pada fondasi ini. Aset resmi dan integrasi perangkat akan dikerjakan pada tahap berikutnya.'**
  String get assetsPending;

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan koleksi'**
  String get save;

  /// No description provided for @unsave.
  ///
  /// In id, this message translates to:
  /// **'Hapus koleksi tersimpan'**
  String get unsave;

  /// No description provided for @favorites.
  ///
  /// In id, this message translates to:
  /// **'Koleksi tersimpan'**
  String get favorites;

  /// No description provided for @savedTab.
  ///
  /// In id, this message translates to:
  /// **'Disimpan'**
  String get savedTab;

  /// No description provided for @history.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get history;

  /// No description provided for @emptyFavorites.
  ///
  /// In id, this message translates to:
  /// **'Ruang untuk koleksi pilihanmu'**
  String get emptyFavorites;

  /// No description provided for @emptyFavoritesBody.
  ///
  /// In id, this message translates to:
  /// **'Ketuk ikon simpan pada detail koleksi. Koleksi tersimpan ada di perangkat ini, tanpa perlu akun.'**
  String get emptyFavoritesBody;

  /// No description provided for @emptyHistory.
  ///
  /// In id, this message translates to:
  /// **'Perjalananmu dimulai di sini'**
  String get emptyHistory;

  /// No description provided for @emptyHistoryBody.
  ///
  /// In id, this message translates to:
  /// **'Koleksi yang berhasil kamu pindai akan muncul di sini.'**
  String get emptyHistoryBody;

  /// No description provided for @localOnly.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan di perangkat ini'**
  String get localOnly;

  /// No description provided for @remove.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get remove;

  /// No description provided for @guest.
  ///
  /// In id, this message translates to:
  /// **'Pengunjung tamu'**
  String get guest;

  /// No description provided for @guestBody.
  ///
  /// In id, this message translates to:
  /// **'Jelajahi koleksi dan simpan koleksi tanpa akun. Masuk agar koleksi tersimpan dan riwayat ada di akunmu.'**
  String get guestBody;

  /// No description provided for @about.
  ///
  /// In id, this message translates to:
  /// **'Tentang aplikasi'**
  String get about;

  /// No description provided for @privacy.
  ///
  /// In id, this message translates to:
  /// **'Privasi'**
  String get privacy;

  /// No description provided for @privacyBody.
  ///
  /// In id, this message translates to:
  /// **'Pemindaian kamera diproses di perangkat. Tanpa akun, koleksi tersimpan, riwayat, dan katalog hanya ada di perangkat ini. Jika kamu masuk, koleksi tersimpan dan riwayat disimpan di akunmu (email dan nama tampilan). Media resmi belum disertakan.'**
  String get privacyBody;

  /// No description provided for @clearCache.
  ///
  /// In id, this message translates to:
  /// **'Hapus cache katalog'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In id, this message translates to:
  /// **'Cache katalog dihapus. Koleksi tersimpan dan riwayat tetap ada.'**
  String get cacheCleared;

  /// No description provided for @scanTitle.
  ///
  /// In id, this message translates to:
  /// **'Temukan cerita di balik koleksi'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In id, this message translates to:
  /// **'Arahkan kamera ke QR atau barcode koleksi'**
  String get scanHint;

  /// No description provided for @manual.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kode manual'**
  String get manual;

  /// No description provided for @codeHint.
  ///
  /// In id, this message translates to:
  /// **'MUSEUM-001'**
  String get codeHint;

  /// No description provided for @openCollection.
  ///
  /// In id, this message translates to:
  /// **'Buka koleksi'**
  String get openCollection;

  /// No description provided for @invalidCode.
  ///
  /// In id, this message translates to:
  /// **'Gunakan kode berformat MUSEUM-001.'**
  String get invalidCode;

  /// No description provided for @unknownCode.
  ///
  /// In id, this message translates to:
  /// **'Koleksi tidak ditemukan. Periksa kode atau pindai ulang.'**
  String get unknownCode;

  /// No description provided for @scanError.
  ///
  /// In id, this message translates to:
  /// **'Koleksi belum tersedia. Sambungkan internet lalu coba lagi.'**
  String get scanError;

  /// No description provided for @cameraError.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak tersedia atau izin ditolak. Kamu tetap dapat memasukkan kode secara manual.'**
  String get cameraError;

  /// No description provided for @flash.
  ///
  /// In id, this message translates to:
  /// **'Nyalakan atau matikan flash'**
  String get flash;

  /// No description provided for @rescan.
  ///
  /// In id, this message translates to:
  /// **'Pindai ulang'**
  String get rescan;

  /// No description provided for @skip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get next;

  /// No description provided for @start.
  ///
  /// In id, this message translates to:
  /// **'Mulai menjelajah'**
  String get start;

  /// No description provided for @onboardingTitle.
  ///
  /// In id, this message translates to:
  /// **'Dekat dengan cerita leluhur'**
  String get onboardingTitle;

  /// No description provided for @onboardingBody.
  ///
  /// In id, this message translates to:
  /// **'Temukan jejak budaya lewat koleksi yang bisa kamu jelajahi tanpa membuat akun.'**
  String get onboardingBody;

  /// No description provided for @onboardingTitleTwo.
  ///
  /// In id, this message translates to:
  /// **'Satu kode, banyak cerita'**
  String get onboardingTitleTwo;

  /// No description provided for @onboardingBodyTwo.
  ///
  /// In id, this message translates to:
  /// **'Pindai koleksi, amati detailnya, lalu nikmati model dan narasi saat tersedia. Perhatikan lingkungan sekitar saat menggunakan AR.'**
  String get onboardingBodyTwo;

  /// No description provided for @unavailable.
  ///
  /// In id, this message translates to:
  /// **'Koleksi tidak tersedia'**
  String get unavailable;

  /// No description provided for @saveError.
  ///
  /// In id, this message translates to:
  /// **'Data belum berhasil disimpan. Coba lagi.'**
  String get saveError;

  /// No description provided for @artPlaceholder.
  ///
  /// In id, this message translates to:
  /// **'Ilustrasi pengganti; foto koleksi belum tersedia'**
  String get artPlaceholder;

  /// No description provided for @heroEyebrow.
  ///
  /// In id, this message translates to:
  /// **'JELAJAH WARISAN BANJAR'**
  String get heroEyebrow;

  /// No description provided for @conceptArt.
  ///
  /// In id, this message translates to:
  /// **'Ilustrasi konsep'**
  String get conceptArt;

  /// No description provided for @mediaSoon.
  ///
  /// In id, this message translates to:
  /// **'AR, 3D, dan audio segera hadir'**
  String get mediaSoon;

  /// No description provided for @licenses.
  ///
  /// In id, this message translates to:
  /// **'Lisensi'**
  String get licenses;

  /// No description provided for @codeLabel.
  ///
  /// In id, this message translates to:
  /// **'Kode koleksi'**
  String get codeLabel;

  /// No description provided for @signIn.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In id, this message translates to:
  /// **'Daftar'**
  String get signUp;

  /// No description provided for @email.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get password;

  /// No description provided for @displayName.
  ///
  /// In id, this message translates to:
  /// **'Nama tampilan'**
  String get displayName;

  /// No description provided for @haveAccount.
  ///
  /// In id, this message translates to:
  /// **'Sudah punya akun? Masuk'**
  String get haveAccount;

  /// No description provided for @noAccount.
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun? Daftar'**
  String get noAccount;

  /// No description provided for @useDemo.
  ///
  /// In id, this message translates to:
  /// **'Isi akun demo'**
  String get useDemo;

  /// No description provided for @demoHint.
  ///
  /// In id, this message translates to:
  /// **'Akun demo: demo@museum-ar.test · kata sandi Demo-Museum-2026'**
  String get demoHint;

  /// No description provided for @signOut.
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get signOut;

  /// No description provided for @signedInAs.
  ///
  /// In id, this message translates to:
  /// **'Masuk sebagai'**
  String get signedInAs;

  /// No description provided for @accountSynced.
  ///
  /// In id, this message translates to:
  /// **'Koleksi tersimpan dan riwayat ada di akunmu dan ikut ke perangkat lain.'**
  String get accountSynced;

  /// No description provided for @syncedToAccount.
  ///
  /// In id, this message translates to:
  /// **'Tersinkron ke akunmu'**
  String get syncedToAccount;

  /// No description provided for @authBadCredentials.
  ///
  /// In id, this message translates to:
  /// **'Email atau kata sandi salah.'**
  String get authBadCredentials;

  /// No description provided for @authEmailTaken.
  ///
  /// In id, this message translates to:
  /// **'Email ini sudah terdaftar. Silakan masuk.'**
  String get authEmailTaken;

  /// No description provided for @authWeakPassword.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi terlalu lemah. Gunakan minimal 8 karakter.'**
  String get authWeakPassword;

  /// No description provided for @authNeedsConfirmation.
  ///
  /// In id, this message translates to:
  /// **'Akun dibuat. Buka email konfirmasi, lalu masuk.'**
  String get authNeedsConfirmation;

  /// No description provided for @authOffline.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada koneksi ke server. Coba lagi.'**
  String get authOffline;

  /// No description provided for @authUnknown.
  ///
  /// In id, this message translates to:
  /// **'Belum berhasil. Coba lagi sebentar lagi.'**
  String get authUnknown;

  /// No description provided for @forgotPassword.
  ///
  /// In id, this message translates to:
  /// **'Lupa kata sandi?'**
  String get forgotPassword;

  /// No description provided for @resetSent.
  ///
  /// In id, this message translates to:
  /// **'Jika email terdaftar, tautan untuk mengatur ulang kata sandi sudah dikirim. Cek kotak masuk dan folder spam.'**
  String get resetSent;

  /// No description provided for @resetNeedsEmail.
  ///
  /// In id, this message translates to:
  /// **'Isi email di atas dulu, lalu ketuk Lupa kata sandi.'**
  String get resetNeedsEmail;

  /// No description provided for @deleteAccount.
  ///
  /// In id, this message translates to:
  /// **'Hapus akun'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus akun ini?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In id, this message translates to:
  /// **'Akun, koleksi tersimpan, dan riwayat kunjungan di akun ini dihapus permanen dan tidak bisa dikembalikan. Data di perangkat sebagai tamu tidak ikut terhapus.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus permanen'**
  String get deleteAccountConfirm;

  /// No description provided for @cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancel;

  /// No description provided for @authDemoProtected.
  ///
  /// In id, this message translates to:
  /// **'Akun demo dipakai bersama dan tidak bisa dihapus.'**
  String get authDemoProtected;

  /// No description provided for @authUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Fitur akun belum tersedia pada versi ini.'**
  String get authUnavailable;

  /// No description provided for @fieldRequired.
  ///
  /// In id, this message translates to:
  /// **'Wajib diisi'**
  String get fieldRequired;

  /// No description provided for @fieldEmail.
  ///
  /// In id, this message translates to:
  /// **'Format email belum benar'**
  String get fieldEmail;

  /// No description provided for @fieldPassword.
  ///
  /// In id, this message translates to:
  /// **'Minimal 8 karakter'**
  String get fieldPassword;

  /// No description provided for @showPassword.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan kata sandi'**
  String get showPassword;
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
