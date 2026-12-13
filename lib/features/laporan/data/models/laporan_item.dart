class LaporanCategoryInfo {
  const LaporanCategoryInfo({
    required this.code,
    required this.label,
    required this.description,
    required this.total,
    this.answeredCount = 0,
  });

  final String code;
  final String label;
  final String description;
  final int total;
  final int answeredCount;

  factory LaporanCategoryInfo.fromJson(Map<String, dynamic> json) {
    return LaporanCategoryInfo(
      code: (json['code'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      total: json['total'] is int
          ? json['total'] as int
          : int.tryParse((json['total'] ?? '0').toString()) ?? 0,
      answeredCount: json['answered_count'] is int
          ? json['answered_count'] as int
          : int.tryParse((json['answered_count'] ?? '0').toString()) ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'label': label,
      'description': description,
      'total': total,
      'answered_count': answeredCount,
    };
  }
}

class LaporanSummary {
  const LaporanSummary({
    this.total = 0,
    this.pending = 0,
    this.diproses = 0,
    this.selesai = 0,
  });

  final int total;
  final int pending;
  final int diproses;
  final int selesai;

  factory LaporanSummary.fromJson(Map<String, dynamic> json) {
    int parseCount(dynamic val) =>
        val is int ? val : int.tryParse((val ?? '0').toString()) ?? 0;

    return LaporanSummary(
      total: parseCount(json['total']),
      pending: parseCount(json['pending']),
      diproses: parseCount(json['diproses']),
      selesai: parseCount(json['selesai']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'pending': pending,
      'diproses': diproses,
      'selesai': selesai,
    };
  }
}

class LaporanItem {
  const LaporanItem({
    required this.id,
    required this.judul,
    required this.isi,
    required this.status,
    required this.statusLabel,
    this.kategoriKeluhan,
    this.kategoriLabel,
    this.tanggapanAdmin,
    this.buktiFotoUrl,
    this.canEdit = false,
    this.pelapor = 'Anonim',
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String judul;
  final String isi;
  final String status;
  final String statusLabel;
  final String? kategoriKeluhan;
  final String? kategoriLabel;
  final String? tanggapanAdmin;
  final String? buktiFotoUrl;
  final bool canEdit;
  final String pelapor;
  final String? createdAt;
  final String? updatedAt;

  factory LaporanItem.fromJson(Map<String, dynamic> json) {
    return LaporanItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse((json['id'] ?? '0').toString()) ?? 0,
      judul: (json['judul'] ?? '').toString(),
      isi: (json['isi'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      statusLabel: (json['status_label'] ?? 'Menunggu').toString(),
      kategoriKeluhan: json['kategori_keluhan']?.toString(),
      kategoriLabel: json['kategori_label']?.toString(),
      tanggapanAdmin: json['tanggapan_admin']?.toString(),
      buktiFotoUrl: json['bukti_foto_url']?.toString(),
      canEdit: json['can_edit'] == true || json['can_edit'] == 1,
      pelapor: (json['pelapor'] ?? 'Anonim').toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'judul': judul,
      'isi': isi,
      'status': status,
      'status_label': statusLabel,
      'kategori_keluhan': kategoriKeluhan,
      'kategori_label': kategoriLabel,
      'tanggapan_admin': tanggapanAdmin,
      'bukti_foto_url': buktiFotoUrl,
      'can_edit': canEdit,
      'pelapor': pelapor,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory LaporanItem.fromDbMap(Map<String, dynamic> map) {
    return LaporanItem.fromJson(map);
  }

  Map<String, dynamic> toDbMap(int sortOrder) {
    return {
      'id': id,
      'judul': judul,
      'isi': isi,
      'status': status,
      'status_label': statusLabel,
      'kategori_keluhan': kategoriKeluhan,
      'kategori_label': kategoriLabel,
      'tanggapan_admin': tanggapanAdmin,
      'bukti_foto_url': buktiFotoUrl,
      'can_edit': canEdit ? 1 : 0,
      'pelapor': pelapor,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sort_order': sortOrder,
    };
  }
}
