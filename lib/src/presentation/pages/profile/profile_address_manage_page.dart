import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart' show Client, MatrixError, MatrixException;

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/profile/card_list_skeleton.dart';

class AddressManagePage extends StatefulWidget {
  const AddressManagePage({super.key});

  @override
  State<AddressManagePage> createState() => AddressManagePageState();
}

class AddressManagePageState extends State<AddressManagePage> {
  List<AddressItem> _addresses = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    if (!_isLoading) {
      setState(() {
        _isLoading = true;
        _loadFailed = false;
      });
    }
    try {
      final client = getIt<MatrixClientManager>().client;
      if (client == null || !client.isLogged()) {
        throw StateError('Not logged in');
      }
      final loaded = await _fetchAddresses(client);
      if (!mounted) return;
      setState(() {
        _addresses = loaded;
        _isLoading = false;
      });
    } catch (e) {
      debugLog('Load addresses error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<List<AddressItem>> _fetchAddresses(Client client) async {
    final Map<String, Object?> data;
    try {
      data = await client.getAccountData(client.userID!, 'n42.user.addresses');
    } on MatrixException catch (e) {
      // Nothing saved yet. Any other failure must stay visible: showing an
      // empty list would let the next save overwrite the stored entries.
      if (e.error == MatrixError.M_NOT_FOUND) return [];
      rethrow;
    }
    final saved = data['addresses'] as List?;
    return [
      for (final item in saved ?? const [])
        _parseAddressItem(item as Map<String, dynamic>),
    ];
  }

  AddressItem _parseAddressItem(Map<String, dynamic> map) => AddressItem(
    name: (map['name'] as String?) ?? '',
    phone: (map['phone'] as String?) ?? '',
    region: (map['region'] as String?) ?? '',
    detail: (map['detail'] as String?) ?? '',
    isDefault: (map['isDefault'] as bool?) ?? false,
  );

  /// Shows [next] at once and restores the previous list when it cannot be
  /// stored.
  Future<void> _saveAddresses(
    List<AddressItem> next,
    String savedMessage,
  ) async {
    final previous = _addresses;
    setState(() => _addresses = next);
    String message;
    try {
      final client = getIt<MatrixClientManager>().client;
      if (client == null || !client.isLogged()) {
        throw StateError('Not logged in');
      }
      await client.setAccountData(client.userID!, 'n42.user.addresses', {
        'addresses': [for (final item in next) item.toJson()],
      });
      message = savedMessage;
    } catch (e) {
      debugLog('Save addresses error: $e');
      if (!mounted) return;
      setState(() => _addresses = previous);
      message =
          S.of(context)?.profileSaveAddressFailed(e) ?? 'Save address failed';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.profileMyAddresses ?? 'My Addresses'),
      bottomNavigationBar: _isLoading || _loadFailed
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppDimensions.spacing),
              child: N42Button.primary(
                text: l10n?.profileAddAddress ?? 'Add Address',
                icon: Icons.add,
                onPressed: _addAddress,
              ),
            ),
      body: _isLoading
          ? const CardListSkeleton()
          : _loadFailed
          ? N42EmptyState(
              icon: Icons.cloud_off_outlined,
              iconSize: 64,
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: _loadAddresses,
            )
          : _addresses.isEmpty
          ? N42EmptyState(
              icon: Icons.location_off_outlined,
              iconSize: 64,
              title: l10n?.profileNoShippingAddress ?? 'No shipping address',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingM,
                AppDimensions.spacing,
                AppDimensions.spacingXL,
              ),
              itemCount: _addresses.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDimensions.spacingM),
              itemBuilder: (context, index) => _buildAddressCard(index),
            ),
    );
  }

  Widget _buildAddressCard(int index) {
    final address = _addresses[index];
    return Container(
      decoration: chatCardDecoration(context),
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacingXS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppDimensions.spacingM,
            runSpacing: AppDimensions.spacingXS,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                address.name,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
              Text(
                address.phone,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textSecondary,
                ),
              ),
              if (address.isDefault)
                _buildTag(S.of(context)?.profileDefaultLabel ?? 'Default'),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            address.fullAddress,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
          _buildCardActions(index),
        ],
      ),
    );
  }

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingXS,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.primaryOnTintOf(context),
        ),
      ),
    );
  }

  Widget _buildCardActions(int index) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => _editAddress(index),
          child: Text(S.of(context)?.commonEdit ?? 'Edit'),
        ),
        TextButton(
          onPressed: () => _deleteAddress(index),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.errorTextOf(context),
          ),
          child: Text(S.of(context)?.commonDelete ?? 'Delete'),
        ),
      ],
    );
  }

  /// At most one entry is the default.
  AddressItem _demote(AddressItem item, {required bool newDefault}) =>
      newDefault && item.isDefault
      ? _parseAddressItem({...item.toJson(), 'isDefault': false})
      : item;

  Future<void> _addAddress() async {
    final result = await _showAddressEditor();
    if (result == null || !mounted) return;
    await _saveAddresses([
      for (final item in _addresses)
        _demote(item, newDefault: result.isDefault),
      result,
    ], S.of(context)?.profileAddressAdded ?? 'Address added');
  }

  Future<void> _editAddress(int index) async {
    final result = await _showAddressEditor(address: _addresses[index]);
    if (result == null || !mounted) return;
    await _saveAddresses([
      for (var i = 0; i < _addresses.length; i++)
        i == index
            ? result
            : _demote(_addresses[i], newDefault: result.isDefault),
    ], S.of(context)?.profileAddressUpdated ?? 'Address updated');
  }

  void _deleteAddress(int index) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.profileDeleteAddress ?? 'Delete Address'),
        content: Text(
          S.of(context)?.profileConfirmDeleteAddress ??
              'Are you sure you want to delete this address?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _saveAddresses(
                [..._addresses]..removeAt(index),
                S.of(context)?.profileAddressDeleted ?? 'Address deleted',
              );
            },
            child: Text(
              S.of(context)?.commonDelete ?? 'Delete',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  Future<AddressItem?> _showAddressEditor({AddressItem? address}) async {
    final nameController = TextEditingController(text: address?.name);
    final phoneController = TextEditingController(text: address?.phone);
    final regionController = TextEditingController(text: address?.region);
    final detailController = TextEditingController(text: address?.detail);
    bool isDefault = address?.isDefault ?? false;

    final s = S.of(context);
    return showDialog<AddressItem>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [
          nameController,
          phoneController,
          regionController,
          detailController,
        ],
        child: StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              address == null
                  ? (s?.profileAddAddress ?? 'Add Address')
                  : (s?.profileEditAddress ?? 'Edit Address'),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: s?.profileRecipient ?? 'Recipient',
                      hintText:
                          s?.profileEnterRecipientName ??
                          'Enter recipient name',
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: s?.profilePhoneNumber ?? 'Phone Number',
                      hintText:
                          s?.profileEnterPhoneNumber ?? 'Enter phone number',
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  TextField(
                    controller: regionController,
                    decoration: InputDecoration(
                      labelText: s?.profileRegion ?? 'Region',
                      hintText:
                          s?.profileRegionHint ?? 'Province/City/District',
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  TextField(
                    controller: detailController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText:
                          s?.profileDetailedAddress ?? 'Detailed Address',
                      hintText:
                          s?.profileDetailedAddressHint ??
                          'Street, building number, etc.',
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  CheckboxListTile(
                    value: isDefault,
                    onChanged: (value) {
                      setDialogState(() {
                        isDefault = value ?? false;
                      });
                    },
                    title: Text(
                      s?.profileSetAsDefaultAddress ?? 'Set as default address',
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(s?.commonCancel ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () {
                  if (nameController.text.isEmpty ||
                      phoneController.text.isEmpty ||
                      regionController.text.isEmpty ||
                      detailController.text.isEmpty) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          s?.profilePleaseCompleteInfo ??
                              'Please complete all fields',
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(
                    dialogContext,
                    AddressItem(
                      name: nameController.text,
                      phone: phoneController.text,
                      region: regionController.text,
                      detail: detailController.text,
                      isDefault: isDefault,
                    ),
                  );
                },
                child: Text(s?.commonSave ?? 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 地址数据模型
class AddressItem {
  final String name;
  final String phone;
  final String region;
  final String detail;
  final bool isDefault;

  AddressItem({
    required this.name,
    required this.phone,
    required this.region,
    required this.detail,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'region': region,
    'detail': detail,
    'isDefault': isDefault,
  };

  String get fullAddress => '$region $detail';
}

/// 发票抬头管理页面
