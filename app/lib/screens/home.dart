import 'package:flutter/material.dart';

import '../net.dart';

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
      setState(() => _hint = 'Isi nama dulu.');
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
      setState(() => _hint = 'Isi nama dulu.');
      return;
    }
    if (server.isEmpty) {
      setState(() => _hint = 'Isi alamat server dulu.');
      return;
    }
    if (!create && _code.text.trim().length < 4) {
      setState(() => _hint = 'Masukkan kode room.');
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
    final c = widget.client;
    final err = _hint ?? (c.error == null ? null : errorText(c.error!));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: BackButton(onPressed: widget.onBack),
        title: const Text('Multiplayer'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  const SizedBox(height: 8),
                  const Text(
                    'TEST ROOM',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 4,
                      color: Colors.white54,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _name,
                    maxLength: 16,
                    decoration: const InputDecoration(
                      labelText: 'Namamu',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: (c.connecting || _hosting) ? null : _host,
                    icon: const Icon(Icons.wifi_tethering),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Host Game (WiFi / Hotspot)'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'HP ini jadi server. Teman satu WiFi atau hotspot gabung lewat alamat yang tampil di lobi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'ATAU GABUNG / BUAT DI SERVER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 2,
                      color: Colors.white54,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _server,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Alamat server (IP host atau wss://...)',
                      helperText: 'Contoh: 192.168.43.1:8080',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: (c.connecting || _hosting) ? null : () => _go(true),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Buat Room'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _code,
                    maxLength: 5,
                    textCapitalization: TextCapitalization.characters,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, letterSpacing: 6),
                    decoration: const InputDecoration(
                      labelText: 'Kode room',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: (c.connecting || _hosting) ? null : () => _go(false),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Gabung'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (c.connecting)
                    const Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text(
                          'Menghubungkan... server gratis bisa butuh 30-60 detik untuk bangun.',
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
                  const Text(
                    'Fan project tidak resmi. UNO adalah merek dagang Mattel.\nApp Developer: TwentySeven',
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

class ReconnectScreen extends StatelessWidget {
  final GameClient client;

  const ReconnectScreen({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Menyambung ulang ke room...'),
              const SizedBox(height: 16),
              TextButton(
                onPressed: client.cancelSession,
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
