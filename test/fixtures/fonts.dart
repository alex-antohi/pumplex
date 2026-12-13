// The app's real fonts and the whole-words check, for the layout tests.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The real fonts: the test font is much wider than Space Mono.
Future<void> loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

/// Every text under [of]: all of it shows, and no word is broken.
void expectWholeWords(WidgetTester tester, Finder of) {
  final texts = tester.renderObjectList<RenderParagraph>(find.descendant(of: of, matching: find.byType(RichText), matchRoot: true)).toList();
  expect(texts, isNotEmpty);
  for (final p in texts) {
    final s = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
    for (final word in RegExp(r'\S+').allMatches(s)) {
      final lines = {for (final b in p.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end))) b.top.round()};
      expect(lines.length, lessThanOrEqualTo(1), reason: '"${word[0]}" of "$s" is broken');
    }
  }
}
