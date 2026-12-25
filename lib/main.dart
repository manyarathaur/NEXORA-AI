import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dart:math';
import 'dart:ui' as ui;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

import 'viva_screen.dart';
import 'interview_screen.dart';
import 'app_session.dart';

void main() {
  runApp(const NexoraAI());
}

class NexoraAI extends StatelessWidget {
  const NexoraAI({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nexora AI',
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bg = Color(0xFF13339A);
  static const Color _accent = Color(0xFFB3D4FF);

  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Fade + slide up, played between start and end (0.0 to 1.0 of the timeline)
  Widget _reveal(double start, double end, Widget child) {
    final anim = _c.drive(
      CurveTween(curve: Interval(start, end, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  Widget _line(String lead, String highlight, double size) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$lead  ',
              style: const TextStyle(color: Colors.white),
            ),
            TextSpan(
              text: highlight,
              style: const TextStyle(color: _accent),
            ),
          ],
          style: GoogleFonts.playfairDisplay(
            fontSize: size,
            fontWeight: FontWeight.w800,
          ),
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  Widget _hamburger() {
    Widget bar() => Container(width: 26, height: 2, color: Colors.white);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        bar(),
        const SizedBox(height: 7),
        bar(),
        const SizedBox(height: 7),
        bar(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final scale = (w / 1100).clamp(0.55, 1.2);

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // Subtle grain texture
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _GrainPainter()),
              ),
            ),
          ),

          SafeArea(
            child: Stack(
              children: [
                // Logo, top-left
                Positioned(
                  top: 24,
                  left: 32,
                  child: _reveal(
                    0.0,
                    0.3,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'N',
                          style: GoogleFonts.playfairDisplay(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white,
                            decorationThickness: 2,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Container(width: 3, height: 3, color: Colors.white),
                      ],
                    ),
                  ),
                ),

                // Hamburger, top-right
                Positioned(
                  top: 30,
                  right: 32,
                  child: _reveal(
                    0.0,
                    0.3,
                    GestureDetector(onTap: () {}, child: _hamburger()),
                  ),
                ),

                // Content
                Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 64 * scale),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _reveal(
                            0.1,
                            0.5,
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text.rich(
                                TextSpan(
                                  children: const [
                                    TextSpan(
                                      text: 'NEXORA ',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    TextSpan(
                                      text: 'AI',
                                      style: TextStyle(color: _accent),
                                    ),
                                  ],
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 96 * scale,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1,
                                  ),
                                ),
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),

                          SizedBox(height: 64 * scale),

                          _reveal(
                            0.35,
                            0.65,
                            _line(
                              'Afraid of Messing up during VIVA / Interview?',
                              'WE GOT YOU!!',
                              22 * scale,
                            ),
                          ),
                          SizedBox(height: 26 * scale),
                          _reveal(
                            0.45,
                            0.7,
                            Container(width: 56, height: 2, color: _accent),
                          ),
                          SizedBox(height: 26 * scale),
                          _reveal(
                            0.55,
                            0.85,
                            _line(
                              'Wanna check YOUR knowledge?',
                              'WE GOT YOU!!',
                              22 * scale,
                            ),
                          ),

                          SizedBox(height: 72 * scale),

                          _reveal(
                            0.7,
                            1.0,
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                              style: ButtonStyle(
                                // Hover: fills white, text turns blue
                                foregroundColor:
                                    WidgetStateProperty.resolveWith(
                                      (s) => s.contains(WidgetState.hovered)
                                          ? _bg
                                          : Colors.white,
                                    ),
                                backgroundColor:
                                    WidgetStateProperty.resolveWith(
                                      (s) => s.contains(WidgetState.hovered)
                                          ? Colors.white
                                          : Colors.transparent,
                                    ),
                                overlayColor: const WidgetStatePropertyAll(
                                  Colors.transparent,
                                ),
                                side: const WidgetStatePropertyAll(
                                  BorderSide(color: Colors.white, width: 1.6),
                                ),
                                padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(
                                    horizontal: 30,
                                    vertical: 16,
                                  ),
                                ),
                                shape: const WidgetStatePropertyAll(
                                  StadiumBorder(),
                                ),
                                animationDuration: const Duration(
                                  milliseconds: 250,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "LET'S GET STARTED",
                                    style: GoogleFonts.montserrat(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Icon(Icons.arrow_forward, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Very faint static noise so the blue doesn't look like a flat digital fill
class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final paint = Paint()
      ..strokeWidth = 1.2
      ..color = const Color.fromRGBO(255, 255, 255, 0.05);
    final count = (size.width * size.height / 120).toInt();
    final points = List<Offset>.generate(
      count,
      (_) =>
          Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
    );
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _bg = Color(0xFFF8F9FC);
  static const Color _blue = Color(0xFF13339A);
  static const Color _ink = Color(0xFF111827);
  static const Color _line = Color(0xFFD5DBE8);

  bool _hidePassword = true;
  bool _isLoading = false;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Please enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;

      if (response.statusCode == 200 && data['success'] == true) {
        AppSession.token = data['token'];
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        _showMessage(data['detail'] ?? 'Login failed. Please try again.');
      }
    } catch (_) {
      _showMessage('Could not connect to NEXORA AI. Check that the backend is running.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showRegisterDialog() async {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool loading = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Create your account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (at least 8 characters)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(dialogContext),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: loading ? null : () async {
                final email = emailController.text.trim();
                final password = passwordController.text;

                if (email.isEmpty || password.isEmpty) {
                  _showMessage('Please enter an email and password.');
                  return;
                }

                setDialogState(() => loading = true);
                bool dialogClosed = false;
                try {
                  final response = await http.post(
                    Uri.parse('http://127.0.0.1:8000/register'),
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode({'email': email, 'password': password}),
                  );

                  final data = jsonDecode(response.body);
                  if (!mounted || !dialogContext.mounted) return;

                  if (response.statusCode == 200 && data['success'] == true) {
                    dialogClosed = true;
                    Navigator.pop(dialogContext);
                    _showMessage('Account created! You can now log in.');
                  } else {
                    _showMessage(data['detail'] ?? 'Registration failed.');
                  }
                } catch (_) {
                  _showMessage('Could not connect to NEXORA AI. Check that the backend is running.');
                } finally {
                  if (!dialogClosed && mounted && dialogContext.mounted) {
                    setDialogState(() => loading = false);
                  }
                }
              },
              child: Text(loading ? 'CREATING...' : 'CREATE ACCOUNT'),
            ),
          ],
        ),
      ),
    );

    emailController.dispose();
    passwordController.dispose();
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.montserrat(
          color: _ink,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    );
  }

  InputDecoration _input(String hint, IconData icon, {Widget? suffix}) {
    OutlineInputBorder border(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(40),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.montserrat(
        color: const Color(0xFF9CA3AF),
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: _blue, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      enabledBorder: border(_line, 1.4),
      focusedBorder: border(_blue, 2),
      border: border(_line, 1.4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            // Back arrow, top-left
            Positioned(
              top: 20,
              left: 24,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: _ink),
              ),
            ),

            // Small N. logo, top-right
            Positioned(
              top: 30,
              right: 32,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'N',
                    style: GoogleFonts.playfairDisplay(
                      color: _blue,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.underline,
                      decorationColor: _blue,
                      decorationThickness: 2,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Container(width: 3, height: 3, color: _blue),
                ],
              ),
            ),

            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ---------- Centered header ----------
                      Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                            TextSpan(
                              children: const [
                                TextSpan(
                                  text: 'Welcome ',
                                  style: TextStyle(color: _ink),
                                ),
                                TextSpan(
                                  text: 'back',
                                  style: TextStyle(color: _blue),
                                ),
                              ],
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 52,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Continue your journey with NEXORA AI',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.playfairDisplay(
                          color: const Color(0xFF4B5563),
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 18),
                      Center(
                        child: Container(width: 56, height: 2, color: _blue),
                      ),
                      const SizedBox(height: 36),

                      // ---------- Form ----------
                      _label('EMAIL'),
                      TextField(
                        controller: _emailController,
                        cursorColor: _blue,
                        keyboardType: TextInputType.emailAddress,
                        style: GoogleFonts.montserrat(
                          color: _ink,
                          fontSize: 14,
                        ),
                        decoration: _input(
                          'Enter your email',
                          Icons.mail_outline,
                        ),
                      ),

                      const SizedBox(height: 20),

                      _label('PASSWORD'),
                      TextField(
                        controller: _passwordController,
                        cursorColor: _blue,
                        obscureText: _hidePassword,
                        style: GoogleFonts.montserrat(
                          color: _ink,
                          fontSize: 14,
                        ),
                        decoration: _input(
                          'Enter your password',
                          Icons.lock_outline,
                          suffix: IconButton(
                            onPressed: () {
                              setState(() => _hidePassword = !_hidePassword);
                            },
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: const Color(0xFF6B7280),
                              size: 20,
                            ),
                          ),
                        ),
                      ),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _showMessage(
                            'Password recovery is not available in this demo yet.',
                          ),
                          child: Text(
                            'Forgot password?',
                            style: GoogleFonts.montserrat(
                              color: _blue,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'LOGIN',
                                style: GoogleFonts.montserrat(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Center(
                        child: TextButton(
                          onPressed: _showRegisterDialog,
                          child: Text.rich(
                            TextSpan(
                              text: "Don't have an account?  ",
                              style: GoogleFonts.montserrat(
                                color: const Color(0xFF6B7280),
                                fontSize: 13,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Create one',
                                  style: GoogleFonts.montserrat(
                                    color: _blue,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                    decorationColor: _blue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Skill {
  final String name;
  final int score;
  const _Skill(this.name, this.score);
}

class _Result {
  final String type;
  final String title;
  final String date;
  final int score;
  const _Result(this.type, this.title, this.date, this.score);
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color _bg = Color(0xFF071226);
  static const Color _blue = Color(0xFF477BFF);
  static const Color _ink = Color(0xFFF3F6FF);
  static const Color _muted = Color(0xFF9BAAC5);
  static const Color _line = Color(0xFF243653);

  // ---------- SAMPLE DATA (replace with real results later) ----------
  static const List<double> _scores = [52, 58, 61, 60, 68, 72, 75, 78];
  static const List<String> _labels = [
    'S1',
    'S2',
    'S3',
    'S4',
    'S5',
    'S6',
    'S7',
    'S8',
  ];
  static const List<_Skill> _skills = [
    _Skill('Technical accuracy', 82),
    _Skill('Communication clarity', 71),
    _Skill('Time management', 66),
    _Skill('Confidence & pace', 58),
  ];
  static const List<_Result> _results = [
    _Result('VIVA', 'Operating Systems', '28 Sep', 78),
    _Result('ASSESSMENT', 'DBMS Basics', '25 Sep', 72),
    _Result('INTERVIEW', 'HR Round', '21 Sep', 68),
    _Result('VIVA', 'Computer Networks', '18 Sep', 61),
  ];

  void _soon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _blue,
        behavior: SnackBarBehavior.floating,
        content: Text(
          '$name is coming next',
          style: GoogleFonts.montserrat(color: Colors.white),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: GoogleFonts.montserrat(
        color: const Color(0xFFF3F6FF),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    );
  }

  Widget _split(bool wide, Widget a, Widget b, {int flexA = 3, int flexB = 2}) {
    if (!wide) {
      return Column(children: [a, const SizedBox(height: 20), b]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: flexA, child: a),
          const SizedBox(width: 20),
          Expanded(flex: flexB, child: b),
        ],
      ),
    );
  }

  Widget _tiles(BuildContext context, bool wide) {
    final tiles = [
      _ActionTile(
        icon: Icons.record_voice_over_outlined,
        title: 'Viva',
        subtitle: 'Answer examiner-style questions out loud',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const VivaScreen()),
        ),
      ),
      _ActionTile(
        icon: Icons.quiz_outlined,
        title: 'Assessment',
        subtitle: 'Test your knowledge and find the gaps',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AssessmentScreen()),
        ),
      ),
      _ActionTile(
        icon: Icons.work_outline,
        title: 'Interview',
        subtitle: 'Practice a full mock interview round',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const InterviewScreen(),
          ),
        ),
      ),
    ];
    if (!wide) {
      return Column(
        children: [
          for (final t in tiles) ...[t, const SizedBox(height: 16)],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: tiles[0]),
          const SizedBox(width: 20),
          Expanded(child: tiles[1]),
          const SizedBox(width: 20),
          Expanded(child: tiles[2]),
        ],
      ),
    );
  }

  Widget _stats(bool wide) {
    final last = _scores.last;
    final prev = _scores[_scores.length - 2];
    final avg = (_scores.reduce((a, b) => a + b) / _scores.length).round();
    final best = _scores.reduce((a, b) => a > b ? a : b).round();
    final diff = (last - prev).round();

    final items = [
      _Stat(
        label: 'LAST SCORE',
        value: '${last.round()}%',
        caption: diff >= 0 ? '+$diff vs previous' : '$diff vs previous',
        good: diff >= 0,
      ),
      _Stat(label: 'AVERAGE', value: '$avg%', caption: 'across all sessions'),
      _Stat(label: 'BEST', value: '$best%', caption: 'personal high'),
      _Stat(
        label: 'SESSIONS',
        value: '${_scores.length}',
        caption: 'completed',
      ),
    ];

    return _Panel(
      child: wide
          ? Row(children: [for (final i in items) Expanded(child: i)])
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(child: items[0]),
                    Expanded(child: items[1]),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(child: items[2]),
                    Expanded(child: items[3]),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _chartPanel() {
    return _Panel(
      title: 'PERFORMANCE OVER TIME',
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: CustomPaint(painter: _LineChartPainter(_scores, _labels)),
      ),
    );
  }

  Widget _improvePanel() {
    final weakest = _skills.reduce((a, b) => a.score <= b.score ? a : b);
    return _Panel(
      title: 'AREAS TO IMPROVE',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in _skills)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.name,
                          style: GoogleFonts.montserrat(
                            color: const Color(0xFFF3F6FF),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${s.score}%',
                        style: GoogleFonts.montserrat(
                          color: const Color(0xFFF3F6FF),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: s.score / 100,
                      minHeight: 8,
                      backgroundColor: const Color(0xFF263B5C),
                      valueColor: AlwaysStoppedAnimation(
                        s.name == weakest.name
                            ? const Color(0xFF6D9BFF)
                            : const Color(0xFF477BFF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Text.rich(
            TextSpan(
              text: 'Focus next:  ',
              style: GoogleFonts.montserrat(color: _muted, fontSize: 12),
              children: [
                TextSpan(
                  text: weakest.name,
                  style: GoogleFonts.montserrat(
                    color: _blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nextViva(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NEXT VIVA',
            style: GoogleFonts.montserrat(
              color: const Color(0xFFB3D4FF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Data Structures',
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tue, 6 Oct  ·  4:00 PM',
            style: GoogleFonts.montserrat(
              color: const Color.fromRGBO(255, 255, 255, 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const VivaScreen()),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _blue,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PREPARE NOW',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.arrow_forward, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentPanel() {
    Color scoreColor(int s) {
      if (s >= 75) return const Color(0xFF6EE7B7);
      if (s >= 65) return const Color(0xFF8DB4FF);
      return const Color(0xFFFBBF70);
    }

    return _Panel(
      title: 'RECENT RESULTS',
      child: Column(
        children: [
          for (var i = 0; i < _results.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: Color(0xFF263B5C)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _line, width: 1.2),
                    ),
                    child: Text(
                      _results[i].type,
                      style: GoogleFonts.montserrat(
                        color: _blue,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _results[i].title,
                          style: GoogleFonts.playfairDisplay(
                            color: const Color(0xFFF3F6FF),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _results[i].date,
                          style: GoogleFonts.montserrat(
                            color: _muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${_results[i].score}%',
                    style: GoogleFonts.montserrat(
                      color: scoreColor(_results[i].score),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Row(
          children: [
            if (MediaQuery.sizeOf(context).width >= 1000)
              _NexoraSidebar(
                active: 'Dashboard',
                onSelect: (destination) {
                  if (destination == 'Viva') {
                     Navigator.push(
                       context,
                       MaterialPageRoute(builder: (_) => const VivaScreen()),
                     );
              
                   } else if  (destination == 'Assessment') {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (_) => const AssessmentScreen(),
                       ),
                     );
                   } else if (destination == 'Interview') {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (_) => const InterviewScreen(),
                       ),
                     );
                   } else if (destination == 'Progress') {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (_) => const ProgressScreen(),
                       ),
                     );
                   } else if (destination != 'Dashboard') {
                     _soon(context, destination);
                   }
                 },
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final wide = c.maxWidth >= 860;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top bar
                              Row(
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'N',
                                        style: GoogleFonts.playfairDisplay(
                                          color: _blue,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          decoration: TextDecoration.underline,
                                          decorationColor: _blue,
                                          decorationThickness: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Container(
                                        width: 3,
                                        height: 3,
                                        color: _blue,
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context)
                                            .popUntil((route) => route.isFirst),
                                    child: Text(
                                      'LOG OUT',
                                      style: GoogleFonts.montserrat(
                                        color: const Color(0xFFF3F6FF),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 28),

                              // Title
                              Text.rich(
                                TextSpan(
                                  children: const [
                                    TextSpan(
                                      text: 'Your ',
                                      style: TextStyle(color: _ink),
                                    ),
                                    TextSpan(
                                      text: 'dashboard',
                                      style: TextStyle(color: _blue),
                                    ),
                                  ],
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 46,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your saved performance and completed sessions.',
                                style: GoogleFonts.montserrat(
                                  color: _muted,
                                  fontSize: 13,
                                ),
                              ),

                              const SizedBox(height: 36),
                              _label('START A SESSION'),
                              const SizedBox(height: 16),
                              _tiles(context, wide),

                              const SizedBox(height: 40),
                              Row(
                                children: [
                                  _label('YOUR PROGRESS'),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const ProgressScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text('VIEW FULL REPORT'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const DashboardProgressSection(),
                              const SizedBox(height: 20),
                              _nextViva(context),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class DashboardProgressSection extends StatefulWidget {
  const DashboardProgressSection({super.key});

  @override
  State<DashboardProgressSection> createState() =>
      _DashboardProgressSectionState();
}

class _DashboardProgressSectionState extends State<DashboardProgressSection> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _results = [];

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    final token = AppSession.token;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Please log in again to view your progress.';
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/results'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode != 200) {
        throw Exception('Could not load your saved results.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['results'] is! List) {
        throw Exception('Unexpected results from server.');
      }

      final rows = (decoded['results'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;
      setState(() {
        _results = rows;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  double _score(Map<String, dynamic> result) {
    final value = result['score'];
    return value is num ? value.toDouble().clamp(0, 100) : 0;
  }

  String _date(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return 'Date unavailable';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${parsed.day} ${months[parsed.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: CircularProgressIndicator(color: HomeScreen._blue),
        ),
      );
    }

    if (_error != null) {
      return _Panel(
        child: Text(
          _error!,
          style: GoogleFonts.montserrat(
            color: HomeScreen._muted,
            fontSize: 12,
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return _Panel(
        child: Text(
          'No completed sessions yet. Your real scores will appear here after your first session.',
          style: GoogleFonts.montserrat(
            color: HomeScreen._muted,
            fontSize: 12,
            height: 1.6,
          ),
        ),
      );
    }

    final scores = _results.map(_score).toList();
    final latest = scores.first;
    final average = scores.reduce((a, b) => a + b) / scores.length;
    final best = scores.reduce((a, b) => a > b ? a : b);

    final stats = [
      _Stat(
        label: 'LAST SCORE',
        value: '${latest.round()}%',
        caption: 'Most recent session',
      ),
      _Stat(
        label: 'AVERAGE',
        value: '${average.round()}%',
        caption: 'Across all sessions',
      ),
      _Stat(
        label: 'BEST',
        value: '${best.round()}%',
        caption: 'Personal high',
      ),
      _Stat(
        label: 'SESSIONS',
        value: '${_results.length}',
        caption: 'Completed',
      ),
    ];

    return Column(
      children: [
        _Panel(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 520) {
                return Column(
                  children: [
                    for (var i = 0; i < stats.length; i += 2) ...[
                      Row(
                        children: [
                          Expanded(child: stats[i]),
                          Expanded(child: stats[i + 1]),
                        ],
                      ),
                      if (i == 0) const SizedBox(height: 24),
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  for (final stat in stats) Expanded(child: stat),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        _Panel(
          title: 'RECENT RESULTS',
          child: Column(
            children: [
              for (var i = 0; i < _results.take(5).length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    color: Color(0xFF263B5C),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _results[i]['title']?.toString() ??
                                  'Untitled session',
                              style: GoogleFonts.montserrat(
                                color: HomeScreen._ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${_results[i]['module']?.toString().toUpperCase() ?? 'SESSION'}  •  ${_date(_results[i]['created_at']?.toString())}',
                              style: GoogleFonts.montserrat(
                                color: HomeScreen._muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${_score(_results[i]).round()}%',
                        style: GoogleFonts.montserrat(
                          color: HomeScreen._blue,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _results = [];

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    final token = AppSession.token;

    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Please log in again to view your personal progress.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/results'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode != 200) {
        throw Exception(
          response.statusCode == 401
              ? 'Your session has expired. Please log in again.'
              : 'Could not load your results. Please try again.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['results'] is! List) {
        throw Exception('The server returned an unexpected response.');
      }

      final rows = (decoded['results'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;
      setState(() {
        _results = rows;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  double _score(Map<String, dynamic> result) {
    final value = result['score'];
    return value is num ? value.toDouble().clamp(0, 100) : 0;
  }

  String _moduleName(String? module) {
    switch (module?.toLowerCase()) {
      case 'viva':
        return 'VIVA';
      case 'assessment':
        return 'ASSESSMENT';
      case 'interview':
        return 'INTERVIEW';
      default:
        return 'SESSION';
    }
  }

  String _date(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return 'Date unavailable';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${parsed.day} ${months[parsed.month - 1]}';
  }

  Widget _statCard(String label, String value, String caption) {
    return _Panel(
      child: _Stat(
        label: label,
        value: value,
        caption: caption,
      ),
    );
  }

  Widget _modulePanel() {
    final modules = ['viva', 'assessment', 'interview'];

    return _Panel(
      title: 'MODULE PERFORMANCE',
      child: Column(
        children: [
          for (final module in modules) ...[
            Builder(
              builder: (context) {
                final matching = _results
                    .where((r) => r['module']?.toString().toLowerCase() == module)
                    .toList();
                final average = matching.isEmpty
                    ? null
                    : matching.map(_score).reduce((a, b) => a + b) /
                        matching.length;
                final name = _moduleName(module);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.montserrat(
                              color: HomeScreen._ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            average == null
                                ? 'No results yet'
                                : '${average.round()}%',
                            style: GoogleFonts.montserrat(
                              color: HomeScreen._muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: average == null ? 0 : average / 100,
                          minHeight: 7,
                          backgroundColor: const Color(0xFF263B5C),
                          valueColor: const AlwaysStoppedAnimation(
                            HomeScreen._blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _chartPanel() {
    final chartRows = _results.reversed.take(8).toList();
    final scores = chartRows.map(_score).toList();
    final labels = chartRows.map((r) => _date(r['created_at']?.toString())).toList();

    return _Panel(
      title: 'PERFORMANCE OVER TIME',
      child: scores.isEmpty
          ? Text(
              'Your score chart will appear after you complete your first session.',
              style: GoogleFonts.montserrat(
                color: HomeScreen._muted,
                fontSize: 12,
              ),
            )
          : SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineChartPainter(scores, labels),
              ),
            ),
    );
  }

  Widget _recentPanel() {
    return _Panel(
      title: 'RECENT RESULTS',
      child: _results.isEmpty
          ? Text(
              'No completed sessions yet. Your Viva, Assessment and Interview results will appear here.',
              style: GoogleFonts.montserrat(
                color: HomeScreen._muted,
                fontSize: 12,
                height: 1.6,
              ),
            )
          : Column(
              children: [
                for (final result in _results.take(10)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: HomeScreen._blue.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            result['module'] == 'viva'
                                ? Icons.record_voice_over_outlined
                                : result['module'] == 'interview'
                                    ? Icons.work_outline
                                    : Icons.quiz_outlined,
                            color: HomeScreen._blue,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                result['title']?.toString() ?? 'Untitled session',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.montserrat(
                                  color: HomeScreen._ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${_moduleName(result['module']?.toString())}  •  ${_date(result['created_at']?.toString())}',
                                style: GoogleFonts.montserrat(
                                  color: HomeScreen._muted,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${_score(result).round()}%',
                          style: GoogleFonts.montserrat(
                            color: HomeScreen._blue,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (result != _results.take(10).last)
                    const Divider(color: Color(0xFF263B5C), height: 1),
                ],
              ],
            ),
    );
  }

  Widget _content(bool wide) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(color: HomeScreen._blue),
        ),
      );
    }

    if (_error != null) {
      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _error!,
              style: GoogleFonts.montserrat(
                color: const Color(0xFFFFC878),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: _loadResults,
              icon: const Icon(Icons.refresh),
              label: const Text('TRY AGAIN'),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.insights_outlined,
                  color: HomeScreen._blue,
                  size: 34,
                ),
                const SizedBox(height: 14),
                Text(
                  'Your progress starts here!',
                  style: GoogleFonts.playfairDisplay(
                    color: HomeScreen._ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Complete a Viva, Assessment or Interview to see your actual scores and performance analytics here.',
                  style: GoogleFonts.montserrat(
                    color: HomeScreen._muted,
                    fontSize: 12,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _modulePanel(),
        ],
      );
    }

    final latest = _score(_results.first);
    final average =
        _results.map(_score).reduce((a, b) => a + b) / _results.length;
    final best = _results.map(_score).reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_results.isNotEmpty) ...[
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: wide ? 210 : 145,
                child: _statCard('LATEST SCORE', '${latest.round()}%', 'Most recent session'),
              ),
              SizedBox(
                width: wide ? 210 : 145,
                child: _statCard('AVERAGE SCORE', '${average.round()}%', 'Across all sessions'),
              ),
              SizedBox(
                width: wide ? 210 : 145,
                child: _statCard('BEST SCORE', '${best.round()}%', 'Personal best'),
              ),
              SizedBox(
                width: wide ? 210 : 145,
                child: _statCard('TOTAL SESSIONS', '${_results.length}', 'Completed sessions'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _chartPanel()),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: _modulePanel()),
              ],
            )
          else ...[
            _chartPanel(),
            const SizedBox(height: 20),
            _modulePanel(),
          ],
          const SizedBox(height: 20),
          _recentPanel(),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeScreen._bg,
      body: SafeArea(
        child: Row(
          children: [
            if (MediaQuery.sizeOf(context).width >= 1000)
              _NexoraSidebar(
                active: 'Progress',
                onSelect: (destination) {
                  if (destination == 'Dashboard') {
                    Navigator.pop(context);
                  } else if (destination == 'Viva') {
                    Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const VivaScreen()));
                  } else if (destination == 'Assessment') {
                    Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AssessmentScreen()));
                  } else if (destination == 'Interview') {
                    Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const InterviewScreen()));
                  }
                },
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 28, 32, 48),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 860;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'NEXORA AI',
                                    style: GoogleFonts.montserrat(
                                      color: HomeScreen._blue,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Refresh progress',
                                    onPressed: _loading ? null : _loadResults,
                                    icon: const Icon(
                                      Icons.refresh,
                                      color: HomeScreen._muted,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('BACK TO DASHBOARD'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 34),
                              Text(
                                'Your Progress',
                                style: GoogleFonts.playfairDisplay(
                                  color: HomeScreen._ink,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your real learning performance, based on completed sessions.',
                                style: GoogleFonts.montserrat(
                                  color: HomeScreen._muted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 30),
                              _content(wide),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NexoraSidebar extends StatelessWidget {
  final String active;
  final ValueChanged<String> onSelect;

  const _NexoraSidebar({required this.active, required this.onSelect});

  static const Color _surface = Color(0xFF0B1930);
  static const Color _muted = Color(0xFF9BAAC5);
  static const Color _accent = Color(0xFF6D9BFF);

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String)>[
      (Icons.dashboard_rounded, 'Dashboard'),
      (Icons.record_voice_over_rounded, 'Viva'),
      (Icons.quiz_rounded, 'Assessment'),
      (Icons.work_outline_rounded, 'Interview'),
      (Icons.insights_rounded, 'Progress'),
    ];

    return Container(
      width: 232,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 28, 18, 20),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(right: BorderSide(color: Color(0xFF243653))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF477BFF).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF477BFF)),
                ),
                child: const Text(
                  'N',
                  style: TextStyle(
                    color: Color(0xFF9FC0FF),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'NEXORA AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 42),
          const Padding(
            padding: EdgeInsets.only(left: 12, bottom: 12),
            child: Text(
              'WORKSPACE',
              style: TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
              ),
            ),
          ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Material(
                color: active == item.$2
                    ? const Color(0xFF477BFF).withValues(alpha: 0.17)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(item.$2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active == item.$2
                            ? const Color(0xFF477BFF).withValues(alpha: 0.45)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.$1,
                          size: 19,
                          color: active == item.$2 ? _accent : _muted,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          item.$2,
                          style: TextStyle(
                            color: active == item.$2 ? Colors.white : _muted,
                            fontSize: 12.5,
                            fontWeight: active == item.$2
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          const Divider(color: Color(0xFF243653)),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: _accent, size: 18),
              SizedBox(width: 10),
              Text(
                'AI-powered learning',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String? title;
  final Widget child;
  const _Panel({this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF101F38),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF263B5C), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF477BFF).withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: GoogleFonts.montserrat(
                color: const Color(0xFFEAF0FF),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
          ],
          child,
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final bool good;
  const _Stat({
    required this.label,
    required this.value,
    required this.caption,
    this.good = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            color: const Color(0xFF6B7280),
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.playfairDisplay(
            color: const Color(0xFFF3F6FF),
            fontSize: 38,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          caption,
          style: GoogleFonts.montserrat(
            color: good ? const Color(0xFF15803D) : const Color(0xFF6B7280),
            fontSize: 11.5,
            fontWeight: good ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  static const Color _blue = Color(0xFF13339A);
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = const Color(0xFFF3F6FF);
    final sub = _hover ? const Color(0xFFDCE6FF) : const Color(0xFF9BAAC5);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: _hover ? const Color(0xFF172D50) : const Color(0xFF101F38),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _hover ? const Color(0xFF477BFF) : const Color(0xFF263B5C),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF477BFF)
                    .withValues(alpha: _hover ? 0.16 : 0.04),
                blurRadius: _hover ? 26 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(widget.icon, color: _hover ? Colors.white : _blue, size: 28),
              const SizedBox(height: 28),
              Text(
                widget.title,
                style: GoogleFonts.playfairDisplay(
                  color: fg,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle,
                style: GoogleFonts.montserrat(color: sub, fontSize: 12.5),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    'START',
                    style: GoogleFonts.montserrat(
                      color: fg,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSlide(
                    duration: const Duration(milliseconds: 200),
                    offset: _hover ? const Offset(0.4, 0) : Offset.zero,
                    child: Icon(Icons.arrow_forward, color: fg, size: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  _LineChartPainter(this.values, this.labels);

  static const Color _blue = Color(0xFF13339A);
  static const Color _grey = Color(0xFF9CA3AF);

  void _text(
    Canvas canvas,
    String t,
    Offset o, {
    double size = 10,
    Color color = _grey,
    bool center = false,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: GoogleFonts.montserrat(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center ? Offset(o.dx - tp.width / 2, o.dy) : o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, right = 14.0, top = 22.0, bottom = 26.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;

    // Grid + y labels
    final grid = Paint()
      ..color = const Color(0xFFE5E9F2)
      ..strokeWidth = 1;
    for (final v in [0, 25, 50, 75, 100]) {
      final y = top + h - (v / 100) * h;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
      _text(canvas, '$v', Offset(0, y - 6));
    }

    // Points
    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x =
          left + (values.length == 1 ? w / 2 : i * w / (values.length - 1));
      final y = top + h - (values[i] / 100) * h;
      pts.add(Offset(x, y));
      _text(canvas, labels[i], Offset(x, size.height - 16), center: true);
    }
    if (pts.isEmpty) return;

    // Area under the line
    final area = Path()..moveTo(pts.first.dx, top + h);
    for (final p in pts) {
      area.lineTo(p.dx, p.dy);
    }
    area.lineTo(pts.last.dx, top + h);
    area.close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(19, 51, 154, 0.20),
            Color.fromRGBO(19, 51, 154, 0.0),
          ],
        ).createShader(Rect.fromLTWH(left, top, w, h)),
    );

    // Line
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Dots
    for (var i = 0; i < pts.length; i++) {
      final isLast = i == pts.length - 1;
      if (isLast) {
        canvas.drawCircle(pts[i], 6.5, Paint()..color = _blue);
        _text(
          canvas,
          '${values[i].round()}%',
          Offset(pts[i].dx, pts[i].dy - 22),
          size: 12,
          color: _blue,
          center: true,
          bold: true,
        );
      } else {
        canvas.drawCircle(pts[i], 4.5, Paint()..color = Colors.white);
        canvas.drawCircle(
          pts[i],
          4.5,
          Paint()
            ..color = _blue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.values != values || old.labels != labels;
}
// ================= ASSESSMENT FEATURE =================

// Paste your Anthropic API key between the quotes later. Leave empty for demo mode.
// ================= ASSESSMENT FEATURE =================

// Paste your Anthropic API key between the quotes later. Leave empty for demo mode.
const anthropicApiKey = '';

const kBlue = Color(0xFF13339A);
const kBg = Color(0xFFF8F9FC);
const kInk = Color(0xFF111827);
const kMuted = Color(0xFF6B7280);
const kLine = Color(0xFFD5DBE8);
const _green = Color(0xFF15803D);
const _red = Color(0xFFB91C1C);

TextStyle serif(
  double size, {
  FontWeight w = FontWeight.w800,
  Color? color,
  double? spacing,
  double? height,
}) => GoogleFonts.playfairDisplay(
  fontSize: size,
  fontWeight: w,
  color: color,
  letterSpacing: spacing,
  height: height,
);

TextStyle sans(
  double size, {
  FontWeight w = FontWeight.w400,
  Color? color,
  double? spacing,
}) => GoogleFonts.montserrat(
  fontSize: size,
  fontWeight: w,
  color: color,
  letterSpacing: spacing,
);

TextStyle labelStyle() => sans(11, w: FontWeight.w700, color: kInk, spacing: 2);

class NLogo extends StatelessWidget {
  final Color color;
  const NLogo({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        'N',
        style: serif(20, color: color).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: color,
          decorationThickness: 2,
        ),
      ),
      const SizedBox(width: 2),
      Container(width: 3, height: 3, color: color),
    ],
  );
}

class TwoTone extends StatelessWidget {
  final String lead, highlight;
  final double size;
  final double? spacing, height;
  const TwoTone(
    this.lead,
    this.highlight,
    this.size, {
    super.key,
    this.spacing,
    this.height,
  });

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: lead,
            style: const TextStyle(color: kInk),
          ),
          TextSpan(
            text: highlight,
            style: const TextStyle(color: kBlue),
          ),
        ],
        style: serif(
          size,
          w: FontWeight.w900,
          spacing: spacing,
          height: height,
        ),
      ),
      maxLines: 1,
      softWrap: false,
    ),
  );
}

class ArrowLabel extends StatelessWidget {
  final String text;
  final double size, icon;
  const ArrowLabel(this.text, {super.key, this.size = 12, this.icon = 16});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(text, style: sans(size, w: FontWeight.w700, spacing: 2)),
      const SizedBox(width: 10),
      Icon(Icons.arrow_forward, size: icon),
    ],
  );
}

// ---------- Questions + AI ----------

class Question {
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
  const Question(this.question, this.options, this.answer, this.explanation);

  factory Question.fromJson(Map<String, dynamic> j) {
    final opts = (j['options'] as List).map((e) => e.toString()).toList();
    final ans = (j['answer'] as num).toInt();
    if (opts.length < 2 || ans < 0 || ans >= opts.length) {
      throw const FormatException('bad question');
    }
    return Question(
      j['question'].toString(),
      opts,
      ans,
      (j['explanation'] ?? '').toString(),
    );
  }
}

class QuizService {
  static const _model = 'claude-sonnet-5-5';

  static bool get hasKey => true;

  static Future<List<Question>> generate({
    String? topic,
    Uint8List? pdf,
    int count = 10,
    String level = 'Medium',
  }) async {
    if (pdf == null && (topic == null || topic.trim().isEmpty)) {
      throw Exception('Please enter a topic or upload a PDF.');
    }

    final payload = <String, dynamic>{
      'count': count,
      'level': level,
      if (pdf != null)
        'pdf_base64': base64Encode(pdf)
      else
        'topic': topic!.trim(),
    };

    try {
      final res = await http
          .post(
            Uri.parse('http://127.0.0.1:8000/generate-quiz'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 180));

      final responseData = jsonDecode(utf8.decode(res.bodyBytes));

      if (res.statusCode != 200) {
        final detail = responseData is Map
            ? responseData['detail']?.toString()
            : null;
        throw Exception(detail ?? 'AI generation failed (${res.statusCode}).');
      }

      final rawQuestions = responseData['questions'] as List;

      final questions = rawQuestions.map((item) {
        final question = Map<String, dynamic>.from(item as Map);
        final options = (question['options'] as List)
            .map((e) => e.toString())
            .toList();
        final answer = question['answer'].toString();
        final answerIndex = options.indexOf(answer);

        if (answerIndex < 0) {
          throw const FormatException(
            'The AI returned an invalid correct answer.',
          );
        }

        return Question.fromJson({
          'question': question['question'],
          'options': options,
          'answer': answerIndex,
          'explanation': question['explanation'] ?? '',
        });
      }).toList();

      if (questions.isEmpty) {
        throw const FormatException('The AI returned no questions.');
      }

      return questions;
    } on SocketException {
      throw Exception(
        'Cannot connect to NEXORA AI. Make sure the backend is running.',
      );
    } on TimeoutException {
      throw Exception(
        'AI generation took too long. Try fewer questions or a smaller PDF.',
      );
    } on FormatException {
      throw Exception('The AI response could not be read. Please try again.');
    } on TypeError {
      throw Exception(
        'The AI returned an unexpected response. Please try again.',
      );
    }
  }

  static List<Question> _parse(String text) {
    final start = text.indexOf('[');
    final end = text.lastIndexOf(']');
    if (start < 0 || end <= start) throw const FormatException('no json');
    final list = jsonDecode(text.substring(start, end + 1)) as List;
    final qs = list
        .map((e) => Question.fromJson(e as Map<String, dynamic>))
        .toList();
    if (qs.isEmpty) throw const FormatException('empty');
    return qs;
  }

  static String _friendly(int code, String body) {
    if (code == 401)
      return 'Your API key was rejected. Check anthropicApiKey in main.dart.';
    if (code == 429)
      return 'Too many requests right now. Wait a minute and try again.';
    if (code == 413) return 'That PDF is too large. Try a smaller one.';
    try {
      final msg = jsonDecode(body)['error']['message'];
      if (msg != null) return msg.toString();
    } catch (_) {}
    return 'Something went wrong (error $code). Please try again.';
  }

  // Shown only when no API key is set, so you can test the whole flow.
  static const _demo = [
    Question(
      'Which data structure works on a last-in, first-out basis?',
      ['Queue', 'Stack', 'Array', 'Linked list'],
      1,
      'A stack removes the most recently added item first.',
    ),
    Question(
      'What is the time complexity of binary search on a sorted array?',
      ['O(n)', 'O(n log n)', 'O(log n)', 'O(1)'],
      2,
      'Each step halves the search range, giving O(log n).',
    ),
    Question(
      'Which SQL constraint uniquely identifies each row in a table?',
      ['FOREIGN KEY', 'PRIMARY KEY', 'CHECK', 'DEFAULT'],
      1,
      'A primary key is unique and cannot be NULL.',
    ),
    Question(
      'Which protocol guarantees ordered, reliable delivery of data?',
      ['UDP', 'ICMP', 'TCP', 'ARP'],
      2,
      'TCP uses acknowledgements and retransmission to guarantee delivery.',
    ),
  ];
}

// ---------- Assessment setup screen ----------

enum _Mode { topic, pdf }

class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({super.key});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  static const _counts = [5, 10, 15];
  static const _levels = ['Easy', 'Medium', 'Hard'];
  static const _maxPdfBytes = 20 * 1024 * 1024;

  final _topic = TextEditingController();
  _Mode _mode = _Mode.topic;
  Uint8List? _pdf;
  String? _pdfName;
  int _count = 10;
  String _level = 'Medium';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  bool get _ready =>
      _mode == _Mode.topic ? _topic.text.trim().isNotEmpty : _pdf != null;

  Future<void> _pickPdf() async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (f == null) return;
    try {
      final bytes = await f.readAsBytes();
      if (bytes.length > _maxPdfBytes) {
        setState(() => _error = 'That PDF is over 20 MB. Try a smaller one.');
      } else {
        setState(() {
          _pdf = bytes;
          _pdfName = f.name;
          _error = null;
        });
      }
    } catch (_) {
      setState(() => _error = 'Could not read that file. Try another PDF.');
    }
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final byTopic = _mode == _Mode.topic;
      final qs = await QuizService.generate(
        topic: byTopic ? _topic.text.trim() : null,
        pdf: byTopic ? null : _pdf,
        count: _count,
        level: _level,
      );
      if (!mounted) return;
      final done = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => QuizScreen(
            title: byTopic ? _topic.text.trim() : (_pdfName ?? 'Your PDF'),
            questions: qs,
          ),
        ),
      );
      if (done == true && mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted)
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _pill(String hint, IconData icon) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(40),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: sans(14, color: const Color(0xFF9CA3AF)),
      prefixIcon: Icon(icon, color: kBlue, size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      enabledBorder: border(kLine, 1.4),
      focusedBorder: border(kBlue, 2),
      border: border(kLine, 1.4),
    );
  }

  Widget _topicField() => TextField(
    controller: _topic,
    onChanged: (_) => setState(() {}),
    cursorColor: kBlue,
    style: sans(14, color: kInk),
    decoration: _pill('e.g. Deadlocks in operating systems', Icons.search),
  );

  Widget _pdfPicker() => OutlinedButton(
    onPressed: _loading ? null : _pickPdf,
    style: OutlinedButton.styleFrom(
      foregroundColor: kInk,
      backgroundColor: Colors.white,
      side: const BorderSide(color: kLine, width: 1.4),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      shape: const StadiumBorder(),
    ),
    child: Row(
      children: [
        Icon(
          _pdf == null ? Icons.upload_file : Icons.check_circle,
          color: _pdf == null ? kBlue : _green,
          size: 22,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            _pdfName ?? 'Choose a PDF from your computer',
            overflow: TextOverflow.ellipsis,
            style: sans(
              14,
              w: _pdf == null ? FontWeight.w400 : FontWeight.w600,
              color: _pdf == null ? kMuted : kInk,
            ),
          ),
        ),
        if (_pdf != null)
          Text(
            'CHANGE',
            style: sans(11, w: FontWeight.w700, color: kBlue, spacing: 2),
          ),
      ],
    ),
  );

  Widget _generateButton() => SizedBox(
    height: 54,
    child: ElevatedButton(
      onPressed: _ready && !_loading ? _generate : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: kBlue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: kLine,
        disabledForegroundColor: kMuted,
        elevation: 0,
        shape: const StadiumBorder(),
      ),
      child: _loading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: kBlue,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'WRITING YOUR QUESTIONS...',
                  style: sans(12, w: FontWeight.w700, spacing: 2),
                ),
              ],
            )
          : const ArrowLabel('GENERATE ASSESSMENT', size: 13, icon: 18),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back, color: kInk),
                        ),
                        const Spacer(),
                        const NLogo(color: kBlue),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TwoTone(
                      'Build your ',
                      'assessment',
                      46,
                      spacing: -0.5,
                      height: 1.1,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pick how you want your questions made.',
                      style: sans(13, color: kMuted),
                    ),
                    const SizedBox(height: 32),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.edit_note,
                              title: 'Enter a topic',
                              subtitle: 'Type any subject and AI writes the questions',
                              selected: _mode == _Mode.topic,
                              onTap: () => setState(() => _mode = _Mode.topic),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.picture_as_pdf_outlined,
                              title: 'Upload a PDF',
                              subtitle:
                                  'Turn your teacher\'s notes into a quiz',
                              selected: _mode == _Mode.pdf,
                              onTap: () => setState(() => _mode = _Mode.pdf),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      _mode == _Mode.topic ? 'TOPIC' : 'YOUR PDF',
                      style: labelStyle(),
                    ),
                    const SizedBox(height: 12),
                    _mode == _Mode.topic ? _topicField() : _pdfPicker(),
                    const SizedBox(height: 28),
                    Text('NUMBER OF QUESTIONS', style: labelStyle()),
                    const SizedBox(height: 12),
                    _Chips(
                      options: [for (final c in _counts) '$c'],
                      selected: '$_count',
                      onSelect: (v) => setState(() => _count = int.parse(v)),
                    ),
                    const SizedBox(height: 24),
                    Text('DIFFICULTY', style: labelStyle()),
                    const SizedBox(height: 12),
                    _Chips(
                      options: _levels,
                      selected: _level,
                      onSelect: (v) => setState(() => _level = v),
                    ),
                    const SizedBox(height: 36),
                    _generateButton(),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: sans(13, w: FontWeight.w600, color: _red),
                      ),
                    ],
                    if (!QuizService.hasKey) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Demo mode: no API key found, so you will get sample questions. '
                        'Add your key at the top of the Assessment section in main.dart for real ones.',
                        style: sans(12, color: kMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : kInk;
    final sub = selected ? const Color.fromRGBO(255, 255, 255, 0.8) : kMuted;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: selected ? kBlue : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? kBlue : kLine, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: selected ? Colors.white : kBlue, size: 26),
              const SizedBox(height: 20),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: serif(24, color: fg)),
              ),
              const SizedBox(height: 6),
              Text(subtitle, style: sans(12.5, color: sub)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  const _Chips({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final o in options)
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => onSelect(o),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: o == selected ? kBlue : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: o == selected ? kBlue : kLine,
                  width: 1.4,
                ),
              ),
              child: Text(
                o,
                style: sans(
                  13,
                  w: FontWeight.w700,
                  color: o == selected ? Colors.white : kInk,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

// ---------- Quiz screen ----------

enum _Opt { idle, correct, wrong, dim }

class QuizScreen extends StatefulWidget {
  final String title;
  final List<Question> questions;
  const QuizScreen({super.key, required this.title, required this.questions});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _i = 0;
  bool _done = false;
  bool _resultSaved = false;
  late List<int?> _picked = List.filled(widget.questions.length, null);

  List<Question> get _qs => widget.questions;
  int get _score => [
    for (var i = 0; i < _qs.length; i++)
      if (_picked[i] == _qs[i].answer) 1,
  ].length;

  Future<void> _next() async {
    if (_done) return;

    setState(() {
      if (_i < _qs.length - 1) {
        _i++;
      } else {
        _done = true;
      }
    });

    if (_done) await _saveAssessmentResult();
  }

  Future<void> _saveAssessmentResult() async {
    if (_resultSaved || _qs.isEmpty) return;

    final token = AppSession.token;
    if (token == null || token.isEmpty) return;

    _resultSaved = true;

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/results'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'module': 'assessment',
          'title': widget.title,
          'score': (_score * 100 / _qs.length).round(),
          'details': {
            'correct': _score,
            'total': _qs.length,
          },
        }),
      );

      if (response.statusCode != 200 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save assessment result.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save assessment result.')),
        );
      }
    }
  }

  void _restart() => setState(() {
    _i = 0;
    _done = false;
    _resultSaved = false;
    _picked = List.filled(_qs.length, null);
  });

  ButtonStyle get _solid => ElevatedButton.styleFrom(
    backgroundColor: kBlue,
    foregroundColor: Colors.white,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
    shape: const StadiumBorder(),
  );

  Widget _question() {
    final q = _qs[_i];
    final picked = _picked[_i];
    final answered = picked != null;
    final right = picked == q.answer;

    _Opt stateOf(int k) {
      if (!answered) return _Opt.idle;
      if (k == q.answer) return _Opt.correct;
      if (k == picked) return _Opt.wrong;
      return _Opt.dim;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'QUESTION ${_i + 1} OF ${_qs.length}',
          style: sans(11, w: FontWeight.w700, color: kBlue, spacing: 2),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (_i + (answered ? 1 : 0)) / _qs.length,
            minHeight: 6,
            backgroundColor: const Color(0xFFE5E9F2),
            valueColor: const AlwaysStoppedAnimation(kBlue),
          ),
        ),
        const SizedBox(height: 36),
        Text(
          q.question,
          style: serif(26, w: FontWeight.w700, color: kInk, height: 1.3),
        ),
        const SizedBox(height: 28),
        for (var k = 0; k < q.options.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionTile(
              letter: 'ABCDEFG'[k],
              text: q.options[k],
              state: stateOf(k),
              onTap: answered ? null : () => setState(() => _picked[_i] = k),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 12),
          if (q.explanation.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FB),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    right ? 'CORRECT' : 'NOT QUITE',
                    style: sans(
                      11,
                      w: FontWeight.w700,
                      color: right ? _green : _red,
                      spacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(q.explanation, style: sans(13.5, color: kInk)),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: _next,
              style: _solid,
              child: ArrowLabel(
                _i == _qs.length - 1 ? 'SEE RESULTS' : 'NEXT QUESTION',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _results() {
    final pct = (_score * 100 / _qs.length).round();
    final msg = pct >= 80
        ? 'Excellent work'
        : pct >= 60
        ? 'Good, keep going'
        : 'Needs more revision';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Center(child: Text('YOUR SCORE', style: labelStyle())),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '$_score / ${_qs.length}',
            style: serif(72, w: FontWeight.w900, color: kBlue),
          ),
        ),
        Center(
          child: Text('$pct%  ·  $msg', style: sans(14, color: kMuted)),
        ),
        const SizedBox(height: 28),
        Center(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton(
                onPressed: _restart,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kBlue,
                  side: const BorderSide(color: kBlue, width: 1.6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'TRY AGAIN',
                  style: sans(12, w: FontWeight.w700, spacing: 2),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: _solid,
                child: const ArrowLabel('BACK TO DASHBOARD'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        Text('REVIEW', style: labelStyle()),
        const SizedBox(height: 16),
        for (var i = 0; i < _qs.length; i++) _review(i),
      ],
    );
  }

  Widget _review(int i) {
    final q = _qs[i];
    final p = _picked[i];
    final right = p == q.answer;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kLine, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${i + 1}. ${q.question}',
            style: serif(17, w: FontWeight.w700, color: kInk),
          ),
          const SizedBox(height: 10),
          Text(
            'Your answer: ${p == null ? 'Skipped' : q.options[p]}',
            style: sans(13, w: FontWeight.w600, color: right ? _green : _red),
          ),
          if (!right) ...[
            const SizedBox(height: 4),
            Text(
              'Correct answer: ${q.options[q.answer]}',
              style: sans(13, w: FontWeight.w600, color: _green),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: kInk),
                        ),
                        Expanded(
                          child: Text(
                            widget.title.toUpperCase(),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: labelStyle(),
                          ),
                        ),
                        const NLogo(color: kBlue),
                      ],
                    ),
                    _done ? _results() : _question(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String letter, text;
  final _Opt state;
  final VoidCallback? onTap;
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    var bg = Colors.white;
    var border = kLine;
    var badgeBg = const Color(0xFFEEF2FB);
    var badgeFg = kBlue;
    if (state == _Opt.correct) {
      bg = const Color(0xFFE8F5EC);
      border = _green;
      badgeBg = _green;
      badgeFg = Colors.white;
    } else if (state == _Opt.wrong) {
      bg = const Color(0xFFFDECEC);
      border = _red;
      badgeBg = _red;
      badgeFg = Colors.white;
    }

    return Opacity(
      opacity: state == _Opt.dim ? 0.55 : 1,
      child: MouseRegion(
        cursor: onTap == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1.4),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    letter,
                    style: sans(12, w: FontWeight.w800, color: badgeFg),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    text,
                    style: sans(14.5, w: FontWeight.w500, color: kInk),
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
