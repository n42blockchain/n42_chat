// ignore_for_file: invalid_use_of_protected_member
part of 'chat_page.dart';

/// 消息事件处理相关方法（消息点击、头像、红包、名片、位置、媒体查看等）
extension _ChatPageEventHandlersMethods on _ChatPageState {
  Future<void> _openChatHistorySearch({String initialQuery = ''}) async {
    final selectedMessageId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => BlocProvider<SearchBloc>(
          create: (_) => getIt<SearchBloc>(),
          child: ChatSearchPage(
            roomId: widget.conversation.id,
            initialQuery: initialQuery,
            returnSelectedMessageId: true,
          ),
        ),
      ),
    );

    if (!mounted || selectedMessageId == null || selectedMessageId.isEmpty) {
      return;
    }

    await _scrollToMessage(selectedMessageId);
  }

  void _onMessageTap(MessageEntity message) {
    // 阅后即焚消息：接收方首次查看时触发销毁倒计时
    if (message.isSelfDestructing &&
        !message.isDestructionStarted &&
        !message.isFromMe) {
      context.read<ChatBloc>().add(StartMessageDestruction(message.id));
    }

    // 处理消息点击（如查看图片、播放视频、播放语音等）
    switch (message.type) {
      case MessageType.encrypted:
        final client = MatrixClientManager.instance.client;
        if (client == null || !client.isLogged()) return;
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SecuritySettingsPage(
              e2eeManager: E2EEManager(client),
              keyBackupService: KeyBackupService(client),
              restoreKeysOnOpen: true,
            ),
          ),
        );
        break;
      case MessageType.image:
        _viewImage(message);
        break;
      case MessageType.video:
        _playVideo(message);
        break;
      case MessageType.audio:
        // 语音消息在 MessageItem 内部处理
        break;
      case MessageType.file:
        _openFile(message);
        break;
      case MessageType.location:
        _viewLocation(message);
        break;
      case MessageType.music:
        _playMusic(message);
        break;
      case MessageType.transfer:
        _onTransferTap(message);
        break;
      case MessageType.paymentRequest:
        _onPaymentRequestTap(message);
        break;
      default:
        break;
    }
  }

  /// 播放音乐
  void _playMusic(MessageEntity message) {
    final url = message.metadata?.musicUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri == null) return;
      // 只允许 http/https scheme，防止恶意 URL
      if (uri.scheme != 'http' && uri.scheme != 'https') return;
      launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// 红包消息点击
  void _onRedPacketTap(MessageEntity message) {
    final metadata = message.metadata;
    final status = metadata?.transferStatus ?? 'pending';
    final greeting = message.content.isNotEmpty
        ? message.content
        : (S.of(context)?.chatRedPacketGreeting ?? 'Best wishes');
    final amount = metadata?.amount;
    final token = metadata?.token ?? 'CNY';
    final redPacketId = metadata?.redPacketId ?? message.id;

    // 获取发送者显示名称（优先使用备注名）
    final senderName = RemarkService.instance.getDisplayName(
      message.senderId,
      message.senderName,
    );

    // 判断红包状态
    OpenRedPacketStatus redPacketStatus;
    switch (status) {
      case 'opened':
        redPacketStatus = OpenRedPacketStatus.opened;
        break;
      case 'expired':
        redPacketStatus = OpenRedPacketStatus.expired;
        break;
      case 'empty':
        redPacketStatus = OpenRedPacketStatus.empty;
        break;
      default:
        redPacketStatus = OpenRedPacketStatus.canOpen;
    }

    // 如果已经领取，直接显示红包详情页
    if (redPacketStatus == OpenRedPacketStatus.opened) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RedPacketDetailPage(
            senderName: senderName,
            senderAvatar: message.senderAvatarUrl,
            greeting: greeting,
            claimedAmount: amount,
            token: token,
            isClaimed: true,
            claimers: [
              // 当前用户作为领取者
              RedPacketClaimer(
                name: _getDisplayName(),
                amount: amount ?? '0',
                claimTime: _formatTime(DateTime.now()),
              ),
            ],
          ),
        ),
      );
      return;
    }

    // 显示开红包弹窗
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => OpenRedPacketDialog(
        senderName: senderName,
        senderAvatar: message.senderAvatarUrl,
        greeting: greeting,
        status: redPacketStatus,
        claimedAmount: amount,
        token: token,
        onOpen: () async {
          try {
            final redPacketService = getIt<IRedPacketService>();
            final currentUserId =
                await getIt<IMessageRepository>().getCurrentUserId() ?? '';
            final claim = await ChatQuality.measure(
              ChatMetric.redPacket,
              () => redPacketService.claimRedPacket(
                redPacketId: redPacketId,
                userId: currentUserId,
                userName: _getDisplayName(),
              ),
              outcome: (claim) =>
                  claim == null ? ChatOutcome.unknown : ChatOutcome.success,
            );
            if (claim != null && mounted && ctx.mounted) {
              Navigator.of(ctx).pop();
              if (!mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RedPacketDetailPage(
                    senderName: senderName,
                    senderAvatar: message.senderAvatarUrl,
                    greeting: greeting,
                    claimedAmount: claim.amount.toStringAsFixed(2),
                    token: token,
                    isClaimed: true,
                    claimers: [
                      RedPacketClaimer(
                        name: _getDisplayName(),
                        amount: claim.amount.toStringAsFixed(2),
                        claimTime: _formatTime(claim.claimedAt),
                      ),
                    ],
                  ),
                ),
              );
            }
          } catch (e) {
            debugLog('Red packet claim error: $e');
          }
        },
        onViewDetails: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RedPacketDetailPage(
                senderName: senderName,
                senderAvatar: message.senderAvatarUrl,
                greeting: greeting,
                claimedAmount: amount,
                token: token,
                isClaimed: true,
                claimers: [
                  RedPacketClaimer(
                    name: _getDisplayName(),
                    amount: amount ?? '0',
                    claimTime: _formatTime(DateTime.now()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _onPaymentRequestTap(MessageEntity message) async {
    final metadata = message.metadata;
    final requestId = metadata?.paymentRequestId;
    final receiverAddress = metadata?.paymentReceiverAddress;
    final amount = metadata?.amount;
    final token = metadata?.token;
    final paymentStatus = resolvePaymentRequestStatus(metadata);

    if (requestId == null ||
        requestId.isEmpty ||
        receiverAddress == null ||
        receiverAddress.isEmpty ||
        amount == null ||
        amount.isEmpty ||
        token == null ||
        token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferPaymentRequestUnavailable ??
                'Payment request is unavailable',
          ),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.warning),
        ),
      );
      return;
    }

    if (paymentStatus == PaymentRequestLifecycleStatus.paid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3PaymentAlreadySent ?? 'Payment already sent',
          ),
        ),
      );
      return;
    }

    if (paymentStatus == PaymentRequestLifecycleStatus.expired) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonExpired ?? 'Expired'),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.warning),
        ),
      );
      return;
    }

    if (message.isFromMe) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonWaitingToReceive ?? 'Waiting to receive',
          ),
        ),
      );
      return;
    }

    final roomTransfers = await getIt<ITransferRepository>().getTransfersByRoom(
      widget.conversation.id,
    );
    final existingFulfillment = roomTransfers.where((transfer) {
      if (transfer.memo != '支付请求: $requestId') {
        return false;
      }
      return transfer.status == TransferStatus.pending ||
          transfer.status == TransferStatus.completed;
    }).toList();

    if (!mounted) return;

    if (existingFulfillment.isNotEmpty) {
      final hasCompleted = existingFulfillment.any(
        (transfer) => transfer.status == TransferStatus.completed,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasCompleted
                ? (S.of(context)?.ui3PaymentAlreadySent ??
                      'Payment already sent')
                : (S.of(context)?.ui3PaymentProcessing ??
                      'Payment is processing'),
          ),
        ),
      );
      return;
    }

    final paymentRequest = PaymentRequest(
      requestId: requestId,
      amount: amount,
      token: token,
      receiverAddress: receiverAddress,
      memo: message.content.isNotEmpty ? message.content : null,
      qrCodeData: receiverAddress,
      createdAt: message.timestamp,
      expiresAt: metadata?.paymentRequestExpiresAt,
      chain: metadata?.paymentChain,
      network: metadata?.paymentNetwork,
      assetType: metadata?.paymentAssetType,
      assetId: metadata?.paymentAssetId,
    );

    if (!mounted) return;

    await Navigator.of(context).push<TransferEntity>(
      MaterialPageRoute<TransferEntity>(
        builder: (_) => BlocProvider(
          create: (_) => getIt<TransferBloc>(),
          child: TransferPage(
            roomId: widget.conversation.id,
            recipientAddress: receiverAddress,
            recipientName: RemarkService.instance.getDisplayName(
              message.senderId,
              message.senderName,
            ),
            paymentRequest: paymentRequest,
          ),
        ),
      ),
    );
  }

  Future<void> _onTransferTap(MessageEntity message) async {
    final metadata = message.metadata;
    final amount = metadata?.amount ?? '--';
    final token = metadata?.token ?? '--';
    final txHash = metadata?.txHash;
    WalletTransferReceiptResult? receiptResult;
    var isVerifying = false;

    final canVerify =
        metadata != null &&
        txHash?.isNotEmpty == true &&
        metadata.transferSenderAddress?.isNotEmpty == true &&
        metadata.transferReceiverAddress?.isNotEmpty == true &&
        metadata.paymentChain?.isNotEmpty == true &&
        metadata.paymentNetwork?.isNotEmpty == true &&
        metadata.paymentAssetType?.isNotEmpty == true &&
        metadata.amount?.isNotEmpty == true;

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          // Scrolls when the receipt details outgrow the default sheet height
          // (9/16 of the screen) on small phones or with large text.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.of(context)?.commonTransfer ?? 'Transfer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacing),
                Text('$amount $token'),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  S
                          .of(context)
                          ?.ui3ChainStatus(
                            _receiptStatusLabel(receiptResult),
                          ) ??
                      'Chain status: ${_receiptStatusLabel(receiptResult)}',
                ),
                if (receiptResult != null &&
                    receiptResult!.state ==
                        WalletTransferReceiptState.confirmed)
                  Text(
                    S
                            .of(context)
                            ?.ui3ConfirmationsCount(
                              receiptResult!.confirmations,
                              receiptResult!.requiredConfirmations,
                            ) ??
                        'Confirmed: ${receiptResult!.confirmations} / '
                            '${receiptResult!.requiredConfirmations} blocks',
                  ),
                if (txHash?.isNotEmpty == true) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  SelectableText(txHash!),
                  const SizedBox(height: AppDimensions.spacingM),
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: txHash));
                      if (!ctx.mounted || !mounted) return;
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(S.of(context)?.chatCopied ?? 'Copied'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(
                      S.of(context)?.ui3CopyTxHash ?? 'Copy transaction hash',
                    ),
                  ),
                ],
                if (canVerify) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  FilledButton.icon(
                    onPressed: isVerifying
                        ? null
                        : () async {
                            setModalState(() => isVerifying = true);
                            final result = await _verifyTransferReceipt(
                              metadata,
                            );
                            if (!ctx.mounted) return;
                            setModalState(() {
                              receiptResult = result;
                              isVerifying = false;
                            });
                          },
                    icon: isVerifying
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_outlined),
                    label: Text(
                      receiptResult?.state ==
                              WalletTransferReceiptState.confirmed
                          ? (S.of(context)?.ui3VerifyAgain ?? 'Verify again')
                          : (S.of(context)?.ui3VerifyOnChain ??
                                'Verify on chain'),
                    ),
                  ),
                ] else ...[
                  Text(
                    S.of(context)?.ui3TransferMissingChainDetails ?? 'This transfer does not include exact chain and asset details.',
                  ),
                ],
                if (receiptResult != null) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(S.of(context)?.commonClose ?? 'Close'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<WalletTransferReceiptResult> _verifyTransferReceipt(
    MessageMetadata metadata,
  ) async {
    try {
      final repository = getIt<ITransferRepository>();
      if (repository is! ITransferReceiptRepository) {
        return const WalletTransferReceiptResult(
          WalletTransferReceiptState.unsupported,
        );
      }
      return await (repository as ITransferReceiptRepository)
          .verifyTransferReceipt(
            WalletTransferReceiptRequest(
              transactionHash: metadata.txHash!,
              senderAddress: metadata.transferSenderAddress!,
              receiverAddress: metadata.transferReceiverAddress!,
              amount: metadata.amount!,
              chain: metadata.paymentChain!,
              network: metadata.paymentNetwork!,
              assetType: metadata.paymentAssetType!,
              assetId: metadata.paymentAssetId,
            ),
          );
    } catch (_) {
      return const WalletTransferReceiptResult(
        WalletTransferReceiptState.unavailable,
      );
    }
  }

  String _receiptStatusLabel(
    WalletTransferReceiptResult? result,
  ) => switch (result?.state) {
    null => S.of(context)?.ui3NotChecked ?? 'Not checked',
    WalletTransferReceiptState.pending =>
      S.of(context)?.ui3ReceiptPending ?? 'Pending on chain',
    WalletTransferReceiptState.confirmed =>
      S.of(context)?.ui3ReceiptConfirmed ?? 'Confirmed',
    WalletTransferReceiptState.failed =>
      S.of(context)?.ui3ReceiptFailed ?? 'Failed on chain',
    WalletTransferReceiptState.mismatch =>
      S.of(context)?.ui3ReceiptMismatch ?? 'Transaction details do not match',
    WalletTransferReceiptState.unsupported =>
      S.of(context)?.ui3ReceiptUnsupported ?? 'Chain verification unsupported',
    WalletTransferReceiptState.unavailable =>
      S.of(context)?.ui3ReceiptUnavailable ?? 'Verification unavailable',
  };

  /// 名片消息点击 - 跳转到用户资料页添加好友
  void _onContactCardTap(
    String contactId,
    String contactName,
    String? avatarUrl,
  ) {
    debugLog(
      'Contact card tapped: $contactName ($contactId), avatar: $avatarUrl',
    );

    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    // 跳转到联系人详情页面
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) {
          final page = ContactDetailPage(
            userId: contactId,
            displayName: contactName,
            avatarUrl: avatarUrl,
            onSendMessage: () {
              Navigator.of(ctx).pop();
            },
          );

          // 如果有 ContactBloc，传递它
          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );
  }

  /// 查看图片
  void _viewImage(MessageEntity message) {
    String? imageUrl = message.metadata?.httpUrl;

    // 如果 httpUrl 为空，尝试从 mediaUrl 转换
    if (imageUrl == null || imageUrl.isEmpty) {
      final mxcUrl = message.metadata?.mediaUrl;
      if (mxcUrl != null && mxcUrl.startsWith('mxc://')) {
        imageUrl = _convertMxcToHttpUrl(mxcUrl);
      }
    }

    if (imageUrl == null || imageUrl.isEmpty) {
      debugLog('_viewImage: No valid URL found for image');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ImageViewerPage(
          imageUrl: imageUrl!,
          heroTag: message.id,
          message: message,
          onForwardText: (text) =>
              _forwardMessage(_imageTextMessage(message, text)),
          onFavoriteText: (text) => _favoriteImageText(message, text),
          onSearchText: (text) =>
              unawaited(_openChatHistorySearch(initialQuery: text)),
        ),
      ),
    );
  }

  /// 播放视频
  void _playVideo(MessageEntity message) {
    debugLog('=== _playVideo called ===');
    debugLog('Message ID: ${message.id}');
    debugLog('Message type: ${message.type}');
    debugLog('Metadata httpUrl: ${message.metadata?.httpUrl}');
    debugLog('Metadata mediaUrl: ${message.metadata?.mediaUrl}');
    debugLog('Metadata thumbnailUrl: ${message.metadata?.thumbnailUrl}');

    String? videoUrl = message.metadata?.httpUrl;

    // 如果 httpUrl 为空，尝试从 mediaUrl 转换
    if (videoUrl == null || videoUrl.isEmpty) {
      final mxcUrl = message.metadata?.mediaUrl;
      debugLog('httpUrl is empty, trying to convert from mxcUrl: $mxcUrl');
      if (mxcUrl != null && mxcUrl.startsWith('mxc://')) {
        videoUrl = _convertMxcToHttpUrl(mxcUrl);
        debugLog('Converted to httpUrl: $videoUrl');
      }
    }

    if (videoUrl == null || videoUrl.isEmpty) {
      debugLog('ERROR: Video URL is still empty after conversion attempt');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.chatInvalidVideoUrl ?? 'Invalid video URL',
          ),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.warning),
        ),
      );
      return;
    }

    // 也转换缩略图 URL
    String? thumbnailUrl = message.metadata?.thumbnailUrl;
    if (thumbnailUrl != null && thumbnailUrl.startsWith('mxc://')) {
      thumbnailUrl = _convertMxcToHttpUrl(thumbnailUrl);
    }
    debugLog('Final videoUrl: $videoUrl');
    debugLog('Final thumbnailUrl: $thumbnailUrl');

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            VideoPlayerPage(videoUrl: videoUrl!, thumbnailUrl: thumbnailUrl),
      ),
    );
  }

  /// 打开文件
  void _openFile(MessageEntity message) {
    String? fileUrl = message.metadata?.httpUrl;

    // 如果 httpUrl 为空，尝试从 mediaUrl 转换
    if (fileUrl == null || fileUrl.isEmpty) {
      final mxcUrl = message.metadata?.mediaUrl;
      if (mxcUrl != null && mxcUrl.startsWith('mxc://')) {
        fileUrl = _convertMxcToHttpUrl(mxcUrl);
      }
    }

    final fileName =
        message.metadata?.fileName ??
        (S.of(context)?.chatUnknownFile ?? 'Unknown file');
    final mimeType = message.metadata?.mimeType ?? '';

    // PDF 文件使用内置预览器（检查文件名后缀和 MIME 类型）
    final isPdf =
        fileName.toLowerCase().endsWith('.pdf') ||
        mimeType == 'application/pdf';
    final hasEncryption =
        message.metadata?.encryptKey != null ||
        message.metadata?.encryptIv != null ||
        message.metadata?.encryptSha256 != null;
    if (isPdf && fileUrl != null && !hasEncryption) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PdfViewerPage(
            fileName: fileName,
            url: fileUrl,
            headers: _buildAuthHeaders(fileUrl),
          ),
        ),
      );
      return;
    }

    final isTextDocument = _isPreviewableTextDocument(
      fileName: fileName,
      mimeType: mimeType,
    );
    if (isTextDocument && fileUrl != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TextDocumentPreviewPage(
            fileName: fileName,
            url: fileUrl!,
            headers: _buildAuthHeaders(fileUrl),
            encryptKey: message.metadata?.encryptKey,
            encryptIv: message.metadata?.encryptIv,
            encryptSha256: message.metadata?.encryptSha256,
          ),
        ),
      );
      return;
    }

    if (fileUrl == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${S.of(context)?.chatDownloadFile ?? 'Download file'}: $fileName',
        ),
        action: SnackBarAction(
          label: S.of(context)?.chatDownload ?? 'Download',
          onPressed: () async {
            try {
              final downloadService = getIt<DownloadService>();
              final downloadDir = await DownloadService.getDownloadDirectory();
              final safeName = fileName.split(RegExp(r'[/\\]')).last;
              final directory = Directory(downloadDir);
              await directory.create(recursive: true);
              final target = await directory.createTemp('attachment-');
              final savePath =
                  '${target.path}/${safeName.isEmpty || safeName == "." || safeName == ".." ? "attachment" : safeName}';

              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(S.of(context)?.downloading ?? 'Downloading...'),
                  duration: const Duration(seconds: 1),
                ),
              );

              final taskId = await downloadService.download(
                url: fileUrl!,
                savePath: savePath,
                fileName: fileName,
                headers: _buildAuthHeaders(fileUrl),
                encryptKey: message.metadata?.encryptKey,
                encryptIv: message.metadata?.encryptIv,
                encryptSha256: message.metadata?.encryptSha256,
              );
              final task = await downloadService.waitForTaskCompletion(taskId);
              if (task.status != DownloadStatus.completed) {
                throw Exception(task.error ?? 'Download failed');
              }

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      S.of(context)?.downloadComplete ?? 'Download complete',
                    ),
                    action: SnackBarAction(
                      label: S.of(context)?.ui3OpenOrSave ?? 'Open / Save',
                      onPressed: () async {
                        try {
                          final box = context.findRenderObject() as RenderBox?;
                          await SharePlus.instance.share(
                            ShareParams(
                              files: [XFile(savePath)],
                              sharePositionOrigin: box == null
                                  ? null
                                  : box.localToGlobal(Offset.zero) & box.size,
                            ),
                          );
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  S.of(context)?.ui3UnableToOpenFile ??
                                      'Unable to open this file.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    duration: const Duration(seconds: 8),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${S.of(context)?.downloadFailed ?? 'Download failed'}: $e',
                    ),
                    backgroundColor: AppColors.errorFill,
                  ),
                );
              }
            }
          },
        ),
      ),
    );
  }

  bool _isPreviewableTextDocument({
    required String fileName,
    required String mimeType,
  }) {
    final lowerName = fileName.toLowerCase();
    const previewableExtensions = {
      '.txt',
      '.md',
      '.markdown',
      '.json',
      '.log',
      '.csv',
      '.yaml',
      '.yml',
      '.xml',
      '.html',
      '.htm',
      '.js',
      '.ts',
      '.dart',
      '.java',
      '.kt',
      '.swift',
      '.go',
      '.rs',
      '.py',
      '.sql',
    };

    if (mimeType.startsWith('text/')) {
      return true;
    }
    if (mimeType.contains('json') ||
        mimeType.contains('xml') ||
        mimeType.contains('yaml')) {
      return true;
    }
    return previewableExtensions.any(lowerName.endsWith);
  }

  Map<String, String> _buildAuthHeaders(String? url) {
    return mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
      url,
      client: MatrixClientManager.instance.client,
    );
  }

  /// 查看位置
  void _viewLocation(MessageEntity message) {
    final metadata = message.metadata;
    final lat = metadata?.latitude;
    final lng = metadata?.longitude;

    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.chatInvalidLocation ?? 'Invalid location',
          ),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.warning),
        ),
      );
      return;
    }

    // 解析位置名称
    String locationName = message.content;
    if (locationName.isEmpty ||
        locationName.startsWith('geo:') ||
        locationName.contains('Location was shared')) {
      locationName = S.of(context)?.chatMyLocation ?? 'My Location';
    }

    // 打开微信风格的位置详情页面
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => ChatLocationDetailPage(
          latitude: lat,
          longitude: lng,
          locationName: locationName,
        ),
      ),
    );
  }

  void _onAvatarTap(MessageEntity message) {
    // 点击头像查看用户资料
    if (message.isFromMe) {
      // 点击自己的头像，可以跳转到个人资料页
      return;
    }

    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    // 获取备注名
    String displayName = message.senderName;
    if (contactBloc != null) {
      final state = contactBloc.state;
      if (state.isLoaded) {
        final contact = state.contacts.cast<ContactEntity?>().firstWhere(
          (c) => c?.userId == message.senderId,
          orElse: () => null,
        );
        if (contact != null) {
          displayName = contact.effectiveDisplayName;
        }
      }
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) {
          final page = ContactDetailPage(
            userId: message.senderId,
            displayName: displayName,
            avatarUrl: message.senderAvatarUrl,
            onSendMessage: () {
              Navigator.of(ctx).pop();
            },
          );

          // 如果有 ContactBloc，传递它
          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );
  }

  /// 双击头像拍一拍
  void _onAvatarDoubleTap(MessageEntity message) async {
    try {
      String myDisplayName = S.of(context)?.commonMe ?? 'Me';
      String? myPokeText;
      String? myUserId;

      // 直接从仓库获取用户资料（更可靠，不依赖 AuthBloc Provider）
      try {
        final authRepository = getIt<IAuthRepository>();

        // 获取当前用户基本信息
        final currentUser = authRepository.currentUser;
        myDisplayName =
            currentUser?.displayName ?? (S.of(context)?.commonMe ?? 'Me');
        myUserId = currentUser?.userId;

        debugLog(
          'Poke: currentUser.displayName=$myDisplayName, userId=$myUserId',
        );

        // 从仓库获取 pokeText
        final profileData = await authRepository.getUserProfileData();
        myPokeText = profileData?['pokeText'] as String?;
        debugLog(
          'Poke from repository: pokeText=$myPokeText, fullData=$profileData',
        );
      } catch (e) {
        debugLog('Poke: Failed to get user info: $e');
      }

      // 获取被拍用户的显示名（优先使用备注名）
      final targetName = RemarkService.instance.getDisplayName(
        message.senderId,
        message.senderName,
      );
      final targetUserId = message.senderId;

      debugLog(
        'Poke: targetName=$targetName, targetUserId=$targetUserId, finalPokeText=$myPokeText',
      );

      // 微信风格的拍一拍效果
      // 1. 触发震动反馈
      unawaited(HapticFeedback.mediumImpact());

      // 2. 发送拍一拍系统消息
      // 微信规则：使用拍人者自己设置的后缀
      // 例如：我设置了"的头"，我拍星驰，显示"我 拍了拍 星驰的头"
      _sendPokeMessage(
        pokerName: myDisplayName,
        targetName: targetName,
        targetUserId: targetUserId,
        pokeText: myPokeText,
      );

      // 3. 显示拍一拍动画效果（SnackBar）
      _showPokeAnimation(message, myPokeText: myPokeText);
    } catch (e) {
      debugLog('Poke error: $e');
    }
  }

  /// 发送拍一拍消息
  void _sendPokeMessage({
    required String pokerName,
    required String targetName,
    required String targetUserId,
    String? pokeText,
  }) {
    debugLog(
      'Sending poke message: pokerName=$pokerName, targetName=$targetName, pokeText=$pokeText',
    );

    // 使用新的 SendPokeMessage 事件，让 ChatBloc 处理 pokeText 的获取
    context.read<ChatBloc>().add(
      SendPokeMessage(
        pokerName: pokerName,
        targetUserId: targetUserId,
        targetName: targetName,
        pokerPokeText: pokeText,
      ),
    );
  }

  /// 显示拍一拍动画效果
  void _showPokeAnimation(MessageEntity message, {String? myPokeText}) {
    // 显示一个简短的提示（使用自己设置的后缀）
    // 格式：拍了拍「星驰」的头（如果设置了后缀"的头"）
    // 优先使用备注名
    final targetDisplayName = RemarkService.instance.getDisplayName(
      message.senderId,
      message.senderName,
    );
    debugLog(
      'ShowPokeAnimation: targetName=$targetDisplayName, myPokeText=$myPokeText',
    );

    final displayText =
        S.of(context)?.chatPokedSomeone(targetDisplayName, myPokeText ?? '') ??
        'poked $targetDisplayName${myPokeText ?? ''}';

    debugLog('ShowPokeAnimation: displayText=$displayText');

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.touch_app, color: Colors.white, size: 18),
            const SizedBox(width: AppDimensions.spacingS),
            Flexible(child: Text(displayText)),
          ],
        ),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black87,
        margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
      ),
    );
  }

  void _onResend(MessageEntity message) {
    context.read<ChatBloc>().add(ResendMessage(message.id));
  }

  /// 导航到线程详情页
  void _navigateToThread(MessageEntity message) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailPage(
          roomId: widget.conversation.id,
          threadRootEventId: message.id,
        ),
      ),
    );
  }

  /// 打开聊天设置页面
  void _openChatSettings() async {
    final settingsBloc = context.read<ChatBloc>();
    final settingsRoomId = widget.conversation.id;
    final settingsSessionIsCurrent = settingsBloc.captureCurrentSession();
    final recoveryOrigin = _scheduledOrigin;
    bool canClearHistory() =>
        mounted &&
        settingsSessionIsCurrent() &&
        !settingsBloc.isClosed &&
        settingsBloc.state.roomId == settingsRoomId &&
        recoveryOrigin?.isCurrent == true;
    final recoveryOwner = _currentUserId;
    final openingRevision = _draftRevision;
    final openingInput = _inputController.value;
    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    // 检查是否可以踢人和修改群设置（群主/管理员）
    bool canKickMembers = false;
    bool canChangeSettings = false;
    if (widget.conversation.isGroup) {
      try {
        final groupRepository = getIt<IGroupRepository>();
        final group = await groupRepository.getGroup(widget.conversation.id);
        canKickMembers = group?.canKick ?? false;
        canChangeSettings = group?.canChangeSettings ?? false;
        debugLog(
          'ChatPage: Group permissions - canKick=$canKickMembers, canChangeSettings=$canChangeSettings',
        );
      } catch (e) {
        debugLog('Failed to get group info: $e');
      }
    }

    if (!mounted) return;

    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (ctx) {
          final page = ChatDetailPage(
            conversation: widget.conversation,
            canKickMembers: canKickMembers,
            canChangeSettings: canChangeSettings,
            onAddMember: () => _showAddMemberDialog(ctx),
            onRemoveMember: (userId) => _removeMemberFromGroup(userId),
            onMemberTap: (userId, displayName, avatarUrl) {
              _openMemberProfile(ctx, userId, displayName, avatarUrl);
            },
            canClearHistory: canClearHistory,
            onClearHistoryAsync: () async {
              if (!canClearHistory()) return false;
              final completion = Completer<bool>();
              settingsBloc.add(
                ClearChatHistory(
                  roomId: settingsRoomId,
                  isCurrent: canClearHistory,
                  completion: completion,
                ),
              );
              return completion.future;
            },
          );

          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );

    await _loadBackground();
    if (!mounted ||
        !settingsSessionIsCurrent() ||
        settingsBloc.isClosed ||
        widget.conversation.id != settingsRoomId) {
      return;
    }

    if (result is RecoveredComposerText) {
      if (recoveryOrigin?.isCurrent != true ||
          recoveryOwner == null ||
          _currentUserId != recoveryOwner ||
          result.ownerUserId != recoveryOwner ||
          result.roomId != widget.conversation.id ||
          result.text.trim().isEmpty ||
          _draftRevision != openingRevision ||
          _inputController.value != openingInput) {
        return;
      }
      final text = openingInput.text.isEmpty
          ? result.text
          : '${openingInput.text}\n${result.text}';
      _inputController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _saveDraft();
      return;
    }

    if (widget.conversation.isGroup) {
      await _refreshGroupMemberCount();
      if (!mounted) return;
    }

    if (result is Map && result['action'] == 'search') {
      final initialQuery = result['query'] is String
          ? result['query'] as String
          : '';
      await _openChatHistorySearch(initialQuery: initialQuery);
    }
  }

  /// 显示添加成员对话框
  void _showAddMemberDialog(BuildContext ctx) async {
    final bloc = context.read<ChatBloc>();
    final sessionIsCurrent = bloc.captureCurrentSession();
    final roomId = widget.conversation.id;
    bool current() =>
        mounted &&
        !bloc.isClosed &&
        sessionIsCurrent() &&
        widget.conversation.id == roomId &&
        bloc.state.roomId == roomId;
    if (!mounted || !current()) return;
    // 获取联系人列表
    List<ContactEntity> contacts = [];
    try {
      final contactState = context.read<ContactBloc>().state;
      if (contactState.isLoaded) {
        contacts = contactState.contacts;
      }
    } catch (e) {
      debugLog('Failed to get contacts: $e');
    }

    try {
      final members = await getIt<IGroupRepository>().getGroupMembers(
        widget.conversation.id,
      );
      final existing = members.map((m) => m.userId).toSet();
      contacts = contacts.where((c) => !existing.contains(c.userId)).toList();
    } catch (_) {
      if (mounted && current())
        context.showErrorSnackBar(S.of(context)!.commonLoadFailed);
      return;
    }
    if (!mounted || !current()) return;

    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.chatNoContactsToAdd ??
                'No contacts available to add',
          ),
        ),
      );
      return;
    }

    // 显示联系人选择对话框
    final selectedIds = await showDialog<List<String>>(
      context: context,
      builder: (dialogCtx) => ContactSelectDialog(
        contacts: contacts,
        title: S.of(context)?.chatAddMembers ?? 'Add Members',
      ),
    );

    if (!mounted || !current()) return;
    if (selectedIds != null && selectedIds.isNotEmpty) {
      try {
        final groupRepository = getIt<IGroupRepository>();
        await groupRepository.inviteUsers(widget.conversation.id, selectedIds);
        if (mounted && current()) {
          await _refreshGroupMemberCount();
          if (!mounted || !current()) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                S.of(context)?.chatInvitedMembers(selectedIds.length) ??
                    'Invited ${selectedIds.length} members',
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted && current()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                S.of(context)?.chatInviteFailed(e.toString()) ??
                    'Invite failed: $e',
              ),
            ),
          );
        }
      }
    }
  }

  /// 从群中移除成员
  void _removeMemberFromGroup(String userId) async {
    final bloc = context.read<ChatBloc>();
    final sessionIsCurrent = bloc.captureCurrentSession();
    final roomId = widget.conversation.id;
    bool current() =>
        mounted &&
        !bloc.isClosed &&
        sessionIsCurrent() &&
        widget.conversation.id == roomId &&
        bloc.state.roomId == roomId;
    if (!mounted || !current()) return;
    try {
      final groupRepository = getIt<IGroupRepository>();
      await groupRepository.kickMember(widget.conversation.id, userId);
      if (mounted && current()) {
        await _refreshGroupMemberCount();
        if (!mounted || !current()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.chatMemberRemoved ?? 'Member removed'),
          ),
        );
      }
    } catch (e) {
      if (mounted && current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatRemoveFailed(e.toString()) ??
                  'Remove failed: $e',
            ),
          ),
        );
      }
    }
  }

  Future<void> _refreshGroupMemberCount() async {
    if (!mounted) return;
    final bloc = context.read<ChatBloc>();
    final sessionIsCurrent = bloc.captureCurrentSession();
    final roomId = widget.conversation.id;
    final revision = ++_groupMemberCountRevision;
    bool current() =>
        mounted &&
        !bloc.isClosed &&
        sessionIsCurrent() &&
        widget.conversation.id == roomId &&
        bloc.state.roomId == roomId &&
        revision == _groupMemberCountRevision;
    if (!current()) return;
    try {
      final group = await getIt<IGroupRepository>().getGroup(roomId);
      if (current() &&
          group?.roomId == roomId &&
          group!.memberCount != _groupMemberCountOverride) {
        setState(() => _groupMemberCountOverride = group.memberCount);
      }
    } catch (e) {
      debugLog('Failed to refresh group member count: $e');
    }
  }

  /// 打开成员资料页
  void _openMemberProfile(
    BuildContext ctx,
    String userId,
    String displayName,
    String? avatarUrl,
  ) {
    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    Navigator.of(ctx).push(
      MaterialPageRoute<void>(
        builder: (navCtx) {
          final page = ContactDetailPage(
            userId: userId,
            displayName: displayName,
            avatarUrl: avatarUrl,
            onSendMessage: () {
              Navigator.of(navCtx).pop();
              Navigator.of(ctx).pop();
            },
          );

          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );
  }
}
