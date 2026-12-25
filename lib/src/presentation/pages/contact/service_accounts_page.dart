import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/common_widgets.dart';

/// 服务号列表页面
class ServiceAccountsPage extends StatelessWidget {
  const ServiceAccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactServiceAccounts ?? 'Service Accounts',
      ),
      body: Center(
        child: N42EmptyState(
          icon: Icons.support_agent_outlined,
          title:
              S.of(context)?.contactNoServiceAccounts ?? 'No service accounts',
          description:
              S.of(context)?.contactSubscribeServiceAccountsDesc ??
              'Subscribe to service accounts for convenient services',
        ),
      ),
    );
  }
}
