part of 'main.dart';

extension _Progress on _JournalState {
  List<Widget> progress() {
    final dates = weekOf(date),
        w = book.week(date),
        p = book.week(shift(date, -7));
    return [
      habits(),
      panel([
        header('Weekly averages'),
        gap,
        pair(
          metric('Morning weight', '${number(w.weight)} kg'),
          metric('Previous week', '${number(p.weight)} kg'),
        ),
        small,
        Text(
          '${w.mornings.length} morning readings · ${p.mornings.length} last week',
          style: sub,
        ),
        gap,
        pair(
          metric('Daily calories', '${number(w.energy?.round())} kcal'),
          metric('Daily protein', '${number(w.protein)} g'),
        ),
        small,
        Text('Based on ${w.full.length} complete food days.', style: sub),
        gap,
        OutlinedButton.icon(
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy weekly summary'),
          onPressed: () =>
              copy(book.summary(date), 'Weekly summary copied for chat'),
        ),
        small,
        const Text(
          'Includes your notes and measurements. Check before sharing.',
          style: sub,
        ),
      ]),
      trend(false),
      trend(true),
      panel([
        header('Daily history'),
        small,
        for (final d in dates.reversed)
          if (!d.isAfter(today))
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => navigate(0, day: d),
              title: Text(
                '${label(d)} · ${book.read(d).finished ? titleOf(book.read(d).type!) : "Daily log"}',
                style: bold,
              ),
              subtitle: Text(
                '${number(book.read(d).weight)} kg · ${number(book.read(d).waist)} cm · ${book.read(d).meals.isEmpty ? "—" : book.read(d).calories.round()} kcal',
                style: sub,
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
      ]),
      panel([
        header('Two-week review'),
        gap,
        const Text(
          'Compare morning averages and your waist with strength and energy. When waist size drops and lifts stay steady, keep going. Review incomplete logs before changing targets. If strength or energy keeps falling, review recovery and intake.',
          style: sub,
        ),
        for (final key
            in book.keys.reversed
                .where(
                  (k) =>
                      book.days[k]!.evening &&
                      book.days[k]!.weight != null &&
                      k.compareTo(keyOf(dates.last)) <= 0,
                )
                .take(1))
          TextButton(
            onPressed: () => navigate(0, day: DateTime.parse(key)),
            child: Text(
              'Other weigh-in · $key · ${number(book.days[key]!.weight)} kg',
            ),
          ),
      ]),
    ];
  }

  Widget trend(bool waist) {
    final readings = book.readings(weekOf(date).last, waist: waist);
    final data = readings.skip(math.max(0, readings.length - 12)).toList();
    final unit = waist ? 'cm' : 'kg';
    return panel([
      header(waist ? 'Waist at navel' : 'Morning weight'),
      small,
      if (data.isNotEmpty)
        Text(
          '${number(data.last.value)} $unit · ${label(data.last.date)}',
          style: bold,
        ),
      if (data.length < 2)
        const Text('Log at least two readings to see a trend.', style: sub)
      else ...[
        gap,
        Semantics(
          label: data
              .map((p) => '${label(p.date)} ${number(p.value)} $unit')
              .join(', '),
          child: SizedBox(
            height: 104,
            child: CustomPaint(
              painter: _Trend(data.map((p) => p.value).toList()),
            ),
          ),
        ),
        small,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label(data.first.date), style: sub),
            Text(label(data.last.date), style: sub),
          ],
        ),
        Text(
          'Last ${data.length} readings · spaced by entry · ${number(data.last.value - data.first.value)} $unit change',
          style: sub,
        ),
      ],
    ]);
  }
}

class _Trend extends CustomPainter {
  final List<double> values;
  _Trend(this.values);
  @override
  void paint(Canvas c, Size s) {
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final path = Path(), points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = 6 + i * (s.width - 12) / (values.length - 1),
          y = high == low
              ? s.height / 2
              : 8 + (high - values[i]) * (s.height - 16) / (high - low);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      points.add(Offset(x, y));
    }
    final area = Path.from(path)
      ..lineTo(s.width - 6, s.height)
      ..lineTo(6, s.height)
      ..close();
    c.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x885cb18a), Color(0x0669be9a)],
        ).createShader(Offset.zero & s),
    );
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeJoin = StrokeJoin.round
        ..color = green,
    );
    for (final point in points) {
      c.drawCircle(point, 4, Paint()..color = green);
      c.drawCircle(point, 2, Paint()..color = lime);
    }
  }

  @override
  bool shouldRepaint(_Trend old) => true;
}
