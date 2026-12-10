# AI Usage Log

Every AI assisted change is recorded here: the tool, what was asked, what was accepted or rejected, and how it was verified.

| Date | Tool | Task / prompt | Accepted | Rejected or changed | How I verified |
|---|---|---|---|---|---|
| 2026-11-24 | Claude | Generate GitHub issues from the proposal and scaffold the initial project (pubspec, navigation shell, screen stubs, auth service, mood model, Firestore and Storage rules) | Project structure, rules draft, mood date key helper and test | | Read through every file; `flutter analyze` and `flutter test` after `flutter create .` |
| 2026-12-07 | Claude | Make the slide deck for the final presentation. I provided all of the information (features, architecture, AI logic and evaluation results, challenges, tests, design changes and limitations); Claude designed and built the slides from it | Slide layout, design and speaker notes | | Reviewed every slide against the app, README and test results; checked the numbers match (95% vs 15%, 77 Flutter tests) |
