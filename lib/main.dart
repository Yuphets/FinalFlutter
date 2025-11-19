// lib/main.dart

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:uuid/uuid.dart';

// ---------- App entry ----------

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PhraseStore()),
        ChangeNotifierProvider(create: (_) => HistoryStore()),
      ],
      child: PronunCoachApp(),
    ),
  );
}

// ---------- App & Routes ----------

class PronunCoachApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pronunciation Coach',
      theme: ThemeData(
        primaryColor: Color(0xFF1C7C6E),
        colorScheme: ColorScheme.light(primary: Color(0xFF1C7C6E)),
        appBarTheme: AppBarTheme(backgroundColor: Color(0xFF1C7C6E)),
        bottomAppBarTheme: BottomAppBarThemeData(
          color: Color(0xFF114D43),
        ), // ✅ FIXED
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => HomeScreen(),
        '/practice': (_) => PracticeScreen(),
        '/history': (_) => HistoryScreen(),
      },
    );
  }
}

// ---------- Data stores (Managing Lists) ----------

class Phrase {
  final String id;
  final String text;
  final String languageTag; // e.g., "de" or "fr"

  Phrase({required this.id, required this.text, this.languageTag = 'en'});
}

class PracticeResult {
  final String id;
  final String phrase;
  final double score; // 0.0 - 1.0
  final DateTime when;

  PracticeResult({
    required this.id,
    required this.phrase,
    required this.score,
    required this.when,
  });
}

class PhraseStore extends ChangeNotifier {
  final List<Phrase> _phrases = [
    Phrase(id: 'p1', text: 'ich', languageTag: 'de'),
    Phrase(id: 'p2', text: 'schön', languageTag: 'de'),
    Phrase(id: 'p3', text: 'rue', languageTag: 'fr'),
    Phrase(id: 'p4', text: 'bonjour', languageTag: 'fr'),
    Phrase(id: 'p5', text: 'llama', languageTag: 'es'),
  ];

  List<Phrase> get phrases => List.unmodifiable(_phrases);

  void addPhrase(String text, {String lang = 'en'}) {
    _phrases.add(Phrase(id: Uuid().v4(), text: text, languageTag: lang));
    notifyListeners();
  }
}

class HistoryStore extends ChangeNotifier {
  final List<PracticeResult> _history = [];

  List<PracticeResult> get history => List.unmodifiable(_history);

  void addResult(PracticeResult r) {
    _history.insert(0, r);
    notifyListeners();
  }
}

// ---------- UI: HomeScreen (Stateless) ----------

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final phraseStore = Provider.of<PhraseStore>(context);
    return Scaffold(
      appBar: AppBar(title: Text('Interactive Pronunciation Coach')),
      bottomNavigationBar: BottomAppBar(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Icon(Icons.record_voice_over),
              SizedBox(width: 8),
              Text('Practice your sounds'),
              Spacer(),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/practice'),
                icon: Icon(Icons.play_arrow),
                label: Text('Practice'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            // Header card with description (Card widget)
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.language,
                      size: 40,
                      color: Theme.of(context).primaryColor,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Train tricky phonemes with visual feedback, TTS samples, and a simple scoring engine. Select a phrase below to start.',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            // Phrase list: demonstrates ListTile in Cards and Expanded usage
            Expanded(
              child: phraseStore.phrases.isEmpty
                  ? Center(
                      child: Text(
                        'No phrases available. Add some phrases to start practicing.',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: phraseStore.phrases.length,
                      itemBuilder: (ctx, i) {
                        final p = phraseStore.phrases[i];
                        return Card(
                          margin: EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(p.languageTag.toUpperCase()),
                            ),
                            title: Text(
                              p.text,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('Language: ${p.languageTag}'),
                            trailing: IconButton(
                              icon: Icon(Icons.arrow_forward),
                              onPressed: () {
                                Navigator.pushNamed(
                                  ctx,
                                  '/practice',
                                  arguments: p,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SizedBox(height: 8),
            // Add new phrase row (Containers + margin/padding)
            AddPhraseRow(),
          ],
        ),
      ),
    );
  }
}

// ---------- AddPhraseRow (Stateful) ----------

class AddPhraseRow extends StatefulWidget {
  @override
  _AddPhraseRowState createState() => _AddPhraseRowState();
}

class _AddPhraseRowState extends State<AddPhraseRow> {
  final _controller = TextEditingController();
  String lang = 'en';

  @override
  Widget build(BuildContext context) {
    final phraseStore = Provider.of<PhraseStore>(context, listen: false);
    return Container(
      padding: EdgeInsets.all(8),
      margin: EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[100],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Add phrase e.g. "ich"',
              ),
            ),
          ),
          SizedBox(width: 8),
          DropdownButton<String>(
            value: lang,
            items: [
              'en',
              'de',
              'fr',
              'es',
            ].map((e) => DropdownMenuItem(child: Text(e), value: e)).toList(),
            onChanged: (v) => setState(() => lang = v ?? 'en'),
          ),
          SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              final text = _controller.text.trim();
              if (text.isEmpty) return;
              phraseStore.addPhrase(text, lang: lang);
              _controller.clear();
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }
}

// ---------- Practice Screen (Stateful) ----------

class PracticeScreen extends StatefulWidget {
  @override
  _PracticeScreenState createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _lastTranscript = '';
  double _lastScore = 0.0;
  final FlutterTts _tts = FlutterTts();
  // Simple waveform mockups for visualization (random values)
  List<double> _waveform = List.generate(40, (i) => 0.0);
  Timer? _waveTimer;
  Phrase? selectedPhrase;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initPermissions();
    _startWaveTimer();
  }

  void _startWaveTimer() {
    _waveTimer = Timer.periodic(Duration(milliseconds: 120), (t) {
      if (mounted) {
        setState(() {
          // create a moving waveform effect for UI (replace with actual audio samples in real impl)
          _waveform = List.generate(
            40,
            (i) =>
                (sin((DateTime.now().millisecondsSinceEpoch / 200) + i * 0.6) +
                    1) *
                (0.3 + Random().nextDouble() * 0.7),
          );
        });
      }
    });
  }

  Future<void> _initPermissions() async {
    try {
      var status = await Permission.microphone.status;
      if (!status.isGranted) {
        status = await Permission.microphone.request();
        if (status.isDenied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Microphone permission is required for speech recognition',
                ),
              ),
            );
          }
        }
      }
    } catch (e) {
      print('Permission error: $e');
    }
  }

  @override
  void dispose() {
    _waveTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _playNativeSample(String text, String lang) async {
    try {
      await _tts.setLanguage(_mapLangToTtsLocale(lang));
      await _tts.speak(text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error playing sample: $e')));
      }
    }
  }

  String _mapLangToTtsLocale(String lang) {
    switch (lang) {
      case 'de':
        return 'de-DE';
      case 'fr':
        return 'fr-FR';
      case 'es':
        return 'es-ES';
      default:
        return 'en-US';
    }
  }

  Future<void> _startListening(String lang) async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) => print('Status: $status'),
        onError: (error) => print('Error: $error'),
      );

      if (!available) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Speech recognition unavailable')),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _isListening = true;
          _lastTranscript = '';
        });
      }

      await _speech.listen(
        localeId: _mapLangToTtsLocale(lang),
        onResult: (result) {
          if (mounted) {
            setState(() {
              _lastTranscript = result.recognizedWords;
            });
          }
        },
        listenFor: Duration(seconds: 10),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting speech recognition: $e')),
        );
      }
    }
  }

  Future<void> _stopListeningAndScore(String target) async {
    await _speech.stop();
    if (mounted) {
      setState(() => _isListening = false);
    }
    // scoring: placeholder using simple string similarity
    double score = _computeSimpleScore(target, _lastTranscript);
    if (mounted) {
      setState(() {
        _lastScore = score;
      });
    }

    // Save to history
    final history = Provider.of<HistoryStore>(context, listen: false);
    history.addResult(
      PracticeResult(
        id: Uuid().v4(),
        phrase: target,
        score: score,
        when: DateTime.now(),
      ),
    );
  }

  // Simple scoring: normalized Levenshtein-like distance on lowercased strings.
  double _computeSimpleScore(String target, String transcript) {
    final a = target.toLowerCase();
    final b = transcript.toLowerCase();
    if (b.isEmpty) return 0.0;
    final dist = _levenshtein(a, b).toDouble();
    final maxLen = max(a.length, b.length);
    final normalized = 1.0 - (dist / maxLen);
    return normalized.clamp(0.0, 1.0);
  }

  int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;
    List<int> v0 = List<int>.generate(t.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(t.length + 1, 0);
    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        int cost = s[i] == t[j] ? 0 : 1;
        v1[j + 1] = [v1[j] + 1, v0[j + 1] + 1, v0[j] + cost].reduce(min);
      }
      final temp = v0;
      v0 = v1;
      v1 = temp;
    }
    return v0[t.length];
  }

  @override
  Widget build(BuildContext context) {
    final Phrase? arg = ModalRoute.of(context)?.settings.arguments as Phrase?;
    final phraseStore = Provider.of<PhraseStore>(context);

    selectedPhrase =
        arg ??
        selectedPhrase ??
        (phraseStore.phrases.isNotEmpty ? phraseStore.phrases[0] : null);

    // Add early return if no phrases available
    if (selectedPhrase == null && phraseStore.phrases.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Practice')),
        body: Center(
          child: Text('No phrases available. Add some phrases first.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Practice'),
        actions: [
          IconButton(
            icon: Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // Card with selected phrase & controls (Card + ListTile)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.record_voice_over,
                        size: 36,
                        color: Theme.of(context).primaryColor,
                      ),
                      title: Text(
                        selectedPhrase?.text ?? '',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Language: ${selectedPhrase?.languageTag ?? 'en'}',
                      ),
                    ),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: selectedPhrase == null
                              ? null
                              : () => _playNativeSample(
                                  selectedPhrase!.text,
                                  selectedPhrase!.languageTag,
                                ),
                          icon: Icon(Icons.play_circle_fill),
                          label: Text('Play Native'),
                        ),
                        SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: selectedPhrase == null
                              ? null
                              : () => _isListening
                                    ? _stopListeningAndScore(
                                        selectedPhrase!.text,
                                      )
                                    : _startListening(
                                        selectedPhrase!.languageTag,
                                      ),
                          icon: Icon(_isListening ? Icons.stop : Icons.mic),
                          label: Text(_isListening ? 'Stop' : 'Record'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isListening
                                ? Colors.red
                                : Theme.of(context).primaryColor,
                          ),
                        ),
                        Spacer(),
                        IconButton(
                          onPressed: () {
                            // rotate through phrases (just a small demo of passing function as parameter pattern)
                            final idx = phraseStore.phrases.indexWhere(
                              (p) => p.id == selectedPhrase?.id,
                            );
                            final next =
                                phraseStore.phrases[(idx + 1) %
                                    phraseStore.phrases.length];
                            setState(() => selectedPhrase = next);
                          },
                          icon: Icon(Icons.skip_next),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            // Visual feedback: waveform + animated mouth
            Expanded(
              child: Column(
                children: [
                  // Waveform area
                  SizedBox(
                    height: 120,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: WaveformWidget(waveform: _waveform),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  // Animated mouth painter
                  SizedBox(
                    height: 140,
                    child: Card(
                      child: Center(
                        child: AnimatedMouth(
                          intensity: (_lastScore * 1.4).clamp(0.0, 1.0),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  // Score and transcript information
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Transcript: ${_lastTranscript.isEmpty ? "(none)" : _lastTranscript}',
                        ),
                      ),
                      SizedBox(width: 8),
                      ScoreBubble(score: _lastScore),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- WaveformWidget (CustomPainter) ----------

class WaveformWidget extends StatelessWidget {
  final List<double> waveform;

  WaveformWidget({required this.waveform});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WavePainter(points: waveform),
      size: Size.infinite,
    );
  }
}

class _WavePainter extends CustomPainter {
  final List<double> points;

  _WavePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.blueAccent;

    final midY = size.height / 2;
    final spacing = size.width / (points.length - 1);

    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = spacing * i;
      final y = midY - (points[i] * midY * 0.9);
      if (i == 0)
        path.moveTo(x, y);
      else
        path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) => true;
}

// ---------- AnimatedMouth (CustomPainter + animation) ----------

class AnimatedMouth extends StatefulWidget {
  final double intensity; // 0..1 controls openness / tongue movement

  AnimatedMouth({this.intensity = 0.0});

  @override
  _AnimatedMouthState createState() => _AnimatedMouthState();
}

class _AnimatedMouthState extends State<AnimatedMouth>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final drive =
            (sin(_controller.value * 2 * pi) * 0.5 + 0.5) * widget.intensity;
        return CustomPaint(
          size: Size(200, 100),
          painter: _MouthPainter(open: drive),
        );
      },
    );
  }
}

class _MouthPainter extends CustomPainter {
  final double open; // 0..1

  _MouthPainter({required this.open});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.pinkAccent;
    final lipPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = Colors.black;

    final center = Offset(size.width / 2, size.height / 2);
    // Outer mouth ellipse
    final mouthRect = Rect.fromCenter(
      center: center,
      width: size.width * 0.9,
      height: size.height * (0.4 + open * 0.6),
    );
    canvas.drawOval(
      mouthRect,
      Paint()..color = Colors.redAccent.withOpacity(0.2),
    );
    canvas.drawOval(mouthRect, lipPaint);

    // Tongue (ellipse that moves with `open`)
    final tongueHeight = size.height * (0.15 + open * 0.4);
    final tongueRect = Rect.fromCenter(
      center: center + Offset(0, size.height * 0.12 * open),
      width: size.width * 0.6,
      height: tongueHeight,
    );
    canvas.drawOval(tongueRect, paint);
  }

  @override
  bool shouldRepaint(covariant _MouthPainter old) => old.open != open;
}

// ---------- ScoreBubble (Stateless) - demonstrates passing function as parameter pattern usage elsewhere ----------

class ScoreBubble extends StatelessWidget {
  final double score;

  ScoreBubble({required this.score});

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100).round();
    return CircleAvatar(
      radius: 28,
      backgroundColor: score > 0.75
          ? Colors.green
          : (score > 0.4 ? Colors.orange : Colors.red),
      child: Text(
        '$pct%',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ---------- History Screen ----------

class HistoryScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final history = Provider.of<HistoryStore>(context);
    return Scaffold(
      appBar: AppBar(title: Text('Practice History')),
      body: history.history.isEmpty
          ? Center(
              child: Text(
                'No practice history yet.\nStart practicing to see your results!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.all(8),
              itemCount: history.history.length,
              itemBuilder: (ctx, i) {
                final r = history.history[i];
                return Card(
                  child: ListTile(
                    leading: Icon(Icons.history),
                    title: Text(r.phrase),
                    subtitle: Text('${r.when}'),
                    trailing: Text('${(r.score * 100).round()}%'),
                  ),
                );
              },
            ),
    );
  }
}
