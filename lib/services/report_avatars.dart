import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image/image.dart' as img;
import 'database_service.dart';

/// Re-encode only local cache hits. No network requests, paths or source EXIF.
abstract final class ReportAvatars {
  static Future<Uint8List?> _cached(String key) async {
    final hit = await CachedNetworkImageProvider.defaultCacheManager
        .getFileFromCache(key);
    if (hit == null || await hit.file.length() > 4194304) return null;
    return hit.file.readAsBytes();
  }

  static String? _thumbnail(Uint8List bytes) {
    try {
      final decoder = img.findDecoderForData(bytes);
      final info = decoder?.startDecode(bytes);
      if (info == null || info.width * info.height > 8000000) return null;
      final source = decoder!.decodeFrame(0);
      if (source == null) return null;
      final square = img.copyResizeCropSquare(
        img.bakeOrientation(source),
        size: 96,
      );
      final clean = img.Image(width: 96, height: 96);
      img.compositeImage(clean, square);
      return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(clean, quality: 86))}';
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String>> load(
    DatabaseService db,
    List<String> ids, {
    Future<Uint8List?> Function(String) lookup = _cached,
  }) async {
    final result = <String, String>{};
    final cache = <String, String?>{};
    for (var i = 0; i < ids.length; i += 200) {
      final batch = ids.skip(i).take(200).toList();
      Map<String, String> keys;
      try {
        keys = await db.getAvatarUrls(batch);
      } catch (_) {
        continue;
      }
      for (final id in batch) {
        final key = keys[id]?.trim();
        if (id.isEmpty || key == null || key.isEmpty) continue;
        try {
          if (!cache.containsKey(key)) {
            final bytes = await lookup(key);
            cache[key] = bytes == null
                ? null
                : await Isolate.run(() => _thumbnail(bytes));
          }
          final uri = cache[key];
          if (uri != null) result[id] = uri;
        } catch (_) {
          cache[key] = null;
        }
      }
    }
    return result;
  }
}
