import 'package:flutter/material.dart';

class ProfileInfoPage extends StatelessWidget {
  const ProfileInfoPage.privacy({super.key})
    : title = 'Kebijakan privasi',
      _sections = const [
        _Section(
          'Akun dan sesi masuk',
          'Ngangkot menggunakan nama dan email untuk mengenali akunmu di aplikasi dan situs web. '
              'Aplikasi menyimpan profil dan informasi sesi di perangkat. Situs web menggunakan cookie agar kamu tetap masuk.',
        ),
        _Section(
          'Lokasi dan pencarian rute',
          'Dengan izinmu, Ngangkot menggunakan lokasi perangkat untuk menentukan titik awal dan menampilkan angkot di sekitar. '
              'Kamu juga bisa mengetik alamat atau memilih titik di peta tanpa memberikan izin lokasi.',
        ),
        _Section(
          'Riwayat dan lokasi tersimpan',
          'Saat kamu masuk, Ngangkot menyimpan nama dan koordinat titik awal serta tujuan, waktu pencarian, dan hasil rute di akunmu. '
              'Pencarian tamu tidak masuk ke riwayat akun. '
              'Jika kamu menyimpan lokasi, Ngangkot mencatat nama pilihanmu, alamat, serta ID tempat atau koordinatnya.',
        ),
        _Section(
          'Layanan peta',
          'Aplikasi menggunakan Google Maps dan Google Places untuk menampilkan peta dan mencari alamat. '
              'Situs web menggunakan OpenStreetMap dan Nominatim. '
              'Layanan ini dapat menerima kata kunci atau koordinat lokasi. Ngangkot juga mengirim koordinat ke OSRM untuk menghitung rute jalan kaki.',
        ),
        _Section(
          'Laporan penumpang',
          'Admin dapat melihat nama pelapor, isi laporan, dan foto bukti untuk menindaklanjuti keluhan. '
              'Di Laporan Publik, orang lain dapat membaca judul, isi, kategori, status, dan tanggapan admin tanpa melihat nama akunmu. '
              'Hindari mencantumkan data pribadi dalam teks atau foto. Siapa pun yang memiliki tautan foto dapat membukanya.',
        ),
        _Section(
          'Pengemudi dan armada',
          'Untuk verifikasi di situs web, pengemudi memberikan nomor SIM dan alamat domisili serta dapat mengunggah foto KTP dan SIM. '
              'Saat pengemudi mengaktifkan perjalanan, Ngangkot mencatat lintasan, waktu, dan jarak tempuh serta menampilkan posisi dan nomor polisi angkot kepada penumpang.',
        ),
        _Section(
          'Penyimpanan di perangkat',
          'Aplikasi mengingat pilihan tema serta kategori dan pencarian terakhir di menu Edukasi. Beberapa materi dan laporan juga tersimpan di perangkat agar bisa dibaca saat koneksi terbatas. '
              'Jika memakai perangkat bersama, keluarlah dari akun setelah selesai.',
        ),
        _Section(
          'Mengelola data',
          'Kamu dapat mengatur izin lokasi di perangkat atau peramban dan menghapus alamat lewat menu Lokasi tersimpan. '
              'Selama laporan masih berstatus menunggu, kamu bisa mengubah atau menghapusnya. '
              'Untuk memperbarui profil atau menghapus akun, buka halaman Profil di situs web Ngangkot.',
        ),
      ];

  const ProfileInfoPage.visionMission({super.key})
    : title = 'Visi dan misi',
      _sections = const [
        _Section(
          'Visi',
          'Menjadikan angkot pilihan yang mudah, aman, dan nyaman untuk perjalanan sehari-hari warga dan pengunjung Bandung.',
        ),
        _Section.numbered('Misi', [
          'Membantu penumpang memilih trayek, menemukan titik naik dan turun, serta mengetahui kapan perlu berganti angkot.',
          'Menampilkan posisi angkot yang aktif, perkiraan waktu perjalanan, dan tarif agar penumpang bisa merencanakan perjalanan.',
          'Menyediakan panduan naik angkot dan tips keselamatan bagi penumpang yang baru pertama kali naik.',
          'Memberi penumpang ruang untuk menyampaikan keluhan dan memantau tindak lanjutnya agar layanan angkot di Bandung terus membaik.',
        ]),
      ];

  final String title;
  final List<_Section> _sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _sections,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.heading, this.body) : items = const [];
  const _Section.numbered(this.heading, this.items) : body = null;

  final String heading;
  final String? body;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyLarge?.copyWith(height: 1.55);
    final headingStyle = theme.textTheme.titleMedium?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(heading, style: headingStyle)),
          const SizedBox(height: 6),
          if (body != null) Text(body!, style: textStyle),
          for (final (index, item) in items.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${index + 1}.', style: headingStyle),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: textStyle)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
