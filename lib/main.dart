import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backup.dart';
import 'dates.dart';
import 'files.dart';
import 'game/area_art.dart';
import 'game/content.dart';
import 'game/exercises.dart';
import 'game/model.dart';
import 'game/plan.dart';
import 'game/reward_ladder.dart';
import 'game/rules.dart';
import 'i18n.dart';
import 'pumplex.dart';
import 'store.dart';
import 'views/area_life.dart';
import 'views/ink_row.dart';
import 'views/area_scene.dart' show burstTextMs;
import 'views/level_burst.dart';
import 'views/menu.dart';
import 'views/lifter_editor.dart';
import 'views/profile.dart';
import 'views/quest_done.dart';
import 'views/scene.dart';
import 'views/head_editor.dart';
import 'views/setup.dart';
import 'views/sprite.dart';
import 'views/stage.dart';
import 'views/workout.dart';
import 'sound.dart';

export 'views/stage.dart' show Scene, stageRect;

/// Right of the top bar's info line, so it does not touch the screen edge.
const _infoMargin = 12.0;

/// The phone's bars are hidden (D81): immersive sticky, so a swipe from an
/// edge shows them for a moment and the back gesture still works. Both the
/// navigation bar and the status bar go (Android has no sticky mode for one
/// bar only). Set at start and again on every resume.
void hideSystemBars() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

/// Portrait only (D438); the Android activity says so too.
Future<void> lockPortrait() => SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  hideSystemBars();
  await lockPortrait();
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
      theme: pumplexTheme(), // one dark theme on every phone setting (D526)
      home: GameShell(store: store),
    );
  }
}

/// How a save, load or delete handler ended (D592): the data work is done, or
/// the player (or a failure) cancelled it.
enum HandlerResult { done, cancelled }

/// The whole app is this one screen. Views change with a camera move
/// (SceneSwitcher) and the character moves with them. No routes are pushed,
/// so nothing ever flashes blank.
class GameShell extends StatefulWidget {
  const GameShell({super.key, required this.store});

  final LogStore store;

  @override
  State<GameShell> createState() => GameShellState();
}

class GameShellState extends State<GameShell> {
  LogStore get _store => widget.store;

  late Scene _scene = _startScene;
  Motion _motion = Motion.zoomIn;

  Scene get _startScene => _store.profile == null ? Scene.create : Scene.workout;

  // Setup draft (the profile is only saved on LET'S GO).
  late Character _char;
  late String _classId, _difficultyId, _areaId;

  late final AppLifecycleListener _life;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _resetDraft();
    _autoSave(); // at app open (D377, D430)
    _life = AppLifecycleListener(onResume: () {
      hideSystemBars(); // the phone may show its bars again while away (D81)
      _autoSave();
      _onStore(); // the open session stays open on a new day (D150); HOME texts may change
    });
    _store.addListener(_onStore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onStore();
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

  /// A forgotten workout is saved, and the Buddy says its result lines once.
  void _autoSave() {
    final s = _store.autoSave();
    if (s == null) return;
    _resultId = s.id;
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
  }

  /// SAVE BACKUP: the backup file (every key of docs/data-schema.md §4).
  /// The result line goes to [say] (default: the Home snack, D591). Returns
  /// done when the file is saved, cancelled when it is not (D592).
  Future<HandlerResult> saveBackup({void Function(String line)? say}) async {
    void out(String line) => (say ?? _snack)(line);
    try {
      final saved = await saveTextFile(
        name: 'pumplex_backup_${dateKey(DateTime.now())}.json',
        mime: 'application/json',
        content: _store.backupJson(),
      );
      if (mounted) out(t(saved ? 'backup.saved' : 'backup.notSaved'));
      return saved ? HandlerResult.done : HandlerResult.cancelled;
    } on PlatformException catch (e) {
      if (mounted) out(t('backup.saveFailed', {'error': e.message}));
      return HandlerResult.cancelled;
    }
  }

  /// LOAD BACKUP: the whole file is checked, then a confirm, then
  /// [LogStore.importBackup] replaces the data (D421). A failed load says its
  /// line to [say] (default: the Home snack, D591). Returns done when the data
  /// is replaced, cancelled for a failure, no file or a "no" (D592).
  ///
  /// [close] runs once the data is replaced, before Home shows it: the Menu
  /// closes itself there (D592).
  Future<HandlerResult> loadBackup({void Function(String line)? say, VoidCallback? close}) async {
    void out(String line) => (say ?? _snack)(line);
    String? raw;
    try {
      raw = await openTextFile();
    } on PlatformException catch (e) {
      if (mounted) out(t('backup.loadFailed', {'error': e.message}));
      return HandlerResult.cancelled;
    }
    if (!mounted) return HandlerResult.cancelled;
    if (raw == null) {
      out(t('backup.noFile'));
      return HandlerResult.cancelled;
    }
    if (readBackup(raw) == null) {
      out(t('backup.notBackup'));
      return HandlerResult.cancelled;
    }
    final ok = await confirmReplaceBackup(context);
    if (ok != true || !mounted) return HandlerResult.cancelled;
    try {
      await _store.importBackup(raw);
    } catch (e) {
      if (mounted) out(t('backup.loadFailed', {'error': '$e'}));
      return HandlerResult.cancelled;
    }
    if (!mounted) return HandlerResult.done;
    close?.call();
    _snack(t('backup.loaded'));
    setState(() {
      _resetDraft();
      _sessionId = null;
      _resultId = null;
    });
    if (_store.profile == null) _go(_startScene);
    return HandlerResult.done;
  }

  /// DELETE CHARACTER (D139): asks first, then wipes everything and opens
  /// the setup, like a new install. Returns done after the wipe, cancelled
  /// when the player keeps the data (D592). [close] runs after the wipe,
  /// before setup opens: the Menu closes itself there.
  Future<HandlerResult> deleteCharacter({VoidCallback? close}) async {
    final ok = await confirmRemove(context,
        title: t('profile.deleteTitle'),
        detail: t('profile.deleteDetail'),
        yes: t('profile.deleteYes'),
        keep: t('today.removeKeep'),
        keyPrefix: 'delete-character');
    if (!ok || !mounted) return HandlerResult.cancelled;
    await _store.deleteEverything();
    if (!mounted) return HandlerResult.done;
    close?.call();
    setState(() {
      _resetDraft();
      _sessionId = null;
      _resultId = null;
    });
    _go(_startScene);
    return HandlerResult.done;
  }

  /// The creator's head looks are open (the camera is on the head).
  bool _head = false;

  /// The profile is open, over the whole screen (D394).
  bool _lifter = false;

  /// The profile tab: 0 BODY, 1 CLASS, 2 AREA (the setup screens, D60),
  /// 3 WORKOUTS.
  int _prop = 0;

  /// The past workout open in full on WORKOUTS (null: the list).
  String? _sessionId;

  /// The workout just saved: the bubble holds its result lines until the next
  /// Buddy tap or set (D378, D430). Null: none.
  String? _resultId;

  /// Opens the profile on BODY (D394).
  void _openProfile() => setState(() {
        _level = null;
        _resetDraft();
        _lifter = true;
        _prop = 0;
        _sessionId = null;
        _head = false;
      });

  void _closeProfile() => setState(() {
        _lifter = false;
        _head = false;
      });

  /// Saves the draft as the profile (the lifter editor saves every change).
  void _saveDraft() => _store.setProfile(Profile(
        character: _char,
        classId: _classId,
        difficultyId: _difficultyId,
        areaId: _areaId,
      ));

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
          level: _store.highestLevel, // the Highest level opens the colours (D556)
          ink: _store.profile?.ink ?? 'natural',
          areaId: _areaId,
          onPick: _store.setInk,
        ),
      );

  /// The past workout open in full, else null (the list).
  Session? get _sessionDetail => _sessionId == null ? null : _store.sessionById(_sessionId!);

  /// BACK and the phone back (D397): the head editor → BODY, one workout →
  /// the list, any tab → the home. A tab change is not a back step.
  void _profileBack() {
    if (!_lifter) return;
    if (_sessionDetail != null) {
      setState(() => _sessionId = null);
    } else if (_head) {
      // An open part first goes back to the whole lifter (D213).
      if (!HeadEditor.back()) setState(() => _head = false);
    } else {
      _closeProfile();
    }
  }

  Widget _profile(double inset) => ProfilePage(
        store: _store,
        detail: _sessionDetail,
        onBack: _profileBack,
        onOpenSession: (i) => setState(() => _sessionId = _store.history[i].id),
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
    setState(() {
      _head = false;
      _lifter = false;
      _resultId = null;
      _scene = to;
      _motion = motion;
      _level = null;
    });
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 4)));

  // ------------------------------------------------------------------ setup

  /// Ends the LET'S GO!!! burst.
  VoidCallback? _welcomeOff;

  /// LET'S GO!!! (D402): the profile is saved and the first plan is built from
  /// the class gear, whole body and the mode's size and split. HOME opens on
  /// plan day 1.
  void _finishSetup() {
    _saveDraft();
    if (_store.plan == null) {
      _store.setPlan(Plan(buildPlan(classId: _classId, difficulty: _store.difficulty, fits: _store.fitsMyGear)));
    }
    _store.setPlanAsked();
    _go(Scene.workout);
    _welcomeOff = celebratePr(
      context,
      id: 'welcome-${DateTime.now().microsecondsSinceEpoch}',
      title: t('burst.go'),
    );
  }

  void _pickClass(String id) => setState(() {
        _classId = id;
        _areaId = defaultAreaFor(id).id; // the class's home area (D400)
      });
  // No freeze-frame intro card on the class carousel (D46).

  /// The mode slider on the class step (D47): no freeze-frame card.
  void _pickDifficulty(String id) => setState(() => _difficultyId = id);

  // ---------------------------------------------------------------- workout

  void _addSet(String id) {
    // LET'S GO!!! gives way to the set's own burst (D431).
    _welcomeOff?.call();
    _welcomeOff = null;
    _resultId = null;
    // The Highest level, not the level now: a level won back after removed
    // sets opens nothing new (D559).
    final before = _store.highestLevel;
    _store.addSet(id);
    // The haptic of the set (critical: heavy, D94) is the workout's: setHaptic.
    final after = _store.highestLevel;
    if (after > before) _levelUp(before, after);
    setState(() {});
  }

  void _removeSet(String id, int at) => _store.removeSet(id, at);

  // ------------------------------------------------------- the LEVEL burst

  /// The level-up that shows now (D411); null: none.
  ({int run, int level, List<String> lines, Duration delay})? _level;
  int _levelRun = 0;

  /// What the levels after [before] up to [after] opened: the new title and
  /// the new mark colour, else one level-up line.
  void _levelUp(int before, int after) {
    final reached = rungsBetween(before, after);
    final ink = reached.map((r) => r.inkId).nonNulls.lastOrNull;
    final opened = [
      if (reached.any((r) => r.titleNo != null)) t('level.newTitle', {'title': levelTitle(after)}),
      if (ink != null) t('level.newInk', {'ink': t('ink.$ink')}),
    ];
    final area = areaById(_store.profile?.areaId);
    _level = (
      run: ++_levelRun,
      level: after,
      lines: opened.isEmpty ? [levelUpLines[after % 5]] : opened,
      // After the set's own burst: FIRST SET!, then LEVEL (D431).
      delay: Duration(milliseconds: burstTextMs(areaArt[area.id]!)),
    );
  }

  Widget _levelBurst() {
    final up = _level!;
    return LevelBurst(
      key: ValueKey(up.run),
      title: t('level.up', {'n': up.level}),
      lines: up.lines,
      delay: up.delay,
      onShow: () {
        HapticFeedback.heavyImpact();
        Sfx.play('levelup');
      },
      onDone: () {
        if (mounted) setState(() => _level = null);
      },
    );
  }

  // D198: no LAST TIME recap card on start or resume.

  /// FINISH (D376): SAVE, DISCARD or KEEP GOING. SAVE: the session becomes
  /// a past one, with a heavy haptic and a short shake; HOME shows the next plan day and the bubble its result
  /// lines (D378). No XP (D4).
  int _shakeRun = 0;

  Future<void> _completeQuest() async {
    if (!mounted || !_store.started) return;
    final choice = await askFinish(context, sets: _store.openSession!.totalSets);
    final s = _store.openSession; // the auto-save may have closed it
    if (!mounted || choice == null || s == null) return;
    if (choice == FinishChoice.discard) {
      HapticFeedback.mediumImpact();
      _store.cancelWorkout();
      return;
    }
    if (!_store.finishWorkout() || !mounted) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _resultId = s.id;
      _shakeRun++;
    });
  }

  // ------------------------------------------------------------------ build

  String get _info {
    final l = levelFor(_store.totalXp).level;
    return switch (_scene) {
      Scene.create => t('bar.create'),
      Scene.classSelect => t('bar.class'),
      Scene.area => '', // the profile's AREA, never a scene of the shell
      Scene.workout => t('bar.workout', {'sets': tn('sets', _store.openSession?.totalSets ?? 0), 'level': l}),
    };
  }

  /// Android back: one step back in the flow, never out of the app mid-flow.
  Scene? get _backTo => switch (_scene) {
        Scene.classSelect => Scene.create,
        // The workout is home (D49): back leaves the app (or closes the
        // lifter profile first, D59).
        Scene.create || Scene.area || Scene.workout => null,
      };

  void _back() {
    if (_head) return setState(() => _head = false);
    final to = _backTo;
    if (to == null) return;
    _go(to, Motion.zoomOut);
  }

  Widget _view(Scene s, Rect stage) => switch (s) {
        Scene.create => CreateView(
            stage: stage,
            character: _char,
            classId: _classId,
            onCharacter: (c) => setState(() => _char = c),
            onNext: () => _go(Scene.classSelect),
            headOpen: _head,
            onHead: (open) => setState(() => _head = open),
          ),
        Scene.classSelect => ClassView(
            stage: stage,
            classId: _classId,
            difficultyId: _difficultyId,
            onPick: _pickClass,
            onDifficulty: _pickDifficulty,
            onBack: _back,
            onGo: _finishSetup,
          ),
        Scene.area => const SizedBox.shrink(),
        Scene.workout => QuestShake(
            run: _shakeRun,
            child: WorkoutView(
              stage: stage,
              store: _store,
              onAdd: _addSet,
              onRemove: _removeSet,
              onCompleteQuest: _completeQuest,
              resultId: _resultId,
              onResultSeen: () => setState(() => _resultId = null),
            ),
          ),
      };

  bool get _inSetup => _scene != Scene.workout;

  /// The scene and the one character, shared by every scene.
  Widget _world(Rect stage, Character char, String classId) => Stack(
        children: [
          Positioned.fill(
            child: SceneSwitcher(
              scene: _scene,
              motion: _motion,
              child: _view(_scene, stage),
            ),
          ),
          Positioned.fill(
            child: Stack(
              children: [
                AnimatedPositioned.fromRect(
                  rect: stage,
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeInOutCubic,
                  child: IgnorePointer(
                    child: Opacity(
                      // The head editor draws its own lifter (D212).
                      opacity: _scene == Scene.create && _head ? 0 : 1,
                      child: CharacterSprite(
                        character: char,
                        classId: classId,
                        pedestal: _scene != Scene.workout,
                        // The press plays on a press card of the workout (D225).
                        move: _scene == Scene.workout && !_lifter ? LifterFx.move : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  // The phone's back button goes one level up in the lifter profile (D105,
  // [_profileBack]). On the workout and on CHARACTER it leaves the app (D60);
  // on CLASS it is BACK (D400). The head panel of the first setup closes first
  // (app-flow §3.1).
  @override
  Widget build(BuildContext context) => PopScope(
        // The head editor takes the back first, in setup too (D213).
        canPop: !_lifter && !_head && _scene != Scene.classSelect,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_head && !_lifter) {
            if (!HeadEditor.back()) setState(() => _head = false);
            return;
          }
          if (_lifter) return _profileBack();
          _back();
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
                // Tap it for the profile (D394).
                level: _scene == Scene.workout
                    ? _TopLevel(xp: _store.totalXp, onTap: _openProfile)
                    : null,
                // The burger (D585) on Home only, before and during a workout
                // (D541); not on the profile. The level title left the bar (D586).
                onMenu: _scene == Scene.workout && !_lifter
                    ? () => showMenuSheet(context, [
                          settingsGroup(),
                          backupGroup(
                            save: (say, _) => saveBackup(say: say),
                            load: (say, close) => loadBackup(say: say, close: close),
                          ),
                          linksGroup(),
                          deleteGroup((_, close) => deleteCharacter(close: close)),
                        ])
                    : null,
              ),
              Container(height: 6, color: p.violet),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final inset = MediaQuery.paddingOf(context).bottom;
                  final stage = stageRect(_scene, box.biggest, bottomInset: inset, textScale: MediaQuery.textScalerOf(context).scale(1));
                  // The profile (D394) takes the whole view; the workout keeps
                  // its state behind it (the card in front, the day).
                  final open = _lifter && _scene == Scene.workout;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Visibility(
                          visible: !open,
                          maintainState: true,
                          child: _world(stage, char, classId),
                        ),
                      ),
                      if (open) Positioned.fill(child: _profile(inset)),
                      // The LEVEL burst (D411): in the world, under the bubble and over the
                      // card.
                      if (_level != null && _scene == Scene.workout && !_lifter)
                        Positioned(top: 130, left: 0, right: 0, child: _levelBurst()),
                    ],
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
  const _TopBar({required this.info, this.level, this.onMenu});

  /// Opens the Menu from the burger left of the logo (D585). Null = no
  /// burger (setup, the profile).
  final VoidCallback? onMenu;

  /// The bar's left padding: the burger's tap area starts near the edge so
  /// its icon lines up with the logo's old place.
  double get _left => onMenu == null ? 14 : 4;

  /// The burger (D585, D587): a bare menu icon in ink, 44 dp tap area.
  Widget _burger(BuildContext context) => Semantics(
        button: true,
        label: t('menu.open'),
        excludeSemantics: true,
        onTap: onMenu,
        child: Pressable(
          key: const ValueKey('menu-open'),
          onTap: onMenu,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: PxIcon('menu', size: 24, color: Pal.of(context).ink)),
          ),
        ),
      );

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
  /// the burger left of the hole, the level (or info) right of it.
  Widget _holeBar(BuildContext context, Rect hole) {
    final p = Pal.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final left = hole.left - 8 - _left; // the left part, inside the bar's padding
    final gap = hole.width + 16;
    return Container(
      constraints: BoxConstraints(minHeight: hole.bottom + 2),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border(bottom: BorderSide(color: p.ink, width: 5)),
      ),
      padding: EdgeInsets.fromLTRB(_left, 2, 2, 6),
      child: SizedBox(
        height: 44,
        width: w - _left - 2, // the bar's width inside its padding
        child: Row(
          children: [
            SizedBox(
              width: left,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (onMenu != null) _burger(context),
                  // 4 dp at the right: the logo's shadow stays clear of the hole.
                  const Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: FittedBox(fit: BoxFit.scaleDown, child: MegaText('PUMPLEX', size: 30)),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: level ??
                  Padding(
                    padding: const EdgeInsets.only(right: _infoMargin),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(info, maxLines: 1, softWrap: false, style: mono(12.5, p.ink)),
                    ),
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
      padding: EdgeInsets.fromLTRB(_left, MediaQuery.paddingOf(context).top + 2, 2, 10),
      child: Row(
        children: [
          // The burger sits left of the logo and the level row, so the bar
          // keeps its height (D585).
          if (onMenu != null) _burger(context),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MegaText('PUMPLEX', size: 30), // no ™ (D75)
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
                    child: Padding(
                      key: ValueKey(info),
                      // The bar has only 2 dp of its own at the right.
                      padding: const EdgeInsets.only(right: _infoMargin),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(info, maxLines: 1, softWrap: false, style: mono(12.5, p.ink)),
                      ),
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
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: t('a11y.levelBar', {'n': l.level, 'into': l.into, 'need': l.need}),
      onTap: onTap,
      child: Pressable(
      shift: 2,
      key: const ValueKey('top-level'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // 44 dp tall when the bar gives room (centre-hole bar); 18 dp when the
      // bar's tight box says so.
      child: SizedBox(height: 44, child: LayoutBuilder(builder: (context, box) {
        final level = Text(t('level.short', {'n': l.level}), style: display(16, p.accentText(p.pink)));
        final points = Text('${l.into}/${l.need} XP', style: mono(11, p.ink));
        final arrow = PxIcon('next', size: 12, color: p.ink);
        final bar = Container(
          key: const ValueKey('level-bar'),
          height: 12,
          decoration: BoxDecoration(color: kNight, border: Border.all(color: p.ink, width: 2)),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: (l.into / l.need).clamp(0.0, 1.0),
            child: Container(color: p.lime),
          ),
        );
        double widthOf(Text text) => (TextPainter(
              text: TextSpan(text: text.data, style: text.style),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
            )..layout())
                .width;
        // One line: the level, the bar (at least 20 dp), the XP and the arrow.
        if (widthOf(level) + widthOf(points) + 20 + 36 <= box.maxWidth) {
          return Row(children: [
            level,
            const SizedBox(width: 8),
            Expanded(child: bar),
            const SizedBox(width: 8),
            points,
            const SizedBox(width: 4),
            arrow,
            const SizedBox(width: 4),
          ]);
        }
        // Big text beside a camera hole: the bar goes under the texts.
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(children: [
                  level,
                  const SizedBox(width: 8),
                  points,
                  const SizedBox(width: 4),
                  arrow,
                ]),
              ),
            ),
            const SizedBox(height: 2),
            Padding(padding: const EdgeInsets.only(right: 4), child: bar),
          ],
        );
      })),
    ));
  }
}
