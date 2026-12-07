import 'package:flutter/material.dart';

class SingleSetupScreen extends StatefulWidget {
  final String initialName;
  final void Function(String name, int bots) onStart;
  final VoidCallback onBack;

  const SingleSetupScreen({
    super.key,
    required this.initialName,
    required this.onStart,
    required this.onBack,
  });

  @override
  State<SingleSetupScreen> createState() => _SingleSetupScreenState();
}

class _SingleSetupScreenState extends State<SingleSetupScreen> {
  static const int maxBots = 5;

  late final TextEditingController _name =
      TextEditingController(text: widget.initialName);
  int _bots = 3;
  String? _hint;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _chipLabel(int n) => n == 1 ? '1 vs 1' : 'vs $n';

  void _start() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _hint = 'Isi nama dulu.');
      return;
    }
    widget.onStart(name, _bots);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: BackButton(onPressed: widget.onBack),
        title: const Text('Single Player'),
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
                  TextField(
                    controller: _name,
                    maxLength: 16,
                    decoration: const InputDecoration(
                      labelText: 'Namamu',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Jumlah lawan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var n = 1; n <= maxBots; n++)
                        ChoiceChip(
                          label: Text(_chipLabel(n)),
                          selected: _bots == n,
                          onSelected: (_) => setState(() => _bots = n),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Kamu + $_bots bot = ${_bots + 1} pemain',
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _start,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Mulai Game'),
                    ),
                  ),
                  if (_hint != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _hint!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
