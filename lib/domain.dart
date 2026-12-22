import 'dart:convert';

import 'catalog.dart';

typedef Json = Map<String, dynamic>;

String number(num? n) =>
    n == null ? '—' : n.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
String keyOf(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime localDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime shift(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
List<DateTime> weekOf(DateTime d) =>
    List.generate(7, (i) => shift(d, i + 1 - d.weekday));
const months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String label(DateTime d) => '${d.day} ${months[d.month - 1]}';
String titleOf(String routine) =>
    routine == 'Travel' ? 'Travel circuit' : 'Full body $routine';

Never invalid(String field) => throw FormatException('Invalid $field in log.');
Json object(dynamic x) => x is Json ? x : invalid('object');
String text(dynamic x) => x is String ? x : invalid('text');
bool flag(dynamic x) => x is bool ? x : invalid('flag');
double? numeric(
  dynamic x, {
  double min = 0,
  double max = 10000,
  bool whole = false,
}) {
  if (x == null || x == '') return null;
  final v = double.tryParse('$x');
  if (v == null ||
      !v.isFinite ||
      v < min ||
      v > max ||
      (whole && v != v.truncate())) {
    invalid('number');
  }
  return v;
}

double requiredNum(
  dynamic x, {
  double min = 0,
  double max = 10000,
  bool whole = false,
}) => numeric(x, min: min, max: max, whole: whole) ?? invalid('missing value');

class Meal {
  final String title;
  // c and p are totals for the full quantity, as in Repbook web exports.
  final double qty, c, p;
  const Meal(this.title, this.qty, this.c, this.p);
  factory Meal.from(Json m) {
    final title = text(m['title']);
    if (title.trim().isEmpty) invalid('food name');
    final qty = requiredNum(m['qty'], min: .01, max: 100);
    return Meal(
      title,
      qty,
      requiredNum(m['c'], max: 10000 * qty),
      requiredNum(m['p'], max: 500 * qty),
    );
  }
  Json toJson() => {'title': title, 'qty': qty, 'c': c, 'p': p};
}

class LiftSet {
  double? kg, reps;
  bool done;
  LiftSet({this.kg, this.reps, this.done = false});
  factory LiftSet.from(Json s) => LiftSet(
    kg: numeric(s['kg']),
    reps: numeric(s['reps']),
    done: flag(s['done'] ?? false),
  );
  Json toJson() => {'kg': kg, 'reps': reps, 'done': done};
  String describe(bool seconds) => [
    if (kg != null) '${number(kg)} kg',
    if (reps != null) '${number(reps)} ${seconds ? "s" : "reps"}',
    if (kg == null && reps == null) 'done',
  ].join(' × ');
}

class Day {
  String? type;
  bool finished = false, complete = false, evening = false;
  final sets = <int, LiftSet>{};
  final meals = <Meal>[];
  double? weight, waist;
  int? steps, minutes;
  String note = '';
  int get count => sets.values.where((s) => s.done).length;
  double get calories => meals.fold<double>(0, (t, m) => t + m.c);
  double get protein => meals.fold<double>(0, (t, m) => t + m.p);
  double? get morning => evening ? null : weight;
  void switchTo(String next) {
    if (next != type) {
      sets.clear();
      finished = false;
      type = next;
    }
  }

  void checkSet(String routine, int index, bool done) {
    switchTo(routine);
    (sets[index] ??= LiftSet()).done = done;
    if (!done) finished = false;
  }

  void removeFood(int i) {
    meals.removeAt(i);
    if (meals.isEmpty) complete = false;
  }

  Day();
  factory Day.from(Json m) {
    final d = Day()
      ..weight = numeric(m['weight'], min: 20, max: 400)
      ..waist = numeric(m['waist'], min: 30, max: 300)
      ..steps = numeric(m['steps'], max: 200000, whole: true)?.toInt()
      ..minutes = numeric(m['minutes'], max: 1440, whole: true)?.toInt()
      ..note = text(m['note'] ?? '')
      ..evening = flag(m['evening'] ?? false)
      ..finished = flag(m['finished'] ?? false)
      ..complete = flag(m['complete'] ?? false);
    if (m['type'] != null) {
      d.type = text(m['type']);
      if (!routines.containsKey(d.type)) invalid('routine');
    }
    final entries = m['meals'] ?? [];
    if (entries is! List) invalid('meal list');
    for (final meal in entries) {
      d.meals.add(Meal.from(object(meal)));
    }
    if (d.complete && d.meals.isEmpty) invalid('empty food day');
    for (final e in object(m['sets'] ?? <String, dynamic>{}).entries) {
      if (!RegExp(r'^[0-9]$').hasMatch(e.key) || d.type == null) {
        invalid('set index');
      }
      d.sets[int.parse(e.key)] = LiftSet.from(object(e.value));
    }
    if (d.finished && d.count == 0) invalid('empty workout');
    return d;
  }
  Json toJson() => {
    'type': type,
    'sets': {for (final e in sets.entries) '${e.key}': e.value.toJson()},
    'finished': finished,
    'meals': meals.map((m) => m.toJson()).toList(),
    'complete': complete,
    'weight': weight,
    'waist': waist,
    'steps': steps,
    'minutes': minutes,
    'evening': evening,
    'note': note,
  };
}

double? average(Iterable<double> xs) {
  var sum = 0.0, n = 0;
  for (final x in xs) {
    sum += x;
    n++;
  }
  return n == 0 ? null : sum / n;
}

class Week {
  final List<Day> days;
  Week(this.days);
  int get lifts => days.where((d) => d.finished).length;
  int get minutes => days.fold<int>(0, (s, d) => s + (d.minutes ?? 0));
  Iterable<Day> get full => days.where((d) => d.complete);
  Iterable<double> get mornings =>
      days.map((d) => d.morning).whereType<double>();
  double? get weight => average(mornings);
  double? get energy => average(full.map((d) => d.calories));
  double? get protein => average(full.map((d) => d.protein));
}

typedef Reading = ({DateTime date, double value});

class UnsupportedLogVersion extends FormatException {
  const UnsupportedLogVersion()
    : super('Use an app version that supports this log.');
}

class Book {
  int cal, pro;
  final days = <String, Day>{};
  Book({this.cal = 2200, this.pro = 150});
  factory Book.initial() => Book();
  Day read(DateTime d) => days[keyOf(d)] ?? Day();
  Day edit(DateTime d) => days[keyOf(d)] ??= Day();
  Week week(DateTime date) => Week(weekOf(date).map(read).toList());
  List<String> get keys => days.keys.toList()..sort();
  Day? last(DateTime before, {String? type}) {
    for (final k in keys.reversed) {
      final d = days[k]!;
      if (k.compareTo(keyOf(before)) < 0 &&
          d.finished &&
          (type == null ? d.type != 'Travel' : d.type == type)) {
        return d;
      }
    }
    return null;
  }

  String next(DateTime day) =>
      read(day).type ?? (last(day)?.type == 'A' ? 'B' : 'A');
  List<Reading> readings(DateTime until, {bool waist = false}) {
    final result = <Reading>[];
    for (final k in keys) {
      if (k.compareTo(keyOf(until)) > 0) break;
      final day = days[k]!;
      final v = waist ? day.waist : day.morning;
      if (v != null) result.add((date: DateTime.parse(k), value: v));
    }
    return result;
  }

  String summary(DateTime date) {
    final w = week(date), prev = week(shift(date, -7)), dates = weekOf(date);
    return [
      'Week of ${keyOf(dates.first)} · ${w.lifts} lifts · ${w.minutes} min cardio',
      'Morning mean ${number(w.weight)} kg (n=${w.mornings.length}), previous ${number(prev.weight)} kg (n=${prev.mornings.length}).',
      '${w.full.length} complete days · ${number(w.energy)} kcal · ${number(w.protein)} g protein daily. Targets $cal kcal / $pro g.',
      for (final d in dates)
        if (days.containsKey(keyOf(d))) daily(d),
    ].join('\n');
  }

  String daily(DateTime d) {
    final a = read(d);
    return '${label(d)} · ${number(a.waist)} cm waist · ${number(a.steps)} steps · ${a.finished ? titleOf(a.type!) : "—"} · ${a.count} sets ${a.note}'
        .trim();
  }

  Json toJson() => {
    'version': 1,
    'cal': cal,
    'pro': pro,
    'days': {for (final e in days.entries) e.key: e.value.toJson()},
  };
  String encode() => jsonEncode(toJson());
  factory Book.parse(String source) {
    final m = object(jsonDecode(source));
    if (m.containsKey('version') && m['version'] != 1) {
      throw const UnsupportedLogVersion();
    }
    if (m.containsKey('plans')) {
      throw const FormatException('Use a log export, not a training plan.');
    }
    final b = Book(
      cal: requiredNum(m['cal'], min: 1, whole: true).toInt(),
      pro: requiredNum(m['pro'], min: 1, max: 500, whole: true).toInt(),
    );
    for (final e in object(m['days']).entries) {
      final date = DateTime.tryParse(e.key);
      if (date == null ||
          !RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(e.key) ||
          keyOf(date) != e.key) {
        invalid('calendar date');
      }
      b.days[e.key] = Day.from(object(e.value));
    }
    return b;
  }
}
