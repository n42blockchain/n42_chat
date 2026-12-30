import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/services/points_tracking_service.dart';
import '../../../n42_chat_config.dart';
import '../../blocs/points/points_bloc.dart';
import '../../pages/points/points_dashboard_page.dart';

/// Group-scoped entry; the host must enable and configure the points service.
class GroupPointsEntry extends StatelessWidget {
  final String roomId;
  final String? userId;
  final bool isAdmin;

  const GroupPointsEntry({
    super.key,
    required this.roomId,
    required this.userId,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final id = userId;
    if (id == null || id.isEmpty || !getIt.isRegistered<PointsBloc>()) {
      return const SizedBox.shrink();
    }
    final pilot = getIt.isRegistered<N42ChatConfig>()
        ? getIt<N42ChatConfig>().pointsCheckInRoom
        : null;
    if (pilot != null &&
        (roomId != pilot || !getIt.isRegistered<PointsTrackingService>())) {
      return const SizedBox.shrink();
    }
    return ListTile(
      key: const ValueKey('group-points-entry'),
      leading: const Icon(Icons.stars_outlined),
      title: Text(S.of(context)?.groupPoints ?? 'Points'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        if (pilot != null) {
          await getIt<PointsTrackingService>().awardDailyLogin(id, roomId);
          if (!context.mounted) return;
          final current = context.widget as GroupPointsEntry;
          if (current.userId != id ||
              current.roomId != roomId ||
              ModalRoute.of(context)?.isCurrent != true) {
            return;
          }
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BlocProvider(
              create: (_) => getIt<PointsBloc>(),
              child: PointsDashboardPage(
                userId: id,
                roomId: roomId,
                isAdmin: isAdmin && pilot == null,
                checkInOnly: pilot != null,
              ),
            ),
          ),
        );
      },
    );
  }
}
