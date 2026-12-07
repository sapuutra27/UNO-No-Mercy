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
