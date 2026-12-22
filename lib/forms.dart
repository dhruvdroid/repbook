part of 'main.dart';

extension _Forms on _JournalState {
  Future<bool> confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> showForm(
    String title,
    Map<String, String> initial,
    List<Widget> Function(_EditorState) body,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => _Editor(title: title, initial: initial, body: body),
    );
  }

  Future<void> checkIn() async {
    final a = log, original = date;
    bool other = a.evening;
    await showForm(
      'Check in · ${label(date)}',
      {
        'weight': '${a.weight ?? ""}',
        'waist': '${a.waist ?? ""}',
        'steps': '${a.steps ?? ""}',
        'minutes': '${a.minutes ?? ""}',
        'note': a.note,
      },
      (f) => [
        const Text(
          'Leave unknown values blank. Measure at the navel after breathing out normally.',
          style: sub,
        ),
        gap,
        pair(
          f.numericField('weight', 'Weight (kg)', 20, 400),
          f.numericField('waist', 'Waist (cm)', 30, 300),
        ),
        gap,
        pair(
          f.numericField('steps', 'Steps', 0, 200000, whole: true),
          f.numericField('minutes', 'Cardio (min)', 0, 1440, whole: true),
        ),
        gap,
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Morning weigh-in'),
          subtitle: const Text('Turn off for an afternoon or evening weight.'),
          value: !other,
          onChanged: (v) => f.refresh(() => other = !v),
        ),
        gap,
        f.field('note', 'Notes', lines: 2),
        gap,
        f.submit('Save check-in', () {
          if (original != date) return;
          change((d) {
            d.weight = f.val('weight');
            d.waist = f.val('waist');
            d.steps = f.val('steps')?.toInt();
            d.minutes = f.val('minutes')?.toInt();
            d.note = f.raw('note');
            d.evening = other;
          });
        }),
      ],
    );
  }

  List<Widget> nutrition() => [
    nutritionTotals(),
    panel([
      header('Food log'),
      gap,
      if (log.meals.isEmpty)
        const Text(
          'Log a whole meal or individual foods. Include drinks and cooking oil.',
          style: sub,
        ),
      for (final (i, meal) in log.meals.indexed) ...[
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.title, style: bold),
                  Text(
                    '${number(meal.qty)} serving(s) · ${number(meal.c)} kcal · ${number(meal.p)} g protein',
                    style: sub,
                  ),
                ],
              ),
            ),
            if (!preview)
              IconButton(
                tooltip: 'Edit ${meal.title}',
                onPressed: () => foodForm(i),
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        const Divider(),
      ],
      if (log.meals.isNotEmpty && !preview) ...[
        FilledButton(
          onPressed: () => change((d) => d.complete = !d.complete),
          child: Text(
            log.complete ? 'Reopen food log' : 'Mark food log complete',
          ),
        ),
        small,
        const Text(
          'Only completed days count toward weekly food averages.',
          style: sub,
        ),
      ],
    ]),
    panel([
      header('Meal ideas'),
      gap,
      for (final (title, s) in [
        ('Breakfast', 'Egg or tofu bhurji, roti and dahi.'),
        ('Lunch', 'Dal, sabzi, rice and chicken or soya chunks.'),
        ('Snack', 'High-protein yogurt with fruit or milk and whey.'),
        ('Dinner', 'Paneer, tofu or fish with roti and vegetables.'),
      ]) ...[Text(title, style: bold), Text(s, style: sub), gap],
      const Text(
        'Choose portions that fit your day. Recipes and oil quantities can change the estimate.',
        style: sub,
      ),
    ]),
  ];

  Future<void> foodForm([int? index]) async {
    final m = index == null ? null : log.meals[index];
    final original = date;
    await showForm(
      m == null ? 'Log food' : 'Edit food',
      {
        'title': m?.title ?? '',
        'qty': m == null ? '1' : m.qty.toString(),
        'c': m == null ? '' : (m.c / m.qty).toString(),
        'p': m == null ? '' : (m.p / m.qty).toString(),
      },
      (f) {
        final qty = f.val('qty') ?? 0;
        return [
          DropdownButtonFormField<int>(
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Quick estimate'),
            hint: const Text('Choose a food or type below'),
            items: [
              for (final (i, x) in foods.indexed)
                DropdownMenuItem(
                  value: i,
                  child: Text(x.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (i) {
              if (i == null) return;
              final x = foods[i];
              f.refresh(() {
                f.fill('title', x.title);
                f.fill('qty', '1');
                f.fill('c', number(x.kcal));
                f.fill('p', number(x.protein));
              });
            },
          ),
          gap,
          f.field('title', 'Food or meal', requiredText: true),
          gap,
          f.numericField('qty', 'Servings', .01, 100, needed: true),
          gap,
          pair(
            f.numericField('c', 'kcal / serving', 0, 10000, needed: true),
            f.numericField('p', 'Protein g / serving', 0, 500, needed: true),
          ),
          gap,
          Text(
            '${number(qty * (f.val("c") ?? 0))} kcal · ${number(qty * (f.val("p") ?? 0))} g protein',
            style: h2,
          ),
          small,
          const Text(
            'One medium katori is about 150 ml. Adjust estimates using the pack label or recipe.',
            style: sub,
          ),
          gap,
          f.submit('Save food', () {
            if (original != date) return;
            final n = f.val('qty')!;
            final food = Meal(
              f.raw('title').trim(),
              n,
              m != null && n == m.qty && f.val('c') == m.c / m.qty
                  ? m.c
                  : n * f.val('c')!,
              m != null && n == m.qty && f.val('p') == m.p / m.qty
                  ? m.p
                  : n * f.val('p')!,
            );
            change((d) {
              if (index == null) {
                d.meals.add(food);
              } else {
                d.meals[index] = food;
              }
            });
          }),
          if (index != null)
            TextButton(
              onPressed: () async {
                if (await confirm(
                      'Delete food?',
                      'Remove this entry from ${label(original)}?',
                      'Remove',
                    ) &&
                    f.mounted &&
                    date == original) {
                  f.close();
                  change((d) => d.removeFood(index));
                }
              },
              child: const Text('Delete entry'),
            ),
        ];
      },
    );
  }

  Future<void> settings() async {
    if (importing) return;
    await showForm(
      'Targets & data',
      {'cal': '${book.cal}', 'pro': '${book.pro}'},
      (f) => [
        const Text(
          'Start with a 14-day trial. These targets assume light activity and stay under your control.',
          style: sub,
        ),
        gap,
        pair(
          f.numericField(
            'cal',
            'Daily kcal',
            1,
            10000,
            whole: true,
            needed: true,
          ),
          f.numericField(
            'pro',
            'Protein (g)',
            1,
            500,
            whole: true,
            needed: true,
          ),
        ),
        gap,
        f.submit('Save targets', () {
          if (importing) return;
          update(() {
            book.cal = f.val('cal')!.toInt();
            book.pro = f.val('pro')!.toInt();
          });
          persist();
        }),
        gap,
        const Divider(),
        gap,
        const Text('Private journal', style: h2),
        small,
        const Text(
          'Stored on this device. No account or wearable sync. Uninstalling may remove your logs. The clipboard can expose private health data to other apps or devices.',
          style: sub,
        ),
        gap,
        OutlinedButton(
          onPressed: () {
            f.close();
            copy(book.encode(), 'Log JSON copied');
          },
          child: const Text('Copy log JSON'),
        ),
        TextButton(
          onPressed: () {
            f.close();
            copy(
              jsonEncode({
                'plans': routines.map(
                  (k, v) => MapEntry(k, [
                    for (final m in v) [m.title, m.target, m.cue],
                  ]),
                ),
                'sets': 2,
                'targets': {'calories': book.cal, 'protein': book.pro},
                'weeklyMinimum': 2,
                'rotation': ['A', 'B'],
                'restDaysBetween': 1,
              }),
              'Plan JSON copied',
            );
          },
          child: const Text('Copy training plan JSON'),
        ),
        OutlinedButton(
          onPressed: () {
            f.close();
            importLog();
          },
          child: const Text('Import log JSON'),
        ),
        TextButton(
          onPressed: () {
            f.close();
            restore('.before-import');
          },
          child: const Text('Undo last import or restore'),
        ),
        TextButton(
          onPressed: () {
            f.close();
            restore('.previous');
          },
          child: const Text('Restore previous save'),
        ),
      ],
    );
  }

  Future<void> copy(String value, String messageText) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      message(messageText);
    } catch (_) {
      message('Clipboard unavailable. Try again.');
    }
  }

  Future<void> restore(String suffix) async {
    try {
      final old = await store.backup(suffix);
      if (old == null) {
        message('No backup available yet.');
        return;
      }
      if (mounted) await reviewImport(old);
    } catch (_) {
      message('Cannot read the backup. Current log preserved.');
    }
  }

  Future<void> importLog() async {
    String? error;
    await showForm(
      'Import log',
      {'data': ''},
      (f) => [
        const Text(
          'Paste the contents of a Repbook web or mobile log export. Plan files cannot restore history.',
          style: sub,
        ),
        gap,
        f.field('data', 'Log JSON', lines: 5),
        gap,
        if (error != null)
          Text(error!, style: const TextStyle(color: Colors.red)),
        FilledButton(
          onPressed: () async {
            try {
              final next = Book.parse(f.raw('data'));
              if (await reviewImport(next) && f.mounted) f.close();
            } catch (_) {
              f.refresh(
                () => error = 'Invalid log. Check the file and try again. Nothing changed.',
              );
            }
          },
          child: const Text('Review import'),
        ),
      ],
    );
  }

  Future<bool> reviewImport(Book next) async {
    if (await confirm(
          'Replace your journal?',
          'Replace ${book.days.length} dates and your targets with ${next.days.length} dates, ${next.cal} kcal and ${next.pro} g. Your current log will be backed up.',
          'Replace',
        ) &&
        mounted) {
      await replace(next);
      return true;
    }
    return false;
  }
}

class _Editor extends StatefulWidget {
  final String title;
  final Map<String, String> initial;
  final List<Widget> Function(_EditorState) body;
  const _Editor({
    required this.title,
    required this.initial,
    required this.body,
  });
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  late final controllers = widget.initial.map(
    (k, s) => MapEntry(k, TextEditingController(text: s)),
  );
  String raw(String k) => controllers[k]!.text;
  void fill(String k, String value) => controllers[k]!.text = value;
  double? val(String k) {
    final n = double.tryParse(raw(k).trim().replaceAll(',', '.'));
    return n != null && n.isFinite ? n : null;
  }

  void refresh(VoidCallback fn) => setState(fn);
  void close() => Navigator.pop(context);
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget numericField(
    String k,
    String name,
    double min,
    double max, {
    bool whole = false,
    bool needed = false,
  }) => TextFormField(
    controller: controllers[k],
    decoration: InputDecoration(labelText: name, errorMaxLines: 3),
    keyboardType: TextInputType.numberWithOptions(decimal: !whole),
    onChanged: (_) => setState(() {}),
    validator: (_) {
      if (raw(k).trim().isEmpty && !needed) return null;
      final x = val(k);
      return x == null || x < min || x > max || whole && x != x.truncate()
          ? '${whole ? "Whole number " : ""}${number(min)}–${number(max)}'
          : null;
    },
  );
  Widget field(
    String k,
    String name, {
    int lines = 1,
    bool requiredText = false,
  }) => TextFormField(
    controller: controllers[k],
    maxLines: lines,
    decoration: InputDecoration(labelText: name),
    validator: (v) => requiredText && v!.trim().isEmpty ? 'Enter a name' : null,
  );
  Widget submit(String title, VoidCallback action) => FilledButton(
    onPressed: () {
      if (form.currentState!.validate()) {
        action();
        close();
      }
    },
    child: Text(title),
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(
              widget.title,
              IconButton(
                onPressed: close,
                tooltip: 'Close',
                icon: const Icon(Icons.close),
              ),
            ),
            gap,
            ...widget.body(this),
          ],
        ),
      ),
    ),
  );
}
