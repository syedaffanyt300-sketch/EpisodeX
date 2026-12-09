import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const EpisodeXApp());

const bg = Color(0xFF000000);
const panel = Color(0xFF101010);
const panel2 = Color(0xFF191919);
const accent = Color(0xFFB7FF5A);

class Series {
  Series({
    required this.title,
    required this.total,
    this.watched = 0,
    this.youtubeUrl = '',
  });

  String title;
  int total;
  int watched;
  String youtubeUrl;

  Map<String, dynamic> toJson() => {
        'title': title,
        'total': total,
        'watched': watched,
        'youtubeUrl': youtubeUrl,
      };

  factory Series.fromJson(Map<String, dynamic> json) => Series(
        title: json['title'] ?? 'Untitled',
        total: json['total'] ?? 1,
        watched: json['watched'] ?? 0,
        youtubeUrl: json['youtubeUrl'] ?? '',
      );
}

class EpisodeXApp extends StatelessWidget {
  const EpisodeXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EpisodeX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          surface: panel,
          secondary: accent,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const Dashboard(),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List<Series> series = [];
  bool loading = true;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('series');
    if (raw != null) {
      final decoded = jsonDecode(raw) as List;
      series = decoded
          .map((e) => Series.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      series = [
        Series(title: 'Bleach', total: 366, watched: 51),
        Series(title: 'One Piece', total: 1000, watched: 0),
      ];
      await save();
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'series', jsonEncode(series.map((e) => e.toJson()).toList()));
  }

  int get watched => series.fold(0, (sum, s) => sum + s.watched);
  int get pending => series.fold(0, (sum, s) => sum + (s.total - s.watched));

  void addSeries() {
    final title = TextEditingController();
    final total = TextEditingController();
    final watchedCtrl = TextEditingController(text: '0');
    final url = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add a series',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            field(title, 'Series name (e.g. Naruto)'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: field(total, 'Total episodes',
                        keyboard: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(
                    child: field(watchedCtrl, 'Watched so far',
                        keyboard: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 10),
            field(url, 'YouTube playlist URL (optional)'),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  final count = int.tryParse(total.text.trim());
                  final startWatched =
                      int.tryParse(watchedCtrl.text.trim()) ?? 0;
                  if (title.text.trim().isEmpty || count == null || count < 1) {
                    return;
                  }
                  setState(() => series.insert(
                      0,
                      Series(
                        title: title.text.trim(),
                        total: count,
                        watched: startWatched.clamp(0, count),
                        youtubeUrl: url.text.trim(),
                      )));
                  save();
                  Navigator.pop(ctx);
                },
                child: const Text('Add series',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void editEpisodeDialog(Series s) {
    final epCtrl = TextEditingController(text: '${s.watched}');
    final totalCtrl = TextEditingController(text: '${s.total}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: Text('Update ${s.title}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            field(epCtrl, 'Watched episodes', keyboard: TextInputType.number),
            const SizedBox(height: 10),
            field(totalCtrl, 'Total episodes', keyboard: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: accent, foregroundColor: Colors.black),
            onPressed: () {
              final newTotal =
                  (int.tryParse(totalCtrl.text.trim()) ?? s.total).clamp(1, 99999);
              final newWatched =
                  (int.tryParse(epCtrl.text.trim()) ?? s.watched)
                      .clamp(0, newTotal);
              setState(() {
                s.total = newTotal;
                s.watched = newWatched;
              });
              save();
              Navigator.pop(ctx);
            },
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget field(TextEditingController c, String hint,
          {TextInputType? keyboard}) =>
      TextField(
        controller: c,
        keyboardType: keyboard,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: panel2,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
        ),
      );

  void updateWatched(Series s, int value) {
    setState(() => s.watched = value.clamp(0, s.total));
    save();
  }

  @override
  Widget build(BuildContext context) {
    final totalAll = series.fold<int>(0, (a, s) => a + s.total);
    final percent = series.isEmpty || totalAll == 0 ? 0.0 : watched / totalAll;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        title: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'episodex_icon_512.png',
              width: 30,
              height: 30,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.play_circle_fill_rounded,
                  color: accent,
                  size: 27),
            ),
          ),
          const SizedBox(width: 10),
          const Text('EpisodeX',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.5)),
        ]),
        actions: [
          IconButton(
              onPressed: addSeries,
              icon: const Icon(Icons.add_circle_outline,
                  color: accent, size: 27)),
          const SizedBox(width: 8),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: accent))
          : tab == 0
              ? dashboard(percent)
              : settingsPage(),
      bottomNavigationBar: NavigationBar(
        backgroundColor: bg,
        indicatorColor: accent.withOpacity(.13),
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.grid_view_rounded), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton(
              backgroundColor: accent,
              foregroundColor: Colors.black,
              onPressed: addSeries,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget dashboard(double percent) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
        children: [
          const Text('YOUR WATCHLIST',
              style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          const Text('Keep your story\ngoing.',
              style: TextStyle(
                  fontSize: 30, height: 1.08, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF1D2813), Color(0xFF101010)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent.withOpacity(.22)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('TOTAL PROGRESS',
                  style: TextStyle(
                      color: Colors.white60, fontSize: 10, letterSpacing: 1.7)),
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${(percent * 100).round()}%',
                    style: const TextStyle(
                        fontSize: 38, fontWeight: FontWeight.w800)),
                const Padding(
                    padding: EdgeInsets.only(bottom: 7, left: 7),
                    child: Text('completed',
                        style: TextStyle(color: Colors.white60))),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: percent,
                    minHeight: 7,
                    backgroundColor: Colors.white12,
                    color: accent,
                  )),
              const SizedBox(height: 16),
              Row(children: [
                stat('$watched', 'WATCHED'),
                const SizedBox(width: 28),
                stat('$pending', 'PENDING'),
                const Spacer(),
                stat('${series.length}', 'SERIES'),
              ]),
            ]),
          ),
          const SizedBox(height: 27),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('MY SERIES',
                style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800)),
            Text('${series.length} titles',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
          const SizedBox(height: 12),
          if (series.isEmpty)
            Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: panel, borderRadius: BorderRadius.circular(18)),
                child: const Center(
                    child: Text('No series yet. Tap + to add your first one.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60))))
          else
            ...series.map(seriesCard),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: panel, borderRadius: BorderRadius.circular(18)),
            child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, color: accent),
                  SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('AUTO TRACKING',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(height: 5),
                        Text(
                            'Playback timer and automatic episode completion will activate when the in-app YouTube player is connected.',
                            style: TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                                height: 1.4)),
                      ])),
                ]),
          ),
        ],
      );

  Widget stat(String value, String label) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        Text(label,
            style: const TextStyle(
                fontSize: 9, color: Colors.white54, letterSpacing: 1)),
      ]);

  Widget seriesCard(Series s) {
    final p = s.total == 0 ? 0.0 : s.watched / s.total;
    final isDone = s.watched >= s.total;
    return InkWell(
      onTap: () => editEpisodeDialog(s),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: isDone
                    ? accent.withOpacity(.35)
                    : Colors.white.withOpacity(.06))),
        child: Column(children: [
          Row(children: [
            Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                    color: accent.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(
                    isDone
                        ? Icons.check_circle_outline_rounded
                        : Icons.movie_outlined,
                    color: accent)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(s.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 3),
                  Text(
                      '${s.watched} / ${s.total} episodes • ${(p * 100).round()}%',
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
            PopupMenuButton<String>(
              color: panel2,
              onSelected: (v) {
                if (v == 'edit') {
                  editEpisodeDialog(s);
                } else if (v == 'reset') {
                  updateWatched(s, 0);
                } else if (v == 'delete') {
                  setState(() => series.remove(s));
                  save();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit episodes')),
                PopupMenuItem(value: 'reset', child: Text('Reset to 0')),
                PopupMenuItem(value: 'delete', child: Text('Remove series')),
              ],
            ),
          ]),
          const SizedBox(height: 13),
          ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                  value: p,
                  minHeight: 5,
                  backgroundColor: Colors.white12,
                  color: accent)),
          const SizedBox(height: 10),
          Row(children: [
            Text(isDone ? 'Completed' : 'Next: Episode ${s.watched + 1}',
                style: TextStyle(
                    color: isDone ? accent : Colors.white54, fontSize: 11)),
            const Spacer(),
            if (s.watched > 0)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Decrease episode',
                onPressed: () => updateWatched(s, s.watched - 1),
                icon: const Icon(Icons.remove_circle_outline,
                    size: 19, color: Colors.white54),
              ),
            TextButton(
              onPressed: isDone ? null : () => updateWatched(s, s.watched + 1),
              child: Text(isDone ? 'Done' : 'Mark next watched'),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget settingsPage() => ListView(padding: const EdgeInsets.all(20), children: [
        const Text('SETTINGS',
            style: TextStyle(color: accent, letterSpacing: 2, fontSize: 11)),
        const SizedBox(height: 12),
        const Text('EpisodeX',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        settingTile(
          Icons.restore_rounded,
          'Restore sample series',
          'Add Bleach & One Piece back to your watchlist',
          onTap: () {
            setState(() {
              series = [
                Series(title: 'Bleach', total: 366, watched: 51),
                Series(title: 'One Piece', total: 1000, watched: 0),
              ];
            });
            save();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sample watchlist restored')),
            );
          },
        ),
        settingTile(
          Icons.delete_sweep_outlined,
          'Clear all watchlist data',
          'Remove all saved series from this device',
          onTap: () {
            setState(() => series.clear());
            save();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('All watchlist data cleared')),
            );
          },
        ),
        settingTile(Icons.timer_outlined, 'Playback tracking',
            'In-app YouTube player integration — next build stage'),
        settingTile(Icons.cloud_outlined, 'Cloud backup',
            'Firebase sync — next build stage'),
        settingTile(Icons.info_outline, 'Version', '0.1.0 (Android APK)'),
      ]);
    Widget settingTile(IconData icon, String title, String subtitle,
          {VoidCallback? onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
              color: panel, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(icon, color: accent),
            const SizedBox(width: 13),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: Colors.white38),
          ]),
        ),
      );
}
