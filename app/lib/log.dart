import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class AppLog {
  AppLog._();

  static const String _pkg = 'com.twentyseven.unomercy';
  static const String _fileName = 'unomercy.log';
  static const int _maxBytes = 512 * 1024;

  static File? _file;
  static IOSink? _sink;
  static bool _ready = false;
  static final List<String> _early = [];

  static String? get path => _file?.path;

  static Future<void> init() async {
    if (_ready) return;
    Directory? dir;
    try {
      final ext = await getExternalStorageDirectory();
      if (ext != null) {
        final parent = ext.parent;
        dir = Directory('${parent.path}/logs');
        await dir.create(recursive: true);
      }
    } catch (_) {
      dir = null;
    }
    if (dir == null) {
      try {
        final doc = await getApplicationDocumentsDirectory();
        dir = Directory('${doc.path}/$_pkg/logs');
        await dir.create(recursive: true);
      } catch (_) {
        dir = null;
      }
    }
    if (dir == null) {
      _ready = true;
      _early.clear();
      return;
    }
    try {
      final f = File('${dir.path}/$_fileName');
      if (await f.exists() && await f.length() > _maxBytes) {
        final old = File('${dir.path}/$_fileName.old');
        if (await old.exists()) await old.delete();
        await f.rename(old.path);
      }
      _file = File('${dir.path}/$_fileName');
      _sink = _file!.openWrite(mode: FileMode.append);
      _ready = true;
      _sink!.writeln('');
      _sink!.writeln('===== SESSION ${_stamp()} =====');
      for (final l in _early) {
        _sink!.writeln(l);
      }
      _early.clear();
    } catch (_) {
      _sink = null;
      _file = null;
      _ready = true;
      _early.clear();
    }
  }

  static String _stamp() => DateTime.now().toIso8601String();

  static void _write(String level, String tag, String msg) {
    final line = '${_stamp()} [$level] [$tag] $msg';
    if (kDebugMode) debugPrint(line);
    if (!_ready) {
      if (_early.length < 200) _early.add(line);
      return;
    }
    final s = _sink;
    if (s == null) return;
    try {
      s.writeln(line);
    } catch (_) {}
  }

  static void i(String tag, String msg) => _write('INFO', tag, msg);
  static void w(String tag, String msg) => _write('WARN', tag, msg);

  static void e(String tag, String msg, [Object? err, StackTrace? st]) {
    final b = StringBuffer(msg);
    if (err != null) b.write(' | $err');
    if (st != null) b.write('\n$st');
    _write('ERROR', tag, b.toString());
  }

  static Future<void> flush() async {
    try {
      await _sink?.flush();
    } catch (_) {}
  }
}
