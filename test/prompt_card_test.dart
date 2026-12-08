import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/ai/prompt_bank.dart';
import 'package:mental_zen/ai/prompt_engine.dart';
import 'package:mental_zen/widgets/prompt_card.dart';

void main() {
  Widget host(PromptSuggestion s, {bool? rating, ValueChanged<bool>? onRate}) => MaterialApp(
        home: Scaffold(body: PromptCard(suggestion: s, rating: rating, onRate: onRate ?? (_) {})),
      );

  const ai = PromptSuggestion(
    kind: SuggestionKind.ai,
    category: PromptCategory.sleep,
    prompt: 'What helps you wind down on your best nights?',
    reason: 'Your mood dipped on 2 days tagged Sleep.',
  );

  testWidgets('AI prompt is labeled and shows its reason', (tester) async {
    await tester.pumpWidget(host(ai));
    expect(find.text('Reflective prompt (AI suggested)'), findsOneWidget);
    expect(find.textContaining('wind down'), findsOneWidget);
    expect(find.textContaining('Why you are seeing this: Your mood dipped'), findsOneWidget);
  });

  testWidgets('baseline prompt is labeled as the daily prompt, not AI', (tester) async {
    await tester.pumpWidget(host(const PromptSuggestion(
      kind: SuggestionKind.baseline,
      category: PromptCategory.general,
      prompt: baselinePrompt,
      reason: 'Not enough data yet (2 of 5 check ins), so this is the daily prompt.',
    )));
    expect(find.text('Daily prompt'), findsOneWidget);
    expect(find.textContaining('AI suggested'), findsNothing);
  });

  testWidgets('crisis case shows support, not a prompt or rating', (tester) async {
    await tester.pumpWidget(host(const PromptSuggestion(
      kind: SuggestionKind.crisis,
      category: PromptCategory.general,
      prompt: '',
      reason: 'Your last few check ins were very low.',
    )));
    expect(find.byKey(const Key('prompt-crisis')), findsOneWidget);
    expect(find.textContaining('988'), findsOneWidget);
    expect(find.text('Helpful?'), findsNothing);
  });

  testWidgets('tapping Yes and No reports the rating', (tester) async {
    final ratings = <bool>[];
    await tester.pumpWidget(host(ai, onRate: ratings.add));
    await tester.tap(find.text('Yes'));
    await tester.tap(find.text('No'));
    expect(ratings, [true, false]);
  });
}
