import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import 'services/game_score_service.dart';
import 'game_2048/game_2048_page.dart';
import 'minesweeper/minesweeper_page.dart';
import 'block_drop/block_drop_page.dart';
import 'match3/match3_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../widgets/common/n42_app_bar.dart';

class GameCenterPage extends StatefulWidget {
  const GameCenterPage({super.key});

  @override
  State<GameCenterPage> createState() => _GameCenterPageState();
}

class _GameCenterPageState extends State<GameCenterPage> {
  final _scoreService = getIt<GameScoreService>();
  final Map<String, int?> _highScores = {};

  @override
  void initState() {
    super.initState();
    _loadHighScores();
  }

  Future<void> _loadHighScores() async {
    final ids = ['game_2048', 'minesweeper', 'block_drop', 'match3'];
    final results = await Future.wait(
      ids.map((id) => _scoreService.getHighScore(id)),
    );
    for (int i = 0; i < ids.length; i++) {
      _highScores[ids[i]] = results[i];
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    final games = [
      _GameInfo(
        id: 'game_2048',
        name: l10n?.game2048 ?? '2048',
        desc: l10n?.game2048Desc ?? 'Merge tiles to reach 2048',
        icon: Icons.grid_4x4,
        color: const Color(0xFFEDC22E),
        page: const Game2048Page(),
      ),
      _GameInfo(
        id: 'minesweeper',
        name: l10n?.gameMinesweeper ?? 'Minesweeper',
        desc: l10n?.gameMinesweeperDesc ?? 'Find all safe cells',
        icon: Icons.flag,
        color: const Color(0xFF4CAF50),
        page: const MinesweeperPage(),
      ),
      _GameInfo(
        id: 'block_drop',
        name: l10n?.gameBlockDrop ?? 'Block Drop',
        desc: l10n?.gameBlockDropDesc ?? 'Drop and clear lines',
        icon: Icons.view_comfy,
        color: const Color(0xFF2196F3),
        page: const BlockDropPage(),
      ),
      _GameInfo(
        id: 'match3',
        name: l10n?.gameMatch3 ?? 'Match 3',
        desc: l10n?.gameMatch3Desc ?? 'Match 3 or more gems',
        icon: Icons.auto_awesome,
        color: const Color(0xFFE91E63),
        page: const Match3Page(),
      ),
    ];

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.gameCenter ?? 'Games'),
      body: GridView.builder(
        padding: const EdgeInsets.all(AppDimensions.spacing),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: _cardHeight(context),
        ),
        itemCount: games.length,
        itemBuilder: (context, index) {
          final game = games[index];
          final high = _highScores[game.id];

          return _buildGameCard(context, game, high, l10n);
        },
      ),
    );
  }

  /// Fixed chrome (padding, icon, gaps) plus the scaled lines: a name, a
  /// two-line description and the best score.
  double _cardHeight(BuildContext context) =>
      120 + MediaQuery.textScalerOf(context).scale(88);

  Widget _buildGameCard(
    BuildContext context,
    _GameInfo game,
    int? highScore,
    S? l10n,
  ) {
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    return DecoratedBox(
      decoration: chatCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => game.page),
            );
            await _loadHighScores();
          },
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: game.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  ),
                  child: Icon(game.icon, size: 32, color: game.color),
                ),
                const SizedBox(height: AppDimensions.spacingM),
                Text(
                  game.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  game.desc,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (highScore != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${l10n?.gameHighScore ?? 'Best'}: $highScore',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameInfo {
  final String id;
  final String name;
  final String desc;
  final IconData icon;
  final Color color;
  final Widget page;

  const _GameInfo({
    required this.id,
    required this.name,
    required this.desc,
    required this.icon,
    required this.color,
    required this.page,
  });
}
