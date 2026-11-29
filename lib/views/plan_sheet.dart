// The PLAN sheet: the lifter's training cycle. Presets, the days with their
// kind, ADD DAY, and PASTE MY LIST (lib/game/paste.dart). Used by the setup
// summary (GOT A PLAN?) and, later, by Today ([editPlan]).

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/paste.dart';
import '../game/plan.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';

const _presets = <String, List<String>>{
  'ppl': ['push', 'pull', 'legs'],
  'ul': ['upper', 'lower'],
  'fb': ['fullA', 'fullB'],
};

/// Opens the PLAN sheet. [initial] (default: the store's plan) is the start.
/// Returns the new plan on DONE; an EMPTY plan (no days) when the lifter
/// taps NO PLAN (the caller turns it into `setPlan(null)`); null when the
/// sheet is dismissed. It never saves: the caller does.
Future<Plan?> showPlanSheet(BuildContext context, LogStore store, {Plan? initial}) {
  final p = Pal.of(context);
  return showModalBottomSheet<Plan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.bg,
    shape: Border(top: BorderSide(color: p.ink, width: 4)),
    builder: (_) => PlanSheet(store: store, initial: initial ?? store.plan),
  );
}

/// Opens the PLAN sheet and saves the result: DONE sets the plan, NO PLAN
/// clears it, dismiss changes nothing.
Future<void> editPlan(BuildContext context, LogStore store) async {
  final plan = await showPlanSheet(context, store);
  if (plan == null) return;
  store.setPlan(plan.days.isEmpty ? null : plan);
}

class PlanSheet extends StatefulWidget {
  const PlanSheet({super.key, required this.store, this.initial});

  final LogStore store;
  final Plan? initial;

  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  late List<PlanDay> _days;
  String? _openId; // the day whose kind chips are open

  @override
  void initState() {
    super.initState();
    final d = widget.initial?.days ?? const <PlanDay>[];
    _days = d.isEmpty ? [PlanDay(id: widget.store.freshPlanDayId(), kind: 'full')] : List.of(d);
  }

  Plan get _plan => Plan(_days);

  void _preset(List<String> kinds) => setState(() {
        final taken = <String>{..._days.map((d) => d.id)};
        _days = [for (final k in kinds) PlanDay(id: _freshId(widget.store, taken), kind: k)];
        _openId = null;
      });

  void _setKind(PlanDay d, String kind) => setState(() {
        if (kind != d.kind) _days = [for (final x in _days) x.id == d.id ? x.copyWith(kind: kind, clearExercises: true) : x];
        _openId = null;
      });

  void _remove(PlanDay d) => setState(() {
        _days = [for (final x in _days) if (x.id != d.id) x];
        _openId = null;
      });

  void _add() => setState(() {
        if (_days.length < maxPlanDays) _days = [..._days, PlanDay(id: _freshId(widget.store, {..._days.map((d) => d.id)}), kind: 'full')];
      });

  Future<void> _paste() async {
    final p = Pal.of(context);
    final days = await showModalBottomSheet<List<PlanDay>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bg,
      shape: Border(top: BorderSide(color: p.ink, width: 4)),
      builder: (_) => _PasteSheet(store: widget.store),
    );
    if (days == null || days.isEmpty || !mounted) return;
    setState(() {
      _days = days.take(maxPlanDays).toList();
      _openId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: Alignment.centerLeft, child: Tag(t('summary.planTitle'), bg: p.lime, fg: p.on, size: 18)),
            const SizedBox(height: 12),
            Shout(t('summary.planPresets'), color: p.inkSoft, size: 12),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _presets.entries)
                  _Chip(
                    key: ValueKey('plan-preset-${e.key}'),
                    label: t('summary.planPreset.${e.key}'),
                    color: p.sky,
                    onTap: () => _preset(e.value),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            for (final (i, d) in _days.indexed) ...[
              _dayRow(p, i, d),
              const SizedBox(height: 8),
            ],
            if (_days.isEmpty) ...[
              Text(t('plan.noDays'), key: const ValueKey('plan-no-days'), style: TextStyle(color: p.inkSoft, fontWeight: FontWeight.w800, fontSize: 13, height: 1.3)),
              const SizedBox(height: 8),
            ],
            if (_days.length < maxPlanDays)
              _Chip(key: const ValueKey('plan-add'), label: t('summary.planAdd'), color: p.orange, onTap: _add, wide: true),
            const SizedBox(height: 10),
            _Chip(key: const ValueKey('plan-paste'), label: t('summary.planPaste'), color: p.violet, onTap: _paste, wide: true),
            const SizedBox(height: 16),
            BrutalButton(
              key: const ValueKey('plan-done'),
              onTap: () => Navigator.pop(context, _plan),
              child: Text(t('chalk.done'), textAlign: TextAlign.center),
            ),
            if (widget.initial != null && widget.initial!.days.isNotEmpty) ...[
              const SizedBox(height: 12),
              BrutalButton(
                key: const ValueKey('plan-none'),
                color: p.pink,
                onTap: () => Navigator.pop(context, Plan(const [])),
                child: Text(t('summary.planNoPlan'), textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dayRow(Pal p, int i, PlanDay d) {
    final open = _openId == d.id;
    final n = d.exercises?.length;
    return Container(
      key: ValueKey('plan-day-$i'),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Shout(t('summary.planDay', {'n': i + 1}), color: p.ink, size: 13),
                    Text(
                      n == null
                          ? t('summary.planAuto')
                          : n == 1
                              ? t('summary.planMove1')
                              : t('summary.planMoves', {'n': n}),
                      style: mono(12, p.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: _Chip(
                  key: ValueKey('plan-kind-$i'),
                  label: planDayLabel(d),
                  color: p.lime,
                  fit: true,
                  onTap: () => setState(() => _openId = open ? null : d.id),
                ),
              ),
              Semantics(
                button: true,
                label: t('summary.planRemove'),
                child: Pressable(
                  key: ValueKey('plan-remove-$i'),
                  onTap: () => _remove(d),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Icon(Icons.close, size: 24, color: p.ink),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (open) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in dayKinds)
                  _Chip(
                    key: ValueKey('plan-pick-$i-$k'),
                    label: planKindLabel(k),
                    compact: true,
                    color: k == d.kind ? p.pink : p.sky,
                    onTap: () => _setKind(d, k),
                  ),
              ],
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}

/// A chip button with a tap target of at least 44 dp.
class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.color, required this.onTap, this.wide = false, this.compact = false, this.fit = false});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool wide;

  /// Smaller text and padding (the kind picker): the chips share a line.
  final bool compact;

  /// One line that shrinks to fit, not a wrap.
  final bool fit;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          width: wide ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
          alignment: wide || fit ? Alignment.center : null,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: p.ink, width: 3),
            boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
          ),
          child: () {
            final text = Text(
              label.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: fit ? 1 : null,
              // Line height room: an accent (Â, Î) must not touch the line above.
              style: display(compact ? 12 : 14, buttonText(p, color)).copyWith(letterSpacing: compact ? 0.5 : 1, height: 1.3),
            );
            return fit ? FittedBox(fit: BoxFit.scaleDown, child: text) : text;
          }(),
        ),
      ),
    );
  }
}

/// PASTE MY LIST: a text field, READ IT, a preview, USE THIS PLAN. Pops a
/// list of days (with templates).
class _PasteSheet extends StatefulWidget {
  const _PasteSheet({required this.store});

  final LogStore store;

  @override
  State<_PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends State<_PasteSheet> {
  final _ctl = TextEditingController();
  List<PastedDay>? _read;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _readIt() => setState(() => _read = parsePlanText(_ctl.text, fits: widget.store.fitsMyGear));

  List<PlanDay> _toDays(List<PastedDay> read) {
    final out = <PlanDay>[];
    final taken = <String>{};
    for (final d in read) {
      if (d.ids.isEmpty || out.length >= maxPlanDays) continue;
      final moves = [for (final id in d.ids) if (exerciseCatalog.byId[id] != null) exerciseCatalog.byId[id]!];
      out.add(PlanDay(
        id: _freshId(widget.store, taken),
        kind: dayKindOf(moves),
        name: d.title?.toUpperCase(),
        exercises: d.ids,
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final read = _read;
    final days = read == null ? const <PlanDay>[] : _toDays(read);
    OutlineInputBorder border(double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: p.ink, width: w));
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    // The sheet never grows past the screen: the text and the preview scroll,
    // READ IT and USE THIS PLAN stay pinned at the bottom, above the keyboard.
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mq.size.height - keyboard - mq.padding.top - 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: Alignment.centerLeft, child: Tag(t('summary.planPaste'), bg: p.lime, fg: p.on, size: 18)),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('paste-field'),
              controller: _ctl,
              minLines: 5,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              style: mono(14, p.ink),
              onChanged: (_) {
                if (_read != null) setState(() => _read = null);
              },
              decoration: InputDecoration(
                hintText: t('summary.planPasteHint'),
                hintStyle: mono(14, p.inkQuiet),
                filled: true,
                fillColor: p.panel,
                border: border(3),
                enabledBorder: border(3),
                focusedBorder: border(4),
              ),
            ),
            if (read != null) ...[
              const SizedBox(height: 14),
              if (days.isEmpty) Text(t('summary.planNothing'), key: const ValueKey('paste-nothing'), style: display(15, p.pink)),
              for (final (i, d) in read.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    key: ValueKey('paste-day-$i'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((d.title ?? t('summary.planDay', {'n': i + 1})).toUpperCase(), style: display(16, p.ink)),
                      Text(
                        d.ids.length == 1 ? t('summary.planFound1') : t('summary.planFound', {'n': d.ids.length}),
                        style: mono(13, p.inkSoft),
                      ),
                      if (d.unmatched.isNotEmpty) ...[
                        Shout(t('summary.planNotFound'), color: p.pink, size: 12),
                        for (final u in d.unmatched) Text(u, style: mono(13, p.inkSoft)),
                      ],
                    ],
                  ),
                ),
            ],
          ],
        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BrutalButton(
                      key: const ValueKey('paste-read'),
                      color: p.sky,
                      onTap: _readIt,
                      child: Text(t('summary.planRead'), textAlign: TextAlign.center),
                    ),
                    if (days.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      BrutalButton(
                        key: const ValueKey('paste-use'),
                        onTap: () => Navigator.pop(context, days),
                        child: Text(t('summary.planUse'), textAlign: TextAlign.center),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A new plan day id (never one of the plan or of the quest history), not
/// in [taken]; it joins [taken].
String _freshId(LogStore store, Set<String> taken) {
  final id = store.freshPlanDayId(taken: taken);
  taken.add(id);
  return id;
}
