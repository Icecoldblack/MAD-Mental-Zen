/// Vetted reflective prompts for the Featured AI Logic (#13).
/// The engine only ever picks from this list; it never generates free text.
enum PromptCategory { general, gratitude, stress, sleep, wins, social }

const promptBank = <PromptCategory, List<String>>{
  PromptCategory.general: [
    "What's one thing on your mind today?",
  ],
  PromptCategory.gratitude: [
    'What is one small thing that went right today?',
    'Who made your week a little easier, and how?',
    'What is something you are looking forward to?',
    'Name three ordinary things you are glad you have.',
    'What part of today would you want to repeat?',
    'What is a comfort you sometimes take for granted?',
    'What made you smile recently, even for a second?',
  ],
  PromptCategory.stress: [
    'What is weighing on you most right now, and what is one small next step?',
    'Which worry is in your control, and which is not?',
    'What would you tell a friend who felt the way you feel today?',
    'What could you take off your plate this week?',
    'When did you last feel calm? What was different then?',
    'Write down everything on your mind, then circle the one thing that matters most.',
    'What is one kind thing you can do for yourself tonight?',
    'What does a realistic good enough look like for tomorrow?',
  ],
  PromptCategory.sleep: [
    'How have your nights been lately, and what gets in the way of rest?',
    'What could a calmer last hour before bed look like?',
    'What thoughts tend to keep you up? Try writing them down here.',
    'What helps you wind down on your best nights?',
    'If you could change one thing about your sleep routine, what would it be?',
    'How does a tired day feel different from a rested one for you?',
  ],
  PromptCategory.wins: [
    'Your mood has been lifting. What do you think is helping?',
    'What is a win from this week, big or small?',
    'What did you handle better than you expected?',
    'What habit has been working for you lately?',
    'Who would you like to share a recent good moment with?',
    'What are you proud of right now?',
    'How can you keep this good stretch going?',
  ],
  PromptCategory.social: [
    'Who do you feel most like yourself around?',
    'Is there someone you have been meaning to reach out to?',
    'How did time with other people affect your mood this week?',
    'What kind of connection would feel good right now?',
    'Was there a moment this week you felt left out or misunderstood?',
    'What makes a conversation feel good to you?',
  ],
};

/// The non AI baseline: one fixed prompt, every day.
const baselinePrompt = "What's one thing on your mind today?";
