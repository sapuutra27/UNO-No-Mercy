import 'package:flutter/material.dart';

import '../audio.dart';
import '../models.dart';
import '../settings.dart';
import '../widgets/uno_card.dart';

class OptionsScreen extends StatelessWidget {
  final AppSettings settings;
  final VoidCallback onBack;

  const OptionsScreen({super.key, required this.settings, required this.onBack});

  Widget _section(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 2,
          fontWeight: FontWeight.w700,
          color: Colors.white54,
        ),
      ),
    );
  }

  Widget _preview(double scale) {
    const cards = [
      UnoCard(id: 1, color: 'R', type: 'num', value: 7),
      UnoCard(id: 2, color: 'B', type: 'draw2', value: -1),
      UnoCard(id: 3, color: 'W', type: 'wdraw10', value: -1),
    ];
    return SizedBox(
      height: 72 * scale * 1.5 + 12,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final c in cards)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: UnoCardView(card: c, width: 72 * scale),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: BackButton(onPressed: onBack),
        title: const Text('Options'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                _section('TAMPILAN'),
                _preview(settings.cardScale),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Ukuran kartu'),
                    Expanded(
                      child: Slider(
                        value: settings.cardScale,
                        min: AppSettings.minScale,
                        max: AppSettings.maxScale,
                        divisions: 5,
                        label: '${(settings.cardScale * 100).round()}%',
                        onChanged: settings.setCardScale,
                        onChangeEnd: (_) => settings.persist(),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${(settings.cardScale * 100).round()}%',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Warna aksen'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  children: [
                    for (var i = 0; i < AppSettings.accents.length; i++)
                      GestureDetector(
                        onTap: () => settings.setAccent(i),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppSettings.accents[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: settings.accent == i
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: settings.accent == i
                              ? Icon(
                                  Icons.check,
                                  color: i == 1 ? Colors.black : Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cahaya warna kartu teratas'),
                  value: settings.glow,
                  onChanged: settings.setGlow,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Urutkan kartu otomatis'),
                  value: settings.autoSort,
                  onChanged: settings.setAutoSort,
                ),
                _section('SUARA'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Musik latar'),
                  value: settings.musicOn,
                  onChanged: settings.setMusicOn,
                ),
                Row(
                  children: [
                    const Text('Volume musik'),
                    Expanded(
                      child: Slider(
                        value: settings.musicVol,
                        onChanged: settings.musicOn ? settings.setMusicVol : null,
                        onChangeEnd: (_) => settings.persist(),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Efek suara'),
                  value: settings.sfxOn,
                  onChanged: settings.setSfxOn,
                ),
                Row(
                  children: [
                    const Text('Volume efek'),
                    Expanded(
                      child: Slider(
                        value: settings.sfxVol,
                        onChanged: settings.sfxOn ? settings.setSfxVol : null,
                        onChangeEnd: (_) {
                          settings.persist();
                          Sfx.instance.play('click');
                        },
                      ),
                    ),
                  ],
                ),
                _section('SINGLE PLAYER'),
                const Text('Kecepatan bot'),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  segments: [
                    for (var i = 0; i < AppSettings.speedNames.length; i++)
                      ButtonSegment<int>(
                        value: i,
                        label: Text(AppSettings.speedNames[i]),
                      ),
                  ],
                  selected: {settings.botSpeed},
                  onSelectionChanged: (s) => settings.setBotSpeed(s.first),
                ),
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: settings.reset,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text('Kembalikan default'),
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
