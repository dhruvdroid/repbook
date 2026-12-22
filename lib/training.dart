part of 'main.dart';

extension _Training on _JournalState {
  Future<void> choose(String next) async {
    if (next == routine || (preview && log.sets.isNotEmpty)) return;
    final original = date;
    if (log.sets.isNotEmpty) {
      if (!await confirm(
            'Change workout?',
            'This clears the recorded sets for ${label(date)}. Your other dates will stay intact.',
            'Switch',
          ) ||
          !mounted ||
          date != original) {
        return;
      }
      change((d) => d.switchTo(next));
    }
    update(() => routine = next);
  }

  List<Widget> training() {
    final last = book.last(date, type: routine), moves = routines[routine]!;
    final complete = log.finished;
    return [
      panel([
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final k in routines.keys)
              ChoiceChip(
                selectedColor: mint,
                showCheckmark: false,
                selected: k == routine,
                label: Text(k == 'Travel' ? k : titleOf(k)),
                onSelected: preview && log.sets.isNotEmpty
                    ? null
                    : (_) => choose(k),
              ),
          ],
        ),
        gap,
        header(titleOf(routine)),
        small,
        Text(
          routine == 'Travel'
              ? '15–20 minutes. Use a fixed counter, sturdy chair and light bag.'
              : '35–45 minutes. Warm up with a five-minute walk and a light practice set for each new lift.',
          style: sub,
        ),
        gap,
        const Text(
          'Rest 60–120 seconds. Leave 2–3 good reps in reserve. Stop for sharp or radiating pain.',
          style: sub,
        ),
        gap,
        Text(
          '${log.count} / 10 sets · ${complete ? "Finished" : "Check each set as you go"}',
          style: bold,
        ),
        small,
        LinearProgressIndicator(
          value: log.count / 10,
          minHeight: 7,
          color: green,
          backgroundColor: paper,
          borderRadius: BorderRadius.circular(7),
        ),
        if (book.read(shift(date, -1)).finished) ...[
          gap,
          const Text(
            'You lifted yesterday. Take a recovery day between strength sessions.',
            style: sub,
          ),
        ],
        if (!preview) ...[
          gap,
          const Text(
            'Weight and reps are optional. Use 0 kg for bodyweight.',
            style: sub,
          ),
        ],
      ]),
      for (int i = 0; i < moves.length; i++)
        panel([
          Text('${i + 1}. ${moves[i].title}', style: h2),
          small,
          Text('2 × ${moves[i].target}', style: bold.copyWith(color: green)),
          small,
          Text(moves[i].cue, style: sub),
          if (last != null &&
              [i * 2, i * 2 + 1].any((j) => last.sets[j]?.done == true)) ...[
            gap,
            Text(
              'Last time · ${[for (int j = i * 2; j < i * 2 + 2; j++)
                if (last.sets[j]?.done == true) last.sets[j]!.describe(moves[i].target.contains("sec"))].join(" / ")}',
              style: sub,
            ),
          ],
          if (!preview)
            for (int j = i * 2; j < i * 2 + 2; j++) ...[
              gap,
              _SetEntry(
                key: ValueKey('${keyOf(date)}-$routine-$j'),
                exercise: moves[i].title,
                index: j,
                seconds: moves[i].target.contains('sec'),
                value: log.sets[j],
                toggle: (v) => change((d) => d.checkSet(routine, j, v)),
                edit: (kg, value) => change((d) {
                  d.switchTo(routine);
                  final s = d.sets[j] ??= LiftSet();
                  if (kg) {
                    s.kg = value;
                  } else {
                    s.reps = value;
                  }
                }),
              ),
            ],
        ]),
      if (!preview)
        FilledButton(
          onPressed: log.count == 0
              ? null
              : () {
                  final saved = change((d) => d.finished = !complete);
                  if (!complete) {
                    navigate(0);
                    saved.then((ok) {
                      if (ok) message('Workout recorded');
                    });
                  }
                },
          child: Text(
            complete
                ? 'Reopen workout'
                : log.count == 10
                ? 'Finish workout'
                : 'Finish short workout · ${log.count} sets',
          ),
        ),
      gap,
      panel([
        const Text('Build your routine', style: h2),
        const Text('Weeks 1–2', style: bold),
        const Text(
          'Lift on two nonconsecutive days. Try Monday A and Thursday B. Add three 10–15 minute walks.',
          style: sub,
        ),
        gap,
        const Text('Weeks 3–4', style: bold),
        const Text(
          'If recovered, alternate A / B / A and B / A / B. Add two 20–30 minute walks or rides.',
          style: sub,
        ),
        gap,
        const Text('Week 5 onward', style: bold),
        const Text(
          'Keep three lifts and add two or three cardio days. Gradually build toward 150 moderate minutes a week. Keep a day free.',
          style: sub,
        ),
        gap,
        const Text('When to progress', style: bold),
        const Text(
          'Hit the top of the rep range with good form and two reps left on both sets for two visits. Then add the smallest weight increase. On a busy day, one set of each exercise counts.',
          style: sub,
        ),
      ]),
    ];
  }
}

class _SetEntry extends StatelessWidget {
  final int index;
  final String exercise;
  final LiftSet? value;
  final bool seconds;
  final ValueChanged<bool> toggle;
  final void Function(bool, double?) edit;
  const _SetEntry({
    super.key,
    required this.index,
    required this.exercise,
    required this.value,
    required this.seconds,
    required this.toggle,
    required this.edit,
  });
  @override
  Widget build(BuildContext context) {
    final done = value?.done ?? false;
    final which = 'Set ${index % 2 + 1}';
    Widget field(bool kg) {
      final v = kg ? value?.kg : value?.reps;
      final unit = kg
          ? 'kg'
          : seconds
          ? 'sec'
          : 'reps';
      return Expanded(
        child: Semantics(
          label: '$exercise $which $unit',
          child: TextFormField(
            initialValue: v == null ? '' : number(v),
            decoration: InputDecoration(
              labelText: unit,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 10,
              ),
            ),
            inputFormatters: [
              TextInputFormatter.withFunction((old, n) {
                final s = n.text;
                if (s.isEmpty) return n;
                return RegExp(r'^\d{1,5}([.,]\d{0,2})?$').hasMatch(s) &&
                        (double.tryParse(s.replaceAll(',', '.')) ?? 10001) <=
                            10000
                    ? n
                    : old;
              }),
            ],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: kg ? TextInputAction.next : TextInputAction.done,
            onChanged: (s) => edit(kg, double.tryParse(s.replaceAll(',', '.'))),
          ),
        ),
      );
    }

    return Row(
      children: [
        Text(which, style: sub),
        const SizedBox(width: 8),
        field(true),
        const SizedBox(width: 8),
        field(false),
        IconButton(
          tooltip: '${done ? "Uncheck" : "Complete"} $exercise $which',
          isSelected: done,
          onPressed: () => toggle(!done),
          icon: const Icon(Icons.circle_outlined, color: muted),
          selectedIcon: const Icon(Icons.check_circle, color: green),
        ),
      ],
    );
  }
}
