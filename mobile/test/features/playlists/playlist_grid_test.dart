import 'package:app/features/playlists/playlist_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';

// The two column grid of cards (mini phase 5.6; Figma `1:2195`): slots of (350 - 8) / 2 =
// 171, 8 apart, and rows 8 apart. A card is as high as its content.

Widget _box(String label, double height) =>
    SizedBox(key: Key(label), height: height);

Widget _grid(List<Widget> children) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: PlaylistGrid(children: children),
    ),
  );
}

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(Key(key)));

void main() {
  testWidgets('no card: no height', (tester) async {
    await tester.pumpWidget(_grid([]));

    expect(tester.getSize(find.byType(PlaylistGrid)).height, 0);
  });

  testWidgets('one card has the width of a slot (171), at the left', (
    tester,
  ) async {
    await tester.pumpWidget(_grid([_box('a', 100)]));

    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 171, 100));
    expect(tester.getSize(find.byType(PlaylistGrid)), const Size(350, 100));
  });

  testWidgets('two cards are side by side, 8 apart', (tester) async {
    await tester.pumpWidget(_grid([_box('a', 100), _box('b', 100)]));

    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 171, 100));
    expect(_rect(tester, 'b'), const Rect.fromLTWH(179, 0, 171, 100));
  });

  testWidgets('two cards of two heights: each keeps its own, the row is as '
      'high as the higher one', (tester) async {
    await tester.pumpWidget(_grid([_box('a', 239), _box('b', 259)]));

    expect(_rect(tester, 'a').height, 239);
    expect(_rect(tester, 'b').height, 259);
    expect(_rect(tester, 'a').top, 0);
    expect(_rect(tester, 'b').top, 0);
    expect(tester.getSize(find.byType(PlaylistGrid)).height, 259);
  });

  testWidgets('three cards: the third starts a new row, 8 under the higher '
      'card of the first row, at the left', (tester) async {
    await tester.pumpWidget(
      _grid([_box('a', 100), _box('b', 150), _box('c', 80)]),
    );

    expect(_rect(tester, 'c'), const Rect.fromLTWH(0, 158, 171, 80));
    expect(tester.getSize(find.byType(PlaylistGrid)).height, 238);
  });

  testWidgets('four and five cards: rows of two, 8 apart', (tester) async {
    await tester.pumpWidget(
      _grid([for (var i = 0; i < 5; i++) _box('c$i', 50)]),
    );

    expect(_rect(tester, 'c0').topLeft, Offset.zero);
    expect(_rect(tester, 'c1').topLeft, const Offset(179, 0));
    expect(_rect(tester, 'c2').topLeft, const Offset(0, 58));
    expect(_rect(tester, 'c3').topLeft, const Offset(179, 58));
    expect(_rect(tester, 'c4').topLeft, const Offset(0, 116));
    expect(_rect(tester, 'c4').width, 171);
    expect(tester.getSize(find.byType(PlaylistGrid)).height, 166);
  });
}
