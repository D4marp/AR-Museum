// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get home => 'Beranda';

  @override
  String get explore => 'Jelajah';

  @override
  String get scan => 'Pindai';

  @override
  String get saved => 'Tersimpan';

  @override
  String get profile => 'Profil';

  @override
  String get settings => 'Pengaturan & bantuan';

  @override
  String get demo => 'SIMULASI · BUKAN KATALOG RESMI';

  @override
  String get offline => 'Mode offline · menampilkan katalog tersimpan';

  @override
  String get retry => 'Coba lagi';

  @override
  String get loadError =>
      'Katalog belum tersedia. Periksa koneksi dan konfigurasi layanan, lalu coba lagi.';

  @override
  String get welcome => 'Ruang untuk rasa ingin tahu';

  @override
  String get curatorChoice => 'Pilihan kurator';

  @override
  String get seeAll => 'Lihat semua';

  @override
  String get scanCollection => 'Pindai koleksi';

  @override
  String get howTo => 'Cara menjelajah';

  @override
  String get stepScan => 'Temukan kodenya';

  @override
  String get stepScanBody => 'Pindai QR atau barcode di dekat koleksi.';

  @override
  String get stepExplore => 'Amati lebih dekat';

  @override
  String get stepExploreBody =>
      'Kenali bentuk dan cerita koleksi melalui detail, AR, dan 3D saat aset tersedia.';

  @override
  String get stepListen => 'Dengarkan ceritanya';

  @override
  String get stepListenBody =>
      'Nikmati narasi dan baca transkrip dengan ritmemu sendiri.';

  @override
  String get searchHint => 'Cari nama, kategori, atau asal';

  @override
  String get all => 'Semua';

  @override
  String get noResults =>
      'Belum ada koleksi yang cocok. Coba kata kunci atau kategori lain.';

  @override
  String get collection => 'Koleksi';

  @override
  String get story => 'Cerita & asal-usul';

  @override
  String get sources => 'Sumber & atribusi';

  @override
  String get transcript => 'Baca transkrip';

  @override
  String get exploreAr => 'Jelajahi AR';

  @override
  String get view3d => 'Lihat 3D';

  @override
  String get playAudio => 'Putar audio';

  @override
  String get assetsPending =>
      'Model 3D, AR, dan narasi belum tersedia pada fondasi ini. Aset resmi dan integrasi perangkat akan dikerjakan pada tahap berikutnya.';

  @override
  String get save => 'Simpan favorit';

  @override
  String get unsave => 'Hapus favorit';

  @override
  String get favorites => 'Favorit';

  @override
  String get history => 'Riwayat';

  @override
  String get emptyFavorites => 'Ruang untuk koleksi pilihanmu';

  @override
  String get emptyFavoritesBody =>
      'Ketuk ikon simpan pada detail koleksi. Favorit tersimpan di perangkat tanpa akun.';

  @override
  String get emptyHistory => 'Perjalananmu dimulai di sini';

  @override
  String get emptyHistoryBody =>
      'Koleksi yang berhasil kamu pindai akan muncul di sini.';

  @override
  String get localOnly => 'Tersimpan di perangkat ini';

  @override
  String get remove => 'Hapus';

  @override
  String get guest => 'Pengunjung tamu';

  @override
  String get guestBody =>
      'Jelajahi koleksi dan simpan favorit tanpa akun. Fitur akun dan sinkronisasi akan tersedia pada tahap implementasi berikutnya.';

  @override
  String get about => 'Tentang aplikasi';

  @override
  String get privacy => 'Privasi';

  @override
  String get privacyBody =>
      'Pemindaian kamera diproses di perangkat. Fondasi ini menyimpan favorit, riwayat, dan katalog secara lokal; tidak membuat akun atau mengirim data pribadi. Media resmi belum disertakan.';

  @override
  String get clearCache => 'Hapus cache katalog';

  @override
  String get cacheCleared =>
      'Cache katalog dihapus. Favorit dan riwayat tetap tersimpan.';

  @override
  String get scanTitle => 'Temukan cerita di balik koleksi';

  @override
  String get scanHint => 'Arahkan kamera ke QR atau barcode koleksi';

  @override
  String get manual => 'Masukkan kode manual';

  @override
  String get codeHint => 'MUSEUM-001';

  @override
  String get openCollection => 'Buka koleksi';

  @override
  String get invalidCode => 'Gunakan kode berformat MUSEUM-001.';

  @override
  String get unknownCode =>
      'Koleksi tidak ditemukan. Periksa kode atau pindai ulang.';

  @override
  String get scanError =>
      'Koleksi belum tersedia. Sambungkan internet lalu coba lagi.';

  @override
  String get cameraError =>
      'Kamera tidak tersedia atau izin ditolak. Kamu tetap dapat memasukkan kode secara manual.';

  @override
  String get flash => 'Nyalakan atau matikan flash';

  @override
  String get rescan => 'Pindai ulang';

  @override
  String get skip => 'Lewati';

  @override
  String get next => 'Lanjut';

  @override
  String get start => 'Mulai menjelajah';

  @override
  String get onboardingTitle => 'Dekat dengan cerita leluhur';

  @override
  String get onboardingBody =>
      'Temukan jejak budaya lewat koleksi yang bisa kamu jelajahi tanpa membuat akun.';

  @override
  String get onboardingTitleTwo => 'Satu kode, banyak cerita';

  @override
  String get onboardingBodyTwo =>
      'Pindai koleksi, amati detailnya, lalu nikmati model dan narasi saat tersedia. Perhatikan lingkungan sekitar saat menggunakan AR.';

  @override
  String get unavailable => 'Koleksi tidak tersedia';

  @override
  String get saveError => 'Data belum berhasil disimpan. Coba lagi.';

  @override
  String get artPlaceholder =>
      'Ilustrasi pengganti; foto koleksi belum tersedia';

  @override
  String get heroEyebrow => 'EXPLORE BANJAR HERITAGE';

  @override
  String get conceptArt => 'Concept illustration';

  @override
  String get mediaSoon => 'AR, 3D, and audio coming soon';

  @override
  String get licenses => 'Licenses';

  @override
  String get codeLabel => 'Collection code';
}
