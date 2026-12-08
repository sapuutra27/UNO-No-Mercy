import 'dart:math';

const List<String> _boyNames = [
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
];

const List<String> _girlNames = [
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
];

List<String> pickBotNames(Random rng, int count) {
  final pool = [..._boyNames, ..._girlNames]..shuffle(rng);
  return pool.take(count.clamp(0, pool.length)).toList();
}

const int _portraitCount = 25;

String _portraitAsset(bool girl, int index) {
  final folder = girl ? 'girls' : 'boys';
  final prefix = girl ? 'girl' : 'boy';
  final n = (index + 1).toString().padLeft(2, '0');
  return 'assets/bots/$folder/${prefix}_$n.png';
}

Map<String, String> pickBotAvatars(Random rng, List<String> names) {
  final usedMen = <int>{};
  final usedWomen = <int>{};
  final out = <String, String>{};
  for (final name in names) {
    final girl = _girlNames.contains(name);
    final used = girl ? usedWomen : usedMen;
    if (used.length >= _portraitCount) continue;
    var n = rng.nextInt(_portraitCount);
    while (used.contains(n)) {
      n = (n + 1) % _portraitCount;
    }
    used.add(n);
    out[name] = _portraitAsset(girl, n);
  }
  return out;
}

bool isGirlName(String name) => _girlNames.contains(name);
