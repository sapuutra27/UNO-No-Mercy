import 'dart:math';

import 'package:flutter/material.dart';

import '../lang.dart';
import '../models.dart';
import '../widgets/nm_ui.dart';
import '../widgets/uno_card.dart';

const Color _band = Color(0xFF3A3B41);
const Color _bodyColor = Color(0xFFE6E6EA);
const double _bodySize = 13.5;

class HelpScreen extends StatelessWidget {
  final VoidCallback onBack;

  const HelpScreen({super.key, required this.onBack});

  static const TextStyle _body = TextStyle(
    fontSize: _bodySize,
    height: 1.38,
    color: _bodyColor,
  );

  static const TextStyle _bold = TextStyle(
    fontSize: _bodySize,
    height: 1.38,
    color: Colors.white,
    fontWeight: FontWeight.w900,
  );

  static Widget _rich(String text, {TextStyle base = _body, TextAlign? align}) {
    final parts = text.split('**');
    final spans = <TextSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(TextSpan(
        text: parts[i],
        style: i.isOdd ? base.merge(_bold) : base,
      ));
    }
    return Text.rich(TextSpan(children: spans), textAlign: align);
  }

  static Widget _head(String text) => _HeadMark(child: _band2(text));

  static Widget _band2(String text) {
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _band,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }

  static Widget _p(String text, {double top = 0}) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: _rich(text),
    );
  }

  static Widget _numbered(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 24, child: Text('${i + 1}.', style: _body)),
                Expanded(child: _rich(items[i])),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _box(Widget head, Widget body) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white54, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: const Color(0xFF26272C),
            padding: const EdgeInsets.all(10),
            child: head,
          ),
          Padding(padding: const EdgeInsets.all(10), child: body),
        ],
      ),
    );
  }

  static Widget _entry(UnoCard card, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 56, child: UnoCardView(card: card, width: 56)),
          const SizedBox(width: 12),
          Expanded(
            child: _rich('**$title** - $text'),
          ),
        ],
      ),
    );
  }

  static Widget _scoreRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(child: Text(label, style: _body)),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.white38, width: 1),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(value, style: _body),
        ],
      ),
    );
  }

  static Widget _symbol(Widget shape, String label) {
    return Column(
      children: [
        SizedBox(width: 46, height: 46, child: shape),
        const SizedBox(height: 6),
        Text(label, style: _body),
      ],
    );
  }

  Widget _title() {
    Widget tag(IconData icon, String text) {
      return Column(
        children: [
          Icon(icon, size: 24, color: Colors.white),
          const SizedBox(height: 2),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            tag(Icons.child_care, '7+'),
            const SizedBox(width: 18),
            tag(Icons.groups, '2-6'),
          ],
        ),
        const SizedBox(height: 4),
        const Center(child: UnoLogo(width: 220)),
        const SizedBox(height: 4),
        Text(
          tr('Card Game', 'Permainan Kartu'),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const nm = UnoCard(id: 1, color: 'R', type: 'num', value: 7);
    const zero = UnoCard(id: 2, color: 'Y', type: 'num', value: 0);
    const d2 = UnoCard(id: 3, color: 'Y', type: 'draw2', value: -1);
    const d4 = UnoCard(id: 4, color: 'R', type: 'draw4', value: -1);
    const skip = UnoCard(id: 5, color: 'G', type: 'skip', value: -1);
    const rev = UnoCard(id: 6, color: 'B', type: 'reverse', value: -1);
    const discard =
        UnoCard(id: 7, color: 'G', type: 'discardall', value: -1);
    const skipAll = UnoCard(id: 8, color: 'B', type: 'skipall', value: -1);
    const wrev4 = UnoCard(id: 9, color: 'W', type: 'wrev4', value: -1);
    const w6 = UnoCard(id: 10, color: 'W', type: 'wdraw6', value: -1);
    const w10 = UnoCard(id: 11, color: 'W', type: 'wdraw10', value: -1);
    const roulette = UnoCard(id: 12, color: 'W', type: 'roulette', value: -1);

    return NmScaffold(
      title: tr('Help', 'Bantuan'),
      onBack: onBack,
      dim: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 20, 14),
        child: NmPanel(
            shadow: kNmBlue,
            child: _Flow(
              children: [
                _title(),
                _head(tr('Contents', 'Isi')),
                _p(tr('168 Cards', '168 Kartu')),
                _head(tr('OBJECT', 'TUJUAN')),
                _p(tr(
                  'Be first to get rid of all the cards in your hand or knock out all other players from the game until you are the only one left.',
                  'Jadilah yang pertama menghabiskan semua kartu di tanganmu atau menggugurkan semua pemain lain dari permainan sampai hanya kamu yang tersisa.',
                )),
                _head(tr('UNO SHOW EM NO MERCY\u2122 IN A NUTSHELL', 'UNO SHOW EM NO MERCY\u2122 SECARA RINGKAS')),
                _p(tr(
                  'It plays just like classic UNO\u00AE by matching color, number or symbol, but 4 special rules and 6 super-tough Action Cards have been added to spice things up (more on those later). There are also 2 ways to win: the traditional way of getting rid of all the cards in your hand or knock all the other players out of the game (again, more on that in a minute). Like always, when you\u2019re down to your last card, you still gotta yell \u201CUNO!\u201D',
                  'Dimainkan seperti UNO\u00AE klasik, yaitu mencocokkan warna, angka, atau simbol, tetapi ditambah 4 aturan khusus dan 6 Kartu Aksi super berat agar permainan makin seru (dijelaskan nanti). Ada juga 2 cara menang: cara tradisional dengan menghabiskan semua kartu di tangan, atau menggugurkan semua pemain lain dari permainan (dijelaskan sebentar lagi). Seperti biasa, saat tinggal satu kartu terakhir, kamu tetap harus berseru \u201CUNO!\u201D',
                )),
                _head(tr('SETUP', 'PERSIAPAN')),
                _numbered([
                  tr('Choose a dealer and shuffle the cards. Tip: There are a lot of cards, so if you have trouble shuffling, try splitting the deck between multiple players.',
                      'Pilih bandar dan kocok kartunya. Tips: kartunya banyak sekali, jadi kalau sulit mengocok, bagi dek ke beberapa pemain.'),
                  tr('Deal 7 cards to each player.', 'Bagikan 7 kartu ke setiap pemain.'),
                  tr('Place the remaining cards **FACEDOWN** in the center of the table. This is the **DRAW PILE**.',
                      'Letakkan sisa kartu **TERTUTUP** di tengah meja. Ini adalah **TUMPUKAN TARIK**.'),
                  tr('Flip over the top card of the **DRAW PILE** and place it **FACEUP** to form the **DISCARD PILE**. If this card is an Action Card, ignore it and flip over the next card.',
                      'Balik kartu teratas **TUMPUKAN TARIK** dan letakkan **TERBUKA** sebagai **TUMPUKAN BUANG**. Jika kartu ini adalah Kartu Aksi, abaikan dan balik kartu berikutnya.'),
                  tr('The player to the left of the dealer goes first and play proceeds clockwise.',
                      'Pemain di sebelah kiri bandar jalan lebih dulu dan permainan berjalan searah jarum jam.'),
                ]),
                _head(tr('Let\u2019s Play UNO\u00AE!', 'Ayo Main UNO\u00AE!')),
                _p(tr('On your turn, try to get rid of all your cards by playing **ONE CARD** onto the Discard Pile.',
                    'Pada gilirannya, usahakan menghabiskan semua kartumu dengan memainkan **SATU KARTU** ke Tumpukan Buang.')),
                _box(
                  _rich(
                    tr('If you **HAVE** a matching card in your hand, you may **PLAY IT** on the Discard Pile.',
                        'Jika kamu **PUNYA** kartu yang cocok di tanganmu, kamu boleh **MEMAINKANNYA** di Tumpukan Buang.'),
                    align: TextAlign.center,
                  ),
                  _numbered([
                    tr('You can only play a card if it matches at least one attribute of the top card on the Discard Pile: its color, number, or symbol.',
                        'Kamu hanya bisa memainkan kartu jika cocok dengan setidaknya satu atribut kartu teratas di Tumpukan Buang: warna, angka, atau simbolnya.'),
                    tr('If the card you played is an Action Card, it does something special! (see Action Cards below)',
                        'Jika kartu yang kamu mainkan adalah Kartu Aksi, kartu itu punya efek khusus! (lihat Kartu Aksi di bawah)'),
                  ]),
                ),
                _box(
                  _rich(
                    tr('If you **DO NOT HAVE** a matching card, you **MUST** draw cards from the Draw Pile **UNTIL YOU DRAW A CARD YOU CAN PLAY**. Then, play that card.',
                        'Jika kamu **TIDAK PUNYA** kartu yang cocok, kamu **HARUS** menarik kartu dari Tumpukan Tarik **SAMPAI MENDAPAT KARTU YANG BISA DIMAINKAN**. Lalu mainkan kartu itu.'),
                    align: TextAlign.center,
                  ),
                  const SizedBox.shrink(),
                ),
                _p(tr('Once your turn is over, play continues with the next player.',
                    'Setelah gilirannya selesai, permainan berlanjut ke pemain berikutnya.'), top: 12),
                _p(tr('**NOTE:** if there are no cards left in the Draw Pile, reshuffle the Discard Pile to form a new Draw Pile.',
                    '**CATATAN:** jika Tumpukan Tarik habis, kocok ulang Tumpukan Buang untuk membentuk Tumpukan Tarik baru.'), top: 4),
                _head(tr('Calling \u201CUNO!\u201D', 'Menyerukan \u201CUNO!\u201D')),
                _p(tr('The moment you only have 1 card in your hand, you must yell \u201CUNO\u201D to alert the other players you are about to win.',
                    'Saat kartu di tanganmu tinggal 1, kamu harus berseru \u201CUNO\u201D untuk memberi tahu pemain lain bahwa kamu hampir menang.')),
                _p(tr('However, if someone catches you and calls out \u201CUNO\u201D before you (and before the next player begins their turn), then you must draw 2 cards!',
                    'Namun, jika ada yang memergokimu dan berseru \u201CUNO\u201D sebelum kamu (dan sebelum pemain berikutnya memulai gilirannya), kamu harus menarik 2 kartu!'), top: 8),
                _head(tr('Winning', 'Kemenangan')),
                _p(tr('When a player plays their final card, they win. Alternatively, if all other players are knocked out of the game (see Mercy Rule), you win. Time to shuffle the cards and play again!',
                    'Saat pemain memainkan kartu terakhirnya, dia menang. Atau, jika semua pemain lain gugur dari permainan (lihat Aturan Mercy), kamu menang. Saatnya mengocok kartu dan bermain lagi!')),
                _head(tr('SPECIAL RULES', 'ATURAN KHUSUS')),
                _p(tr('**Stacking** - If someone plays a Draw Card (+2, +4, +6, +10) you can \u201CStack\u201D the penalty by playing a Draw Card from your hand of equal or higher value. If you do, the card you played adds to the total penalty for the next player. For example, if someone plays a +4 card on you, and you can play a +6 on top of it, the next player is now forced to draw 10 cards (unless they can play a Draw +6 or higher, then it goes on to the next player). This continues until someone can\u2019t play a Draw Card that equals or exceeds the value of the last card played. That player then takes the full penalty of all stacked Draw Cards. Ouch!',
                    '**Menumpuk (Stacking)** - Jika seseorang memainkan Kartu Tarik (+2, +4, +6, +10), kamu bisa \u201Cmenumpuk\u201D hukumannya dengan memainkan Kartu Tarik dari tanganmu yang nilainya sama atau lebih tinggi. Jika kamu melakukannya, kartu yang kamu mainkan menambah total hukuman untuk pemain berikutnya. Misalnya, jika seseorang memainkan kartu +4 padamu, dan kamu bisa memainkan +6 di atasnya, pemain berikutnya sekarang terpaksa menarik 10 kartu (kecuali dia bisa memainkan Tarik +6 atau lebih tinggi, maka hukuman berlanjut ke pemain berikutnya). Ini berlanjut sampai ada yang tidak bisa memainkan Kartu Tarik yang nilainya sama atau lebih dari kartu terakhir. Pemain itu lalu menerima seluruh hukuman dari semua Kartu Tarik yang ditumpuk. Aduh!')),
                _p(tr('**Mercy** - If a player ever has 25 or more cards in their hand, they are out of the game. Set aside their hand of cards until the deck runs out and needs to be reshuffled.',
                    '**Mercy** - Jika seorang pemain memiliki 25 kartu atau lebih di tangannya, dia gugur dari permainan. Sisihkan kartunya sampai dek habis dan perlu dikocok ulang.'), top: 10),
                _entry(nm, tr('7\u2019s Swap', 'Tukar Tangan 7'),
                    tr('When you play a 7 card of any color, you MUST swap your hand with another player of your choice. Play then continues in current order.',
                        'Saat kamu memainkan kartu 7 warna apa pun, kamu HARUS menukar tanganmu dengan pemain lain pilihanmu. Permainan lalu berlanjut sesuai urutan saat ini.')),
                _entry(zero, tr('0\u2019s Pass', 'Oper Tangan 0'),
                    tr('When you play a 0 card of any color, ALL players must pass their hand to the next player in the current direction of play.',
                        'Saat kamu memainkan kartu 0 warna apa pun, SEMUA pemain harus mengoper tangannya ke pemain berikutnya sesuai arah permainan saat ini.')),
                _head(tr('Action Cards', 'Kartu Aksi')),
                _entry(d2, tr('Draw Two Card', 'Kartu Tarik Dua'),
                    tr('The next player in current order must draw 2 cards and lose their turn.',
                        'Pemain berikutnya sesuai urutan harus menarik 2 kartu dan kehilangan gilirannya.')),
                _entry(d4, tr('Draw Four Card', 'Kartu Tarik Empat'),
                    tr('When played, the next player must draw 4 cards and lose their turn.',
                        'Saat dimainkan, pemain berikutnya harus menarik 4 kartu dan kehilangan gilirannya.')),
                _entry(skip, tr('Skip Card', 'Kartu Lewati'),
                    tr('When played, the next player in current order loses their turn.',
                        'Saat dimainkan, pemain berikutnya sesuai urutan kehilangan gilirannya.')),
                _entry(rev, tr('Reverse Card', 'Kartu Balik'),
                    tr('When played, the direction of play is reversed. If play was moving clockwise, it now moves counterclockwise and vice versa. With just two players a Reverse skips the other player, letting you take another turn.',
                        'Saat dimainkan, arah permainan dibalik. Jika sebelumnya searah jarum jam, sekarang berlawanan arah jarum jam, dan sebaliknya. Dengan hanya dua pemain, Kartu Balik melewati pemain lain sehingga kamu mendapat giliran lagi.')),
                _entry(discard, tr('Discard All Card', 'Kartu Buang Semua'),
                    tr('Discard all the cards in your hand that match the color of the Discard All Card. Place the extra cards under the Discard All Card.',
                        'Buang semua kartu di tanganmu yang warnanya sama dengan Kartu Buang Semua. Letakkan kartu tambahan di bawah Kartu Buang Semua.')),
                _entry(skipAll, tr('Skip Everyone Card', 'Kartu Lewati Semua'),
                    tr('Skip all the other players and take another turn.',
                        'Lewati semua pemain lain dan ambil giliran lagi.')),
                _head(tr('WILD CARDS', 'KARTU WILD')),
                _entry(wrev4, tr('Wild Reverse Draw 4 Card', 'Kartu Wild Balik Tarik 4'),
                    tr('Reverse the direction of play, then the next player in the new direction must draw 4 cards and lose their turn. With just two players this card skips the other player and makes YOU draw 4 cards! You may use the stacking rule to send the penalty back to the other player. This is also a Wild Card, so you get to choose the color that continues play.',
                        'Balik arah permainan, lalu pemain berikutnya di arah baru harus menarik 4 kartu dan kehilangan gilirannya. Dengan hanya dua pemain, kartu ini melewati pemain lain dan membuat KAMU menarik 4 kartu! Kamu boleh memakai aturan menumpuk untuk mengembalikan hukuman ke pemain lain. Ini juga Kartu Wild, jadi kamu memilih warna yang melanjutkan permainan.')),
                _entry(w6, tr('Wild Draw 6 Card', 'Kartu Wild Tarik 6'),
                    tr('The next player must draw 6 cards and lose their turn. This is also a Wild Card, so you get to choose the color that continues play.',
                        'Pemain berikutnya harus menarik 6 kartu dan kehilangan gilirannya. Ini juga Kartu Wild, jadi kamu memilih warna yang melanjutkan permainan.')),
                _entry(w10, tr('Wild Draw 10 Card', 'Kartu Wild Tarik 10'),
                    tr('The next player must draw 10 cards and lose their turn. This is also a Wild Card, so you get to choose the color that continues play.',
                        'Pemain berikutnya harus menarik 10 kartu dan kehilangan gilirannya. Ini juga Kartu Wild, jadi kamu memilih warna yang melanjutkan permainan.')),
                _entry(roulette, tr('Wild Color Roulette Card', 'Kartu Wild Roulette Warna'),
                    tr('The next player chooses a color. After that, they must reveal cards one at a time from the Draw Pile until they get a card of that color (Wild Cards do NOT count). Then they add all the revealed cards to their hand and lose their turn. Play then continues with the chosen color.',
                        'Pemain berikutnya memilih warna. Setelah itu, dia harus membuka kartu satu per satu dari Tumpukan Tarik sampai mendapat kartu berwarna itu (Kartu Wild TIDAK dihitung). Lalu dia menambahkan semua kartu yang dibuka ke tangannya dan kehilangan gilirannya. Permainan lalu berlanjut dengan warna yang dipilih.')),
                _head(tr('Keeping Score (Optional Victory Method)', 'Menghitung Skor (Cara Menang Opsional)')),
                _p(tr('When a player wins a hand, they receive points based on the cards remaining in their opponent\u2019s hands.',
                    'Saat pemain memenangkan satu ronde, dia mendapat poin berdasarkan kartu yang tersisa di tangan lawan.')),
                _p(tr('Cards are valued as follows:', 'Nilai kartu sebagai berikut:'), top: 8),
                _scoreRow(tr('All number cards (0-9)', 'Semua kartu angka (0-9)'), tr('Face Value', 'Sesuai Angka')),
                _scoreRow(tr('Any Color Action Card', 'Kartu Aksi Berwarna'), tr('20 Points', '20 Poin')),
                Padding(
                  padding: const EdgeInsets.only(left: 18, top: 2),
                  child: _rich(
                    tr('- Skip, Reverse, Draw 2, Draw 4, Discard All, Skip Everyone',
                        '- Lewati, Balik, Tarik 2, Tarik 4, Buang Semua, Lewati Semua'),
                    base: _body.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
                _scoreRow(tr('Any Wild Action Card', 'Kartu Aksi Wild'), tr('50 Points', '50 Poin')),
                Padding(
                  padding: const EdgeInsets.only(left: 18, top: 2),
                  child: _rich(
                    tr('- Wild Reverse Draw 4, Wild Draw 6, Wild Draw 10, Wild Color Roulette',
                        '- Wild Balik Tarik 4, Wild Tarik 6, Wild Tarik 10, Wild Roulette Warna'),
                    base: _body.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
                _p(tr('**Bonus for knocking out players:**', '**Bonus menggugurkan pemain:**'), top: 12),
                _p(tr('250 Points for each player knocked out of the game during the hand (ignore the cards in their hand at the time they were knocked out).',
                    '250 Poin untuk setiap pemain yang gugur dari permainan selama ronde itu (abaikan kartu di tangan mereka saat gugur).')),
                _p(tr('Keep a running tally of each player\u2019s points from hand to hand. When a player reaches 1000 points, they are the winner.',
                    'Catat total poin tiap pemain dari ronde ke ronde. Saat pemain mencapai 1000 poin, dia pemenangnya.'), top: 8),
                _head(tr('FOR COLORBLIND PLAYERS', 'UNTUK PEMAIN BUTA WARNA')),
                _p(tr('Special graphic symbols have been added to each card to help identify the color(s) on that card. This will allow players with ANY form of color blindness to easily play!',
                    'Simbol grafis khusus telah ditambahkan di setiap kartu untuk membantu mengenali warna kartu. Ini memungkinkan pemain dengan SEGALA bentuk buta warna bermain dengan mudah!')),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _symbol(const _Glyph(_GlyphKind.circle), tr('= Red', '= Merah')),
                    _symbol(const _Glyph(_GlyphKind.star), tr('= Yellow', '= Kuning')),
                    _symbol(const _Glyph(_GlyphKind.triangle), tr('= Green', '= Hijau')),
                    _symbol(const _Glyph(_GlyphKind.square), tr('= Blue', '= Biru')),
                  ],
                ),
                const SizedBox(height: 4),
              ],
            ),
        ),
      ),
    );
  }
}

enum _GlyphKind { circle, star, triangle, square }

class _Glyph extends StatelessWidget {
  final _GlyphKind kind;

  const _Glyph(this.kind);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GlyphPainter(kind));
  }
}

class _GlyphPainter extends CustomPainter {
  final _GlyphKind kind;

  const _GlyphPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    final fill = Paint()..color = Colors.white;
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    switch (kind) {
      case _GlyphKind.circle:
        canvas.drawCircle(c, w * 0.42, line);
        canvas.drawCircle(c, w * 0.28, fill);
        break;
      case _GlyphKind.star:
        final p = Path();
        final outer = w * 0.48;
        final inner = w * 0.16;
        for (var i = 0; i < 8; i++) {
          final r = i.isEven ? outer : inner;
          final a = -pi / 2 + i * pi / 4;
          final pt = Offset(c.dx + r * cos(a), c.dy + r * sin(a));
          if (i == 0) {
            p.moveTo(pt.dx, pt.dy);
          } else {
            p.lineTo(pt.dx, pt.dy);
          }
        }
        p.close();
        canvas.drawPath(p, line);
        final q = Path();
        final r2 = w * 0.2;
        q.moveTo(c.dx, c.dy - r2);
        q.lineTo(c.dx + r2, c.dy);
        q.lineTo(c.dx, c.dy + r2);
        q.lineTo(c.dx - r2, c.dy);
        q.close();
        canvas.drawPath(q, fill);
        break;
      case _GlyphKind.triangle:
        final p = Path()
          ..moveTo(w * 0.06, h * 0.14)
          ..lineTo(w * 0.94, h * 0.14)
          ..lineTo(w * 0.5, h * 0.92)
          ..close();
        canvas.drawPath(p, line);
        final q = Path()
          ..moveTo(w * 0.26, h * 0.3)
          ..lineTo(w * 0.74, h * 0.3)
          ..lineTo(w * 0.5, h * 0.72)
          ..close();
        canvas.drawPath(q, fill);
        break;
      case _GlyphKind.square:
        final outer = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.06, h * 0.06, w * 0.88, h * 0.88),
          const Radius.circular(3),
        );
        canvas.drawRRect(outer, line);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.24, h * 0.24, w * 0.52, h * 0.52),
          fill,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) => old.kind != kind;
}

class _HeadMark extends StatelessWidget {
  final Widget child;

  const _HeadMark({required this.child});

  @override
  Widget build(BuildContext context) => child;
}

class _Flow extends StatelessWidget {
  static const double _width = 340;

  final List<Widget> children;

  const _Flow({required this.children});

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final heads = <Widget>[];
    for (final c in children) {
      if (c is _HeadMark) {
        heads.add(c);
      } else if (heads.isNotEmpty) {
        blocks.add(Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...heads, c],
        ));
        heads.clear();
      } else {
        blocks.add(c);
      }
    }
    blocks.addAll(heads);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          height: box.maxHeight,
          child: Wrap(
            direction: Axis.vertical,
            spacing: 10,
            runSpacing: 26,
            children: [
              for (final b in blocks)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxHeight),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(width: _width, child: b),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
