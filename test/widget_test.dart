import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repbook/domain.dart';
import 'package:repbook/main.dart';
import 'package:repbook/storage.dart';

class MemoryStore extends Store {
  MemoryStore() : super(Directory('unused'));
  String data = Book.initial().encode();
  Book get current => Book.parse(data);
  @override
  Future<({Book book, String? notice})> load() async =>
      (book: current, notice: null);
  @override
  Future<void> write(String raw, {String? beforeImport}) async {
    Book.parse(raw);
    data = raw;
  }
}

class SlowStore extends MemoryStore {
  final gate = Completer<void>();
  bool fail = false;
  @override
  Future<Book?> backup(String suffix) async => Book(cal: 2300);
  @override
  Future<void> write(String raw, {String? beforeImport}) async {
    if (fail) throw const FileSystemException('disk full');
    if (beforeImport != null) await gate.future;
    await super.write(raw, beforeImport: beforeImport);
  }
}

void main() {
  const roboto = String.fromEnvironment('ROBOTO_DIR');
  if (roboto.isNotEmpty) {
    setUpAll(() async {
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
        loader.addFont(
          File('$roboto/Roboto-$weight.ttf')
              .readAsBytes()
              .then((v) => ByteData.sublistView(v)),
        );
      }
      await loader.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
  }
  final day = DateTime(2026, 12, 21);
  final boundary = GlobalKey();
  Future<MemoryStore> start(
    WidgetTester t, {
    double width = 390,
    double scale = 1,
    MemoryStore? store,
    DateTime Function()? clock,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, 844);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final data = store ?? MemoryStore();
    await t.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: Repbook(store: data, clock: clock ?? () => day),
      ),
    );
    await t.pumpAndSettle();
    return data;
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.pumpAndSettle();
    await t.tap(f.first);
    await t.pumpAndSettle();
  }

  Future<void> capture(WidgetTester t, String name) async {
    const dir = String.fromEnvironment('CAPTURE_DIR');
    if (dir.isEmpty) return;
    final target =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await target.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('overview, training, food, progress tabs render offline', (
    t,
  ) async {
    await start(t);
    expect(find.text('Your day'), findsOneWidget);
    await capture(t, 'overview');
    for (final s in ['Training', 'Nutrition', 'Progress']) {
      await tap(t, find.text(s).last);
      await capture(t, s);
    }
  });
  testWidgets('narrow device and large fonts keep main flows visible', (
    t,
  ) async {
    await start(t, width: 320, scale: 1.5);
    for (final s in ['Training', 'Nutrition', 'Progress', 'Overview']) {
      await tap(t, find.text(s).last);
    }
  });
  testWidgets('set progress survives restart and switching can be cancelled', (
    t,
  ) async {
    final store = await start(t);
    await tap(t, find.text('Start workout'));
    await t.scrollUntilVisible(
      find.byTooltip('Complete Leg press Set 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, find.byTooltip('Complete Leg press Set 1'));
    expect(store.current.read(day).count, 1);
    await t.scrollUntilVisible(
      find.text('Travel'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, find.text('Travel'));
    await tap(t, find.text('Cancel'));
    expect(store.current.read(day).type, 'A');
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await start(t, store: store);
    await tap(t, find.text('Resume workout'));
    await t.scrollUntilVisible(
      find.byTooltip('Uncheck Leg press Set 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byTooltip('Uncheck Leg press Set 1'), findsOneWidget);
    final finish = find.textContaining('Finish short workout');
    await t.scrollUntilVisible(
      finish,
      450,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, finish);
    expect(store.current.week(day).lifts, 1);
    expect(find.text('Review workout'), findsOneWidget);
  });
  testWidgets('edit check-in, save values and navigate dates', (t) async {
    final store = await start(t);
    await tap(t, find.byTooltip('Check in'));
    await t.enterText(find.byType(TextFormField).first, '91.25');
    await tap(t, find.text('Save check-in'));
    expect(store.current.week(day).weight, 91.25);
    await tap(t, find.byTooltip('Previous week'));
    expect(find.text('Today'), findsOneWidget);
    await tap(t, find.text('Today'));
    expect(find.text('Your day'), findsOneWidget);
  });
  testWidgets('serving arithmetic, meal completion and reopening', (t) async {
    final store = await start(t);
    await tap(t, find.text('Nutrition').last);
    await tap(t, find.text('Log food'));
    await tap(t, find.byType(DropdownButtonFormField<int>));
    await tap(t, find.textContaining('Roti ·').last);
    await t.enterText(find.byType(TextFormField).at(1), '2');
    await t.pumpAndSettle();
    expect(find.text('210 kcal · 7 g protein'), findsOneWidget);
    await tap(t, find.text('Save food'));
    expect(store.current.week(day).energy, isNull);
    await tap(t, find.text('Mark food log complete'));
    expect(store.current.week(day).energy, 210);
    await tap(t, find.text('Reopen food log'));
    expect(store.current.week(day).energy, isNull);
  });

  testWidgets('a pending restore blocks all edits until the new log commits', (
    t,
  ) async {
    final store = SlowStore();
    await start(t, store: store);
    await tap(t, find.byTooltip('Targets and data'));
    await tap(t, find.text('Restore previous save'));
    await t.tap(find.text('Replace'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byTooltip('Targets and data'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(store.current.cal, 2200);
    store.gate.complete();
    await t.pumpAndSettle();
    expect(store.current.cal, 2300);
    expect(find.textContaining('2300 kcal'), findsOneWidget);
  });
  testWidgets('title edits preserve fractional servings and exact totals', (
    t,
  ) async {
    final store = MemoryStore();
    final b = store.current;
    b.edit(day).meals.add(const Meal('Small portion', .125, 50, 1.25));
    store.data = b.encode();
    await start(t, store: store);
    await tap(t, find.text('Nutrition').last);
    await tap(t, find.byTooltip('Edit Small portion'));
    await t.enterText(find.byType(TextFormField).first, 'Changed title');
    await tap(t, find.text('Save food'));
    final m = store.current.read(day).meals.single;
    expect(m.title, 'Changed title');
    expect(m.qty, .125);
    expect(m.c, 50);
    expect(m.p, 1.25);
  });
  testWidgets('imported sets stay attached to their exercise overnight', (
    t,
  ) async {
    var time = DateTime(2026, 12, 21, 23, 59, 58);
    final store = MemoryStore();
    final b = store.current;
    b.edit(shift(day, 1)).checkSet('A', 0, true);
    store.data = b.encode();
    await start(t, store: store, clock: () => time);
    await tap(t, find.text('22'));
    await tap(t, find.text('Training').last);
    expect(find.textContaining('Plan preview'), findsOneWidget);
    expect(
      t
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Travel'))
          .onSelected,
      isNull,
    );
    time = shift(day, 1);
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.textContaining('Plan preview'), findsNothing);
    final checked = find.byTooltip('Uncheck Leg press Set 1');
    await t.scrollUntilVisible(
      checked,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, find.byTooltip('Complete Leg press Set 2'));
    expect(store.current.read(time).count, 2);
    expect(store.current.read(time).type, 'A');
  });
  testWidgets(
    'failed workout write keeps retry visible and avoids false success',
    (t) async {
      final store = SlowStore();
      final b = store.current;
      b.edit(day).checkSet('A', 0, true);
      store.data = b.encode();
      await start(t, store: store);
      await tap(t, find.text('Resume workout'));
      final finish = find.textContaining('Finish short workout');
      await t.scrollUntilVisible(
        finish,
        450,
        scrollable: find.byType(Scrollable).first,
      );
      store.fail = true;
      await tap(t, finish);
      expect(find.text('Workout recorded'), findsNothing);
      expect(find.text('Unsaved changes'), findsOneWidget);
      expect(store.current.read(day).finished, isFalse);
      store.fail = false;
      await tap(t, find.text('Retry'));
      expect(find.text('Unsaved changes'), findsNothing);
      expect(store.current.read(day).finished, isTrue);
    },
  );
}
