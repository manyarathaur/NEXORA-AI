import 'dart:convert';

import 'package:flutter/material.dart';
import 'app_session.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class VivaScreen extends StatefulWidget {
  const VivaScreen({super.key});

  @override
  State<VivaScreen> createState() => _VivaScreenState();
}

class _VivaScreenState extends State<VivaScreen> {
  final _topic = TextEditingController();
  final _answer = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  String _level = 'Medium';
  String _question = '';
  String _feedback = '';
  String _summary = '';
  String? _error;
  int _count = 5;
  int? _score;
  int _answered = 0;
  final List<int> _scores = [];
  bool _resultSaved = false;
  bool _started = false;
  bool _done = false;
  bool _loading = false;
  bool _voiceMode = false;
  bool _listening = false;
  bool _speechInitialized = false;
  bool _speechAvailable = false;

  List<Map<String, String>> _history = [];

  static const _url = 'http://127.0.0.1:8000/viva-turn';

  Future<Map<String, dynamic>> _request(
    List<Map<String, String>> history,
  ) async {
    final response = await http
        .post(
          Uri.parse(_url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'topic': _topic.text.trim(),
            'level': _level,
            'count': _count,
            'history': history,
          }),
        )
        .timeout(const Duration(seconds: 90));

    final decoded = jsonDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map
          ? decoded['detail']?.toString() ?? response.body
          : response.body;
      throw Exception(message);
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected response from the Viva server.');
    }

    return decoded;
  }

  Future<void> _readQuestion() async {
    if (_question.trim().isEmpty) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.speak(_question);
    } catch (e) {
      if (mounted)
        setState(() => _error = 'Could not read the question aloud: $e');
    }
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    try {
      if (!_speechInitialized) {
        _speechAvailable = await _speech.initialize(
          onStatus: (status) {
            if (status == 'notListening' && mounted) {
              setState(() => _listening = false);
            }
          },
          onError: (error) {
            if (mounted) {
              setState(() {
                _listening = false;
                _error = 'Microphone error: ${error.errorMsg}';
              });
            }
          },
        );
        _speechInitialized = true;
      }

      final available = _speechAvailable;
      if (!available) {
        if (mounted) {
          setState(
            () => _error = 'Speech recognition is unavailable. Check microphone permissions.',
          );
        }
        return;
      }

      if (!mounted) return;
      setState(() {
        _error = null;
        _listening = true;
      });

      await _speech.listen(
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        onResult: (result) {
          if (mounted) {
            setState(() => _answer.text = result.recognizedWords);
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _listening = false;
          _error = 'Could not start the microphone: $e';
        });
      }
    }
  }

  Future<void> _begin() async {
    if (_topic.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a viva topic.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _feedback = '';
      _summary = '';
      _score = null;
      _answered = 0;
      _scores.clear();
      _resultSaved = false;
      _done = false;
      _history = [];
    });

    try {
      final data = await _request([]);
      if (!mounted) return;

      setState(() {
        _question = data['question']?.toString() ?? '';
        _started = _question.isNotEmpty;
        _done = data['done'] == true;
        _summary = data['summary']?.toString() ?? '';
        _feedback = data['feedback']?.toString() ?? '';
        _score = int.tryParse(data['score']?.toString() ?? '');
        if (!_started && !_done) {
          _error = 'The server did not return a question.';
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not start the viva: $e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitAnswer() async {
    final answer = _answer.text.trim();
    if (answer.isEmpty || _loading || _done) return;

    final updatedHistory = [
      ..._history,
      {'question': _question, 'answer': answer},
    ];

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _request(updatedHistory);
      if (!mounted) return;

      setState(() {
        _history = updatedHistory;
        _answered++;
        _feedback = data['feedback']?.toString() ?? '';
        final answerScore = int.tryParse(data['score']?.toString() ?? '');
        _score = answerScore;
        if (answerScore != null) _scores.add(answerScore);
        _question = data['question']?.toString() ?? '';
        _done = data['done'] == true;
        _summary = data['summary']?.toString() ?? '';
        _answer.clear();

        if (!_done && _question.isEmpty) {
          _error = 'The server did not return the next question.';
        }
      });
      if (_done) await _saveVivaResult();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not submit your answer: $e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveVivaResult() async {
    if (_resultSaved || _scores.isEmpty) return;

    final token = AppSession.token;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Viva completed, but your login session is missing. Please log in again.');
      return;
    }

    final averageScore = (_scores.reduce((a, b) => a + b) / _scores.length) * 10;

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/results'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'module': 'viva',
          'title': _topic.text.trim(),
          'score': double.parse(averageScore.toStringAsFixed(1)),
          'details': {
            'level': _level,
            'answered': _answered,
            'summary': _summary,
          },
        }),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        _resultSaved = true;
      } else {
        setState(() => _error = 'Viva completed, but saving the result failed: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Viva completed, but the result could not be saved: $e');
      }
    }
  }

  void _reset() {
    setState(() {
      _started = false;
      _done = false;
      _loading = false;
      _question = '';
      _feedback = '';
      _summary = '';
      _error = null;
      _score = null;
      _answered = 0;
      _scores.clear();
      _resultSaved = false;
      _history = [];
      _answer.clear();
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    _topic.dispose();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF13339A);
    const bg = Color(0xFFF6F8FC);
    const ink = Color(0xFF17233F);
    const muted = Color(0xFF68748B);
    const border = Color(0xFFDCE3F0);
    const paleBlue = Color(0xFFEAF0FF);

    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: muted,
          fontSize: 11,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    Widget choiceCard({
      required IconData icon,
      required String title,
      required String subtitle,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: _loading ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: selected ? blue : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? blue : border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? Colors.white : blue, size: 25),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: selected ? Colors.white : ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: selected ? Colors.white70 : muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget pillChoice({
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: _loading ? null : onTap,
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? blue : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: selected ? blue : border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    InputDecoration fieldDecoration({
      required String label,
      required String hint,
      required IconData icon,
    }) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: blue),
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(color: muted),
        hintStyle: const TextStyle(color: Color(0xFF9AA4B6), fontSize: 13),
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: blue, width: 1.6),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 44),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded, color: ink),
                        tooltip: 'Back',
                      ),
                      const Spacer(),
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: blue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'NEXORA AI',
                        style: TextStyle(
                          color: ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: paleBlue,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: blue, size: 15),
                        SizedBox(width: 7),
                        Text(
                          'VIVA PRACTICE STUDIO',
                          style: TextStyle(
                            color: blue,
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 43,
                        height: 1.12,
                        letterSpacing: -1.2,
                        fontWeight: FontWeight.w900,
                      ),
                      children: [
                        const TextSpan(
                          text: 'AI Viva ',
                          style: TextStyle(color: ink),
                        ),
                        const TextSpan(
                          text: 'Examiner',
                          style: TextStyle(color: blue),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                  const Text(
                    'Practise your answers, build confidence, and get feedback as you prepare for your next viva.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 14,
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: 25),

                  if (!_started && !_done) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.tune_rounded, color: blue, size: 22),
                              SizedBox(width: 10),
                              Text(
                                'Set up your session',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose your answering style and customise your practice.',
                            style: TextStyle(
                              color: muted,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 25),
                          sectionLabel('01  ·  Answering style'),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              choiceCard(
                                icon: Icons.keyboard_alt_outlined,
                                title: 'Text mode',
                                subtitle: 'Type and review your answers',
                                selected: !_voiceMode,
                                onTap: () => setState(() => _voiceMode = false),
                              ),
                              const SizedBox(width: 12),
                              choiceCard(
                                icon: Icons.mic_none_rounded,
                                title: 'Voice mode',
                                subtitle: 'Speak and review your transcript',
                                selected: _voiceMode,
                                onTap: () => setState(() => _voiceMode = true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 25),
                          sectionLabel('02  ·  Your subject'),
                          TextField(
                            controller: _topic,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(color: ink, fontSize: 14),
                            decoration: fieldDecoration(
                              label: 'Viva topic',
                              hint: 'e.g. DBMS, Machine Learning, C Programming',
                              icon: Icons.menu_book_rounded,
                            ),
                          ),
                          const SizedBox(height: 25),
                          sectionLabel('03  ·  Difficulty'),
                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: ['Easy', 'Medium', 'Hard']
                                .map(
                                  (level) => pillChoice(
                                    label: level,
                                    selected: _level == level,
                                    onTap: () => setState(() => _level = level),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 25),
                          sectionLabel('04  ·  Number of questions'),
                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: [5, 8, 10]
                                .map(
                                  (count) => pillChoice(
                                    label: '$count questions',
                                    selected: _count == count,
                                    onTap: () => setState(() => _count = count),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                              onPressed: _loading ? null : _begin,
                              icon: Icon(
                                _loading
                                    ? Icons.hourglass_top_rounded
                                    : Icons.arrow_forward_rounded,
                              ),
                              label: Text(
                                _loading ? 'Preparing your viva...' : 'Start Viva Practice',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_started && !_done) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.track_changes_rounded, color: blue),
                              const SizedBox(width: 9),
                              const Expanded(
                                child: Text(
                                  'YOUR VIVA SESSION',
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 11,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Text(
                                '${(_answered + 1).clamp(1, _count)} / $_count',
                                style: const TextStyle(
                                  color: blue,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: (_answered / _count).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: paleBlue,
                              valueColor: const AlwaysStoppedAnimation<Color>(blue),
                            ),
                          ),
                          const SizedBox(height: 23),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F6FF),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE1E8FC)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'YOUR QUESTION',
                                  style: TextStyle(
                                    color: blue,
                                    fontSize: 10,
                                    letterSpacing: 1.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _question,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 21,
                                    height: 1.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 17),
                                OutlinedButton.icon(
                                  onPressed: _loading ? null : _readQuestion,
                                  icon: const Icon(Icons.volume_up_rounded, size: 19),
                                  label: const Text('Read question aloud'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: blue,
                                    side: const BorderSide(color: border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 25),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Your answer',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (_voiceMode)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _listening
                                        ? const Color(0xFFFFE9E9)
                                        : paleBlue,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _listening ? Icons.mic : Icons.mic_none,
                                        size: 14,
                                        color: _listening
                                            ? Colors.red
                                            : blue,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _listening ? 'Recording' : 'Voice mode',
                                        style: TextStyle(
                                          color: _listening
                                              ? Colors.red
                                              : blue,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _answer,
                            minLines: 5,
                            maxLines: 9,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 14,
                              height: 1.6,
                            ),
                            decoration: fieldDecoration(
                              label: _voiceMode ? 'Your transcribed answer' : 'Write your answer',
                              hint: _voiceMode
                                  ? 'Start recording, then review your transcript here...'
                                  : 'Explain the concept in your own words. Add details and examples...',
                              icon: Icons.edit_note_rounded,
                            ).copyWith(
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 82),
                                child: Icon(Icons.edit_note_rounded, color: blue),
                              ),
                              alignLabelWithHint: true,
                            ),
                          ),
                          if (_voiceMode) ...[
                            const SizedBox(height: 13),
                            SizedBox(
                              width: double.infinity,
                              height: 49,
                              child: OutlinedButton.icon(
                                onPressed: _loading ? null : _toggleListening,
                                icon: Icon(
                                  _listening ? Icons.stop_rounded : Icons.mic_rounded,
                                ),
                                label: Text(
                                  _listening ? 'Stop recording' : 'Speak your answer',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _listening ? Colors.red : blue,
                                  side: BorderSide(
                                    color: _listening ? Colors.red : blue,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 53,
                            child: ElevatedButton.icon(
                              onPressed: _loading ? null : _submitAnswer,
                              icon: const Icon(Icons.send_rounded),
                              label: Text(
                                _loading ? 'Checking your answer...' : 'Submit answer',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_loading) ...[
                    const SizedBox(height: 18),
                    const Center(
                      child: CircularProgressIndicator(color: blue),
                    ),
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'Preparing your next step...',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ),
                  ],

                  if (_feedback.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: paleBlue,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(
                                  Icons.insights_rounded,
                                  color: blue,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Answer feedback',
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      'Review and improve your response',
                                      style: TextStyle(color: muted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              if (_score != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: paleBlue,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$_score/10',
                                    style: const TextStyle(
                                      color: blue,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _feedback,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 14,
                              height: 1.7,
                            ),
                          ),
                          if (_score != null) ...[
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: LinearProgressIndicator(
                                value: (_score!.clamp(0, 10)) / 10,
                                minHeight: 7,
                                backgroundColor: paleBlue,
                                valueColor: const AlwaysStoppedAnimation<Color>(blue),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  if (_done) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: paleBlue,
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Icon(
                              Icons.emoji_events_rounded,
                              color: blue,
                              size: 29,
                            ),
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'Viva completed!',
                            style: TextStyle(
                              color: ink,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _summary.isEmpty
                                ? 'You have finished your practice session.'
                                : _summary,
                            style: const TextStyle(
                              color: muted,
                              fontSize: 14,
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: 23),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _reset,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Practise again'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFFD5D5)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFB42318),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Color(0xFFB42318),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_started && !_done)
                      TextButton(
                        onPressed: _loading ? null : _begin,
                        child: const Text('Try again'),
                      )
                    else if (_started && !_done)
                      TextButton(
                        onPressed: _loading ? null : _submitAnswer,
                        child: const Text('Retry submission'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
