// The set rows of the card (lifting buddy 04, D235): every weight and rep
// count shows whole in its column, never cut ("117.5" showed as "117." on
// the 360 dp phone, ticket 08 phone check).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/set_rows.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));

  const rows = <SetRow>[
    (log: SetLog(kg: 117.5, reps: 12), done: true),
    (log: SetLog(kg: 997.5, reps: 100), done: true),
    (log: SetLog(kg: 22.5, reps: 8), done: false),
  ];

  // The card's set rows box: the view less the card's side padding (12 + 9).
  for (final (width, scale) in [(360.0, 1.0), (360.0, 1.3), (320.0, 1.3)]) {
    testWidgets('$width dp, text scale $scale: 117.5, 997.5 and 100 show whole', (t) async {
      await t.pumpWidget(MaterialApp(
        theme: pumplexTheme(Brightness.dark),
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 780), textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width - 21, height: 120, child: const SetRowsBox(rows: rows)),
            ),
          ),
        ),
      ));
      await t.pump();
      for (var i = 0; i < rows.length; i++) {
        for (final k in ['set-row-kg-$i', 'set-row-reps-$i']) {
          final text = t.renderObject<RenderParagraph>(find.byKey(ValueKey(k)));
          expect(text.didExceedMaxLines, isFalse, reason: k);
          expect(text.size.width, greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity) - 0.01), reason: '$k is cut');
          final cell = t.getRect(find.byKey(ValueKey('set-row-$i')));
          final r = t.getRect(find.byKey(ValueKey(k)));
          expect(r.left, greaterThanOrEqualTo(cell.left - 0.01), reason: k);
          expect(r.right, lessThanOrEqualTo(cell.right + 0.01), reason: k);
        }
      }
      expect(t.widget<Text>(find.byKey(const ValueKey('set-row-kg-0'))).data, '117.5');
      expect(t.takeException(), isNull);
    });
  }
}
