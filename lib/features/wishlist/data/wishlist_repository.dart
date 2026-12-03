import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../auth/auth_repository.dart';
import '../models/wishlist_models.dart';

/// Menyimpan daftar negara favorit dan catatan perjalanan per akun.
///
/// Menggunakan [SharedPreferences] sebagai cache instan (bekerja di Android,
/// iOS, maupun Web/Chrome serta mode offline), dan melakukan sinkronisasi ke
/// Supabase melalui Edge Function `auth` (`wishlist_list`, `wishlist_save`,
/// `wishlist_remove`) saat sesi online tersedia.
class WishlistRepository extends ChangeNotifier {
  WishlistRepository(this._auth);

  final AuthRepository _auth;

  final Map<String, WishlistItem> _items = {};
  String? _loadedUserId;
  bool _loading = false;

  String get _userId => _auth.currentUser?.id ?? 'guest';
  String _prefsKey(String userId) => 'wandergeo_wishlist_$userId';

  bool get loading => _loading;
  int get count => _items.length;

  /// Urut dari yang paling baru diperbarui.
  List<WishlistItem> get items {
    final list = _items.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  bool isFavorite(String countryCode) =>
      _items.containsKey(countryCode.toUpperCase());

  WishlistItem? itemFor(String countryCode) =>
      _items[countryCode.toUpperCase()];

  String noteFor(String countryCode) => itemFor(countryCode)?.note ?? '';

  /// Memuat cache lokal lalu menyinkronkan dari server bila online.
  Future<void> ensureLoaded({bool force = false}) async {
    final uid = _userId;
    if (!force && _loadedUserId == uid) return;
    _loadedUserId = uid;
    _loading = true;
    notifyListeners();

    await _readLocal(uid);
    notifyListeners();

    if (!AppConfig.useMock && _auth.session != null) {
      final r = await _auth.authed('wishlist_list', const {});
      final raw = r.data?['items'];
      if (r.ok && raw is List) {
        final serverMap = <String, WishlistItem>{};
        for (final entry in raw) {
          if (entry is Map) {
            final item =
                WishlistItem.fromJson(Map<String, dynamic>.from(entry));
            if (item.countryCode.isNotEmpty) {
              serverMap[item.countryCode] = item;
            }
          }
        }
        // Gabungkan catatan lokal yang belum tersinkron bila server masih kosong.
        if (serverMap.isNotEmpty || _items.isEmpty) {
          _items
            ..clear()
            ..addAll(serverMap);
          await _writeLocal(uid);
        }
      }
    }

    _loading = false;
    notifyListeners();
  }

  /// Menambah atau menghapus negara dari daftar favorit.
  /// Mengembalikan `true` bila negara menjadi favorit, `false` bila dihapus.
  Future<bool> toggleFavorite(String countryCode) async {
    final code = countryCode.toUpperCase();
    await ensureLoaded();
    if (_items.containsKey(code)) {
      await remove(code);
      return false;
    }
    final now = DateTime.now();
    _items[code] = WishlistItem(
      countryCode: code,
      note: '',
      createdAt: now,
      updatedAt: now,
    );
    notifyListeners();
    await _writeLocal(_userId);
    await _syncSave(code, '');
    return true;
  }

  /// Menyimpan atau memperbarui catatan perjalanan (otomatis menandai favorit).
  Future<void> saveNote(String countryCode, String note) async {
    final code = countryCode.toUpperCase();
    await ensureLoaded();
    final trimmed = note.trim();
    final clipped = trimmed.length > 500 ? trimmed.substring(0, 500) : trimmed;
    final now = DateTime.now();
    final prev = _items[code];
    _items[code] = WishlistItem(
      countryCode: code,
      note: clipped,
      createdAt: prev?.createdAt ?? now,
      updatedAt: now,
    );
    notifyListeners();
    await _writeLocal(_userId);
    await _syncSave(code, clipped);
  }

  Future<void> remove(String countryCode) async {
    final code = countryCode.toUpperCase();
    await ensureLoaded();
    if (_items.remove(code) == null) return;
    notifyListeners();
    await _writeLocal(_userId);
    if (!AppConfig.useMock && _auth.session != null) {
      await _auth.authed('wishlist_remove', {'country_code': code});
    }
  }

  Future<void> _syncSave(String code, String note) async {
    if (AppConfig.useMock || _auth.session == null) return;
    await _auth.authed('wishlist_save', {
      'country_code': code,
      'note': note,
    });
  }

  Future<void> _readLocal(String uid) async {
    _items.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey(uid));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final entry in decoded) {
        if (entry is Map) {
          final item = WishlistItem.fromJson(Map<String, dynamic>.from(entry));
          if (item.countryCode.isNotEmpty) {
            _items[item.countryCode] = item;
          }
        }
      }
    } catch (_) {
      // Abaikan cache rusak; akan diperbarui saat sinkronisasi.
    }
  }

  Future<void> _writeLocal(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode([for (final i in _items.values) i.toJson()]);
      await prefs.setString(_prefsKey(uid), encoded);
    } catch (_) {
      // Gagal menulis cache tidak boleh menghentikan UI.
    }
  }
}
