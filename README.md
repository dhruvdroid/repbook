# Repbook for Flutter

A personal offline gym and food journal. Android and iOS share a Dart implementation. This project is independent of the existing web app.

## Run the project

Use Flutter 3.50.3 stable with Dart 3.14.3, the versions used during verification. Open the folder containing pubspec.yaml and run the following commands.

```sh
flutter doctor -v
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter devices
flutter run
```

For Android, install the Android SDK and use a compatible Java toolchain. Build a personal debug APK with `flutter build apk --debug`. For iOS, use a Mac with Xcode and an iOS simulator. Run `flutter build ios --simulator --debug`. Select a development team in Runner for a physical iPhone. Configure your own identifiers and signing before distribution. The Flutter Android template uses debug signing. No release credentials are bundled.

The optional manual GitHub Actions workflow in `.github/workflows/mobile.yml` runs from the project root. It checks an Android debug APK and an iOS simulator build. It has not been executed.

## Start a week

1. Open Overview. Choose a date and use the plus button to log a morning weight, waist, steps or cardio. Empty fields stay empty. Mark an evening reading by turning off Morning weigh-in.
2. Open Training. Complete A and B on nonconsecutive days, or substitute Travel. Tap each set's check icon. Weight, repetitions and seconds are optional. Scroll to the end to finish a full or short workout. One session can be saved per day. A travel session counts toward consistency and leaves the A/B sequence in place.
3. Choose Nutrition, log food and mark the day complete when all meals are in. Use fractional servings or enter an entire meal. Estimates vary by recipe. Only completed days count toward averages.
4. Open Progress for weekly consistency, weight and waist trends, and a summary you can copy into chat. Use the sliders in the top bar to edit targets or transfer data.

## Transfer and recovery

In the original web tracker, open Targets & data and download the log JSON. Copy the file's text into Import log JSON on mobile. Review the number of dates and targets before replacing the journal. The training plan export is a separate file and cannot restore your history.

The app saves versioned JSON inside application support storage. A previous save and a pre-import copy support recovery and undo. Use Copy log JSON to save an independent copy privately before uninstalling. The files are plain JSON in the OS sandbox. Operating system backups and shared clipboard features may copy data elsewhere. There is no app-level encryption, account, HealthKit or Health Connect integration, cloud sync or automatic ChatGPT connection.

New journals start empty with editable example targets of 2,200 kcal and 150 g protein. There are no sample workouts or food logs. The app never changes targets on its own.

## Engineering notes

- [Implementation and UI plan](docs/PLAN.md)
- [Review and verification](docs/REVIEW.md)
- `lib/catalog.dart` holds the ordered workout and food tables. The pair of set indexes for each move is its compatibility key. Migrate saved indexes before reordering moves.
- `lib/domain.dart` handles validation, dates, routine rotation and aggregates.
- `lib/storage.dart` serializes writes, stages snapshots and recovers damaged files.
- `lib/main.dart` owns screen state, time changes and write status. The four UI parts live alongside it.
- `test/` contains disk, domain and widget tests. 
