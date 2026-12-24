import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../services/game_score_service.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/game_scaffold.dart';
import '../widgets/game_visibility.dart';
import '../widgets/leaderboard_widget.dart';
import 'match3_board.dart';
import 'match3_logic.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

class Match3Page extends StatefulWidget {
  const Match3Page({super.key});

  @override
  State<Match3Page> createState() => _Match3PageState();
}

class _Match3PageState extends State<Match3Page> with GameVisibility {
  final _logic = Match3Logic();
  final _scoreService = getIt<GameScoreService>();
  Timer? _timer;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused) return;
      setState(() => _logic.tick());
      if (_logic.isGameOver) {
        _timer?.cancel();
        _showGameOver();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return GameScaffold(
      title: l10n?.gameMatch3 ?? 'Match 3',
      score: _logic.score,
      onRestart: _restart,
      onPause: _togglePause,
      isPaused: _isPaused,
      topWidget: _buildTimerBar(l10n),
      child: Match3Board(logic: _logic, onTap: _onTap, onSwipe: _onSwipe),
    );
  }

  Widget _buildTimerBar(S? l10n) {
    final progress = _logic.timeLeft / Match3Logic.gameDuration;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${l10n?.gameTimeLeft ?? 'Time'}: ${_logic.timeLeft}s',
              style: AppTextStyles.headlineSmall.copyWith(
                color: _logic.timeLeft <= 10
                    ? AppColors.errorTextOf(context)
                    : context.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.disabledBgOf(context.isDarkMode),
            valueColor: AlwaysStoppedAnimation(
              _logic.timeLeft <= 10
                  ? AppColors.error
                  : AppColors.primaryOf(context),
            ),
          ),
        ],
      ),
    );
  }

  void _onTap(int r, int c) {
    if (_isPaused || _logic.isGameOver) return;
    setState(() => _logic.select(r, c));
    _checkNoMoves();
  }

  void _onSwipe(int r1, int c1, int r2, int c2) {
    if (_isPaused || _logic.isGameOver) return;
    _logic.selectedRow = null;
    _logic.selectedCol = null;
    setState(() => _logic.trySwap(r1, c1, r2, c2));
    _checkNoMoves();
  }

  void _checkNoMoves() {
    if (!_logic.isGameOver && !_logic.hasValidMoves) {
      _logic.isGameOver = true;
      _timer?.cancel();
      _showGameOver();
    }
  }

  @override
  void onGameHidden() {
    if (_logic.isGameOver) return;
    _isPaused = true;
    _timer?.cancel();
  }

  void _togglePause() {
    if (_logic.isGameOver) return;
    setState(() => _isPaused = !_isPaused);
    if (_isPaused) {
      _timer?.cancel();
    } else {
      _startTimer();
    }
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _logic.reset();
      _isPaused = false;
    });
    _startTimer();
  }

  void _showGameOver() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameOverDialog(
        gameId: 'match3',
        score: _logic.score,
        scoreService: _scoreService,
        onPlayAgain: _restart,
        onViewLeaderboard: _showLeaderboard,
      ),
    );
  }

  void _showLeaderboard() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => LeaderboardWidget(
        gameId: 'match3',
        scoreService: _scoreService,
        currentScore: _logic.score,
      ),
    );
  }
}
