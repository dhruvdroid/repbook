import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'catalog.dart';
import 'domain.dart';
import 'storage.dart';

part 'overview.dart';
part 'training.dart';
part 'forms.dart';
part 'progress.dart';

const ink = Color(0xff19362f),
    green = Color(0xff247055),
    muted = Color(0xff536b61),
    lime = Color(0xffd6fa80),
    paper = Color(0xfff5f7f4),
    line = Color(0xffdfe8df),
    mint = Color(0xffe7f3e4),
    gold = Color(0xffbd7129);
const gap = SizedBox(height: 12), small = SizedBox(height: 6);
const h1 = TextStyle(
  fontSize: 25,
  fontWeight: FontWeight.w800,
  letterSpacing: -.75,
  color: ink,
);
const h2 = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  letterSpacing: -.45,
  color: ink,
);
const sub = TextStyle(fontSize: 14, color: muted, height: 1.4);
const bold = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink);
const mainTabs = ['Overview', 'Training', 'Nutrition', 'Progress'];
const tabIcons = [
  Icons.dashboard_rounded,
  Icons.fitness_center_rounded,
  Icons.restaurant_rounded,
  Icons.bar_chart_rounded,
];

void main() => runApp(const Repbook());

class Repbook extends StatelessWidget {
  final Store? store;
  final DateTime Function()? clock;
  const Repbook({super.key, this.store, this.clock});
  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: ink,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: paper,
      dividerColor: line,
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: mint,
        height: 74,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: green,
          minimumSize: const Size(48, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: const BorderSide(color: line),
        ),
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Repbook',
      theme: theme.copyWith(
        textTheme: theme.textTheme
            .apply(bodyColor: ink, displayColor: ink)
            .copyWith(
              bodyMedium: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 16,
                height: 1.4,
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
      ),
      home: Journal(store: store, clock: clock),
    );
  }
}

class Journal extends StatefulWidget {
  final Store? store;
  final DateTime Function()? clock;
  const Journal({super.key, this.store, this.clock});
  @override
  State<Journal> createState() => _JournalState();
}

class _JournalState extends State<Journal> with WidgetsBindingObserver {
  late Store store;
  late Book book;
  late DateTime today, date;
  late String routine;
  Timer? midnight;
  int tab = 0, revision = 0;
  bool ready = false, failed = false, savingError = false, importing = false;
  String? notice;
  final scroll = ScrollController();
  Day get log => book.read(date);
  bool get preview => date.isAfter(today);
  DateTime now() => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    today = date = localDay(now());
    load();
    watchDay();
  }

  Future<void> load() async {
    try {
      store = widget.store ?? Store(await getApplicationSupportDirectory());
      final result = await store.load();
      if (!mounted) return;
      setState(() {
        book = result.book;
        routine = book.next(date);
        notice = result.notice;
        ready = true;
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) watchDay();
  }

  void watchDay() {
    midnight?.cancel();
    final time = now(), newDay = localDay(time);
    if (newDay != today) {
      final follow =
          date == today &&
          (!ready || log.type == null || log.finished) &&
          ModalRoute.of(context)?.isCurrent == true;
      final leavingPreview = date.isAfter(today) && !date.isAfter(newDay);
      setState(() {
        today = newDay;
        if (ready && leavingPreview) routine = book.next(date);
        if (follow) {
          date = today;
          if (ready) routine = book.next(date);
        }
      });
    }
    midnight = Timer(
      shift(time, 1).difference(time) + const Duration(seconds: 1),
      watchDay,
    );
  }

  @override
  void dispose() {
    midnight?.cancel();
    scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void update(VoidCallback fn) {
    setState(fn);
  }

  void message(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(s), behavior: SnackBarBehavior.floating),
      );
  }

  void navigate(int index, {DateTime? day, String? plan}) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      tab = index;
      date = day ?? date;
      routine = plan ?? book.next(date);
    });
  }

  Future<bool> change(void Function(Day) action) async {
    if (preview || importing) return false;
    setState(() => action(book.edit(date)));
    return persist();
  }

  Future<bool> persist() async {
    if (importing) return false;
    final id = ++revision;
    try {
      await store.write(book.encode());
      if (mounted && revision == id && savingError) {
        setState(() => savingError = false);
      }
      return mounted && revision == id;
    } catch (_) {
      if (mounted && revision == id) setState(() => savingError = true);
      return false;
    }
  }

  Future<void> replace(Book next) async {
    if (importing) return;
    setState(() => importing = true);
    ++revision;
    try {
      await store.write(next.encode(), beforeImport: book.encode());
      if (!mounted) return;
      setState(() {
        book = next;
        savingError = false;
        notice = 'Log restored. You can undo this in Settings.';
      });
      navigate(0, day: today);
    } catch (_) {
      message('Could not restore. Your current log is unchanged.');
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return Scaffold(
        body: Center(
          child: failed
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Can’t open your journal. Existing files have been preserved.',
                      ),
                      gap,
                      FilledButton(onPressed: load, child: const Text('Retry')),
                    ],
                  ),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    if (importing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Restoring journal'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: paper,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 18,
        title: const Row(
          children: [
            Brand(),
            SizedBox(width: 9),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Repbook', style: h1),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Targets and data',
            onPressed: settings,
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (savingError)
            ListTile(
              title: const Text('Unsaved changes'),
              subtitle: const Text('Keep the app open and retry.'),
              trailing: TextButton(
                onPressed: persist,
                child: const Text('Retry'),
              ),
            ),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => navigate(i),
            destinations: [
              for (int i = 0; i < 4; i++)
                NavigationDestination(
                  icon: Icon(tabIcons[i]),
                  label: mainTabs[i],
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Stack(
              children: [
                ListView(
                  controller: scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                  children: [
                    if (notice != null)
                      ListTile(
                        title: Text(notice!),
                        trailing: IconButton(
                          onPressed: () => setState(() => notice = null),
                          tooltip: 'Dismiss',
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tab == 0
                                    ? (date == today
                                          ? 'Your day'
                                          : 'Daily overview')
                                    : mainTabs[tab],
                                style: h1,
                              ),
                              Text(
                                '${names[date.weekday - 1]}, ${label(date)} ${date.year}',
                                style: sub,
                              ),
                            ],
                          ),
                        ),
                        if (date != today)
                          TextButton(
                            onPressed: () => navigate(tab, day: today),
                            child: const Text('Today'),
                          )
                        else
                          IconButton.filled(
                            tooltip: 'Check in',
                            onPressed: checkIn,
                            icon: const Icon(Icons.add_rounded),
                          ),
                      ],
                    ),
                    gap,
                    calendar(),
                    gap,
                    if (preview)
                      panel([
                        const Text(
                          'Plan preview · Logging opens on this date.',
                          style: sub,
                        ),
                      ], color: mint),
                    ...switch (tab) {
                      1 => training(),
                      2 => nutrition(),
                      3 => progress(),
                      _ => overview(),
                    },
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget calendar() {
    final week = weekOf(date);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        border: Border.all(color: line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: () => navigate(tab, day: shift(date, -7)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${label(week.first)} – ${label(week.last)}',
                  textAlign: TextAlign.center,
                  style: bold,
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: week.last.isBefore(today)
                    ? () => navigate(tab, day: shift(date, 7))
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (ctx, c) {
              final width = math.max(48.0, c.maxWidth / 7);
              final strip = Row(
                children: [
                  for (final d in week)
                    Semantics(
                      selected: d == date,
                      label:
                          '${label(d)} ${d.year}${d == today ? ", today" : ""}${book.read(d).finished ? ", lifted" : ""}',
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => navigate(tab, day: d),
                        child: Container(
                          width: width,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: d == date
                                ? ink
                                : d == today
                                ? mint
                                : null,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                names[d.weekday - 1][0],
                                style: TextStyle(
                                  fontSize: 13,
                                  color: d == date ? Colors.white70 : muted,
                                ),
                              ),
                              FittedBox(
                                child: Text(
                                  '${d.day}',
                                  style: bold.copyWith(
                                    color: d == date ? Colors.white : ink,
                                  ),
                                ),
                              ),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: book.read(d).finished
                                      ? (d == date ? lime : green)
                                      : Colors.transparent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: date.weekday > 4,
                child: strip,
              );
            },
          ),
          small,
        ],
      ),
    );
  }
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Transform(
      transform: Matrix4.skewX(-.42),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final h in [15.0, 15.0, 9.0])
            Container(
              width: 4,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1.2),
              color: lime,
            ),
        ],
      ),
    ),
  );
}

Widget panel(List<Widget> children, {Color color = Colors.white}) => Container(
  padding: const EdgeInsets.all(16),
  margin: const EdgeInsets.only(bottom: 14),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: line),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: children,
  ),
);
Widget header(String s, [Widget? action]) => Row(
  children: [
    Expanded(child: Text(s, style: h2)),
    ?action,
  ],
);
Widget metric(String title, String value) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(title, style: sub),
    Text(value, style: h2),
  ],
);
Widget pair(Widget a, Widget b) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: a),
    const SizedBox(width: 10),
    Expanded(child: b),
  ],
);
