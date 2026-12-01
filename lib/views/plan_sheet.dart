// The PLAN sheet: the lifter's training cycle. The days (an optional kind,
// a label only, and the moves the lifter adds), ADD DAY, and PASTE MY LIST
// (lib/game/paste.dart). A day's ADD EXERCISE is CHALK (lib/views/chalk.dart)
// and a move's edit icon is the Today EDIT sheet (lib/views/exercise_edit.dart).
// Used by the setup summary (GOT A PLAN?) and by Today ([editPlan]).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/paste.dart';
import '../game/plan.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'chalk.dart' show ChalkPick, chalkWordsOfExercise, showChalkSheet;
import 'exercise_edit.dart';
import 'workout.dart' show cardIconInk;

/// Opens the PLAN sheet. [initial] (default: the store's plan) is the start.
/// Returns the new plan on DONE, and on a close without DONE (back, a swipe
/// down, a tap outside) when the lifter changed it; an EMPTY plan (no days)
/// when the lifter removes every day (the caller turns it into
/// `setPlan(null)`, D129); null when nothing changed. It never saves: the
/// caller does.
Future<Plan?> showPlanSheet(BuildContext context, LogStore store, {Plan? initial, String? openDay}) async {
  final p = Pal.of(context);
  Plan? changed; // the last change, kept for a close without DONE
  final done = await showModalBottomSheet<Plan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.bg,
    shape: Border(top: BorderSide(color: p.ink, width: 4)),
    builder: (_) => PlanSheet(store: store, initial: initial ?? store.plan, openDay: openDay, onChanged: (plan) => changed = plan),
  );
  return done ?? changed;
}

/// Opens the PLAN sheet and saves the result: DONE or a close after a
/// change sets the plan (no days: no plan); a close with no change changes
/// nothing.
Future<void> editPlan(BuildContext context, LogStore store, {String? openDay}) async {
  final plan = await showPlanSheet(context, store, openDay: openDay);
  if (plan == null) return;
  store.setPlan(plan.days.isEmpty ? null : plan);
}

/// The most moves a plan day holds.
const maxDayMoves = 12;

/// The day that was open when the sheet last closed, for the next open in
/// this app run (in memory only, not saved).
String? _lastOpenDay;

/// Forgets [_lastOpenDay] (tests: each test starts fresh).
@visibleForTesting
void forgetPlanOpenDay() => _lastOpenDay = null;

class PlanSheet extends StatefulWidget {
  const PlanSheet({super.key, required this.store, this.initial, this.openDay, this.onChanged});

  final LogStore store;
  final Plan? initial;

  /// The plan day to open expanded (D149: from a HOME card); the others
  /// stay collapsed. Null: the day that was open last.
  final String? openDay;

  /// Gets the plan after each change.
  final ValueChanged<Plan>? onChanged;

  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  late List<PlanDay> _days;
  String? _openId; // the open day: its kinds, its moves, ADD EXERCISE

  @override
  void initState() {
    super.initState();
    final d = widget.initial?.days ?? const <PlanDay>[];
    if (d.isEmpty) {
      final first = PlanDay(id: widget.store.freshPlanDayId(), exercises: const []);
      _days = [first];
      _openId = first.id;
    } else {
      _days = List.of(d);
      final want = widget.openDay ?? _lastOpenDay;
      if (d.any((x) => x.id == want)) _openId = want;
    }
  }

  @override
  void dispose() {
    _lastOpenDay = _openId;
    super.dispose();
  }

  Plan get _plan => Plan(_days);

  /// A change to the days: redraws and tells [PlanSheet.onChanged].
  void _edit(VoidCallback fn) {
    setState(fn);
    widget.onChanged?.call(_plan);
  }

  PlanDay? _day(String id) => _days.where((x) => x.id == id).firstOrNull;

  /// A kind chip: picks the kind; the picked kind again clears it. The day
  /// stays open.
  void _setKind(PlanDay d, String kind) => _edit(() {
        _days = [
          for (final x in _days)
            x.id != d.id ? x : (x.kind == kind ? x.copyWith(clearKind: true) : x.copyWith(kind: kind))
        ];
      });

  /// The day trash: a dialog asks first.
  Future<void> _remove(PlanDay d) async {
    final ok = await confirmRemove(context,
        title: t('plan.removeDay'), yes: t('today.removeYes'), keep: t('today.removeKeep'), keyPrefix: 'plan-confirm');
    if (!ok || !mounted) return;
    _edit(() {
      _days = [for (final x in _days) if (x.id != d.id) x];
      if (_openId == d.id) _openId = null;
    });
  }

  /// ADD DAY: an empty day with no kind, open.
  void _add() => _edit(() {
        if (_days.length >= maxPlanDays) return;
        final d = PlanDay(id: _freshId(widget.store, {..._days.map((d) => d.id)}), exercises: const []);
        _days = [..._days, d];
        _openId = d.id;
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
    _edit(() {
      _days = days.take(maxPlanDays).toList();
      _openId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    // The big-sheet height; the whole sheet scrolls as one.
    return SizedBox(
      key: const ValueKey('plan-sheet'),
      height: MediaQuery.sizeOf(context).height * kChalkSheetFraction,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('plan-scroll'),
          padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // YOUR PLAN, and PASTE MY LIST on its right.
              Row(
                children: [
                  Tag(t('summary.planTitle'), bg: p.lime, fg: p.on, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _Chip(key: const ValueKey('plan-paste'), label: t('summary.planPaste'), color: p.violet, onTap: _paste, compact: true, fit: true),
                    ),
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
              const SizedBox(height: 16),
              BrutalButton(
                key: const ValueKey('plan-done'),
                onTap: () => Navigator.pop(context, _plan),
                child: Text(t('chalk.done'), textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The day's moves now (known ids only, no doubles). Empty: an empty day.
  List<String> _ids(PlanDay d) => widget.store.questTemplate(d);

  /// The moves of the day with id [dayId] now.
  List<String> _idsOf(String dayId) => switch (_day(dayId)) { final d? => _ids(d), null => const [] };

  void _setIds(String dayId, List<String> ids) => _edit(() {
        _days = [for (final x in _days) x.id == dayId ? x.copyWith(exercises: ids) : x];
      });

  /// Exercise [id] in place [j] of the day (a chip or SWAP). An id the day
  /// has already is not put twice.
  void _swapMove(String dayId, int j, String id) {
    final ids = List.of(_idsOf(dayId));
    if (j < 0 || j >= ids.length || ids.contains(id)) return;
    ids[j] = id;
    _setIds(dayId, ids);
  }

  /// The move trash (and REMOVE in its EDIT sheet): a dialog asks first.
  Future<void> _removeMove(String dayId, int j) async {
    final ok = await confirmRemove(context,
        title: t('plan.removeMove'), yes: t('today.removeYes'), keep: t('today.removeKeep'), keyPrefix: 'plan-confirm');
    if (!ok || !mounted) return;
    final ids = List.of(_idsOf(dayId));
    if (j < 0 || j >= ids.length) return;
    _setIds(dayId, ids..removeAt(j));
  }

  void _shiftMove(String dayId, int j, int by) {
    final ids = List.of(_idsOf(dayId));
    final k = j + by;
    if (j < 0 || k < 0 || j >= ids.length || k >= ids.length) return;
    final x = ids[j];
    ids[j] = ids[k];
    ids[k] = x;
    _setIds(dayId, ids);
  }

  /// CHALK "+" for the day: the move joins the day's end (not Today). A
  /// full day or a move the day has already: nothing.
  void _addMove(String dayId, String id) {
    final ids = _idsOf(dayId);
    if (ids.length >= maxDayMoves || ids.contains(id)) return;
    _setIds(dayId, [...ids, id]);
  }

  /// ADD EXERCISE: CHALK, adding to this day. [swapAt] (SWAP in the EDIT
  /// sheet): the first pick takes that place, the next ones join the end,
  /// as SWAP does on Today.
  Future<void> _openChalk(String dayId, {int? swapAt}) async {
    var swap = swapAt;
    await showChalkSheet(
      context,
      widget.store,
      // The swap icon (D143): the words of the swapped move; else fresh.
      words: swapAt == null ? const {} : chalkWordsOfExercise(_idsOf(dayId)[swapAt]),
      pick: ChalkPick(
        has: (id) => _idsOf(dayId).contains(id),
        add: (id) {
          if (!mounted) return;
          final at = swap;
          swap = null;
          if (at != null && !_idsOf(dayId).contains(id)) {
            _swapMove(dayId, at, id);
          } else {
            _addMove(dayId, id);
          }
        },
      ),
    );
  }

  /// The edit icon: the Today EDIT sheet for move [j] of the day.
  Future<void> _editMove(String dayId, int j) async {
    final (act, at) = await showPlanMoveEdit(
      context,
      widget.store,
      () => _idsOf(dayId),
      j,
      onPick: (at, id) => _swapMove(dayId, at, id),
      onShift: (at, by) => _shiftMove(dayId, at, by),
    );
    if (!mounted || act == null) return;
    switch (act) {
      case ExerciseEditAct.earlier || ExerciseEditAct.later:
        break; // done in the sheet
      case ExerciseEditAct.remove:
        await _removeMove(dayId, at);
      case ExerciseEditAct.swap:
        await _openChalk(dayId, swapAt: at);
    }
  }

  /// An up or down arrow (a move or a day); null [onTap]: off, grey.
  Widget _arrow(Pal p, String key, IconData ic, String label, VoidCallback? onTap) => Semantics(
        button: true,
        label: label,
        child: Pressable(
          key: ValueKey(key),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Center(child: Icon(ic, size: 22, color: onTap == null ? p.inkQuiet : p.ink))),
        ),
      );

  /// The Today card icons (edit, trash, check), the same look.
  Widget _cardIcon(Pal p, String key, String icon, String label, VoidCallback onTap) => IconTapButton(
        key: ValueKey(key),
        label: label,
        size: 44,
        padding: const EdgeInsets.fromLTRB(6, 9, 4, 6),
        decoration: const BoxDecoration(),
        onTap: onTap,
        icon: PxIcon(icon, size: 24, color: cardIconInk(context, p, 0.6, 0.85)),
      );

  /// Day [i] one place up ([by] -1) or down (1).
  void _shiftDay(int i, int by) => _edit(() {
        final k = i + by;
        if (i < 0 || k < 0 || i >= _days.length || k >= _days.length) return;
        final x = _days[i];
        _days[i] = _days[k];
        _days[k] = x;
      });

  List<Widget> _moveRows(Pal p, int i, PlanDay d) {
    final ids = _ids(d);
    return [
      for (final (j, id) in ids.indexed)
        Container(
          key: ValueKey('plan-move-$i-$j'),
          margin: const EdgeInsets.only(bottom: 4, right: 6),
          padding: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.ink, width: 3)),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  switch (exerciseCatalog.byId[id]) { final e? => displayName(e), null => id }.toUpperCase(),
                  style: display(13, p.ink).copyWith(height: 1.3),
                ),
              ),
              _arrow(p, 'plan-up-$i-$j', Icons.arrow_upward, t('today.moveEarlier'), j > 0 ? () => _shiftMove(d.id, j, -1) : null),
              _arrow(p, 'plan-down-$i-$j', Icons.arrow_downward, t('today.moveLater'), j < ids.length - 1 ? () => _shiftMove(d.id, j, 1) : null),
              _cardIcon(p, 'plan-edit-$i-$j', 'edit', t('today.edit'), () => _editMove(d.id, j)),
              _cardIcon(p, 'plan-rm-move-$i-$j', 'trash', t('today.remove'), () => _removeMove(d.id, j)),
            ],
          ),
        ),
    ];
  }

  Widget _dayRow(Pal p, int i, PlanDay d) {
    final open = _openId == d.id;
    final n = _ids(d).length;
    void toggle() => setState(() => _openId = open ? null : d.id);
    return Container(
      key: ValueKey('plan-day-$i'),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // The day's label, then its move count; a tap opens or closes it.
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: open,
                  child: Pressable(
                    key: ValueKey('plan-kind-$i'),
                    onTap: toggle,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(planDayLabel(d, _plan).toUpperCase(),
                                key: ValueKey('plan-label-$i'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: display(15, p.ink).copyWith(height: 1.3)),
                          ),
                          const SizedBox(width: 8),
                          Flexible(child: Text(n == 1 ? t('summary.planMove1') : t('summary.planMoves', {'n': n}),
                              key: ValueKey('plan-count-$i'), maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(12, p.inkSoft))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _arrow(p, 'plan-day-up-$i', Icons.arrow_upward, t('today.moveEarlier'), i > 0 ? () => _shiftDay(i, -1) : null),
              _arrow(p, 'plan-day-down-$i', Icons.arrow_downward, t('today.moveLater'), i < _days.length - 1 ? () => _shiftDay(i, 1) : null),
              _cardIcon(p, 'plan-day-edit-$i', open ? 'check' : 'edit', open ? t('chalk.done') : t('today.edit'), toggle),
              _cardIcon(p, 'plan-remove-$i', 'trash', t('summary.planRemove'), () => _remove(d)),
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
                    selected: k == d.kind,
                    onTap: () => _setKind(d, k),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (n > 0) ...[
              Shout(t('plan.moves'), color: p.inkSoft, size: 12),
              const SizedBox(height: 4),
              ..._moveRows(p, i, d),
            ],
            if (n < maxDayMoves)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 6, bottom: 4),
                child: _Chip(
                  key: ValueKey('plan-add-move-$i'),
                  label: t('today.openChalk'),
                  color: p.orange,
                  wide: true,
                  onTap: () => _openChalk(d.id),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// A chip button with a tap target of at least 44 dp.
class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.color, required this.onTap, this.wide = false, this.compact = false, this.fit = false, this.selected});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool wide;

  /// Smaller text and padding (the kind picker): the chips share a line.
  final bool compact;

  /// For screen readers: a kind chip that is picked.
  final bool? selected;

  /// The label shrinks to fit a narrow place (PASTE MY LIST in the title row).
  final bool fit;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          width: wide ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
          alignment: wide ? Alignment.center : null,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: p.ink, width: 3),
            boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
          ),
          child: _fitted(
            fit,
            Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            // Line height room: an accent (Â, Î) must not touch the line above.
            style: display(compact ? 12 : 14, buttonText(p, color)).copyWith(letterSpacing: compact ? 0.5 : 1, height: 1.3),
          ),
        ),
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

  /// USE THIS PLAN (D146): the shared confirm dialog asks every time (also
  /// with an empty plan). No: this sheet stays open and nothing changes.
  Future<void> _use(List<PlanDay> days) async {
    final ok = await confirmRemove(context,
        title: t('summary.planReplace'),
        detail: t('summary.planReplaceDetail'),
        yes: t('summary.planReplaceYes'),
        keep: t('summary.planReplaceNo'),
        keyPrefix: 'plan-confirm');
    if (!ok || !mounted) return;
    Navigator.pop(context, days);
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
    // The big-sheet height (never past the screen above the keyboard); the
    // whole sheet scrolls as one, above the keyboard.
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        key: const ValueKey('paste-sheet'),
        height: math.min(mq.size.height * kChalkSheetFraction, mq.size.height - keyboard - mq.padding.top),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('paste-scroll'),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                  Column(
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
                const SizedBox(height: 6),
                Column(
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
                        onTap: () => _use(days),
                        child: Text(t('summary.planUse'), textAlign: TextAlign.center),
                      ),
                    ],
                    const SizedBox(height: 10),
                    BrutalButton(
                      key: const ValueKey('paste-back'),
                      color: p.violet,
                      onTap: () => Navigator.pop(context),
                      child: Text(t('nav.back'), textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ],
            ),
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

/// [child], shrunk to fit when [fit].
Widget _fitted(bool fit, Widget child) => fit ? FittedBox(fit: BoxFit.scaleDown, child: child) : child;
