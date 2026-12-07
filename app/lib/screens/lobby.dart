import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../net.dart';

class LobbyScreen extends StatelessWidget {
  final GameClient client;

  const LobbyScreen({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    final c = client;
    final r = c.room!;
    final isHost = r.host == c.pid;
    final online = r.members.where((m) => m.online).length;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Text(
                'KODE ROOM',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 4,
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: r.code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kode disalin')),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D1F26),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE53935), width: 2),
                  ),
                  child: Text(
                    r.code,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ketuk kode untuk menyalin, lalu bagikan ke temanmu',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
              const SizedBox(height: 20),
              Text(
                'Pemain (${r.members.length}/6)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: r.members.map((m) {
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.circle,
                        size: 12,
                        color: m.online ? Colors.greenAccent : Colors.grey,
                      ),
                      title: Text(m.pid == c.pid ? '${m.name} (kamu)' : m.name),
                      trailing: m.pid == r.host
                          ? const Icon(Icons.star, color: Colors.amber, size: 20)
                          : null,
                    );
                  }).toList(),
                ),
              ),
              if (isHost)
                FilledButton(
                  onPressed: online >= 2 ? c.start : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      online >= 2 ? 'Mulai Game' : 'Menunggu pemain (min. 2)',
                    ),
                  ),
                )
              else
                const Text(
                  'Menunggu host memulai game...',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              const SizedBox(height: 8),
              TextButton(onPressed: c.leave, child: const Text('Keluar room')),
            ],
          ),
        ),
      ),
    );
  }
}
