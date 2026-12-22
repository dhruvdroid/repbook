import 'dart:io';
import 'dart:convert';

import 'domain.dart';

class Store {
  final Directory directory;
  Store(this.directory);
  File file(String suffix) => File('${directory.path}/repbook$suffix.json');
  Future<void> _atomic(File target, String value) async {
    final temp = File('${target.path}.new');
    await temp.writeAsString(value, flush: true);
    await temp.rename(target.path);
  }

  Future<({Book book, String? notice})> load() async {
    await directory.create(recursive: true);
    var damaged = false;
    for (final suffix in ['', '.previous', '.before-import']) {
      final f = file(suffix);
      if (!await f.exists()) continue;
      try {
        final raw = utf8.decode(await f.readAsBytes());
        final book = Book.parse(raw);
        if (suffix.isNotEmpty) {
          final primary = file('');
          if (await primary.exists()) {
            await primary.copy(
              '${primary.path}.damaged-${DateTime.now().microsecondsSinceEpoch}',
            );
          }
          await _atomic(primary, raw);
        }
        return (
          book: book,
          notice: suffix.isEmpty
              ? null
              : 'Recovered a backup. Check your latest entries.',
        );
      } on UnsupportedLogVersion {
        rethrow;
      } on FormatException {
        damaged = true;
      }
    }
    if (damaged) {
      throw const FormatException(
        'No readable copy of the log. Existing data preserved.',
      );
    }
    return (book: Book.initial(), notice: null);
  }

  // Queue immutable snapshots so rapid ticks cannot race a slower previous write.
  Future<void> _tail = Future.value();
  Future<void> flush() => _tail;
  Future<void> write(String raw, {String? beforeImport}) {
    final save = _tail.then((_) async {
      Book.parse(raw);
      final primary = file('');
      if (beforeImport != null) {
        Book.parse(beforeImport);
        await _atomic(file('.before-import'), beforeImport);
      }
      if (await primary.exists()) {
        final old = await primary.readAsString();
        Book.parse(old);
        await _atomic(file('.previous'), old);
      }
      await _atomic(primary, raw);
    });
    _tail = save.catchError((Object _) {});
    return save;
  }

  Future<Book?> backup(String suffix) async {
    await flush();
    final f = file(suffix);
    if (!await f.exists()) return null;
    return Book.parse(await f.readAsString());
  }
}
