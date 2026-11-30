# AI Usage Log

Every AI assisted change is recorded here: the tool, what was asked, what was accepted or rejected, and how it was verified.

| Date | Tool | Task / prompt | Accepted | Rejected or changed | How I verified |
|---|---|---|---|---|---|
| 2026-11-24 | Claude | Generate GitHub issues from the proposal and scaffold the initial project (pubspec, navigation shell, screen stubs, auth service, mood model, Firestore and Storage rules) | Project structure, rules draft, mood date key helper and test | | Read through every file; `flutter analyze` and `flutter test` after `flutter create .` |
| 2026-11-30 | Claude | Build issue #5 Mood Check In: Firestore mood repository with daily upsert, Riverpod providers, check in screen, Home mood card and streak, tests | Repository, providers, screen, Home card, streak and widget tests | | Ran `flutter analyze` and `flutter test`; tested logging and updating a mood on device |
| 2026-11-30 | Claude | Build issues #6 and #7: journal entry model, offline friendly repository, Journal list with search and empty states, editor with autosave, sync status and delete confirm, tests | Model, repository, list, editor and tests | | Ran `flutter analyze` and `flutter test`; tested writing, editing, searching and deleting entries, and airplane mode autosave |
| 2026-11-30 | Claude | Build issue #10 Trends: trend math (gaps, average, low days by tag, 5 check in minimum), Trends screen with custom painted chart and disclaimer, tests. Also removed the Journal add button at my request | Trend math, screen, chart painter and tests | Chose a hand drawn chart instead of a chart package to avoid a large download | Ran `flutter analyze` and `flutter test`; checked the chart on device with real check ins |
| 2026-11-30 | Claude | Build issue #9 Resources: curated resources with sources (links checked), Firestore favorites, Resources screen with filters, Saved list, 988 call and text card, disclosure, tests | Resource list, favorites repository, screen and tests | Fixed two resource links that had moved before committing | Ran `flutter analyze` and `flutter test`; opened links and tested saving on device |
