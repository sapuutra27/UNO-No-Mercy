import 'package:flutter/material.dart';

import '../audio.dart';
import '../models.dart';
import '../settings.dart';
import '../widgets/nm_ui.dart';
import '../widgets/uno_card.dart';
import '../lang.dart';

class OptionsScreen extends StatelessWidget {
  final AppSettings settings;
  final VoidCallback onBack;

  const OptionsScreen({super.key, required this.settings, required this.onBack});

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
    return NmScaffold(
      title: tr('Options', 'Opsi'),
      onBack: onBack,
      dim: true,
      child: NmScroll(
        maxWidth: 480,
        children: [
          NmPanel(
            shadow: kNmYellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NmSection(tr('Display', 'Tampilan')),
                _preview(settings.cardScale),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(tr('Card size', 'Ukuran kartu')),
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
                Text(tr('Accent color', 'Warna aksen')),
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
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const NmBreak(),
          NmPanel(
            shadow: kNmRed,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Top card color glow', 'Cahaya warna kartu teratas')),
                  value: settings.glow,
                  onChanged: settings.setGlow,
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Auto-sort cards', 'Urutkan kartu otomatis')),
                  value: settings.autoSort,
                  onChanged: settings.setAutoSort,
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Haptic feedback', 'Getaran (haptic)')),
                  value: settings.haptic,
                  onChanged: settings.setHaptic,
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
                NmSection(tr('Language', 'Bahasa')),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<bool>(value: false, label: Text('English')),
                    ButtonSegment<bool>(value: true, label: Text('Indonesia')),
                  ],
                  selected: {appIndonesian},
                  onSelectionChanged: (s) => settings.setIndonesian(s.first),
                ),
                const SizedBox(height: 14),
                const NmSection('Single Player'),
                Text(tr('Bot speed', 'Kecepatan bot')),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  showSelectedIcon: false,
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
              ],
            ),
          ),
          const NmBreak(),
          NmPanel(
            shadow: kNmBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NmSection(tr('Sound', 'Suara')),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Background music', 'Musik latar')),
                  value: settings.musicOn,
                  onChanged: settings.setMusicOn,
                ),
                Row(
                  children: [
                    Text(tr('Music volume', 'Volume musik')),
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
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Sound effects', 'Efek suara')),
                  value: settings.sfxOn,
                  onChanged: settings.setSfxOn,
                ),
                Row(
                  children: [
                    Text(tr('Effects volume', 'Volume efek')),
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
              ],
            ),
          ),
          const SizedBox(height: 22),
          NmBoard(
            label: tr('Restore defaults', 'Kembalikan default'),
            center: true,
            onTap: settings.reset,
          ),
        ],
      ),
    );
  }
}
