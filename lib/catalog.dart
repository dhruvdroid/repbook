// Keep the stable exercise order for importing web set indexes.
typedef Move = ({String title, String target, String cue});
typedef Serving = ({String title, double kcal, double protein});
const routines = <String, List<Move>>{
  'A': [
    (
      title: 'Leg press',
      target: '8–12',
      cue: 'Keep your hips on the pad and knees in line with your toes. Stop before your pelvis rolls up.',
    ),
    (
      title: 'Machine chest press',
      target: '8–12',
      cue: 'Set handles at mid-chest. Lower slowly with elbows slightly below your shoulders.',
    ),
    (
      title: 'Chest-supported row',
      target: '8–12',
      cue: 'Keep your chest on the pad. Pull elbows back without shrugging.',
    ),
    (
      title: 'Seated leg curl',
      target: '10–15',
      cue: 'Line your knees up with the pivot. Curl smoothly and control the return.',
    ),
    (
      title: 'Dead bug',
      target: '6–10 per side',
      cue: 'Lie on your back with knees bent. Keep your trunk still as you slowly reach opposite arm and leg. Shorten your reach if your back arches.',
    ),
  ],
  'B': [
    (
      title: 'Goblet squat to bench',
      target: '8–12',
      cue: 'Hold one light dumbbell at your chest. Sit back to tap a stable bench, then push through both feet. Start unweighted.',
    ),
    (
      title: 'Incline dumbbell press',
      target: '8–12',
      cue: 'Use a low incline. Keep your feet planted and lower slowly. Log weight per hand.',
    ),
    (
      title: 'Lat pulldown',
      target: '8–12',
      cue: 'Pull the bar toward your upper chest. Keep your torso steady.',
    ),
    (
      title: 'Glute bridge',
      target: '10–15',
      cue: 'Push through your heels and lift your hips without arching your back.',
    ),
    (
      title: 'Side plank',
      target: '15–30 sec per side',
      cue: 'Start on bent knees with elbow under shoulder. Keep your hips aligned and breathe normally.',
    ),
  ],
  'Travel': [
    (
      title: 'Chair squat',
      target: '10–15',
      cue: 'Use a stable chair against a wall. Lower under control and stand tall.',
    ),
    (
      title: 'Incline push-up',
      target: '6–12',
      cue: 'Use a wall or a fixed, sturdy counter. Keep your body straight.',
    ),
    (
      title: 'Supported backpack row',
      target: '8–12 per side',
      cue: 'Use a light, closed bag. Support one hand on a sturdy counter and pull the bag toward your hip with the other. Without a bag, do prone W raises.',
    ),
    (
      title: 'Glute bridge',
      target: '10–15',
      cue: 'Press through heels. Stop when shoulders, hips and knees line up.',
    ),
    (
      title: 'Dead bug',
      target: '6–10 per side',
      cue: 'Lie on your back. Slowly lower opposite arm and leg while keeping your lower back still.',
    ),
  ],
};
const foods = <Serving>[
  (title: 'Roti · 30 g atta, plain', kcal: 105.0, protein: 3.5),
  (title: 'Cooked rice · 150 g', kcal: 195.0, protein: 4.0),
  (title: 'Dal · 1 medium katori', kcal: 160.0, protein: 9.0),
  (title: 'Rajma · 1 medium katori', kcal: 200.0, protein: 10.0),
  (title: 'Sabzi · 1 medium katori', kcal: 120.0, protein: 3.0),
  (title: 'Dahi · 200 g', kcal: 125.0, protein: 7.0),
  (title: 'High-protein yogurt · 200 g', kcal: 150.0, protein: 20.0),
  (title: 'Paneer · 100 g', kcal: 270.0, protein: 18.0),
  (title: 'Tofu · 100 g', kcal: 110.0, protein: 12.0),
  (title: 'Soya chunks · 50 g dry', kcal: 175.0, protein: 26.0),
  (title: 'Cooked chicken breast · 100 g', kcal: 165.0, protein: 31.0),
  (title: 'Egg · 1 large', kcal: 75.0, protein: 6.0),
  (title: 'Whey · 1 scoop', kcal: 120.0, protein: 24.0),
  (title: 'Milk · 250 ml toned', kcal: 150.0, protein: 8.0),
  (title: 'Poha · 1 medium bowl', kcal: 250.0, protein: 5.0),
  (title: 'Idli · 1 medium', kcal: 60.0, protein: 2.0),
  (title: 'Banana · 1 medium', kcal: 105.0, protein: 1.0),
  (title: 'Chai with sugar · 150 ml', kcal: 85.0, protein: 2.0),
  (title: 'Oil or ghee · 1 tsp', kcal: 45.0, protein: 0.0),
  (title: 'Roasted chana · 30 g', kcal: 115.0, protein: 6.0),
];
