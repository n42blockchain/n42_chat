import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/common_widgets.dart';

/// 企业联系人列表页面
class EnterpriseContactsPage extends StatelessWidget {
  const EnterpriseContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title:
            S.of(context)?.contactEnterpriseContacts ?? 'Enterprise Contacts',
      ),
      body: Center(
        child: N42EmptyState(
          icon: Icons.business_outlined,
          title:
              S.of(context)?.contactNoEnterpriseContacts ??
              'No enterprise contacts',
          description:
              S.of(context)?.contactEnterpriseContactsDesc ??
              'Enterprise contacts will appear here',
        ),
      ),
    );
  }
}
