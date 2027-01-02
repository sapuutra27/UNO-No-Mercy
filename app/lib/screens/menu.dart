import 'package:flutter/material.dart';

import '../widgets/nm_ui.dart';
import '../lang.dart';

class MenuScreen extends StatefulWidget {
  final VoidCallback onPlay;
  final VoidCallback onStats;
  final VoidCallback onOptions;
  final VoidCallback onHelp;
  final VoidCallback onCredits;
  final VoidCallback onExit;

  static bool _introPlayed = false;

  const MenuScreen({
    super.key,
    required this.onPlay,
    required this.onStats,
    required this.onOptions,
    required this.onHelp,
    required this.onCredits,
    required this.onExit,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  static int _last = 0;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final PageController _pages =
      PageController(initialPage: _last, viewportFraction: 0.47);
  late final Animation<double> _in =
      CurvedAnimation(parent: _c, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    if (MenuScreen._introPlayed) {
      _c.value = 1;
    } else {
      MenuScreen._introPlayed = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _c.dispose();
    super.dispose();
  }

  double get _position => _pages.hasClients && _pages.position.haveDimensions
      ? (_pages.page ?? _last.toDouble())
      : _last.toDouble();

  Widget _item(int i, Widget board) {
    return AnimatedBuilder(
      animation: _pages,
      child: board,
      builder: (context, child) {
        final away = (_position - i).abs().clamp(0.0, 1.0).toDouble();
        final side = away > 0.5;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: side
              ? () => _pages.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                  )
              : null,
          child: Center(
            child: Opacity(
              opacity: 1 - 0.35 * away,
              child: Transform.scale(
                scale: 1 - 0.1 * away,
                child: IgnorePointer(
                  ignoring: side,
                  child: SizedBox(
                    width: 186,
                    child: FittedBox(
                      child: SizedBox(width: 230, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final boards = <Widget>[
      NmBoard(
        label: tr('Play Game', 'Main'),
        primary: true,
        onTap: widget.onPlay,
        cards: const [NmMiniCard(color: 'W', type: 'wrev4', width: 40)],
      ),
      NmBoard(
        label: tr('Statistics', 'Statistik'),
        shadow: kNmGreen,
        onTap: widget.onStats,
        cards: const [NmMiniCard(color: 'G', type: 'discardall', width: 40)],
      ),
      NmBoard(
        label: tr('Options', 'Opsi'),
        shadow: kNmBlue,
        onTap: widget.onOptions,
        cards: const [NmMiniCard(color: 'B', type: 'reverse', width: 40)],
      ),
      NmBoard(
        label: tr('Help', 'Bantuan'),
        shadow: kNmYellow,
        onTap: widget.onHelp,
        cards: const [NmMiniCard(color: 'Y', type: 'skipall', width: 40)],
      ),
      NmBoard(
        label: tr('Credits', 'Kredit'),
        shadow: kNmGreen,
        onTap: widget.onCredits,
        cards: const [
          NmMiniCard(color: 'G', type: 'num', value: 7, width: 40),
        ],
      ),
      NmBoard(
        label: tr('Exit', 'Keluar'),
        shadow: kNmRed,
        onTap: widget.onExit,
        cards: const [NmMiniCard(color: 'R', type: 'skip', width: 40)],
      ),
    ];
    return NmScaffold(
      child: FadeTransition(
        opacity: _in,
        child: Column(
          children: [
            const Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: UnoLogo(width: 210),
                ),
              ),
            ),
            SizedBox(
              width: 420,
              height: 112,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  colors: [
                    Color(0x00FFFFFF),
                    Color(0xFFFFFFFF),
                    Color(0xFFFFFFFF),
                    Color(0x00FFFFFF),
                  ],
                  stops: [0, 0.24, 0.76, 1],
                ).createShader(rect),
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => _last = i,
                  children: [
                    for (var i = 0; i < boards.length; i++) _item(i, boards[i]),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                tr('Unofficial fan project. UNO is a Mattel trademark.',
                    'Fan project tidak resmi. UNO adalah merek dagang Mattel.'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: Colors.white70),
              ),
            ),
          ],
        ),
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

  Widget _small(Widget board) => SizedBox(
        width: 210,
        child: FittedBox(child: SizedBox(width: 280, child: board)),
      );

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      onBack: onBack,
      floatingBack: true,
      child: Column(
        children: [
          const Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: UnoLogo(width: 210),
              ),
            ),
          ),
          SizedBox(
            height: 112,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _small(NmBoard(
                  label: 'Single Player',
                  subtitle: tr('1 to 6 bots', '1 sampai 6 bot'),
                  primary: true,
                  onTap: onSingle,
                  cards: const [
                    NmMiniCard(color: 'Y', type: 'draw2', width: 40),
                  ],
                )),
                const SizedBox(width: 26),
                _small(NmBoard(
                  label: 'Multiplayer',
                  subtitle: tr('Online room', 'Room online'),
                  shadow: kNmBlue,
                  onTap: onMulti,
                  cards: const [
                    NmMiniCard(color: 'W', type: 'wdraw10', width: 40),
                  ],
                )),
              ],
            ),
          ),
          const SizedBox(height: 26),
        ],
      ),
    );
  }
}
