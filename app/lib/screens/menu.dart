import 'package:flutter/material.dart';

import '../widgets/nm_ui.dart';

class MenuScreen extends StatelessWidget {
  final VoidCallback onPlay;
  final VoidCallback onOptions;
  final VoidCallback onCredits;
  final VoidCallback onExit;

  const MenuScreen({
    super.key,
    required this.onPlay,
    required this.onOptions,
    required this.onCredits,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      child: NmScroll(
        children: [
          const Center(child: UnoLogo(width: 270)),
          const SizedBox(height: 34),
          NmBoard(
            label: 'Play Game',
            primary: true,
            onTap: onPlay,
            cards: const [
              NmMiniCard(
                color: kNmBlack,
                wild: true,
                corner: '+4',
                width: 40,
              ),
            ],
          ),
          const SizedBox(height: 14),
          NmBoard(
            label: 'Options',
            shadow: kNmBlue,
            onTap: onOptions,
            cards: const [
              NmMiniCard(
                color: kNmBlue,
                icon: Icons.swap_horiz,
                width: 40,
              ),
            ],
          ),
          const SizedBox(height: 14),
          NmBoard(
            label: 'Credits',
            shadow: kNmGreen,
            onTap: onCredits,
            cards: const [
              NmMiniCard(
                color: kNmGreen,
                mark: '7',
                corner: '7',
                width: 40,
              ),
            ],
          ),
          const SizedBox(height: 14),
          NmBoard(
            label: 'Exit',
            shadow: kNmRed,
            onTap: onExit,
            cards: const [
              NmMiniCard(
                color: kNmRed,
                icon: Icons.block,
                width: 40,
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Fan project tidak resmi. UNO adalah merek dagang Mattel.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Color(0xFF8A8A92)),
          ),
        ],
      ),
    );
  }
}

class PlayModeScreen extends StatelessWidget {
  final VoidCallback onSingle;
  final VoidCallback onMulti;
  final VoidCallback onBack;

  const PlayModeScreen({
    super.key,
    required this.onSingle,
    required this.onMulti,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      onBack: onBack,
      child: NmScroll(
        children: [
          const Center(child: UnoLogo(width: 210)),
          const SizedBox(height: 34),
          NmBoard(
            label: 'Single Player',
            subtitle: 'Lawan bot, 1 sampai 6 bot',
            primary: true,
            big: true,
            onTap: onSingle,
            cards: const [
              NmMiniCard(
                color: kNmYellow,
                mark: '+2',
                corner: '+2',
                width: 46,
              ),
            ],
          ),
          const SizedBox(height: 20),
          NmBoard(
            label: 'Multiplayer',
            subtitle: 'Room online (mode test)',
            big: true,
            shadow: kNmBlue,
            onTap: onMulti,
            cards: const [
              NmMiniCard(
                color: kNmBlack,
                wild: true,
                corner: '+10',
                width: 46,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
