# Repbook for Flutter

## Product decision

Make two strength sessions a successful week, even while travelling. The default action starts the next workout in one tap. Users can log a set without typing weight or reps, estimate a meal in servings, and copy a weekly review to chat. More active days are optional. The app works offline on iOS and Android.

## Interaction and layout

Use Material 3 with a pale background `#F5F7F4`, forest ink `#19362F`, white cards, green progress bars and lime `#D6FA80` for the primary workout action. Use a custom-painted dumbbell or training motif on the dark workout card. Reserve amber for partial logs. Pair status colours with checkmarks, labels or counts. Use 16 px body text, tabular numbers, 16 px side margins, 12–16 px gaps and 18–20 px card radii.

Keep a selected local date across four bottom tabs. Offer week navigation and a return to today. Show the current day distinctly from the selected day. Future days are for preview only. On compact phones stack cards and wrap labels. Keep controls above the keyboard, respect safe areas, use 48 px tap targets and give icon buttons descriptive labels. At larger widths limit line length or use two columns.

| Surface | First action | Flow and completion |
| --- | --- | --- |
| Overview | Start or resume | Week strip, next workout, nutrition totals, weekly habits and daily check-in. Offer recovery advice the day after lifting. |
| Training | Choose A, B or Travel | Show five exercises with cues, two sets each, previous performance and kg plus reps or seconds. Persist progress. Allow an explicitly finished short workout and reopening. Protect existing sets when switching routines. |
| Nutrition | Log food | Pick a common Indian food or enter a custom meal. Show per-serving calories and protein, fractional servings and live totals. Support edits, deletion, completion and reopening. An empty day cannot be complete. |
| Progress | Review this week | Show a Monday–Sunday habit grid, cardio minutes, morning weight comparison with the previous week, complete-day nutrition averages, waist trend and history. Provide a copyable weekly summary. |
| Check-in | Save any measured fields | Weight with morning/other flag, waist at navel, steps, walking or cycling minutes and notes. Blank values remain missing. |
| Settings | Adjust targets or transfer logs | Editable trial targets of 2,200 kcal and 150 g protein. Explain local storage, export, import validation, backup and recovery. |

## Implementation sequence

1. **Define domain rules in pure Dart.** Use stable routine and exercise IDs, dated logs, food entries, check-ins and targets. Port the 15 exercise prescriptions and 20 food presets from the web app. Exclude evening readings from morning averages.
2. **Build a repository and controller.** Resolve the application support directory through `path_provider`. Store versioned JSON using `dart:io`. Serialize saves, flush temporary files before renaming them and keep the last good backup. On unreadable data, recover transparently with a visible notice or offer retry. Never overwrite a damaged log with defaults silently. Use SDK state primitives such as `ChangeNotifier` and inject a clock and storage for tests.
3. **Ship the main flows in order.** Build the shell and check-in, then training, nutrition and progress. Use native Flutter widgets and painters. Date keys use local calendar days as `YYYY-MM-DD`. Review the selected date after midnight or resume. Recompute summaries from the current log.
4. **Transfer existing history.** Support manual JSON exchange, including pasted log contents. Web exports have `cal`, `pro` and `days`. A web meal's `c` and `p` already include `qty`. Web set keys 0–9 map to two sets per exercise in the original order. Accept numeric strings and empty optional fields. Distinguish a plan export from a log. Validate the entire input before committing, describe replacement scope, confirm it and preserve a backup. Do not transmit personal logs automatically.
5. **Verify and review.** Run formatting, static analysis, domain and widget tests, then Android and iOS smoke builds in supported environments. Record any blocked checks. Keep the existing web tracker untouched.

## Acceptance checks

- Completing A, then Travel, recommends B. Travel earns a weekly lift. Reopening a session removes its completion credit. Consecutive dates across month and year boundaries behave correctly.
- A partial session survives restart. A completed short session counts once. A cancelled routine switch preserves all sets. Previous performance is tied to the same exercise.
- Two plain rotis produce 210 kcal and 7 g protein. This meal appears immediately in daily totals. Only explicitly completed food days enter weekly averages. Show sample counts and a dash for missing data.
- Importing then exporting a web log preserves quantities, totals, notes, sets and weigh-in timing. Malformed or unsupported input leaves the original records intact. Check interrupted writes, restoring a backup and rapid edits.
- Verify narrow screens, large text, keyboard scrolling, screen reader labels and empty trends. Test changing dates mid-flow and launching offline.

## Boundaries

Manual logging and transfer keep this version independent of accounts, wearable permissions and cloud services. Local JSON and clipboard exports contain private data. Explain this before transfer. Changes to calorie targets remain user-controlled. Screen trends describe measured progress without diagnosing health conditions or guaranteeing results.
