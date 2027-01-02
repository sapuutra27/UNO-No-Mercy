import 'package:flutter/material.dart';

import '../net.dart';
import '../widgets/nm_ui.dart';
import '../lang.dart';

class HomeScreen extends StatefulWidget {
  final GameClient client;
  final VoidCallback onBack;
  final Future<String?> Function(String name) onHost;

  const HomeScreen({
    super.key,
    required this.client,
    required this.onBack,
    required this.onHost,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _name =
      TextEditingController(text: widget.client.name);
  late final TextEditingController _server =
      TextEditingController(text: widget.client.serverUrl);
  final TextEditingController _code = TextEditingController();
  String? _hint;
  bool _hosting = false;

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _host() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _hint = tr('Enter your name first.', 'Isi nama dulu.'));
      return;
    }
    setState(() {
      _hint = null;
      _hosting = true;
    });
    final err = await widget.onHost(name);
    if (!mounted) return;
    setState(() {
      _hosting = false;
      _hint = err;
    });
  }

  Future<void> _go(bool create) async {
    final c = widget.client;
    final name = _name.text.trim();
    final server = _server.text.trim();
    if (name.isEmpty) {
      setState(() => _hint = tr('Enter your name first.', 'Isi nama dulu.'));
      return;
    }
    if (server.isEmpty) {
      setState(() => _hint = tr('Enter the server address first.', 'Isi alamat server dulu.'));
      return;
    }
    if (!create && _code.text.trim().length < 4) {
      setState(() => _hint = tr('Enter the room code.', 'Masukkan kode room.'));
      return;
    }
    setState(() => _hint = null);
    await c.saveSettings(name, server);
    if (create) {
      await c.create();
    } else {
      await c.join(_code.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    final err = _hint ?? (c.error == null ? null : errorText(c.error!));
    final busy = c.connecting || _hosting;
    return NmScaffold(
      title: 'Multiplayer',
      onBack: widget.onBack,
      dim: true,
      child: NmScroll(
        maxWidth: 420,
        children: [
          const Center(child: UnoLogo(width: 170)),
          const SizedBox(height: 6),
          const Text(
            'TEST ROOM',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 4,
              fontWeight: FontWeight.w800,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 18),
          NmPanel(
            shadow: kNmYellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  maxLength: 16,
                  decoration: InputDecoration(
                    labelText: tr('Your name', 'Namamu'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                NmBoard(
                  label: tr('Host Game', 'Jadi Host'),
                  subtitle: 'WiFi / Hotspot',
                  primary: true,
                  center: true,
                  onTap: busy ? null : _host,
                ),
                const SizedBox(height: 4),
                Text(
                  tr('This phone becomes the server. Friends on the same WiFi or hotspot join with the address shown in the lobby.', 'HP ini jadi server. Teman satu WiFi atau hotspot gabung lewat alamat yang tampil di lobi.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const NmBreak(),
          NmPanel(
            shadow: kNmBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NmSection(tr('Or join / create on a server', 'Atau gabung / buat di server')),
                TextField(
                  controller: _server,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: tr('Server address (host IP or wss://...)', 'Alamat server (IP host atau wss://...)'),
                    helperText: tr('Example: 192.168.43.1:8080', 'Contoh: 192.168.43.1:8080'),
                  ),
                ),
                const SizedBox(height: 16),
                NmBoard(
                  label: tr('Create Room', 'Buat Room'),
                  center: true,
                  shadow: kNmGreen,
                  onTap: busy ? null : () => _go(true),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _code,
                  maxLength: 5,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, letterSpacing: 6),
                  decoration: InputDecoration(
                    labelText: tr('Room code', 'Kode room'),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                NmBoard(
                  label: tr('Join', 'Gabung'),
                  center: true,
                  shadow: kNmRed,
                  onTap: busy ? null : () => _go(false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (c.connecting)
            Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 10),
                Text(
                  tr('Connecting... free servers may take 30-60 seconds to wake up.', 'Menghubungkan... server gratis bisa butuh 30-60 detik untuk bangun.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          if (err != null)
            Text(
              err,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
          const SizedBox(height: 24),
          Text(
            tr('Unofficial fan project. UNO is a Mattel trademark.\nApp Developer: TwentySeven', 'Fan project tidak resmi. UNO adalah merek dagang Mattel.\nApp Developer: TwentySeven'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.white38),
          ),
        ],
      ),
    );
  }
}

class ReconnectScreen extends StatelessWidget {
  final GameClient client;

  const ReconnectScreen({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    return NmScaffold(
      dim: true,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(tr('Reconnecting to the room...', 'Menyambung ulang ke room...')),
            const SizedBox(height: 20),
            SizedBox(
              width: 180,
              child: NmBoard(
                label: tr('Cancel', 'Batal'),
                center: true,
                onTap: client.cancelSession,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
