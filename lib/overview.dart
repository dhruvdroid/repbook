part of 'main.dart';

extension _Overview on _JournalState {
  List<Widget> overview() {
    final type = book.next(date);
    final rest = book.read(shift(date, -1)).finished && log.type == null;
    return [
      Container(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xff0f382e), Color(0xff295b49)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -14,
              top: 0,
              bottom: 0,
              child: FractionallySizedBox(
                heightFactor: 1,
                child: SizedBox(
                  width: math.min(205, MediaQuery.sizeOf(context).width * .45),
                  child: const CustomPaint(painter: _Weight()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: FractionallySizedBox(
                widthFactor: .68,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.finished
                          ? 'COMPLETED'
                          : rest
                          ? 'RECOVERY DAY'
                          : log.type != null
                          ? 'IN PROGRESS'
                          : 'UP NEXT',
                      style: const TextStyle(
                        color: lime,
                        fontSize: 12,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    gap,
                    Text(
                      titleOf(type),
                      style: h1.copyWith(color: Colors.white, fontSize: 28),
                    ),
                    small,
                    Text(
                      rest
                          ? 'Rest today and lift after a day off.'
                          : '${type == "Travel" ? "15–20" : "35–45"} min · 5 moves\n2 sets per exercise',
                      style: sub.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: lime,
                        foregroundColor: ink,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () => navigate(1),
                      child: Text(
                        log.finished
                            ? 'Review workout'
                            : log.type != null
                            ? 'Resume workout'
                            : preview || rest
                            ? 'View plan'
                            : 'Start workout',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      nutritionTotals(),
      habits(),
      panel([
        header(
          'Daily check-in',
          TextButton(
            onPressed: preview ? null : checkIn,
            child: const Text('Edit'),
          ),
        ),
        pair(
          metric('Weight', '${number(log.weight)} kg'),
          metric('Waist', '${number(log.waist)} cm'),
        ),
        gap,
        pair(
          metric('Steps', number(log.steps)),
          metric('Cardio', '${number(log.minutes)} min'),
        ),
        gap,
        Text(
          log.note.isEmpty
              ? 'Weigh before breakfast. Measure your waist weekly.'
              : log.note,
          style: sub,
        ),
        if (log.evening && log.weight != null)
          const Text('Excluded from morning weight averages.', style: sub),
      ]),
    ];
  }

  Widget nutritionTotals() {
    Widget bar(
      String name,
      double value,
      int target,
      String unit,
      Color color,
    ) => Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: bold)),
            Expanded(
              flex: 2,
              child: Text(
                '${value.round()} / $target $unit',
                textAlign: TextAlign.end,
                style: sub,
              ),
            ),
          ],
        ),
        small,
        LinearProgressIndicator(
          value: (value / target).clamp(0.0, 1.0),
          minHeight: 9,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: paper,
          color: color,
        ),
        gap,
      ],
    );
    return panel([
      header(
        'Daily nutrition',
        TextButton(onPressed: settings, child: const Text('Targets')),
      ),
      bar('Calories', log.calories, book.cal, 'kcal', green),
      bar('Protein', log.protein, book.pro, 'g', gold),
      OutlinedButton.icon(
        onPressed: preview ? null : () => foodForm(),
        icon: const Icon(Icons.add),
        label: const Text('Log food'),
      ),
      if (tab == 0 && log.meals.isNotEmpty)
        TextButton(
          onPressed: () => navigate(2),
          child: Text(
            log.complete ? 'Review food log' : 'Review & finish food log',
          ),
        ),
    ]);
  }

  Widget habits() {
    final w = book.week(date), dates = weekOf(date);
    Widget cell(Widget child) => Expanded(child: Center(child: child));
    Widget row(String s, bool Function(Day) test) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(s, style: sub)),
          for (final d in dates)
            cell(
              Builder(
                builder: (ctx) {
                  final day = book.read(d),
                      done = test(day),
                      partial = s == 'Meals' && day.meals.isNotEmpty && !done;
                  return Semantics(
                    label:
                        '$s ${label(d)} · ${done
                            ? "complete"
                            : partial
                            ? "partial"
                            : "no entry"}',
                    child: Container(
                      height: 26,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: done
                            ? mint
                            : partial
                            ? const Color(0xffffedd0)
                            : d.isAfter(today)
                            ? Colors.white
                            : paper,
                        border: Border.all(color: line),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: done
                          ? const Icon(Icons.check, size: 16, color: green)
                          : partial
                          ? const Icon(Icons.remove, size: 14, color: gold)
                          : null,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
    return panel([
      header('Weekly consistency'),
      small,
      Text('${w.lifts} of 2 lifts · ${w.minutes} min cardio', style: bold),
      gap,
      Row(
        children: [
          const Spacer(flex: 3),
          for (final day in names) cell(Text(day[0], style: sub)),
        ],
      ),
      row('Strength', (d) => d.finished),
      row('Cardio', (d) => (d.minutes ?? 0) > 0),
      row('Meals', (d) => d.complete),
      row('Weight', (d) => d.weight != null),
      gap,
      Text(
        w.lifts >= 2
            ? 'Goal met. Extra sessions are optional.'
            : 'Two strength days count, including travel sessions.',
        style: sub,
      ),
    ]);
  }
}

class _Weight extends CustomPainter {
  const _Weight();
  @override
  void paint(Canvas c, Size size) {
    final scale = math.min(size.width / 210, size.height / 190);
    c.translate(size.width * .52, size.height * .47);
    c.scale(scale);
    c.rotate(-.64);
    for (final radius in [73.0, 88.0, 103.0, 118.0]) {
      c.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x336ea990),
      );
    }
    final handle = Rect.fromCenter(center: Offset.zero, width: 138, height: 21);
    Paint shade(Rect r, List<Color> colors) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(r);
    const metal = [
      Color(0xffc7deb5),
      Color(0xff69917c),
      Color(0xff173c32),
      Color(0xff051e19),
    ];
    c.drawRect(handle, shade(handle, metal));
    for (int i = -35; i < 40; i += 4) {
      c.drawLine(
        Offset(i.toDouble(), -9),
        Offset(i + 5.0, 9),
        Paint()..color = const Color(0x77385848),
      );
    }
    void disc(double x, double w, double h, double depth, bool bright) {
      final front = Rect.fromCenter(center: Offset(x, 0), width: w, height: h);
      final edge = Rect.fromLTWH(x, -h / 2, depth, h);
      final colors = bright
          ? [const Color(0xfff0ffbd), lime, const Color(0xff6b9e3c)]
          : metal;
      final p = shade(edge, colors);
      c.drawOval(front.shift(Offset(depth, 0)), p);
      c.drawRect(edge, p);
      c.drawOval(
        front,
        shade(
          front,
          bright
              ? colors
              : [const Color(0xff8cac83), const Color(0xff355f4f), ink],
        ),
      );
      c.drawOval(
        front.deflate(4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x9930523f),
      );
      c.drawOval(
        front.deflate(8),
        Paint()..color = bright ? lime : const Color(0xff214236),
      );
    }

    for (final x in [44.0, -82.0]) {
      disc(x + 24, 54, 104, 16, false);
      disc(x + 14, 54, 104, 10, true);
      disc(x, 54, 104, 14, false);
      disc(x - 6, 20, 34, 7, false);
    }
  }

  @override
  bool shouldRepaint(_Weight old) => false;
}
