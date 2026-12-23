import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/di/injection.dart';
import '../../data/datasources/matrix/matrix_client_manager.dart';
import '../../data/services/account_action_capture.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/mini_app_entity.dart';
import '../pages/mini_app/mini_app_page.dart';

/// Mini App 查找与启动辅助，避免聊天页/扫码页重复维护同一套路由逻辑。
class MiniAppLauncherHelper {
  static const String shopAppId = 'n42_shop';
  static const String creatorPassAppId = 'creator_pass';

  static const List<String> _commerceQuickLaunchIds = [
    shopAppId,
    creatorPassAppId,
  ];

  static MiniAppEntity? findBuiltInAppById(String appId) {
    for (final app in BuiltInMiniApps.all) {
      if (app.id == appId) {
        return app;
      }
    }
    return null;
  }

  static List<MiniAppEntity> commerceQuickLaunchApps() {
    final apps = <MiniAppEntity>[];
    for (final appId in _commerceQuickLaunchIds) {
      final app = findBuiltInAppById(appId);
      if (app != null) {
        apps.add(app);
      }
    }
    return apps;
  }

  static Future<T?> openApp<T>(
    BuildContext context, {
    required MiniAppEntity app,
    required String roomId,
    String? initialUrl,
  }) async {
    // Bind before the confirmation dialog, never to a later login.
    final origin =
        getIt.isRegistered<MatrixClientManager>() &&
            getIt.isRegistered<IAuthRepository>()
        ? captureAccountAction(
            getIt<MatrixClientManager>(),
            getIt<IAuthRepository>(),
          )
        : null;
    if (!app.isAvailable) return null;
    if (initialUrl != null) {
      final registered = findBuiltInAppById(app.id);
      if (registered == null || registered.url != app.url) return null;
      final s = S.of(context);
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            s?.ui3MiniAppOpenTitle(registered.name) ??
                'Open ${registered.name}?',
          ),
          content: Text(
            '${registered.developer ?? registered.name}\n${Uri.parse(registered.url).host}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s?.commonCancel ?? 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(s?.ui3MiniAppOpenButton ?? 'Open'),
            ),
          ],
        ),
      );
      if (approved != true || !context.mounted) return null;
    }
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        builder: (_) => MiniAppPage(
          app: app,
          roomId: roomId,
          initialUrl: initialUrl,
          origin: origin,
        ),
      ),
    );
  }

  static Future<bool> openBuiltInAppById(
    BuildContext context, {
    required String appId,
    required String roomId,
    String? initialUrl,
  }) async {
    final app = findBuiltInAppById(appId);
    if (app == null) {
      return false;
    }

    await openApp<void>(
      context,
      app: app,
      roomId: roomId,
      initialUrl: initialUrl,
    );
    return true;
  }
}
