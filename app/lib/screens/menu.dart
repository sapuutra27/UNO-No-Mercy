import 'package:flutter/material.dart';

import '../audio.dart';

class UnoLogo extends StatelessWidget {
  const UnoLogo({super.key});

  Widget _dot(Color color) {
    return Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _dot(const Color(0xFFE53935)),
            _dot(const Color(0xFFFDD835)),
            _dot(const Color(0xFF43A047)),
            _dot(const Color(0xFF1E88E5)),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'UNO',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
          ),
        ),
        const Text(
          'NO MERCY',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 6,
            color: Color(0xFFE53935),
          ),
        ),
      ],
    );
  }
}

class MenuButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool primary;

  const MenuButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.primary = false,
  });

  Widget _label() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: const TextStyle(fontSize: 11, color: Colors.white60),
            ),
        ],
      ),
    );
  }

  void _tap() {
    Sfx.instance.play('click');
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    if (primary) {
      return FilledButton.icon(
        onPressed: _tap,
        icon: Icon(icon),
        label: _label(),
      );
    }
    return OutlinedButton.icon(
      onPressed: _tap,
      icon: Icon(icon),
      label: _label(),
    );
  }
}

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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const UnoLogo(),
                  const SizedBox(height: 40),
                  MenuButton(
                    icon: Icons.play_arrow_rounded,
                    label: 'Play Game',
                    primary: true,
                    onTap: onPlay,
                  ),
                  const SizedBox(height: 12),
                  MenuButton(
                    icon: Icons.tune,
                    label: 'Options',
                    onTap: onOptions,
                  ),
                  const SizedBox(height: 12),
                  MenuButton(
                    icon: Icons.info_outline,
                    label: 'Credits',
                    onTap: onCredits,
                  ),
                  const SizedBox(height: 12),
                  MenuButton(
                    icon: Icons.exit_to_app,
                    label: 'Exit',
                    onTap: onExit,
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Fan project tidak resmi. UNO adalah merek dagang Mattel.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Colors.white38),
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: BackButton(onPressed: onBack),
        title: const Text('Play Game'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const UnoLogo(),
                  const SizedBox(height: 40),
                  MenuButton(
                    icon: Icons.smart_toy_outlined,
                    label: 'Single Player',
                    subtitle: 'Lawan bot, 1 sampai 6 bot',
                    primary: true,
                    onTap: onSingle,
                  ),
                  const SizedBox(height: 12),
                  MenuButton(
                    icon: Icons.public,
                    label: 'Multiplayer',
                    subtitle: 'Room online (mode test)',
                    onTap: onMulti,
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
