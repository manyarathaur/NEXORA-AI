import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'interview_report_screen.dart';
import 'app_session.dart';

class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  static const Color bg = Color(0xFF071226);
  static const Color primary = Color(0xFF13339A);
  static const Color accent = Color(0xFFB3D4FF);

  final AudioRecorder _recorder = AudioRecorder();
  final SoLoud _audio = SoLoud.instance;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _socketSubscription;
  StreamSubscription<Uint8List>? _micSubscription;

  AudioSource? _audioSource;

  bool _connecting = false;
  bool _interviewing = false;
  bool _finishing = false;

  String _status = 'Ready for your HR interview';
  final String _role = 'Student / Fresher';
  final String _goal = 'Placement interview';

 

  final List<Map<String, String>> _messages = [];

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  Future<void> _cleanup() async {
    await _micSubscription?.cancel();
    await _socketSubscription?.cancel();

    try {
      await _recorder.dispose();
    } catch (_) {}

    try {
      await _socket?.close();
    } catch (_) {}

    try {
      if (_audio.isInitialized && _audioSource != null) {
        await _audio.disposeSource(_audioSource!);
      }
    } catch (_) {}
  }

  void _addMessage(String speaker, String text) {
    if (!mounted || text.trim().isEmpty) return;

    setState(() {
      _messages.add({
        'speaker': speaker,
        'text': text.trim(),
      });
    });
  }

  Future<void> _startInterview() async {
    if (_connecting || _interviewing) return;

    setState(() {
      _connecting = true;
      _status = 'Connecting to your AI interviewer...';
      _messages.clear();
    });

    try {
      final socket = await WebSocket.connect(
        'ws://127.0.0.1:8000/interview-live',
      );

      _socket = socket;

      await _audio.init();

      _audioSource = _audio.setBufferStream(
        sampleRate: 24000,
        channels: Channels.mono,
        format: BufferType.s16le,
        bufferingType: BufferingType.released,
      );

      _audio.play(_audioSource!);

      _socket!.add(jsonEncode({
        'role': _role,
        'goal': _goal,
      }));

      _socketSubscription = _socket!.listen(
        _handleServerMessage,
        onError: (error) {
          if (mounted) {
            setState(() {
              _status = 'Connection error. Please try again.';
              _interviewing = false;
            });
          }
        },
        onDone: () {
          if (mounted) {
            setState(() {
              _interviewing = false;
              _connecting = false;
              _status = 'Interview disconnected';
            });
          }
        },
      );

      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission was not granted.');
      }

      final microphoneStream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );

      _micSubscription = microphoneStream.listen(
        (chunk) {
          if (_socket != null && _interviewing) {
            _socket!.add(chunk);

            debugPrint(
              'NEXORA MIC: Sending ${chunk.length} bytes',
            );
          }
        },
        onError: (error) {
          debugPrint('NEXORA MIC ERROR: $error');
        },
        onDone: () {
          debugPrint('NEXORA MIC STREAM CLOSED');
        },
      );

      if (!mounted) return;

      setState(() {
        _connecting = false;
        _interviewing = true;
        _status = 'Listening to your HR interviewer...';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _connecting = false;
        _interviewing = false;
        _status = 'Could not start interview: $error';
      });

      await _cleanup();
    }
  }

  void _handleServerMessage(dynamic message) {
    if (!mounted) return;

    if (message is List<int>) {
      final bytes = Uint8List.fromList(message);

      if (_audioSource != null && _audio.isInitialized) {
        _audio.addAudioDataStream(_audioSource!, bytes);
      }

      return;
    }

    if (message is! String) return;

    try {
      final data = jsonDecode(message) as Map<String, dynamic>;
      final type = data['type'];

      switch (type) {
        case 'ready':
          setState(() {
            _status = 'Your HR interviewer is ready';
          });
          break;

        

        case 'candidate_transcription':
          _addMessage('You', data['text'] ?? '');
          break;

        case 'interviewer_transcription':
          _addMessage('NEXORA HR', data['text'] ?? '');
          break;

        case 'interrupted':
          if (_audioSource != null) {
            _audio.resetBufferStream(_audioSource!);
          }
          setState(() {
            _status = 'You can speak — interviewer interrupted';
          });
          break;

        case 'turn_complete':
          setState(() {
            _status = 'Your turn to respond';
          });
          break;

        case 'error':
          setState(() {
            _status = data['message'] ?? 'Interview connection failed';
          });
          break;
      }
    } catch (_) {}
  }

  Future<void> _endInterview() async {
    if (!_interviewing || _finishing) return;

    setState(() {
      _finishing = true;
      _status = 'Preparing your interview summary...';
    });

    _socket?.add(jsonEncode({'type': 'finish'}));

    await Future.delayed(const Duration(seconds: 20));

    if (!mounted) return;

    // Preserve the complete conversation before closing the connection.
    final transcript = _messages
        .map((message) => Map<String, String>.from(message))
        .toList();

    await _cleanup();

    if (!mounted) return;

    setState(() {
      _interviewing = false;
      _finishing = false;
      _connecting = false;
      _status = 'Generating your interview feedback report...';
    });

    try {
      final response = await http
          .post(
            Uri.parse('http://127.0.0.1:8000/interview-feedback'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'role': _role,
              'goal': _goal,
              'transcript': transcript,
            }),
          )
          .timeout(const Duration(seconds: 75));

      if (response.statusCode != 200) {
        throw Exception('Report request failed (${response.statusCode}): ${response.body}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw Exception('The report response was invalid.');
      }

      if (!mounted) return;

      final report = Map<String, dynamic>.from(decoded);

      final token = AppSession.token;
      if (token != null && token.isNotEmpty) {
        try {
          final rawScore = num.tryParse(
            report['overall_score']?.toString() ?? '',
          );
          if (rawScore == null || rawScore < 0 || rawScore > 10) {
            throw Exception('Interview score is invalid.');
          }

          final saveResponse = await http.post(
            Uri.parse('http://127.0.0.1:8000/results'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'module': 'interview',
              'title': '$_role - $_goal',
              'score': rawScore * 10,
              'details': {
                'role': _role,
                'goal': _goal,
                'scores': report['scores'],
                'strengths': report['strengths'],
                'improvements': report['improvements'],
                'practice_plan': report['practice_plan'],
                'summary': report['summary'],
              },
            }),
          ).timeout(const Duration(seconds: 20));

          if (saveResponse.statusCode != 200 && mounted) {
            setState(() {
              _status = 'Report ready, but saving the result failed.';
            });
          }
        } catch (saveError) {
          if (mounted) {
            setState(() {
              _status = 'Report ready, but the result could not be saved.';
            });
          }
        }
      } else {
        setState(() {
          _status = 'Report ready, but your login session is missing.';
        });
      }


      setState(() {
        _status = 'Interview completed — report ready!';
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InterviewReportScreen(report: report),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _status = 'Interview completed — feedback report unavailable.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not generate your report. Please check the backend and try again. ($error)',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'HR Interview',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 12),
                const Icon(
                  Icons.record_voice_over_rounded,
                  color: accent,
                  size: 58,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Your Personal AI HR Interviewer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: accent),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101F39),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF29416B),
                      ),
                    ),
                    child: _messages.isEmpty
                        ? const Center(
                            child: Text(
                              'Your interview conversation will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white54),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message = _messages[index];
                              final isUser = message['speaker'] == 'You';

                              return Align(
                                alignment: isUser
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 560,
                                  ),
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  padding: const EdgeInsets.all(13),
                                  decoration: BoxDecoration(
                                    color: isUser
                                        ? primary
                                        : const Color(0xFF203452),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        message['speaker']!,
                                        style: const TextStyle(
                                          color: accent,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        message['text']!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 22),
                if (!_interviewing)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _connecting ? null : _startInterview,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        _connecting ? 'Connecting...' : 'Start HR Interview',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF477BFF),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _finishing ? null : _endInterview,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: Text(
                        _finishing ? 'Finishing...' : 'End Interview',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}