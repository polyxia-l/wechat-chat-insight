import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:echotrace/services/database_service.dart';
import 'package:echotrace/services/group_html.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/services/report_avatars.dart';
import 'package:echotrace/services/report_config.dart';

class Contacts implements DatabaseService {
  @override
  Future<Map<String, String>> getAvatarUrls(List<String> ids) async => {
    for (final id in ids)
      if (id != 'missing') id: id == 'same' ? 'a' : id,
  };
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'offline cache, invalid files, identity joins and thumbnail reuse',
    () async {
      final ids = [
        'a',
        'b',
        'same',
        'anonymous',
        'missing',
        'broken',
        'unreadable',
      ];
      var reads = 0;
      final photos = await ReportAvatars.load(
        Contacts(),
        ids,
        lookup: (key) async {
          if (key == 'unreadable') throw StateError('read');
          if (key == 'broken') return Uint8List(4);
          if (key == 'a') reads++;
          final photo = img.Image(width: 40, height: 20);
          img.fill(photo, color: img.ColorRgb8(key == 'a' ? 230 : 0, 80, 150));
          return img.encodePng(photo);
        },
      );
      expect(reads, 1);
      expect(photos.keys, ids.take(4));
      expect(photos['a'], isNot(photos['b']));
      expect(
        img.decodeJpg(base64Decode(photos['a']!.split(',').last))!.width,
        96,
      );
      final c = ReportConfig(modules: [YearModule.ranking]);
      final y = c.engine('test@chatroom', 2024, {});
      for (final (i, id) in ids.indexed) {
        y.members[id] = ids.length - i;
        y.total += ids.length - i;
      }
      for (final list in y.buckets.values) {
        list[0] = y.total;
      }
      final doc = GroupHtml.document(c, y, '测试', {
        for (final id in ids) id: id == 'anonymous' ? '匿名成员' : '同名',
      }, avatars: photos);
      final d = doc['sections'][0]['data'];
      expect(d['avatars'], [photos['a'], photos['b']]);
      expect(d['items'].map((e) => e['avatar']), [
        0,
        1,
        0,
        null,
        null,
        null,
        null,
      ]);
      expect(
        (d['items'] as List).cast<Map>().any((e) => e.containsKey('id')),
        false,
      );
    },
  );
}
