// BUILD A PLAN of the empty card (D389), and the sheet that edits a day name.
// The days are ordered and removed by a drag on the Home (owner, 16 Dec 2026).

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'chalk.dart' show GearRack;
import 'forge.dart' show ArcadeKeyboard;

/// The most letters in a plan day name.
const maxDayNameLength = 16;

/// BUILD A PLAN (D389): with no gear set the GEAR rack opens first, with its
/// own BUILD A PLAN; a close without it builds nothing.
Future<void> buildPlanFromGear(BuildContext context, LogStore store) async {
  if (store.litTools.isEmpty) {
    var build = false;
    await showBrutalSheet(
      context,
      (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GearRack(store: store),
                const SizedBox(height: 14),
                BrutalButton(
                  key: const ValueKey('gear-build'),
                  onTap: store.litTools.isEmpty
                      ? null
                      : () {
                          build = true;
                          Navigator.pop(sheet);
                        },
                  child: Text(t('summary.planBuildPlan'), textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!build) return;
  }
  store.buildFreshPlan();
}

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
