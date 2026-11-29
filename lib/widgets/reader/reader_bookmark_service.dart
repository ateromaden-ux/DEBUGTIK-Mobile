import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan set nomor halaman yang di-bookmark per attachment (ID).
/// Data persisted ke SharedPreferences dengan key `bookmark_<attachmentId>`.
class ReaderBookmarkService {
  static const String _prefix = 'bookmark_';

  /// Ambil semua halaman yang sudah di-bookmark untuk [attachmentId].
  static Future<Set<int>> getBookmarks(int attachmentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('$_prefix$attachmentId') ?? [];
    return raw.map((s) => int.tryParse(s) ?? -1).where((n) => n > 0).toSet();
  }

  /// Toggle bookmark pada [page]. Mengembalikan `true` jika sekarang aktif.
  static Future<bool> toggle(int attachmentId, int page) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefix$attachmentId';
    final raw = prefs.getStringList(key) ?? [];
    final set = raw.map((s) => int.tryParse(s) ?? -1).where((n) => n > 0).toSet();

    final added = !set.contains(page);
    if (added) {
      set.add(page);
    } else {
      set.remove(page);
    }

    await prefs.setStringList(key, set.map((n) => '$n').toList());

    // Haptic feedback ringan
    await HapticFeedback.lightImpact();

    return added;
  }

  /// Cek apakah [page] sudah di-bookmark.
  static Future<bool> isBookmarked(int attachmentId, int page) async {
    final bookmarks = await getBookmarks(attachmentId);
    return bookmarks.contains(page);
  }
}
