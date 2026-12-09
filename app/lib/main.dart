import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'data/campaign_repository.dart';
import 'data/campaign_profile_store.dart';
import 'data/daily_repository.dart';
import 'data/audio_settings.dart';
import 'data/story_repository.dart';
import 'data/challenge_repository.dart';
import 'viewmodels/challenge_view_model.dart';
import 'viewmodels/story_view_model.dart';
import 'viewmodels/audio_view_model.dart';
import 'data/account_operation_store.dart';
import 'viewmodels/account_view_model.dart';
import 'data/score_publisher.dart';
import 'data/leaderboard_repository.dart';
import 'viewmodels/leaderboard_view_model.dart';
import 'data/supabase_scores.dart';
import 'ui/campaign_app.dart';
import 'ui/forest_theme.dart';
import 'viewmodels/campaign_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Android manifest supplies the launch orientation. Render while the
  // platform acknowledges this request.
  runApp(const _Bootstrap());
  unawaited(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]),
  );
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  CampaignViewModel? _model;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => _failed = false);
    try {
      final repository = await SqliteCampaignRepository.open();
      if (!mounted) {
        await repository.close();
        return;
      }
      final gateway = SupabaseScores();
      if (SupabaseScores.configured) {
        final account = await gateway.account();
        await CampaignProfileStore(repository.database)
            .activate(account?.id, adoptGuest: account?.guest == true);
      }
      final scores = SupabaseScores.configured
          ? ScorePublisher(repository.database, gateway.openSession)
          : null;
      late final CampaignViewModel model;
      model = CampaignViewModel(
        repository,
        daily: SupabaseScores.configured
            ? DailyRepository(
                ChallengeRepository(repository.database),
                gateway.dailySession,
              )
            : null,
        challenges: SupabaseScores.configured
            ? ChallengeViewModel(
                ChallengeRepository(repository.database),
                gateway.challengeSession,
              )
            : null,
        stories: StoryViewModel(StoryRepository(repository.database)),
        audio: AudioViewModel(
          AudioSettingsStore(repository.database),
          AndroidAudio(),
        ),
        rankings: SupabaseScores.configured
            ? LeaderboardViewModel(
                LeaderboardRepository(
                  repository.database,
                  gateway.leaderboard,
                  stats: gateway.levelStats,
                  personal: gateway.myLevelBest,
                ),
              )
            : null,
        scores: scores,
        accounts: scores == null
            ? null
            : AccountViewModel(
                gateway,
                operations: AccountOperationStore(repository.database),
                beforeAuth: () async {
                  await model.pause();
                  await scores.waitForUpload();
                  final account = await gateway.account();
                  await model.switchProfile(
                    account?.id,
                    adoptGuest: account?.guest == true,
                  );
                },
                afterAuth: (account) => model.switchProfile(
                  account?.id,
                  adoptGuest: account?.guest == true,
                ),
              ),
      );
      gateway.onGuestReady = (owner) =>
          model.switchProfile(owner, adoptGuest: true);
      setState(() => _model = model);
      await model.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _model?.dispose();
    _model?.repository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _model != null
      ? CampaignApp(model: _model!)
      : MaterialApp(
          theme: forestTheme(),
          home: Scaffold(
            body: Center(
              child: _failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Local storage could not be opened.'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _open,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
}
