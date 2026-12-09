import 'package:flutter/material.dart';

import '../lang.dart';
import '../stats.dart';
import '../widgets/nm_ui.dart';

class StatsScreen extends StatefulWidget {
  final VoidCallback onBack;

  const StatsScreen({super.key, required this.onBack});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _tab = 0;

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Reset statistics?', 'Reset statistik?')),
        content: Text(tr(
          'All wins, losses and scores will be erased. This cannot be undone.',
          'Semua data menang, kalah, dan skor akan dihapus. Tindakan ini tidak bisa dibatalkan.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('Cancel', 'Batal')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr('Reset', 'Reset')),
          ),
        ],
      ),
    );
    if (ok == true) await GameStats.instance.reset();
  }

  Widget _row(String label, String value, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, color: Color(0xFFC9CAD1)),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: GameStats.instance,
      builder: (context, _) {
        final st = GameStats.instance;
        final StatBucket b = _tab == 0
            ? st.all
            : st.bucket(_tab == 1 ? StatMode.solo : StatMode.online);
        final pct = (b.winRate * 100).round();
        final accent = nmAccent(context).color;
        return NmScaffold(
          title: tr('Statistics', 'Statistik'),
          onBack: widget.onBack,
          dim: true,
          child: NmScroll(
            maxWidth: 420,
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<int>(value: 0, label: Text(tr('All', 'Semua'))),
                  const ButtonSegment<int>(value: 1, label: Text('Solo')),
                  const ButtonSegment<int>(value: 2, label: Text('Online')),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
              const SizedBox(height: 18),
              NmPanel(
                shadow: kNmBlue,
                child: Column(
                  children: [
                    NmSection(tr('Win rate', 'Rasio menang')),
                    const SizedBox(height: 4),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: b.winRate.clamp(0.0, 1.0).toDouble(),
                        minHeight: 10,
                        backgroundColor: const Color(0xFF2A2B31),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr('${b.wins} of ${b.matches} matches won',
                          '${b.wins} dari ${b.matches} pertandingan dimenangkan'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8A8A92),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              NmPanel(
                shadow: kNmGreen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NmSection(tr('Matches', 'Pertandingan')),
                    const SizedBox(height: 10),
                    _row(tr('Played', 'Dimainkan'), '${b.matches}'),
                    _row(tr('Wins', 'Menang'), '${b.wins}'),
                    _row(tr('Losses', 'Kalah'), '${b.losses}'),
                    _row(tr('Highest score', 'Skor tertinggi'), '${b.bestScore}',
                        last: true),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              NmPanel(
                shadow: kNmYellow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NmSection(tr('Rounds & streak', 'Ronde & beruntun')),
                    const SizedBox(height: 10),
                    _row(tr('Rounds played', 'Ronde dimainkan'), '${b.rounds}'),
                    _row(tr('Rounds won', 'Ronde dimenangkan'), '${b.roundWins}'),
                    _row(tr('Current win streak', 'Menang beruntun saat ini'),
                        '${b.streak}'),
                    _row(tr('Best win streak', 'Menang beruntun terbaik'),
                        '${b.bestStreak}',
                        last: true),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              NmBoard(
                label: tr('Reset statistics', 'Reset statistik'),
                center: true,
                onTap: _confirmReset,
              ),
            ],
          ),
        );
      },
    );
  }
}
