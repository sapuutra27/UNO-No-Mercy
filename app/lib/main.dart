import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'bot.dart';
import 'host_server.dart';
import 'local_game.dart';
import 'log.dart';
import 'net.dart';
import 'settings.dart';
import 'screens/credits.dart';
import 'screens/help.dart';
import 'screens/home.dart';
import 'screens/lobby.dart';
import 'screens/menu.dart';
import 'screens/stats.dart';
import 'stats.dart';
import 'screens/options.dart';
import 'screens/single_setup.dart';
import 'screens/splash.dart';
import 'screens/table.dart';
import 'widgets/nm_ui.dart';
import 'lang.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await AppLog.init();
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    AppLog.i('app', 'UNO No Mercy start');
    FlutterError.onError = (details) {
      AppLog.e('flutter', details.exceptionAsString(), null, details.stack);
      FlutterError.presentError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLog.e('platform', 'error tak tertangani', error, stack);
      return true;
    };
    runApp(const UnoApp());
  }, (error, stack) {
    AppLog.e('zone', 'error tak tertangani', error, stack);
  });
}

class UnoApp extends StatefulWidget {
  const UnoApp({super.key});

  @override
  State<UnoApp> createState() => _UnoAppState();
}

class _UnoAppState extends State<UnoApp> with WidgetsBindingObserver {
  final GameClient client = GameClient();
  final AppSettings settings = AppSettings();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    settings.addListener(_syncAudio);
    settings.load();
    GameStats.instance.load();
    client.load();
    Sfx.instance.init().then((_) => _syncAudio()).catchError((Object e, StackTrace st) {
      AppLog.e('audio', 'init gagal', e, st);
    });
  }

  void _syncAudio() {
    Sfx.instance.configure(
      sfx: settings.sfxOn,
      music: settings.musicOn,
      sfxVolume: settings.sfxVol,
      musicVolume: settings.musicVol,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AppLog.i('app', 'lifecycle: ${state.name}');
    if (state == AppLifecycleState.resumed) {
      Sfx.instance.resume();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      Sfx.instance.pause();
      AppLog.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    settings.removeListener(_syncAudio);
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
            fontFamily: 'Nove',
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.accentColor,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF101114),
            extensions: <ThemeExtension<dynamic>>[
              NmAccent(settings.accentColor),
            ],
          ),
          home: RootScreen(client: client, settings: settings),
        );
      },
    );
  }
}

enum AppPage { menu, play, single, multi, stats, options, help, credits }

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
  HostServer? _host;
  bool _hostSawRoom = false;
  bool _splash = true;
  String? _prevServer;
  List<String>? _hostAddrs;

  GameClient get _c => widget.client;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onClient);
  }

  @override
  void dispose() {
    _c.removeListener(_onClient);
    _host?.stop();
    super.dispose();
  }

  void _onClient() {
    if (_host == null) return;
    if (_c.room != null) {
      _hostSawRoom = true;
      return;
    }
    if (_hostSawRoom && !_c.reconnecting) _stopHost();
  }

  Future<String?> _startHost(String name) async {
    final h = HostServer();
    final port = await h.start();
    if (port == null) {
      AppLog.e('host', 'start host gagal');
      return tr('Cannot start a server on this phone (ports 8080-8089 are in use).', 'Tidak bisa memulai server di HP ini (port 8080-8089 terpakai).');
    }
    _host = h;
    _hostSawRoom = false;
    _prevServer = _c.serverUrl;
    await _c.saveSettings(name, _c.serverUrl);
    _c.serverUrl = 'ws://127.0.0.1:$port';
    final addrs = await h.addresses();
    if (mounted) setState(() => _hostAddrs = addrs);
    final ok = await _c.create();
    if (!ok) {
      await _stopHost();
      return errorText('connect_failed');
    }
    return null;
  }

  Future<void> _stopHost() async {
    final h = _host;
    if (h == null) return;
    _host = null;
    _hostSawRoom = false;
    final prev = _prevServer;
    if (prev != null) _c.serverUrl = prev;
    _prevServer = null;
    if (mounted) setState(() => _hostAddrs = null);
    await h.stop();
  }

  void _go(AppPage p) {
    AppLog.i('nav', 'buka ${p.name}');
    setState(() => _stack.add(p));
  }

  void _pop() {
    if (_stack.length > 1) setState(() => _stack.removeLast());
  }

  void _startLocal(String name, int bots, BotLevel level) {
    _c.saveSettings(name, _c.serverUrl);
    final game = LocalGame(
      settings: widget.settings,
      playerName: name,
      bots: bots,
      level: level,
      onExit: _closeLocal,
    );
    AppLog.i('game', 'mulai single player, bot=$bots, level=${level.name}');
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
            child: Text(tr('Cancel', 'Batal')),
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
    if (await _confirm(tr('Exit', 'Keluar'), tr('Exit the app?', 'Keluar dari aplikasi?'), tr('Exit', 'Keluar'))) {
      SystemNavigator.pop();
    }
  }

  Future<void> _onBack() async {
    if (_local != null) {
      if (await _confirm(tr('Quit game', 'Keluar game'), tr('This game will be stopped.', 'Game ini akan dihentikan.'), tr('Quit', 'Keluar'))) {
        await _local?.leave();
      }
      return;
    }
    if (_c.room != null) {
      final body = _host != null
          ? tr('The server on this phone will stop and everyone will disconnect.', 'Server di HP ini akan berhenti dan semua pemain terputus.')
          : tr('You will leave this room.', 'Kamu akan keluar dari room ini.');
      if (await _confirm(tr('Leave room', 'Keluar room'), body, tr('Leave', 'Keluar'))) {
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
          onStats: () => _go(AppPage.stats),
          onOptions: () => _go(AppPage.options),
          onHelp: () => _go(AppPage.help),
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
          settings: widget.settings,
          onStart: _startLocal,
          onBack: _pop,
        );
      case AppPage.multi:
        return HomeScreen(client: _c, onBack: _pop, onHost: _startHost);
      case AppPage.stats:
        return StatsScreen(onBack: _pop);
      case AppPage.options:
        return OptionsScreen(settings: widget.settings, onBack: _pop);
      case AppPage.help:
        return HelpScreen(onBack: _pop);
      case AppPage.credits:
        return CreditsScreen(onBack: _pop);
    }
  }

  Widget _screen() {
    final local = _local;
    if (local != null) {
      return KeyedSubtree(
        key: const ValueKey<String>('table'),
        child: TableScreen(client: local, settings: widget.settings),
      );
    }
    if (!_c.ready || !widget.settings.ready) {
      return const Scaffold(
        key: ValueKey<String>('loading'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final room = _c.room;
    if (room == null) {
      if (_c.reconnecting) {
        return KeyedSubtree(
          key: const ValueKey<String>('reconnect'),
          child: ReconnectScreen(client: _c),
        );
      }
      return KeyedSubtree(
        key: ValueKey<String>('page_${_stack.last.name}'),
        child: _page(),
      );
    }
    if (room.started && _c.state != null && !_c.showLobby) {
      return KeyedSubtree(
        key: const ValueKey<String>('table'),
        child: TableScreen(client: _c, settings: widget.settings),
      );
    }
    return KeyedSubtree(
      key: const ValueKey<String>('lobby'),
      child: LobbyScreen(client: _c, hostAddresses: _hostAddrs),
    );
  }

  static Widget _fadeLayout(Widget? current, List<Widget> previous) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[...previous, if (current != null) current],
    );
  }

  Widget _fadeSwitch(Widget child, {int ms = 320}) {
    return AnimatedSwitcher(
      duration: Duration(milliseconds: ms),
      reverseDuration: Duration(milliseconds: ms),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: _fadeLayout,
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 750),
      reverseDuration: const Duration(milliseconds: 750),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      layoutBuilder: _fadeLayout,
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
      child: _splash
          ? SplashScreen(
              key: const ValueKey<String>('splash'),
              onDone: () {
                if (mounted) setState(() => _splash = false);
              },
            )
          : KeyedSubtree(
              key: const ValueKey<String>('root'),
              child: _root(),
            ),
    );
  }

  Widget _root() {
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
              _fadeSwitch(_screen()),
              if (_c.reconnecting && _c.room != null)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Material(
                    color: Colors.orange.shade800,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.all(6),
                        child: Text(
                          tr('Connection lost, reconnecting...', 'Koneksi terputus, menyambung ulang...'),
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
