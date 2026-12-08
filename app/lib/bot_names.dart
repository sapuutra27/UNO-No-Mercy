import 'dart:math';

import 'lang.dart';

const int _portraitCount = 25;

const List<String> _boyNamesEn = [
  'Edward',
  'Arthur',
  'Henry',
  'Theodore',
  'Frederick',
  'Sebastian',
  'Benedict',
  'Alexander',
  'Charles',
  'George',
  'Oliver',
  'Winston',
  'Archibald',
  'Nathaniel',
  'Jasper',
  'Felix',
  'Sterling',
  'Harrison',
  'Maxwell',
  'Leopold',
  'Julian',
  'Atticus',
  'Percival',
  'Lucian',
  'Caspian',
];

const List<String> _girlNamesEn = [
  'Audrey',
  'Alice',
  'Ruby',
  'Eleanor',
  'Beatrice',
  'Charlotte',
  'Josephine',
  'Penelope',
  'Cecilia',
  'Florence',
  'Rosalind',
  'Eloise',
  'Arabella',
  'Seraphina',
  'Amelia',
  'Victoria',
  'Daphne',
  'Evelyn',
  'Caroline',
  'Genevieve',
  'Isolde',
  'Marguerite',
  'Clementine',
  'Philippa',
  'Rosemary',
];

const List<String> _boyNamesId = [
  'Arkana',
  'Bagaskara',
  'Narendra',
  'Raditya',
  'Aditya',
  'Dirgantara',
  'Wiratama',
  'Danendra',
  'Baskara',
  'Janardana',
  'Kusuma',
  'Mahendra',
  'Naradipa',
  'Pradipta',
  'Rajendra',
  'Satya',
  'Tirta',
  'Wicaksana',
  'Yudhistira',
  'Abimanyu',
  'Cakra',
  'Dharma',
  'Erlangga',
  'Gahana',
  'Bimantara',
];

const List<String> _girlNamesId = [
  'Anindya',
  'Kirana',
  'Sekar',
  'Cempaka',
  'Laksmi',
  'Maheswari',
  'Nayanika',
  'Ayudia',
  'Dyah',
  'Gendis',
  'Hanindya',
  'Inara',
  'Jelita',
  'Kinanti',
  'Larasati',
  'Melati',
  'Nirmala',
  'Puspita',
  'Rengganis',
  'Sarasvati',
  'Tiara',
  'Utari',
  'Wulandari',
  'Zahira',
  'Ayunda',
];

class BotIdentity {
  final bool girl;
  final int index;

  const BotIdentity(this.girl, this.index);

  String get name {
    final i = index.clamp(0, _portraitCount - 1);
    if (appIndonesian) {
      return girl ? _girlNamesId[i] : _boyNamesId[i];
    }
    return girl ? _girlNamesEn[i] : _boyNamesEn[i];
  }

  String get avatar {
    final folder = girl ? 'girls' : 'boys';
    final prefix = girl ? 'girl' : 'boy';
    final n = (index + 1).toString().padLeft(2, '0');
    return 'assets/bots/$folder/${prefix}_$n.png';
  }
}

List<BotIdentity> pickBots(Random rng, int count) {
  final pool = <BotIdentity>[
    for (var i = 0; i < _portraitCount; i++) BotIdentity(false, i),
    for (var i = 0; i < _portraitCount; i++) BotIdentity(true, i),
  ]..shuffle(rng);
  return pool.take(count.clamp(0, pool.length)).toList();
}

bool isGirlName(String name) =>
    _girlNamesEn.contains(name) || _girlNamesId.contains(name);
