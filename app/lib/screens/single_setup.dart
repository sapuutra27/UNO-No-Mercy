import 'package:flutter/material.dart';

import '../bot.dart';
import '../settings.dart';
import '../widgets/nm_ui.dart';
import '../lang.dart';

class SingleSetupScreen extends StatefulWidget {
  final String initialName;
  final AppSettings settings;
  final void Function(String name, int bots, BotLevel level) onStart;
  final VoidCallback onBack;

  const SingleSetupScreen({
    super.key,
    required this.initialName,
    required this.settings,
    required this.onStart,
    required this.onBack,
  });

  @override
  State<SingleSetupScreen> createState() => _SingleSetupScreenState();
}

class _SingleSetupScreenState extends State<SingleSetupScreen> {
  static const int maxBots = 5;

  late final TextEditingController _name =
      TextEditingController(text: widget.initialName);
  int _bots = 3;
  late int _level = widget.settings.botLevel;
  String? _hint;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _chipLabel(int n) => n == 1 ? '1 vs 1' : 'vs $n';

  void _start() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _hint = tr('Enter your name first.', 'Isi nama dulu.'));
      return;
    }
    widget.settings.setBotLevel(_level);
    widget.onStart(name, _bots, BotLevel.values[_level]);
  }

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      title: 'Single Player',
      onBack: widget.onBack,
      dim: true,
      child: NmScroll(
        maxWidth: 420,
        children: [
          NmPanel(
            shadow: kNmYellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  maxLength: 16,
                  decoration: InputDecoration(
                    labelText: tr('Your name', 'Namamu'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 24),
                NmSection(tr('Opponents', 'Jumlah lawan')),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var n = 1; n <= maxBots; n++)
                      NmChip(
                        label: _chipLabel(n),
                        selected: _bots == n,
                        onTap: () => setState(() => _bots = n),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr('You + $_bots bots = ${_bots + 1} players', 'Kamu + $_bots bot = ${_bots + 1} pemain'),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          ),
          const NmBreak(),
          NmPanel(
            shadow: kNmBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NmSection(tr('Difficulty', 'Tingkat kesulitan')),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final lv in BotLevel.values)
                      NmChip(
                        label: botProfiles[lv]!.label,
                        selected: _level == lv.index,
                        onTap: () => setState(() => _level = lv.index),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    const [
                      'Bots often pick the wrong card, sometimes forget to stack, and rarely catch UNO.',
                      'Bots play a balanced game with basic strategy.',
                      'Bots rarely make mistakes, save wild cards and catch UNO quickly.',
                      'Bots read opponent card counts and target players close to being out.',
                      'No mercy. Bots attack as hard as possible, always catch UNO and never slip.',
                    ][_level],
                    botProfiles[BotLevel.values[_level]]!.info,
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          NmBoard(
            label: tr('Start Game', 'Mulai Game'),
            primary: true,
            center: true,
            onTap: _start,
          ),
          if (_hint != null) ...[
            const SizedBox(height: 12),
            Text(
              _hint!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ],
        ],
      ),
    );
  }
}
