import 'package:flutter/material.dart';

class InterviewReportScreen extends StatelessWidget {
  final Map<String, dynamic> report;

  const InterviewReportScreen({
    super.key,
    required this.report,
  });

  static const Color bg = Color(0xFF071226);
  static const Color card = Color(0xFF101F39);
  static const Color accent = Color(0xFFB3D4FF);

  @override
  Widget build(BuildContext context) {
    final scores = Map<String, dynamic>.from(report['scores'] ?? {});
    final transcript = (report['transcript'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        title: const Text(
          'Interview Performance Report',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              _overallScore(report['overall_score']),
              const SizedBox(height: 22),
              const Text(
                'Performance Breakdown',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...[
                ['Communication', 'communication'],
                ['Clarity', 'clarity'],
                ['Relevance', 'relevance'],
                ['Answer Structure', 'answer_structure'],
                ['Completeness', 'completeness'],
              ].map((item) => _scoreCard(
                    item[0],
                    scores[item[1]],
                  )),
              const SizedBox(height: 18),
              _section(
                'Interview Summary',
                Icons.summarize_rounded,
                [report['summary']?.toString() ?? 'No summary available.'],
              ),
              _section(
                'Your Strengths',
                Icons.stars_rounded,
                _items(report['strengths']),
              ),
              _section(
                'Areas to Improve',
                Icons.trending_up_rounded,
                _items(report['improvements']),
              ),
              _section(
                'Personalised Practice Plan',
                Icons.assignment_turned_in_rounded,
                _items(report['practice_plan']),
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                collapsedBackgroundColor: card,
                backgroundColor: card,
                collapsedShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                iconColor: accent,
                collapsedIconColor: accent,
                title: const Text(
                  'Interview Transcript',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                children: transcript.map((message) {
                  final speaker = message['speaker']?.toString() ?? '';
                  final isUser = speaker.toLowerCase() == 'you';
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(12, 5, 12, 8),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF13339A)
                          : const Color(0xFF203452),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          speaker,
                          style: const TextStyle(
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          message['text']?.toString() ?? '',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Back to Interview'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: const BorderSide(color: accent),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overallScore(dynamic value) {
    final score = (value is num ? value.toDouble() : 0.0)
        .clamp(0.0, 10.0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF13339A), Color(0xFF203F83)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text(
            'OVERALL PERFORMANCE',
            style: TextStyle(
              color: accent,
              letterSpacing: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${score.toStringAsFixed(0)}/10',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Based on your interview answers',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _scoreCard(String title, dynamic value) {
    final score = (value is num ? value.toDouble() : 0.0)
        .clamp(0.0, 10.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF29416B)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${score.toStringAsFixed(0)}/10',
                style: const TextStyle(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: score / 10,
            minHeight: 7,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.white12,
            color: const Color(0xFF477BFF),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, List<String> items) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF29416B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: accent)),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _items(dynamic value) {
    if (value is! List) return ['No information available.'];
    final result = value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
    return result.isEmpty ? ['No information available.'] : result;
  }
}
