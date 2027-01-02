import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models.dart';
import '../lang.dart';
import '../log.dart';

Color colorOf(String c) {
  switch (c) {
    case 'R':
      return const Color(0xFFE53935);
    case 'Y':
      return const Color(0xFFFDD835);
    case 'G':
      return const Color(0xFF43A047);
    case 'B':
      return const Color(0xFF1E88E5);
    default:
      return const Color(0xFF212121);
  }
}

String colorName(String c) {
  switch (c) {
    case 'R':
      return tr('Red', 'Merah');
    case 'Y':
      return tr('Yellow', 'Kuning');
    case 'G':
      return tr('Green', 'Hijau');
    case 'B':
      return tr('Blue', 'Biru');
    default:
      return '-';
  }
}

const String _cardRoot = 'assets/cards';
const int _cardCacheMin = 240;
const int _cardCacheMax = 384;
const double cardAspect = 586 / 384;

const Map<String, String> _colorFolders = {
  'R': 'red',
  'Y': 'yellow',
  'G': 'green',
  'B': 'blue',
};

const Map<String, String> _colorFaces = {
  'draw2': '+2',
  'draw4': '+4',
  'skip': 'skip',
  'skipall': 'skip_everyone',
  'reverse': 'reversee',
  'discardall': 'discard_all',
};

const Map<String, String> _wildFaces = {
  'wrev4': '+4_reverse',
  'wdraw6': '+6',
  'wdraw10': '+10',
  'roulette': 'color',
};

String cardAsset(String color, String type, int value) {
  final folder = _colorFolders[color];
  if (folder == null) return '$_cardRoot/wild/wild_cards_${_wildFaces[type]}.png';
  var face = _colorFaces[type] ?? '$value';
  if (type == 'num' && value == 0) face = "0's_pass";
  if (type == 'num' && value == 7) face = "7's_swap";
  return '$_cardRoot/$folder/${folder}_$face.png';
}

List<String> _allCardAssets() => [
      '$_cardRoot/back_card.png',
      for (final c in _colorFolders.keys) ...[
        for (var v = 0; v <= 9; v++) cardAsset(c, 'num', v),
        for (final t in _colorFaces.keys) cardAsset(c, t, -1),
      ],
      for (final t in _wildFaces.keys) cardAsset('W', t, -1),
    ];

class UnoCardView extends StatelessWidget {
  static bool _warmed = false;

  final UnoCard? card;
  final double width;
  final bool faceDown;
  final bool showIndex;
  final bool dimmed;

  const UnoCardView({
    super.key,
    this.card,
    this.width = 64,
    this.faceDown = false,
    this.showIndex = false,
    this.dimmed = false,
  });

  static int _cacheWidth(BuildContext context) =>
      (MediaQuery.devicePixelRatioOf(context) * 128)
          .round()
          .clamp(_cardCacheMin, _cardCacheMax)
          .toInt();

  static void _warmUp(BuildContext context, int cacheWidth) {
    if (_warmed) return;
    _warmed = true;
    AppLog.i('card', 'cacheWidth=$cacheWidth dart=${Platform.version}');
    unawaited(_loadAll(createLocalImageConfiguration(context), cacheWidth));
  }

  static Future<void> _loadAll(ImageConfiguration config, int cacheWidth) async {
    var failed = 0;
    for (final path in _allCardAssets()) {
      final done = Completer<void>();
      final stream =
          ResizeImage(AssetImage(path), width: cacheWidth).resolve(config);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          info.dispose();
          stream.removeListener(listener);
          if (!done.isCompleted) done.complete();
        },
        onError: (e, _) {
          failed++;
          AppLog.e('card', 'gagal load $path', e);
          stream.removeListener(listener);
          if (!done.isCompleted) done.complete();
        },
      );
      stream.addListener(listener);
      await done.future;
    }
    AppLog.i('card', 'preload selesai, gagal=$failed');
  }

  @override
  Widget build(BuildContext context) {
    final cacheWidth = _cacheWidth(context);
    _warmUp(context, cacheWidth);
    return _body(cacheWidth);
  }

  Widget _body(int cacheWidth) {
    final c = card;
    final path = faceDown || c == null
        ? '$_cardRoot/back_card.png'
        : cardAsset(c.color, c.type, c.value);
    final height = width * cardAspect;
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.fill,
      cacheWidth: cacheWidth,
      color: dimmed ? const Color(0x8C000000) : null,
      colorBlendMode: dimmed ? BlendMode.srcATop : null,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colorOf(faceDown || c == null ? 'W' : c.color),
          borderRadius: BorderRadius.circular(width * 0.16),
        ),
      ),
    );
  }
}
