import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../services/game_score_service.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/game_scaffold.dart';
import '../widgets/game_visibility.dart';
import '../widgets/leaderboard_widget.dart';
import 'block_drop_board.dart';
import 'block_drop_logic.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

class BlockDropPage extends StatefulWidget {
  const BlockDropPage({super.key});

  @override
  State<BlockDropPage> createState() => _BlockDropPageState();
}

class _BlockDropPageState extends State<BlockDropPage> with GameVisibility {
  final _logic = BlockDropLogic();
  final _scoreService = getIt<GameScoreService>();
  Timer? _dropTimer;
  bool _isPaused = false;
  int _lastDropInterval = 0;

  @override
  void initState() {
    super.initState();
    _lastDropInterval = _logic.dropInterval;
    _startTimer();
  }

  @override
  void dispose() {
    _dropTimer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _dropTimer?.cancel();
    _lastDropInterval = _logic.dropInterval;
    _dropTimer = Timer.periodic(
      Duration(milliseconds: _lastDropInterval),
      (_) => _tick(),
    );
  }

  void _tick() {
    if (!mounted || _isPaused || _logic.isGameOver) {
      _dropTimer?.cancel();
      return;
    }
    setState(() {
      _logic.softDrop();
    });
    if (_logic.isGameOver) {
      _dropTimer?.cancel();
      _showGameOver();
      return;
    }
    // 速度变化时，在下一帧重启 Timer（避免在回调中直接重启）
    if (_logic.dropInterval != _lastDropInterval) {
      _dropTimer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isPaused && !_logic.isGameOver) {
          _startTimer();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    // Swipes are the only move input: expose them as screen-reader /
    // switch-control actions.
    final moveLeft = CustomSemanticsAction(
      label: l10n?.a11yGameMoveLeft ?? 'Move left',
    );
    final moveRight = CustomSemanticsAction(
      label: l10n?.a11yGameMoveRight ?? 'Move right',
    );
    final rotate = CustomSemanticsAction(
      label: l10n?.a11yGameRotate ?? 'Rotate',
    );
    final drop = CustomSemanticsAction(label: l10n?.a11yGameDrop ?? 'Drop');

    return GameScaffold(
      title: l10n?.gameBlockDrop ?? 'Block Drop',
      score: _logic.score,
      onRestart: _restart,
      onPause: _togglePause,
      isPaused: _isPaused,
      topWidget: _buildInfoBar(l10n),
      child: Semantics(
        customSemanticsActions: {
          moveLeft: () => _semanticMove(_logic.moveLeft),
          moveRight: () => _semanticMove(_logic.moveRight),
          rotate: () => _semanticMove(_logic.rotate),
          drop: _semanticDrop,
        },
        child: GestureDetector(
          onHorizontalDragEnd: (d) {
            if (_isPaused || _logic.isGameOver) return;
            if (d.primaryVelocity == null) return;
            setState(() {
              if (d.primaryVelocity! > 0) {
                _logic.moveRight();
              } else {
                _logic.moveLeft();
              }
            });
          },
          onVerticalDragEnd: (d) {
            if (_isPaused || _logic.isGameOver) return;
            if (d.primaryVelocity == null) return;
            if (d.primaryVelocity! > 100) {
              setState(() => _logic.hardDrop());
              if (_logic.isGameOver) {
                _dropTimer?.cancel();
                _showGameOver();
              }
            } else if (d.primaryVelocity! < -100) {
              setState(() => _logic.rotate());
            }
          },
          onTap: () {
            if (_isPaused || _logic.isGameOver) return;
            setState(() => _logic.rotate());
          },
          child: BlockDropBoard(logic: _logic),
        ),
      ),
    );
  }

  void _semanticMove(bool Function() move) {
    if (_isPaused || _logic.isGameOver) return;
    setState(() => move());
  }

  void _semanticDrop() {
    if (_isPaused || _logic.isGameOver) return;
    setState(() => _logic.hardDrop());
    if (_logic.isGameOver) {
      _dropTimer?.cancel();
      _showGameOver();
    }
  }

  Widget _buildInfoBar(S? l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              Text(
                l10n?.gameLevel ?? 'Level',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
              Text(
                '${_logic.level}',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          Column(
            children: [
              Text(
                l10n?.gameNext ?? 'Next',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXS),
              // Fixed height: the board must not resize with each piece.
              SizedBox(
                height: 48,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: NextPieceWidget(piece: _logic.nextPiece),
                  ),
                ),
              ),
            ],
          ),
          Column(
            children: [
              Text(
                l10n?.gameLines ?? 'Lines',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
              Text(
                '${_logic.totalLines}',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void onGameHidden() {
    if (_logic.isGameOver) return;
    _isPaused = true;
    _dropTimer?.cancel();
  }

  void _togglePause() {
    if (_logic.isGameOver) return;
    setState(() => _isPaused = !_isPaused);
    if (_isPaused) {
      _dropTimer?.cancel();
    } else {
      _startTimer();
    }
  }

  void _restart() {
    _dropTimer?.cancel();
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
        gameId: 'block_drop',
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
        gameId: 'block_drop',
        scoreService: _scoreService,
        currentScore: _logic.score,
      ),
    );
  }
}
