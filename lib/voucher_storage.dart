// lib/voucher_storage.dart
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'models.dart';

class VoucherStorage {
  static Directory? _rootDir;

  static Future<Directory> _ensureRootDir() async {
    if (_rootDir != null) return _rootDir!;
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}/KasenengwaVoucherSystem');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    final vouchersDir = Directory('${root.path}/vouchers');
    if (!await vouchersDir.exists()) {
      await vouchersDir.create(recursive: true);
    }
    _rootDir = root;
    return root;
  }

  static Future<Directory> _vouchersDir() async {
    final root = await _ensureRootDir();
    return Directory('${root.path}/vouchers');
  }

  /// Expose vouchers directory so UI can open it in Explorer
  static Future<Directory> vouchersDirectory() async {
    return _vouchersDir();
  }

  static Future<String> saveVoucher(Voucher voucher) async {
    final dir = await _vouchersDir();
    final id = voucher.voucherNo.isEmpty
        ? 'voucher-${DateTime.now().millisecondsSinceEpoch}'
        : voucher.voucherNo;
    final file = File('${dir.path}/$id.json');
    await file.writeAsString(jsonEncode(voucher.toJson()), flush: true);
    return file.path;
  }

  static Future<List<Voucher>> loadAll() async {
    final dir = await _vouchersDir();
    final list = <Voucher>[];
    if (!await dir.exists()) return list;
    final files = dir.listSync().whereType<File>();
    for (final f in files) {
      if (f.path.endsWith('.json')) {
        try {
          final txt = await f.readAsString();
          final jsonMap = jsonDecode(txt) as Map<String, dynamic>;
          list.add(Voucher.fromJson(jsonMap));
        } catch (_) {
          // ignore corrupted files
        }
      }
    }
    return list;
  }

  static Future<void> deleteVoucher(String voucherNo) async {
    final dir = await _vouchersDir();
    final file = File('${dir.path}/$voucherNo.json');
    if (await file.exists()) {
      await file.delete();
    } else {
      throw Exception('Voucher not found');
    }
  }
}
