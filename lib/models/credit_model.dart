class CreditModel {
  final int? id;
  final String namaAkun;
  final String tipe; // 'paylater' or 'kartu_kredit'
  final double totalLimit;
  final double limitTerpakai;
  final int jatuhTempoHari;
  final String? keterangan;
  final String? createdAt;

  CreditModel({
    this.id,
    required this.namaAkun,
    required this.tipe,
    required this.totalLimit,
    this.limitTerpakai = 0.0,
    this.jatuhTempoHari = 0,
    this.keterangan,
    this.createdAt,
  });

  double get sisaLimit => (totalLimit - limitTerpakai).clamp(0.0, double.infinity);

  double get usageRatio =>
      totalLimit > 0 ? (limitTerpakai / totalLimit).clamp(0.0, 1.0) : 0.0;

  bool get isKartuKredit => tipe == 'kartu_kredit';

  factory CreditModel.fromMap(Map<String, dynamic> map) {
    return CreditModel(
      id: map['id'] as int?,
      namaAkun: (map['nama_akun'] ?? '').toString(),
      tipe: (map['tipe'] ?? 'paylater').toString(),
      totalLimit: (map['total_limit'] as num?)?.toDouble() ?? 0.0,
      limitTerpakai: (map['limit_terpakai'] as num?)?.toDouble() ?? 0.0,
      jatuhTempoHari: (map['jatuh_tempo_hari'] as num?)?.toInt() ?? 0,
      keterangan: map['keterangan']?.toString(),
      createdAt: map['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_akun': namaAkun,
      'tipe': tipe,
      'total_limit': totalLimit,
      'limit_terpakai': limitTerpakai,
      'jatuh_tempo_hari': jatuhTempoHari,
      'keterangan': keterangan,
    };
  }
}

class CreditHistoryModel {
  final int? id;
  final int idKredit;
  final String? namaAkun;
  final String tipeAksi; // 'pakai', 'bayar', 'edit_limit'
  final double jumlah;
  final double? limitSebelum;
  final double? limitSesudah;
  final String tanggal;
  final String? keterangan;

  CreditHistoryModel({
    this.id,
    required this.idKredit,
    this.namaAkun,
    required this.tipeAksi,
    required this.jumlah,
    this.limitSebelum,
    this.limitSesudah,
    required this.tanggal,
    this.keterangan,
  });

  factory CreditHistoryModel.fromMap(Map<String, dynamic> map) {
    return CreditHistoryModel(
      id: map['id'] as int?,
      idKredit: (map['id_kredit'] as num?)?.toInt() ?? 0,
      namaAkun: map['nama_akun']?.toString(),
      tipeAksi: (map['tipe_aksi'] ?? 'pakai').toString(),
      jumlah: (map['jumlah'] as num?)?.toDouble() ?? 0.0,
      limitSebelum: (map['limit_sebelum'] as num?)?.toDouble(),
      limitSesudah: (map['limit_sesudah'] as num?)?.toDouble(),
      tanggal: (map['tanggal'] ?? '').toString(),
      keterangan: map['keterangan']?.toString(),
    );
  }
}
