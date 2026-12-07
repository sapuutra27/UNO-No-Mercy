import 'package:flutter/material.dart';

import 'net.dart';
import 'screens/home.dart';
import 'screens/lobby.dart';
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

  @override
  void initState() {
    super.initState();
    client.load();
  }

  @override
  void dispose() {
    client.dispose();
    super.dispose();
  }

  Widget _screen() {
    if (!client.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final room = client.room;
    if (room == null) {
      if (client.reconnecting) return ReconnectScreen(client: client);
      return HomeScreen(client: client);
    }
    if (room.started && client.state != null && !client.showLobby) {
      return TableScreen(client: client);
    }
    return LobbyScreen(client: client);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNO No Mercy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE53935),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101114),
      ),
      home: ListenableBuilder(
        listenable: client,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              _screen(),
              if (client.reconnecting && client.room != null)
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
          );
        },
      ),
    );
  }
}
