// The sheet that edits a day name.
// The days are ordered and removed by a drag on the Home (owner, 16 Dec 2026).

import 'package:flutter/material.dart';

import '../pumplex.dart';
import 'forge.dart' show ArcadeKeyboard;

/// The most letters in a plan day name.
const maxDayNameLength = 16;

/// The day name sheet (opened by a tap on the day title): the name so far and the app keyboard. OK pops the
/// name (empty: back to the default).
class DayNameSheet extends StatefulWidget {
  const DayNameSheet({super.key, required this.start});

  final String start;

  @override
  State<DayNameSheet> createState() => DayNameSheetState();
}

class DayNameSheetState extends State<DayNameSheet> {
  late String _text = widget.start.length > maxDayNameLength ? widget.start.substring(0, maxDayNameLength) : widget.start;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('day-name-field'),
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 3)),
            child: Text(_text.toUpperCase(), style: display(18, p.ink).copyWith(height: 1.3)),
          ),
          ArcadeKeyboard(
            onKey: (k) => setState(() {
              if (_text.length < maxDayNameLength) _text += k;
            }),
            onDelete: () => setState(() {
              if (_text.isNotEmpty) _text = _text.substring(0, _text.length - 1);
            }),
            onOk: () => Navigator.pop(context, _text.trim()),
          ),
        ],
      ),
    );
  }
}
