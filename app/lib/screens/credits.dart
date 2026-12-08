import 'package:flutter/material.dart';

import '../widgets/nm_ui.dart';
import '../lang.dart';

class CreditsScreen extends StatelessWidget {
  final VoidCallback onBack;

  const CreditsScreen({super.key, required this.onBack});

  Widget _row(BuildContext context, String role, String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Text(
            role.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 3,
              fontWeight: FontWeight.w800,
              color: nmAccent(context).color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      title: tr('Credits', 'Kredit'),
      onBack: onBack,
      dim: true,
      child: NmScroll(
        maxWidth: 420,
        children: [
          const Center(child: UnoLogo(width: 200)),
          const SizedBox(height: 24),
          NmPanel(
            shadow: kNmYellow,
            child: Column(
              children: [
                _row(context, tr('Original game', 'Original game'),
                    tr('Mattel\nUNO and UNO Show \'em No Mercy', 'Mattel\nUNO dan UNO Show \'em No Mercy')),
                _row(context, 'App Developer', 'TwentySeven'),
                _row(context, 'Dibuat dengan', tr('Made with', 'Flutter, Node.js, ws')),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr('Unofficial fan project for private use with friends. Not affiliated with, endorsed or sponsored by Mattel. UNO and UNO Show \'em No Mercy are trademarks of Mattel, Inc. All rights to the original game, names and card designs belong to their owners.', 'Fan project tidak resmi untuk penggunaan pribadi bersama teman. Tidak berafiliasi dengan, didukung, atau disponsori oleh Mattel. UNO dan UNO Show \'em No Mercy adalah merek dagang Mattel, Inc. Seluruh hak atas game, nama, dan desain kartu asli milik pemiliknya masing-masing.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.white60),
          ),
        ],
      ),
    );
  }
}
