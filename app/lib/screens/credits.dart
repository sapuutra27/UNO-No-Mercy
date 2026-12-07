import 'package:flutter/material.dart';

import 'menu.dart';

class CreditsScreen extends StatelessWidget {
  final VoidCallback onBack;

  const CreditsScreen({super.key, required this.onBack});

  Widget _row(String role, String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Text(
            role.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 3,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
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
        title: const Text('Credits'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const UnoLogo(),
                  const SizedBox(height: 28),
                  _row('Original game',
                      'Mattel\nUNO dan UNO Show \'em No Mercy'),
                  _row('App Developer', 'TwentySeven'),
                  _row('Dibuat dengan', 'Flutter, Node.js, ws'),
                  const SizedBox(height: 24),
                  const Text(
                    'Fan project tidak resmi untuk penggunaan pribadi bersama teman. Tidak berafiliasi dengan, didukung, atau disponsori oleh Mattel. UNO dan UNO Show \'em No Mercy adalah merek dagang Mattel, Inc. Seluruh hak atas game, nama, dan desain kartu asli milik pemiliknya masing-masing.',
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
