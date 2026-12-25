import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/common_widgets.dart';

/// 公众号列表页面
class OfficialAccountsPage extends StatelessWidget {
  const OfficialAccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactOfficialAccounts ?? 'Official Accounts',
      ),
      body: Center(
        child: N42EmptyState(
          icon: Icons.campaign_outlined,
          title:
              S.of(context)?.contactNoOfficialAccounts ??
              'No official accounts',
          description:
              S.of(context)?.contactFollowOfficialAccountsDesc ??
              'Follow official accounts to receive updates',
        ),
      ),
    );
  }
}
