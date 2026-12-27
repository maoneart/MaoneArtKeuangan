import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/debt_model.dart';
import '../models/saving_model.dart';
import '../models/credit_model.dart';
import '../models/financial_summary.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('maoneart_keuangan.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onOpen: _checkAndMigrateTables,
    );
  }

  Future<void> _checkAndMigrateTables(Database db) async {
    try {
      final hutangInfo = await db.rawQuery("PRAGMA table_info(hutang)");
      final cols = hutangInfo.map((row) => row['name'].toString()).toSet();
      if (!cols.contains('tenor_bulan')) {
        await db.execute("ALTER TABLE hutang ADD COLUMN tenor_bulan INTEGER DEFAULT 0");
      }
      if (!cols.contains('jatuh_tempo_hari')) {
        await db.execute("ALTER TABLE hutang ADD COLUMN jatuh_tempo_hari INTEGER DEFAULT 0");
      }
      if (!cols.contains('cicilan_per_bulan')) {
        await db.execute("ALTER TABLE hutang ADD COLUMN cicilan_per_bulan REAL DEFAULT 0.0");
      }

      // Pastikan tabel kredit_paylater & riwayat_kredit tersedia untuk user upgrade
      await db.execute('''
        CREATE TABLE IF NOT EXISTS kredit_paylater (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_akun TEXT NOT NULL,
          tipe TEXT NOT NULL DEFAULT 'paylater',
          total_limit REAL NOT NULL DEFAULT 0.0,
          limit_terpakai REAL NOT NULL DEFAULT 0.0,
          jatuh_tempo_hari INTEGER DEFAULT 0,
          keterangan TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS riwayat_kredit (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          id_kredit INTEGER NOT NULL,
          tipe_aksi TEXT NOT NULL,
          jumlah REAL NOT NULL DEFAULT 0.0,
          limit_sebelum REAL,
          limit_sesudah REAL,
          tanggal TEXT NOT NULL,
          keterangan TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY (id_kredit) REFERENCES kredit_paylater (id) ON DELETE CASCADE
        )
      ''');

      // Bersihkan transaksi duplikat otomatis saat aplikasi dibuka
      await db.rawDelete('''
        DELETE FROM transaksi 
        WHERE id NOT IN (
          SELECT MIN(id) 
          FROM transaksi 
          GROUP BY strftime('%Y-%m-%d', tanggal), jumlah, TRIM(LOWER(keterangan))
        )
      ''');
    } catch (_) {}
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabel Kategori
    await db.execute('''
      CREATE TABLE kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_kategori TEXT NOT NULL,
        tipe TEXT NOT NULL,
        ikon TEXT DEFAULT 'bi-bookmark',
        warna TEXT DEFAULT '#10B981',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 2. Tabel Transaksi
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        tipe TEXT NOT NULL,
        id_kategori INTEGER NOT NULL,
        jumlah REAL NOT NULL,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_kategori) REFERENCES kategori (id) ON DELETE CASCADE
      )
    ''');

    // 3. Tabel Hutang & Piutang
    await db.execute('''
      CREATE TABLE hutang (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_penghutang TEXT NOT NULL,
        tipe TEXT NOT NULL,
        kategori_hutang TEXT DEFAULT 'Perorangan / Teman',
        total_hutang REAL NOT NULL,
        sisa_hutang REAL NOT NULL,
        status TEXT DEFAULT 'belum_lunas',
        tanggal_pinjam TEXT NOT NULL,
        tenggat_waktu TEXT,
        tenor_bulan INTEGER DEFAULT 0,
        jatuh_tempo_hari INTEGER DEFAULT 0,
        cicilan_per_bulan REAL DEFAULT 0.0,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 4. Tabel Pembayaran Hutang
    await db.execute('''
      CREATE TABLE pembayaran_hutang (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_hutang INTEGER NOT NULL,
        tanggal_bayar TEXT NOT NULL,
        jumlah_bayar REAL NOT NULL,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_hutang) REFERENCES hutang (id) ON DELETE CASCADE
      )
    ''');

    // 5. Tabel Tabungan & Target Impian
    await db.execute('''
      CREATE TABLE tabungan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_tabungan TEXT NOT NULL,
        target_jumlah REAL NOT NULL,
        saldo_terkumpul REAL DEFAULT 0.0,
        tenggat_waktu TEXT,
        status TEXT DEFAULT 'berlangsung',
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 6. Tabel Setoran Tabungan
    await db.execute('''
      CREATE TABLE setoran_tabungan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_tabungan INTEGER NOT NULL,
        tanggal_setor TEXT NOT NULL,
        jumlah_setor REAL NOT NULL,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_tabungan) REFERENCES tabungan (id) ON DELETE CASCADE
      )
    ''');

    // 7. Tabel Paylater & Kartu Kredit
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kredit_paylater (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_akun TEXT NOT NULL,
        tipe TEXT NOT NULL DEFAULT 'paylater',
        total_limit REAL NOT NULL DEFAULT 0.0,
        limit_terpakai REAL NOT NULL DEFAULT 0.0,
        jatuh_tempo_hari INTEGER DEFAULT 0,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 8. Tabel Riwayat Paylater & Kartu Kredit
    await db.execute('''
      CREATE TABLE IF NOT EXISTS riwayat_kredit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_kredit INTEGER NOT NULL,
        tipe_aksi TEXT NOT NULL,
        jumlah REAL NOT NULL DEFAULT 0.0,
        limit_sebelum REAL,
        limit_sesudah REAL,
        tanggal TEXT NOT NULL,
        keterangan TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_kredit) REFERENCES kredit_paylater (id) ON DELETE CASCADE
      )
    ''');

    // Seed Data Kategori Standar
    await _seedDefaultCategories(db);
  }

  Future<void> _seedDefaultCategories(Database db) async {
    final defaultCategories = [
      // Pemasukan
      {'nama_kategori': 'Gaji & Upah', 'tipe': 'pemasukan', 'ikon': 'bi-wallet2', 'warna': '#10B981'},
      {'nama_kategori': 'Usaha & Sampingan', 'tipe': 'pemasukan', 'ikon': 'bi-briefcase', 'warna': '#06B6D4'},
      {'nama_kategori': 'Investasi & Bunga', 'tipe': 'pemasukan', 'ikon': 'bi-piggy-bank', 'warna': '#3B82F6'},
      {'nama_kategori': 'Bonus & Hadiah', 'tipe': 'pemasukan', 'ikon': 'bi-gift', 'warna': '#8B5CF6'},
      
      // Pengeluaran
      {'nama_kategori': 'Makanan & Minuman', 'tipe': 'pengeluaran', 'ikon': 'bi-cup-hot', 'warna': '#F43F5E'},
      {'nama_kategori': 'Belanja Harian', 'tipe': 'pengeluaran', 'ikon': 'bi-cart3', 'warna': '#F59E0B'},
      {'nama_kategori': 'Sedekah & Infaq', 'tipe': 'pengeluaran', 'ikon': 'bi-heart', 'warna': '#059669'},
      {'nama_kategori': 'Tahlil & Pengajian', 'tipe': 'pengeluaran', 'ikon': 'bi-book-half', 'warna': '#0D9488'},
      {'nama_kategori': 'Pajak & Retribusi', 'tipe': 'pengeluaran', 'ikon': 'bi-receipt', 'warna': '#D97706'},
      {'nama_kategori': 'Transportasi & Bensin', 'tipe': 'pengeluaran', 'ikon': 'bi-fuel-pump', 'warna': '#EAB308'},
      {'nama_kategori': 'Servis & Bengkel', 'tipe': 'pengeluaran', 'ikon': 'bi-tools', 'warna': '#EA580C'},
      {'nama_kategori': 'Tagihan & Listrik', 'tipe': 'pengeluaran', 'ikon': 'bi-lightning-charge', 'warna': '#EC4899'},
      {'nama_kategori': 'Pulsa & Internet', 'tipe': 'pengeluaran', 'ikon': 'bi-wifi', 'warna': '#2563EB'},
      {'nama_kategori': 'Pendidikan & SPP', 'tipe': 'pengeluaran', 'ikon': 'bi-journal-bookmark', 'warna': '#6366F1'},
      {'nama_kategori': 'Kesehatan & Medis', 'tipe': 'pengeluaran', 'ikon': 'bi-heart-pulse', 'warna': '#14B8A6'},
      {'nama_kategori': 'Keluarga & Anak', 'tipe': 'pengeluaran', 'ikon': 'bi-emoji-smile', 'warna': '#8B5CF6'},
      {'nama_kategori': 'Hiburan & Liburan', 'tipe': 'pengeluaran', 'ikon': 'bi-controller', 'warna': '#A855F7'},
      {'nama_kategori': 'Zakat & Sosial', 'tipe': 'pengeluaran', 'ikon': 'bi-moon-stars', 'warna': '#047857'},
      {'nama_kategori': 'Lain-lain', 'tipe': 'pengeluaran', 'ikon': 'bi-bookmark', 'warna': '#64748B'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('kategori', cat);
    }
  }

  // ==================== KATEGORI CRUD ====================
  Future<List<CategoryModel>> getCategories({String? type}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps;
    if (type != null) {
      maps = await db.query('kategori', where: 'tipe = ?', whereArgs: [type], orderBy: 'id ASC');
    } else {
      maps = await db.query('kategori', orderBy: 'tipe DESC, id ASC');
    }
    return maps.map((e) => CategoryModel.fromMap(e)).toList();
  }

  Future<bool> categoryExists({required String name, required String type}) async {
    final db = await database;
    final cleanName = name.trim().toLowerCase();
    final maps = await db.rawQuery(
      "SELECT id, nama_kategori FROM kategori WHERE tipe = ?",
      [type],
    );
    for (final m in maps) {
      final rowName = (m['nama_kategori']?.toString() ?? '').trim().toLowerCase();
      if (rowName == cleanName) {
        return true;
      }
    }
    return false;
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await database;
    return await db.insert('kategori', category.toMap());
  }

  Future<int> updateCategory(CategoryModel category) async {
    final db = await database;
    return await db.update('kategori', category.toMap(), where: 'id = ?', whereArgs: [category.id]);
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.transaction((txn) async {
      final catRows = await txn.query('kategori', where: 'id = ?', whereArgs: [id]);
      if (catRows.isNotEmpty) {
        final tipe = (catRows.first['tipe'] ?? 'pengeluaran').toString();
        final fallbackRows = await txn.rawQuery(
          '''
          SELECT id FROM kategori
          WHERE id != ? AND tipe = ?
          ORDER BY CASE WHEN LOWER(nama_kategori) LIKE '%lain%' THEN 0 ELSE 1 END, id ASC
          LIMIT 1
          ''',
          [id, tipe],
        );
        if (fallbackRows.isNotEmpty) {
          final fallbackId = fallbackRows.first['id'] as int;
          await txn.update(
            'transaksi',
            {'id_kategori': fallbackId},
            where: 'id_kategori = ?',
            whereArgs: [id],
          );
        }
      }
      return await txn.delete('kategori', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ==================== TRANSAKSI CRUD ====================
  Future<List<TransactionModel>> getTransactions({
    String? type,
    int? categoryId,
    String? month, // 'YYYY-MM'
    String? searchQuery,
    int limit = 50,
  }) async {
    final db = await database;
    String query = '''
      SELECT t.*, k.nama_kategori, k.tipe as kategori_tipe, k.ikon, k.warna
      FROM transaksi t
      LEFT JOIN kategori k ON t.id_kategori = k.id
      WHERE 1=1
    ''';
    final List<dynamic> args = [];

    if (type != null && type.isNotEmpty && type != 'semua') {
      query += ' AND t.tipe = ?';
      args.add(type);
    }

    if (categoryId != null) {
      query += ' AND t.id_kategori = ?';
      args.add(categoryId);
    }

    final periodFilter = _buildPeriodFilter(month, column: 't.tanggal');
    if (periodFilter.clause != null) {
      query += ' AND ${periodFilter.clause}';
      args.addAll(periodFilter.args);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      query += ' AND (t.keterangan LIKE ? OR k.nama_kategori LIKE ?)';
      args.add('%$searchQuery%');
      args.add('%$searchQuery%');
    }

    query += ' ORDER BY t.tanggal DESC, t.id DESC LIMIT ?';
    args.add(limit);

    final maps = await db.rawQuery(query, args);
    return maps.map((e) => TransactionModel.fromMap(e)).toList();
  }

  Future<bool> transactionExists({
    required DateTime date,
    required double amount,
    required String note,
  }) async {
    final db = await database;
    final dateStr = date.toIso8601String().substring(0, 10);
    final cleanNote = note.trim().toLowerCase();

    final maps = await db.rawQuery(
      "SELECT id, keterangan FROM transaksi WHERE strftime('%Y-%m-%d', tanggal) = ? AND ABS(jumlah - ?) < 0.01",
      [dateStr, amount],
    );

    for (final m in maps) {
      final rowNote = (m['keterangan']?.toString() ?? '').trim().toLowerCase();
      if (rowNote == cleanNote) {
        return true;
      }
    }
    return false;
  }

  Future<int> removeDuplicateTransactions() async {
    final db = await database;
    try {
      return await db.rawDelete('''
        DELETE FROM transaksi 
        WHERE id NOT IN (
          SELECT MIN(id) 
          FROM transaksi 
          GROUP BY strftime('%Y-%m-%d', tanggal), jumlah, TRIM(LOWER(keterangan))
        )
      ''');
    } catch (_) {
      return 0;
    }
  }

  Future<bool> debtExists({
    required String debtorName,
    required double totalAmount,
  }) async {
    final db = await database;
    final cleanName = debtorName.trim().toLowerCase();
    final maps = await db.rawQuery(
      "SELECT id, nama_penghutang FROM hutang WHERE ABS(total_hutang - ?) < 0.01",
      [totalAmount],
    );
    for (final m in maps) {
      final rowName = (m['nama_penghutang']?.toString() ?? '').trim().toLowerCase();
      if (rowName == cleanName) {
        return true;
      }
    }
    return false;
  }

  Future<bool> savingExists({
    required String name,
  }) async {
    final db = await database;
    final cleanName = name.trim().toLowerCase();
    final maps = await db.rawQuery("SELECT id, nama_tabungan FROM tabungan");
    for (final m in maps) {
      final rowName = (m['nama_tabungan']?.toString() ?? '').trim().toLowerCase();
      if (rowName == cleanName) {
        return true;
      }
    }
    return false;
  }

  Future<int> insertTransaction(TransactionModel transaction) async {
    if (transaction.amount <= 0) {
      throw Exception('Nominal transaksi harus lebih dari 0');
    }
    final db = await database;
    return await db.transaction((txn) async {
      if (transaction.isExpense) {
        final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
        final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
        final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
            ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
        if (transaction.amount > saldoKas + 0.01) {
          throw Exception('Saldo kas tidak mencukupi untuk pengeluaran ini');
        }
      }
      return await txn.insert('transaksi', transaction.toMap());
    });
  }

  Future<void> _syncLinkedRecordsOnTxChange(
    Transaction txn, {
    required Map<String, Object?> oldTx,
    double? newAmount,
    String? newDate,
    String? newNote,
    required bool isDelete,
  }) async {
    final oldNote = (oldTx['keterangan'] ?? '').toString().trim();
    final oldAmount = (oldTx['jumlah'] as num?)?.toDouble() ?? 0.0;
    final oldDate = (oldTx['tanggal'] ?? '').toString();
    final oldType = (oldTx['tipe'] ?? '').toString();
    if (oldAmount <= 0 || oldNote.isEmpty) return;

    // delta > 0: nominal bayar bertambah -> sisa hutang / limit terpakai berkurang
    // delta < 0: nominal bayar berkurang -> sisa hutang / limit terpakai bertambah
    final delta = isDelete ? -oldAmount : ((newAmount ?? oldAmount) - oldAmount);

    // 1. Cek apakah pembayaran Kartu Kredit / Paylater
    final creditMatch = RegExp(r'^Bayar (Kartu Kredit|Paylater) \((.+?)\):\s*(.*)$').firstMatch(oldNote);
    if (oldType == 'pengeluaran' && creditMatch != null) {
      final namaAkunLama = creditMatch.group(2)!.trim();
      final oldKetBayar = creditMatch.group(3)!.trim();

      String namaAkunBaru = namaAkunLama;
      String updatedKet = oldKetBayar;
      if (!isDelete && newNote != null) {
        final newCreditMatch = RegExp(r'^Bayar (Kartu Kredit|Paylater) \((.+?)\):\s*(.*)$').firstMatch(newNote.trim());
        if (newCreditMatch != null) {
          namaAkunBaru = newCreditMatch.group(2)!.trim();
          updatedKet = newCreditMatch.group(3)!.trim();
        } else if (newNote.trim().isNotEmpty) {
          updatedKet = newNote.trim();
        }
      }

      final kreditLamaRows = await txn.rawQuery(
        'SELECT * FROM kredit_paylater WHERE LOWER(nama_akun) = LOWER(?) LIMIT 1',
        [namaAkunLama],
      );

      final switchedCard = !isDelete && namaAkunBaru.toLowerCase() != namaAkunLama.toLowerCase();

      if (kreditLamaRows.isNotEmpty) {
        final akunLama = CreditModel.fromMap(kreditLamaRows.first);
        final riwayatRows = await txn.rawQuery(
          '''
          SELECT id FROM riwayat_kredit
          WHERE id_kredit = ? AND tipe_aksi = 'bayar' AND ABS(jumlah - ?) < 0.01
          ORDER BY CASE WHEN tanggal = ? THEN 0 ELSE 1 END,
                   CASE WHEN COALESCE(keterangan, '') = ? THEN 0 ELSE 1 END,
                   id DESC
          LIMIT 1
          ''',
          [akunLama.id, oldAmount, oldDate, oldKetBayar],
        );

        if (isDelete || switchedCard) {
          if (riwayatRows.isNotEmpty) {
            await txn.delete('riwayat_kredit', where: 'id = ?', whereArgs: [riwayatRows.first['id']]);
          }
          final restoredTerpakai = (akunLama.limitTerpakai + oldAmount).clamp(0.0, akunLama.totalLimit);
          await txn.update(
            'kredit_paylater',
            {'limit_terpakai': restoredTerpakai},
            where: 'id = ?',
            whereArgs: [akunLama.id],
          );
        } else {
          if (riwayatRows.isNotEmpty) {
            await txn.update(
              'riwayat_kredit',
              {
                'jumlah': newAmount ?? oldAmount,
                'tanggal': newDate ?? oldDate,
                'keterangan': updatedKet.isEmpty ? 'Pembayaran Tagihan' : updatedKet,
              },
              where: 'id = ?',
              whereArgs: [riwayatRows.first['id']],
            );
          }
          final updatedTerpakai = (akunLama.limitTerpakai - delta).clamp(0.0, akunLama.totalLimit);
          await txn.update(
            'kredit_paylater',
            {'limit_terpakai': updatedTerpakai},
            where: 'id = ?',
            whereArgs: [akunLama.id],
          );
        }
      }

      // Jika user mengganti kartu tujuan saat edit, terapkan pembayaran ke kartu baru
      if (switchedCard) {
        final kreditBaruRows = await txn.rawQuery(
          'SELECT * FROM kredit_paylater WHERE LOWER(nama_akun) = LOWER(?) LIMIT 1',
          [namaAkunBaru],
        );
        if (kreditBaruRows.isNotEmpty) {
          final akunBaru = CreditModel.fromMap(kreditBaruRows.first);
          final amtBaru = newAmount ?? oldAmount;
          final terpakaiBaru = (akunBaru.limitTerpakai - amtBaru).clamp(0.0, akunBaru.totalLimit);
          await txn.update(
            'kredit_paylater',
            {'limit_terpakai': terpakaiBaru},
            where: 'id = ?',
            whereArgs: [akunBaru.id],
          );
          await txn.insert('riwayat_kredit', {
            'id_kredit': akunBaru.id,
            'tipe_aksi': 'bayar',
            'jumlah': amtBaru,
            'limit_sebelum': akunBaru.totalLimit,
            'limit_sesudah': akunBaru.totalLimit,
            'tanggal': newDate ?? oldDate,
            'keterangan': updatedKet.isEmpty ? 'Pembayaran Tagihan' : updatedKet,
          });
        }
      }
      return;
    }

    // 2. Cek apakah pembayaran Hutang / Piutang
    String? debtorName;
    String? oldDebtNote;
    final flutterDebtMatch = RegExp(
      r'^(?:Pelunasan/Cicilan Hutang ke|Penerimaan Piutang dari)\s+(.+?)(?:\s+\((.*)\))?$',
    ).firstMatch(oldNote);
    final webDebtMatch = RegExp(
      r'^Bayar\s+.+?\s+\((.+?)\):\s*(.*)$',
    ).firstMatch(oldNote);

    if (flutterDebtMatch != null) {
      debtorName = flutterDebtMatch.group(1)?.trim();
      oldDebtNote = flutterDebtMatch.group(2)?.trim() ?? '';
    } else if (webDebtMatch != null) {
      debtorName = webDebtMatch.group(1)?.trim();
      oldDebtNote = webDebtMatch.group(2)?.trim() ?? '';
    }

    if (debtorName != null && debtorName.isNotEmpty) {
      final debtRows = await txn.rawQuery(
        'SELECT * FROM hutang WHERE LOWER(nama_penghutang) = LOWER(?) LIMIT 1',
        [debtorName],
      );
      if (debtRows.isNotEmpty) {
        final debt = debtRows.first;
        final debtId = debt['id'] as int;
        final totalDebt = double.tryParse(debt['total_hutang']?.toString() ?? '0') ?? 0.0;
        final currentRemaining = double.tryParse(debt['sisa_hutang']?.toString() ?? '0') ?? 0.0;

        final payRows = await txn.rawQuery(
          '''
          SELECT id FROM pembayaran_hutang
          WHERE id_hutang = ? AND ABS(jumlah_bayar - ?) < 0.01
          ORDER BY CASE WHEN tanggal_bayar = ? THEN 0 ELSE 1 END,
                   CASE WHEN COALESCE(keterangan, '') = ? THEN 0 ELSE 1 END,
                   id DESC
          LIMIT 1
          ''',
          [debtId, oldAmount, oldDate, oldDebtNote ?? ''],
        );

        if (payRows.isNotEmpty) {
          final payId = payRows.first['id'];
          if (isDelete) {
            await txn.delete('pembayaran_hutang', where: 'id = ?', whereArgs: [payId]);
          } else {
            String? updatedDebtNote = oldDebtNote;
            if (newNote != null) {
              final m1 = RegExp(r'^(?:Pelunasan/Cicilan Hutang ke|Penerimaan Piutang dari)\s+.+?\s+\((.*)\)$').firstMatch(newNote.trim());
              final m2 = RegExp(r'^Bayar\s+.+?\s+\(.+?\):\s*(.*)$').firstMatch(newNote.trim());
              if (m1 != null) {
                updatedDebtNote = m1.group(1)?.trim();
              } else if (m2 != null) {
                updatedDebtNote = m2.group(1)?.trim();
              }
            }
            await txn.update(
              'pembayaran_hutang',
              {
                'jumlah_bayar': newAmount ?? oldAmount,
                'tanggal_bayar': newDate ?? oldDate,
                if (updatedDebtNote != null) 'keterangan': updatedDebtNote,
              },
              where: 'id = ?',
              whereArgs: [payId],
            );
          }
        }

        final maxLimit = totalDebt > 0 ? totalDebt : double.infinity;
        final newRemaining = (currentRemaining - delta).clamp(0.0, maxLimit);
        final newStatus = newRemaining <= 0 ? 'lunas' : 'belum_lunas';
        await txn.update(
          'hutang',
          {
            'sisa_hutang': newRemaining,
            'status': newStatus,
          },
          where: 'id = ?',
          whereArgs: [debtId],
        );
      }
      return;
    }

    // 3. Cek apakah setoran Tabungan Impian
    String? savingName;
    String? oldSavingNote;
    final flutterSavingMatch = RegExp(
      r'^Setor Tabungan Impian:\s+(.+?)(?:\s+\((.*)\))?$',
    ).firstMatch(oldNote);
    final initSavingMatch = RegExp(
      r'^Setoran Awal Tabungan:\s+(.+)$',
    ).firstMatch(oldNote);
    final webSavingMatch = RegExp(
      r'^Setor Tabungan Impian \((.+?)\):\s*(.*)$',
    ).firstMatch(oldNote);

    if (flutterSavingMatch != null) {
      savingName = flutterSavingMatch.group(1)?.trim();
      oldSavingNote = flutterSavingMatch.group(2)?.trim() ?? '';
    } else if (initSavingMatch != null) {
      savingName = initSavingMatch.group(1)?.trim();
      oldSavingNote = 'Setoran awal';
    } else if (webSavingMatch != null) {
      savingName = webSavingMatch.group(1)?.trim();
      oldSavingNote = webSavingMatch.group(2)?.trim() ?? '';
    }

    if (savingName != null && savingName.isNotEmpty) {
      final savingRows = await txn.rawQuery(
        'SELECT * FROM tabungan WHERE LOWER(nama_tabungan) = LOWER(?) LIMIT 1',
        [savingName],
      );
      if (savingRows.isNotEmpty) {
        final saving = savingRows.first;
        final savingId = saving['id'] as int;
        final currentCollected = double.tryParse(saving['saldo_terkumpul']?.toString() ?? '0') ?? 0.0;
        final targetAmount = double.tryParse(saving['target_jumlah']?.toString() ?? '0') ?? 0.0;

        final depRows = await txn.rawQuery(
          '''
          SELECT id FROM setoran_tabungan
          WHERE id_tabungan = ? AND ABS(jumlah_setor - ?) < 0.01
          ORDER BY CASE WHEN tanggal_setor = ? THEN 0 ELSE 1 END,
                   CASE WHEN COALESCE(keterangan, '') = ? THEN 0 ELSE 1 END,
                   id DESC
          LIMIT 1
          ''',
          [savingId, oldAmount, oldDate, oldSavingNote ?? ''],
        );

        if (depRows.isNotEmpty) {
          final depId = depRows.first['id'];
          if (isDelete) {
            await txn.delete('setoran_tabungan', where: 'id = ?', whereArgs: [depId]);
          } else {
            String? updatedSavingNote = oldSavingNote;
            if (newNote != null) {
              final m1 = RegExp(r'^Setor Tabungan Impian:\s+.+?\s+\((.*)\)$').firstMatch(newNote.trim());
              final m2 = RegExp(r'^Setor Tabungan Impian \(.+?\):\s*(.*)$').firstMatch(newNote.trim());
              if (m1 != null) {
                updatedSavingNote = m1.group(1)?.trim();
              } else if (m2 != null) {
                updatedSavingNote = m2.group(1)?.trim();
              }
            }
            await txn.update(
              'setoran_tabungan',
              {
                'jumlah_setor': newAmount ?? oldAmount,
                'tanggal_setor': newDate ?? oldDate,
                if (updatedSavingNote != null) 'keterangan': updatedSavingNote,
              },
              where: 'id = ?',
              whereArgs: [depId],
            );
          }
        }

        // Untuk tabungan: delta > 0 -> saldo_terkumpul bertambah; hapus / delta < 0 -> berkurang
        final newCollected = (currentCollected + delta).clamp(0.0, double.infinity);
        final newStatus = (targetAmount > 0 && newCollected >= targetAmount) ? 'tercapai' : 'berlangsung';
        await txn.update(
          'tabungan',
          {
            'saldo_terkumpul': newCollected,
            'status': newStatus,
          },
          where: 'id = ?',
          whereArgs: [savingId],
        );
      }
    }
  }

  Future<int> updateTransaction(TransactionModel transaction) async {
    if (transaction.amount <= 0) {
      throw Exception('Nominal transaksi harus lebih dari 0');
    }
    final db = await database;
    return await db.transaction((txn) async {
      if (transaction.id != null) {
        final rows = await txn.query('transaksi', where: 'id = ?', whereArgs: [transaction.id]);
        if (rows.isNotEmpty) {
          final oldTx = rows.first;
          final oldAmount = (oldTx['jumlah'] as num?)?.toDouble() ?? 0.0;
          final oldType = (oldTx['tipe'] ?? '').toString().toLowerCase();
          final oldSigned = oldType == 'pemasukan' ? oldAmount : -oldAmount;
          final newSigned = transaction.isIncome ? transaction.amount : -transaction.amount;
          final cashImpact = newSigned - oldSigned;

          if (cashImpact < -0.01) {
            final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
            final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
            final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
                ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
            if (saldoKas + cashImpact < -0.01) {
              throw Exception('Saldo kas tidak mencukupi untuk perubahan transaksi ini');
            }
          }

          await _syncLinkedRecordsOnTxChange(
            txn,
            oldTx: oldTx,
            newAmount: transaction.amount,
            newDate: transaction.date.toIso8601String().substring(0, 10),
            newNote: transaction.note,
            isDelete: false,
          );
        }
      }
      return await txn.update('transaksi', transaction.toMap(), where: 'id = ?', whereArgs: [transaction.id]);
    });
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return await db.transaction((txn) async {
      final rows = await txn.query('transaksi', where: 'id = ?', whereArgs: [id]);
      if (rows.isNotEmpty) {
        final oldTx = rows.first;
        final oldType = (oldTx['tipe'] ?? '').toString().toLowerCase();
        final oldAmount = (oldTx['jumlah'] as num?)?.toDouble() ?? 0.0;
        if (oldType == 'pemasukan' && oldAmount > 0) {
          final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
          final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
          final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
              ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
          if (saldoKas - oldAmount < -0.01) {
            throw Exception('Tidak bisa menghapus pemasukan ini karena saldo kas akan menjadi minus. Hapus atau kurangi pengeluaran terlebih dahulu.');
          }
        }
        await _syncLinkedRecordsOnTxChange(
          txn,
          oldTx: oldTx,
          isDelete: true,
        );
      }
      return await txn.delete('transaksi', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ==================== FINANCIAL SUMMARY ====================
  Future<FinancialSummary> getFinancialSummary({String? month}) async {
    final db = await database;
    
    // 1. Total Pemasukan & Pengeluaran pada Bulan yang Dipilih
    String query = '''
      SELECT 
        SUM(CASE WHEN tipe = 'pemasukan' THEN jumlah ELSE 0 END) as total_pemasukan,
        SUM(CASE WHEN tipe = 'pengeluaran' THEN jumlah ELSE 0 END) as total_pengeluaran
      FROM transaksi
    ''';
    List<dynamic> args = [];
    final periodFilter = _buildPeriodFilter(month, column: 'tanggal');
    if (periodFilter.clause != null) {
      query += ' WHERE ${periodFilter.clause}';
      args.addAll(periodFilter.args);
    }

    final txResult = await db.rawQuery(query, args);
    double income = 0.0;
    double expense = 0.0;
    if (txResult.isNotEmpty) {
      income = double.tryParse(txResult.first['total_pemasukan']?.toString() ?? '0') ?? 0.0;
      expense = double.tryParse(txResult.first['total_pengeluaran']?.toString() ?? '0') ?? 0.0;
    }

    // 2. Total Saldo Kas Kumulatif (Saldo Berjalan / Uang Kas Kumulatif hingga bulan ini)
    String cumulativeQuery = '''
      SELECT 
        SUM(CASE WHEN tipe = 'pemasukan' THEN jumlah ELSE -jumlah END) as total_saldo_kas
      FROM transaksi
    ''';
    List<dynamic> cumulativeArgs = [];
    if (periodFilter.endMonth != null) {
      cumulativeQuery += " WHERE strftime('%Y-%m', tanggal) <= ?";
      cumulativeArgs.add(periodFilter.endMonth);
    }

    final cumulativeResult = await db.rawQuery(cumulativeQuery, cumulativeArgs);
    double cumulativeBalance = 0.0;
    if (cumulativeResult.isNotEmpty && cumulativeResult.first['total_saldo_kas'] != null) {
      cumulativeBalance = double.tryParse(cumulativeResult.first['total_saldo_kas']?.toString() ?? '0') ?? 0.0;
    }

    // 3. Total Hutang (Belum Lunas)
    final debtResult = await db.rawQuery("SELECT SUM(sisa_hutang) as total FROM hutang WHERE tipe = 'hutang' AND status = 'belum_lunas'");
    double debt = 0.0;
    if (debtResult.isNotEmpty) {
      debt = double.tryParse(debtResult.first['total']?.toString() ?? '0') ?? 0.0;
    }

    // 4. Total Piutang (Belum Lunas)
    final recResult = await db.rawQuery("SELECT SUM(sisa_hutang) as total FROM hutang WHERE tipe = 'piutang' AND status = 'belum_lunas'");
    double receivable = 0.0;
    if (recResult.isNotEmpty) {
      receivable = double.tryParse(recResult.first['total']?.toString() ?? '0') ?? 0.0;
    }

    // 5. Total Tabungan Terkumpul
    final saveResult = await db.rawQuery("SELECT SUM(saldo_terkumpul) as total FROM tabungan");
    double savings = 0.0;
    if (saveResult.isNotEmpty) {
      savings = double.tryParse(saveResult.first['total']?.toString() ?? '0') ?? 0.0;
    }

    return FinancialSummary(
      totalIncome: income,
      totalExpense: expense,
      netBalance: cumulativeBalance,
      totalDebt: debt,
      totalReceivable: receivable,
      totalSavings: savings,
    );
  }

  // ==================== HUTANG & PIUTANG CRUD ====================
  Future<List<DebtModel>> getDebts({String? type, String? status}) async {
    final db = await database;
    String where = '1=1';
    List<dynamic> args = [];

    if (type != null && type.isNotEmpty && type != 'semua') {
      where += ' AND tipe = ?';
      args.add(type);
    }
    if (status != null && status.isNotEmpty && status != 'semua') {
      where += ' AND status = ?';
      args.add(status);
    }

    final maps = await db.query('hutang', where: where, whereArgs: args, orderBy: 'status ASC, tanggal_pinjam DESC');
    
    final List<DebtModel> list = [];
    for (final map in maps) {
      final id = map['id'] as int;
      final paymentsMap = await db.query('pembayaran_hutang', where: 'id_hutang = ?', whereArgs: [id], orderBy: 'tanggal_bayar DESC');
      final payments = paymentsMap.map((p) => DebtPaymentModel.fromMap(p)).toList();
      list.add(DebtModel.fromMap(map, payments: payments));
    }
    return list;
  }

  Future<int> insertDebt(DebtModel debt) async {
    final db = await database;
    return await db.insert('hutang', debt.toMap());
  }

  Future<void> addDebtPayment(int debtId, double amount, DateTime paymentDate, {String? note}) async {
    if (amount <= 0) {
      throw Exception('Nominal pembayaran harus lebih dari 0');
    }
    final db = await database;
    await db.transaction((txn) async {
      // 1. Ambil & validasi data hutang terlebih dahulu
      final debtMap = await txn.query('hutang', where: 'id = ?', whereArgs: [debtId]);
      if (debtMap.isEmpty) {
        throw Exception('Data hutang/piutang tidak ditemukan');
      }

      final debtorName = debtMap.first['nama_penghutang']?.toString() ?? 'Pihak Terkait';
      final type = debtMap.first['tipe']?.toString() ?? 'hutang';
      final currentRemaining = double.tryParse(debtMap.first['sisa_hutang']?.toString() ?? '0') ?? 0.0;

      if (amount > currentRemaining + 0.01) {
        throw Exception('Nominal bayar melebihi sisa ${type == 'hutang' ? 'hutang' : 'piutang'}');
      }

      if (type == 'hutang') {
        final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
        final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
        final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
            ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
        if (amount > saldoKas + 0.01) {
          throw Exception('Saldo kas tidak mencukupi untuk pembayaran hutang ini');
        }
      }

      // 2. Simpan bukti pembayaran
      await txn.insert('pembayaran_hutang', {
        'id_hutang': debtId,
        'tanggal_bayar': paymentDate.toIso8601String().substring(0, 10),
        'jumlah_bayar': amount,
        'keterangan': note,
      });

      final newRemaining = (currentRemaining - amount).clamp(0.0, double.infinity);
      final newStatus = newRemaining <= 0 ? 'lunas' : 'belum_lunas';

      await txn.update('hutang', {
        'sisa_hutang': newRemaining,
        'status': newStatus,
      }, where: 'id = ?', whereArgs: [debtId]);

      // 3. Otomatis Rekam ke Tabel Transaksi agar Saldo Kas Riil Terupdate
      if (type == 'hutang') {
        // Bayar Hutang -> Mengurangi Saldo Kas (Pengeluaran)
        await txn.insert('transaksi', {
          'tanggal': paymentDate.toIso8601String().substring(0, 10),
          'tipe': 'pengeluaran',
          'id_kategori': 8, // Tagihan & Pembayaran Hutang
          'jumlah': amount,
          'keterangan': 'Pelunasan/Cicilan Hutang ke $debtorName${note != null && note.isNotEmpty ? " ($note)" : ""}',
        });
      } else {
        // Terima Piutang -> Menambah Saldo Kas (Pemasukan)
        await txn.insert('transaksi', {
          'tanggal': paymentDate.toIso8601String().substring(0, 10),
          'tipe': 'pemasukan',
          'id_kategori': 4, // Penerimaan Piutang / Bonus
          'jumlah': amount,
          'keterangan': 'Penerimaan Piutang dari $debtorName${note != null && note.isNotEmpty ? " ($note)" : ""}',
        });
      }
    });
  }

  Future<int> deleteDebt(int id) async {
    final db = await database;
    return await db.transaction((txn) async {
      await txn.delete('pembayaran_hutang', where: 'id_hutang = ?', whereArgs: [id]);
      return await txn.delete('hutang', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ==================== TABUNGAN & IMPIAN CRUD ====================
  Future<List<SavingModel>> getSavings({String? status}) async {
    final db = await database;
    String where = '1=1';
    List<dynamic> args = [];

    if (status != null && status.isNotEmpty && status != 'semua') {
      where += ' AND status = ?';
      args.add(status);
    }

    final maps = await db.query('tabungan', where: where, whereArgs: args, orderBy: 'status ASC, created_at DESC');
    
    final List<SavingModel> list = [];
    for (final map in maps) {
      final id = map['id'] as int;
      final depositsMap = await db.query('setoran_tabungan', where: 'id_tabungan = ?', whereArgs: [id], orderBy: 'tanggal_setor DESC');
      final deposits = depositsMap.map((d) => SavingDepositModel.fromMap(d)).toList();
      list.add(SavingModel.fromMap(map, deposits: deposits));
    }
    return list;
  }

  Future<int> insertSaving(SavingModel saving) async {
    final db = await database;
    int newId = 0;
    await db.transaction((txn) async {
      if (saving.collectedAmount > 0) {
        final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
        final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
        final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
            ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
        if (saving.collectedAmount > saldoKas + 0.01) {
          throw Exception('Saldo kas tidak mencukupi untuk setoran awal tabungan ini');
        }
      }

      newId = await txn.insert('tabungan', saving.toMap());
      if (saving.collectedAmount > 0) {
        // 1. Simpan riwayat setoran awal
        await txn.insert('setoran_tabungan', {
          'id_tabungan': newId,
          'tanggal_setor': DateTime.now().toIso8601String().substring(0, 10),
          'jumlah_setor': saving.collectedAmount,
          'keterangan': 'Setoran Awal saat Pembuatan Target Tabungan',
        });

        // 2. Otomatis Rekam ke Tabel Transaksi (Setor Awal memotong Saldo Kas)
        await txn.insert('transaksi', {
          'tanggal': DateTime.now().toIso8601String().substring(0, 10),
          'tipe': 'pengeluaran',
          'id_kategori': 3, // Investasi & Tabungan
          'jumlah': saving.collectedAmount,
          'keterangan': 'Setoran Awal Tabungan: ${saving.name}',
        });
      }
    });
    return newId;
  }

  Future<void> addSavingDeposit(int savingId, double amount, DateTime depositDate, {String? note}) async {
    if (amount <= 0) {
      throw Exception('Nominal setoran harus lebih dari 0');
    }
    final db = await database;
    await db.transaction((txn) async {
      final saveMap = await txn.query('tabungan', where: 'id = ?', whereArgs: [savingId]);
      if (saveMap.isEmpty) {
        throw Exception('Target tabungan tidak ditemukan');
      }

      // Validasi saldo kas mencukupi sebelum setor tabungan
      final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
      final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
      final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
          ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);
      if (amount > saldoKas + 0.01) {
        throw Exception('Saldo kas tidak mencukupi untuk setoran tabungan ini');
      }

      // 1. Simpan riwayat setoran
      await txn.insert('setoran_tabungan', {
        'id_tabungan': savingId,
        'tanggal_setor': depositDate.toIso8601String().substring(0, 10),
        'jumlah_setor': amount,
        'keterangan': note,
      });

      // 2. Update saldo tabungan
      final savingName = saveMap.first['nama_tabungan']?.toString() ?? 'Tabungan Impian';
      final currentCollected = double.tryParse(saveMap.first['saldo_terkumpul']?.toString() ?? '0') ?? 0.0;
      final targetAmount = double.tryParse(saveMap.first['target_jumlah']?.toString() ?? '0') ?? 0.0;
      final newCollected = currentCollected + amount;
      final newStatus = (targetAmount > 0 && newCollected >= targetAmount) ? 'tercapai' : 'berlangsung';

      await txn.update('tabungan', {
        'saldo_terkumpul': newCollected,
        'status': newStatus,
      }, where: 'id = ?', whereArgs: [savingId]);

      // 3. Otomatis Rekam ke Tabel Transaksi (Setor Tabungan mengurangi kas utama)
      await txn.insert('transaksi', {
        'tanggal': depositDate.toIso8601String().substring(0, 10),
        'tipe': 'pengeluaran',
        'id_kategori': 3, // Investasi & Tabungan
        'jumlah': amount,
        'keterangan': 'Setor Tabungan Impian: $savingName${note != null && note.isNotEmpty ? " ($note)" : ""}',
      });
    });
  }

  Future<int> deleteSaving(int id) async {
    final db = await database;
    return await db.transaction((txn) async {
      await txn.delete('setoran_tabungan', where: 'id_tabungan = ?', whereArgs: [id]);
      return await txn.delete('tabungan', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> resetAllTransactionsData() async {
    final db = await database;
    await db.delete('riwayat_kredit');
    await db.delete('kredit_paylater');
    await db.delete('pembayaran_hutang');
    await db.delete('hutang');
    await db.delete('setoran_tabungan');
    await db.delete('tabungan');
    await db.delete('transaksi');
    try {
      await db.rawDelete("DELETE FROM sqlite_sequence WHERE name IN ('transaksi', 'hutang', 'tabungan', 'pembayaran_hutang', 'setoran_tabungan', 'kredit_paylater', 'riwayat_kredit')");
    } catch (_) {}
  }

  // Penyelarasan Master Penuh dengan Database phpMyAdmin (MySQL)
  Future<void> syncMasterFromServer({
    required List<dynamic> serverTransactions,
    required List<dynamic> serverDebts,
    required List<dynamic> serverSavings,
    required List<dynamic> serverCategories,
    List<dynamic> serverCredits = const [],
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      // 1. Sinkronisasi Kategori Master dari MySQL ke SQLite
      if (serverCategories.isNotEmpty) {
        final serverCatIds = <int>{};
        for (final item in serverCategories) {
          if (item is Map<String, dynamic>) {
            final id = int.tryParse(item['id']?.toString() ?? '0') ?? 0;
            final name = (item['name']?.toString() ?? item['nama_kategori']?.toString() ?? '').trim();
            final type = item['type']?.toString() ?? item['tipe']?.toString() ?? 'pengeluaran';
            final icon = item['icon']?.toString() ?? item['ikon']?.toString() ?? 'bi-bookmark';
            final color = item['color']?.toString() ?? item['warna']?.toString() ?? '#10B981';

            if (name.isEmpty) continue;
            if (id > 0) {
              serverCatIds.add(id);
              await txn.rawInsert('''
                INSERT OR REPLACE INTO kategori (id, nama_kategori, tipe, ikon, warna)
                VALUES (?, ?, ?, ?, ?)
              ''', [id, name, type, icon, color]);
            } else {
              final existing = await txn.rawQuery(
                "SELECT id FROM kategori WHERE TRIM(LOWER(nama_kategori)) = ? AND tipe = ?",
                [name.toLowerCase(), type],
              );
              if (existing.isNotEmpty) {
                final exId = existing.first['id'] as int;
                serverCatIds.add(exId);
                await txn.rawUpdate(
                  "UPDATE kategori SET nama_kategori = ?, tipe = ?, ikon = ?, warna = ? WHERE id = ?",
                  [name, type, icon, color, exId],
                );
              } else {
                final newId = await txn.insert('kategori', {
                  'nama_kategori': name,
                  'tipe': type,
                  'ikon': icon,
                  'warna': color,
                });
                serverCatIds.add(newId);
              }
            }
          }
        }

        // Hapus kategori di SQLite yang sudah dihapus di Web / MySQL
        if (serverCatIds.isNotEmpty) {
          final idListStr = serverCatIds.join(',');
          await txn.rawDelete("DELETE FROM kategori WHERE id NOT IN ($idListStr)");
        }
      }

      // 2. Jika server memiliki transaksi, sinkronkan master lokal persis dengan server
      if (serverTransactions.isNotEmpty) {
        await txn.delete('transaksi');
        try {
          await txn.rawDelete("DELETE FROM sqlite_sequence WHERE name = 'transaksi'");
        } catch (_) {}

        for (final item in serverTransactions) {
          if (item is Map<String, dynamic>) {
            final id = int.tryParse(item['id']?.toString() ?? '0');
            final tglStr = item['date']?.toString() ?? '';
            final amt = double.tryParse(item['amount']?.toString() ?? '0') ?? 0.0;
            final note = (item['note']?.toString() ?? '').trim();
            final type = item['type']?.toString() ?? 'pengeluaran';
            final catId = int.tryParse(item['categoryId']?.toString() ?? '1') ?? 1;

            if (amt <= 0) continue;

            await txn.insert('transaksi', {
              if (id != null && id > 0) 'id': id,
              'tanggal': tglStr.isNotEmpty ? tglStr.substring(0, 10) : DateTime.now().toIso8601String().substring(0, 10),
              'tipe': type,
              'id_kategori': catId,
              'jumlah': amt,
              'keterangan': note,
            });
          }
        }
      }

      // 3. Sinkronisasi Hutang
      if (serverDebts.isNotEmpty) {
        await txn.delete('pembayaran_hutang');
        await txn.delete('hutang');
        try {
          await txn.rawDelete("DELETE FROM sqlite_sequence WHERE name IN ('hutang', 'pembayaran_hutang')");
        } catch (_) {}

        for (final item in serverDebts) {
          if (item is Map<String, dynamic>) {
            final id = int.tryParse(item['id']?.toString() ?? '0');
            final name = (item['debtorName']?.toString() ?? 'Rekan').trim();
            final amt = double.tryParse(item['totalAmount']?.toString() ?? '0') ?? 0.0;
            if (amt <= 0) continue;

            final sisa = double.tryParse(item['remainingAmount']?.toString() ?? '0') ?? amt;
            final status = item['status']?.toString() ?? (sisa <= 0 ? 'lunas' : 'belum_lunas');

            final newDebtId = await txn.insert('hutang', {
              if (id != null && id > 0) 'id': id,
              'nama_penghutang': name,
              'tipe': item['type']?.toString() ?? 'hutang',
              'kategori_hutang': item['categoryDebt']?.toString() ?? 'Perorangan / Teman',
              'total_hutang': amt,
              'sisa_hutang': sisa,
              'status': status,
              'tanggal_pinjam': item['borrowDate']?.toString().substring(0, 10) ?? DateTime.now().toIso8601String().substring(0, 10),
              'tenggat_waktu': item['dueDate'] != null ? item['dueDate'].toString().substring(0, 10) : null,
              'tenor_bulan': int.tryParse(item['tenorMonths']?.toString() ?? '0') ?? 0,
              'jatuh_tempo_hari': int.tryParse(item['dueDay']?.toString() ?? '0') ?? 0,
              'cicilan_per_bulan': double.tryParse(item['monthlyInstallment']?.toString() ?? '0') ?? 0.0,
              'keterangan': item['note']?.toString() ?? '',
            });

            final actualId = (id != null && id > 0) ? id : newDebtId;

            // Pulihkan riwayat pembayaran cicilan hutang
            final payments = item['payments'] as List? ?? [];
            for (final p in payments) {
              if (p is Map<String, dynamic>) {
                final pDate = p['paymentDate']?.toString() ?? p['tanggal_bayar']?.toString() ?? '';
                final pAmt = double.tryParse(p['amount']?.toString() ?? p['jumlah_bayar']?.toString() ?? '0') ?? 0.0;
                final pNote = p['note']?.toString() ?? p['keterangan']?.toString();
                if (pAmt > 0 && pDate.isNotEmpty) {
                  await txn.insert('pembayaran_hutang', {
                    'id_hutang': actualId,
                    'tanggal_bayar': pDate.substring(0, 10),
                    'jumlah_bayar': pAmt,
                    'keterangan': pNote,
                  });
                }
              }
            }
          }
        }
      }

      // 4. Sinkronisasi Tabungan
      if (serverSavings.isNotEmpty) {
        await txn.delete('setoran_tabungan');
        await txn.delete('tabungan');
        try {
          await txn.rawDelete("DELETE FROM sqlite_sequence WHERE name IN ('tabungan', 'setoran_tabungan')");
        } catch (_) {}

        for (final item in serverSavings) {
          if (item is Map<String, dynamic>) {
            final id = int.tryParse(item['id']?.toString() ?? '0');
            final name = (item['name']?.toString() ?? 'Tabungan').trim();
            final target = double.tryParse(item['targetAmount']?.toString() ?? '0') ?? 0.0;
            if (name.isEmpty || target <= 0) continue;

            final newSavId = await txn.insert('tabungan', {
              if (id != null && id > 0) 'id': id,
              'nama_tabungan': name,
              'target_jumlah': target,
              'saldo_terkumpul': double.tryParse(item['collectedAmount']?.toString() ?? '0') ?? 0.0,
              'status': item['status']?.toString() ?? 'berlangsung',
              'keterangan': item['note']?.toString() ?? '',
            });

            final actualSavId = (id != null && id > 0) ? id : newSavId;
            final deposits = item['deposits'] as List? ?? [];
            for (final dep in deposits) {
              if (dep is Map<String, dynamic>) {
                final dDate = dep['depositDate']?.toString() ?? dep['tanggal_setor']?.toString() ?? '';
                final dAmt = double.tryParse(dep['amount']?.toString() ?? dep['jumlah_setor']?.toString() ?? '0') ?? 0.0;
                final dNote = dep['note']?.toString() ?? dep['keterangan']?.toString();
                if (dAmt > 0 && dDate.isNotEmpty) {
                  await txn.insert('setoran_tabungan', {
                    'id_tabungan': actualSavId,
                    'tanggal_setor': dDate.substring(0, 10),
                    'jumlah_setor': dAmt,
                    'keterangan': dNote,
                  });
                }
              }
            }
          }
        }
      }

      // 5. Sinkronisasi Kartu Kredit & Paylater (bila tersedia di server)
      if (serverCredits.isNotEmpty) {
        await txn.delete('riwayat_kredit');
        await txn.delete('kredit_paylater');
        try {
          await txn.rawDelete("DELETE FROM sqlite_sequence WHERE name IN ('kredit_paylater', 'riwayat_kredit')");
        } catch (_) {}

        for (final item in serverCredits) {
          if (item is Map<String, dynamic>) {
            final id = int.tryParse(item['id']?.toString() ?? '0');
            final nama = (item['nama_akun']?.toString() ?? '').trim();
            final totalLimit = double.tryParse(item['total_limit']?.toString() ?? '0') ?? 0.0;
            if (nama.isEmpty || totalLimit <= 0) continue;

            final newCredId = await txn.insert('kredit_paylater', {
              if (id != null && id > 0) 'id': id,
              'nama_akun': nama,
              'tipe': item['tipe']?.toString() ?? 'paylater',
              'total_limit': totalLimit,
              'limit_terpakai': double.tryParse(item['limit_terpakai']?.toString() ?? '0') ?? 0.0,
              'jatuh_tempo_hari': int.tryParse(item['jatuh_tempo_hari']?.toString() ?? '0') ?? 0,
              'keterangan': item['keterangan']?.toString() ?? '',
            });

            final actualCredId = (id != null && id > 0) ? id : newCredId;
            final histList = item['history'] as List? ?? [];
            for (final h in histList) {
              if (h is Map<String, dynamic>) {
                final hDate = h['tanggal']?.toString() ?? '';
                final hAmt = double.tryParse(h['jumlah']?.toString() ?? '0') ?? 0.0;
                if (hAmt <= 0 || hDate.isEmpty) continue;
                await txn.insert('riwayat_kredit', {
                  'id_kredit': actualCredId,
                  'tipe_aksi': h['tipe_aksi']?.toString() ?? 'pakai',
                  'jumlah': hAmt,
                  'limit_sebelum': double.tryParse(h['limit_sebelum']?.toString() ?? '') ?? totalLimit,
                  'limit_sesudah': double.tryParse(h['limit_sesudah']?.toString() ?? '') ?? totalLimit,
                  'tanggal': hDate.substring(0, 10),
                  'keterangan': h['keterangan']?.toString() ?? '',
                });
              }
            }
          }
        }
      }
    });
  }

  ({String? clause, List<dynamic> args, String? endMonth}) _buildPeriodFilter(
    String? period, {
    String column = 'tanggal',
  }) {
    if (period == null || period.isEmpty || period == 'all') {
      return (clause: null, args: [], endMonth: null);
    }

    // Kuartal: 'YYYY-Q1' .. 'YYYY-Q4'
    final qMatch = RegExp(r'^(\d{4})-Q([1-4])$').firstMatch(period);
    if (qMatch != null) {
      final year = qMatch.group(1)!;
      final q = int.parse(qMatch.group(2)!);
      final startM = ((q - 1) * 3 + 1).toString().padLeft(2, '0');
      final endM = (q * 3).toString().padLeft(2, '0');
      return (
        clause: "strftime('%Y-%m', $column) BETWEEN ? AND ?",
        args: ['$year-$startM', '$year-$endM'],
        endMonth: '$year-$endM',
      );
    }

    // Tahun penuh: 'YYYY'
    if (RegExp(r'^\d{4}$').hasMatch(period)) {
      return (
        clause: "strftime('%Y', $column) = ?",
        args: [period],
        endMonth: '$period-12',
      );
    }

    // Bulan: 'YYYY-MM'
    return (
      clause: "strftime('%Y-%m', $column) = ?",
      args: [period],
      endMonth: period,
    );
  }

  // ==================== PAYLATER & KARTU KREDIT ====================

  Future<List<CreditModel>> getCredits({String? tipe}) async {
    final db = await database;
    final rows = await db.query(
      'kredit_paylater',
      where: (tipe != null && tipe != 'all') ? 'tipe = ?' : null,
      whereArgs: (tipe != null && tipe != 'all') ? [tipe] : null,
      orderBy: 'tipe ASC, id DESC',
    );
    return rows.map((e) => CreditModel.fromMap(e)).toList();
  }

  Future<int> insertCredit(CreditModel credit) async {
    final db = await database;
    return await db.transaction((txn) async {
      final newId = await txn.insert('kredit_paylater', credit.toMap());
      if (credit.limitTerpakai > 0) {
        await txn.insert('riwayat_kredit', {
          'id_kredit': newId,
          'tipe_aksi': 'pakai',
          'jumlah': credit.limitTerpakai,
          'limit_sebelum': credit.totalLimit,
          'limit_sesudah': credit.totalLimit,
          'tanggal': DateTime.now().toIso8601String().substring(0, 10),
          'keterangan': 'Pemakaian awal saat pendaftaran akun',
        });
      }
      return newId;
    });
  }

  Future<void> useCreditLimit({
    required int idKredit,
    required double jumlah,
    required String tanggal,
    String? keterangan,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('kredit_paylater', where: 'id = ?', whereArgs: [idKredit]);
      if (rows.isEmpty) throw Exception('Akun tidak ditemukan');
      final akun = CreditModel.fromMap(rows.first);
      if (jumlah > akun.sisaLimit) {
        throw Exception('Pemakaian melebihi sisa limit tersedia');
      }

      await txn.update(
        'kredit_paylater',
        {'limit_terpakai': akun.limitTerpakai + jumlah},
        where: 'id = ?',
        whereArgs: [idKredit],
      );

      await txn.insert('riwayat_kredit', {
        'id_kredit': idKredit,
        'tipe_aksi': 'pakai',
        'jumlah': jumlah,
        'limit_sebelum': akun.totalLimit,
        'limit_sesudah': akun.totalLimit,
        'tanggal': tanggal,
        'keterangan': (keterangan == null || keterangan.trim().isEmpty) ? 'Pemakaian Limit' : keterangan.trim(),
      });
    });
  }

  Future<void> payCreditBill({
    required int idKredit,
    required double jumlah,
    required String tanggal,
    String? keterangan,
    bool catatTransaksi = true,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('kredit_paylater', where: 'id = ?', whereArgs: [idKredit]);
      if (rows.isEmpty) throw Exception('Akun tidak ditemukan');
      final akun = CreditModel.fromMap(rows.first);

      if (jumlah > akun.limitTerpakai) {
        throw Exception('Nominal bayar melebihi tagihan terpakai');
      }

      if (catatTransaksi) {
        final inRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pemasukan'");
        final outRows = await txn.rawQuery("SELECT COALESCE(SUM(jumlah), 0) as total FROM transaksi WHERE tipe = 'pengeluaran'");
        final saldoKas = ((inRows.first['total'] as num?)?.toDouble() ?? 0.0) -
            ((outRows.first['total'] as num?)?.toDouble() ?? 0.0);

        if (jumlah > saldoKas) {
          throw Exception('Saldo kas tidak mencukupi untuk pembayaran ini');
        }

        final catRows = await txn.rawQuery(
          "SELECT id FROM kategori WHERE tipe = 'pengeluaran' AND (nama_kategori LIKE '%Tagihan%' OR nama_kategori LIKE '%Lain%') ORDER BY id ASC LIMIT 1",
        );
        final fallbackCatRows = catRows.isEmpty
            ? await txn.rawQuery("SELECT id FROM kategori WHERE tipe = 'pengeluaran' ORDER BY id ASC LIMIT 1")
            : catRows;
        final catId = fallbackCatRows.isNotEmpty ? (fallbackCatRows.first['id'] as int) : 8;

        final label = akun.isKartuKredit ? 'Kartu Kredit' : 'Paylater';
        final ketTx = 'Bayar $label (${akun.namaAkun}): ${(keterangan == null || keterangan.trim().isEmpty) ? 'Pembayaran Tagihan' : keterangan.trim()}';

        await txn.insert('transaksi', {
          'tanggal': tanggal,
          'tipe': 'pengeluaran',
          'id_kategori': catId,
          'jumlah': jumlah,
          'keterangan': ketTx,
        });
      }

      final newTerpakai = (akun.limitTerpakai - jumlah).clamp(0.0, double.infinity);
      await txn.update(
        'kredit_paylater',
        {'limit_terpakai': newTerpakai},
        where: 'id = ?',
        whereArgs: [idKredit],
      );

      await txn.insert('riwayat_kredit', {
        'id_kredit': idKredit,
        'tipe_aksi': 'bayar',
        'jumlah': jumlah,
        'limit_sebelum': akun.totalLimit,
        'limit_sesudah': akun.totalLimit,
        'tanggal': tanggal,
        'keterangan': (keterangan == null || keterangan.trim().isEmpty) ? 'Pembayaran Tagihan' : keterangan.trim(),
      });
    });
  }

  Future<void> updateCreditLimit({
    required int idKredit,
    required String namaAkun,
    required String tipe,
    required double totalLimitBaru,
    required int jatuhTempoHari,
    String? keterangan,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('kredit_paylater', where: 'id = ?', whereArgs: [idKredit]);
      if (rows.isEmpty) throw Exception('Akun tidak ditemukan');
      final akun = CreditModel.fromMap(rows.first);

      if (totalLimitBaru < akun.limitTerpakai) {
        throw Exception('Total limit baru tidak boleh lebih kecil dari nominal terpakai');
      }

      await txn.update(
        'kredit_paylater',
        {
          'nama_akun': namaAkun.trim(),
          'tipe': tipe,
          'total_limit': totalLimitBaru,
          'jatuh_tempo_hari': jatuhTempoHari,
          'keterangan': keterangan?.trim(),
        },
        where: 'id = ?',
        whereArgs: [idKredit],
      );

      if ((totalLimitBaru - akun.totalLimit).abs() > 0.01) {
        final diff = (totalLimitBaru - akun.totalLimit).abs();
        final ket = totalLimitBaru > akun.totalLimit
            ? 'Kenaikan limit menjadi ${totalLimitBaru.toStringAsFixed(0)}'
            : 'Penurunan limit menjadi ${totalLimitBaru.toStringAsFixed(0)}';
        await txn.insert('riwayat_kredit', {
          'id_kredit': idKredit,
          'tipe_aksi': 'edit_limit',
          'jumlah': diff,
          'limit_sebelum': akun.totalLimit,
          'limit_sesudah': totalLimitBaru,
          'tanggal': DateTime.now().toIso8601String().substring(0, 10),
          'keterangan': ket,
        });
      }
    });
  }

  Future<void> deleteCredit(int idKredit) async {
    final db = await database;
    await db.delete('riwayat_kredit', where: 'id_kredit = ?', whereArgs: [idKredit]);
    await db.delete('kredit_paylater', where: 'id = ?', whereArgs: [idKredit]);
  }

  Future<void> deleteCreditHistoryItem(int historyId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('riwayat_kredit', where: 'id = ?', whereArgs: [historyId]);
      if (rows.isNotEmpty) {
        final h = rows.first;
        final idKredit = h['id_kredit'] as int;
        final tipeAksi = (h['tipe_aksi'] ?? '').toString();
        final jumlah = (h['jumlah'] as num?)?.toDouble() ?? 0.0;
        final tanggal = (h['tanggal'] ?? '').toString();

        final kreditRows = await txn.query('kredit_paylater', where: 'id = ?', whereArgs: [idKredit]);
        if (kreditRows.isNotEmpty && jumlah > 0) {
          final akun = CreditModel.fromMap(kreditRows.first);
          if (tipeAksi == 'bayar') {
            // Hapus transaksi pembayaran terkait bila masih ada di tabel transaksi
            final txRows = await txn.rawQuery(
              '''
              SELECT id FROM transaksi
              WHERE tipe = 'pengeluaran'
                AND ABS(jumlah - ?) < 0.01
                AND LOWER(COALESCE(keterangan, '')) LIKE ?
              ORDER BY CASE WHEN tanggal = ? THEN 0 ELSE 1 END, id DESC
              LIMIT 1
              ''',
              [jumlah, '%(${akun.namaAkun.toLowerCase()})%', tanggal],
            );
            if (txRows.isNotEmpty) {
              await txn.delete('transaksi', where: 'id = ?', whereArgs: [txRows.first['id']]);
            }
            // Kembalikan limit terpakai (hutang kartu naik lagi)
            final restored = (akun.limitTerpakai + jumlah).clamp(0.0, akun.totalLimit);
            await txn.update('kredit_paylater', {'limit_terpakai': restored}, where: 'id = ?', whereArgs: [idKredit]);
          } else if (tipeAksi == 'pakai') {
            // Batalkan pemakaian (hutang kartu berkurang)
            final reduced = (akun.limitTerpakai - jumlah).clamp(0.0, akun.totalLimit);
            await txn.update('kredit_paylater', {'limit_terpakai': reduced}, where: 'id = ?', whereArgs: [idKredit]);
          }
        }
      }
      await txn.delete('riwayat_kredit', where: 'id = ?', whereArgs: [historyId]);
    });
  }

  Future<List<CreditHistoryModel>> getCreditHistory({int? idKredit}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT r.*, k.nama_akun
      FROM riwayat_kredit r
      JOIN kredit_paylater k ON r.id_kredit = k.id
      ${idKredit != null ? 'WHERE r.id_kredit = ?' : ''}
      ORDER BY r.tanggal DESC, r.id DESC
      LIMIT 100
    ''', idKredit != null ? [idKredit] : null);
    return rows.map((e) => CreditHistoryModel.fromMap(e)).toList();
  }

  // ==================== ANGGARAN BULANAN (BUDGETING) ====================
  Future<void> _ensureBudgetTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS anggaran_bulanan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_kategori INTEGER NOT NULL UNIQUE,
        batas_nominal REAL NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<Map<int, double>> getBudgets() async {
    final db = await database;
    await _ensureBudgetTable(db);
    final rows = await db.query('anggaran_bulanan');
    final map = <int, double>{};
    for (final r in rows) {
      final catId = r['id_kategori'] as int?;
      final limit = (r['batas_nominal'] as num?)?.toDouble() ?? 0.0;
      if (catId != null && limit > 0) {
        map[catId] = limit;
      }
    }
    return map;
  }

  Future<void> upsertBudget(int categoryId, double limit) async {
    final db = await database;
    await _ensureBudgetTable(db);
    if (limit <= 0) {
      await db.delete('anggaran_bulanan', where: 'id_kategori = ?', whereArgs: [categoryId]);
      return;
    }
    await db.insert(
      'anggaran_bulanan',
      {'id_kategori': categoryId, 'batas_nominal': limit},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(int categoryId) async {
    final db = await database;
    await _ensureBudgetTable(db);
    await db.delete('anggaran_bulanan', where: 'id_kategori = ?', whereArgs: [categoryId]);
  }
}
