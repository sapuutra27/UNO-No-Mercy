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
  static const int _totalMs = 3100;
  static const int _logoStartMs = 250;
  static const int _logoEndMs = 1250;
  static const int _btnFirstMs = 1150;
  static const int _btnStepMs = 230;
  static const int _btnDurMs = 780;
  static const int _footStartMs = 2400;

  late final AnimationController _c;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final List<Animation<double>> _btn;
  late final Animation<double> _foot;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 3.4, end: 0.9)
            .chain(CurveTween(curve: Curves.easeInQuad)),
        weight: 62,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.9, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.06, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 18,
      ),
    ]).animate(CurvedAnimation(
      parent: _c,
      curve: Interval(_logoStartMs / _totalMs, _logoEndMs / _totalMs),
    ));
    _logoOpacity = CurvedAnimation(
      parent: _c,
      curve: Interval(
        _logoStartMs / _totalMs,
        (_logoStartMs + 380) / _totalMs,
        curve: Curves.easeOut,
      ),
    );
    _btn = [
      for (var i = 0; i < 6; i++)
        CurvedAnimation(
          parent: _c,
          curve: Interval(
            (_btnFirstMs + i * _btnStepMs) / _totalMs,
            (_btnFirstMs + i * _btnStepMs + _btnDurMs) / _totalMs,
            curve: Curves.easeOutBack,
          ),
        ),
    ];
    _foot = CurvedAnimation(
      parent: _c,
      curve: Interval(_footStartMs / _totalMs, 1.0, curve: Curves.easeOut),
    );
    if (MenuScreen._introPlayed) {
      _c.value = 1;
    } else {
      MenuScreen._introPlayed = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _rise(int i, double travel, Widget child) {
    final anim = _btn[i];
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, child) {
        final t = anim.value;
        return IgnorePointer(
          ignoring: t < 0.9,
          child: Opacity(
            opacity: t.clamp(0.0, 1.0).toDouble(),
            child: Transform.translate(
              offset: Offset(0, (1 - t) * travel),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final travel = MediaQuery.of(context).size.height;
    return NmScaffold(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 780,
                    height: 300,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 230,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                            _rise(
                              0,
                              travel,
                              NmBoard(
                                label: tr('Play Game', 'Main'),
                                primary: true,
                                onTap: widget.onPlay,
                                cards: const [
                                  NmMiniCard(
                                    color: 'W',
                                    type: 'wrev4',
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _rise(
                              1,
                              travel,
                              NmBoard(
                                label: tr('Statistics', 'Statistik'),
                                shadow: kNmGreen,
                                onTap: widget.onStats,
                                cards: const [
                                  NmMiniCard(
                                    color: 'G',
                                    type: 'discardall',
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _rise(
                              2,
                              travel,
                              NmBoard(
                                label: tr('Options', 'Opsi'),
                                shadow: kNmBlue,
                                onTap: widget.onOptions,
                                cards: const [
                                  NmMiniCard(
                                    color: 'B',
                                    type: 'reverse',
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: AnimatedBuilder(
                              animation: _c,
                              child: const UnoLogo(width: 280),
                              builder: (context, child) => Opacity(
                                opacity: _logoOpacity.value
                                    .clamp(0.0, 1.0)
                                    .toDouble(),
                                child: Transform.scale(
                                    scale: _logoScale.value, child: child),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 230,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                            _rise(
                              3,
                              travel,
                              NmBoard(
                                label: tr('Help', 'Bantuan'),
                                shadow: kNmYellow,
                                onTap: widget.onHelp,
                                cards: const [
                                  NmMiniCard(
                                    color: 'Y',
                                    type: 'skipall',
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _rise(
                              4,
                              travel,
                              NmBoard(
                                label: tr('Credits', 'Kredit'),
                                shadow: kNmGreen,
                                onTap: widget.onCredits,
                                cards: const [
                                  NmMiniCard(
                                    color: 'G',
                                    type: 'num',
                                    value: 7,
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _rise(
                              5,
                              travel,
                              NmBoard(
                                label: tr('Exit', 'Keluar'),
                                shadow: kNmRed,
                                onTap: widget.onExit,
                                cards: const [
                                  NmMiniCard(
                                    color: 'R',
                                    type: 'skip',
                                    width: 40,
                                  ),
                                ],
                              ),
                            ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            FadeTransition(
              opacity: _foot,
              child: Text(
                tr('Unofficial fan project. UNO is a Mattel trademark.', 'Fan project tidak resmi. UNO adalah merek dagang Mattel.'),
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

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      onBack: onBack,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 640,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Center(child: UnoLogo(width: 250)),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                        Expanded(
                          child: NmBoard(
                            label: 'Single Player',
                            subtitle: tr('Play against 1 to 6 bots', 'Lawan bot, 1 sampai 6 bot'),
                            primary: true,
                            big: true,
                            onTap: onSingle,
                            cards: const [
                              NmMiniCard(
                                color: 'Y',
                                type: 'draw2',
                                width: 46,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: NmBoard(
                            label: 'Multiplayer',
                            subtitle: tr('Online room (test mode)', 'Room online (mode test)'),
                            shadow: kNmBlue,
                            big: true,
                            onTap: onMulti,
                            cards: const [
                              NmMiniCard(
                                color: 'W',
                                type: 'wdraw10',
                                width: 46,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
