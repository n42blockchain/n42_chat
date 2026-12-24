import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../core/utils/debug_log.dart';
import '../../widgets/common/chat_filter_chip.dart';

class InvoiceManagePage extends StatefulWidget {
  const InvoiceManagePage({super.key});

  @override
  State<InvoiceManagePage> createState() => InvoiceManagePageState();
}

class InvoiceManagePageState extends State<InvoiceManagePage> {
  List<InvoiceItem> _invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    try {
      final clientManager = getIt<MatrixClientManager>();
      final client = clientManager.client;

      if (client != null && client.isLogged()) {
        try {
          final data = await client.getAccountData(
            client.userID!,
            'n42.user.invoices',
          );
          if (!mounted) return;

          if (data['invoices'] != null) {
            final invoiceList = data['invoices'] as List;
            setState(() {
              _invoices = invoiceList.map((item) {
                final map = item as Map<String, dynamic>;
                return InvoiceItem(
                  type: (map['type'] as String?) ?? 'personal',
                  title: (map['title'] as String?) ?? '',
                  taxNumber: map['taxNumber'] as String?,
                  bankName: map['bankName'] as String?,
                  bankAccount: map['bankAccount'] as String?,
                  companyAddress: map['companyAddress'] as String?,
                  companyPhone: map['companyPhone'] as String?,
                  isDefault: (map['isDefault'] as bool?) ?? false,
                );
              }).toList();
              _isLoading = false;
            });
            return;
          }
        } catch (e) {
          debugLog('No saved invoices: $e');
        }
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugLog('Load invoices error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveInvoices() async {
    try {
      final clientManager = getIt<MatrixClientManager>();
      final client = clientManager.client;

      if (client != null && client.isLogged()) {
        final invoiceList = _invoices
            .map(
              (item) => {
                'type': item.type,
                'title': item.title,
                'taxNumber': item.taxNumber,
                'bankName': item.bankName,
                'bankAccount': item.bankAccount,
                'companyAddress': item.companyAddress,
                'companyPhone': item.companyPhone,
                'isDefault': item.isDefault,
              },
            )
            .toList();

        await client.setAccountData(client.userID!, 'n42.user.invoices', {
          'invoices': invoiceList,
        });
        debugLog('Invoices saved successfully');
      }
    } catch (e) {
      debugLog('Save invoices error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${S.of(context)?.profileSaveInvoiceFailed ?? 'Save invoice failed'}: $e',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        title: Text(S.of(context)?.profileMyInvoices ?? 'My Invoices'),
        backgroundColor: context.navBarColor,
        actions: [
          TextButton(
            onPressed: _addInvoice,
            child: Text(
              S.of(context)?.profileAddNew ?? 'Add New',
              style: TextStyle(color: AppColors.primaryOf(context)),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _invoices.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    S.of(context)?.profileNoInvoice ?? 'No invoice',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.3,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _addInvoice,
                    icon: const Icon(Icons.add),
                    label: Text(
                      S.of(context)?.profileAddInvoice ?? 'Add Invoice',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _invoices.length,
              itemBuilder: (context, index) {
                final invoice = _invoices[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: chatCardDecoration(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: invoice.type == 'company'
                                    ? AppColors.primaryOf(context)
                                          .withValues(alpha: 0.1)
                                    : AppColors.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                invoice.type == 'company'
                                    ? (S.of(context)?.profileCompany ??
                                          'Company')
                                    : (S.of(context)?.profilePersonal ??
                                          'Personal'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                  // Text-safe shades on the 10% tints
                                  // (orange on its tint was 2.0:1).
                                  color: invoice.type == 'company'
                                      ? AppColors.primaryOnTintOf(context)
                                      : ChatContrast.onTint(
                                          AppColors.warning,
                                          [context.surfaceColor],
                                          dark: context.isDarkMode,
                                          alpha: 0.1,
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                invoice.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            if (invoice.isDefault)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryOf(context)
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  S.of(context)?.profileDefaultLabel ??
                                      'Default',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.3,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primaryOnTintOf(context),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (invoice.taxNumber != null &&
                            invoice.taxNumber!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            '${S.of(context)?.profileTaxNumber ?? 'Tax Number'}: ${invoice.taxNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => _editInvoice(index),
                              child: Text(S.of(context)?.commonEdit ?? 'Edit'),
                            ),
                            TextButton(
                              onPressed: () => _deleteInvoice(index),
                              child: Text(
                                S.of(context)?.commonDelete ?? 'Delete',
                                // errorFill keeps 4.5:1 on light surfaces.
                                style: TextStyle(
                                  color: context.isDarkMode
                                      ? AppColors.error
                                      : AppColors.errorFill,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addInvoice() async {
    final result = await _showInvoiceEditor();
    if (result != null) {
      if (result.isDefault) {
        for (int i = 0; i < _invoices.length; i++) {
          if (_invoices[i].isDefault) {
            _invoices[i] = InvoiceItem(
              type: _invoices[i].type,
              title: _invoices[i].title,
              taxNumber: _invoices[i].taxNumber,
              bankName: _invoices[i].bankName,
              bankAccount: _invoices[i].bankAccount,
              companyAddress: _invoices[i].companyAddress,
              companyPhone: _invoices[i].companyPhone,
              isDefault: false,
            );
          }
        }
      }
      setState(() {
        _invoices.add(result);
      });
      await _saveInvoices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.profileInvoiceAdded ?? 'Invoice added',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _editInvoice(int index) async {
    final result = await _showInvoiceEditor(invoice: _invoices[index]);
    if (result != null) {
      if (result.isDefault) {
        for (int i = 0; i < _invoices.length; i++) {
          if (i != index && _invoices[i].isDefault) {
            _invoices[i] = InvoiceItem(
              type: _invoices[i].type,
              title: _invoices[i].title,
              taxNumber: _invoices[i].taxNumber,
              bankName: _invoices[i].bankName,
              bankAccount: _invoices[i].bankAccount,
              companyAddress: _invoices[i].companyAddress,
              companyPhone: _invoices[i].companyPhone,
              isDefault: false,
            );
          }
        }
      }
      setState(() {
        _invoices[index] = result;
      });
      await _saveInvoices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.profileInvoiceUpdated ?? 'Invoice updated',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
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
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() {
                _invoices.removeAt(index);
              });
              await _saveInvoices();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      S.of(context)?.profileInvoiceDeleted ?? 'Invoice deleted',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
            child: Text(
              S.of(context)?.commonDelete ?? 'Delete',
              style: TextStyle(
                color: context.isDarkMode
                    ? AppColors.error
                    : AppColors.errorFill,
              ),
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
}

/// 铃声选择页面
///
/// 使用设备系统铃声列表，确保所有铃声都可以正常播放
