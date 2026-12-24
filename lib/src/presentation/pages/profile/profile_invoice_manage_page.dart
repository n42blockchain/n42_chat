import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart' show Client, MatrixError, MatrixException;

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../core/utils/debug_log.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/profile/card_list_skeleton.dart';

class InvoiceManagePage extends StatefulWidget {
  const InvoiceManagePage({super.key});

  @override
  State<InvoiceManagePage> createState() => InvoiceManagePageState();
}

class InvoiceManagePageState extends State<InvoiceManagePage> {
  List<InvoiceItem> _invoices = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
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
      final loaded = await _fetchInvoices(client);
      if (!mounted) return;
      setState(() {
        _invoices = loaded;
        _isLoading = false;
      });
    } catch (e) {
      debugLog('Load invoices error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<List<InvoiceItem>> _fetchInvoices(Client client) async {
    final Map<String, Object?> data;
    try {
      data = await client.getAccountData(client.userID!, 'n42.user.invoices');
    } on MatrixException catch (e) {
      // Nothing saved yet. Any other failure must stay visible: showing an
      // empty list would let the next save overwrite the stored entries.
      if (e.error == MatrixError.M_NOT_FOUND) return [];
      rethrow;
    }
    final saved = data['invoices'] as List?;
    return [
      for (final item in saved ?? const [])
        _parseInvoiceItem(item as Map<String, dynamic>),
    ];
  }

  InvoiceItem _parseInvoiceItem(Map<String, dynamic> map) => InvoiceItem(
    type: (map['type'] as String?) ?? 'personal',
    title: (map['title'] as String?) ?? '',
    taxNumber: map['taxNumber'] as String?,
    bankName: map['bankName'] as String?,
    bankAccount: map['bankAccount'] as String?,
    companyAddress: map['companyAddress'] as String?,
    companyPhone: map['companyPhone'] as String?,
    isDefault: (map['isDefault'] as bool?) ?? false,
  );

  /// Shows [next] at once and restores the previous list when it cannot be
  /// stored.
  Future<void> _saveInvoices(
    List<InvoiceItem> next,
    String savedMessage,
  ) async {
    final previous = _invoices;
    setState(() => _invoices = next);
    String message;
    try {
      final client = getIt<MatrixClientManager>().client;
      if (client == null || !client.isLogged()) {
        throw StateError('Not logged in');
      }
      await client.setAccountData(client.userID!, 'n42.user.invoices', {
        'invoices': [for (final item in next) item.toJson()],
      });
      message = savedMessage;
    } catch (e) {
      debugLog('Save invoices error: $e');
      if (!mounted) return;
      setState(() => _invoices = previous);
      message =
          S.of(context)?.profileSaveInvoiceFailed(e) ?? 'Save invoice failed';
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
      appBar: N42AppBar(title: l10n?.profileMyInvoices ?? 'My Invoices'),
      bottomNavigationBar: _isLoading || _loadFailed
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppDimensions.spacing),
              child: N42Button.primary(
                text: l10n?.profileAddInvoice ?? 'Add Invoice',
                icon: Icons.add,
                onPressed: _addInvoice,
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
              onButtonPressed: _loadInvoices,
            )
          : _invoices.isEmpty
          ? N42EmptyState(
              icon: Icons.receipt_long_outlined,
              iconSize: 64,
              title: l10n?.profileNoInvoice ?? 'No invoice',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingM,
                AppDimensions.spacing,
                AppDimensions.spacingXL,
              ),
              itemCount: _invoices.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDimensions.spacingM),
              itemBuilder: (context, index) => _buildInvoiceCard(index),
            ),
    );
  }

  Widget _buildInvoiceCard(int index) {
    final invoice = _invoices[index];
    final l10n = S.of(context);
    final taxNumber = invoice.taxNumber ?? '';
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
          Text(
            invoice.title,
            style: AppTextStyles.headlineSmall.copyWith(
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Wrap(
            spacing: AppDimensions.spacingM,
            runSpacing: AppDimensions.spacingXS,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                invoice.type == 'company'
                    ? (l10n?.profileCompany ?? 'Company')
                    : (l10n?.profilePersonal ?? 'Personal'),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textSecondary,
                ),
              ),
              if (invoice.isDefault)
                _buildTag(l10n?.profileDefaultLabel ?? 'Default'),
            ],
          ),
          if (taxNumber.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              '${l10n?.profileTaxNumber ?? 'Tax Number'}: $taxNumber',
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
          ],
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
          onPressed: () => _editInvoice(index),
          child: Text(S.of(context)?.commonEdit ?? 'Edit'),
        ),
        TextButton(
          onPressed: () => _deleteInvoice(index),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.errorTextOf(context),
          ),
          child: Text(S.of(context)?.commonDelete ?? 'Delete'),
        ),
      ],
    );
  }

  /// At most one entry is the default.
  InvoiceItem _demote(InvoiceItem item, {required bool newDefault}) =>
      newDefault && item.isDefault
      ? _parseInvoiceItem({...item.toJson(), 'isDefault': false})
      : item;

  Future<void> _addInvoice() async {
    final result = await _showInvoiceEditor();
    if (result == null || !mounted) return;
    await _saveInvoices([
      for (final item in _invoices) _demote(item, newDefault: result.isDefault),
      result,
    ], S.of(context)?.profileInvoiceAdded ?? 'Invoice added');
  }

  Future<void> _editInvoice(int index) async {
    final result = await _showInvoiceEditor(invoice: _invoices[index]);
    if (result == null || !mounted) return;
    await _saveInvoices([
      for (var i = 0; i < _invoices.length; i++)
        i == index
            ? result
            : _demote(_invoices[i], newDefault: result.isDefault),
    ], S.of(context)?.profileInvoiceUpdated ?? 'Invoice updated');
  }

  void _deleteInvoice(int index) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.profileDeleteInvoice ?? 'Delete Invoice'),
        content: Text(
          S.of(context)?.profileConfirmDeleteInvoice ??
              'Are you sure you want to delete this invoice?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _saveInvoices(
                [..._invoices]..removeAt(index),
                S.of(context)?.profileInvoiceDeleted ?? 'Invoice deleted',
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

  Future<InvoiceItem?> _showInvoiceEditor({InvoiceItem? invoice}) async {
    return showDialog<InvoiceItem>(
      context: context,
      builder: (_) => _InvoiceEditorDialog(invoice: invoice),
    );
  }
}

class _InvoiceEditorDialog extends StatefulWidget {
  const _InvoiceEditorDialog({this.invoice});

  final InvoiceItem? invoice;

  @override
  State<_InvoiceEditorDialog> createState() => _InvoiceEditorDialogState();
}

class _InvoiceEditorDialogState extends State<_InvoiceEditorDialog> {
  late String _type;
  late bool _isDefault;
  late final TextEditingController _titleController;
  late final TextEditingController _taxNumberController;
  late final TextEditingController _bankNameController;
  late final TextEditingController _bankAccountController;
  late final TextEditingController _companyAddressController;
  late final TextEditingController _companyPhoneController;

  @override
  void initState() {
    super.initState();
    final invoice = widget.invoice;
    _type = invoice?.type ?? 'personal';
    _isDefault = invoice?.isDefault ?? false;
    _titleController = TextEditingController(text: invoice?.title);
    _taxNumberController = TextEditingController(text: invoice?.taxNumber);
    _bankNameController = TextEditingController(text: invoice?.bankName);
    _bankAccountController = TextEditingController(text: invoice?.bankAccount);
    _companyAddressController = TextEditingController(
      text: invoice?.companyAddress,
    );
    _companyPhoneController = TextEditingController(
      text: invoice?.companyPhone,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _taxNumberController.dispose();
    _bankNameController.dispose();
    _bankAccountController.dispose();
    _companyAddressController.dispose();
    _companyPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(
          widget.invoice == null
              ? (s?.profileAddInvoice ?? 'Add Invoice')
              : (s?.profileEditInvoice ?? 'Edit Invoice'),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text('${s?.profileInvoiceType ?? 'Invoice Type'}: '),
                  ChatFilterChip(
                    label: s?.profilePersonal ?? 'Personal',
                    selected: _type == 'personal',
                    onSelected: (selected) {
                      if (selected) setDialogState(() => _type = 'personal');
                    },
                  ),
                  ChatFilterChip(
                    label: s?.profileCompany ?? 'Company',
                    selected: _type == 'company',
                    onSelected: (selected) {
                      if (selected) setDialogState(() => _type = 'company');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: _type == 'company'
                      ? (s?.profileCompanyName ?? 'Company Name')
                      : (s?.profilePersonalName ?? 'Personal Name'),
                  hintText: _type == 'company'
                      ? (s?.profileEnterCompanyName ?? 'Enter company name')
                      : (s?.profileEnterName ?? 'Enter name'),
                ),
              ),
              if (_type == 'company') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _taxNumberController,
                  decoration: InputDecoration(
                    labelText: s?.profileTaxIdNumber ?? 'Tax ID Number',
                    hintText:
                        s?.profileEnterTaxIdNumber ?? 'Enter tax ID number',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankNameController,
                  decoration: InputDecoration(
                    labelText:
                        s?.profileBankNameOptional ?? 'Bank Name (Optional)',
                    hintText: s?.profileEnterBankName ?? 'Enter bank name',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bankAccountController,
                  decoration: InputDecoration(
                    labelText:
                        s?.profileBankAccountOptional ??
                        'Bank Account (Optional)',
                    hintText:
                        s?.profileEnterBankAccount ?? 'Enter bank account',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _companyAddressController,
                  decoration: InputDecoration(
                    labelText:
                        s?.profileCompanyAddressOptional ??
                        'Company Address (Optional)',
                    hintText:
                        s?.profileEnterCompanyAddress ??
                        'Enter company address',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _companyPhoneController,
                  decoration: InputDecoration(
                    labelText:
                        s?.profileCompanyPhoneOptional ??
                        'Company Phone (Optional)',
                    hintText:
                        s?.profileEnterCompanyPhone ?? 'Enter company phone',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _isDefault,
                onChanged: (value) =>
                    setDialogState(() => _isDefault = value ?? false),
                title: Text(
                  s?.profileSetAsDefaultInvoice ?? 'Set as default invoice',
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
              if (_titleController.text.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      _type == 'company'
                          ? (s?.profileEnterCompanyName ?? 'Enter company name')
                          : (s?.profileEnterName ?? 'Enter name'),
                    ),
                  ),
                );
                return;
              }
              if (_type == 'company' && _taxNumberController.text.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      s?.profileEnterTaxIdNumber ?? 'Enter tax ID number',
                    ),
                  ),
                );
                return;
              }
              Navigator.pop(
                dialogContext,
                InvoiceItem(
                  type: _type,
                  title: _titleController.text,
                  taxNumber: _type == 'company'
                      ? _taxNumberController.text
                      : null,
                  bankName: _type == 'company'
                      ? _bankNameController.text
                      : null,
                  bankAccount: _type == 'company'
                      ? _bankAccountController.text
                      : null,
                  companyAddress: _type == 'company'
                      ? _companyAddressController.text
                      : null,
                  companyPhone: _type == 'company'
                      ? _companyPhoneController.text
                      : null,
                  isDefault: _isDefault,
                ),
              );
            },
            child: Text(s?.commonSave ?? 'Save'),
          ),
        ],
      ),
    );
  }
}

/// 发票抬头数据模型
class InvoiceItem {
  final String type; // 'personal' or 'company'
  final String title;
  final String? taxNumber;
  final String? bankName;
  final String? bankAccount;
  final String? companyAddress;
  final String? companyPhone;
  final bool isDefault;

  InvoiceItem({
    required this.type,
    required this.title,
    this.taxNumber,
    this.bankName,
    this.bankAccount,
    this.companyAddress,
    this.companyPhone,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'taxNumber': taxNumber,
    'bankName': bankName,
    'bankAccount': bankAccount,
    'companyAddress': companyAddress,
    'companyPhone': companyPhone,
    'isDefault': isDefault,
  };
}

/// 铃声选择页面
///
/// 使用设备系统铃声列表，确保所有铃声都可以正常播放
