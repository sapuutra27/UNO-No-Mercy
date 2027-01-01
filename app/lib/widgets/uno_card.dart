import 'package:flutter/material.dart';

import '../models.dart';
import '../lang.dart';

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
const int _cardCacheWidth = 384;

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

  static void _warmUp(BuildContext context) {
    if (_warmed) return;
    _warmed = true;
    for (final path in _allCardAssets()) {
      precacheImage(
        ResizeImage(AssetImage(path), width: _cardCacheWidth),
        context,
        onError: (_, __) {},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _warmUp(context);
    final body = _body();
    if (!dimmed) return body;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(Color(0x8C000000), BlendMode.srcATop),
      child: body,
    );
  }

  Widget _body() {
    final c = card;
    final path = faceDown || c == null
        ? '$_cardRoot/back_card.png'
        : cardAsset(c.color, c.type, c.value);
    final height = width * 1.5;
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.fill,
      cacheWidth: _cardCacheWidth,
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
