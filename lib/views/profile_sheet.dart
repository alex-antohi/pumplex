// The profile as a bottom sheet (ticket 09): the tabs BODY | CLASS | AREA |
// WORKOUTS under the sheet's arrow strip, 82% of the screen like CHALK. It
// keeps its own state (the tab, the open workout, the head editor and the
// draft of the lifter) and saves every change at once. Home stays under it.

import 'package:flutter/material.dart';

import '../game/content.dart';
import '../game/model.dart';
import '../pumplex.dart';
import '../store.dart';
import 'head_editor.dart';
import 'ink_row.dart';
import 'lifter_editor.dart';

/// Opens the profile sheet on tab [prop] (0 BODY, 1 CLASS, 2 AREA, 3 WORKOUTS).
Future<void> showProfileSheet(BuildContext context, LogStore store, {int prop = 0}) =>
    showBrutalSheet<void>(context, (_) => ProfileSheet(store: store, prop: prop), shellFraction: kChalkSheetFraction);

class ProfileSheet extends StatefulWidget {
  const ProfileSheet({super.key, required this.store, this.prop = 0});

  final LogStore store;
  final int prop;

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<ProfileSheet> {
  LogStore get _store => widget.store;

  late int _prop = widget.prop;

  /// The past workout open in full on WORKOUTS (null: the list).
  String? _sessionId;

  /// The head editor is open.
  bool _head = false;

  late Character _char;
  late String _classId, _areaId;

  @override
  void initState() {
    super.initState();
    final p = _store.profile;
    _char = p?.character ?? const Character();
    _classId = classById(p?.classId).id;
    _areaId = p == null ? startArea.id : areaById(p.areaId).id;
    _store.addListener(_onStore);
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  /// Saves the draft as the profile (every change saves).
  void _saveDraft() => _store.setProfile(Profile(
        character: _char,
        classId: _classId,
        difficultyId: _store.profile?.difficultyId ?? 'sweat', // does nothing
        areaId: _areaId,
      ));

  Session? get _sessionDetail => _sessionId == null ? null : _store.sessionById(_sessionId!);

  bool get _canPop => !_head && _sessionDetail == null;

  /// The phone's back: a workout → the list; an open head part → the whole
  /// head → BODY. Else the sheet closes.
  void _back() {
    if (_sessionDetail != null) {
      setState(() => _sessionId = null);
    } else if (_head) {
      if (!HeadEditor.back()) setState(() => _head = false);
    }
  }

  Widget _editor(double inset, int prop) => LifterEditor(
        prop: prop,
        inset: inset,
        character: _char,
        classId: _classId,
        areaId: _areaId,
        headOpen: _head,
        onCharacter: (c) => setState(() => _char = c),
        onSave: _saveDraft,
        onHead: (open) => setState(() => _head = open),
        onClass: (id) {
          setState(() => _classId = id);
          _saveDraft();
        },
        onArea: (id) {
          setState(() => _areaId = id);
          _saveDraft();
        },
        openAreas: _store.openAreaIds,
        inkRow: InkRow(
          level: _store.highestLevel, // the Highest level opens the colours
          ink: _store.profile?.ink ?? 'natural',
          areaId: _areaId,
          onPick: _store.setInk,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * kChalkSheetFraction,
        child: ProfilePage(
          store: _store,
          detail: _sessionDetail,
          onOpenSession: (i) => setState(() => _sessionId = _store.history[i].id),
          prop: _prop,
          // A tab change shows the tab's page: a tap on WORKOUTS with a
          // workout open shows the list.
          onProp: (i) => setState(() {
            _prop = i;
            _head = false;
            _sessionId = null;
          }),
          inset: inset,
          editor: (i) => _editor(inset, i),
        ),
      ),
    );
  }
}
