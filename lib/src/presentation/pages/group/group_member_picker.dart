import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/contact/contact_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';

/// Contact picker used when creating a group and when inviting to one.
class GroupMemberPicker extends StatefulWidget {
  const GroupMemberPicker({
    super.key,
    required this.selectedUserIds,
    required this.onToggle,
    this.excludedUserIds = const {},
  });

  final Set<String> selectedUserIds;
  final ValueChanged<String> onToggle;
  final Set<String> excludedUserIds;

  @override
  State<GroupMemberPicker> createState() => _GroupMemberPickerState();
}

class _GroupMemberPickerState extends State<GroupMemberPicker> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      context.read<ContactBloc>().add(const ClearSearch());
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) context.read<ContactBloc>().add(SearchContacts(query));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return BlocBuilder<ContactBloc, ContactState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.contacts != current.contacts ||
          previous.filteredContacts != current.filteredContacts ||
          previous.searchQuery != current.searchQuery ||
          previous.isSearching != current.isSearching ||
          previous.searchFailed != current.searchFailed,
      builder: (context, state) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingM,
                AppDimensions.spacing,
                AppDimensions.spacingS,
              ),
              child: N42SearchBar(
                controller: _searchController,
                hintText: l10n?.commonSearchContacts ?? 'Search contacts',
                onChanged: _onSearchChanged,
              ),
            ),
            if (widget.selectedUserIds.isNotEmpty)
              _SelectedStrip(
                contacts: [
                  for (final contact in state.contacts)
                    if (widget.selectedUserIds.contains(contact.userId))
                      contact,
                ],
                onRemove: widget.onToggle,
              ),
            Expanded(child: _buildList(context, state)),
          ],
        );
      },
    );
  }

  Widget _buildList(BuildContext context, ContactState state) {
    final l10n = S.of(context);
    if (state.contacts.isEmpty) {
      if (state.hasError) {
        return CommunityErrorState(
          onRetry: () => context.read<ContactBloc>().add(const LoadContacts()),
        );
      }
      if (!state.isLoaded) return const CommunityListSkeleton();
    }

    final searching = state.searchQuery.isNotEmpty;
    if (searching && state.searchFailed) {
      return CommunityErrorState(
        onRetry: () =>
            context.read<ContactBloc>().add(SearchContacts(state.searchQuery)),
      );
    }
    if (searching && state.isSearching) return const CommunityListSkeleton();

    final contacts = [
      for (final contact in searching ? state.filteredContacts : state.contacts)
        if (!widget.excludedUserIds.contains(contact.userId)) contact,
    ];
    if (contacts.isEmpty) {
      return searching
          ? N42EmptyState(
              icon: Icons.search_off,
              iconSize: 56,
              title: l10n?.searchNoResults ?? 'No Results',
              description:
                  l10n?.ui3TryDifferentKeywords ?? 'Try different keywords',
            )
          : N42EmptyState(
              icon: Icons.contacts_outlined,
              iconSize: 56,
              title: l10n?.commonNoContacts ?? 'No contacts',
            );
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingS),
        ),
        CommunitySliverCard(
          itemCount: contacts.length,
          itemBuilder: (context, index) => _buildContact(contacts[index]),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacing),
        ),
      ],
    );
  }

  Widget _buildContact(ContactEntity contact) {
    final selected = widget.selectedUserIds.contains(contact.userId);
    void toggle() => widget.onToggle(contact.userId);
    return Semantics(
      label: contact.effectiveDisplayName,
      checked: selected,
      onTap: toggle,
      excludeSemantics: true,
      child: CommunityRow(
        leading: N42Avatar(
          imageUrl: contact.avatarUrl,
          name: contact.effectiveDisplayName,
          size: AppDimensions.avatarSizeChat,
        ),
        title: contact.effectiveDisplayName,
        trailing: Icon(
          selected ? Icons.check_circle : Icons.radio_button_unchecked,
          color: selected
              ? AppColors.primaryOf(context)
              : context.textSecondary,
        ),
        onTap: toggle,
      ),
    );
  }
}

class _SelectedStrip extends StatelessWidget {
  const _SelectedStrip({required this.contacts, required this.onRemove});

  final List<ContactEntity> contacts;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final removeLabel = S.of(context)?.commonRemove ?? 'Remove';
    return SizedBox(
      height: 60 + MediaQuery.textScalerOf(context).scale(12) * 1.5,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingM),
        itemCount: contacts.length,
        itemBuilder: (context, index) {
          final contact = contacts[index];
          final name = contact.effectiveDisplayName;
          return N42TapArea(
            onTap: () => onRemove(contact.userId),
            semanticLabel: '$removeLabel $name',
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            child: SizedBox(
              width: 60,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      N42Avatar(
                        imageUrl: contact.avatarUrl,
                        name: name,
                        size: 44,
                      ),
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: context.textSecondary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 12,
                            color: context.surfaceColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingXS),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      name,
                      style: AppTextStyles.caption.copyWith(
                        color: context.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
