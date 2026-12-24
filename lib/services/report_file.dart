import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart'
    show MoveFileEx, MOVEFILE_REPLACE_EXISTING, GetLastError;

/// Publish a completed file on the same volume. With no overwrite permission,
/// a concurrent creator must win rather than lose its file to rename().
Future<void> publishReport(
  File temporary,
  String target,
  bool overwrite,
) async {
  if (Platform.isWindows) {
    using((arena) {
      final source = temporary.path.toNativeUtf16(allocator: arena);
      final destination = target.toNativeUtf16(allocator: arena);
      if (MoveFileEx(
            source,
            destination,
            overwrite ? MOVEFILE_REPLACE_EXISTING : 0,
          ) ==
          0) {
        final code = GetLastError();
        throw FileSystemException('无法保存报告', target, OSError('文件操作失败', code));
      }
    });
  } else {
    if (!overwrite) {
      await File(target).create(exclusive: true);
    }
    await temporary.rename(target);
  }
}
