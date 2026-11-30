/// A vetted wellness resource (#9). Kept in the app instead of Firestore so the
/// list cannot be edited by users and works offline.
class WellnessResource {
  const WellnessResource({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.source,
    required this.url,
    this.isCrisis = false,
  });

  final String id;
  final String title;
  final String category;
  final String summary;
  final String source;
  final String url;
  final bool isCrisis;

  static const categories = ['Breathing', 'Sleep', 'Stress', 'Crisis'];
}

const crisisResource = WellnessResource(
  id: 'crisis-988',
  title: 'Need help now? Call or text 988',
  category: 'Crisis',
  summary: 'Free, confidential support 24/7 from the 988 Suicide and Crisis Lifeline. '
      'If you are in immediate danger, call 911.',
  source: '988 Suicide and Crisis Lifeline',
  url: 'https://988lifeline.org',
  isCrisis: true,
);

const wellnessResources = <WellnessResource>[
  crisisResource,
  WellnessResource(
    id: 'crisis-text',
    title: 'Crisis Text Line',
    category: 'Crisis',
    summary: 'Text HOME to 741741 to reach a trained crisis counselor any time.',
    source: 'Crisis Text Line',
    url: 'https://www.crisistextline.org',
    isCrisis: true,
  ),
  WellnessResource(
    id: 'gsu-counseling',
    title: 'GSU Counseling Center',
    category: 'Stress',
    summary: 'Free counseling, workshops and crisis support for Georgia State students.',
    source: 'Georgia State University',
    url: 'https://counseling.gsu.edu',
  ),
  WellnessResource(
    id: 'nimh-care',
    title: 'Caring for your mental health',
    category: 'Stress',
    summary: 'Practical self care steps and signs it may be time to reach out for help.',
    source: 'National Institute of Mental Health',
    url: 'https://www.nimh.nih.gov/health/topics/caring-for-your-mental-health',
  ),
  WellnessResource(
    id: 'box-breathing',
    title: 'Box breathing, 4 minutes',
    category: 'Breathing',
    summary: 'Breathe in for 4, hold for 4, out for 4, hold for 4. Repeat for a few minutes to slow down.',
    source: 'Cleveland Clinic',
    url: 'https://health.clevelandclinic.org/box-breathing-benefits',
  ),
  WellnessResource(
    id: 'belly-breathing',
    title: 'Belly breathing to calm down',
    category: 'Breathing',
    summary: 'Slow breaths that fill your belly instead of your chest can help ease tension.',
    source: 'Cleveland Clinic',
    url: 'https://my.clevelandclinic.org/health/articles/9445-diaphragmatic-breathing',
  ),
  WellnessResource(
    id: 'sleep-habits',
    title: 'Wind down before bed',
    category: 'Sleep',
    summary: 'Simple habits for better sleep: a steady schedule, less screen time at night and a cool, dark room.',
    source: 'CDC',
    url: 'https://www.cdc.gov/sleep',
  ),
  WellnessResource(
    id: 'exam-stress',
    title: 'Handling exam stress',
    category: 'Stress',
    summary: 'Break studying into chunks, take short breaks, and get sleep before the exam.',
    source: 'NIMH',
    url: 'https://www.nimh.nih.gov/health/publications/so-stressed-out-fact-sheet',
  ),
];

/// Resources for a category, or all when [category] is null.
/// Crisis resources always come first.
List<WellnessResource> filterResources(List<WellnessResource> all, String? category) {
  final list = category == null ? [...all] : all.where((r) => r.category == category).toList();
  list.sort((a, b) => (b.isCrisis ? 1 : 0) - (a.isCrisis ? 1 : 0));
  return list;
}
