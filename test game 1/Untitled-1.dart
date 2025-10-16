// main.dart
// Game Tebak Gambar - versi lengkap: timer, level, suara, dan animasi
// Bergantung pada paket: audioplayers: ^1.0.1 (atau versi terbaru yang kompatibel)
// Cara pakai: letakkan file ini sebagai lib/main.dart di proyek Flutter

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(TebakGambarApp());
}

class TebakGambarApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tebak Gambar - Lengkap',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: HomePage(),
    );
  }
}

enum Level { easy, medium, hard }

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Level _selectedLevel = Level.easy;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Tebak Gambar')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Pilih Level', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 20),
            ToggleButtons(
              isSelected: [
                _selectedLevel == Level.easy,
                _selectedLevel == Level.medium,
                _selectedLevel == Level.hard,
              ],
              onPressed: (i) {
                setState(() {
                  _selectedLevel = Level.values[i];
                });
              },
              children: [Text('Mudah'), Text('Sedang'), Text('Sulit')],
            ),
            SizedBox(height: 30),
            ElevatedButton.icon(
              icon: Icon(Icons.play_arrow),
              label: Text('Mulai Game'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GamePage(level: _selectedLevel),
                  ),
                );
              },
            ),
            SizedBox(height: 20),
            Text('Catatan: pastikan Anda telah menambah assets gambar dan suara di pubspec.yaml.'),
          ],
        ),
      ),
    );
  }
}

class GamePage extends StatefulWidget {
  final Level level;
  GamePage({required this.level});
  @override
  _GamePageState createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  // Data soal sederhana. Di proyek nyata Anda bisa memuat JSON atau API.
  final List<Map<String, dynamic>> _baseSoal = [
    {
      'gambar': 'assets/kucing.png',
      'jawaban': 'Kucing',
      'opsi': ['Anjing', 'Kucing', 'Burung', 'Ikan']
    },
    {
      'gambar': 'assets/mobil.png',
      'jawaban': 'Mobil',
      'opsi': ['Sepeda', 'Motor', 'Mobil', 'Kereta']
    },
    {
      'gambar': 'assets/rumah.png',
      'jawaban': 'Rumah',
      'opsi': ['Sekolah', 'Rumah', 'Kantor', 'Gudang']
    },
    {
      'gambar': 'assets/apel.png',
      'jawaban': 'Apel',
      'opsi': ['Jeruk', 'Pisang', 'Apel', 'Mangga']
    },
  ];

  late List<Map<String, dynamic>> _soal;
  int _index = 0;
  int _skor = 0;
  int _waktuSisa = 10;
  Timer? _timer;
  bool _isAnswered = false;

  // audio
  final AudioCache _audioCache = AudioCache(prefix: 'assets/sounds/');
  final AudioPlayer _audioPlayer = AudioPlayer();

  // animation
  double _scaleScore = 1.0;

  @override
  void initState() {
    super.initState();
    _prepareSoal();
    _startTimerForLevel();
    // preload sounds
    _audioCache.loadAll(['correct.mp3', 'wrong.mp3', 'tick.mp3']);
  }

  void _prepareSoal() {
    // salin base soal dan acak (simple shuffle)
    _soal = List<Map<String, dynamic>>.from(_baseSoal);
    _soal.shuffle();
  }

  int _timeLimitForLevel() {
    switch (widget.level) {
      case Level.easy:
        return 12; // detik
      case Level.medium:
        return 8;
      case Level.hard:
        return 6;
    }
  }

  int _optionsCountForLevel() {
    switch (widget.level) {
      case Level.easy:
        return 3; // tampil 3 opsi acak
      case Level.medium:
        return 4;
      case Level.hard:
        return 4;
    }
  }

  void _startTimerForLevel() {
    _waktuSisa = _timeLimitForLevel();
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (t) {
      setState(() {
        _waktuSisa -= 1;
      });
      // play tick sound on last 3 seconds
      if (_waktuSisa <= 3 && _waktuSisa > 0) {
        _audioCache.play('tick.mp3');
      }
      if (_waktuSisa <= 0) {
        _handleTimeout();
      }
    });
  }

  void _handleTimeout() {
    _timer?.cancel();
    if (!_isAnswered) {
      _audioCache.play('wrong.mp3');
    }
    _moveNext();
  }

  void _moveNext() {
    setState(() {
      _isAnswered = false;
      _index++;
    });
    if (_index >= _soal.length) {
      _endGame();
    } else {
      _startTimerForLevel();
    }
  }

  void _endGame() {
    _timer?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultPage(skor: _skor, total: _soal.length)),
    );
  }

  void _onSelectAnswer(String pilihan) {
    if (_isAnswered) return; // mencegah double tap
    _isAnswered = true;
    _timer?.cancel();

    final benar = _soal[_index]['jawaban'] == pilihan;
    if (benar) {
      _skor += 1;
      _audioCache.play('correct.mp3');
      // animasi skor
      setState(() {
        _scaleScore = 1.5;
      });
      Future.delayed(Duration(milliseconds: 300), () {
        setState(() {
          _scaleScore = 1.0;
        });
      });
    } else {
      _audioCache.play('wrong.mp3');
    }

    // lanjut ke soal berikutnya sedikit jeda
    Future.delayed(Duration(milliseconds: 700), () {
      _moveNext();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _soal.length) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final data = _soal[_index];
    final opsiList = List<String>.from(data['opsi']);
    opsiList.shuffle();

    // limit opsi sesuai level (untuk easy ambil 3 opsi)
    final int opsiCount = _optionsCountForLevel();
    final displayedOpsi = opsiList.take(opsiCount).toList();
    // pastikan jawaban ada di opsi
    if (!displayedOpsi.contains(data['jawaban'])) {
      displayedOpsi[0] = data['jawaban'];
      displayedOpsi.shuffle();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Tebak Gambar - Soal ${_index + 1}/${_soal.length}'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Center(
              child: AnimatedScale(
                scale: _scaleScore,
                duration: Duration(milliseconds: 250),
                child: Text('Skor: $_skor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: 10),
          // progress waktu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: LinearProgressIndicator(
              value: _waktuSisa / _timeLimitForLevel(),
              minHeight: 8,
            ),
          ),
          SizedBox(height: 8),
          Text('Waktu: $_waktuSisa detik'),
          SizedBox(height: 16),

          // gambar
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade100,
                      boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
                    ),
                    child: Image.asset(data['gambar'], fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),

          // opsi jawaban
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: displayedOpsi.map((o) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _onSelectAnswer(o),
                      child: Text(o, style: TextStyle(fontSize: 18)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ResultPage extends StatelessWidget {
  final int skor;
  final int total;
  ResultPage({required this.skor, required this.total});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Hasil')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Skor Anda', style: TextStyle(fontSize: 20)),
            SizedBox(height: 10),
            Text('$skor / $total', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
            SizedBox(height: 30),
            ElevatedButton(
              child: Text('Main Lagi'),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => HomePage()),
                );
              },
            )
          ],
        ),
      ),
    );
  }
}

/*
INSTRUKSI TAMBAHAN:
1) pubspec.yaml - tambahkan:

flutter:
  assets:
    - assets/kucing.png
    - assets/mobil.png
    - assets/rumah.png
    - assets/apel.png
    - assets/sounds/correct.mp3
    - assets/sounds/wrong.mp3
    - assets/sounds/tick.mp3

2) Dependencies (di pubspec.yaml):

dependencies:
  flutter:
    sdk: flutter
  audioplayers: ^1.0.1

3) Letakkan file gambar di folder project/assets/...
   Letakkan file suara (mp3) di project/assets/sounds/...

4) Build:
 - Android: flutter build apk
 - Windows: flutter build windows

Catatan: contoh suara (correct.mp3, wrong.mp3, tick.mp3) bisa Anda buat sendiri atau unduh dari sumber bebas royalti.

Modifikasi lebih lanjut:
- Tambah database soal (JSON/SQLite) untuk banyak pertanyaan.
- Beri level yang mengubah jumlah soal atau kriterianya.
- Tambah leaderboard lokal atau online.
*/
