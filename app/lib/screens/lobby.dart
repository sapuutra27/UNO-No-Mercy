import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../net.dart';
import '../widgets/nm_ui.dart';

class LobbyScreen extends StatelessWidget {
  final GameClient client;
  final List<String>? hostAddresses;

  const LobbyScreen({super.key, required this.client, this.hostAddresses});

  @override
  Widget build(BuildContext context) {
    final c = client;
    final r = c.room!;
    final isHost = r.host == c.pid;
    final online = r.members.where((m) => m.online).length;
    final addrs = hostAddresses;
    return NmScaffold(
      dim: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 28, 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: NmLabel('Kode Room')),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: r.code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kode disalin')),
                    );
                  },
                  child: NmPanel(
                    shadow: kNmYellow,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
                const SizedBox(height: 4),
                const Text(
                  'Ketuk kode untuk menyalin, lalu bagikan ke temanmu',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                if (addrs != null) ...[
                  const SizedBox(height: 14),
                  NmPanel(
                    shadow: kNmBlue,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ALAMAT SERVER UNTUK TEMAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                            color: nmAccent(context).color,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (addrs.isEmpty)
                          const Text(
                            'Tidak ada WiFi/hotspot terdeteksi. Sambungkan WiFi atau nyalakan hotspot.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orangeAccent,
                            ),
                          )
                        else
                          for (final a in addrs)
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: a));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Alamat disalin'),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  a,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ketuk untuk menyalin. Teman isi alamat ini dan kode room di Multiplayer.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                NmSection('Pemain (${r.members.length}/6)'),
                Expanded(
                  child: NmPanel(
                    shadow: kNmGreen,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ListView(
                      children: r.members.map((m) {
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.circle,
                            size: 12,
                            color: m.online ? Colors.greenAccent : Colors.grey,
                          ),
                          title: Text(
                            m.pid == c.pid ? '${m.name} (kamu)' : m.name,
                          ),
                          trailing: m.pid == r.host
                              ? const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 20,
                                )
                              : null,
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (isHost)
                  NmBoard(
                    label: online >= 2 ? 'Mulai Game' : 'Menunggu pemain (min. 2)',
                    primary: true,
                    center: true,
                    onTap: online >= 2 ? c.start : null,
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Menunggu host memulai game...',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                const SizedBox(height: 6),
                NmBoard(
                  label: 'Keluar room',
                  center: true,
                  shadow: kNmRed,
                  onTap: c.leave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
