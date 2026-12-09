import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';
import '../data/account_repository.dart';
import '../viewmodels/campaign_view_model.dart';
import 'campaign_stage.dart';
import 'game_menu_panel.dart';
import 'daily_challenge_screen.dart';
import '../viewmodels/daily_view_model.dart';
import 'campaign_result.dart';
import 'ui_feedback.dart';
import 'game_swipe_surface.dart';
import 'locked_chapter.dart';
import 'forest_audio_settings.dart';
import 'story_screen.dart';
import 'challenge_screens.dart';
import '../viewmodels/challenge_play_view_model.dart';
import 'casual_leaderboard.dart';
import 'figma_dialog.dart';
import 'figma_home.dart';
import 'figma_scene.dart';
import 'forest_theme.dart';
import 'profile_email_form.dart';

class CampaignApp extends StatefulWidget {
  const CampaignApp({super.key, required this.model});
  final CampaignViewModel model;
  @override
  State<CampaignApp> createState() => _CampaignAppState();
}

class _CampaignAppState extends State<CampaignApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  String _page = 'home';
  Widget? _dailyView;
  String _leaderboardLevel = 'L01';
  bool _confirmingRestart = false;
  ChallengePlayViewModel? _challengePlay;
  bool _openingChallenge = false;
  bool _recoveryShown = false;
  Timer? _winTimer;
  String? _winningAttempt;
  bool _winVisible = false;
  CampaignViewModel get vm => widget.model;
  bool get _playing => _page == 'game';
  bool get _emailForm => _page == '13-1325' || _page == '13-1361';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    vm.addListener(_observeWin);
    unawaited(_restoreEmailForm());
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerStory());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    vm.removeListener(_observeWin);
    _winTimer?.cancel();
    _challengePlay?.dispose();
    super.dispose();
  }

  bool _foreground = true;
  bool _offeringStory = false;

  Future<void> _offerStory() async {
    final stories = vm.stories;
    if (!mounted ||
        vm.loading ||
        vm.busy ||
        !_foreground ||
        stories == null ||
        _page == 'story' ||
        _page == 'daily' ||
        _playing ||
        _offeringStory) {
      return;
    }
    _offeringStory = true;
    try {
      if (await stories.offerPending() && mounted) _go('story');
    } finally {
      _offeringStory = false;
    }
  }

  Future<void> _advanceStory({bool skip = false}) async {
    final stories = vm.stories!;
    final destination = await stories.advance(skip: skip);
    if (!mounted) return;
    _syncAudio();
    if (destination != null) {
      _go(destination == 'game' && vm.attempt == null ? '13-103' : destination);
      if (destination == 'game') vm.resume();
    }
  }

  Future<void> _replayStory(String id) async {
    if (await vm.stories!.open(id, '13-137', replay: true) && mounted) {
      _go('story');
    }
  }

  void _syncAudio() {
    vm.audio?.foreground = _foreground;
    vm.audio?.scene(
      !_foreground ||
              (_playing && vm.paused && !vm.solved) ||
              (_page == 'challenge-play' &&
                  (_challengePlay?.paused ?? true) &&
                  !(_challengePlay?.solved ?? false))
          ? 0
          : _page == 'story'
          ? vm.stories?.current?.chapter ?? 1
          : _playing
          ? vm.level?.chapter ?? 1
          : 1,
    );
  }

  void _observeWin() {
    _syncAudio();
    if (!vm.loading && !vm.busy && (vm.stories?.cursor != null || !vm.solved)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerStory());
    }
    if (!vm.solved) {
      _winTimer?.cancel();
      _winTimer = null;
      _winningAttempt = null;
      _winVisible = false;
      return;
    }
    final id = vm.attempt!.id;
    if (_winningAttempt == id) return;
    _winningAttempt = id;
    if (MediaQuery.disableAnimationsOf(_navigator.currentContext ?? context)) {
      _winVisible = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerStory());
      return;
    }
    // The score is already committed. Only its presentation waits for the push.
    _winTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted && vm.solved && vm.attempt!.id == id) {
        setState(() => _winVisible = true);
        unawaited(_offerStory());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    _foreground = foreground;
    _syncAudio();
    vm.scores?.foreground = foreground;
    if (!foreground) unawaited(_challengePlay?.pause());
    if (foreground) unawaited(_offerStory());
    if (!foreground) {
      vm.rankings?.cancelLoad();
      unawaited(vm.pause());
    } else if (_page == '24-14544') {
      _refreshRankings();
    } else {
      unawaited(vm.publishScores());
    }
  }

  Future<void> _restoreEmailForm() async {
    final accounts = vm.accounts;
    if (accounts == null) return;
    await accounts.restore();
    final pending = accounts.operation;
    if (!mounted || pending == null || _page != 'home') return;
    _go(pending.mode == EmailMode.link ? '13-1325' : '13-1361');
  }

  void _closeEmailForm({bool verified = false}) {
    final accounts = vm.accounts;
    if (accounts?.busy == true) return;
    if (!verified) unawaited(accounts?.cancel());
    _go('13-1305');
  }

  Future<void> _playChallenge() async {
    if (_openingChallenge) return;
    _openingChallenge = true;
    try {
      final challenges = vm.challenges!;
      final room = challenges.room!;
      final session = challenges.session!;
      if (room['status'] != 'active' &&
          await challenges.repository.read(
                challenges.repository.attemptKey(
                  session.owner,
                  room['room_id'] as String,
                ),
              ) ==
              null) {
        _unavailable(
          'The server result is shown above. This device has no saved attempt.',
        );
        return;
      }
      final level = vm.levels.firstWhere(
        (l) => l.id == room['level_id'] && l.version == room['level_version'],
      );
      _challengePlay?.dispose();
      final model = ChallengePlayViewModel(
        challenges.repository,
        session,
        room['room_id'] as String,
        level,
        onEffect: vm.audio?.effect,
      );
      _challengePlay = model;
      model.addListener(_syncAudio);
      await model.initialize();
      if (mounted && _page == 'challenge-room') _go('challenge-play');
    } catch (_) {
      if (mounted) {
        _unavailable(
          'Could not open the saved challenge. Refresh the room and retry.',
        );
      }
    } finally {
      _openingChallenge = false;
    }
  }

  Future<void> _leaveChallenge() async {
    final play = _challengePlay;
    await play?.pause();
    if (!mounted || _page != 'challenge-play') return;
    _go('challenge-room');
    final challenges = vm.challenges;
    if (play != null &&
        challenges?.session?.isCurrent() == true &&
        challenges?.room?['room_id'] == play.roomId) {
      unawaited(challenges!.select(play.roomId));
    }
  }

  Future<void> _restartChallenge() async {
    await _challengePlay!.pause();
    if (await _confirm(
      'Restart challenge?',
      'Reset only this challenge attempt?',
      'Restart',
    )) {
      await _challengePlay!.restart();
    }
  }

  Future<void> _submitChallenge() async {
    final play = _challengePlay!;
    await play.submit();
    final challenges = vm.challenges!;
    if (mounted &&
        identical(play, _challengePlay) &&
        challenges.session?.isCurrent() == true &&
        challenges.room?['room_id'] == play.roomId) {
      await challenges.select(play.roomId);
    }
  }

  void _back() {
    if (_page == 'daily') {
      final screen = _dailyView;
      if (screen is DailyChallengeScreen) {
        unawaited(
          screen.model.pause().then((_) {
            if (mounted && _page == 'daily') _go('7-12213');
          }),
        );
      }
    } else if (_page == 'challenge-play') {
      unawaited(_leaveChallenge());
    } else if (_page == 'story') {
      unawaited(_advanceStory(skip: true));
    } else if (_emailForm) {
      _closeEmailForm();
    } else if (_playing && !vm.paused && !vm.solved) {
      unawaited(vm.pause());
    } else {
      _go(switch (_page) {
        'home' || '7-12213' || 'game' || '13-103' => 'home',
        'daily' => '7-12213',
        '24-14302' => '24-14544',
        'challenge-room' => '24-14562',
        '24-14890' => '7-14068',
        '13-1402' || '13-1408' || '24-14562' => '13-1397',
        '23-159' ||
        '23-193' ||
        '23-222' ||
        '13-125' ||
        '13-131' ||
        '13-137' => '13-103',
        _ => '7-12213',
      });
    }
  }

  void _go(String page) {
    if (_page == '24-14544' && page != _page) vm.rankings?.cancelLoad();
    if (_page == 'daily' && page != 'daily') _dailyView = null;
    if (_playing) unawaited(vm.pause());
    if (_page == 'challenge-play') unawaited(_challengePlay?.pause());
    final leavingEmail = _emailForm;
    setState(() => _page = page);
    _syncAudio();
    vm.scores?.accountChanging = _emailForm;
    if (_emailForm) {
      _challengePlay?.dispose();
      _challengePlay = null;
      vm.challenges?.accountChanged();
    }
    if (page == '24-14562') unawaited(vm.challenges?.refresh());
    if (page == '13-1305') unawaited(vm.accounts?.refresh());
    if (leavingEmail && !_emailForm) unawaited(vm.publishScores());
    if (page == '24-14544') _refreshRankings();
    if (page == 'home' || page == '13-103') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page == page) unawaited(_offerStory());
      });
    }
    if (page == '7-12213' && vm.corruptSave && !_recoveryShown) {
      _recoveryShown = true;
      unawaited(_recoverSave());
    }
  }

  void _refreshRankings() {
    final level = vm.levels.firstWhere((l) => l.id == _leaderboardLevel);
    final rankings = vm.rankings;
    if (rankings != null) {
      unawaited(
        rankings.load(level.id, level.version, afterPublish: vm.publishScores),
      );
    }
  }

  Future<void> _recoverSave() async {
    if (await _confirm(
      'Saved game unavailable',
      'The unfinished save is damaged or incompatible. Discard it? Completed levels and personal bests are kept.',
      'Discard save',
    )) {
      await vm.discardCorruptSave();
      if (mounted && vm.error != null) _unavailable(vm.error);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async =>
      await showGeneralDialog<bool>(
        context: _navigator.currentContext!,
        barrierLabel: 'Cancel',
        barrierDismissible: false,
        barrierColor: const Color(0xc7091711),
        pageBuilder: (context, _, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FigmaDialog(
              title: title,
              body: body,
              action: action,
              onConfirm: () => Navigator.pop(context, true),
              onCancel: () => Navigator.pop(context, false),
            ),
          ),
        ),
      ) ??
      false;

  Future<void> _start(Level level) async {
    if (vm.busy || !vm.unlocked(level.chapter)) return;
    if (vm.hasSave &&
        !await _confirm(
          'Replace saved campaign?',
          'Replace the unfinished board? Completed levels and personal bests are kept.',
          'Start level',
        )) {
      return;
    }
    await vm.start(level);
    if (!mounted) return;
    if (vm.error == null) {
      setState(() => _page = 'game');
      _syncAudio();
      final stories = vm.stories;
      if (stories != null &&
          await stories.open('ST-0${level.chapter}I', 'game') &&
          mounted) {
        await vm.pause();
        if (mounted) _go('story');
      }
    } else {
      _unavailable(vm.error);
    }
  }

  Future<void> _finishWin(String action) async {
    if (!vm.solved || !_winVisible || _offeringStory) return;
    if (action != 'Replay' && vm.stories != null) {
      _offeringStory = true;
      try {
        if (await vm.stories!.offerPending()) {
          if (mounted && _playing && vm.solved) _go('story');
          return;
        }
      } finally {
        _offeringStory = false;
      }
    }
    if (mounted) _action(action);
  }

  Future<void> _restart() async {
    setState(() => _confirmingRestart = true);
    await vm.pause();
    if (!mounted) return;
    final confirmed = await _confirm(
      'Restart level?',
      'Start ${vm.level!.name} over?',
      'Restart',
    );
    if (confirmed) {
      await vm.restart();
    } else {
      vm.resume();
    }
    if (mounted) setState(() => _confirmingRestart = false);
  }

  void _unavailable([String? feature]) {
    _messenger.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            feature ?? 'Online services are not configured in this build. Your offline progress is kept.',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
  }

  void _action(String action) {
    if (action.startsWith('L') && RegExp(r'^L\d{2}\s').hasMatch(action)) {
      if (_page == '24-14302') {
        _leaderboardLevel = action.substring(0, 3);
        _go('24-14544');
      } else {
        unawaited(
          _start(vm.levels.firstWhere((l) => l.id == action.substring(0, 3))),
        );
      }
      return;
    }
    switch (action) {
      case 'Play':
      case 'Chapters':
      case 'Campaign':
      case 'World Map':
      case 'Levels':
        _go('13-103');
      case 'More':
        _go('7-12213');
      case 'Home':
      case 'Play from Home  →':
        _go('home');
      case 'Menu':
        _go('7-12213');
      case 'Back':
        _back();
      case 'The Awakening':
        _openChapter(1);
      case 'Forgotten Ruins':
        _openChapter(2);
      case 'Heart of the Forest':
        _openChapter(3);
      case 'How to Play':
        _go('7-14068');
      case 'More rules':
        _go('24-14890');
      case 'Swipe gameplay':
        unawaited(_start(vm.levels[1]));
      case 'Try First Steps':
        unawaited(_start(vm.levels.first));
      case 'Story Archive':
      case 'Story Archive  →':
        _go('13-137');
      case 'Profile':
        _go('13-1305');
      case 'Link email':
      case 'Sign in':
        if (vm.accounts == null) {
          _unavailable('Configure Supabase to use email verification.');
        } else {
          _go(action == 'Link email' ? '13-1325' : '13-1361');
        }
      case 'Cancel':
        _go(_page == '13-1325' || _page == '13-1361' ? '13-1305' : '13-1397');
      case 'Challenge':
      case 'Challenge 1v1':
        _go('13-1397');
      case 'Create room':
        _go('13-1402');
      case 'Join room':
        _go('13-1408');
      case 'My Rooms':
        _go('24-14562');
      case 'Leaderboard':
        _go('24-14544');
      case 'Retry' when _page == '24-14544':
        if (vm.rankings == null) {
          _unavailable(
            'This build needs a Supabase URL and public key to load rankings.',
          );
        } else {
          _refreshRankings();
        }
      case 'Choose level':
        _go('24-14302');
      case 'Settings':
      case 'Audio settings':
        _go('13-1219');
      case 'PoC Overview':
        _go('16-89');
      case 'Pause':
        unawaited(vm.pause());
      case 'Restart':
        unawaited(_restart());
      case 'Undo':
        unawaited(vm.undo());
      case 'Resume':
        vm.resume();
      case 'Replay':
        unawaited(vm.restart());
      case 'Next level':
        final index = vm.levels.indexOf(vm.level!) + 1;
        if (index < vm.levels.length && vm.unlocked(vm.levels[index].chapter)) {
          unawaited(_start(vm.levels[index]));
        } else {
          _go('13-103');
        }
      case 'Music':
        final audio = vm.audio;
        if (audio != null) {
          unawaited(audio.update(music: !audio.settings.music));
        }
      case 'Sound effects':
        final audio = vm.audio;
        if (audio != null) {
          unawaited(
            audio
                .update(effects: !audio.settings.effects)
                .then((_) => audio.effect('tap')),
          );
        }
      case 'The Awakening · Intro':
        if (vm.stories != null) unawaited(_replayStory('ST-01I'));
      case 'Ending · Locked':
        if (vm.stories != null) unawaited(_replayStory('ST-END'));
      default:
        _unavailable();
    }
  }

  Future<void> _openChapter(int chapter) async {
    final destination = vm.unlocked(chapter)
        ? ['23-159', '23-193', '23-222'][chapter - 1]
        : chapter == 2
        ? '13-125'
        : '13-131';
    final stories = vm.stories;
    if (vm.unlocked(chapter) &&
        stories != null &&
        await stories.open('ST-0${chapter}I', destination) &&
        mounted) {
      _go('story');
    } else if (mounted) {
      _go(destination);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    scaffoldMessengerKey: _messenger,
    title: 'Forest Sokoban: The Lost Seeds',
    theme: forestTheme(),
    builder: (context, child) =>
        UiFeedback(onActivate: () => vm.audio?.uiTap(), child: child!),
    debugShowCheckedModeBanner: false,
    home: ListenableBuilder(
      listenable: vm,
      builder: (context, _) => PopScope(
        canPop: _page == 'home',
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _back();
        },
        child: Scaffold(
          body: DecoratedBox(
            decoration: figmaHomeBackground,
            child: SafeArea(
              top: false,
              bottom: false,
              left: false,
              right: false,
              child: vm.loading
                  ? const Center(child: CircularProgressIndicator())
                  : vm.levels.isEmpty
                  ? Center(
                      child: FigmaDialog(
                        title: 'Unable to start',
                        body: vm.error ?? 'Game data is unavailable.',
                        action: 'Retry',
                        onConfirm: vm.initialize,
                        onCancel: () {},
                      ),
                    )
                  : _withMenuExit(context, _view()),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _withMenuExit(BuildContext context, Widget child) {
    if (_page == '24-14544' && vm.rankings != null) return child;
    if (_page == '7-12213' && vm.daily != null) {
      return Stack(
        children: [
          Positioned.fill(child: child),
          Positioned(
            top: 12,
            right: 20,
            child: SafeArea(
              child: TextButton.icon(
                onPressed: UiFeedback.wrap(context, () => _go('daily')),
                icon: const Icon(Icons.today),
                label: const Text('Daily Challenge'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(155, 48),
                  backgroundColor: const Color(0xff172c23),
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (!const {'24-14544', '24-14302', '16-89'}.contains(_page)) return child;
    return Center(
      child: AspectRatio(
        aspectRatio: 800 / 360,
        child: Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              top: 8,
              right: 12,
              child: TextButton.icon(
                onPressed: UiFeedback.wrap(context, () => _action('Menu')),
                icon: const Icon(Icons.menu),
                label: const Text('Menu'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(96, 48),
                  backgroundColor: const Color(0xff172c23),
                  foregroundColor: const Color(0xfffff1d2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _view() {
    if (!vm.profileReady && _page != '13-1305' && !_emailForm) {
      return FigmaDialog(
        title: 'Account progress unavailable',
        body: vm.error ?? 'Retry from Profile to restore this account safely.',
        action: 'Profile',
        onConfirm: () => _go('13-1305'),
        onCancel: () => _go('13-1305'),
      );
    }
    if (_page == 'daily' && vm.daily != null) {
      return _dailyView ??= DailyChallengeScreen(
        model: DailyViewModel(vm.daily!, onEffect: vm.audio?.effect),
        onBack: () {
          _dailyView = null;
          _go('7-12213');
        },
        onMusic: (active) => vm.audio?.scene(active ? 1 : 0),
      );
    }
    if (_page == 'challenge-play' && _challengePlay != null) {
      return ChallengePlay(
        model: _challengePlay!,
        onBack: () => unawaited(_leaveChallenge()),
        onSubmit: () => unawaited(_submitChallenge()),
        onRestart: () => unawaited(_restartChallenge()),
      );
    }
    if (vm.challenges != null &&
        const {
          '13-1402',
          '13-1408',
          '24-14562',
          'challenge-room',
        }.contains(_page)) {
      return ChallengeScreens(
        key: ValueKey(_page),
        page: _page,
        model: vm.challenges!,
        levels: vm.levels,
        onAction: _action,
        onRoom: () => _go('challenge-room'),
        onPlay: () => unawaited(_playChallenge()),
      );
    }
    if (_page == 'story' && vm.stories?.cursor != null) {
      return StoryScreen(
        model: vm.stories!,
        onNext: () => _advanceStory(),
        onSkip: () => _advanceStory(skip: true),
      );
    }
    if (_page == '13-137' && vm.stories != null) {
      return StoryArchive(
        model: vm.stories!,
        onAction: _action,
        onReplay: (id) => unawaited(_replayStory(id)),
      );
    }
    if (_page == 'home') {
      return vm.hasSave
          ? FigmaHome(
              savedLevelName: vm.level?.name,
              onContinue: vm.busy ? null : () => _go('game'),
              onMore: vm.busy ? null : () => _go('7-12213'),
            )
          : FigmaScene(
              scene: '7-11079',
              onAction: _action,
              hidden: const {'PoC Overview'},
            );
    }
    if (_playing) return _gameView();
    if (_page == '13-1219' && vm.audio != null) {
      return ForestAudioSettings(model: vm.audio!, onAction: _action);
    }
    if (vm.accounts case final accounts?) {
      if (_emailForm) {
        final mode = _page == '13-1325' ? EmailMode.link : EmailMode.signIn;
        return ProfileEmailForm(
          key: ValueKey(mode),
          mode: mode,
          model: accounts,
          onVerified: () => _closeEmailForm(verified: true),
          onCancel: _closeEmailForm,
        );
      }
      if (_page == '13-1305') {
        return ListenableBuilder(
          listenable: accounts,
          builder: (context, _) {
            final user = accounts.current;
            return Stack(
              children: [
                FigmaScene(
                  scene: _page,
                  onAction: _action,
                  enabled: {
                    'Link email':
                        !accounts.loading && !accounts.busy && accounts.canLink,
                    'Sign in': !accounts.loading && !accounts.busy,
                  },
                  hidden: accounts.canLink ? const {} : const {'13:1317'},
                  text: {
                    '13:1310': accounts.loading
                        ? 'Loading account…'
                        : accounts.error ??
                              (user == null
                                  ? 'No online session'
                                  : user.guest
                                  ? 'Playing as a guest'
                                  : 'Email verified'),
                    '38:90210': user == null
                        ? 'Offline profile'
                        : user.guest
                        ? 'Guest'
                        : 'Linked account',
                    '38:90211':
                        user?.email ??
                        'Link an email to recover your online account.',
                  },
                ),
                if (user != null)
                  Positioned(
                    top: 12,
                    right: 20,
                    child: SafeArea(
                      child: TextButton.icon(
                        onPressed: UiFeedback.wrap(
                          context,
                          accounts.busy
                              ? null
                              : () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => FigmaDialog(
                                      title: 'Log out?',
                                      body: user.guest
                                          ? 'This guest has no recovery email. Link an email first if you want to return to this identity. Logging out starts a separate guest save; this guest’s online identity cannot be recovered by signing in.'
                                          : 'Your account progress and unfinished game stay saved on this device. Sign in with the same email to restore them here. Guest play uses a separate save.',
                                      action: 'Log out',
                                      onConfirm: () => Navigator.pop(ctx, true),
                                      onCancel: () => Navigator.pop(ctx, false),
                                    ),
                                  );
                                  if (confirmed == true &&
                                      await accounts.logOut() &&
                                      mounted) {
                                    _challengePlay?.dispose();
                                    _challengePlay = null;
                                    vm.challenges?.accountChanged();
                                    _go('home');
                                  }
                                },
                        ),
                        icon: const Icon(Icons.logout),
                        label: const Text('Log out'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(110, 48),
                          backgroundColor: const Color(0xff172c23),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      }
    }
    if (_page == '24-14544' && vm.rankings != null) {
      final level = vm.levels.firstWhere((l) => l.id == _leaderboardLevel);
      return CasualLeaderboard(
        model: vm.rankings!,
        level: level.id,
        levelName: level.name,
        version: level.version,
        onAction: _action,
      );
    }
    if (_page == '13-125' || _page == '13-131') {
      final chapter = _page == '13-125' ? 2 : 3;
      return LockedChapter(
        chapter: chapter,
        missing: vm.missingLevelsForChapter(chapter),
        requiredCount: vm.levels
            .where((level) => level.chapter < chapter)
            .length,
        isPlayable: vm.unlocked,
        onLevel: (level) => unawaited(_start(level)),
        onWorldMap: () => _go('13-103'),
      );
    }
    final chapterPicker = const {'23-159', '23-193', '23-222'}.contains(_page);
    return FigmaScene(
      scene: _page,
      onAction: _action,
      text: _sceneText(),
      hidden: const {
        'PoC Overview',
        'Recovery examples',
        'Preview ending',
        'Try errors',
      },
      badges: {
        if (chapterPicker)
          for (final level in vm.levels)
            if (vm.completed.contains(level.key))
              '${level.id}   ${level.name}': CompletedLevelStar(
                key: ValueKey('completed-${level.key}'),
              ),
      },
      labels: chapterPicker
          ? {
              for (final level in vm.levels)
                if (vm.completed.contains(level.key))
                  '${level.id}   ${level.name}':
                      '${level.id}   ${level.name} · Completed',
            }
          : _page == '24-14302'
          ? {
              for (var i = 0; i < vm.levels.length; i++)
                '24:${14356 + 2 * i}':
                    '${vm.levels[i].id} / v${vm.levels[i].version}',
            }
          : const {},
    );
  }

  Map<String, String> _sceneText() {
    if (_page == '13-103') {
      return {
        '38:89997': vm.unlocked(2) ? 'Explore  →' : 'Locked',
        '38:90021': vm.unlocked(3) ? 'Explore  →' : 'Locked',
      };
    }
    if (const {'23-159', '23-193', '23-222'}.contains(_page)) {
      const ids = [
        '38:89511',
        '38:89526',
        '38:89544',
        '38:89562',
        '38:89583',
        '38:89693',
        '38:89711',
        '38:89729',
        '38:89750',
        '38:89853',
        '38:89874',
        '38:89895',
      ];
      return {
        for (var i = 0; i < vm.levels.length; i++)
          if (vm.progress[vm.levels[i].key] case final score?)
            ids[i]: 'Best ${score.steps} · ${formatTime(score.elapsedMs)}'
          else if (i >= 2)
            ids[i]: '${vm.levels[i].initial.crates.length} pieces',
      };
    }
    if (_page == '24-14544') {
      return {
        '24:14546': 'Casual · Unverified · $_leaderboardLevel',
        '24:14548': 'Online services are not configured. No cached rankings.',
      };
    }
    if (_page == '24-14302') {
      return {
        for (var i = 0; i < vm.levels.length; i++)
          '24:${14357 + 2 * i}':
              '${vm.levels[i].id} / v${vm.levels[i].version}',
      };
    }
    if (_page == '13-1408') {
      return {
        '13:1413': 'Online services are not configured.',
        '13:1465': 'Unavailable',
      };
    }
    if (_page == '13-1402') {
      return {
        '13:1407': 'Online services are not configured.',
        '25:8783': '03   Two Deliveries · v1',
      };
    }
    if (_page == '13-137') {
      return {'13:142': 'Story scenes are not implemented in this build.'};
    }
    if (_page == '24-14562') {
      return {'24:14566': 'Online rooms are not available in this build.'};
    }
    if (_page == '13-1325' || _page == '13-1361') {
      return {
        _page == '13-1325' ? '13:1330' : '13:1366':
            'Email verification is not available in this build.',
        _page == '13-1325' ? '13:1338' : '13:1374': 'Email unavailable',
      };
    }
    if (_page == '16-89') {
      return {
        '16:122': vm.rankings == null
            ? 'Offline campaign build'
            : 'Campaign and casual rankings',
        '16:110': vm.rankings == null
            ? 'Online services pending'
            : 'Casual rankings available',
        '16:114': 'Guest · Email services pending',
        '16:106': 'Online services pending',
      };
    }
    return {};
  }

  Widget _gameView() {
    final level = vm.level!;
    final attempt = vm.attempt!;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final direction = {
          LogicalKeyboardKey.arrowUp: Direction.up,
          LogicalKeyboardKey.keyW: Direction.up,
          LogicalKeyboardKey.arrowDown: Direction.down,
          LogicalKeyboardKey.keyS: Direction.down,
          LogicalKeyboardKey.arrowLeft: Direction.left,
          LogicalKeyboardKey.keyA: Direction.left,
          LogicalKeyboardKey.arrowRight: Direction.right,
          LogicalKeyboardKey.keyD: Direction.right,
        }[event.logicalKey];
        if (direction != null) {
          unawaited(vm.move(direction));
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyU) {
          unawaited(vm.undo());
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: LayoutBuilder(
        builder: (context, bounds) {
          return GameSwipeSurface(
            playWidth: 1,
            playTop: CampaignStage.mapTop,
            enabled: !vm.paused && !vm.solved && !vm.inputBusy,
            onMove: (direction) => unawaited(vm.move(direction)),
            child: Stack(
              children: [
                ExcludeSemantics(
                  excluding:
                      vm.paused ||
                      vm.error != null ||
                      (vm.solved && _winVisible),
                  child: CampaignStage(
                    level: level,
                    attempt: attempt,
                    elapsed: formatTime(vm.elapsedMs),
                    busy: vm.inputBusy || vm.solved,
                    paused: vm.paused,
                    onMove: (direction) => unawaited(vm.move(direction)),
                    onAction: _action,
                  ),
                ),
                if (vm.solved && _winVisible)
                  Positioned.fill(
                    child: CampaignResult(
                      key: ValueKey('win-${attempt.id}'),
                      level: level,
                      attempt: attempt,
                      elapsed: formatTime(attempt.elapsedMs),
                      personalBest:
                          vm.progress[level.key]?.steps == attempt.steps &&
                          vm.progress[level.key]?.elapsedMs ==
                              attempt.elapsedMs,
                      status: vm.scores == null
                          ? 'Saved on this device'
                          : 'Saved on this device · ${vm.resultStatus}',
                      retryable:
                          vm.scores != null &&
                          vm.resultStatus != 'Score published' &&
                          vm.resultStatus != 'Score rejected by server',
                      nextAction:
                          vm.levels.indexOf(level) + 1 < vm.levels.length &&
                              vm.unlocked(
                                vm.levels[vm.levels.indexOf(level) + 1].chapter,
                              )
                          ? 'Next level'
                          : 'World Map',
                      onAction: (action) => unawaited(_finishWin(action)),
                      onRetry: () => unawaited(vm.publishScores()),
                    ),
                  ),
                if ((vm.paused && !_confirmingRestart && !vm.solved) ||
                    vm.error != null)
                  Positioned.fill(
                    child: GameMenuPanel(
                      title: vm.error != null ? 'Save interrupted' : 'Paused',
                      subtitle: level.name,
                      contextLabel: 'CAMPAIGN · ${level.id}',
                      steps: attempt.steps,
                      elapsed: formatTime(vm.elapsedMs),
                      busy: vm.busy,
                      message: vm.error != null
                          ? 'Your last saved board is preserved. Retry before continuing.'
                          : 'Take your time. Your progress is saved.',
                      actions: [
                        GameMenuAction(
                          vm.error != null ? 'Retry save' : 'Resume',
                          vm.error != null
                              ? Icons.refresh
                              : Icons.play_arrow_rounded,
                          () {
                            if (vm.error != null) {
                              unawaited(vm.retrySave());
                            } else {
                              vm.resume();
                            }
                          },
                          primary: true,
                        ),
                        GameMenuAction(
                          'Restart',
                          Icons.restart_alt,
                          () => unawaited(_restart()),
                          destructive: true,
                        ),
                        GameMenuAction(
                          'Home',
                          Icons.home_outlined,
                          () => _go('home'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String formatTime(int ms) {
  final seconds = ms ~/ 1000;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
      '${(seconds % 60).toString().padLeft(2, '0')}';
}
