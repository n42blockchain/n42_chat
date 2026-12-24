import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../blocs/bloc_message_keys.dart';
import '../../blocs/space/space_bloc.dart';
import '../../blocs/space/space_event.dart';
import '../../blocs/space/space_state.dart';
import '../../helpers/bloc_message_helper.dart';

/// Shows the outcome of a community operation once and clears it.
void showSpaceFeedback(BuildContext context, SpaceState state) {
  final error = state.errorMessage;
  final text = error != null
      ? resolveBlocMessage(context, error)
      : _successText(context, state.operationSuccess);
  if (text != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error != null ? AppColors.errorFill : null,
      ),
    );
  }
  context.read<SpaceBloc>().add(const ClearSpaceError());
}

/// Creating, leaving and deleting have no translated text yet; the list the
/// user returns to already shows their result.
String? _successText(BuildContext context, String? message) {
  final l10n = S.of(context);
  return switch (message) {
    'Joined space' => l10n?.spacesJoined ?? 'Joined',
    'Channel created' => l10n?.groupChannelCreated ?? 'Channel created',
    'Channel deleted' => l10n?.groupChannelDeleted ?? 'Channel deleted',
    'Invitation sent' => resolveBlocMessage(
      context,
      '${BlocMessageKeys.groupMembersInvited}:1',
    ),
    _ => null,
  };
}
