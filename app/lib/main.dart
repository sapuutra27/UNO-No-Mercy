import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'local_game.dart';
import 'net.dart';
import 'settings.dart';
import 'screens/credits.dart';
import 'screens/home.dart';
import 'screens/lobby.dart';
import 'screens/menu.dart';
import 'screens/options.dart';
import 'screens/single_setup.dart';
import 'screens/table.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UnoApp());
}

class UnoApp extends StatefulWidget {
  const UnoApp({super.key});

  @override
  State<UnoApp> createState() => _UnoAppState();
}

class _UnoAppState extends State<UnoApp> {
  final GameClient client = GameClient();
  final AppSettings settings = AppSettings();

  @override
  void initState() {
    super.initState();
    settings.load();
    client.load();
  }

  @override
  void dispose() {
    client.dispose();
    settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'UNO No Mercy',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.accentColor,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF101114),
          ),
          home: RootScreen(client: client, settings: settings),
        );
      },
    );
  }
}

enum AppPage { menu, play, single, multi, options, credits }

class RootScreen extends StatefulWidget {
  final GameClient client;
  final AppSettings settings;

  const RootScreen({super.key, required this.client, required this.settings});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  final List<AppPage> _stack = [AppPage.menu];
  LocalGame? _local;

  GameClient get _c => widget.client;

  void _go(AppPage p) => setState(() => _stack.add(p));

  void _pop() {
    if (_stack.length > 1) setState(() => _stack.removeLast());
  }

  void _startLocal(String name, int bots) {
    _c.saveSettings(name, _c.serverUrl);
    final game = LocalGame(
      settings: widget.settings,
      playerName: name,
      bots: bots,
      onExit: _closeLocal,
    );
    game.start();
    setState(() => _local = game);
  }

  void _closeLocal() {
    final g = _local;
    if (g == null) return;
    setState(() {
      _local = null;
      _stack
        ..clear()
        ..add(AppPage.menu)
        ..add(AppPage.play);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => g.dispose());
  }

  Future<bool> _confirm(String title, String body, String yes) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _exitApp() async {
    if (await _confirm('Keluar', 'Keluar dari aplikasi?', 'Keluar')) {
      SystemNavigator.pop();
    }
  }

  Future<void> _onBack() async {
    if (_local != null) {
      if (await _confirm('Keluar game', 'Game ini akan dihentikan.', 'Keluar')) {
        await _local?.leave();
      }
      return;
    }
    if (_c.room != null) {
      if (await _confirm('Keluar room', 'Kamu akan keluar dari room ini.', 'Keluar')) {
        await _c.leave();
      }
      return;
    }
    if (_c.reconnecting) {
      await _c.cancelSession();
      return;
    }
    _pop();
  }

  bool get _canExitApp =>
      _stack.length <= 1 &&
      _local == null &&
      _c.room == null &&
      !_c.reconnecting;

  Widget _page() {
    switch (_stack.last) {
      case AppPage.menu:
        return MenuScreen(
          onPlay: () => _go(AppPage.play),
          onOptions: () => _go(AppPage.options),
          onCredits: () => _go(AppPage.credits),
          onExit: _exitApp,
        );
      case AppPage.play:
        return PlayModeScreen(
          onSingle: () => _go(AppPage.single),
          onMulti: () => _go(AppPage.multi),
          onBack: _pop,
        );
      case AppPage.single:
        return SingleSetupScreen(
          initialName: _c.name,
          onStart: _startLocal,
          onBack: _pop,
        );
      case AppPage.multi:
        return HomeScreen(client: _c, onBack: _pop);
      case AppPage.options:
        return OptionsScreen(settings: widget.settings, onBack: _pop);
      case AppPage.credits:
        return CreditsScreen(onBack: _pop);
    }
  }

  Widget _screen() {
    final local = _local;
    if (local != null) {
      return TableScreen(client: local, settings: widget.settings);
    }
    if (!_c.ready || !widget.settings.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final room = _c.room;
    if (room == null) {
      if (_c.reconnecting) return ReconnectScreen(client: _c);
      return _page();
    }
    if (room.started && _c.state != null && !_c.showLobby) {
      return TableScreen(client: _c, settings: widget.settings);
    }
    return LobbyScreen(client: _c);
  }

  @override
  Widget build(BuildContext context) {
    final local = _local;
    return ListenableBuilder(
      listenable: Listenable.merge([
        _c,
        widget.settings,
        if (local != null) local,
      ]),
      builder: (context, _) {
        return PopScope(
          canPop: _canExitApp,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onBack();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              _screen(),
              if (_c.reconnecting && _c.room != null)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Material(
                    color: Colors.orange.shade800,
                    child: SafeArea(
                      bottom: false,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Text(
                          'Koneksi terputus, menyambung ulang...',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
