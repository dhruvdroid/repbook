import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repbook/catalog.dart';
import 'package:repbook/domain.dart';
import 'package:repbook/storage.dart';

void main() {
  final monday = DateTime(2026, 12, 28);
  test('catalog parity and controlled number formatting', () {
    expect(foods.length, 20);
    expect(routines.values.expand((m) => m).length, 15);
    expect(number(0), '0');
    expect(number(100), '100');
    expect(number(3.50), '3.5');
    expect(number(null), '—');
  });
  test('evening baseline stays separate from morning samples', () {
    final b = Book.initial();
    b.edit(shift(monday, -1))
      ..weight = 75
      ..evening = true;
    expect(b.week(shift(monday, -1)).weight, isNull);
    expect(b.readings(monday), isEmpty);
    b.edit(monday).weight = 90;
    b.edit(shift(monday, 1)).weight = 88;
    b.edit(shift(monday, 2))
      ..weight = 100
      ..evening = true;
    expect(b.week(monday).weight, 89);
    expect(b.readings(shift(monday, 1)).length, 2);
  });
  test(
    'travel counts but does not advance gym rotation over year boundary',
    () {
      final b = Book();
      final travel = shift(monday, 2), jan = shift(monday, 4);
      expect(weekOf(jan).first, monday);
      expect(b.next(monday), 'A');
      b.edit(monday)
        ..checkSet('A', 0, true)
        ..finished = true;
      b.edit(travel)
        ..checkSet('Travel', 9, true)
        ..finished = true;
      expect(b.week(jan).lifts, 2);
      expect(b.next(jan), 'B');
      expect(b.last(jan, type: 'Travel'), b.read(travel));
      b.edit(jan)
        ..checkSet('B', 0, true)
        ..finished = true;
      expect(b.next(shift(jan, 2)), 'A');
      b.edit(jan).checkSet('B', 0, false);
      expect(b.week(jan).lifts, 2);
      expect(b.next(shift(jan, 2)), 'B');
      expect(b.week(shift(jan, 3)).lifts, 0);
    },
  );
  test(
    'web imports keep food totals, fractional quantity, partial sets and notes',
    () {
      final b = Book.parse(
        jsonEncode({
          'cal': 2200,
          'pro': 150,
          'days': {
            keyOf(monday): {
              'type': 'A',
              'sets': {
                '0': {'done': true, 'reps': '12', 'kg': '10.5'},
                '1': {'reps': ''},
              },
              'note': 'good',
              'weight': '92.3',
              'evening': true,
              'meals': [
                {'title': 'Roti', 'qty': 2, 'c': 210, 'p': 7},
              ],
            },
          },
        }),
      );
      expect(b.read(monday).calories, 210);
      expect(b.week(monday).energy, isNull);
      b.edit(monday).complete = true;
      b.edit(shift(monday, 1)).meals.add(const Meal('Rice', .5, 97.5, 2));
      final restored = Book.parse(b.encode());
      expect(restored.week(monday).protein, 7);
      expect(restored.week(monday).weight, isNull);
      expect(restored.read(monday).sets[0]?.kg, 10.5);
      expect(restored.read(monday).sets[1]?.reps, isNull);
      expect(restored.read(monday).note, 'good');
      expect(restored.read(monday).count, 1);
      expect(restored.read(shift(monday, 1)).meals.single.qty, .5);
      expect(restored.toJson(), b.toJson());
      restored.edit(monday).removeFood(0);
      expect(restored.week(monday).energy, isNull);
    },
  );
  test('invalid imports are rejected before committing', () {
    for (final raw in [
      '{}',
      '{"plans":{}}',
      '{"version":42,"cal":2200,"pro":150,"days":{}}',
      '{"cal":2200,"pro":150,"days":{"2026-02-31":{}}}',
      for (final d in [
        {'minutes': -1},
        {
          'sets': {'11': {}},
        },
        {'type': 'Z'},
        {'weight': 'NaN'},
        {'finished': true},
        {'complete': true},
        {'waist': '0'},
        {
          'meals': [
            {'title': 'x', 'c': 1, 'p': 1, 'qty': 0},
          ],
        },
      ])
        jsonEncode({
          'cal': 2200,
          'pro': 150,
          'days': {keyOf(monday): d},
        }),
    ]) {
      expect(() => Book.parse(raw), throwsFormatException, reason: raw);
    }
  });
  group('disk', () {
    late Directory dir;
    late Store store;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('repbook-');
      store = Store(dir);
      await store.load();
    });
    tearDown(() async {
      await dir.delete(recursive: true);
    });
    test('rapid writes, interruption, recovery and import undo', () async {
      final b = Book.initial();
      final jobs = <Future<void>>[];
      for (int i = 1; i <= 18; i++) {
        b.edit(monday).steps = i;
        jobs.add(store.write(b.encode()));
      }
      await Future.wait(jobs);
      final path = store.file('');
      await File('${path.path}.new').writeAsString('{');
      expect((await Store(dir).load()).book.read(monday).steps, 18);
      expect((await store.backup('.previous'))!.read(monday).steps, 17);
      await store.write(Book().encode(), beforeImport: b.encode());
      expect((await store.backup('.before-import'))!.read(monday).steps, 18);
      await path.writeAsString('{');
      final result = await store.load();
      expect(result.notice, isNotNull);
      expect(result.book.read(monday).steps, 18);
      expect(Book.parse(await path.readAsString()).read(monday).steps, 18);
    });
    test('bad data cannot silently reset the log', () async {
      await store.file('').writeAsString('unreadable');
      await expectLater(store.load(), throwsFormatException);
      await expectLater(store.write(Book().encode()), throwsFormatException);
      expect(await store.file('').readAsString(), 'unreadable');
    });

    test('truncated UTF-8 recovers from previous save', () async {
      final previous = Book()..edit(monday).steps = 1234;
      await store.write(previous.encode());
      await store.write(Book().encode());
      await store.file('').writeAsBytes([0x7b, 0xc3]);
      final loaded = await store.load();
      expect(loaded.notice, isNotNull);
      expect(loaded.book.read(monday).steps, 1234);
    });
    test(
      'unsupported newer primary must survive an attempted downgrade',
      () async {
        await store.write(Book.initial().encode());
        await store.write(Book().encode());
        const future = '{"version":2,"pro":150,"cal":2200,"days":{}}';
        await store.file('').writeAsString(future);
        await expectLater(store.load(), throwsA(isA<UnsupportedLogVersion>()));
        expect(await store.file('').readAsString(), future);
      },
    );
  });
}
