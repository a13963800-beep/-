import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const QuranApp());
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'القرآن الكريم',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        useMaterial3: true,
      ),
      home: const SurahListScreen(),
    );
  }
}

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  List<dynamic> surahs = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchSurahs();
  }

  Future<void> fetchSurahs() async {
    try {
      final res = await http.get(Uri.parse('https://api.alquran.cloud/v1/surah'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          surahs = data['data'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'تعذر جلب قائمة السور (${res.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'تحقق من الاتصال بالإنترنت';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('القرآن الكريم')),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Text(error!))
                : ListView.separated(
                    itemCount: surahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final surah = surahs[index];
                      final int number = surah['number'];
                      return ListTile(
                        leading: CircleAvatar(child: Text('$number')),
                        title: Text(
                          surah['name'] ?? '',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${surah['englishNameTranslation'] ?? ''} • ${surah['numberOfAyahs']} آية',
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SurahReaderScreen(
                                surahNumber: number,
                                surahName: surah['name'] ?? '',
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }
}

class SurahReaderScreen extends StatefulWidget {
  final int surahNumber;
  final String surahName;

  const SurahReaderScreen({
    super.key,
    required this.surahNumber,
    required this.surahName,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final AudioPlayer _player = AudioPlayer();
  List<dynamic> ayahs = [];
  bool isLoading = true;
  bool isPlaying = false;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchSurahText();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => isPlaying = state == PlayerState.playing);
      }
    });
  }

  Future<void> fetchSurahText() async {
    try {
      final url =
          'https://api.alquran.cloud/v1/surah/${widget.surahNumber}/quran-uthmani';
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          ayahs = data['data']['ayahs'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'تعذر تحميل الآيات';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'تحقق من الاتصال بالإنترنت';
        isLoading = false;
      });
    }
  }

  String getAudioUrl() {
    final surahCode = widget.surahNumber.toString().padLeft(3, '0');
    return 'https://server8.mp3quran.net/afs/$surahCode.mp3';
  }

  Future<void> toggleAudio() async {
    if (isPlaying) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(getAudioUrl()));
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fullText = ayahs
        .map((a) => '${a['text']} ﴿${a['numberInSurah']}﴾')
        .join(' ');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.surahName)),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Text(error!))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      fullText,
                      textAlign: TextAlign.justify,
                      style: const TextStyle(fontSize: 24, height: 2.0),
                    ),
                  ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: toggleAudio,
          icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
          label: Text(isPlaying ? 'إيقاف التلاوة' : 'تشغيل التلاوة'),
        ),
      ),
    );
  }
}
