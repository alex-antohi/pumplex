import 'dart:convert';
import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dates.dart';
import 'files.dart';
import 'game/content.dart';
import 'game/exercises.dart';
import 'game/model.dart';
import 'game/plan.dart';
import 'game/rules.dart';
import 'i18n.dart';
import 'pumplex.dart';
import 'store.dart';
import 'views/area_life.dart';
import 'views/ink_row.dart';
import 'views/intro.dart';
import 'views/lifter_editor.dart';
import 'views/profile.dart';
import 'views/plan_sheet.dart';
import 'views/quest_done.dart';
import 'views/scene.dart';
import 'views/head_editor.dart';
import 'views/setup.dart';
import 'views/sprite.dart';
import 'views/stage.dart';
import 'views/workout.dart';
import 'views/workout_layout.dart';

export 'views/stage.dart' show Scene, stageRect;

/// The phone's bars are hidden (D81): immersive sticky, so a swipe from an
/// edge shows them for a moment and the back gesture still works. Both the
/// navigation bar and the status bar go (Android has no sticky mode for one
/// bar only). Set at start and again on every resume.
void hideSystemBars() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  hideSystemBars();
  final prefs = await SharedPreferences.getInstance();
  await I18n.instance.load(prefs);
  exerciseCatalog = await ExerciseCatalog.load();
  runApp(GymApp(store: LogStore(prefs)));
}

class GymApp extends StatelessWidget {
  const GymApp({super.key, required this.store});

  final LogStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PUMPLEX',
      debugShowCheckedModeBanner: false,
      theme: pumplexTheme(Brightness.light),
      darkTheme: pumplexTheme(Brightness.dark),
      home: GameShell(store: store),
    );
  }
}

/// The whole app is this one screen. Views change with a camera move
/// (SceneSwitcher) and the character moves with them. No routes are pushed,
/// so nothing ever flashes blank.
class GameShell extends StatefulWidget {
  const GameShell({super.key, required this.store});

  final LogStore store;

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  LogStore get _store => widget.store;

  late Scene _scene = _openingScene;
  Motion _motion = Motion.zoomIn;

  /// The upgrade scene while old data is on the phone, else [_startScene].
  Scene get _openingScene => _store.hasOldData ? Scene.migrate : _startScene;

  Scene get _startScene => _store.profile == null ? Scene.create : Scene.workout;

  // Setup draft (the profile is only saved on LET'S GO).
  late Character _char;
  late String _classId, _difficultyId, _areaId;
  bool _editing = false;
  bool _areaPicked = false;

  late final AppLifecycleListener _life;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _resetDraft();
    _life = AppLifecycleListener(onResume: () {
      hideSystemBars(); // the phone may show its bars again while away (D81)
      _onStore(); // the open session stays open on a new day (D150); HOME texts may change
      _maybeRecap();
    });
    _store.addListener(_onStore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onStore();
      _maybeRecap();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    for (final image in spriteImages(_store.profile?.character ?? const Character(), _store.profile?.classId ?? _classId)) {
      precacheImage(image, context);
    }
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    _life.dispose();
    super.dispose();
  }

  void _resetDraft() {
    final p = _store.profile;
    _char = p?.character ?? const Character();
    _classId = classById(p?.classId).id;
    _difficultyId = difficulties[difficultyIndex(p?.difficultyId)].id;
    _areaId = p == null ? defaultAreaFor(_classId).id : areaById(p.areaId).id;
    _areaPicked = p != null;
  }

  /// The one-time migration: backup file first, or nothing changes.
  Future<void> _upgrade() async {
    bool saved;
    try {
      saved = await saveTextFile(
        name: 'pumplex_old_data_${dateKey(DateTime.now())}.json',
        mime: 'application/json',
        content: _store.oldBackupJson(),
      );
    } on PlatformException catch (e) {
      if (mounted) _snack(t('migrate.saveFailed', {'error': e.message}));
      return;
    }
    if (!mounted) return;
    if (!saved) {
      _snack(t('migrate.noBackup'));
      return;
    }
    await _store.migrateOld();
    if (mounted) _go(_startScene);
  }

  /// SAVE BACKUP: the backup file (every key of docs/data-schema.md §4).
  Future<void> _saveBackup() async {
    try {
      final saved = await saveTextFile(
        name: 'pumplex_backup_${dateKey(DateTime.now())}.json',
        mime: 'application/json',
        content: _store.backupJson(),
      );
      if (mounted) _snack(t(saved ? 'backup.saved' : 'backup.notSaved'));
    } on PlatformException catch (e) {
      if (mounted) _snack(t('backup.saveFailed', {'error': e.message}));
    }
  }

  /// LOAD BACKUP: a confirm, then [LogStore.importBackup] replaces the data
  /// (only sessions and XP for a file with no profile).
  Future<void> _loadBackup() async {
    String? raw;
    try {
      raw = await openTextFile();
    } on PlatformException catch (e) {
      if (mounted) _snack(t('backup.loadFailed', {'error': e.message}));
      return;
    }
    if (!mounted) return;
    if (raw == null) {
      _snack(t('backup.noFile'));
      return;
    }
    Object? data;
    try {
      data = jsonDecode(raw.startsWith(bom) ? raw.substring(1) : raw);
    } on FormatException {
      data = null;
    }
    if (data is! Map || data['app'] != 'pumplex' || !LogStore.backupVersions.contains(data['version'])) {
      _snack(t('backup.notBackup'));
      return;
    }
    // The original app's own file (version 2 with its logs): load the file
    // that tools/import_original.mjs made from it instead.
    if (data['version'] == 2 && data.containsKey('logs')) {
      _snack(t('backup.original'));
      return;
    }
    final ok = await confirmReplaceBackup(context, keepsProfile: LogStore.backupKeepsProfile(data));
    if (ok != true || !mounted) return;
    try {
      await _store.importBackup(jsonEncode(data));
    } catch (e) {
      if (mounted) _snack(t('backup.loadFailed', {'error': e is FormatException ? e.message : '$e'}));
      return;
    }
    if (!mounted) return;
    _snack(t('backup.loaded'));
    setState(() {
      _resetDraft();
      _sessionId = null;
    });
    if (_store.profile == null) _go(_startScene);
  }

  /// DELETE CHARACTER (D139): asks first, then wipes everything and opens
  /// the setup, like a new install.
  Future<void> _deleteCharacter() async {
    final ok = await confirmRemove(context,
        title: t('profile.deleteTitle'),
        detail: t('profile.deleteDetail'),
        yes: t('profile.deleteYes'),
        keep: t('today.removeKeep'),
        keyPrefix: 'delete-character');
    if (!ok || !mounted) return;
    await _store.deleteEverything();
    if (!mounted) return;
    setState(() {
      _resetDraft();
      _sessionId = null;
    });
    _go(_startScene);
  }

  /// The creator's head looks are open (the camera is on the head).
  bool _head = false;

  /// The lifter profile is open: the workout is minimised (D59).
  bool _lifter = false;

  /// Which part of the lifter profile has the space (D62): lifter = the
  /// editor (the last session is a tile beside the arena); sessions = the
  /// sessions card (the lifter is a tile). none = the profile is closed.
  _Focus _focus = _Focus.none;

  /// The property the lifter editor shows, in [lifterProps]: 0 body, 1 class
  /// and difficulty, 2 area (the setup screens, D60). Swipe up for the next,
  /// down for the one before, round and round (D62, D63).
  int _prop = 0;

  /// The id of the session SESSION DETAIL shows (D150; null: the newest).
  String? _sessionId;

  /// Opens the lifter profile: the workout shrinks (D59).
  void _openLifter({int prop = 0}) => setState(() {
        _resetDraft();
        _lifter = true;
        _focus = _Focus.lifter;
        _prop = prop;
        _sessionId = null;
        _head = false;
      });

  /// Back to the full-screen workout.
  void _closeLifter() => setState(() {
        _lifter = false;
        _focus = _Focus.none;
        _head = false;
      });

  /// Saves the draft as the profile (the lifter editor saves every change).
  void _saveDraft() => _store.setProfile(Profile(
        character: _char,
        classId: _classId,
        difficultyId: _difficultyId,
        areaId: _areaId,
      ));

  /// The minimised workout at the top left, in a view of [size]: a square,
  /// the arena only (D61). Tile [i] of the top row: 0 the arena, 1 the
  /// lifter card, 2 the last session.
  static Rect _tileRect(Size size, int i) {
    final side = (size.width - 16 - 22 - 2 * 10) / 3;
    return Rect.fromLTWH(16 + i * (side + 10), 10, side, side);
  }

  /// The lifter editor (D60) for property [prop]: every change saves.
  Widget _editor(double inset, int prop) => LifterEditor(
        prop: prop,
        inset: inset,
        character: _char,
        classId: _classId,
        difficultyId: _difficultyId,
        areaId: _areaId,
        headOpen: _head,
        onCharacter: (c) => setState(() => _char = c),
        onSave: _saveDraft,
        onDelete: _deleteCharacter,
        onHead: (open) => setState(() => _head = open),
        onClass: (id) {
          setState(() => _classId = id);
          _saveDraft();
        },
        onDifficulty: (id) {
          setState(() => _difficultyId = id);
          _saveDraft();
        },
        onArea: (id) {
          setState(() => _areaId = id);
          _saveDraft();
        },
        inkRow: InkRow(
          level: levelFor(_store.totalXp).level,
          ink: _store.profile?.ink ?? 'natural',
          areaId: _areaId,
          onPick: _store.setInk,
        ),
      );

  /// The day open in full in the past sessions (D59), else null.
  Session? get _sessionDetail {
    if (_focus != _Focus.session) return null;
    final all = _store.history;
    return all.isEmpty ? null : _store.sessionById(_sessionId ?? '') ?? all.first;
  }

  /// The past sessions (the list or a day) have the space.
  bool get _inSessions => _lifter && (_focus == _Focus.sessions || _focus == _Focus.session);

  /// One level up in the lifter profile (D105): the day → the list → the
  /// editor; the head panel → the editor; the editor → the workout.
  void _profileBack() {
    if (!_lifter) return;
    if (_inSessions) {
      setState(() => _focus = _focus == _Focus.session ? _Focus.sessions : _Focus.lifter);
    } else if (_head) {
      // An open part first goes back to the whole lifter (D175).
      if (!HeadEditor.back()) setState(() => _head = false);
    } else {
      _closeLifter();
    }
  }

  /// Under the minimised workout (D62).
  Widget _lifterPanel(double inset) => LifterPanel(
        store: _store,
        sessions: _focus == _Focus.sessions || _focus == _Focus.session,
        detail: _sessionDetail,
        onOpenSession: (i) => setState(() {
          _sessionId = _store.history[i].id;
          _focus = _Focus.session;
        }),
        prop: _prop,
        onProp: (i) => setState(() {
          _prop = i;
          _head = false;
        }),
        inset: inset,
        editor: (i) => _editor(inset, i),
      );

  void _go(Scene to, [Motion motion = Motion.zoomIn]) {
    if (to == _scene) return;
    _dropQuestSheet(); // the card is gone: no sheet after it
    setState(() {
      _head = false;
      _lifter = false;
      _focus = _Focus.none;
      _scene = to;
      _motion = motion;
      _intro = null;
    });
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 4)));

  // ------------------------------------------------------------------ setup

  void _finishSetup(Plan? own, [Plan? built]) {
    _saveDraft();
    final first = !_editing;
    _editing = false;
    if (first) {
      // BUILD ME ONE: the starter cycle of the class and mode; else the lifter's own plan.
      // BUILD ME ONE opened the plan sheet (D141): its plan, as edited there.
      final plan = own ?? built ?? Plan(starterCycle(_classId, difficultyIndex(_difficultyId), fits: _store.fitsMyGear));
      _store.setPlan(plan.days.isEmpty ? null : plan);
      _store.setPlanAsked();
      // No workout starts and nothing is picked (D147): HOME shows NEXT UP,
      // or the NO PLAN card when the plan has no moves.
    }
    _go(Scene.workout);
    if (first) {
      celebratePr(
        context,
        id: 'welcome-${DateTime.now().microsecondsSinceEpoch}',
        title: t('burst.go'),
      );
    }
  }

  void _pickClass(String id) {
    setState(() {
      _classId = id;
      // The class picks the default area, until the player picks one.
      if (!_areaPicked) _areaId = defaultAreaFor(id).id;
    });
    // No freeze-frame intro card on the class carousel (D46).
  }

  /// The difficulty slider on the class step (D47): no freeze-frame card.
  void _pickDifficulty(String id) => setState(() => _difficultyId = id);

  // ---------------------------------------------------------------- workout

  void _addSet(String id) {
    final before = levelFor(_store.totalXp).level;
    _store.addSet(id);
    final crit = _store.lastSetCritical(id);
    if (crit) {
      HapticFeedback.heavyImpact();
    }
    final after = levelFor(_store.totalXp).level;
    if (after > before) {
      HapticFeedback.heavyImpact();
      final newInk = inkAtLevel(after);
      final inkLine = newInk == null ? null : t('level.newInk', {'ink': t('ink.$newInk')});
      final titleLine = isTitleLevel(after) ? t('level.newTitle', {'title': levelTitle(after).toUpperCase()}) : null;
      _showIntro((
        title: t('level.up', {'n': after}),
        subtitle: [titleLine, inkLine].whereType<String>().isNotEmpty
            ? [titleLine, inkLine].whereType<String>().join('\n')
            : levelUpLines[after % 5],
        color: Pal.of(context).pink,
      ), hold: inkLine == null ? null : const Duration(seconds: 4), seeInk: inkLine != null);
    }
    setState(() {});
  }

  void _removeSet(String id) => _store.removeSet(id);

  // ------------------------------------------------------- freeze-frame card

  IntroSpec? _intro;
  int _introRun = 0; // a new pick restarts the card

  Duration _introHold = introHold;

  /// The card has the SEE IT button (D110): it opens the AREA property.
  bool _introSeeInk = false;

  void _showIntro(IntroSpec spec, {Duration? hold, bool seeInk = false}) => setState(() {
        _intro = spec;
        _introSeeInk = seeInk;
        _introHold = hold ?? (spec.subtitle.isEmpty ? introHold : const Duration(milliseconds: 2600));
        _introRun++;
      });

  /// The recap card (D97): once per past day, on start and on resume.
  void _maybeRecap() {
    if (!mounted || _scene != Scene.workout || _intro != null) return;
    final s = _store.recapSession;
    if (s == null) return;
    _store.setRecapSeen(s.id);
    var line = t('recap.line', {'sets': s.totalSets, 'xp': sessionXp(_store, s)});
    var crit = 0;
    final seen = <String, int>{};
    for (final e in s.exercises) {
      final g = exerciseCatalog.groupKeyOf(e.exerciseId);
      for (var i = 0; i < e.sets; i++) {
        final n = seen[g] = (seen[g] ?? 0) + 1;
        if (n <= xpSetsPerExercise && isCritical(s.id, g, n)) crit++;
      }
    }
    if (crit > 0) line += t('recap.crit', {'n': crit});
    _showIntro((title: t('recap.title'), subtitle: line, color: Pal.of(context).lime),
        hold: const Duration(seconds: 4));
  }

  /// FINISH (D151): the shared confirm dialog first. Yes with a set: the
  /// card, a heavy haptic and a short shake; after the card, the KEEP /
  /// SAVE AS sheet, then the session becomes a past session. Yes with no
  /// set: nothing is saved and HOME shows. No XP (D4).
  int _shakeRun = 0;
  bool _questSheetNext = false;

  Future<void> _completeQuest() async {
    if (!mounted || _questSheetNext) return;
    final open = _store.openSession;
    if (open == null) return;
    final ok = await confirmRemove(
      context,
      title: t('questDone.finishTitle'),
      detail: open.totalSets == 0 ? t('questDone.finishEmpty') : null,
      yes: t('questDone.button'),
      keep: t('nav.back'),
      keyPrefix: 'finish',
    );
    if (!ok || !mounted) return;
    final s = _store.openSession;
    if (s == null) return;
    if (s.totalSets == 0) {
      _store.finishWorkout(); // nothing is saved (Q35)
      return;
    }
    HapticFeedback.heavyImpact();
    final p = Pal.of(context);
    final line = t('recap.line', {'sets': s.totalSets, 'xp': sessionXp(_store, s)});
    _showIntro((
      title: t('questDone.title'),
      subtitle: line,
      color: _store.allTodayCardsHaveSets ? p.lime : p.orange,
    ), hold: const Duration(seconds: 3));
    _questSheetNext = true;
    setState(() => _shakeRun++);
  }

  /// Closes the card. The KEEP / SAVE sheet waits for the last card: when
  /// a level-up card took the place of the quest card, it shows after that
  /// one. Not with an empty Today.
  /// After the KEEP / SAVE sheet the session becomes a past session (D150):
  /// HOME, NOT STARTED, with no WORKOUT DONE tag (D156).
  Future<void> _introClosed() async {
    if (!mounted) return;
    final sheet = _questSheetNext;
    setState(() => _intro = null);
    if (!sheet) return;
    if (_store.todayIds.isNotEmpty) await showQuestDoneSheet(context, _store);
    _questSheetNext = false;
    _store.finishWorkout();
  }

  /// The FINISH card is dropped before its sheet (SEE IT, another scene):
  /// the session still becomes a past session.
  void _dropQuestSheet() {
    if (!_questSheetNext) return;
    _questSheetNext = false;
    _store.finishWorkout();
  }

  Widget _introCard() => IntroCard(
        key: ValueKey(_introRun),
        spec: _intro!,
        hold: _introHold,
        onDone: _introClosed,
        actionLabel: _introSeeInk ? t('level.see') : null,
        onAction: _introSeeInk
            ? () {
                // SEE IT leaves the workout: the KEEP / SAVE sheet is dropped.
                _dropQuestSheet();
                setState(() => _intro = null);
                _openLifter(prop: lifterProps.indexOf(Scene.area));
              }
            : null,
      );

  // ------------------------------------------------------------------ build

  String get _info {
    final l = levelFor(_store.totalXp).level;
    return switch (_scene) {
      Scene.migrate => t('bar.migrate'),
      Scene.create => t('bar.create'),
      Scene.classSelect => t('bar.class'),
      Scene.area => t('bar.area'),
      Scene.summary => t('bar.summary'),
      Scene.workout => t('bar.workout', {'sets': tn('sets', _store.openSession?.totalSets ?? 0), 'level': l}),
    };
  }

  /// Android back: one step back in the flow, never out of the app mid-flow.
  Scene? get _backTo => switch (_scene) {
        Scene.migrate => null,
        Scene.create => _editing ? Scene.workout : null,
        Scene.classSelect => Scene.create,
        Scene.area => Scene.classSelect,
        Scene.summary => Scene.area,
        // The workout is home (D49): back leaves the app (or closes the
        // lifter profile first, D59).
        Scene.workout => null,
      };

  void _back() {
    if (_head) return setState(() => _head = false);
    final to = _backTo;
    if (to == null) return;
    if (_scene == Scene.create) _editing = false;
    _go(to, Motion.zoomOut);
  }

  Widget _view(Scene s, Rect stage) => switch (s) {
        Scene.migrate => MigrateView(
            stage: stage,
            oldWorkouts: _store.oldWorkoutCount,
            onUpgrade: _upgrade,
            onLater: () => _go(_startScene),
          ),
        Scene.create => CreateView(
            stage: stage,
            character: _char,
            classId: _classId,
            onCharacter: (c) => setState(() => _char = c),
            onNext: () => _go(_editing ? Scene.summary : Scene.classSelect),
            headOpen: _head,
            onHead: (open) => setState(() => _head = open),
          ),
        Scene.classSelect => ClassView(
            stage: stage,
            classId: _classId,
            difficultyId: _difficultyId,
            editing: _editing,
            onPick: _pickClass,
            onDifficulty: _pickDifficulty,
            onBack: _back,
            onNext: () => _go(_editing ? Scene.summary : Scene.area),
          ),
        Scene.area => AreaView(
            stage: stage,
            areaId: _areaId,
            classId: _classId,
            editing: _editing,
            onPick: (id) {
              // The lifter jumps out of the old area and lands in the new one.
              if (id != _areaId) LifterFx.jump.value++;
              setState(() {
                _areaId = id;
                _areaPicked = true;
              });
            },
            onBack: _back,
            onNext: () => _go(Scene.summary),
          ),
        Scene.summary => SummaryView(
            stage: stage,
            store: _store,
            classId: _classId,
            difficultyId: _difficultyId,
            areaId: _areaId,
            editing: _editing,
            onEdit: (step) => _go(lifterProps[step], Motion.zoomOut),
            onBack: _back,
            onGo: _finishSetup,
          ),
        Scene.workout => QuestShake(
            run: _shakeRun,
            child: WorkoutView(
              stage: stage,
              store: _store,
              onAdd: _addSet,
              onRemove: _removeSet,
              onBody: _openLifter,
              mini: _lifter,
              onCompleteQuest: _completeQuest,
              onEditPlan: (day) => editPlan(context, _store, openDay: day),
            ),
          ),
      };

  static bool _isSetupScene(Scene s) => s.index <= Scene.summary.index;

  bool get _inSetup => _isSetupScene(_scene);

  /// The scene and the one character, shared by every scene; [shrink]
  /// moves both into the minimised window (D61).
  Widget _world(Matrix4 shrink, Rect stage, Character char, String classId, double? pixelScale) => Stack(
        children: [
          Positioned.fill(
            child: Transform(
              transform: shrink,
              child: IgnorePointer(
                ignoring: _lifter,
                // The minimised workout is a picture: its controls are not
                // for screen readers either (D100).
                child: ExcludeSemantics(
                  excluding: _lifter,
                  child: SceneSwitcher(
                    scene: _scene,
                    motion: _motion,
                    child: _view(_scene, stage),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Transform(
              transform: shrink,
              child: Stack(
                children: [
                  AnimatedPositioned.fromRect(
                    rect: stage,
                    duration: const Duration(milliseconds: 560),
                    curve: Curves.easeInOutCubic,
                    child: IgnorePointer(
                      // Frozen in greyscale while the intro card shows.
                      child: Opacity(
                        // The head editor draws its own lifter (D174).
                        opacity: _scene == Scene.create && _head ? 0 : 1,
                        child: ColorFiltered(
                        colorFilter: _intro == null
                            ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                            : freezeFilter,
                        child: CharacterSprite(
                          character: char,
                          classId: classId,
                          // In an area scene the scene has its own ground.
                          pedestal: _scene != Scene.workout && _scene != Scene.area,
                          pixelScale: pixelScale,
                        ),
                      ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  // The phone's back button goes one level up in the lifter profile (D105,
  // [_profileBack]). On the workout and in the first setup it leaves the
  // app (D60).
  @override
  Widget build(BuildContext context) => PopScope(
        // The head editor takes the back first, in setup too (D175).
        canPop: !_lifter && !_head,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_head && !_lifter) {
            if (!HeadEditor.back()) setState(() => _head = false);
            return;
          }
          _profileBack();
        },
        child: _screen(context),
      );

  Widget _screen(BuildContext context) {
    final p = Pal.of(context);
    // In setup the character shows the draft; in play, the saved profile.
    final profile = _store.profile;
    final char = _inSetup || profile == null ? _char : profile.character;
    final classId = _inSetup || profile == null ? _classId : profile.classId;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DotBackground(
          child: Column(
            children: [
              _TopBar(
                info: _info,
                // On the workout (home) the bar shows the level and XP (D49).
                // Tap it for the lifter profile (D59).
                level: _scene == Scene.workout
                    ? _TopLevel(xp: _store.totalXp, onTap: _openLifter)
                    : null,
                title: _scene == Scene.workout ? levelTitle(levelFor(_store.totalXp).level) : null,
              ),
              Container(height: 6, color: p.violet),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final inset = MediaQuery.paddingOf(context).bottom;
                  final stage = stageRect(_scene, box.biggest, bottomInset: inset);
                  final full = Offset.zero & box.biggest;
                  final mini = _tileRect(box.biggest, 0);
                  // The arena (a square of the workout) lands on the mini window.
                  final arena = workoutArena(box.biggest, inset);
                  final k = mini.width / arena.width;
                  final tiles = _focus != _Focus.none;
                  // The lifter profile (D59): the workout and the lifter shrink
                  // into a window at the top left; the profile shows under it.
                  return TweenAnimationBuilder<double>(
                    tween: Tween(end: _lifter && _scene == Scene.workout ? 1 : 0),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeInOutCubic,
                    builder: (context, t, _) {
                      final s = 1 + (k - 1) * t;
                      final shrink = Matrix4.translationValues(
                        (mini.left - arena.left * k) * t,
                        (mini.top - arena.top * k) * t,
                        0,
                      ).multiplied(Matrix4.diagonal3Values(s, s, 1));
                      final window = Rect.lerp(full, mini, t)!;
                      return Stack(
                        children: [
                          if (t > 0)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: mini.bottom + 14,
                              bottom: 0,
                              child: Opacity(
                                opacity: t,
                                child: IgnorePointer(
                                  ignoring: !_lifter,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    layoutBuilder: (current, previous) => Stack(
                                      alignment: Alignment.topCenter,
                                      children: [...previous, ?current],
                                    ),
                                    child: KeyedSubtree(
                                      key: ValueKey(_focus),
                                      child: _lifterPanel(inset),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // The minimised workout is a card (D75): its hard
                          // shadow, behind the window.
                          if (t > 0)
                            Positioned.fromRect(
                              rect: window.inflate(2).shift(const Offset(5, 5)),
                              child: ColoredBox(color: p.pink.withValues(alpha: t)),
                            ),
                          Positioned.fill(
                            child: ClipRect(
                              clipper: _WindowClip(window),
                              child: _world(shrink, stage, char, classId, _scene == Scene.area ? areaLayout(box.biggest, inset).scale : null),
                            ),
                          ),
                          // Beside the arena (D62): the part that gave up its
                          // space, as a tile. Tap it to give it the space back.
                          if (t > 0 && tiles)
                            Positioned.fromRect(
                              rect: _tileRect(box.biggest, 1),
                              child: Opacity(
                                opacity: t,
                                child: _focus == _Focus.lifter
                                    ? SessionTile(
                                        store: _store,
                                        onTap: () => setState(() => _focus = _Focus.sessions),
                                      )
                                    : LifterTile(store: _store, onTap: () => setState(() => _focus = _Focus.lifter)),
                              ),
                            ),
                          // The free tile space right of the last session:
                          // SAVE BACKUP and LOAD BACKUP.
                          if (t > 0 && _focus == _Focus.lifter)
                            Positioned.fromRect(
                              rect: _tileRect(box.biggest, 2),
                              child: Opacity(
                                opacity: t,
                                child: BackupButtons(onSave: _saveBackup, onLoad: _loadBackup),
                              ),
                            ),
                          // The same free space in the past sessions: BACK,
                          // one level up (the day, the list, the editor).
                          if (t > 0 && _inSessions)
                            Positioned.fromRect(
                              rect: _tileRect(box.biggest, 2),
                              child: Opacity(
                                opacity: t,
                                child: SessionsBack(
                                  buttonKey: ValueKey(_focus == _Focus.session ? 'session-detail-back' : 'sessions-back'),
                                  onTap: _profileBack,
                                ),
                              ),
                            ),
                          // The minimised workout window: tap it to go back.
                          if (t > 0)
                            Positioned.fromRect(
                              rect: window.inflate(2),
                              child: MiniWorkoutFrame(t: t, onTap: _lifter ? _closeLifter : null),
                            ),
                          // Freeze-frame intro card: level-ups, over the whole view.
                          if (_intro != null) Positioned.fill(child: _introCard()),
                        ],
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.info, this.level, this.title});

  /// The level title (D96), right of the logo. Null = none (setup scenes).
  final String? title;

  final String info;

  /// Shown in place of [info] (the workout's level and XP bar).
  final Widget? level;

  /// The one centre camera hole at the top, if the phone has exactly that:
  /// narrow, and with room for the content on both sides. Null otherwise.
  static Rect? _hole(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cuts = MediaQuery.displayFeaturesOf(context).where((f) => f.type == DisplayFeatureType.cutout).toList();
    if (cuts.length != 1) return null;
    // The docs say logical pixels, but some engines report physical ones. A
    // hole cannot reach past the right edge in dp, so scale those down.
    var r = cuts.single.bounds;
    if (r.right > w) {
      final k = MediaQuery.devicePixelRatioOf(context);
      r = Rect.fromLTRB(r.left / k, r.top / k, r.right / k, r.bottom / k);
    }
    if (r.top > 0 || r.width >= w / 3 || r.left < 120 || w - r.right < 120) return null;
    return r;
  }

  /// With a centre hole the content sits in the inset height: the logo and
  /// the title left of the hole, the level (or info) right of it.
  Widget _holeBar(BuildContext context, Rect hole) {
    final p = Pal.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final left = hole.left - 8 - 14; // the left part, inside the 14 dp padding
    final gap = hole.width + 16;
    return Container(
      constraints: BoxConstraints(minHeight: hole.bottom + 2),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border(bottom: BorderSide(color: p.ink, width: 5)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 2, 2, 6),
      child: SizedBox(
        height: 44,
        width: w - 16,
        child: Row(
          children: [
            SizedBox(
              width: left,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const MegaText('PUMPLEX', size: 30),
                  if (title != null)
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => box.maxWidth < 40
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  title!.toUpperCase(),
                                  key: const ValueKey('top-title'),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: mono(11, p.ink),
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: level ??
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(info, maxLines: 1, softWrap: false, style: mono(12.5, p.ink)),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hole = _hole(context);
    final mq = MediaQuery.of(context);
    // The bar has fixed heights: its text grows to 1.3 times at most.
    Widget capped(Widget w) =>
        MediaQuery(data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)), child: w);
    if (hole != null) return capped(Builder(builder: (context) => _holeBar(context, hole)));
    final p = Pal.of(context);
    return capped(Container(
      decoration: BoxDecoration(
        color: p.panel,
        border: Border(bottom: BorderSide(color: p.ink, width: 5)),
      ),
      // The bar colour fills the top inset (cut-out); the content starts
      // below it, with only 2 dp of its own top padding.
      padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 2, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const MegaText('PUMPLEX', size: 30), // no ™ (D75)
                    // The level title (D96) sits right of the logo, so the
                    // XP bar under it keeps its whole width.
                    if (title != null)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 10, bottom: 2),
                          child: Text(
                            title!.toUpperCase(),
                            key: const ValueKey('top-title'),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mono(11, p.ink),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                // Always one line (shrinks instead of wrapping), cross-fades
                // when the scene changes.
                SizedBox(
                  height: 18,
                  width: double.infinity,
                  child: level ?? AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, if (current != null) current],
                    ),
                    child: FittedBox(
                      key: ValueKey(info),
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(info, maxLines: 1, softWrap: false, style: mono(12.5, p.ink)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12, height: 48),
        ],
      ),
    ));
  }
}

/// The level and XP bar in the PUMPLEX bar on the workout (D49). Tap it to
/// open the profile.
class _TopLevel extends StatelessWidget {
  const _TopLevel({required this.xp, required this.onTap});

  final int xp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final l = levelFor(xp);
    return Pressable(
      shift: 2,
      key: const ValueKey('top-level'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // 44 dp tall when the bar gives room (centre-hole bar); 18 dp when the
      // bar's tight box says so.
      child: SizedBox(height: 44, child: Row(
        children: [
          Text(t('level.short', {'n': l.level}), style: display(16, p.accentText(p.pink))),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 12,
              decoration: BoxDecoration(color: kNight, border: Border.all(color: p.ink, width: 2)),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (l.into / l.need).clamp(0.0, 1.0),
                child: Container(color: p.lime),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('${l.into}/${l.need} XP', style: mono(11, p.ink)),
          const SizedBox(width: 4),
          PxIcon('next', size: 12, color: p.ink),
          const SizedBox(width: 4),
        ],
      )),
    );
  }
}

/// Clips to the minimised workout window while it shrinks (D61).
class _WindowClip extends CustomClipper<Rect> {
  _WindowClip(this.rect);

  final Rect rect;

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(_WindowClip old) => old.rect != rect;
}

/// Which part of the lifter profile has the space (D62): the editor, the
/// past-sessions list, or one day of it in full.
enum _Focus { none, lifter, sessions, session }
