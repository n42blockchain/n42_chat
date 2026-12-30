// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class SZh extends S {
  SZh([String locale = 'zh']) : super(locale);

  @override
  String get commonRetry => '重试';

  @override
  String get commonUnknownUser => '未知用户';

  @override
  String get transferWalletNotConnected => '钱包未连接';

  @override
  String get chatCallServiceNotInitialized => '通话服务未初始化';

  @override
  String authLoginFailed(Object error) {
    return '登录失败: $error';
  }

  @override
  String get chatCallBack => '回拨';

  @override
  String get chatMissedVideoCall => '未接视频通话';

  @override
  String get chatMissedVoiceCall => '未接语音通话';

  @override
  String get chatCallNotAnswered => '对方未接听';

  @override
  String get chatCallDurationLabel => '通话时长';

  @override
  String get chatVoiceCallCancelled => '语音通话已取消';

  @override
  String get chatVideoCallCancelled => '视频通话已取消';

  @override
  String get commonImage => '[图片]';

  @override
  String get chatVideo => '[视频]';

  @override
  String get chatVoice => '[语音]';

  @override
  String get commonFile => '[文件]';

  @override
  String get chatLocation => '[位置]';

  @override
  String get chatUnknownMessage => '[未知消息]';

  @override
  String get commonDelete => '删除';

  @override
  String get chatDeleteThisMessage => '删除这条消息？';

  @override
  String get chatMessageDeleted => '消息已删除';

  @override
  String get profileNotLoggedIn => '未登录';

  @override
  String get chatMyLocation => '我的位置';

  @override
  String get commonGroupChat => '群聊';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonCancel => '取消';

  @override
  String get commonLoadFailed => '加载失败';

  @override
  String get commonMessages => '消息';

  @override
  String get commonContacts => '联系人';

  @override
  String get commonMe => '我';

  @override
  String get commonVoiceLoading => '语音加载中，请稍后再试';

  @override
  String get commonVoiceToTextFailed => '语音转文字失败';

  @override
  String get commonConvertToText => '转文字';

  @override
  String get chatCopy => '复制';

  @override
  String get commonForward => '转发';

  @override
  String get commonUnfavorite => '取消收藏';

  @override
  String get commonFavorite => '收藏';

  @override
  String get settingsResend => '重新发送';

  @override
  String get chatRecall => '撤回';

  @override
  String get commonQuote => '引用';

  @override
  String get commonRemind => '提醒';

  @override
  String get chatCopied => '已复制';

  @override
  String get storySendMessageHint => '发送消息';

  @override
  String get commonMicrophonePermissionRequired => '请允许使用麦克风权限';

  @override
  String get chatMicrophonePermissionDeniedPermanent =>
      '麦克风权限已被拒绝，请在系统设置中开启以使用语音消息功能。';

  @override
  String commonStartRecordingFailed(Object error) {
    return '开始录音失败: $error';
  }

  @override
  String get commonRecordingTooShort => '录音时间太短';

  @override
  String commonStopRecordingFailed(Object error) {
    return '停止录音失败: $error';
  }

  @override
  String get chatReleaseToCancel => '松开取消';

  @override
  String get chatReleaseToSend => '松开发送，上滑取消';

  @override
  String get commonHoldToTalk => '按住 说话';

  @override
  String get commonSend => '发送';

  @override
  String get commonAddFriend => '添加好友';

  @override
  String get commonChatServiceNotConnected => '聊天服务未连接';

  @override
  String contactUserNotFoundHint(String query) {
    return '未找到用户 \"$query\"\n\n提示：\n• 尝试输入完整用户ID，如 @username:server.com\n• 确认用户名拼写正确';
  }

  @override
  String contactCreateChatFailed(String error) {
    return '创建会话失败: $error';
  }

  @override
  String contactSearchFailed(String error) {
    return '搜索失败: $error';
  }

  @override
  String get contactEnterUserIdOrUsername => '输入用户 ID 或用户名搜索';

  @override
  String get contactSearching => '搜索中...';

  @override
  String get contactSearchUserToChat => '搜索用户开始聊天';

  @override
  String get contactMatrixIdExample =>
      '可以输入完整的 Matrix ID\n例如: @user:matrix.n42.network';

  @override
  String contactUserNotFound(String username) {
    return '未找到用户 \"$username\"';
  }

  @override
  String get commonChat => '聊天';

  @override
  String get commonSettings => '设置';

  @override
  String get profileEditProfile => '编辑资料';

  @override
  String get authLogin => '登录';

  @override
  String get commonCreateGroup => '创建群聊';

  @override
  String get chatError => '错误';

  @override
  String get commonTransfer => '转账';

  @override
  String get commonReceived => '已被接收';

  @override
  String get commonRefunded => '已退还';

  @override
  String get commonExpired => '已过期';

  @override
  String get chatRedPacketGreeting => '恭喜发财，大吉大利';

  @override
  String get commonN42RedPacket => 'N42红包';

  @override
  String get commonClaimed => '已领取';

  @override
  String get commonAllClaimed => '已被领完';

  @override
  String get chatReadAloud => '朗读';

  @override
  String get chatReply => '回复';

  @override
  String get commonEdit => '编辑';

  @override
  String get chatSelectForwardTarget => '选择转发对象';

  @override
  String commonSendCount(int count) {
    return '发送($count)';
  }

  @override
  String contactN42Id(Object id) {
    return 'N42号：$id';
  }

  @override
  String get profileN42IdTitle => 'N42号';

  @override
  String get profileN42Bean => 'N42豆';

  @override
  String get contactFriendInfo => '朋友资料';

  @override
  String get contactFriendInfoDesc => '添加朋友的备注名、电话、标签、备忘、照片等，并设置朋友权限。';

  @override
  String get commonMoments => '朋友圈';

  @override
  String get commonSendMessage => '发消息';

  @override
  String get contactAudioVideoCall => '音视频通话';

  @override
  String get contactVideoChannel => '视频号';

  @override
  String get contactRemark => '备注';

  @override
  String get contactRemarkName => '备注名';

  @override
  String get contactPhone => '电话';

  @override
  String get contactTags => '标签';

  @override
  String get contactNotes => '备忘';

  @override
  String get contactPhotos => '照片';

  @override
  String get contactPermissions => '权限';

  @override
  String get contactChatMomentsEtc => '聊天、朋友圈、运动等';

  @override
  String get contactMoreInfo => '更多信息';

  @override
  String get contactCommonGroups => '我和他 (她) 的共同群聊';

  @override
  String get contactSource => '来源';

  @override
  String get settingsNotificationSettings => '消息通知';

  @override
  String get settingsPrivacy => '隐私';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsAbout => '关于';

  @override
  String get commonLogout => '退出登录';

  @override
  String get commonLogoutConfirm => '确定要退出登录吗？';

  @override
  String get commonSave => '保存';

  @override
  String get profileNickname => '暱称';

  @override
  String get profileEnterNickname => '请输入暱称';

  @override
  String get profileSignature => '签名';

  @override
  String get profileAddSignature => '添加个性签名';

  @override
  String get commonTakePhoto => '拍照';

  @override
  String get profileChooseFromGallery => '从相册选择';

  @override
  String profileSaveFailed(Object error) {
    return '保存失败: $error';
  }

  @override
  String get authSecureDecentralizedChat => '安全、去中心化的即时通讯';

  @override
  String get commonEndToEndEncryption => '端到端加密';

  @override
  String get authMessagesOnlyYouCanSee => '消息仅你和对方可见';

  @override
  String get authDecentralized => '去中心化';

  @override
  String get authBasedOnMatrix => '基于Matrix开放协议';

  @override
  String get authWalletIntegration => '钱包集成';

  @override
  String get authEasyCryptoTransfer => '轻松进行加密货币转账';

  @override
  String get authRegister => '注册';

  @override
  String get authAgreeTerms => '登录即表示同意';

  @override
  String get authTermsOfService => '《服务协议》';

  @override
  String get authAnd => '和';

  @override
  String get authPrivacyPolicy => '《隐私政策》';

  @override
  String get authServerAddress => '服务器地址';

  @override
  String get authEnterServerAddress => '请输入服务器地址';

  @override
  String authConnectedTo(Object serverName) {
    return '已连接到 $serverName';
  }

  @override
  String get authUsername => '用户名';

  @override
  String get authEnterUsername => '请输入用户名';

  @override
  String get authUsernameOrEmail => '用户名或邮箱';

  @override
  String get authEnterUsernameOrEmail => '请输入用户名或邮箱';

  @override
  String get authPassword => '密码';

  @override
  String get authEnterPassword => '请输入密码';

  @override
  String get authRegisterAccount => '注册账号';

  @override
  String get authForgotPassword => '忘记密码';

  @override
  String get authOtherLoginMethods => '其他登录方式';

  @override
  String get authCreateAccount => '创建账号';

  @override
  String get authJoinN42Chat => '加入 N42 Chat 开始聊天';

  @override
  String get authUsernameHint => '3-20字符，字母/数字/_';

  @override
  String get authUsernameMinLength => '用户名至少3个字符';

  @override
  String get authUsernameMaxLength => '用户名最多20个字符';

  @override
  String get authUsernameFormat => '用户名只能包含字母、数字和下划线';

  @override
  String get authPasswordHint => '至少8位';

  @override
  String get commonPasswordMinLength => '密码至少8位';

  @override
  String get authConfirmPassword => '确认密码';

  @override
  String get authFilled => '已填写';

  @override
  String get authEnterInviteCode => '请输入邀请码';

  @override
  String get authAlreadyHaveAccount => '已有账号？';

  @override
  String get authLoginNow => '立即登录';

  @override
  String get profileAvatar => '头像';

  @override
  String get profileStatus => '状态';

  @override
  String get commonLoading => '加载中...';

  @override
  String get conversationNoConversations => '暂无会话';

  @override
  String get conversationTapToChat => '点击右上角开始聊天';

  @override
  String get conversationStartGroup => '发起群聊';

  @override
  String get commonScan => '扫一扫';

  @override
  String get commonPayment => '收付款';

  @override
  String commonFeatureComingSoon(Object feature) {
    return '$feature 功能即将推出';
  }

  @override
  String get conversationMarkAsRead => '标记已读';

  @override
  String get commonUnmute => '取消静音';

  @override
  String get commonMute => '消息免打扰';

  @override
  String get conversationUnpin => '取消置顶';

  @override
  String get conversationPin => '置顶';

  @override
  String get conversationDeleteConversation => '删除会话';

  @override
  String conversationDeleteConversationConfirm(Object name) {
    return '确定要删除与 $name 的会话吗？';
  }

  @override
  String get commonNoContacts => '暂无联系人';

  @override
  String get contactAddFriendsToChat => '添加好友开始聊天';

  @override
  String get contactNotFound => '未找到联系人';

  @override
  String get contactTryOtherKeywords => '尝试搜索其他关键词或全局搜索';

  @override
  String get contactSearchResults => '搜索结果';

  @override
  String get contactNewFriends => '新的朋友';

  @override
  String get contactChatOnlyFriends => '仅聊天的朋友';

  @override
  String get contactOfficialAccounts => '公众号';

  @override
  String get contactServiceAccounts => '服务号';

  @override
  String get contactEnterpriseContacts => '企业联系人';

  @override
  String get contactRecommendToFriend => '推荐给朋友';

  @override
  String get commonSetRemark => '设置备注';

  @override
  String get contactSendingCard => '正在发送名片...';

  @override
  String get commonFileLabel => '文件';

  @override
  String get commonLocationLabel => '位置';

  @override
  String contactRecommendFailed(Object error) {
    return '推荐失败: $error';
  }

  @override
  String get profileEnterRemark => '请输入备注名';

  @override
  String get contactOpeningChat => '正在打开聊天...';

  @override
  String contactOpenChatFailed(Object error) {
    return '打开聊天失败: $error';
  }

  @override
  String get contactAddContact => '添加联系人';

  @override
  String get contactEnterUserId => '输入用户ID';

  @override
  String get contactNoFriendRequests => '暂无好友请求';

  @override
  String get commonAccept => '接受';

  @override
  String get commonReject => '拒绝';

  @override
  String get commonNoGroups => '暂无群聊';

  @override
  String get contactSelectFriendToRecommend => '选择要推荐给的朋友';

  @override
  String get commonSearchContacts => '搜索联系人';

  @override
  String get contactNoContactsFound => '没有找到联系人';

  @override
  String get favoriteYesterday => '昨天';

  @override
  String get chatJustNow => '刚刚';

  @override
  String get profileOnline => '在线';

  @override
  String get profileOffline => '离线';

  @override
  String get searchContactsGroupsMessages => '搜索联系人、群聊和消息';

  @override
  String get searchError => '搜索出错';

  @override
  String get chatSearchHint => '搜索';

  @override
  String get searchHistory => '搜索历史';

  @override
  String get commonClear => '清除';

  @override
  String get commonAll => '全部';

  @override
  String get searchGroups => '群聊';

  @override
  String get searchNoResults => '无结果';

  @override
  String commonGroupMembers(Object count) {
    return '群成员 ($count)';
  }

  @override
  String get groupMembersTitle => '群成员';

  @override
  String get groupViewAll => '查看全部';

  @override
  String get groupOwner => '群主';

  @override
  String get groupAdmin => '管理';

  @override
  String get groupInvite => '邀请';

  @override
  String get commonGroupAnnouncement => '群公告';

  @override
  String get commonNotSet => '未设置';

  @override
  String get groupDescription => '群简介';

  @override
  String get groupPublicGroup => '公开群聊';

  @override
  String get commonClearChatHistory => '清空聊天记录';

  @override
  String get commonDissolveGroup => '解散群聊';

  @override
  String get commonLeaveGroup => '退出群聊';

  @override
  String get groupChangeGroupName => '修改群名称';

  @override
  String get commonEnterGroupName => '请输入群名称';

  @override
  String get commonConfirm => '确认';

  @override
  String get groupEnterGroupDescription => '请输入群简介';

  @override
  String get groupPublish => '发布';

  @override
  String get chatClearHistoryConfirm => '确定要清空聊天记录吗？此操作不可恢复。';

  @override
  String get chatClearAction => '清空';

  @override
  String get commonChatHistoryCleared => '聊天记录已清空';

  @override
  String get commonDissolve => '解散';

  @override
  String get groupQrCode => '群二维码';

  @override
  String get commonSearchChatHistory => '查找聊天记录';

  @override
  String get groupIdCopied => '群ID已复制';

  @override
  String get transferEnterOrPasteAddress => '输入或粘贴钱包地址';

  @override
  String get transferSelectToken => '选择代币';

  @override
  String get commonTransferAmount => '转账金额';

  @override
  String get transferAvailable => '可用';

  @override
  String get transferMemoOptional => '备注（可选）';

  @override
  String get transferConfirmTransfer => '确认转账';

  @override
  String get transferAddressVerified => '地址已验证';

  @override
  String transferAvailableBalance(Object balance, Object symbol) {
    return '可用余额: $balance $symbol';
  }

  @override
  String get commonEnterAmount => '请输入金额';

  @override
  String get commonRedPacketCountMin => '红包个数至少为1';

  @override
  String get commonViewRedPacketDetails => '查看红包详情';

  @override
  String get commonEnterTransferAmount => '请输入转账金额';

  @override
  String get commonTransferTo => '转账给';

  @override
  String commonFromSender(String name) {
    return '来自 $name';
  }

  @override
  String get commonConfirmReceive => '确认收款';

  @override
  String get groupProfile => '群资料';

  @override
  String get groupRemoveMember => '移出群聊';

  @override
  String get commonRemove => '移出';

  @override
  String get profileClearStatus => '清除状态';

  @override
  String get profileClearStatusConfirm => '确定要清除当前状态吗？';

  @override
  String get profileStatusCleared => '状态已清除';

  @override
  String get profileUserNotExist => '用户不存在';

  @override
  String get profileUserIdCopied => '用户ID已复制';

  @override
  String get commonReport => '举报';

  @override
  String get profileQrCode => '二维码';

  @override
  String get profileAvatarUpdated => '头像更新成功';

  @override
  String commonSelectImageFailed(Object error) {
    return '选择图片失败: $error';
  }

  @override
  String get profileChangeName => '修改名字';

  @override
  String get profileMale => '男';

  @override
  String get profileFemale => '女';

  @override
  String chatFeatureInDev(String feature) {
    return '$feature功能开发中...';
  }

  @override
  String profileSaveAddressFailed(Object error) {
    return '保存地址失败: $error';
  }

  @override
  String get profileAddNew => '新增';

  @override
  String get profileAddAddress => '添加地址';

  @override
  String get profileAddressAdded => '地址添加成功';

  @override
  String get profileAddressUpdated => '地址更新成功';

  @override
  String get profileDeleteAddress => '删除地址';

  @override
  String get profileAddressDeleted => '地址已删除';

  @override
  String profileSaveInvoiceFailed(Object error) {
    return '保存发票抬头失败: $error';
  }

  @override
  String get profileMyInvoices => '我的发票抬头';

  @override
  String get profileAddInvoice => '添加发票抬头';

  @override
  String get profileInvoiceAdded => '发票抬头添加成功';

  @override
  String get profileInvoiceUpdated => '发票抬头更新成功';

  @override
  String get profileDeleteInvoice => '删除发票抬头';

  @override
  String get profileInvoiceDeleted => '发票抬头已删除';

  @override
  String get profilePersonal => '个人';

  @override
  String get groupSelectAtLeastOne => '请至少选择一位成员';

  @override
  String get chatFileNotExist => '文件不存在';

  @override
  String chatSendFailed(String error) {
    return '发送失败: $error';
  }

  @override
  String get chatCannotOpenBrowser => '无法打开浏览器';

  @override
  String chatSelectFileFailed(String error) {
    return '选择文件失败: $error';
  }

  @override
  String settingsSetupFailed(String error) {
    return '设置失败: $error';
  }

  @override
  String get transferEnterValidAmount => '请输入有效的转账金额';

  @override
  String get commonAddressCopied => '地址已复制';

  @override
  String favoriteOpenItem(Object content) {
    return '打开: $content';
  }

  @override
  String get favoriteDeleted => '已删除';

  @override
  String get profileWallet => '钱包';

  @override
  String get chatRecording => '录像';

  @override
  String get chatInvalidVideoUrl => '无效的视频链接';

  @override
  String get chatDownloadFile => '下载文件';

  @override
  String get chatClearChatHistoryTitle => '清空聊天记录';

  @override
  String get chatVideoCall => '视频通话';

  @override
  String get commonVoiceCall => '语音通话';

  @override
  String get callLeaveMeeting => '离开会议';

  @override
  String get chatDetails => '聊天详情';

  @override
  String get chatViewAllGroupMembers => '查看全部群成员';

  @override
  String get chatGroupName => '群聊名称';

  @override
  String get chatGroupNameUpdated => '群名称已更新';

  @override
  String get chatUpdateFailed => '更新失败';

  @override
  String get chatNoPermissionToModify => '您没有修改权限';

  @override
  String get chatGroupManagement => '群管理';

  @override
  String get chatMyNicknameInGroup => '我在本群的暱称';

  @override
  String get chatPinChat => '置顶聊天';

  @override
  String get chatStrongReminder => '强提醒';

  @override
  String get chatSetChatBackground => '设置当前聊天背景';

  @override
  String get chatUnknownFile => '未知文件';

  @override
  String get chatDownload => '下载';

  @override
  String get chatInvalidLocation => '无效的位置';

  @override
  String get chatTapToCancel => '点击取消';

  @override
  String chatCaptureFailed(Object error) {
    return '拍摄失败: $error';
  }

  @override
  String get chatProcessingVideo => '正在处理视频...';

  @override
  String get chatVideoFileNotExist => '视频文件不存在';

  @override
  String get chatVideoDataEmpty => '视频数据为空';

  @override
  String get chatVideoTooLarge => '视频大小不能超过 100MB';

  @override
  String get chatSendingVideo => '视频发送中...';

  @override
  String chatSendVideoFailed(Object error) {
    return '发送视频失败: $error';
  }

  @override
  String get chatImageFileNotExist => '图片文件不存在';

  @override
  String get commonImageDataEmpty => '图片数据为空';

  @override
  String get chatSendingImage => '图片发送中...';

  @override
  String chatSendImageFailed(Object error) {
    return '发送图片失败: $error';
  }

  @override
  String get chatSendLocation => '发送位置';

  @override
  String get chatSelectLocationAndSend => '选择地点并发送给对方';

  @override
  String get chatShareRealTimeLocation => '共享实时位置';

  @override
  String get chatShareLocationForOneHour => '与好友共享1小时实时位置';

  @override
  String get chatLocationSent => '位置已发送';

  @override
  String get chatSelectMessages => '选择消息';

  @override
  String chatSelectedCount(int count) {
    return '已选择 $count';
  }

  @override
  String get chatSelectAll => '全选';

  @override
  String chatGroupChatCount(int count) {
    return '群聊($count)';
  }

  @override
  String get chatPrivateChat => '私聊';

  @override
  String get chatNoMessages => '暂无消息';

  @override
  String get chatSendFirstMessage => '发送第一条消息开始聊天';

  @override
  String get chatEncryptionNotice => '此聊天已启用端到端加密。只有您和对方可以阅读消息。';

  @override
  String get chatMultiForward => '转发';

  @override
  String get chatCollect => '收藏';

  @override
  String get chatNoMembers => '没有成员';

  @override
  String get chatMemberNotFound => '未找到成员';

  @override
  String get chatVoiceFileNotExist => '语音文件不存在';

  @override
  String get chatVoiceFileEmpty => '语音文件为空';

  @override
  String get chatSendingVoice => '语音发送中...';

  @override
  String chatSendVoiceFailed(Object error) {
    return '发送语音失败: $error';
  }

  @override
  String get chatMessageForwarded => '消息已转发';

  @override
  String chatForwardFailed(Object error) {
    return '转发失败: $error';
  }

  @override
  String get chatUnfavorited => '已取消收藏';

  @override
  String get chatFavorited => '已收藏';

  @override
  String get chatReactionAdded => '已添加表情回应';

  @override
  String get chatReactionRemoved => '已移除表情回应';

  @override
  String get chatFailedMessageDeleted => '已删除失败消息';

  @override
  String get chatDeleteMessages => '删除消息';

  @override
  String chatDeleteMessagesConfirm(Object count) {
    return '确定要删除 $count 条消息吗？';
  }

  @override
  String chatNoteOtherMessages(Object count) {
    return '注意：$count 条消息来自他人，仅对你删除。';
  }

  @override
  String chatMyMessagesWillBeRecalled(Object count) {
    return '$count 条你发送的消息将对所有人撤回。';
  }

  @override
  String chatRecalledCount(Object count, Object localCount) {
    return '已撤回 $count 条消息，$localCount 条仅对你删除';
  }

  @override
  String chatRecalledMessages(Object count) {
    return '已撤回 $count 条消息';
  }

  @override
  String chatDeletedLocally(Object count) {
    return '$count 条消息仅对你删除';
  }

  @override
  String chatForwardedCount(Object count) {
    return '已转发 $count 条消息';
  }

  @override
  String chatForwardComplete(Object failed, Object success) {
    return '转发完成：成功 $success 条，失败 $failed 条';
  }

  @override
  String get chatRemindOnlyInGroup => '提醒功能仅在群聊中可用';

  @override
  String get chatOnlyTextSearchable => '仅支持搜索文本消息';

  @override
  String chatSearchFor(Object text) {
    return '搜索 \"$text\"';
  }

  @override
  String get chatBaiduSearch => '百度搜索';

  @override
  String get chatGoogleSearch => 'Google 搜索';

  @override
  String get chatBingSearch => '必应搜索';

  @override
  String get chatCalling => '呼叫中...';

  @override
  String get chatRinging => '响铃中...';

  @override
  String get chatInCall => '通话中';

  @override
  String commonFeatureInDevelopment(Object feature) {
    return '$feature功能开发中...';
  }

  @override
  String chatCollectMessages(Object count) {
    return '已收藏 $count 条消息';
  }

  @override
  String commonMemberCount(int count) {
    return '$count 人';
  }

  @override
  String groupDone(int count) {
    return '完成($count)';
  }

  @override
  String get profileServices => '服务';

  @override
  String get commonFavorites => '收藏';

  @override
  String get profileOrdersAndCards => '订单与卡包';

  @override
  String get profileStickers => '表情';

  @override
  String profileStatusSetTo(String status) {
    return '状态已设置为：$status';
  }

  @override
  String get profileAvatarUploadFailed => '头像上传失败';

  @override
  String get profilePersonalProfile => '个人信息';

  @override
  String get profileName => '名字';

  @override
  String get profileGender => '性别';

  @override
  String get profileRegion => '地区';

  @override
  String get commonMyQrCode => '我的二维码';

  @override
  String get profilePoke => '拍一拍';

  @override
  String get profileRingtone => '来电铃声';

  @override
  String get profileDefaultRingtone => '默认铃声';

  @override
  String get profileMyAddresses => '我的地址';

  @override
  String profileGenderSetTo(String gender) {
    return '性别已设置为：$gender';
  }

  @override
  String get profileSelectRegion => '选择地区';

  @override
  String get profileSelectCity => '选择城市';

  @override
  String profileRegionSetTo(String region) {
    return '地区已设置为：$region';
  }

  @override
  String get profileSetPoke => '设置拍一拍';

  @override
  String get profileFriendPokedMe => '朋友拍了拍我';

  @override
  String get profileExample => '示例';

  @override
  String get profileOnTheShoulder => '的肩膀';

  @override
  String get profilePokeCleared => '拍一拍已清除';

  @override
  String profilePokeSetTo(String suffix) {
    return '拍一拍已设置为：拍了拍我$suffix';
  }

  @override
  String get profileEditSignature => '编辑个性签名';

  @override
  String get profileIntroduceYourself => '一句话介绍自己';

  @override
  String get profileSignatureCleared => '个性签名已清除';

  @override
  String get profileSignatureUpdated => '个性签名已更新';

  @override
  String get profileScanToAddFriend => '扫一扫上面的二维码图案，加我为好友';

  @override
  String profileRingtoneSetTo(String ringtone) {
    return '来电铃声已设置为：$ringtone';
  }

  @override
  String commonConfirmDissolveGroup(String name) {
    return '确定要解散群聊「$name」吗？此操作无法撤销。';
  }

  @override
  String get authEnterValidServerAddress => '请输入有效的服务器地址';

  @override
  String get authEnterServerAddressFirst => '请先输入服务器地址';

  @override
  String get authPasskeyRequiresServer => 'Passkey登录需要服务器支持';

  @override
  String get authLoginAgreement => '登录即表示同意';

  @override
  String get authPleaseAgreeToTerms => '请先阅读并同意服务协议和隐私政策';

  @override
  String get authRegisterFailed => '注册失败';

  @override
  String get authRegistrationDisabled => '此服务器已关闭注册，请联系服务器管理员开放注册。';

  @override
  String get commonReenterPassword => '请再次输入密码';

  @override
  String get commonPasswordsDoNotMatch => '两次输入的密码不一致';

  @override
  String get authInviteCodeBuiltIn => '邀请码（已内置）';

  @override
  String get authInviteCodeBuiltInNote => '邀请码已内置，通常无需修改';

  @override
  String get authIHaveReadAndAgree => '我已阅读并同意';

  @override
  String get mainStartGroupChat => '发起群聊';

  @override
  String get mainAddFriends => '添加朋友';

  @override
  String get mainPaymentAndCollection => '收付款';

  @override
  String contactCount(int count) {
    return '$count位联系人';
  }

  @override
  String get contactAddToHomeScreen => '添加到桌面';

  @override
  String contactRecommendedCardTo(String contact, String recipient) {
    return '已将$contact的名片推荐给$recipient';
  }

  @override
  String get contactEnterRemarkName => '请输入备注名';

  @override
  String contactRemarkSetTo(String remark) {
    return '备注已设置为：$remark';
  }

  @override
  String contactAcceptedFriendRequest(String name) {
    return '已接受$name的好友请求';
  }

  @override
  String contactRejectedFriendRequest(String name) {
    return '已拒绝$name的好友请求';
  }

  @override
  String get commonGroupInvites => '群邀请';

  @override
  String commonMyGroups(int count) {
    return '我的群聊 ($count)';
  }

  @override
  String get commonInvitedToJoinGroup => '邀请加入群聊';

  @override
  String commonConfirmLeaveGroup(String name) {
    return '确定要退出群聊「$name」吗？';
  }

  @override
  String get commonLeave => '离开';

  @override
  String get commonRecallThisMessage => '撤回该条消息？';

  @override
  String get commonSavedToGallery => '已保存到相册';

  @override
  String get commonFailedToSave => '保存失败';

  @override
  String get chatSaving => '保存中...';

  @override
  String get commonShare => '分享';

  @override
  String get chatSaveToGallery => '保存到相册';

  @override
  String get chatFailedToLoadImage => '图片加载失败';

  @override
  String get chatVideoRecordingFailed => '视频录制失败，请重试';

  @override
  String get profileRedPacket => '红包';

  @override
  String get commonMusic => '音乐';

  @override
  String get commonCoupon => '卡券';

  @override
  String get commonGift => '礼物';

  @override
  String get commonPoll => '投票';

  @override
  String get favoriteText => '文本';

  @override
  String get favoriteLinkLabel => '链接';

  @override
  String get favoriteNote => '笔记';

  @override
  String get favoriteMyNotes => '我的笔记';

  @override
  String get favoriteToday => '今天';

  @override
  String favoriteDaysAgoText(int count) {
    return '$count天前';
  }

  @override
  String favoriteDateFormat(int month, int day) {
    return '$month月$day日';
  }

  @override
  String get favoriteNoFavorites => '暂无收藏';

  @override
  String get favoriteLongPressToFavorite => '长按消息进行收藏';

  @override
  String get favoriteNewNote => '新建笔记';

  @override
  String get favoriteLink => '收藏链接';

  @override
  String get favoriteEditTags => '编辑标签';

  @override
  String get favoriteDeleteFavorite => '删除收藏';

  @override
  String get favoriteDeleteFavoriteConfirm => '确定要删除这条收藏吗？';

  @override
  String get favoriteNoSearchResultsFound => '没有找到结果';

  @override
  String get commonSendRedPacket => '发红包';

  @override
  String get transferAmount => '金额';

  @override
  String get commonRedPacketCover => '红包封面';

  @override
  String get commonRedPacketType => '红包类型';

  @override
  String get commonNormalRedPacket => '普通红包';

  @override
  String get commonLuckyRedPacket => '拼手气';

  @override
  String get commonRedPacketCount => '红包个数';

  @override
  String get commonPieces => '个';

  @override
  String get commonPutMoneyInRedPacket => '塞钱进红包';

  @override
  String get commonRedPacketRefundNotice => '未领取的红包，将于24小时后发起退款';

  @override
  String get commonOpenRedPacket => '开';

  @override
  String get commonRedPacketAllClaimed => '红包已被领完';

  @override
  String get commonRedPacketExpired => '红包已过期';

  @override
  String get commonAddTransferNote => '添加转账说明';

  @override
  String get commonYuan => '元';

  @override
  String get commonReplyWithEmoji => '用此表情回复';

  @override
  String get contactEditRemark => '编辑备注';

  @override
  String get contactSetPermissions => '设置权限';

  @override
  String get profileAddToBlacklist => '加入黑名单';

  @override
  String get contactDeleteContact => '删除联系人';

  @override
  String contactDeleteContactConfirm(String name) {
    return '确定要删除 $name 吗？';
  }

  @override
  String get transferTitle => '转账';

  @override
  String get transferReceiverAddressLabel => '收款地址';

  @override
  String get transferSelectTokenLabel => '选择代币';

  @override
  String get transferAmountLabel => '转账金额';

  @override
  String get transferMemoLabel => '备注（可选）';

  @override
  String get transferAddMemoHint => '添加备注信息';

  @override
  String get transferSendPaymentRequest => '发送收款请求';

  @override
  String get transferQrCodeGenerateFailed => '二维码生成失败';

  @override
  String get transferScanQrToPayMe => '扫描二维码向我付款';

  @override
  String get transferMyWalletAddress => '我的钱包地址';

  @override
  String get transferCreatePaymentRequest => '创建收款请求';

  @override
  String profileN42IdLabel(String id) {
    return 'N42号：$id';
  }

  @override
  String get commonRedPacketDefaultGreeting => '恭喜发财，大吉大利';

  @override
  String commonSenderRedPacket(String name) {
    return '$name的红包';
  }

  @override
  String get transferEnterValidAddress => '请输入有效的收款地址';

  @override
  String get transferPleaseSelectToken => '请选择代币';

  @override
  String get commonReceivedTransfer => '收到转账';

  @override
  String commonSenderSentRedPacket(String name) {
    return '$name发出的红包';
  }

  @override
  String get commonSavedToBalance => '已存入零钱，可直接转账';

  @override
  String get commonRedPacketExpiredOrEmpty => '红包已过期/已领完';

  @override
  String get transferScanFeatureComingSoon => '扫描功能开发中...';

  @override
  String get contactSetAsStarred => '设为星标朋友';

  @override
  String get contactAddToBlocklist => '加入黑名单';

  @override
  String get commonClaimedYour => '领取了你的';

  @override
  String get commonClaimedText => '领取了';

  @override
  String commonUserTyping(String name) {
    return '$name正在输入...';
  }

  @override
  String get commonTyping => '对方正在输入...';

  @override
  String get commonWaitingToReceive => '待对方接收';

  @override
  String get commonTapToClaim => '点击领取';

  @override
  String get commonHasBeenReceived => '已被接收';

  @override
  String get commonGetLucky => '领个好彩头';

  @override
  String get qrcodeCameraStartFailed => '相机启动失败';

  @override
  String get qrcodeUnknownError => '未知错误';

  @override
  String get qrcodePlaceQrCodeInFrame => '将二维码放入框内扫描';

  @override
  String get qrcodeCloseManualInput => '关闭手动输入';

  @override
  String get qrcodeManualInputUserId => '手动输入用户ID';

  @override
  String get commonAdd => '加入';

  @override
  String get profileSetStatus => '设置状态';

  @override
  String get profileVisibleToFriends24h => '可被好友看到，24小时后自动清除';

  @override
  String get profileWriteStatus => '写状态';

  @override
  String get profileEnterYourStatus => '输入你的状态...';

  @override
  String get profileOk => '确定';

  @override
  String get qrcodeCameraPermissionRequired => '扫描二维码需要相机权限';

  @override
  String get qrcodeCameraPermissionDenied => '相机权限已被永久拒绝，请在系统设置中开启。';

  @override
  String qrcodePermissionCheckError(String error) {
    return '检查权限时出错: $error';
  }

  @override
  String get qrcodeInvalidQrCode => '无效的二维码';

  @override
  String qrcodeCannotAddFriend(String error) {
    return '无法添加好友: $error';
  }

  @override
  String get qrcodeScanQrCode => '扫描二维码';

  @override
  String get qrcodeCheckingCameraPermission => '正在检查相机权限...';

  @override
  String get qrcodeNeedCameraPermission => '需要相机权限';

  @override
  String get qrcodeRetryPermission => '重试';

  @override
  String get qrcodeOpenSettings => '打开设置';

  @override
  String get groupInviteMembers => '邀请成员';

  @override
  String groupInviteCount(int count) {
    return '邀请($count)';
  }

  @override
  String get profileNoShippingAddress => '暂无收货地址';

  @override
  String get profileDefaultLabel => '默认';

  @override
  String get profileNoInvoice => '暂无发票抬头';

  @override
  String get profileCompany => '企业';

  @override
  String get profileTaxNumber => '税号';

  @override
  String get profileConfirmDeleteAddress => '确定要删除这个地址吗？';

  @override
  String get profileConfirmDeleteInvoice => '确定要删除这个发票抬头吗？';

  @override
  String get commonGroupOwner => '群主';

  @override
  String get commonGroupAdmin => '管理员';

  @override
  String get groupSearchMembers => '搜索成员';

  @override
  String groupTotalMembers(int count) {
    return '$count位成员';
  }

  @override
  String get chatRemoveFromGroup => '移出群聊';

  @override
  String groupConfirmRemoveMember(String name) {
    return '确定要将\"$name\"移出群聊吗？';
  }

  @override
  String get chatUnknownSong => '未知歌曲';

  @override
  String get chatUnknownArtist => '未知艺术家';

  @override
  String get chatUnknownContact => '未知联系人';

  @override
  String get chatPersonalCard => '个人名片';

  @override
  String get chatSingleChoice => '单选';

  @override
  String get chatMultiChoice => '多选';

  @override
  String get chatEnded => '已结束';

  @override
  String get chatEndPollButton => '结束投票';

  @override
  String get chatPollHint => '投票发起后将显示在聊天中，群成员可以参与投票';

  @override
  String get chatSearchSongOrArtist => '搜索歌曲或歌手';

  @override
  String get chatNoSongsFound => '没有找到歌曲';

  @override
  String get chatSongNameOptional => '歌曲名称（可选）';

  @override
  String get chatEnterSongName => '输入歌曲名称';

  @override
  String get chatArtistNameOptional => '歌手名称（可选）';

  @override
  String get chatEnterArtistName => '输入歌手名称';

  @override
  String get chatRealTimeLocationSharing => '实时位置共享功能开发中...';

  @override
  String get profileVoiceCallFeatureInDev => '语音通话功能开发中...';

  @override
  String get profileReportFeatureInDev => '举报功能开发中...';

  @override
  String get profileShareFeatureInDev => '分享功能开发中...';

  @override
  String get profileQrCodeFeatureInDev => '二维码功能开发中...';

  @override
  String get qrcodeScanQrToAddMe => '扫一扫上面的二维码，加我为好友';

  @override
  String get qrcodeSaveToAlbum => '保存到相册';

  @override
  String get qrcodeChangeStyle => '换个样式';

  @override
  String get qrcodeCopyId => '复制 ID';

  @override
  String get qrcodeIdCopied => '已复制用户 ID';

  @override
  String get qrcodeMoreStylesFeatureComingSoon => '更多样式即将推出';

  @override
  String get profileBio => '个性签名';

  @override
  String get profileHomeServer => '服务器';

  @override
  String get profileShareContactCard => '分享名片';

  @override
  String get profileRemoveFromBlacklist => '移出黑名单';

  @override
  String get profileConfirmAddBlacklist => '确定将该用户加入黑名单吗？你将不再收到对方的消息';

  @override
  String get profileConfirmRemoveBlacklist => '确定将该用户移出黑名单吗？';

  @override
  String get profileRemarkSaved => '备注已保存';

  @override
  String get profileRemarkCleared => '已清除备注';

  @override
  String get transferReceive => '收款';

  @override
  String get transferPleaseConnectWallet => '请先连接钱包';

  @override
  String get transferSendRequest => '发送请求';

  @override
  String get transferPleaseEnterValidAmount => '请输入有效的金额';

  @override
  String get searchPlaceholder => '搜索联系人、群聊、消息';

  @override
  String get searchEnterKeywordToSearch => '输入关键词开始搜索';

  @override
  String get searchClearHistory => '清除';

  @override
  String get searchClearHistoryConfirm => '清除所有最近的搜索记录？';

  @override
  String searchNoResultsForQuery(String query) {
    return '没有找到\"$query\"相关的结果';
  }

  @override
  String get searchAllResults => '全部';

  @override
  String get searchInChat => '在聊天中搜索';

  @override
  String get searchContactLabel => '联系人';

  @override
  String get searchGroupLabel => '群聊';

  @override
  String get searchConversationLabel => '会话';

  @override
  String get searchMessageLabel => '消息';

  @override
  String get settingsSecurityTitle => '安全';

  @override
  String get settingsDeleteAccountTitle => '删除账户';

  @override
  String get settingsDeleteAccountSubtitle => '停用此 Matrix 账户并清理其本地聊天数据';

  @override
  String get settingsDeleteAccountExplanation =>
      '此操作会请求永久停用 Matrix 账户。服务器确认后，本应用会在安全的情况下移除此账户的本地聊天会话和加密密钥。其他账户及钱包将保留。联邦网络和服务器保留规则可能限制数据擦除。';

  @override
  String get settingsDeleteAccountPasswordOptional => 'Matrix 密码（如有要求）';

  @override
  String get settingsDeleteAccountServerErase => '请求擦除服务器数据';

  @override
  String get settingsDeleteAccountServerEraseDetail =>
      '请求此主服务器在支持的情况下擦除账户数据。其他服务器持有的副本或按保留规则保存的数据可能仍然存在。';

  @override
  String get settingsDeleteAccountChooseStage => '验证此 Matrix 账户';

  @override
  String get settingsDeleteAccountUsePassword => '使用 Matrix 密码';

  @override
  String get settingsDeleteAccountUseBrowser => '在浏览器中继续';

  @override
  String get settingsDeleteAccountFallbackTitle => '从 Matrix 验证返回';

  @override
  String get settingsDeleteAccountFallbackExplanation =>
      '从浏览器返回不代表删除已确认。请向 Matrix 服务器核对此次原始请求。';

  @override
  String get settingsDeleteAccountCheckServer => '向服务器核对';

  @override
  String get settingsDeleteAccountRequestFailed => 'Matrix 服务器未确认账户删除。';

  @override
  String get settingsDeleteAccountPendingTitle => '本地账户数据待清理';

  @override
  String get settingsDeleteAccountPendingSubtitle => '查看先前已停用 Matrix 账户的清理情况';

  @override
  String get settingsDeleteAccountPendingReadError => '无法读取待清理记录。点击重试。';

  @override
  String get settingsDeleteAccountPendingDetail =>
      'Matrix 账户已停用，但本地数据仍待清理。其他账户仍可使用。';

  @override
  String get settingsDeleteAccountManagementNotConfirmed =>
      '已在浏览器中打开账户管理。本应用尚未确认删除，因此聊天会话仍可使用。';

  @override
  String get settingsKeyBackup => '密钥备份';

  @override
  String get settingsBackupEncryptionKeys => '备份加密密钥';

  @override
  String settingsKeysBackedUp(int count) {
    return '已备份 $count 个密钥';
  }

  @override
  String get settingsBackupNotSet => '未设置备份';

  @override
  String get settingsRestoreKeys => '恢复密钥';

  @override
  String get settingsRestoreKeysFromBackup => '从备份恢复加密密钥';

  @override
  String get settingsExportKeys => '导出密钥';

  @override
  String get settingsExportKeysToFile => '导出密钥到文件';

  @override
  String get settingsLoggedInDevices => '已登录设备';

  @override
  String get settingsNoOtherDevices => '暂无其他设备';

  @override
  String get settingsVerified => '已验证';

  @override
  String get settingsUnverified => '未验证';

  @override
  String get settingsAdvanced => '高级';

  @override
  String get settingsCrossSigning => '跨设备签名';

  @override
  String get settingsEnabled => '已启用';

  @override
  String get settingsNotEnabled => '未启用';

  @override
  String get settingsResetEncryption => '重置加密';

  @override
  String get settingsDeleteAllEncryptionKeys => '删除所有加密密钥';

  @override
  String get settingsEncryptionNotSupported => '不支持加密';

  @override
  String get settingsNotInitialized => '未初始化';

  @override
  String get settingsBackupKeyTitle => '备份密钥';

  @override
  String get settingsBackupKeyMessage => '是否创建新的密钥备份？这将帮助您在新设备上恢复加密消息。';

  @override
  String get settingsBackup => '备份';

  @override
  String get settingsRestoreKeyTitle => '恢复密钥';

  @override
  String get settingsRestoreKeyMessage => '输入您的恢复密码或恢复密钥来恢复加密消息。';

  @override
  String get settingsRestore => '恢复';

  @override
  String get settingsExportKeyTitle => '导出密钥';

  @override
  String get settingsExportKeyMessage => '导出的密钥文件包含您的所有加密密钥，请妥善保管。';

  @override
  String get settingsExport => '导出';

  @override
  String settingsDeviceIdLabel(String deviceId) {
    return '设备ID: $deviceId';
  }

  @override
  String get settingsDeviceStatusVerified => '状态: 已验证';

  @override
  String get settingsDeviceStatusUnverified => '状态: 未验证';

  @override
  String settingsLastActiveLabel(String lastSeen) {
    return '最后活跃: $lastSeen';
  }

  @override
  String get settingsVerifyThisDevice => '验证此设备';

  @override
  String get settingsCrossSigningAlreadyEnabled => '跨设备签名已启用';

  @override
  String get settingsCrossSigningSetupSuccess => '跨设备签名设置成功';

  @override
  String get settingsResetEncryptionTitle => '重置加密';

  @override
  String get settingsResetEncryptionWarning =>
      '警告：这将删除您所有的加密密钥。您将无法解密之前的加密消息。此操作不可撤销。';

  @override
  String get settingsReset => '重置';

  @override
  String get settingsBackupSuccess => '密钥备份成功';

  @override
  String get settingsBackupFailed => '备份失败';

  @override
  String get settingsRecoveryKey => '恢复密钥';

  @override
  String get settingsRecoveryKeySaveWarning =>
      '请将此恢复密钥保存在安全的地方。您需要它在新设备上恢复加密消息。';

  @override
  String get settingsRecoveryKeySaved => '我已保存';

  @override
  String get settingsRestoreSuccess => '密钥恢复成功';

  @override
  String get settingsRestoreEmpty => '此备份中没有可恢复的消息密钥。';

  @override
  String settingsRestoreSessions(int count) {
    return '已恢复 $count 组消息密钥；缺少密钥的消息仍可能无法解密。';
  }

  @override
  String get settingsRestoreFailed => '恢复失败';

  @override
  String get settingsPassword => '密码';

  @override
  String get settingsEnterRecoveryKey => '输入恢复密钥';

  @override
  String get settingsEnterPassword => '输入密码';

  @override
  String get settingsExportSuccess => '密钥已成功导出到服务端备份';

  @override
  String get settingsExportNeedBackupFirst => '请先创建密钥备份';

  @override
  String get settingsExportFailed => '导出失败';

  @override
  String get settingsResetSuccess => '加密重置成功';

  @override
  String get settingsResetFailed => '重置失败';

  @override
  String get callLeaveMeetingConfirm => '确定要离开会议吗？';

  @override
  String chatPokedSomeone(String name, String suffix) {
    return '拍了拍「$name」$suffix';
  }

  @override
  String get chatNoContactsToAdd => '没有可添加的联系人';

  @override
  String get chatAddMembers => '添加成员';

  @override
  String chatInvitedMembers(int count) {
    return '已邀请 $count 位成员';
  }

  @override
  String chatInviteFailed(String error) {
    return '邀请失败: $error';
  }

  @override
  String get chatMemberRemoved => '已移除成员';

  @override
  String chatRemoveFailed(String error) {
    return '移除失败: $error';
  }

  @override
  String get chatRealTimeLocationShareMessage => '开始共享后，对方将能看到你的实时位置，共享时长为1小时。';

  @override
  String get chatStartSharing => '开始共享';

  @override
  String get chatLocationServiceNotEnabled => '位置服务未开启';

  @override
  String get chatEnableLocationService => '请开启位置服务以使用位置功能';

  @override
  String get chatGoToSettings => '去设置';

  @override
  String get chatLocationPermissionRequired => '需要位置权限才能使用此功能';

  @override
  String get chatLocationPermissionDeniedPermanent => '位置权限已被永久拒绝，请在设置中开启';

  @override
  String get chatLocationPermissionDenied => '位置权限被拒绝';

  @override
  String get chatGettingLocation => '正在获取位置...';

  @override
  String chatGetLocationFailed(String error) {
    return '获取位置失败: $error';
  }

  @override
  String get chatMapPreview => '地图预览';

  @override
  String get chatSearchLocation => '搜索地点';

  @override
  String chatRedPacketSent(String amount, String token) {
    return '已发送 $amount $token 红包';
  }

  @override
  String get chatTransferDefault => '转账';

  @override
  String chatTransferSent(String amount, String token) {
    return '已发送 $amount $token 转账';
  }

  @override
  String chatPickFileFailed(String error) {
    return '选择文件失败: $error';
  }

  @override
  String get chatFileSizeLimit => '文件大小不能超过 50MB';

  @override
  String chatFileSending(String filename) {
    return '文件发送中: $filename';
  }

  @override
  String chatSendFileFailed(String error) {
    return '发送文件失败: $error';
  }

  @override
  String chatContactCardSent(String name) {
    return '已发送 $name 的名片';
  }

  @override
  String get chatFavoritesFeature => '收藏';

  @override
  String get chatCouponsFeature => '卡券';

  @override
  String get chatGiftFeature => '礼物';

  @override
  String chatSharedMusic(String name) {
    return '已分享 $name';
  }

  @override
  String get chatEndPollTitle => '结束投票';

  @override
  String get chatEndPollConfirmMessage => '确定要结束这个投票吗？结束后将无法继续投票。';

  @override
  String get chatPollEndedMessage => '投票已结束';

  @override
  String get chatConnectingCall => '正在连接...';

  @override
  String get chatMuteCall => '静音';

  @override
  String get chatSpeakerOff => '关闭免提';

  @override
  String get chatSpeakerOn => '免提';

  @override
  String get chatCameraOn => '开启摄像头';

  @override
  String get chatCameraOff => '关闭摄像头';

  @override
  String get chatHangUp => '挂断';

  @override
  String get chatSelectForwardTargetTitle => '选择转发对象';

  @override
  String get chatNoForwardableChat => '没有可转发的会话';

  @override
  String get chatNoMatchingChat => '没有找到相关会话';

  @override
  String get chatLocationTitle => '位置';

  @override
  String get chatSendButton => '发送';

  @override
  String get chatRetryButton => '重试';

  @override
  String get chatSearchContactHint => '搜索联系人';

  @override
  String get chatShareMusic => '分享音乐';

  @override
  String get chatRecentPlayed => '最近播放';

  @override
  String get chatMyFavorites => '我喜欢';

  @override
  String get chatNetworkLink => '网络链接';

  @override
  String get chatLocalFile => '本地文件';

  @override
  String get chatPasteMusicLink => '粘贴音乐链接';

  @override
  String get chatShareMusicButton => '分享音乐';

  @override
  String get chatSelectLocalAudio => '选择本地音频文件';

  @override
  String get chatSupportedAudioFormats => '支持 MP3、M4A、WAV、FLAC 等格式';

  @override
  String get chatSelectFileButton => '选择文件';

  @override
  String get chatPleaseEnterMusicLink => '请输入音乐链接';

  @override
  String get chatPleaseEnterValidLink => '请输入有效的网络链接';

  @override
  String get chatSharedSong => '分享歌曲';

  @override
  String get chatSelectMember => '选择成员';

  @override
  String get chatSearchMemberHint => '搜索成员';

  @override
  String get chatNoMatchingMembers => '未找到匹配的成员';

  @override
  String get commonUnknownMember => '未知';

  @override
  String chatSelectedMessagesCount(int count) {
    return '已选择 $count 条消息';
  }

  @override
  String get chatSearchContactsOrGroups => '搜索联系人或群聊';

  @override
  String get chatVideoTitle => '视频';

  @override
  String get chatLoadingText => '加载中...';

  @override
  String get chatVideoLoadFailed => '视频加载失败';

  @override
  String get chatPlayerInitFailed => '播放器初始化失败';

  @override
  String get chatCreatePollTitle => '创建投票';

  @override
  String get chatSubmitPoll => '发起';

  @override
  String get chatPollQuestionLabel => '投票问题';

  @override
  String get chatEnterPollQuestionHint => '请输入投票问题';

  @override
  String get chatPollOptionsLabel => '投票选项';

  @override
  String chatOptionHintWithIndex(int index) {
    return '选项 $index';
  }

  @override
  String get chatAddOptionButton => '添加选项';

  @override
  String get chatPollSettingsLabel => '投票设置';

  @override
  String get chatSelectionType => '选择类型';

  @override
  String get chatSingleChoiceLabel => '单选';

  @override
  String get chatMultiChoiceLabel => '多选';

  @override
  String get chatAnonymousPollSwitch => '请求隐藏结果（投票记录包含账号 ID）';

  @override
  String get chatPleaseEnterQuestion => '请输入投票问题';

  @override
  String get chatAtLeastTwoOptions => '至少需要2个选项';

  @override
  String chatConfirmWithCount(int count) {
    return '确定 ($count)';
  }

  @override
  String get authEmailVerificationTitle => '邮箱验证';

  @override
  String get authEnterValidEmailAddress => '请输入有效的邮箱地址';

  @override
  String authVerificationCodeSentTo(String email) {
    return '验证码已发送到 $email';
  }

  @override
  String authSendCodeFailed(String error) {
    return '发送验证码失败: $error';
  }

  @override
  String get authVerificationSuccess => '验证成功';

  @override
  String get authVerificationFailed => '验证失败';

  @override
  String authVerificationCodeError(String error) {
    return '验证码错误: $error';
  }

  @override
  String get commonEnterVerificationCode => '输入验证码';

  @override
  String get authEnterYourEmail => '输入邮箱';

  @override
  String authWeSentCodeTo(String email) {
    return '我们已向 $email 发送了\n6位验证码';
  }

  @override
  String get authEnterEmailForCode => '输入您的邮箱地址，我们将发送验证码';

  @override
  String get commonSendVerificationCode => '发送验证码';

  @override
  String get authResendVerificationCode => '重新发送验证码';

  @override
  String authCanResendAfter(int seconds) {
    return '$seconds秒后可重新发送';
  }

  @override
  String get commonChangeEmail => '更换邮箱';

  @override
  String get contactAddToContacts => '添加到通讯录';

  @override
  String get contactAddingToContacts => '添加中...';

  @override
  String get contactAddedToContacts => '已添加到通讯录';

  @override
  String contactAddFailedWithError(String error) {
    return '添加失败: $error';
  }

  @override
  String get contactAddPhone => '添加电话';

  @override
  String get contactAddTag => '添加标签';

  @override
  String get contactAddText => '添加文字';

  @override
  String get contactAddPhoto => '添加照片';

  @override
  String contactGroupCountLabel(int count) {
    return '$count个';
  }

  @override
  String get contactAddedViaSearch => '通过搜索添加';

  @override
  String get contactAddTime => '添加时间';

  @override
  String get contactDoneButton => '完成';

  @override
  String get callWaitingForParticipants => '等待参与者加入...';

  @override
  String callParticipantMe(String name) {
    return '$name（我）';
  }

  @override
  String get callSharingLabel => '共享中';

  @override
  String callScreenSharingBy(String name) {
    return '$name 正在共享屏幕';
  }

  @override
  String callParticipantCount(int count) {
    return '$count 人';
  }

  @override
  String get callMuteLabel => '静音';

  @override
  String get callUnmuteLabel => '解除静音';

  @override
  String get callTurnOffVideo => '关闭视频';

  @override
  String get callTurnOnVideo => '开启视频';

  @override
  String get callShareScreen => '共享屏幕';

  @override
  String get callStopSharing => '停止共享';

  @override
  String get callSwitchCameraLabel => '切换';

  @override
  String get callLeaveLabel => '离开';

  @override
  String get callParticipantsLabel => '参与者';

  @override
  String get callJoiningMeeting => '正在加入会议...';

  @override
  String chatPollVotesFormat(int count, String percentage) {
    return '$count 票 ($percentage%)';
  }

  @override
  String chatPollParticipantsFormat(int count) {
    return '$count 人参与';
  }

  @override
  String get chatNoMediaUrlAvailable => '没有可用的媒体链接';

  @override
  String chatDownloadFailed(String code) {
    return '下载失败: $code';
  }

  @override
  String chatErrorWithMessage(String message) {
    return '错误: $message';
  }

  @override
  String get chatMusicLinkLabel => '音乐链接';

  @override
  String get chatRedPacketTransferCannotForward => '红包和转账消息无法转发';

  @override
  String commonShareFailed(String error) {
    return '分享失败: $error';
  }

  @override
  String get commonTapToRetry => '点击重试';

  @override
  String get chatDefaultRedPacketGreeting => '恭喜发财，大吉大利';

  @override
  String get groupAllowOthersToSearchAndJoin => '允许他人搜索并加入';

  @override
  String get groupConfirmClearChatHistory => '确定要清空聊天记录吗？';

  @override
  String get groupCreateGroupToChat => '创建群聊以开始聊天';

  @override
  String get groupEditGroupAnnouncement => '编辑群公告';

  @override
  String get groupEditGroupDescription => '编辑群描述';

  @override
  String get groupEnterGroupAnnouncement => '请输入群公告';

  @override
  String groupMemberCountClickToCopy(Object count) {
    return '$count人，点击复制群ID';
  }

  @override
  String get groupNoPermissionToEditGroupName => '你没有权限修改群名称';

  @override
  String get authEmailAddress => '邮箱地址';

  @override
  String get commonEnterEmailAddress => '请输入邮箱地址';

  @override
  String get authEmailRecoveryHint => '用于找回密码';

  @override
  String get commonInvalidEmailFormat => '请输入有效的邮箱地址';

  @override
  String get authOptional => '选填';

  @override
  String get authResetPassword => '重置密码';

  @override
  String get authEnterRegisteredEmail => '请输入注册时绑定的邮箱地址';

  @override
  String get authSendResetCode => '发送重置验证码';

  @override
  String authResetCodeSent(String email) {
    return '重置验证码已发送至 $email';
  }

  @override
  String get authEnterResetCode => '输入重置验证码';

  @override
  String get authSetNewPassword => '设置新密码';

  @override
  String get commonConfirmNewPassword => '确认新密码';

  @override
  String get commonNewPassword => '新密码';

  @override
  String get authPasswordResetSuccess => '密码重置成功，请使用新密码登录';

  @override
  String get authResetPasswordFailed => '重置密码失败';

  @override
  String get settingsChangePassword => '修改密码';

  @override
  String get settingsCurrentPassword => '当前密码';

  @override
  String get settingsEnterCurrentPassword => '请输入当前密码';

  @override
  String get settingsEnterNewPassword => '请输入新密码';

  @override
  String get settingsPasswordChanged => '密码修改成功，请使用新密码重新登录';

  @override
  String get settingsChangePasswordFailed => '修改密码失败';

  @override
  String get settingsNewPasswordMustBeDifferent => '新密码不能与当前密码相同';

  @override
  String get settingsChangePasswordInfo => '修改密码后，您将被登出，需要使用新密码重新登录。';

  @override
  String get settingsPasswordRequirements => '密码要求：';

  @override
  String get settingsSecurityNote => '为了安全，修改密码后需要在所有设备上重新登录。';

  @override
  String get settingsSecurity => '安全';

  @override
  String get settingsCurrentBoundEmail => '当前绑定邮箱';

  @override
  String get settingsNewEmailAddress => '新邮箱地址';

  @override
  String get settingsEnterNewEmail => '请输入新邮箱地址';

  @override
  String get settingsVerificationCode => '验证码';

  @override
  String get settingsVerificationCodeSent => '验证码已发送';

  @override
  String get settingsCodeSentTo => '验证码已发送至';

  @override
  String get settingsDidNotReceiveCode => '没有收到验证码？';

  @override
  String get settingsEmailChangedSuccess => '邮箱修改成功';

  @override
  String get settingsChangeEmailFailed => '修改邮箱失败';

  @override
  String get settingsEmailSecurityNote => '邮箱用于密码找回，请确保安全。';

  @override
  String get commonGoogleLogin => '使用 Google 登录';

  @override
  String get commonAppleLogin => '使用 Apple 登录';

  @override
  String get commonWechat => '微信';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageChanged => '语言已更改';

  @override
  String get settingsTranslation => '翻译';

  @override
  String get settingsTranslateTextTo => '将文字翻译为';

  @override
  String get settingsTranslateDescription => '选择你希望将消息翻译成的语言。';

  @override
  String get settingsAutoTranslate => '自动翻译聊天中收到的消息';

  @override
  String get settingsAutoTranslateDescription => '自动将聊天中收到的消息翻译为你选择的语言。';

  @override
  String get settingsBiometricLogin => '生物识别登录';

  @override
  String authLoginWithBiometric(Object type) {
    return '使用$type登录';
  }

  @override
  String get settingsBiometricLoginEnabled => '生物识别登录已启用';

  @override
  String get settingsBiometricLoginDisabled => '生物识别登录已禁用';

  @override
  String get settingsEnableBiometricLogin => '启用生物识别登录';

  @override
  String get settingsBiometricEnabled => '已启用 - 使用生物识别登录';

  @override
  String get settingsBiometricDisabled => '已禁用 - 点击启用';

  @override
  String get settingsBiometricNeedRelogin => '请退出后重新登录以启用生物识别';

  @override
  String get authOr => '或';

  @override
  String get qrcodeCameraPermissionRestricted => '此设备上的相机访问受限';

  @override
  String get authPasskeyLabel => '通行密钥';

  @override
  String get authGoogleLabel => 'Google';

  @override
  String get authAppleLabel => 'Apple';

  @override
  String get authSsoLabel => '单点登录';

  @override
  String get authSsoNotConfigured => '该服务器未配置SSO登录提供商';

  @override
  String get transferAmountHintZero => '0.00';

  @override
  String get commonMatrixIdHint => '@username:server.com';

  @override
  String get authServerAddressHint => 'https://m.si46.world';

  @override
  String get authEmailExampleHint => 'example@email.com';

  @override
  String get authVerificationCodePlaceholder => '------';

  @override
  String get profileEnterPokeSuffixHint => '输入戳一戳后缀，例如：的肩膀';

  @override
  String get groupAlbum => '群相册';

  @override
  String get groupFiles => '群文件';

  @override
  String get groupImages => '图片';

  @override
  String get groupVideos => '视频';

  @override
  String get groupTotal => '全部';

  @override
  String get groupSize => '大小';

  @override
  String get groupNoMedia => '暂无媒体';

  @override
  String get groupNoMediaDescription => '此群还没有图片或视频';

  @override
  String get groupDocuments => '文档';

  @override
  String get groupNoFiles => '暂无文件';

  @override
  String get groupNoFilesDescription => '此群还没有文件';

  @override
  String groupDownloadStarted(String filename) {
    return '正在下载 $filename...';
  }

  @override
  String get contactNoCommonGroups => '暂无共同群组';

  @override
  String get contactNoCommonGroupsDescription => '你们没有共同加入的群组';

  @override
  String get chatVoiceMessage => '语音';

  @override
  String get chatMessage => '消息';

  @override
  String get conversationHideChat => '隐藏';

  @override
  String get settingsQuickReply => '快捷回复';

  @override
  String get commonTranslate => '翻译';

  @override
  String get contactCreateTag => '新建标签';

  @override
  String get contactEnterTagName => '输入标签名称';

  @override
  String get contactEditTag => '编辑标签';

  @override
  String get contactDeleteTag => '删除标签';

  @override
  String contactDeleteTagConfirm(String tagName) {
    return '确定要删除标签 \"$tagName\" 吗？';
  }

  @override
  String get contactNoTags => '暂无标签';

  @override
  String get contactFriendPermissions => '朋友权限';

  @override
  String get contactSetChatOnly => '设为仅聊天';

  @override
  String get contactChatOnlyDesc => '只能聊天，其他内容将被隐藏';

  @override
  String get contactHideMyMoments => '不让他（她）看我的朋友圈';

  @override
  String get contactHideMyMomentsDesc => '该好友无法查看你的朋友圈动态';

  @override
  String get contactHideTheirMoments => '不看他（她）的朋友圈';

  @override
  String get contactHideTheirMomentsDesc => '不会看到该好友的朋友圈动态';

  @override
  String get contactHideMyStatus => '不让他（她）看我的状态';

  @override
  String get contactHideMyStatusDesc => '该好友无法查看你的状态更新';

  @override
  String get contactNoChatOnlyFriends => '暂无仅聊天的朋友';

  @override
  String get contactNoOfficialAccounts => '暂无公众号';

  @override
  String get contactFollowOfficialAccountsDesc => '关注公众号，获取最新资讯';

  @override
  String get contactNoServiceAccounts => '暂无服务号';

  @override
  String get contactSubscribeServiceAccountsDesc => '订阅服务号，享受便捷服务';

  @override
  String get contactNoEnterpriseContacts => '暂无企业联系人';

  @override
  String get contactEnterpriseContactsDesc => '企业通讯录联系人将显示在这里';

  @override
  String get profileCardPack => '卡包';

  @override
  String get profileOrders => '订单';

  @override
  String get profileNoOrders => '暂无订单';

  @override
  String get profileOrdersDesc => '你的订单将显示在这里';

  @override
  String get profileNoCards => '暂无卡券';

  @override
  String get profileCardsDesc => '你的卡券将显示在这里';

  @override
  String get favoriteEnterTagsHint => '输入标签，用逗号分隔';

  @override
  String get favoriteTagsUpdated => '标签已更新';

  @override
  String get favoriteForwardedContent => '内容已转发';

  @override
  String get favoriteEnterNoteContent => '输入笔记内容';

  @override
  String get favoriteNoteAdded => '笔记已添加';

  @override
  String get favoriteLinkTitle => '链接标题';

  @override
  String get favoriteLinkUrl => 'https://';

  @override
  String get favoriteLinkAdded => '链接已添加';

  @override
  String get contactPhotoAdded => '照片已添加';

  @override
  String get contactEnterPhone => '输入手机号码';

  @override
  String commonConversationWithId(Object roomId) {
    return '会话: $roomId';
  }

  @override
  String commonContactWithId(Object userId) {
    return '联系人: $userId';
  }

  @override
  String get commonDiscover => '发现';

  @override
  String commonDeveloping(Object title) {
    return '$title\n(开发中)';
  }

  @override
  String get commonPageNotFound => '页面不存在';

  @override
  String get commonBackToHome => '返回首页';

  @override
  String get settingsMessageNotifications => '消息通知';

  @override
  String get settingsReceiveNewMessageNotifications => '接收新消息通知';

  @override
  String get settingsShowMessagePreview => '显示消息预览';

  @override
  String get settingsShowMessageContentInNotification => '在通知中显示消息内容';

  @override
  String get settingsNotificationSound => '通知声音';

  @override
  String get settingsPlaySoundOnMessage => '收到消息时播放声音';

  @override
  String get commonVibration => '振动';

  @override
  String get settingsVibrateOnMessage => '收到消息时震动';

  @override
  String get settingsDoNotDisturbMode => '勿扰模式';

  @override
  String get settingsDoNotDisturbDescription => '在指定时间内不接收通知';

  @override
  String get settingsStartTime => '开始时间';

  @override
  String get settingsEndTime => '结束时间';

  @override
  String get settingsDeleteQuickReply => '删除快捷回复';

  @override
  String get settingsEditQuickReply => '编辑快捷回复';

  @override
  String get settingsAddQuickReply => '添加快捷回复';

  @override
  String get settingsManageQuickReplies => '管理快捷回复';

  @override
  String get settingsNoQuickReplies => '暂无快捷回复';

  @override
  String get settingsDefaultQuickReplies => '将显示默认快捷回复';

  @override
  String get settingsWhoCanSee => '谁可以查看';

  @override
  String get settingsLastSeen => '最后上线时间';

  @override
  String get settingsHiddenChats => '隐藏的聊天';

  @override
  String get settingsMessagesLabel => '消息';

  @override
  String get settingsAllowStrangerMessages => '允许陌生人消息';

  @override
  String get settingsReceiveMessagesFromNonContacts => '接收非联系人的消息';

  @override
  String get settingsReadReceipts => '已读回执';

  @override
  String get settingsLetOthersKnowYouRead => '让对方知道你已读';

  @override
  String get settingsTypingIndicator => '输入状态指示';

  @override
  String get settingsLetOthersKnowYouTyping => '让对方知道你正在输入';

  @override
  String get settingsEveryone => '所有人';

  @override
  String get settingsContactsOnly => '仅联系人';

  @override
  String get settingsNobody => '无人';

  @override
  String settingsWhoCanSeeTitle(String title) {
    return '谁可以看到 $title';
  }

  @override
  String settingsVersionInfo(String version) {
    return '版本 $version';
  }

  @override
  String get settingsCheckForUpdates => '检查更新';

  @override
  String get settingsOpenSourceLicenses => '开源许可';

  @override
  String get settingsFeedbackAndSuggestions => '反馈与建议';

  @override
  String get settingsBuiltOnMatrix => '基于 Matrix 协议构建';

  @override
  String get settingsNoHiddenChats => '没有隐藏的聊天';

  @override
  String get settingsNoHiddenChatsDescription => '你隐藏的聊天会显示在这里';

  @override
  String get settingsUnhideChat => '取消隐藏';

  @override
  String get settingsDarkMode => '深色模式';

  @override
  String get settingsFontSize => '字体大小';

  @override
  String get settingsBubbleStyle => '气泡样式';

  @override
  String get settingsFollowSystem => '跟随系统';

  @override
  String get settingsAutoSwitchBySystem => '跟随系统自动切换';

  @override
  String get settingsLightMode => '浅色模式';

  @override
  String get settingsAlwaysUseLightTheme => '始终使用浅色主题';

  @override
  String get settingsDarkModeOption => '深色模式选项';

  @override
  String get settingsAlwaysUseDarkTheme => '始终使用深色主题';

  @override
  String get settingsFontSizeSmall => '小';

  @override
  String get settingsFontSizeStandard => '标准';

  @override
  String get settingsFontSizeLarge => '大';

  @override
  String get settingsFontSizeExtraLarge => '特大';

  @override
  String get settingsBubbleStyleWechat => '微信样式';

  @override
  String get settingsBubbleStyleWechatDesc => '经典微信气泡样式';

  @override
  String get settingsBubbleStyleModern => '现代样式';

  @override
  String get settingsBubbleStyleModernDesc => '简洁的现代气泡样式';

  @override
  String get settingsBubbleStyleClassic => '经典样式';

  @override
  String get settingsBubbleStyleClassicDesc => '传统的气泡样式';

  @override
  String get discoverVideoChannels => '视频号';

  @override
  String get discoverLive => '直播';

  @override
  String get discoverListen => '听一听';

  @override
  String get discoverWatch => '看一看';

  @override
  String get discoverSearchDiscover => '搜一搜';

  @override
  String get discoverNearbyPeople => '附近的人';

  @override
  String get discoverGames => '游戏';

  @override
  String get discoverMiniPrograms => '小程序';

  @override
  String get chatAlreadyInCall => '当前正在通话中';

  @override
  String get commonConnectionFailed => '连接失败';

  @override
  String get chatCallRejected => '对方已拒绝';

  @override
  String get chatNoAnswer => '对方无应答';

  @override
  String get commonClose => '关闭';

  @override
  String get chatSelectContact => '选择联系人';

  @override
  String get chatVoteRemoved => '已取消投票';

  @override
  String get chatVoteChanged => '投票已更改';

  @override
  String get chatVoted => '已投票';

  @override
  String chatReplyTo(String name) {
    return '回复 $name';
  }

  @override
  String get chatCurrentLocation => '当前位置';

  @override
  String chatNearbyPlace(int index) {
    return '附近地点 $index';
  }

  @override
  String chatApproximateDistance(String distance) {
    return '约 $distance';
  }

  @override
  String get chatAddress => '地址';

  @override
  String get chatLatitude => '纬度';

  @override
  String get chatLongitude => '经度';

  @override
  String get groupDescriptionUpdated => '群简介已更新';

  @override
  String get groupAvatarUpdated => '群头像已更新';

  @override
  String get groupVisibilityUpdated => '群可见性已更新';

  @override
  String get groupChannelCreated => '频道已创建';

  @override
  String get groupChannelUpdated => '频道已更新';

  @override
  String get groupChannelDeleted => '频道已删除';

  @override
  String get callDecline => '拒绝';

  @override
  String get callAnswer => '接听';

  @override
  String get callIncomingVideoCall => '视频来电';

  @override
  String get callIncomingVoiceCall => '语音来电';

  @override
  String get callVideoCallInProgress => '视频通话中';

  @override
  String get callVoiceCallInProgress => '语音通话中';

  @override
  String get callReconnectingCall => '正在重连...';

  @override
  String get callEnded => '通话已结束';

  @override
  String get callFailed => '通话失败';

  @override
  String get callLivekitNotConfigured => 'LiveKit 未配置';

  @override
  String callJoinMeetingFailed(Object error) {
    return '加入会议失败: $error';
  }

  @override
  String callScreenShareFailed(Object error) {
    return '屏幕共享失败: $error';
  }

  @override
  String get profileN42BeanTitle => 'N42豆';

  @override
  String get profileNoN42Bean => '暂无N42豆';

  @override
  String get profileN42BeanDetails => 'N42豆明细';

  @override
  String get profileN42BeanDescription => 'N42豆是用于兑换N42内虚拟物品和服务的道具，目前可用于兑换：';

  @override
  String get profileN42BeanFeature1 => '会员专属表情和主题';

  @override
  String get profileN42BeanFeature2 => '聊天气泡个性化';

  @override
  String get profileN42BeanFeature3 => '红包封面定制';

  @override
  String get profileN42BeanFeature4 => '专属暱称标识';

  @override
  String get profileN42BeanFeature5 => '群聊特权功能';

  @override
  String get profileN42BeanFeature6 => '云存储空间扩展';

  @override
  String get profileN42BeanFeature7 => '视频通话美颜滤镜';

  @override
  String get profileN42BeanFeature8 => '朋友圈背景更换';

  @override
  String get profileN42BeanFeature9 => 'VIP客服优先服务';

  @override
  String get profileGotIt => '我知道了';

  @override
  String get profileNoN42BeanRecords => '暂无N42豆明细记录';

  @override
  String get profileMoodAndThoughts => '心情想法';

  @override
  String get profileStatusHappy => '开心';

  @override
  String get profileStatusCracked => '裂开';

  @override
  String get profileStatusLucky => '好运';

  @override
  String get profileStatusSunny => '天气晴';

  @override
  String get profileStatusTired => '累了';

  @override
  String get profileStatusDaydream => '发呆中';

  @override
  String get profileStatusRushing => '忙碌';

  @override
  String get profileStatusOverthinking => '想太多';

  @override
  String get profileStatusEnergized => '元气满满';

  @override
  String get profileWorkAndStudy => '工作学习';

  @override
  String get profileStatusWorking => '搬砖中';

  @override
  String get profileStatusStudying => '学习中';

  @override
  String get profileStatusBusy => '忙';

  @override
  String get profileStatusSlacking => '摸鱼中';

  @override
  String get profileStatusTraveling => '旅行中';

  @override
  String get profileStatusGoingHome => '回家中';

  @override
  String get profileStatusDnd => '请勿打扰';

  @override
  String get profileActivities => '活动';

  @override
  String get profileStatusHanging => '出去浪';

  @override
  String get profileStatusCheckIn => '打卡';

  @override
  String get profileStatusExercising => '运动中';

  @override
  String get profileStatusCoffee => '喝咖啡';

  @override
  String get profileStatusBubbleTea => '奶茶';

  @override
  String get profileStatusEating => '干饭中';

  @override
  String get profileStatusParenting => '带娃中';

  @override
  String get profileStatusSavingWorld => '拯救世界';

  @override
  String get profileStatusSelfie => '自拍';

  @override
  String get profileRest => '休息';

  @override
  String get profileStatusRetreat => '闭关';

  @override
  String get profileStatusHome => '宅家';

  @override
  String get profileStatusSleeping => '睡觉中';

  @override
  String get profileStatusCatLover => '吸猫中';

  @override
  String get profileStatusDogWalking => '遛狗中';

  @override
  String get profileStatusGaming => '游戏中';

  @override
  String get profileStatusListening => '听歌中';

  @override
  String get profileEditAddress => '编辑地址';

  @override
  String get profileRecipient => '收货人';

  @override
  String get profileEnterRecipientName => '请输入收货人姓名';

  @override
  String get profilePhoneNumber => '手机号码';

  @override
  String get profileEnterPhoneNumber => '请输入手机号码';

  @override
  String get profileRegionHint => '省/市/区';

  @override
  String get profileDetailedAddress => '详细地址';

  @override
  String get profileDetailedAddressHint => '街道、门牌号等';

  @override
  String get profileSetAsDefaultAddress => '设为默认地址';

  @override
  String get profilePleaseCompleteInfo => '请填写完整信息';

  @override
  String get profileEditInvoice => '编辑发票抬头';

  @override
  String get profileInvoiceType => '抬头类型';

  @override
  String get profileCompanyName => '企业名称';

  @override
  String get profilePersonalName => '个人姓名';

  @override
  String get profileEnterCompanyName => '请输入企业名称';

  @override
  String get profileEnterName => '请输入姓名';

  @override
  String get profileTaxIdNumber => '纳税人识别号';

  @override
  String get profileEnterTaxIdNumber => '请输入纳税人识别号';

  @override
  String get profileBankNameOptional => '开户银行（选填）';

  @override
  String get profileEnterBankName => '请输入开户银行';

  @override
  String get profileBankAccountOptional => '银行账号（选填）';

  @override
  String get profileEnterBankAccount => '请输入银行账号';

  @override
  String get profileCompanyAddressOptional => '企业地址（选填）';

  @override
  String get profileEnterCompanyAddress => '请输入企业地址';

  @override
  String get profileCompanyPhoneOptional => '企业电话（选填）';

  @override
  String get profileEnterCompanyPhone => '请输入企业电话';

  @override
  String get profileSetAsDefaultInvoice => '设为默认抬头';

  @override
  String get profileRingtoneVibrate => '震动';

  @override
  String get profileRingtoneSilent => '静音';

  @override
  String get profileVibrateMode => '振动模式';

  @override
  String get profileSilentMode => '静音模式';

  @override
  String profilePlayFailed(Object ringtoneName) {
    return '播放失败: $ringtoneName';
  }

  @override
  String profilePlaying(Object ringtoneName) {
    return '正在播放: $ringtoneName';
  }

  @override
  String get profileStop => '停止';

  @override
  String get profileSelectRingtone => '选择铃声';

  @override
  String get profileLoadingRingtones => '加载铃声中...';

  @override
  String get profileNoRingtonesFound => '未找到铃声';

  @override
  String mainMessagesWithCount(int count) {
    return '消息($count)';
  }

  @override
  String get storyViewers => '浏览者';

  @override
  String get storyNoViewers => '暂无浏览';

  @override
  String get storyReplyToStory => '回复状态...';

  @override
  String get commonCopiedToClipboard => '已复制到剪贴板';

  @override
  String get commonMore => '更多';

  @override
  String get commonTranslating => '翻译中...';

  @override
  String commonTranslatedFrom(String language) {
    return '翻译自$language';
  }

  @override
  String get commonTranslation => '翻译';

  @override
  String get commonTranslationFailed => '翻译失败';

  @override
  String get commonAllRead => '全部已读';

  @override
  String commonReadCount(Object count) {
    return '$count人已读';
  }

  @override
  String get commonYouRecalledMessage => '你撤回了一条消息';

  @override
  String get commonMessageRecalled => '对方撤回了一条消息';

  @override
  String get commonReEdit => '重新编辑';

  @override
  String get commonWalletArea => '钱包功能区域';

  @override
  String get callIncomingCall => '来电';

  @override
  String get callMissedCall => '未接来电';

  @override
  String get groupRemoveAdmin => '取消管理员';

  @override
  String get chatSelectCurrency => '选择币种';

  @override
  String get chatSelectEmoji => '选择表情';

  @override
  String get chatSelectRedPacketCover => '选择封面';

  @override
  String get groupSetAsAdmin => '设为管理员';

  @override
  String get chatVideoPlaybackFailed => '视频播放失败';

  @override
  String get groupViewProfile => '查看资料';

  @override
  String get favoriteAddLinkComingSoon => '添加链接功能即将推出';

  @override
  String get favoriteNewNoteComingSoon => '新建笔记功能即将推出';

  @override
  String get qrcodeSaveFeatureComingSoon => '保存功能即将推出';

  @override
  String get qrcodeShareFeatureComingSoon => '分享功能即将推出';

  @override
  String qrcodeProcessFailed(String error) {
    return '处理二维码失败: $error';
  }

  @override
  String get securityDeviceIdRequired => '需要设备 ID';

  @override
  String securityVerificationStartFailed(String error) {
    return '启动验证失败: $error';
  }

  @override
  String get securityVerificationFailed => '验证失败';

  @override
  String securityVerificationFailedWithReason(String reason) {
    return '验证失败: $reason';
  }

  @override
  String get securityEmojiMismatchRejected => '验证被拒绝 - 表情不匹配';

  @override
  String get securityWaitingForDeviceAccept => '等待另一台设备接受...';

  @override
  String get securityVerifyDevice => '验证此设备';

  @override
  String get securityConfirmEmojiMatch => '确认以下表情符号在两台设备上以相同顺序显示';

  @override
  String get securityEmojiDontMatch => '不匹配';

  @override
  String get securityEmojiMatch => '匹配';

  @override
  String get securityWaitingForDeviceConfirm => '等待另一台设备确认...';

  @override
  String get securityVerificationSuccess => '验证成功！';

  @override
  String get securityDeviceVerifiedTrusted => '此设备已验证并可信任。';

  @override
  String get securityCompareEmoji => '比较两台设备上的表情符号';

  @override
  String get securityCompareNumbers => '比较两台设备上的数字';

  @override
  String get commonTryAgain => '重试';

  @override
  String get commonDone => '完成';

  @override
  String get chatExportTitle => '导出聊天记录';

  @override
  String get chatExportSuccess => '导出成功';

  @override
  String chatExportFailed(String error) {
    return '导出失败: $error';
  }

  @override
  String get chatExportFormat => '导出格式';

  @override
  String get chatExportHtmlDesc => '可在任何浏览器中打开的精美排版';

  @override
  String get chatExportJsonDesc => '机器可读的结构化数据格式';

  @override
  String get chatExportDateRange => '日期范围';

  @override
  String get chatExportAll => '全部消息';

  @override
  String get chatExportLastWeek => '最近7天';

  @override
  String get chatExportLastMonth => '最近一个月';

  @override
  String get chatExportLast3Months => '最近三个月';

  @override
  String get chatExportMessageCount => '待导出消息';

  @override
  String get chatExportButton => '导出并分享';

  @override
  String get chatMediaGallery => '媒体文件';

  @override
  String get chatExportHistory => '导出聊天记录';

  @override
  String get pdfLoadFailed => '加载 PDF 失败';

  @override
  String pdfPageIndicator(int current, int total) {
    return '$current / $total';
  }

  @override
  String get mediaAll => '全部';

  @override
  String get mediaImages => '图片';

  @override
  String get mediaVideos => '视频';

  @override
  String get mediaFiles => '文件';

  @override
  String get mediaAudio => '音频';

  @override
  String mediaItemsCount(int count) {
    return '$count 项';
  }

  @override
  String get mediaNoMediaFound => '暂无媒体文件';

  @override
  String get spacesTitle => '社区';

  @override
  String get spacesCreate => '创建社区';

  @override
  String get spacesJoined => '已加入';

  @override
  String get spacesDiscover => '发现';

  @override
  String get spacesNoJoined => '还没有加入任何社区';

  @override
  String get spacesExplore => '探索社区';

  @override
  String get spacesNoPublic => '没有找到公共社区';

  @override
  String get spacesJoin => '加入';

  @override
  String get spacesSubSpaces => '子社区';

  @override
  String get spacesChannels => '频道';

  @override
  String spacesMembersCount(int count) {
    return '$count 位成员';
  }

  @override
  String get spacesPublic => '公开';

  @override
  String get spacesPrivate => '私密';

  @override
  String get spacesSuggested => '推荐';

  @override
  String spacesChannelsCount(int count) {
    return '$count 个频道';
  }

  @override
  String get callInCallChat => '通话中聊天';

  @override
  String callMessagesCount(int count) {
    return '$count 条消息';
  }

  @override
  String get callNoMessagesYet => '暂无消息\n发送一条消息开始聊天';

  @override
  String get callTypeMessage => '输入消息...';

  @override
  String get callYouSender => '我';

  @override
  String get callChatLabel => '聊天';

  @override
  String get chatEdited => '已编辑';

  @override
  String get chatEditHistory => '编辑历史';

  @override
  String get chatOriginalMessage => '原始消息';

  @override
  String chatEditedAt(String time) {
    return '编辑于 $time';
  }

  @override
  String get chatViewOnce => '阅后即焚';

  @override
  String get chatViewOncePhoto => '阅后即焚照片';

  @override
  String get chatViewOnceVideo => '阅后即焚视频';

  @override
  String get chatViewOnceViewed => '已查看';

  @override
  String get chatViewOnceExpired => '已过期';

  @override
  String get chatViewOnceTap => '点击查看';

  @override
  String get chatAutoFaceBlur => '发送照片模糊人脸';

  @override
  String get chatAutoFaceBlurDesc => '发送照片时自动模糊人脸';

  @override
  String get threadReplyInThread => '在线程中回复';

  @override
  String threadReplies(int count) {
    return '$count 条回复';
  }

  @override
  String get threadReply => '1 条回复';

  @override
  String threadLatestReply(String preview) {
    return '最新: $preview';
  }

  @override
  String get threadTitle => '消息线程';

  @override
  String get threadReplyPlaceholder => '在线程中回复...';

  @override
  String threadParticipants(int count) {
    return '$count 位参与者';
  }

  @override
  String get voiceRoomTitle => '语音聊天室';

  @override
  String get voiceRoomCreate => '创建语音房间';

  @override
  String get voiceRoomJoin => '加入';

  @override
  String get voiceRoomLeave => '离开';

  @override
  String get voiceRoomEnd => '结束房间';

  @override
  String get voiceRoomRaiseHand => '举手';

  @override
  String get voiceRoomLowerHand => '放下手';

  @override
  String get voiceRoomMute => '静音';

  @override
  String get voiceRoomUnmute => '取消静音';

  @override
  String get voiceRoomHost => '主持人';

  @override
  String get voiceRoomSpeakers => '发言者';

  @override
  String get voiceRoomListeners => '听众';

  @override
  String get voiceRoomLive => '直播中';

  @override
  String get voiceRoomEnded => '已结束';

  @override
  String get voiceRoomScheduled => '已预约';

  @override
  String get voiceRoomApprove => '批准发言';

  @override
  String get voiceRoomDemote => '移至听众';

  @override
  String voiceRoomHandRaised(String name) {
    return '$name 举手了';
  }

  @override
  String get voiceRoomName => '房间名称';

  @override
  String get voiceRoomTopic => '话题（可选）';

  @override
  String get voiceRoomNoActive => '暂无活跃的语音房间';

  @override
  String get voiceRoomConnecting => '连接中...';

  @override
  String get usernameTitle => '用户名';

  @override
  String get usernameSet => '设置用户名';

  @override
  String get usernameChange => '修改用户名';

  @override
  String get usernamePlaceholder => '输入用户名';

  @override
  String get usernameAvailable => '用户名可用';

  @override
  String get usernameUnavailable => '用户名已被占用';

  @override
  String get usernameInvalid => '3-30个字符，小写字母、数字、下划线，必须以字母开头';

  @override
  String get usernameReserved => '此用户名为保留名称';

  @override
  String get usernameSaved => '用户名已保存';

  @override
  String get usernameSearchHint => '通过 @用户名 搜索';

  @override
  String get ensName => 'ENS 域名';

  @override
  String get ensLinked => '已关联 ENS';

  @override
  String get ensResolving => '正在解析 ENS...';

  @override
  String get ensNotFound => '未找到 ENS 域名';

  @override
  String get tokenGateTitle => '代币门控';

  @override
  String get tokenGateEnable => '启用代币门控';

  @override
  String get tokenGateDisable => '禁用代币门控';

  @override
  String get tokenGateAddRule => '添加规则';

  @override
  String get tokenGateRemoveRule => '删除规则';

  @override
  String get tokenGateContractAddress => '合约地址';

  @override
  String get tokenGateMinBalance => '最低余额';

  @override
  String get tokenGateTokenId => '代币 ID（ERC-1155）';

  @override
  String get tokenGateChainId => '链 ID';

  @override
  String get tokenGateVerifying => '正在验证代币持有...';

  @override
  String get tokenGateVerified => '验证通过';

  @override
  String get tokenGateDenied => '您未满足代币要求';

  @override
  String get tokenGateOperatorAnd => '需满足所有规则';

  @override
  String get tokenGateOperatorOr => '满足任一规则即可';

  @override
  String get tokenGateRuleErc20 => 'ERC-20 代币';

  @override
  String get tokenGateRuleErc721 => 'NFT (ERC-721)';

  @override
  String get tokenGateRuleErc1155 => '多代币 (ERC-1155)';

  @override
  String get tokenGateRuleNative => '原生代币';

  @override
  String get tokenGateSaved => '代币门控已保存';

  @override
  String get tokenGateEnableDescription => '要求成员持有指定代币才能加入';

  @override
  String get tokenGateOperator => '规则逻辑';

  @override
  String get tokenGateRules => '规则列表';

  @override
  String get tokenGateSymbol => '代币符号（可选）';

  @override
  String get tokenGateChain => '区块链';

  @override
  String get tokenGateTokenStandard => '代币标准';

  @override
  String get tokenGateDenialMessage => '拒绝消息';

  @override
  String get tokenGateDenialMessageHint => '验证失败时显示的消息';

  @override
  String get tokenGateVerifyTitle => '代币验证';

  @override
  String get tokenGateVerifyPassed => '验证通过';

  @override
  String get tokenGateVerifyFailed => '验证未通过';

  @override
  String get tokenGateRetryVerify => '重新验证';

  @override
  String get tokenGateRequired => '要求';

  @override
  String get tokenGateYourBalance => '你的余额';

  @override
  String get tokenGateRulesActive => '条规则生效';

  @override
  String get tokenGateDisabled => '未启用';

  @override
  String get ensNotBound => '未绑定';

  @override
  String get liveLocation => '实时位置';

  @override
  String get stopLiveLocation => '停止共享';

  @override
  String get startLiveLocation => '开始共享';

  @override
  String get selectDuration => '选择共享时长';

  @override
  String get groupChatFiles => '聊天文件';

  @override
  String get groupLinks => '链接';

  @override
  String get groupNoLinks => '暂无链接';

  @override
  String get chatBackground => '聊天背景';

  @override
  String get solidColors => '纯色';

  @override
  String get gradients => '渐变';

  @override
  String get defaultBackground => '默认';

  @override
  String get settingsFontSizeSlider => '字体大小';

  @override
  String get autoDownload => '自动下载';

  @override
  String get images => '图片';

  @override
  String get voice => '语音';

  @override
  String get video => '视频';

  @override
  String get files => '文件';

  @override
  String get mobileData => '移动数据';

  @override
  String get roaming => '漫游';

  @override
  String get storageManagement => '存储管理';

  @override
  String get totalUsage => '总用量';

  @override
  String get cache => '缓存';

  @override
  String get other => '其他';

  @override
  String get clearCache => '清理缓存';

  @override
  String get cacheCleared => '缓存已清除';

  @override
  String get clearCacheFailed => '清理缓存失败';

  @override
  String get confirmClearCache => '确认清理所有缓存数据？';

  @override
  String get mapView => '地图视图';

  @override
  String liveLocationSharingCount(int count) {
    return '$count 人正在共享位置';
  }

  @override
  String get minutes15 => '15 分钟';

  @override
  String get minutes30 => '30 分钟';

  @override
  String get hour1 => '1 小时';

  @override
  String get hours8 => '8 小时';

  @override
  String get personalCard => '个人名片';

  @override
  String get downloadFailed => '下载失败';

  @override
  String get locationExpired => '已过期';

  @override
  String secondsRemaining(int count) {
    return '$count秒';
  }

  @override
  String minutesRemaining(int count) {
    return '$count分钟';
  }

  @override
  String hoursMinutesRemaining(int hours, int minutes) {
    return '$hours小时$minutes分钟';
  }

  @override
  String get favoriteMessages => '收藏消息';

  @override
  String get linksCopied => '链接已复制';

  @override
  String get noLinksFound => '未找到链接';

  @override
  String get roomStorageRanking => '房间存储排行';

  @override
  String get downloadComplete => '下载完成';

  @override
  String get downloading => '下载中...';

  @override
  String get draftSaved => '草稿已保存';

  @override
  String get voiceRecording => '语音录制';

  @override
  String get searchLocation => '搜索地点';

  @override
  String get tapToSearch => '点击搜索';

  @override
  String get settingsThisDevice => '本设备';

  @override
  String get settingsJustNow => '刚刚';

  @override
  String get settingsDeviceId => '设备 ID';

  @override
  String get settingsStatus => '状态';

  @override
  String get settingsLastActive => '最后活跃';

  @override
  String get settingsIpAddress => 'IP 地址';

  @override
  String get settingsRenameDevice => '重命名设备';

  @override
  String get settingsDeviceNameHint => '输入设备名称';

  @override
  String get settingsDeviceRenamed => '设备已重命名';

  @override
  String get settingsRenameFailed => '重命名失败';

  @override
  String get settingsRemoteLogout => '远程登出';

  @override
  String settingsRemoteLogoutConfirm(String deviceName) {
    return '确定要登出「$deviceName」吗？此操作无法撤销。';
  }

  @override
  String get settingsDeviceLoggedOut => '设备已登出';

  @override
  String get settingsLogoutFailed => '登出失败';

  @override
  String get settingsLogout => '登出';

  @override
  String get settingsVerifyIdentity => '验证身份';

  @override
  String get settingsEnterPasswordToConfirm => '请输入密码以确认此操作。';

  @override
  String get scheduledSendTitle => '定时发送';

  @override
  String get scheduledSendInOneHour => '1小时后';

  @override
  String get scheduledSendTonight => '今晚 (20:00)';

  @override
  String get scheduledSendTomorrowMorning => '明早 (9:00)';

  @override
  String get scheduledSendCustom => '自定义时间';

  @override
  String get scheduledMessageLabel => '定时发送';

  @override
  String get scheduledMessageCancel => '取消定时发送';

  @override
  String get chatLockTitle => '聊天锁';

  @override
  String get chatLockEnable => '锁定此聊天';

  @override
  String get chatLockDisable => '解锁此聊天';

  @override
  String get chatLockDescription => '锁定的聊天需要通过生物识别或 PIN 码验证才能打开';

  @override
  String get chatLockVerifyTitle => '聊天已锁定';

  @override
  String get chatLockVerifySubtitle => '验证后访问此聊天';

  @override
  String get chatLockVerifyFailed => '验证失败';

  @override
  String get chatLockEnabled => '聊天已锁定';

  @override
  String get chatLockDisabled => '聊天已解锁';

  @override
  String get chatLockPinTitle => '输入 PIN 码';

  @override
  String get chatLockPinSetTitle => '设置 PIN 码';

  @override
  String get chatLockPinConfirmTitle => '确认 PIN 码';

  @override
  String get chatLockPinMismatch => 'PIN 码不一致';

  @override
  String get chatLockUseBiometric => '使用生物识别';

  @override
  String get chatLockUsePin => '使用 PIN 码';

  @override
  String get mediaEditorUndo => '撤销';

  @override
  String get mediaEditorRedo => '重做';

  @override
  String get mediaEditorCrop => '裁剪';

  @override
  String get mediaEditorFilter => '滤镜';

  @override
  String get mediaEditorDraw => '涂鸦';

  @override
  String get mediaEditorText => '文字';

  @override
  String get aiAssistant => 'AI 助手';

  @override
  String get aiAssistantWelcome => '你好！我是 N42 AI 助手，有什么可以帮你的吗？';

  @override
  String get aiAssistantNotConfigured => 'AI 服务未配置';

  @override
  String get aiAssistantSettings => 'AI 设置';

  @override
  String get aiAssistantClearHistory => '清空对话历史';

  @override
  String get aiAssistantClearHistoryConfirm => '确定清空所有 AI 对话历史？';

  @override
  String get aiAssistantStopGenerating => '停止生成';

  @override
  String get aiAssistantModel => '模型';

  @override
  String get aiAssistantTemperature => '温度';

  @override
  String get aiAssistantMaxTokens => '最大令牌数';

  @override
  String get aiAssistantContextWindow => '上下文窗口';

  @override
  String get aiAssistantServiceStatus => '服务状态';

  @override
  String get aiAssistantAvailable => '可用';

  @override
  String get aiAssistantUnavailable => '不可用';

  @override
  String get aiSummarize => 'AI 总结';

  @override
  String aiSummarizeUnread(int count) {
    return 'AI 总结 $count 条未读消息';
  }

  @override
  String get aiSummarizeLoading => '正在总结...';

  @override
  String get aiSummarizeError => '总结失败';

  @override
  String get aiRewrite => 'AI 改写';

  @override
  String get aiRewriteFormal => '正式';

  @override
  String get aiRewriteCasual => '轻松';

  @override
  String get aiRewritePlayful => '俏皮';

  @override
  String get aiRewriteProfessional => '专业';

  @override
  String get aiRewriteAccept => '使用';

  @override
  String get aiRewriteCancel => '取消';

  @override
  String get aiRewriteLoading => '正在改写...';

  @override
  String get aiLinkSummary => 'AI 摘要';

  @override
  String get aiLinkSummaryAnalyzing => '正在分析...';

  @override
  String get chatFolderManagement => '管理文件夹';

  @override
  String get chatFolderSystem => '系统文件夹';

  @override
  String get chatFolderCustom => '自定义文件夹';

  @override
  String get chatFolderEmpty => '暂无自定义文件夹';

  @override
  String get chatFolderCreate => '创建文件夹';

  @override
  String get chatFolderEdit => '编辑文件夹';

  @override
  String get chatFolderNameHint => '文件夹名称';

  @override
  String get chatFolderAll => '全部';

  @override
  String get chatFolderUnread => '未读';

  @override
  String get chatFolderPersonal => '私聊';

  @override
  String get chatFolderGroups => '群组';

  @override
  String get chatFolderChannels => '频道';

  @override
  String get chatFolderMuted => '已静音';

  @override
  String get storyAddMusic => '添加音乐';

  @override
  String get storyChangeMusic => '更换音乐';

  @override
  String get storyBackgroundMusic => '背景音乐';

  @override
  String get storyMusicPreview => '预览 (最长15秒)';

  @override
  String get storyChooseFromDevice => '从设备选择';

  @override
  String get storyUseThisMusic => '使用此音乐';

  @override
  String get authPasskeyNotSupported => '此设备不支持 Passkey';

  @override
  String get authPasskeyRegister => '注册 Passkey';

  @override
  String get authPasskeyNoRegistered => '未注册 Passkey';

  @override
  String get authPasskeyRegisterHint => '为当前账号注册 Passkey，独立 Passkey 登录入口后续开放。';

  @override
  String get authPasskeyNameYours => '为 Passkey 命名';

  @override
  String get authPasskeyRegistered => 'Passkey 已保存到当前账号';

  @override
  String get authPasskeyDeleted => 'Passkey 已从当前账号移除';

  @override
  String authPasskeyDeleteConfirm(String name) {
    return '删除 Passkey \"$name\"？如需后续使用 Passkey 登录，需要重新注册。';
  }

  @override
  String get momentVisibilityPublic => '公开';

  @override
  String get momentVisibilityPrivate => '私密';

  @override
  String get momentVisibilityPartial => '部分可见';

  @override
  String get momentVisibilityExcluded => '不给谁看';

  @override
  String momentUserMoments(String userName) {
    return '$userName的朋友圈';
  }

  @override
  String get momentForwardTo => '转发给';

  @override
  String get momentForwardSuccess => '转发成功';

  @override
  String get momentSelectFriends => '选择好友';

  @override
  String get momentSelectTags => '按标签选择';

  @override
  String momentSelectedCount(int count) {
    return '已选择 ($count)';
  }

  @override
  String get momentNoMomentsYet => '暂无动态';

  @override
  String get momentForwardMoment => '转发动态';

  @override
  String get momentAddComment => '写评论...';

  @override
  String momentForwardContent(String content) {
    return '[朋友圈] $content';
  }

  @override
  String get momentDeleteMoment => '删除动态';

  @override
  String get momentDeleteConfirm => '确定要删除这条动态吗？';

  @override
  String get momentComment => '评论';

  @override
  String get momentWriteComment => '写评论...';

  @override
  String get momentLike => '赞';

  @override
  String get momentUnlike => '取消';

  @override
  String get momentForward => '转发';

  @override
  String get momentDelete => '删除';

  @override
  String get momentReply => '回复';

  @override
  String get momentMoment => '动态';

  @override
  String momentLikesCount(int count) {
    return '$count 个赞';
  }

  @override
  String momentCommentsCount(int count) {
    return '$count 条评论';
  }

  @override
  String get momentNoComments => '暂无评论';

  @override
  String get momentFailedToLoad => '图片加载失败';

  @override
  String momentReplyTo(String userName) {
    return '回复 $userName...';
  }

  @override
  String get momentNoConversations => '暂无会话';

  @override
  String get momentJustNow => '刚刚';

  @override
  String momentMinutesAgo(int count) {
    return '$count分钟前';
  }

  @override
  String momentHoursAgo(int count) {
    return '$count小时前';
  }

  @override
  String momentDaysAgo(int count) {
    return '$count天前';
  }

  @override
  String get chatGroupAnnouncementHint => '输入群公告';

  @override
  String get chatGroupAnnouncementEmpty => '暂无群公告';

  @override
  String get chatEditNickname => '编辑群暱称';

  @override
  String get chatNicknameHint => '输入你在群里的暱称';

  @override
  String get contactAddPhoneHint => '输入电话号码';

  @override
  String get contactNotesHint => '添加联系人备忘';

  @override
  String get reportTitle => '投诉';

  @override
  String get reportReasonSpam => '垃圾信息';

  @override
  String get reportReasonHarassment => '骚扰';

  @override
  String get reportReasonFraud => '欺诈';

  @override
  String get reportReasonOther => '其他';

  @override
  String get reportSubmitted => '投诉已提交';

  @override
  String get reportDescription => '补充说明（选填）';

  @override
  String get qrcodeSaved => '二维码已保存到相册';

  @override
  String get chatSendRedPacketInChat => '请在聊天中发送红包';

  @override
  String get commonSaveFailed => '保存失败';

  @override
  String get reportSelectReason => '请选择投诉原因';

  @override
  String get reportUnavailable => '登录后即可举报。';

  @override
  String get reportAccountChanged => '账户已切换。请重新打开此举报页面后发送。';

  @override
  String get reportUnsupported => '此主服务器不支持举报用户。';

  @override
  String get reportRoomUnsupported => '此主服务器不支持举报房间。';

  @override
  String get reportRateLimited => '举报过于频繁，请稍后重试。';

  @override
  String get reportCouldNotSend => '无法发送举报，请重试。';

  @override
  String get gameCenter => '游戏中心';

  @override
  String get gameHighScore => '最高分';

  @override
  String get gameScore => '分数';

  @override
  String get gameOver => '游戏结束';

  @override
  String get gamePlayAgain => '再来一局';

  @override
  String get gameLeaderboard => '排行榜';

  @override
  String get gamePause => '暂停';

  @override
  String get gameResume => '点击继续';

  @override
  String get gameConfirmExit => '确定退出游戏？';

  @override
  String get gameNoScores => '暂无记录';

  @override
  String get game2048 => '2048';

  @override
  String get game2048Desc => '合并数字到 2048';

  @override
  String get gameBlockDrop => '方块消除';

  @override
  String get gameBlockDropDesc => '消除方块行';

  @override
  String get gameMinesweeper => '扫雷';

  @override
  String get gameMinesweeperDesc => '找出所有安全格';

  @override
  String get gameMatch3 => '消消乐';

  @override
  String get gameMatch3Desc => '连接3个以上宝石';

  @override
  String get gameMinesweeperEasy => '初级';

  @override
  String get gameMinesweeperMedium => '中级';

  @override
  String get gameMinesLeft => '剩余雷数';

  @override
  String get gameTimeLeft => '时间';

  @override
  String get gameLevel => '等级';

  @override
  String get gameNext => '下一个';

  @override
  String get gameBestTime => '最佳用时';

  @override
  String get gameNewRecord => '新纪录！';

  @override
  String get gameLines => '行数';

  @override
  String get storyMyStory => '我的动态';

  @override
  String get storageSmartCleanup => '智能清理';

  @override
  String get storageOldMediaFiles => '旧媒体文件';

  @override
  String get storageLargeFiles => '大文件';

  @override
  String get storageAppCache => '应用缓存';

  @override
  String get storageSettings => '存储设置';

  @override
  String get storageAutoCleanup => '自动清理';

  @override
  String storageAutoCleanupDesc(int days) {
    return '自动清理 $days 天以上未访问的文件';
  }

  @override
  String get storageCleanupPeriod => '清理周期';

  @override
  String get storagePreserveThumbnails => '保留缩略图';

  @override
  String get storagePreserveThumbnailsDesc => '清理时保留图片缩略图';

  @override
  String get storageWarningHigh => '存储空间较高，建议清理旧文件。';

  @override
  String get storageWarningCritical => '存储空间严重不足，请立即清理。';

  @override
  String storageFreed(String size, int count) {
    return '已释放 $size（$count 个文件）';
  }

  @override
  String storageDays(int days) {
    return '$days 天';
  }

  @override
  String storageViewAllRooms(int count) {
    return '查看全部 $count 个房间';
  }

  @override
  String get storageNoFiles => '暂无文件';

  @override
  String get storageFilePinned => '已保留';

  @override
  String storageDeleteSelected(int count) {
    return '删除 $count 个选中文件？文件可从服务器重新下载。';
  }

  @override
  String get backupRestore => '备份与恢复';

  @override
  String get backupCreate => '创建备份';

  @override
  String get backupCreateDesc => '备份设置和加密密钥。消息将在重新登录后从服务器恢复。';

  @override
  String get backupIncludeKeys => '包含加密密钥';

  @override
  String get backupIncludeKeysDesc => '读取加密消息所必需';

  @override
  String get backupPasswordProtect => '密码保护';

  @override
  String get backupEnterPassword => '输入备份密码';

  @override
  String get backupHistory => '备份历史';

  @override
  String get backupNoBackups => '暂无备份';

  @override
  String get backupRestore2 => '恢复';

  @override
  String get backupDelete => '删除';

  @override
  String get backupDeleteConfirm => '确定删除此备份？此操作不可撤销。';

  @override
  String get backupRestoreFromFile => '从文件恢复';

  @override
  String get backupRestoreFromFileDesc => '导入来自其他设备或之前备份的 .n42backup 文件。';

  @override
  String get backupChooseFile => '选择备份文件';

  @override
  String get backupRestoring => '恢复中...';

  @override
  String backupCreated(int rooms, int messages) {
    return '备份已创建：$rooms 个房间，$messages 条消息';
  }

  @override
  String backupRestored(int settings, int rooms) {
    return '已恢复 $settings 项设置（来自 $rooms 个房间）';
  }

  @override
  String backupFailed(String error) {
    return '备份失败：$error';
  }

  @override
  String get backupPasswordRequired => '此备份需要密码';

  @override
  String get blocGroupNotFound => '群组未找到';

  @override
  String blocGroupMembersInvited(int count) {
    return '已邀请$count位成员';
  }

  @override
  String get blocGroupMemberRemoved => '成员已移除';

  @override
  String get blocGroupAdminRemoved => '已取消管理员';

  @override
  String get blocGroupLeft => '已退出群聊';

  @override
  String get blocGroupDisbanded => '群聊已解散';

  @override
  String get blocGroupJoined => '已加入群聊';

  @override
  String get blocGroupInviteDeclined => '已拒绝邀请';

  @override
  String get blocGroupTokenGateUpdated => 'Token 门槛已更新';

  @override
  String get blocTransferProcessing => '转账处理中...';

  @override
  String get blocTransferCancelled => '转账已取消';

  @override
  String get blocTransferFailed => '转账失败';

  @override
  String get blocPaymentProcessing => '支付处理中...';

  @override
  String get blocPaymentFailed => '支付失败';

  @override
  String get groupMaxMembers => '群人数上限';

  @override
  String get groupMaxMembersUnlimited => '不限';

  @override
  String get groupMaxMembersHint => '输入上限（留空表示不限）';

  @override
  String get groupMaxMembersUpdated => '群人数上限已更新';

  @override
  String get groupFull => '群已满员';

  @override
  String get groupChannels => '话题频道';

  @override
  String get groupChannelsEmpty => '暂无话题频道';

  @override
  String get groupChannelsCount => '个频道';

  @override
  String get groupChannelCreate => '新建频道';

  @override
  String get groupChannelName => '频道名称';

  @override
  String get groupChannelTopic => '频道话题（可选）';

  @override
  String get groupChannelDelete => '删除频道';

  @override
  String get groupChannelDeleteConfirm => '确认删除此频道？消息不可恢复。';

  @override
  String get groupBotSettings => 'Bot 设置';

  @override
  String get groupBotEnabled => '启用 Bot';

  @override
  String get groupBotWelcomeMessage => '欢迎语模板';

  @override
  String get groupBotWelcomeHint => '用 \'name\' 作为新成员名字占位符';

  @override
  String get groupBotConfigUpdated => 'Bot 设置已更新';

  @override
  String get groupContentFilter => '关键词过滤';

  @override
  String get groupContentFilterEnabled => '启用关键词过滤';

  @override
  String get groupContentFilterReplace => '替换为 ***';

  @override
  String get groupContentFilterHide => '隐藏消息';

  @override
  String get groupContentFilterAddWord => '添加关键词';

  @override
  String get groupContentFilterUpdated => '内容过滤设置已更新';

  @override
  String get chatSlashCommands => '指令';

  @override
  String get chatCommandPoll => '/poll — 创建投票';

  @override
  String get chatCommandAnnounce => '/announce — 发布公告';

  @override
  String get chatCommandWelcome => '/welcome — 设置欢迎语';

  @override
  String get chatReportMessage => '举报';

  @override
  String get chatReportReason => '举报原因';

  @override
  String get chatReportSpam => '垃圾信息';

  @override
  String get chatReportHarassment => '骚扰';

  @override
  String get chatReportInappropriate => '违规内容';

  @override
  String get chatReportOther => '其他';

  @override
  String get chatReportSuccess => '举报已提交';

  @override
  String get spacesName => '社区名称';

  @override
  String get spacesNameHint => '例如：加密交易者';

  @override
  String get spacesNameRequired => '请输入社区名称';

  @override
  String get spacesDescription => '简介';

  @override
  String get spacesDescriptionHint => '介绍一下这个社区';

  @override
  String get spacesType => '社区类型';

  @override
  String get spacesPublicDesc => '任何人均可发现并加入';

  @override
  String get spacesPrivateDesc => '仅受邀成员可加入';

  @override
  String get spacesNotFound => '社区不存在';

  @override
  String get spacesSearch => '搜索社区...';

  @override
  String get spacesMembers => '成员';

  @override
  String get spacesNoChannels => '暂无频道';

  @override
  String get spacesLeave => '退出社区';

  @override
  String spacesLeaveConfirm(String name) {
    return '确定要退出「$name」吗？';
  }

  @override
  String get spacesDelete => '解散社区';

  @override
  String spacesDeleteConfirm(String name) {
    return '此操作将永久删除「$name」及其所有频道，且不可撤销。';
  }

  @override
  String get spacesCreateChannel => '创建频道';

  @override
  String get spacesChannelName => '频道名称';

  @override
  String get spacesChannelTopic => '话题（可选）';

  @override
  String get spacesDeleteChannel => '删除频道';

  @override
  String spacesDeleteChannelConfirm(String name) {
    return '确定要删除频道「#$name」吗？';
  }

  @override
  String get spacesEditName => '修改名称';

  @override
  String get spacesEditDescription => '修改简介';

  @override
  String spacesViewAllMembers(int count) {
    return '查看全部 $count 位成员';
  }

  @override
  String spacesKickMemberTitle(String name) {
    return '踢出 $name';
  }

  @override
  String spacesBanMemberTitle(String name) {
    return '封禁 $name';
  }

  @override
  String get spacesPromoteAdmin => '设为管理员';

  @override
  String get spacesDemoteAdmin => '撤销管理员';

  @override
  String get spacesInviteMember => '邀请成员';

  @override
  String get spacesInviteMemberUserId => '用户 ID（如 @user:server.com）';

  @override
  String get spacesSave => '保存';

  @override
  String get settingsScreenshotProtection => '截图防护';

  @override
  String get settingsScreenshotProtectionDesc => '防止截图和屏幕录制';

  @override
  String get chatSelfDestructTimer => '阅后即焚';

  @override
  String get chatTimerPickerTitle => '设置阅后即焚时间';

  @override
  String get chatTimerOff => '关闭';

  @override
  String get onChainNotificationsTitle => '链上事件';

  @override
  String get onChainMarkAllRead => '全部已读';

  @override
  String get onChainNoNotifications => '暂无链上事件';

  @override
  String get onChainNoNotificationsDesc => '来自订阅频道的事件通知将在此显示';

  @override
  String get onChainViewDetails => '查看详情';

  @override
  String get chatCommandHelp => '/help — 查看所有命令';

  @override
  String get chatCommandPrice => '/price — 查询代币价格';

  @override
  String get chatCommandBalance => '/balance — 查看钱包余额';

  @override
  String get chatCommandChains => '/chains — 查看 236+ 条支持链';

  @override
  String get chatMiniApps => '应用';

  @override
  String get miniAppMarketTitle => '小程序';

  @override
  String get miniAppCategoryAll => '全部';

  @override
  String get miniAppSearch => '搜索应用...';

  @override
  String get miniAppFeatured => '精选';

  @override
  String get miniAppAllApps => '全部应用';

  @override
  String get miniAppNoResults => '未找到应用';

  @override
  String get slideToPayLabel => '→→→  滑动确认';

  @override
  String get slideToPayConfirming => '确认中...';

  @override
  String get redPacketBestLuck => '最佳手气';

  @override
  String get redPacketBestLuckCongrats => '最佳手气！你抢到了最多！';

  @override
  String redPacketStats(int claimed, int total) {
    return '$claimed / $total 个已领取';
  }

  @override
  String get redPacketStatsTotal => '共计';

  @override
  String redPacketGrabbedViral(String amount, String token) {
    return '🧧 抢到了红包 • $amount $token';
  }

  @override
  String get web3SearchHint => '@matrix:id  •  0x 钱包地址  •  name.eth';

  @override
  String get web3SearchPlaceholder => '搜索 ID、钱包地址或 ENS...';

  @override
  String get web3WalletAddress => '钱包地址';

  @override
  String get web3AddressCopied => '地址已复制';

  @override
  String get web3Copy => '复制';

  @override
  String get web3SendMessage => '发消息';

  @override
  String get web3SendToWallet => '发送到钱包';

  @override
  String get web3WalletOnlyHint => '该地址尚无 N42 账号。对方加入后消息将自动送达。';

  @override
  String get web3NftAvatar => 'NFT 头像';

  @override
  String get web3ResolveFailed => '身份解析失败';

  @override
  String web3EnsNotFound(String name) {
    return 'ENS 名称“$name”未找到';
  }

  @override
  String get web3NoN42AccountTitle => '无 N42 账号';

  @override
  String get web3NoN42AccountDesc => '该钱包地址尚无 N42 账号。您可以分享 N42 邀请链接邀请对方加入。';

  @override
  String get web3ShareInvite => '分享邀请';

  @override
  String get nftPickerTitle => '选择 NFT 头像';

  @override
  String get nftPickerTabPopular => '热门';

  @override
  String get nftPickerTabCustom => '自定义';

  @override
  String get nftPickerChain => '链';

  @override
  String get nftPickerContract => '合约地址';

  @override
  String get nftPickerTokenId => '代币 ID';

  @override
  String get nftPickerVerifyOwnership => '验证所有权并预览';

  @override
  String get nftPickerUseAsAvatar => '用作头像';

  @override
  String get nftPickerPreview => '预览';

  @override
  String get nftPickerNotOwned => '您不拥有这个 NFT';

  @override
  String get nftPickerInvalidTokenId => '无效的 Token ID';

  @override
  String get nftPickerEnterBoth => '请输入合约地址和 Token ID';

  @override
  String get nftPickerInfoTitle => 'NFT 头像 — 链上身份验证';

  @override
  String get nftPickerInfoDesc =>
      '绑定您持有的 NFT 作为头像。任何人均可在链上验证归属权。在 N42 全应用中以金色边框标识。';

  @override
  String get nftPickerPopularCollections => '热门 NFT 项目';

  @override
  String get nftPickerWalletHint => '连接 N42 钱包，自动发现您在 236+ 条链上持有的 NFT。';

  @override
  String get profileBindNftAvatar => '绑定 NFT 头像';

  @override
  String get profileChangeAvatar => '更换头像';

  @override
  String get groupTopics => '群话题';

  @override
  String get groupTopicsEmpty => '暂无话题';

  @override
  String get syncInProgress => '正在同步历史消息...';

  @override
  String get recoveryKeyReminderTitle => '保护您的消息';

  @override
  String get recoveryKeyReminderDesc => '创建恢复密钥以在多设备上安全同步加密消息';

  @override
  String get recoveryKeySetupNow => '立即设置';

  @override
  String get recoveryKeyRemindLater => '稍后提醒';

  @override
  String get channelReadOnly => '仅管理员可在此频道发言';

  @override
  String get channelSubscribers => '订阅者';

  @override
  String get channelVerified => '已认证频道';

  @override
  String get redPacketHistory => '红包记录';

  @override
  String get redPacketSent => '已发出';

  @override
  String get redPacketReceived => '已收到';

  @override
  String get redPacketExpired => '已过期';

  @override
  String get redPacketClaimed => '已领取';

  @override
  String get redPacketInsufficientBalance => '余额不足';

  @override
  String selfDestructCountdown(String time) {
    return '$time 后销毁';
  }

  @override
  String get messageDestroyed => '消息已销毁';

  @override
  String miniAppPermissionDenied(String permission) {
    return '权限不足：$permission';
  }

  @override
  String get aiSuggestionGasFee => '什么是 Gas 费？';

  @override
  String get aiSuggestionDefi => 'DeFi 入门';

  @override
  String get aiSuggestionSecurity => '如何检查合约安全';

  @override
  String get aiSuggestionBridge => '跨链桥接';

  @override
  String get channelDiscoverTitle => '发现频道';

  @override
  String get channelDiscoverSearch => '搜索频道...';

  @override
  String get channelJoin => '加入';

  @override
  String get channelJoined => '已加入';

  @override
  String get channelCategory => '分类';

  @override
  String slowModeCooldown(int seconds) {
    return '慢速模式：请等待 $seconds 秒';
  }

  @override
  String get addressCopyAction => '复制地址';

  @override
  String get addressSendMessage => '发消息';

  @override
  String get addressViewProfile => '查看资料';

  @override
  String get sendToAddress => '通过钱包地址发消息';

  @override
  String get blocAuthSendVerificationCodeFailed => '发送验证码失败';

  @override
  String get blocAuthServerNoEmailPasswordReset => '该服务器不支持通过邮箱重置密码';

  @override
  String get blocAuthResetPasswordFailed => '重置密码失败';

  @override
  String get blocAuthChangePasswordFailed => '修改密码失败';

  @override
  String get blocAuthOldPasswordWrong => '原密码错误';

  @override
  String get blocAuthLoginCancelled => '登录已取消';

  @override
  String get blocAuthGoogleLoginFailed => 'Google 登录失败';

  @override
  String get blocAuthAppleLoginFailed => 'Apple 登录失败';

  @override
  String get blocAuthSsoLoginFailed => 'SSO 登录失败';

  @override
  String get blocAuthFacebookLoginFailed => 'Facebook 登录失败';

  @override
  String get blocAuthTwitterLoginFailed => 'Twitter 登录失败';

  @override
  String get blocAuthWeChatLoginFailed => '微信登录失败';

  @override
  String get blocAuthWeChatNotConfigured => '微信登录未配置';

  @override
  String get blocAuthWeChatNotInstalled => '请先安装微信';

  @override
  String get blocAuthPasswordWrong => '密码错误';

  @override
  String get blocAuthEmailAlreadyBound => '该邮箱已被其他账号绑定';

  @override
  String get blocAuthChangeEmailFailed => '修改邮箱失败';

  @override
  String get blocAuthVerificationCodeInvalid => '验证码错误或已过期';

  @override
  String get blocAuthSessionExpired => '会话已失效，请重新登录';

  @override
  String get blocAuthSessionIncomplete => '会话数据不完整，请重新登录';

  @override
  String get chatReadingMode => '阅读模式';

  @override
  String get groupPoints => '积分';

  @override
  String get settingsPrivacySecurity => '隐私与安全';

  @override
  String get settingsSystemAccounts => '系统与账号';

  @override
  String get settingsNotificationPrivacy => '通知隐私';

  @override
  String get settingsSenderOnly => '仅显示发送者';

  @override
  String get settingsHiddenNotification => '隐藏发送者和消息';

  @override
  String get settingsSmartFilter => '智能过滤';

  @override
  String get settingsEmailVerificationSent => '验证邮件已发送';

  @override
  String get settingsEmailLinkInstructions => '请打开邮件中的验证链接，然后返回此处确认。';

  @override
  String get settingsSendVerificationEmail => '发送验证邮件';

  @override
  String get chatLogoutKeyWarning => '登出前请备份加密金钥，否则可能无法再读取加密讯息。';

  @override
  String get settingsBiometricUnavailable => '生物识别暂不可用，请检查系统设置中的人脸或指纹录入及应用权限。';

  @override
  String get chatEncryptionNotReady => '安全连接尚未就绪，消息未发送。请双方检查网络和设备验证后重试。';

  @override
  String get contactRequestPending => '等待对方接受';

  @override
  String get chatFriendRequestPending => '好友关系尚未确认，请到“联系人 → 新的朋友”查看并处理申请后再发送。';

  @override
  String contactPhotoCount(int count) {
    return '$count张照片';
  }

  @override
  String get videoPublish => '发布视频';

  @override
  String get videoGoLive => '发起直播';

  @override
  String get videoSelect => '选择视频';

  @override
  String get videoLiveUnavailable => '当前无法发起直播';

  @override
  String get qrcodeAlbum => '相册';

  @override
  String get settingsSwitchAccount => '切换账号';

  @override
  String get chatFilterUnread => '未读';

  @override
  String get chatFilterEmpty => '此分类暂无会话';

  @override
  String get accountAdd => '添加账号';

  @override
  String get accountCurrent => '当前账号';

  @override
  String get accountSwitching => '正在切换账号…';

  @override
  String get accountSwitchFailed => '切换失败，请重试，或添加该账号重新登录。';

  @override
  String get accountSessionsHint => '在此切换账号，各账号的消息和安全会话独立保留。';

  @override
  String get accountNoSaved => '尚无已保存的账号';

  @override
  String get contactRequestSent => '申请已发送';

  @override
  String get contactRequestsIncoming => '收到的申请';

  @override
  String get contactRequestsOutgoing => '发出的申请';

  @override
  String get contactRequestHint => '申请通过后即可聊天和通话。';

  @override
  String get callReturnToCall => '返回通话';

  @override
  String get chatMessageSending => '发送中';

  @override
  String get chatMessageSent => '已发送';

  @override
  String get chatMessageDelivered => '已送达';

  @override
  String get chatMessageRead => '已读';

  @override
  String get chatMessageFailed => '未发送，点击重试。';

  @override
  String get chatMessageUnavailable => '此设备暂时无法读取这条消息，点击查看恢复选项。';

  @override
  String get contactStarredFriends => '星标朋友';

  @override
  String get chatRecipientKeysMissing =>
      '对方暂无可用的加密会话。请对方登录并打开应用后重试。日常换号请使用“切换账号”，不要退出登录。';

  @override
  String get chatSwitchForMessaging =>
      '需要换号？请选择“切换账号”以保留消息和安全会话。退出登录会撤销此设备，可能导致收到的加密消息无法读取。';

  @override
  String get aiServiceUnavailable => 'AI 总结服务暂不可用，请待服务恢复访问后重试。';

  @override
  String aiSummarizeMessages(int count) {
    return '总结最近 $count 条消息';
  }

  @override
  String groupMembershipSummary(int joined, int invited) {
    return '$joined 人已加入 · $invited 人待接受';
  }

  @override
  String contactPendingCount(int count) {
    return '$count 条待处理申请';
  }

  @override
  String get chatDraftLabel => '草稿';

  @override
  String get contactIndexLabel => '联系人索引';

  @override
  String get transferAssetUnavailable => '支付资产不可用';

  @override
  String get transferPaymentRequestUnavailable => '收款请求不可用';

  @override
  String get chatCatchUp => '群聊追赶';

  @override
  String get chatCatchUpMentions => '提及我的';

  @override
  String get chatCatchUpReplies => '回复我的';

  @override
  String get chatCatchUpPinned => '置顶消息';

  @override
  String get chatCatchUpScope => '提及和回复仅筛选已加载消息，包含已读消息。加载更早消息可查找更早的回复。';

  @override
  String get chatCatchUpLoadMore => '加载更早消息';

  @override
  String get chatActionPreview => '确认日历建议';

  @override
  String get chatActionPrivacy => '确认后，仅将下方标题和时间交给日历应用。请核对时区。日历账户可能同步此日程。';

  @override
  String get chatActionTitle => '聊天日程';

  @override
  String get chatActionSuggestion => '日历建议';

  @override
  String get chatUnreadAttention => '未读提及与回复';

  @override
  String get chatScanAgain => '重新扫描';

  @override
  String get chatUnreadScope => '按服务器顺序扫描至已读标记。打开会话即可阅读，刷新可重新扫描。';

  @override
  String get chatScanIncomplete => '尚未完整：历史、解密或已读标记不可用，请同步后重试。';

  @override
  String get chatHistoryShare => '补发选定历史';

  @override
  String get chatHistoryExplanation =>
      '仅管理员可用。选择普通文本和已入群成员的现有加密私聊。补发会在群内留下可见审计消息。';

  @override
  String get chatHistoryEnable => '启用补发';

  @override
  String get chatHistoryDisable => '停用补发';

  @override
  String get chatHistoryPolicy => '群历史补发策略';

  @override
  String get chatHistoryPolicyDetail =>
      '仅管理员可补发。启用时也将群历史可见性限制为入群之后。请设置下方文本消息限制并确认。';

  @override
  String get chatHistoryPolicySaved => '策略已保存';

  @override
  String get chatHistoryRecipient => '接收人的加密私聊';

  @override
  String get chatHistoryReview => '预览选定消息';

  @override
  String get chatHistoryMessages => '条消息';

  @override
  String get chatHistoryConfirmDetail =>
      '请确认接收人、每条正文和时间再补发。失败或结果未知时内容可能已发出，请先核对结果。';

  @override
  String get chatHistoryCompleted => '选定历史已发送，群内审计已确认';

  @override
  String get chatHistoryPending => '待核对：请先核对，再确认继续。发送结果未知的内容不会重发。';

  @override
  String get chatHistoryReconcile => '核对发送结果';

  @override
  String get chatHistoryFailed =>
      '未能完成。请检查管理员权限、群策略、加密、接收人成员身份和选定内容。若已开始发送，请核对结果。';

  @override
  String get chatDeviceActions => '设备端操作';

  @override
  String get chatDeviceActionsReview =>
      '确认后，仅将此消息交给系统的设备端操作建议。选择建议可打开日历、提醒事项或地图。';

  @override
  String get chatHistoryMaxMessages => '消息上限（1–50）';

  @override
  String get chatHistoryMaxHours => '回溯小时数（1–720）';

  @override
  String get chatNotifyAll => '所有消息';

  @override
  String get chatNotifyAllDescription => '此聊天中每条新消息都通知';

  @override
  String get chatNotifyMentions => '仅提及我';

  @override
  String get chatNotifyMentionsDescription => '仅在有人提及你或使用 @room 时通知';

  @override
  String get chatNotifyMutedDescription => '在所有设备上关闭此聊天的通知';

  @override
  String get scheduledMessagesTitle => '定时消息';

  @override
  String get scheduledMessagesEmpty => '暂无定时消息';

  @override
  String get scheduledMessagesHint => '长按发送、照片、文件、GIF 或贴纸，即可设置定时发送。';

  @override
  String get scheduledMessageCancelled => '已取消定时消息';

  @override
  String scheduledMessageCreatedAt(String time) {
    return '创建于 $time';
  }

  @override
  String get scheduledDeliveryUnconfirmed => '发送结果未确认';

  @override
  String get scheduledRecoveryCopy => '保存恢复副本';

  @override
  String get scheduledRecoveryCopyHint =>
      '副本保存在此设备，不会更改或发送消息。预览最多显示 8,000 个字符。';

  @override
  String get scheduledRecoveryCopies => '恢复副本';

  @override
  String get scheduledRecoveryReset => '重置损坏队列';

  @override
  String get scheduledRecoveryResetHint =>
      '完整副本已保存在此设备。要重置此账号的所有定时消息吗？部分消息可能已发送。副本和附件将保留，不会重新发送任何消息。';

  @override
  String get scheduledRecoveryExportHint =>
      '此文件包含未加密的草稿文本和账号信息，不包含附件。请选择可信的保存或分享位置。';

  @override
  String get scheduledRecoveryImport => '导入恢复副本';

  @override
  String get scheduledRecoveryImportHint =>
      '仅将预览内容保存为恢复副本，不会安排或发送消息。文件不含附件，文件作者未经验证。';

  @override
  String get scheduledRecoveryComposerHint =>
      '将文本追加到当前草稿以供检查，不会发送消息。附件、提及和定时设置不会恢复。请确认此消息是否已送达。';

  @override
  String get backupRecoverLegacyArchive => '恢复旧的本地历史';

  @override
  String get backupLegacyArchiveWarning =>
      '这些历史记录的账号归属未经验证。请仅将属于你的房间复制到下方账号，原始记录会保留。';

  @override
  String get backupOlderFiles => '旧备份文件';

  @override
  String get backupOlderFilesWarning => '这些文件可能属于其他账号。请选择文件，核对内容和账号归属后再恢复。';

  @override
  String get stickerImportTitle => '导入贴纸包';

  @override
  String get stickerImportLinkHint => 'Matrix 贴纸包链接';

  @override
  String get stickerImportPreview => '预览';

  @override
  String get stickerImportUnavailable => '此贴纸包不可用，或你没有访问权限。';

  @override
  String get stickerImportCopyNotice => '添加此贴纸包的私人副本。图片和元数据不受端到端加密保护。';

  @override
  String get stickerImportFailed => '无法添加此贴纸包，请重试。';

  @override
  String get stickerImportAccountChanged => '账号已变更或登录已失效，请重新打开贴纸导入。';

  @override
  String get stickerPackSourceRoom => '来源会话';

  @override
  String get stickerPackImages => '图片';

  @override
  String get stickerPublishNotice =>
      '将此贴纸包发布到所选群聊。图片和元数据不受端到端加密保护。可读取群状态的人可能访问这些内容。';

  @override
  String get stickerPublishFailed => '未能确认发布结果。请先检查群聊，再决定是否重试。';

  @override
  String get stickerPublishReceiptMissing => '已发布，但链接未能保存。离开此页面前，请先分享或复制链接。';

  @override
  String get stickerSubscribe => '订阅更新';

  @override
  String get stickerSubscribeNotice =>
      '持续接收贴纸包管理员后续的修改。图片和元数据不受端到端加密保护。你可以稍后取消订阅；此操作不会加入来源群聊。';

  @override
  String get stickerSubscriptions => '贴纸订阅';

  @override
  String get stickerUnsubscribe => '取消订阅';

  @override
  String get stickerSubscriptionsEmpty => '暂无贴纸订阅';

  @override
  String get chatAttachmentEvent => '活动';

  @override
  String get chatRecentMedia => '最近的照片和视频';

  @override
  String get chatRecentMediaLoadFailed => '无法加载最近的照片和视频';

  @override
  String get chatRecentMediaPermission => '需要照片访问权限才能显示最近的照片和视频';

  @override
  String get chatRecentMediaEmpty => '暂无最近的照片或视频';

  @override
  String get chatRecentPhoto => '最近的照片';

  @override
  String get chatRecentVideo => '最近的视频';

  @override
  String get chatAttachmentTip => '打赏';

  @override
  String get chatAttachmentWhiteboard => '白板';

  @override
  String get chatAttachmentVideoNote => '视频留言';

  @override
  String get chatAttachmentCode => '代码';

  @override
  String get chatAttachmentShop => '商店';

  @override
  String chatSelectionLimit(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '最多选择 $countString 项';
  }

  @override
  String scheduledSendTonightAt(String time) {
    return '今晚 ($time)';
  }

  @override
  String scheduledSendTomorrowMorningAt(String time) {
    return '明早 ($time)';
  }

  @override
  String get a11yScrollToBottom => '滚动到底部';

  @override
  String get ui3EnterMessageBeforeScheduling => '请先输入消息再定时发送';

  @override
  String get ui3SendCode => '发送代码';

  @override
  String get ui3CodeLanguage => '语言';

  @override
  String get ui3PasteCodeHere => '在此粘贴代码';

  @override
  String ui3ReminderSetAt(String time) {
    return '已设置提醒 · $time';
  }

  @override
  String get ui3RedPacketCreateFailed => '红包创建失败';

  @override
  String get ui3SendTip => '打赏';

  @override
  String get ui3TokenLabel => '代币';

  @override
  String get ui3NoteOptional => '备注（可选）';

  @override
  String ui3TipFailed(String error) {
    return '打赏失败：$error';
  }

  @override
  String get ui3GiftNftTitle => '赠送 NFT';

  @override
  String get ui3TokenId => '代币 ID';

  @override
  String ui3NftGiftFailed(String error) {
    return 'NFT 赠送失败：$error';
  }

  @override
  String get ui3AiAgentSubtitle => '描述任务，打开合适的小程序';

  @override
  String get ui3GiftNft => '赠送 NFT';

  @override
  String get ui3GiftNftSubtitle => '向此联系人发送 NFT';

  @override
  String get ui3MiniAppUnavailable => '小程序不可用';

  @override
  String ui3MediaItemsNotSent(int count) {
    return '$count 个所选媒体未能发送';
  }

  @override
  String get ui3PhotosSubtitle => '以适合聊天的格式发送照片和视频';

  @override
  String get ui3OriginalImages => '原图';

  @override
  String get ui3OriginalImagesSubtitle => '以文件形式发送未压缩的照片';

  @override
  String ui3ScheduledFileFor(String filename, String time) {
    return '已定时发送 $filename：$time';
  }

  @override
  String ui3SendingOriginalImage(String filename) {
    return '正在发送原图：$filename';
  }

  @override
  String ui3ScheduledOriginalImage(String filename) {
    return '已定时发送原图：$filename';
  }

  @override
  String get ui3PaymentAlreadySent => '已付款';

  @override
  String get ui3PaymentProcessing => '付款处理中';

  @override
  String ui3ChainStatus(String status) {
    return '链上状态：$status';
  }

  @override
  String get ui3NotChecked => '未检查';

  @override
  String ui3ConfirmationsCount(int confirmations, int required) {
    return '已确认：$confirmations / $required 个区块';
  }

  @override
  String get ui3CopyTxHash => '复制交易哈希';

  @override
  String get ui3VerifyAgain => '重新验证';

  @override
  String get ui3VerifyOnChain => '链上验证';

  @override
  String get ui3TransferMissingChainDetails => '此转账未包含确切的链和资产信息。';

  @override
  String get ui3ReceiptPending => '链上待确认';

  @override
  String get ui3ReceiptConfirmed => '已确认';

  @override
  String get ui3ReceiptFailed => '链上失败';

  @override
  String get ui3ReceiptMismatch => '交易详情不匹配';

  @override
  String get ui3ReceiptUnsupported => '不支持链上验证';

  @override
  String get ui3ReceiptUnavailable => '验证不可用';

  @override
  String get ui3OpenOrSave => '打开 / 保存';

  @override
  String get ui3UnableToOpenFile => '无法打开此文件。';

  @override
  String ui3AiRewriteFailed(String error) {
    return 'AI 改写失败：$error';
  }

  @override
  String get ui3AiShareMessagesTitle => '与 AI 共享消息？';

  @override
  String get ui3AiShareMessagesBody =>
      '选择 AI 可用于本次回复的消息。此次单次授权将在两分钟后失效。关闭快捷回复会取消待处理的结果。该授权不允许付款或导出。';

  @override
  String get ui3OtherParticipant => '对方';

  @override
  String get ui3ShareSelected => '共享所选';

  @override
  String get ui3BotCommandError => '命令错误';

  @override
  String get ui3BotUnknownCommand => '未知命令';

  @override
  String get ui3BotTypeHelp => '输入 /help 查看可用命令。';

  @override
  String get ui3FilesMediaLinks => '文件、媒体和链接';

  @override
  String get ui3ChatStorage => '聊天存储';

  @override
  String get ui3EncryptionKeysDevices => '加密密钥和设备';

  @override
  String get ui3EncryptionServiceUnavailable => '加密服务暂不可用';

  @override
  String get ui3ExportLoadingHistory => '正在加载更多聊天记录用于导出…';

  @override
  String get ui3ExportTxtDesc => '纯文本记录，可用于笔记、备份或合规审查';

  @override
  String get ui3ExportCustomRange => '自定义范围';

  @override
  String get ui3ExportStart => '开始';

  @override
  String get ui3ExportEnd => '结束';

  @override
  String get ui3ExportSelectDate => '选择日期';

  @override
  String get ui3FolderFilterUnreadOnly => '仅未读';

  @override
  String get ui3FolderFilterMutedOnly => '仅免打扰';

  @override
  String get ui3FolderFilterNoDms => '不含私聊';

  @override
  String get ui3FolderFilterNoGroups => '不含群聊';

  @override
  String get ui3FolderFilterNoChannels => '不含频道';

  @override
  String get ui3FolderFilterAllChats => '全部聊天';

  @override
  String get ui3Create => '创建';

  @override
  String ui3DeleteFolderConfirm(String name) {
    return '删除文件夹“$name”？';
  }

  @override
  String get a11yDecreaseTextSize => '减小字号';

  @override
  String get a11yIncreaseTextSize => '增大字号';

  @override
  String ui3MinutesRead(int minutes) {
    return '阅读约 $minutes 分钟';
  }

  @override
  String get ui3TipOnChain => '已上链 ✓';

  @override
  String get ui3ViewSource => '查看源码';

  @override
  String get a11yPreviousPage => '上一页';

  @override
  String get a11yNextPage => '下一页';

  @override
  String get ui3OpenExternalLinkTitle => '打开外部链接？';

  @override
  String get ui3Open => '打开';

  @override
  String get ui3UnableToOpenLink => '无法打开此链接。';

  @override
  String get ui3ImageUnavailable => '图片不可用';

  @override
  String ui3LoadImageFrom(Object host) {
    return '从 $host 加载图片';
  }

  @override
  String ui3RetryImageFrom(Object host) {
    return '重新从 $host 加载图片';
  }

  @override
  String get ui3TranslatedByN42 => '由 N42 翻译';

  @override
  String ui3TranslatedFromByN42(Object language) {
    return '由 N42 从$language翻译';
  }

  @override
  String get ui3ClearWhiteboardTitle => '清空白板？';

  @override
  String get ui3ClearWhiteboardMessage => '所有人的笔迹都将被清除，且无法撤销。';

  @override
  String get ui3WhiteboardLive => '白板 · 实时';

  @override
  String get a11yPenColor => '画笔颜色';

  @override
  String get ui3AiDescribeOcr => 'AI 识图 / 文字识别';

  @override
  String get ui3DocumentPreviewFailed => '无法安全预览此文档。请检查网络连接和文件大小（最大 2MB）。';

  @override
  String get ui3AiConsentMessage => '选择 AI 可用于本次摘要的消息。此单次授权两分钟后失效，不允许付款或导出。';

  @override
  String get ui3AiSuggestedReplies => '建议回复';

  @override
  String get ui3AiGeneratingSuggestions => '正在生成建议…';

  @override
  String get ui3StickersEmpty => '还没有贴纸';

  @override
  String get ui3StickersGet => '获取贴纸';

  @override
  String get a11yFormatBold => '粗体';

  @override
  String get a11yFormatItalic => '斜体';

  @override
  String get a11yFormatStrikethrough => '删除线';

  @override
  String get a11yFormatInlineCode => '行内代码';

  @override
  String get a11yFormatCodeBlock => '代码块';

  @override
  String get a11yFormatChecklistItem => '待办事项';

  @override
  String get a11yFormatBulletList => '项目符号列表';

  @override
  String get a11yFormatNumberedList => '编号列表';

  @override
  String get a11yFormatLink => '链接';

  @override
  String get a11yFormatTable => '表格';

  @override
  String get a11yFormatMeetingTemplate => '会议模板';

  @override
  String get a11yEmojiSmileys => '表情与人物';

  @override
  String get a11yEmojiHearts => '爱心';

  @override
  String get a11yEmojiAnimals => '动物与自然';

  @override
  String get a11yEmojiFood => '食物与饮料';

  @override
  String get a11yEmojiTravel => '旅行与地点';

  @override
  String get a11yEmojiActivities => '活动';

  @override
  String get a11yEmojiObjects => '物品';

  @override
  String get a11yEmojiSymbols => '符号';

  @override
  String get ui3FrequentlyUsed => '常用';

  @override
  String get ui3NoEditHistory => '暂无编辑记录';

  @override
  String get ui3EventNew => '新建日程';

  @override
  String get ui3EventTitleLabel => '标题';

  @override
  String get ui3EventLocationOptional => '地点（可选）';

  @override
  String get ui3EventDescriptionOptional => '描述（可选）';

  @override
  String get ui3EventSend => '发送日程';

  @override
  String get ui3EventTitleRequired => '请输入标题';

  @override
  String get ui3EventEndAfterStart => '结束时间必须晚于开始时间';

  @override
  String get ui3MiniAppAgentIntro => '描述你想做的事，我会为你打开合适的小程序。';

  @override
  String get ui3MiniAppAgentExample => '例如：把 ETH 兑换成 USDC';

  @override
  String get ui3MiniAppAgentNoMatch => '未找到匹配的小程序，请换个说法试试。';

  @override
  String ui3MiniAppOpen(Object appName) {
    return '打开$appName';
  }

  @override
  String get ui3MusicLinkPlatforms => '支持网易云、QQ音乐、酷狗、酷我等平台的歌曲链接';

  @override
  String get ui3PollMarkCorrectAnswer => '请为非空选项标记正确答案';

  @override
  String get ui3PollQuizMode => '测验模式';

  @override
  String get ui3PollAnswerExplanationHint => '答案解析（可选）';

  @override
  String get a11yCorrectAnswer => '正确答案';

  @override
  String get ui3AiSuggestions => 'AI 建议';

  @override
  String get a11yPaste => '粘贴';

  @override
  String get a11yRefresh => '刷新';

  @override
  String get ui3RecoveryKeyStoreWarning =>
      '请妥善保管此密钥。如果您无法访问所有设备，这是恢复加密消息的唯一方式。';

  @override
  String ui3SavedToPath(Object path) {
    return '已保存：$path';
  }

  @override
  String get ui3UnknownAccount => '未知账号';

  @override
  String get ui3UnknownHomeserver => '未知服务器';

  @override
  String get ui3ImportRecoveryKey => '导入恢复密钥';

  @override
  String get ui3ImportRecoveryKeyDesc => '输入或粘贴恢复密钥，以恢复加密消息历史的房间密钥。';

  @override
  String ui3RecoveryKeyAccountInfo(Object account, Object homeserver) {
    return '账号：$account\\n服务器：$homeserver';
  }

  @override
  String get ui3Import => '导入';

  @override
  String get ui3InvalidRecoveryKeyFormat => '恢复密钥格式无效';

  @override
  String ui3RecoveryKeyPartialRestore(
    Object restored,
    Object total,
    Object failed,
  ) {
    return '已恢复 $restored/$total 个密钥，$failed 个失败。请检查账号、网络和备份后重试。部分历史消息可能仍无法读取。';
  }

  @override
  String ui3RecoveryKeyRestoreSuccess(Object restored, Object total) {
    return '已成功恢复 $restored/$total 个密钥';
  }

  @override
  String ui3ImportFailed(Object error) {
    return '导入失败：$error';
  }

  @override
  String ui3PasskeyRegistrationFailed(Object error) {
    return '通行密钥注册失败：$error';
  }

  @override
  String get ui3PasskeyDefaultName => '我的通行密钥';

  @override
  String get ui3PasskeyNameHint => '例如：iPhone、MacBook';

  @override
  String get ui3PasskeyDeleteFailed => '删除通行密钥失败';

  @override
  String get ui3TwoFactorAuth => '两步验证';

  @override
  String get ui3TwoFactorOnSubtitle => '已开启 — 需要验证器 App 的验证码';

  @override
  String get ui3TwoFactorOffSubtitle => '已关闭 — 使用验证器 App（TOTP）保护';

  @override
  String get ui3ShowRecoveryKey => '显示恢复密钥';

  @override
  String get ui3ShowRecoveryKeyDesc => '显示恢复密钥以便备份';

  @override
  String get ui3ImportRecoveryKeyHint => '使用恢复密钥恢复消息';

  @override
  String get ui3RecoveryKeyCreateFailed => '创建恢复密钥失败';

  @override
  String get ui3TotpIncorrectCode => '验证码错误，请重试';

  @override
  String get ui3TwoFactorEnabled => '两步验证已开启';

  @override
  String get ui3TwoFactorDisabled => '两步验证已关闭';

  @override
  String get ui3TwoFactorTurnOffTitle => '关闭两步验证？';

  @override
  String get ui3TwoFactorTurnOffMessage => '将不再需要验证器 App。之后可以使用新密钥重新设置。';

  @override
  String get ui3TurnOff => '关闭';

  @override
  String get ui3TwoFactorTotpTitle => '两步验证（TOTP）';

  @override
  String get ui3TwoFactorIsOn => '两步验证已开启';

  @override
  String get ui3TwoFactorCodeRequired => '需要验证器 App 生成的验证码。';

  @override
  String get ui3TotpStepScan =>
      '1. 使用验证器 App（Google Authenticator、Authy、1Password 等）扫描此二维码，或手动输入密钥。';

  @override
  String get ui3TotpKeyCopied => '密钥已复制';

  @override
  String get ui3TotpStepConfirm => '2. 输入 6 位验证码以确认。';

  @override
  String get ui3Enable => '开启';

  @override
  String get ui3BackupSettingsDesc => '备份本地聊天设置。重新登录后将从服务器恢复消息。';

  @override
  String get ui3BackupKeysSeparate => '加密密钥单独管理';

  @override
  String get ui3BackupKeysSeparateHint => '请在“安全 > 恢复密钥”中备份加密消息的访问权限。';

  @override
  String ui3BackupRoomsSize(Object rooms, Object size) {
    return '$rooms 个房间  $size';
  }

  @override
  String get ui3BackupRestoreFromFileDesc =>
      '从其他设备或以前的备份导入 .n42backup 文件。加密密钥需使用恢复密钥单独恢复。';

  @override
  String get ui3UsernameSessionRequired => '设置用户名需要有效的登录会话';

  @override
  String get ui3SecuritySessionRequired => '安全设置需要有效的登录会话';

  @override
  String get ui3ConnectedAccountsSessionRequired => '关联账号需要有效的登录会话';

  @override
  String get ui3SystemAccounts => '系统与账号';

  @override
  String get ui3AccountIdentity => '账号与身份';

  @override
  String get ui3Accounts => '账号';

  @override
  String get ui3DevicesSessions => '设备与会话';

  @override
  String get ui3Integrations => '集成';

  @override
  String get ui3ConnectedAccounts => '关联账号';

  @override
  String get ui3ConnectedAccountsDesc => 'Telegram、WhatsApp、Discord 及 API 桥接集成';

  @override
  String get ui3SystemOverview => '系统概览';

  @override
  String ui3AccountCount(num count) {
    return '$count 个账号';
  }

  @override
  String ui3DeviceCount(num count) {
    return '$count 台设备';
  }

  @override
  String get ui3PrivacySecurityOverview => '端到端加密、截屏保护和代理控制';

  @override
  String get ui3ConversationPrivacy => '会话隐私';

  @override
  String get ui3NetworkPrivacy => '网络隐私';

  @override
  String get ui3IdentityPrivacy => '身份隐私';

  @override
  String get ui3EncryptionKeyBackup => '加密与密钥备份';

  @override
  String get ui3DevicesVerification => '设备与验证';

  @override
  String get ui3ChipE2eeDefault => '默认端到端加密';

  @override
  String get ui3ChipManualE2ee => '手动端到端加密';

  @override
  String get ui3ChipSelfDestruct => '阅后即焚';

  @override
  String get ui3ChipScreenshotGuard => '截屏保护';

  @override
  String get ui3ChipIpProxy => 'IP / 代理';

  @override
  String get ui3ChipLinkPreviewsOff => '链接预览已关闭';

  @override
  String get ui3ChipPublicHandle => '公开用户名';

  @override
  String get a11yShowPassword => '显示密码';

  @override
  String get a11yHidePassword => '隐藏密码';

  @override
  String get a11yCheckServer => '检查服务器';

  @override
  String get ui3AuthAnonymousRegistration => '匿名注册';

  @override
  String get ui3AuthAnonymousRegistrationDesc => '无需绑定手机号或邮箱即可创建账号，系统将自动生成用户名。';

  @override
  String get ui3AuthAnonymousModeOn => '已开启匿名模式';

  @override
  String get ui3AuthAnonymousModeOnDesc =>
      '应用将为你创建一个随机的 Matrix 用户名。之后你仍可使用生成的账号和密码登录。';

  @override
  String get ui3AuthChooseLoginMethod => '选择登录方式';

  @override
  String get ui3AuthSsoOpenFailed => '无法打开 SSO 登录页面';

  @override
  String get ui3AuthWalletUnavailable => '钱包不可用';

  @override
  String get ui3ProfileBuySellCrypto => '买卖加密货币';

  @override
  String get ui3ProfileOnDeviceAi => '端侧 AI';

  @override
  String get ui3ProfileSetAUsername => '设置用户名';

  @override
  String get ui3ProfileAvatarStudio => '头像工作室';

  @override
  String get ui3ProfileAvatarStudioSubtitle => 'NFT 头像 / 装饰';

  @override
  String get ui3ProfileCustomize => '自定义';

  @override
  String get ui3ProfileQrSubtitle => '扫码查看此资料或发起聊天';

  @override
  String get ui3PrivacyHardening => '隐私加固';

  @override
  String get ui3HidePhoneNumber => '隐藏手机号';

  @override
  String get ui3HidePhoneNumberDesc => '在本设备的个人资料相关页面中遮盖已绑定的手机号';

  @override
  String get ui3EncryptNewChatsByDefault => '默认加密新聊天';

  @override
  String get ui3EncryptNewChatsByDefaultDesc => '新建单聊和私密群聊时默认开启端到端加密';

  @override
  String get ui3PrivateChatMode => '私密聊天模式';

  @override
  String get ui3PrivateChatModeDesc => '查看私密或加密聊天时临时启用防截屏';

  @override
  String get ui3DefaultSelfDestructTimer => '默认阅后即焚时长';

  @override
  String get ui3DefaultSelfDestructTimerDesc => '为新发送的消息应用默认阅后即焚时长';

  @override
  String get ui3LinkPreviews => '链接预览';

  @override
  String get ui3LinkPreviewsDesc => '消息包含网址时获取标题、描述和缩略图';

  @override
  String get ui3IpAddressProtection => 'IP 地址保护';

  @override
  String get ui3IpAddressProtectionDesc =>
      '在可用时通过你配置的 HTTP 隐私代理转发 Matrix 和链接预览请求';

  @override
  String get ui3UseTorProxy => '使用 Tor / Privoxy HTTP 代理';

  @override
  String get ui3UseTorProxyDesc =>
      '使用本地 HTTP 代理端点，例如 127.0.0.1:8118 上的 Privoxy。此处不支持原生 SOCKS5 Tor 路由。';

  @override
  String get ui3CustomProxy => '自定义代理';

  @override
  String get ui3CustomProxyDesc => '为 Matrix 流量和链接预览使用自定义 HTTP 或 HTTPS 代理';

  @override
  String get ui3ProxyEndpoint => '代理地址';

  @override
  String get ui3ProxyEndpointDesc => 'HTTP/HTTPS 代理地址（不支持 SOCKS）';

  @override
  String get ui3InvalidEndpoint => '地址无效';

  @override
  String get ui3CustomProxyStaysOff => '设置有效地址前，自定义代理保持关闭';

  @override
  String get ui3NotificationFilterNote => '优先规则始终通知（忽略静音、仅提及和免打扰）。屏蔽关键词会抑制通知。';

  @override
  String get ui3PriorityKeywords => '优先关键词';

  @override
  String get ui3PriorityKeywordHint => '例如：紧急';

  @override
  String get ui3MutedKeywords => '屏蔽关键词';

  @override
  String get ui3MutedKeywordHint => '例如：广告';

  @override
  String get ui3PrioritySenders => '优先发送者';

  @override
  String get ui3CaseSensitive => '区分大小写';

  @override
  String get ui3None => '无';

  @override
  String get ui3SmartReplyTranslation => '智能回复翻译';

  @override
  String get ui3SmartReplyTranslationDesc => '发送前自动将你的消息翻译为对方的语言。';

  @override
  String get ui3FromPhotos => '来自相册';

  @override
  String get ui3ChangePhoto => '更换照片';

  @override
  String get ui3RoamingUsesMobileData => '漫游沿用移动数据规则';

  @override
  String get ui3RoamingUsesMobileDataDesc => '暂不支持单独检测漫游，因此漫游时沿用移动数据的自动下载设置。';

  @override
  String ui3DeleteQuickReplyConfirm(String content) {
    return '删除“$content”？';
  }

  @override
  String get ui3ResetToDefaults => '恢复默认';

  @override
  String get ui3ResetQuickRepliesMessage => '这将删除所有自定义快捷回复并恢复默认，是否继续？';

  @override
  String get ui3LocalLlmUnavailable => '此设备不支持';

  @override
  String get ui3LocalLlmNotDownloaded => '模型未下载';

  @override
  String get ui3LocalLlmReady => '已就绪（端侧）';

  @override
  String get ui3LocalLlmDescription =>
      '启用并就绪后，AI 功能（摘要、改写、翻译、回复）完全在设备上运行，数据不会离开你的手机；否则使用云端服务。';

  @override
  String get ui3UseOnDeviceAi => '使用端侧 AI';

  @override
  String get ui3UseOnDeviceAiDesc => '就绪时优先本地推理';

  @override
  String get ui3DownloadModel => '下载模型';

  @override
  String get ui3LocalLlmRuntimeRequired =>
      '端侧推理需要原生运行时（Android MediaPipe / iOS Core ML），平台处理程序可用后将自动启用。';

  @override
  String get ui3PhotoAvatar => '照片头像';

  @override
  String get ui3AvatarStyles => '头像样式';

  @override
  String get ui3AvatarStylesDesc => '个人资料与头像入口共用同一套装饰样式。';

  @override
  String get ui3ReplaceNftAvatar => '更换 NFT 头像';

  @override
  String get ui3NftAvatarDesc => '使用链上藏品作为头像。';

  @override
  String get ui3UsePhotoAvatar => '使用照片头像';

  @override
  String get ui3UsePhotoAvatarDesc => '保留已上传的头像并解除 NFT 绑定。';

  @override
  String ui3AvatarStyleSet(Object name) {
    return '头像样式已设为：$name';
  }

  @override
  String get ui3NftAvatarUpdated => 'NFT 头像已更新';

  @override
  String get ui3SwitchedToPhotoAvatar => '已切换回照片头像';

  @override
  String get ui3SignInToViewRedPacketHistory => '登录后查看红包记录';

  @override
  String get ui3RedPacketActive => '进行中';

  @override
  String get ui3RedPacketCompleted => '已领完';

  @override
  String get ui3CardsAndPasses => '卡券与通行证';

  @override
  String get ui3CardsAndPassesDesc => '钱包卡片、优惠券和通行证由主应用管理。';

  @override
  String get ui3CardPackRequiresMainApp => '卡包需要在主应用中使用';

  @override
  String get ui3OpenCardPack => '打开卡包';

  @override
  String get ui3UnableToOpenChat => '无法与该联系人开启聊天';

  @override
  String get ui3WalletManagedInMainApp => '钱包由主应用管理';

  @override
  String get ui3SaveRemarkFailed => '备注保存失败';

  @override
  String get ui3CopyLink => '复制链接';

  @override
  String get ui3Connect => '连接';

  @override
  String get ui3CommonTokens => '共同代币';

  @override
  String get ui3SharedNfts => '共同 NFT';

  @override
  String get ui3TransactionHistory => '交易记录';

  @override
  String get ui3CommonDaos => '共同 DAO';

  @override
  String get ui3SameChains => '相同链';

  @override
  String get ui3ChatInitFailed => '聊天初始化失败';

  @override
  String get ui3CheckNetworkRetry => '请检查网络后重试';

  @override
  String get ui3FromContacts => '从通讯录添加';

  @override
  String get ui3FindFriendsFromContacts => '从手机通讯录查找好友';

  @override
  String get ui3EnsOrDomain => 'ENS / 域名';

  @override
  String get ui3LoadingContacts => '正在加载通讯录...';

  @override
  String get ui3ContactsPermissionRequired => '需要通讯录权限';

  @override
  String get ui3ContactsPermissionMessage => '如需从通讯录查找好友，请允许访问通讯录。';

  @override
  String get ui3AllowAccess => '允许访问';

  @override
  String get ui3NoContactMatches => '未找到匹配';

  @override
  String get ui3NoContactMatchesMessage => '你的通讯录联系人还没有使用此应用，邀请他们加入吧！';

  @override
  String ui3ScannedContacts(Object count) {
    return '已扫描 $count 位联系人';
  }

  @override
  String ui3FoundContactMatches(Object count) {
    return '在通讯录中找到 $count 个匹配';
  }

  @override
  String ui3InContactsAs(Object name) {
    return '通讯录中：$name';
  }

  @override
  String get ui3DeletePhotoConfirm => '删除这张照片？';

  @override
  String get ui3InviteLink => '邀请链接';

  @override
  String get ui3ShareJoinLink => '分享此群的加入链接';

  @override
  String get ui3ShareRoomReference => '向受邀成员分享群聊引用';

  @override
  String get ui3ScanToJoinGroup => '扫码直接加入此群';

  @override
  String get ui3ScanToShareRoomReference => '扫码向受邀成员分享群聊引用';

  @override
  String get ui3InviteLinkLoadFailed => '邀请链接加载失败';

  @override
  String get ui3InviteLinkCopied => '邀请链接已复制';

  @override
  String get ui3ChannelCategoryOptional => '分类（可选）';

  @override
  String get ui3ChannelCategoryHint => '公告 / 产品 / 支持';

  @override
  String get ui3DescriptionOptional => '描述（可选）';

  @override
  String get ui3WebhookEnable => '启用 Webhook 自动化';

  @override
  String get ui3WebhookEnableDesc => '将成员加入和欢迎事件推送到你的集成端点。';

  @override
  String get ui3WebhookUrl => 'Webhook 地址';

  @override
  String get ui3WebhookSecretOptional => '签名密钥（可选）';

  @override
  String get ui3WebhookSecretHint => '用于 X-N42-Signature';

  @override
  String get ui3WebhookNotifyMemberJoined => '成员加入时通知';

  @override
  String get ui3WebhookNotifyWelcomeSent => '发送欢迎语时通知';

  @override
  String get ui3WebhookTestSend => '发送测试 Webhook';

  @override
  String get ui3WebhookTestSending => '正在发送测试 Webhook...';

  @override
  String get ui3WebhookTestSent => '测试 Webhook 发送成功';

  @override
  String get ui3WebhookTestFailed => '测试 Webhook 发送失败';

  @override
  String get ui3WebhookUrlInvalid => 'Webhook 地址必须是公开的 HTTPS 地址';

  @override
  String get ui3WebhookSelectEvent => '请至少选择一个 Webhook 事件';

  @override
  String get ui3SensitiveDataDetection => '敏感信息检测';

  @override
  String get ui3Email => '邮箱';

  @override
  String get ui3CreditCard => '银行卡';

  @override
  String get ui3DetectEmailDesc => '检测文本消息中的邮箱地址';

  @override
  String get ui3DetectPhoneDesc => '检测手机号和国际号码';

  @override
  String get ui3DetectCardDesc => '检测疑似银行卡号';

  @override
  String get ui3DetectWalletDesc => '检测以太坊格式的钱包地址';

  @override
  String get ui3GeneralTopic => '综合';

  @override
  String get a11yPreviousResult => '上一个结果';

  @override
  String get a11yNextResult => '下一个结果';

  @override
  String get ui3TryDifferentKeywords => '试试其他关键词';

  @override
  String ui3FiltersActive(Object count) {
    return '已启用筛选：$count';
  }

  @override
  String ui3MessageFiltersActive(Object count) {
    return '已启用消息筛选：$count';
  }

  @override
  String get ui3LoadMore => '加载更多';

  @override
  String get ui3MessageFilters => '消息筛选';

  @override
  String get ui3SenderUserId => '发送者用户 ID';

  @override
  String get ui3FilterType => '类型';

  @override
  String get ui3FilterAny => '全部';

  @override
  String get ui3FilterImage => '图片';

  @override
  String get ui3FilterTime => '时间';

  @override
  String get ui3AnyTime => '不限时间';

  @override
  String get ui3OnlyMyMessages => '仅我的消息';

  @override
  String get ui3MediaOnly => '仅媒体';

  @override
  String get ui3Apply => '应用';

  @override
  String get ui3QrStyleClassic => '经典';

  @override
  String get ui3QrStyleOcean => '海洋';

  @override
  String get ui3QrStyleBerry => '莓果';

  @override
  String get a11yFlashlightOn => '打开手电筒';

  @override
  String get a11yFlashlightOff => '关闭手电筒';

  @override
  String get ui3SocialGraph => '社交图谱';

  @override
  String get ui3RecommendedConnections => '推荐连接';

  @override
  String get ui3Portfolio => '资产组合';

  @override
  String get ui3Chains => '链';

  @override
  String get ui3Tokens => '代币';

  @override
  String get ui3NoConnectionsFound => '暂无连接';

  @override
  String get ui3ConnectionsHint => '随着你的链上活动增加，连接会逐渐出现';

  @override
  String get ui3SocialGraphLoadFailed => '社交图谱加载失败';

  @override
  String get ui3Similarity => '相似度';

  @override
  String get ui3Breakdown => '明细';

  @override
  String get ui3TokenHoldings => '代币持仓';

  @override
  String get ui3NftCollections => 'NFT 合集';

  @override
  String get ui3ChainUsage => '链使用';

  @override
  String get ui3Transactions => '交易';

  @override
  String get ui3DaoMembership => 'DAO 成员资格';

  @override
  String get ui3NotWeighted => '不计权重';

  @override
  String ui3PercentWithWeight(Object percent, Object weight) {
    return '$percent%（权重：$weight）';
  }

  @override
  String get ui3CommonOnChainActivity => '共同链上活动';

  @override
  String get ui3SharedTokens => '共同代币';

  @override
  String get ui3SharedNftCollections => '共同 NFT 合集';

  @override
  String get ui3SharedChains => '共同链';

  @override
  String get ui3NoSharedTokens => '未发现共同代币';

  @override
  String get ui3NoSharedNftCollections => '未发现共同 NFT 合集';

  @override
  String get ui3NoSharedChains => '未发现共同链';

  @override
  String get ui3SimilarityFailed => '相似度计算失败';

  @override
  String ui3ItemsAndMore(Object items, Object count) {
    return '$items 等另外 $count 项';
  }

  @override
  String get a11yGovernance => '治理';

  @override
  String get ui3CommunityLink => '社区链接';

  @override
  String get ui3CommunityQrCode => '社区二维码';

  @override
  String get ui3CommunityQrSubtitle => '扫码加入此社区并浏览其频道';

  @override
  String get ui3CommunityLinkLoadFailed => '社区链接加载失败';

  @override
  String get ui3CommunityLinkCopied => '社区链接已复制';

  @override
  String ui3KickMemberConfirm(Object name) {
    return '$name 将被移出此社区。';
  }

  @override
  String ui3BanMemberConfirm(Object name) {
    return '$name 将被移出且无法重新加入。';
  }

  @override
  String get ui3SignInToDiscoverChannels => '登录后即可发现公开频道';

  @override
  String ui3UnableToJoinChannel(Object name, Object error) {
    return '无法加入 $name：$error';
  }

  @override
  String get ui3CategoryTech => '科技';

  @override
  String get ui3CategorySocial => '社交';

  @override
  String get ui3NoPublicChannels => '未找到公开频道';

  @override
  String get ui3StoriesAndFun => '故事与趣味';

  @override
  String get ui3SearchMusicHint => '搜索歌曲、艺人或好友';

  @override
  String get ui3ForYou => '为你推荐';

  @override
  String get ui3Liked => '已喜欢';

  @override
  String get ui3NoLikedMusic => '还没有喜欢的音乐';

  @override
  String get ui3NoMusicStories => '还没有音乐动态';

  @override
  String get ui3LikedMusicHint => '点击歌曲旁的爱心即可收藏到这里。';

  @override
  String get ui3MusicStoriesHint => '动态中分享的音乐会显示在这里。';

  @override
  String ui3SharedBy(Object artist, Object name) {
    return '$artist · 由 $name 分享';
  }

  @override
  String ui3UnableToPlay(Object title, Object error) {
    return '无法播放 $title：$error';
  }

  @override
  String get a11yPreviousTrack => '上一首';

  @override
  String get a11yNextTrack => '下一首';

  @override
  String get a11yPlay => '播放';

  @override
  String get a11yPause => '暂停';

  @override
  String get ui3Refresh => '刷新';

  @override
  String get ui3NearbyIntroTitle => '发现附近的公开动态';

  @override
  String get ui3NearbyIntroBody => '你的位置仅在本设备上使用一次，用于对公开朋友圈排序，不会上传、广播或展示给他人。';

  @override
  String get ui3UseMyLocation => '使用我的位置';

  @override
  String get ui3NearbyUnavailable => '附近功能不可用';

  @override
  String get ui3NoNearbyPosts => '附近暂无动态';

  @override
  String get ui3NoNearbyPostsHint => '带位置的公开朋友圈会显示在这里。';

  @override
  String get ui3NearbyDistanceNote => '大致距离 · 仅显示公开的位置动态';

  @override
  String get ui3PublicLocationPost => '公开位置动态';

  @override
  String get ui3LocationServicesOff => '定位服务已关闭';

  @override
  String get ui3LocationPermissionDenied => '定位权限被拒绝';

  @override
  String get ui3EnableLocationInSettings => '请在系统设置中开启定位权限';

  @override
  String get ui3CreateStory => '发布动态';

  @override
  String get ui3CreateStoryDesc => '发布文字或照片状态。';

  @override
  String get ui3StoryCamera => '动态相机';

  @override
  String get ui3StoryCameraDesc => '直接进入滤镜和照片编辑。';

  @override
  String get ui3MomentsDesc => '打开完整动态和评论。';

  @override
  String get ui3MomentCamera => '朋友圈相机';

  @override
  String get ui3MomentCameraDesc => '发布帖子并立即选择媒体。';

  @override
  String get ui3GamesDesc => '打开内置休闲游戏中心。';

  @override
  String get ui3AvatarStudio => '头像工作室';

  @override
  String get ui3AvatarStudioDesc => '装饰、NFT 头像与身份标识。';

  @override
  String get ui3SocialGraphDesc => '链上关注、粉丝与连接。';

  @override
  String get ui3SocialHubHeroTitle => '动态、朋友圈、游戏和头像';

  @override
  String get ui3SocialHubHeroBody => '统一使用现有社交功能，而不是把入口分散在聊天、个人资料和发现中。';

  @override
  String get ui3SocialGraphNotConfigured => '此版本未配置社交图谱';

  @override
  String get ui3ConnectWalletForSocialGraph => '连接钱包以查看你的社交图谱';

  @override
  String get ui3AvatarStudioSignIn => '头像工作室需要登录';

  @override
  String get a11yRemoveImage => '移除图片';

  @override
  String get a11yBack => '返回';

  @override
  String get ui3MiniAppConfirmTransactionTitle => '确认交易';

  @override
  String get ui3MiniAppConfirmTransactionBody => '小程序正在请求代表你发送一笔交易。';

  @override
  String ui3MiniAppOpenTitle(Object name) {
    return '打开 $name？';
  }

  @override
  String get ui3MiniAppOpenButton => '打开';

  @override
  String get ui3StoryReplySendFailed => '故事回复发送失败';

  @override
  String get ui3RedPacketDemoNotice => '演示红包——仅为聊天内记录，不会转移真实的链上资产。';

  @override
  String get ui3RedPacketCoverClassic => '经典红';

  @override
  String get ui3RedPacketCoverGolden => '金色';

  @override
  String get ui3RedPacketCoverPurple => '紫色';

  @override
  String get ui3RedPacketCoverOceanBlue => '海洋蓝';

  @override
  String get ui3RedPacketCoverNatureGreen => '自然绿';

  @override
  String get ui3RedPacketCoverRosePink => '玫瑰粉';

  @override
  String get ui3RedPacketHistoryEmpty => '暂无红包';

  @override
  String get ui3TransferMerchantQrWithAmount => '商户收款码（含金额）';

  @override
  String get ui3TransferMerchantQrTitle => '商户收款码';

  @override
  String get ui3TransferOpenAmountHint => '留空则不限金额';

  @override
  String get ui3FiatRampTitle => '买入 / 卖出加密货币';

  @override
  String get ui3FiatRampBuy => '买入';

  @override
  String get ui3FiatRampSell => '卖出';

  @override
  String get ui3FiatRampNotConfigured => '未配置法币出入金通道';

  @override
  String get a11yPointsAddRule => '添加奖励规则';

  @override
  String get a11yGovernanceRemoveChoice => '移除选项';

  @override
  String get a11yGovernanceCreateProposal => '创建提案';

  @override
  String get ui3MiniAppUpdateN42 => '更新 N42';

  @override
  String get ui3MiniAppOfficial => '官方';

  @override
  String ui3MiniAppUserCount(Object count) {
    return '$count 位用户';
  }

  @override
  String a11yStoryBackgroundColor(Object index) {
    return '背景颜色 $index';
  }

  @override
  String get a11yStoryAdd => '添加动态';

  @override
  String get ui3StoryPostFailed => '发布动态失败';

  @override
  String get ui3StoryTapToSelectImage => '点击选择图片';

  @override
  String get ui3StoryChangeImage => '更换';

  @override
  String ui3StoryMusicReadFailed(Object error) {
    return '无法读取所选音乐：$error';
  }

  @override
  String get ui3StoryDeleteConfirm => '删除这条动态？';

  @override
  String get ui3StoryDeleteFailed => '删除动态失败';

  @override
  String get ui3MomentCreateTitle => '发布动态';

  @override
  String get ui3MomentContentHint => '这一刻的想法…';

  @override
  String get ui3MomentAddPhotos => '添加照片';

  @override
  String get ui3MomentAddLocation => '添加位置';

  @override
  String ui3MomentSelectedMedia(Object count) {
    return '已选媒体（$count）';
  }

  @override
  String get ui3MomentClearAll => '全部清除';

  @override
  String get ui3MomentClearMediaConfirm => '移除所有已选的照片/视频？';

  @override
  String get ui3MomentVisibilityPublicDesc => '所有朋友可见';

  @override
  String get ui3MomentVisibilityPrivateDesc => '仅自己可见';

  @override
  String get ui3MomentVisibilityPartialDesc => '选择谁可以看';

  @override
  String get ui3MomentVisibilityExcludedDesc => '不给指定朋友看';

  @override
  String get ui3MomentVideos => '视频';

  @override
  String get ui3MomentNoVideos => '暂无视频';

  @override
  String get a11yCallMinimize => '最小化';

  @override
  String get a11yCallGridView => '宫格视图';

  @override
  String get a11yCallFocusView => '聚焦视图';

  @override
  String get ui3CallTools => '通话工具';

  @override
  String get ui3CallMeetingTools => '会议工具';

  @override
  String get ui3CallToolsSubtitle => '无需离开通话即可调整音视频质量。';

  @override
  String get ui3CallAudioEnhancement => '音频增强';

  @override
  String get ui3CallNoiseSuppression => '降噪';

  @override
  String get ui3CallNoiseSuppressionDesc => '减少键盘声和背景噪音。';

  @override
  String get ui3CallEchoCancellation => '回声消除';

  @override
  String get ui3CallEchoCancellationDesc => '防止扬声器声音回传到麦克风。';

  @override
  String get ui3CallAutoGainControl => '自动增益';

  @override
  String get ui3CallAutoGainControlDesc => '让麦克风音量更稳定。';

  @override
  String get ui3CallVoiceIsolation => '增强人声隔离';

  @override
  String get ui3CallVoiceIsolationDesc => '使用更强的降噪配置。';

  @override
  String get ui3CallVideoSection => '视频';

  @override
  String get ui3CallBackgroundBlur => '背景虚化（测试版）';

  @override
  String get ui3CallBlurDescReady => '偏好已生效，实际虚化效果仍取决于视频处理器的上线。';

  @override
  String get ui3CallBlurDescSaved => '虚化偏好已保存，摄像头处理可用时将生效。';

  @override
  String get ui3CallBlurDescCameraOff => '背景处理可用后请打开摄像头。';

  @override
  String get ui3CallRecordingSection => '录制';

  @override
  String get ui3CallRecordingDesc => '需要服务端录制服务后才能保存录音。';

  @override
  String ui3CallSettingsUpdateFailed(Object error) {
    return '更新通话设置失败：$error';
  }

  @override
  String get ui3CallRecordingStarted => '已开始录制';

  @override
  String get ui3VoiceRoomNotFound => '房间不存在';

  @override
  String get ui3VoiceRoomEndConfirm => '确定要结束这个语音房间吗？';

  @override
  String get a11yGameMoveUp => '向上移动';

  @override
  String get a11yGameMoveDown => '向下移动';

  @override
  String get a11yGameMoveLeft => '向左移动';

  @override
  String get a11yGameMoveRight => '向右移动';

  @override
  String get a11yGameRotate => '旋转';

  @override
  String get a11yGameDrop => '落下';

  @override
  String ui3StickerAddedCount(Object count) {
    return '已添加 $count 个贴纸';
  }

  @override
  String ui3StickerAddFailed(Object error) {
    return '添加失败：$error';
  }

  @override
  String get ui3StickerRemoveTitle => '移除贴纸';

  @override
  String get ui3StickerRemoveConfirm => '要从贴纸包中移除此贴纸吗？';

  @override
  String get ui3StickerRemoveFailed => '移除失败';

  @override
  String get ui3StickerRenamePack => '重命名贴纸包';

  @override
  String get ui3StickerPackName => '贴纸包名称';

  @override
  String get ui3StickerRenameFailed => '重命名失败';

  @override
  String get ui3StickerDeletePack => '删除贴纸包';

  @override
  String get ui3StickerThisPack => '此贴纸包';

  @override
  String ui3StickerDeletePackConfirm(Object name) {
    return '要删除“$name”及其所有贴纸吗？此操作无法撤销。';
  }

  @override
  String get ui3StickerDeleteFailed => '删除失败';

  @override
  String get ui3StickerPack => '贴纸包';

  @override
  String get ui3StickerAdding => '正在添加…';

  @override
  String get ui3StickerAddStickers => '添加贴纸';

  @override
  String get ui3StickerPackNotFound => '未找到贴纸包';

  @override
  String get ui3StickerEmptyHint => '点按“添加贴纸”上传图片';

  @override
  String get ui3StickerNewPack => '新建贴纸包';

  @override
  String get ui3StickerCreate => '创建';

  @override
  String get ui3StickerCreateFailed => '创建贴纸包失败';

  @override
  String ui3StickerInstalled(Object name) {
    return '已添加“$name”';
  }

  @override
  String get ui3StickerRemovePackTitle => '移除贴纸包';

  @override
  String ui3StickerRemovePackConfirm(Object name) {
    return '要从你的贴纸中移除“$name”吗？';
  }

  @override
  String ui3StickerRemoved(Object name) {
    return '已移除“$name”';
  }

  @override
  String get ui3StickerAiSticker => 'AI 贴纸';

  @override
  String get ui3StickerStoreTab => '商店';

  @override
  String get ui3StickerMyStickersTab => '我的贴纸';

  @override
  String get ui3StickerNoneFound => '未找到贴纸';

  @override
  String ui3StickerByAuthor(Object author) {
    return '作者：$author';
  }

  @override
  String get ui3StickerManage => '管理';

  @override
  String ui3StickerCount(Object count) {
    return '$count 个贴纸';
  }

  @override
  String get ui3StickerNoneInstalled => '尚未添加贴纸';

  @override
  String get ui3StickerGetFromStore => '去商店获取贴纸';

  @override
  String get ui3StickerBrowseStore => '浏览商店';

  @override
  String get ui3StickerAddedToAi => '已添加到“AI 贴纸”';

  @override
  String get ui3StickerAddOneFailed => '添加贴纸失败';

  @override
  String get ui3StickerPromptLabel => '描述你的贴纸';

  @override
  String get ui3StickerPromptHint => '例如：一只戴墨镜的开心橘猫';

  @override
  String get ui3StickerGenerating => '正在生成…';

  @override
  String get ui3StickerGenerate => '生成';

  @override
  String get ui3StickerAddToStickers => '添加到贴纸';

  @override
  String get ui3StickerGeneratingPreview => '正在生成你的贴纸…';

  @override
  String get ui3StickerGenerateEmpty => '描述一个贴纸，然后点按“生成”';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class SZhTw extends SZh {
  SZhTw() : super('zh_TW');

  @override
  String get commonRetry => '重試';

  @override
  String get commonUnknownUser => '未知使用者';

  @override
  String get transferWalletNotConnected => '錢包未連接';

  @override
  String get chatCallServiceNotInitialized => '通話服務未初始化';

  @override
  String authLoginFailed(Object error) {
    return '登入失敗: $error';
  }

  @override
  String get chatCallBack => '回撥';

  @override
  String get chatMissedVideoCall => '未接視訊通話';

  @override
  String get chatMissedVoiceCall => '未接語音通話';

  @override
  String get chatCallNotAnswered => '對方未接聽';

  @override
  String get chatCallDurationLabel => '通話時長';

  @override
  String get chatVoiceCallCancelled => '語音通話已取消';

  @override
  String get chatVideoCallCancelled => '視訊通話已取消';

  @override
  String get commonImage => '[圖片]';

  @override
  String get chatVideo => '[影片]';

  @override
  String get chatVoice => '[語音]';

  @override
  String get commonFile => '[檔案]';

  @override
  String get chatLocation => '[位置]';

  @override
  String get chatUnknownMessage => '[未知訊息]';

  @override
  String get commonDelete => '刪除';

  @override
  String get chatDeleteThisMessage => '刪除這條訊息？';

  @override
  String get chatMessageDeleted => '訊息已刪除';

  @override
  String get profileNotLoggedIn => '未登入';

  @override
  String get chatMyLocation => '我的位置';

  @override
  String get commonGroupChat => '群聊';

  @override
  String get commonSearch => '搜尋';

  @override
  String get commonCancel => '取消';

  @override
  String get commonLoadFailed => '載入失敗';

  @override
  String get commonMessages => '訊息';

  @override
  String get commonContacts => '聯絡人';

  @override
  String get commonMe => '我';

  @override
  String get commonVoiceLoading => '語音載入中，請稍後再試';

  @override
  String get commonVoiceToTextFailed => '語音轉文字失敗';

  @override
  String get commonConvertToText => '轉文字';

  @override
  String get chatCopy => '複製';

  @override
  String get commonForward => '轉發';

  @override
  String get commonUnfavorite => '取消收藏';

  @override
  String get commonFavorite => '收藏';

  @override
  String get settingsResend => '重新傳送';

  @override
  String get chatRecall => '撤回';

  @override
  String get commonQuote => '引用';

  @override
  String get commonRemind => '提醒';

  @override
  String get chatCopied => '已複製';

  @override
  String get storySendMessageHint => '傳送訊息';

  @override
  String get commonMicrophonePermissionRequired => '請允許使用麥克風權限';

  @override
  String get chatMicrophonePermissionDeniedPermanent =>
      '麥克風權限已被拒絕，請在系統設定中開啟以使用語音訊息功能。';

  @override
  String commonStartRecordingFailed(Object error) {
    return '開始錄音失敗: $error';
  }

  @override
  String get commonRecordingTooShort => '錄音時間太短';

  @override
  String commonStopRecordingFailed(Object error) {
    return '停止錄音失敗: $error';
  }

  @override
  String get chatReleaseToCancel => '鬆開取消';

  @override
  String get chatReleaseToSend => '鬆開傳送，上滑取消';

  @override
  String get commonHoldToTalk => '按住 說話';

  @override
  String get commonSend => '傳送';

  @override
  String get commonAddFriend => '新增好友';

  @override
  String get commonChatServiceNotConnected => '聊天服務未連接';

  @override
  String contactUserNotFoundHint(String query) {
    return '未找到使用者 \"$query\"\n\n提示：\n• 嘗試輸入完整使用者ID，如 @username:server.com\n• 確認使用者名稱拼寫正確';
  }

  @override
  String contactCreateChatFailed(String error) {
    return '建立會話失敗: $error';
  }

  @override
  String contactSearchFailed(String error) {
    return '搜尋失敗: $error';
  }

  @override
  String get contactEnterUserIdOrUsername => '輸入使用者 ID 或使用者名稱搜尋';

  @override
  String get contactSearching => '搜尋中...';

  @override
  String get contactSearchUserToChat => '搜尋使用者開始聊天';

  @override
  String get contactMatrixIdExample =>
      '可以輸入完整的 Matrix ID\n例如: @user:matrix.n42.network';

  @override
  String contactUserNotFound(String username) {
    return '未找到使用者 \"$username\"';
  }

  @override
  String get commonChat => '聊天';

  @override
  String get commonSettings => '設定';

  @override
  String get profileEditProfile => '編輯資料';

  @override
  String get authLogin => '登入';

  @override
  String get commonCreateGroup => '建立群聊';

  @override
  String get chatError => '錯誤';

  @override
  String get commonTransfer => '轉帳';

  @override
  String get commonReceived => '已被接收';

  @override
  String get commonRefunded => '已退還';

  @override
  String get commonExpired => '已過期';

  @override
  String get chatRedPacketGreeting => '恭喜發財，大吉大利';

  @override
  String get commonN42RedPacket => 'N42紅包';

  @override
  String get commonClaimed => '已領取';

  @override
  String get commonAllClaimed => '已被領完';

  @override
  String get chatReadAloud => '朗讀';

  @override
  String get chatReply => '回覆';

  @override
  String get commonEdit => '編輯';

  @override
  String get chatSelectForwardTarget => '選擇轉發對象';

  @override
  String commonSendCount(int count) {
    return '傳送($count)';
  }

  @override
  String contactN42Id(Object id) {
    return 'N42號：$id';
  }

  @override
  String get profileN42IdTitle => 'N42號';

  @override
  String get profileN42Bean => 'N42豆';

  @override
  String get contactFriendInfo => '朋友資料';

  @override
  String get contactFriendInfoDesc => '新增朋友的備註名、電話、標籤、備忘、照片等，並設定朋友權限。';

  @override
  String get commonMoments => '朋友圈';

  @override
  String get commonSendMessage => '發訊息';

  @override
  String get contactAudioVideoCall => '音視訊通話';

  @override
  String get contactVideoChannel => '影片號';

  @override
  String get contactRemark => '備註';

  @override
  String get contactRemarkName => '備註名';

  @override
  String get contactPhone => '電話';

  @override
  String get contactTags => '標籤';

  @override
  String get contactNotes => '備忘';

  @override
  String get contactPhotos => '照片';

  @override
  String get contactPermissions => '權限';

  @override
  String get contactChatMomentsEtc => '聊天、朋友圈、運動等';

  @override
  String get contactMoreInfo => '更多資訊';

  @override
  String get contactCommonGroups => '我和他 (她) 的共同群聊';

  @override
  String get contactSource => '來源';

  @override
  String get settingsNotificationSettings => '訊息通知';

  @override
  String get settingsPrivacy => '隱私';

  @override
  String get settingsAppearance => '外觀';

  @override
  String get settingsAbout => '關於';

  @override
  String get commonLogout => '退出登入';

  @override
  String get commonLogoutConfirm => '確定要退出登入嗎？';

  @override
  String get commonSave => '儲存';

  @override
  String get profileNickname => '暱稱';

  @override
  String get profileEnterNickname => '請輸入暱稱';

  @override
  String get profileSignature => '簽名';

  @override
  String get profileAddSignature => '新增個性簽名';

  @override
  String get commonTakePhoto => '拍照';

  @override
  String get profileChooseFromGallery => '從相簿選擇';

  @override
  String profileSaveFailed(Object error) {
    return '儲存失敗: $error';
  }

  @override
  String get authSecureDecentralizedChat => '安全、去中心化的即時通訊';

  @override
  String get commonEndToEndEncryption => '端到端加密';

  @override
  String get authMessagesOnlyYouCanSee => '訊息僅你和對方可見';

  @override
  String get authDecentralized => '去中心化';

  @override
  String get authBasedOnMatrix => '基於Matrix開放協議';

  @override
  String get authWalletIntegration => '錢包集成';

  @override
  String get authEasyCryptoTransfer => '輕鬆進行加密貨幣轉帳';

  @override
  String get authRegister => '註冊';

  @override
  String get authAgreeTerms => '登入即表示同意';

  @override
  String get authTermsOfService => '《服務協議》';

  @override
  String get authAnd => '和';

  @override
  String get authPrivacyPolicy => '《隱私政策》';

  @override
  String get authServerAddress => '伺服器地址';

  @override
  String get authEnterServerAddress => '請輸入伺服器地址';

  @override
  String authConnectedTo(Object serverName) {
    return '已連接到 $serverName';
  }

  @override
  String get authUsername => '使用者名稱';

  @override
  String get authEnterUsername => '請輸入使用者名稱';

  @override
  String get authUsernameOrEmail => '使用者名稱或電子郵件';

  @override
  String get authEnterUsernameOrEmail => '請輸入使用者名稱或電子郵件';

  @override
  String get authPassword => '密碼';

  @override
  String get authEnterPassword => '請輸入密碼';

  @override
  String get authRegisterAccount => '註冊帳號';

  @override
  String get authForgotPassword => '忘記密碼';

  @override
  String get authOtherLoginMethods => '其他登入方式';

  @override
  String get authCreateAccount => '建立帳號';

  @override
  String get authJoinN42Chat => '加入 N42 Chat 開始聊天';

  @override
  String get authUsernameHint => '3-20字元，字母/數字/_';

  @override
  String get authUsernameMinLength => '使用者名稱至少3個字元';

  @override
  String get authUsernameMaxLength => '使用者名稱最多20個字元';

  @override
  String get authUsernameFormat => '使用者名稱只能包含字母、數字和下劃線';

  @override
  String get authPasswordHint => '至少8位';

  @override
  String get commonPasswordMinLength => '密碼至少8位';

  @override
  String get authConfirmPassword => '確認密碼';

  @override
  String get authFilled => '已填寫';

  @override
  String get authEnterInviteCode => '請輸入邀請碼';

  @override
  String get authAlreadyHaveAccount => '已有帳號？';

  @override
  String get authLoginNow => '立即登入';

  @override
  String get profileAvatar => '頭像';

  @override
  String get profileStatus => '狀態';

  @override
  String get commonLoading => '載入中...';

  @override
  String get conversationNoConversations => '暫無會話';

  @override
  String get conversationTapToChat => '點按右上角開始聊天';

  @override
  String get conversationStartGroup => '發起群聊';

  @override
  String get commonScan => '掃一掃';

  @override
  String get commonPayment => '收付款';

  @override
  String commonFeatureComingSoon(Object feature) {
    return '$feature 功能即將推出';
  }

  @override
  String get conversationMarkAsRead => '標記已讀';

  @override
  String get commonUnmute => '取消靜音';

  @override
  String get commonMute => '訊息免打擾';

  @override
  String get conversationUnpin => '取消置頂';

  @override
  String get conversationPin => '置頂';

  @override
  String get conversationDeleteConversation => '刪除會話';

  @override
  String conversationDeleteConversationConfirm(Object name) {
    return '確定要刪除與 $name 的會話嗎？';
  }

  @override
  String get commonNoContacts => '暫無聯絡人';

  @override
  String get contactAddFriendsToChat => '新增好友開始聊天';

  @override
  String get contactNotFound => '未找到聯絡人';

  @override
  String get contactTryOtherKeywords => '嘗試搜尋其他關鍵詞或全局搜尋';

  @override
  String get contactSearchResults => '搜尋結果';

  @override
  String get contactNewFriends => '新的朋友';

  @override
  String get contactChatOnlyFriends => '僅聊天的朋友';

  @override
  String get contactOfficialAccounts => '公眾號';

  @override
  String get contactServiceAccounts => '服務號';

  @override
  String get contactEnterpriseContacts => '企業聯絡人';

  @override
  String get contactRecommendToFriend => '推薦給朋友';

  @override
  String get commonSetRemark => '設定備註';

  @override
  String get contactSendingCard => '正在傳送名片...';

  @override
  String get commonFileLabel => '檔案';

  @override
  String get commonLocationLabel => '位置';

  @override
  String contactRecommendFailed(Object error) {
    return '推薦失敗: $error';
  }

  @override
  String get profileEnterRemark => '請輸入備註名';

  @override
  String get contactOpeningChat => '正在開啟聊天...';

  @override
  String contactOpenChatFailed(Object error) {
    return '開啟聊天失敗: $error';
  }

  @override
  String get contactAddContact => '新增聯絡人';

  @override
  String get contactEnterUserId => '輸入使用者ID';

  @override
  String get contactNoFriendRequests => '暫無好友請求';

  @override
  String get commonAccept => '接受';

  @override
  String get commonReject => '拒絕';

  @override
  String get commonNoGroups => '暫無群聊';

  @override
  String get contactSelectFriendToRecommend => '選擇要推薦給的朋友';

  @override
  String get commonSearchContacts => '搜尋聯絡人';

  @override
  String get contactNoContactsFound => '沒有找到聯絡人';

  @override
  String get favoriteYesterday => '昨天';

  @override
  String get chatJustNow => '剛剛';

  @override
  String get profileOnline => '上線中';

  @override
  String get profileOffline => '離線';

  @override
  String get searchContactsGroupsMessages => '搜尋聯絡人、群聊和訊息';

  @override
  String get searchError => '搜尋出錯';

  @override
  String get chatSearchHint => '搜尋';

  @override
  String get searchHistory => '搜尋歷史';

  @override
  String get commonClear => '清除';

  @override
  String get commonAll => '全部';

  @override
  String get searchGroups => '群聊';

  @override
  String get searchNoResults => '無結果';

  @override
  String commonGroupMembers(Object count) {
    return '群成員 ($count)';
  }

  @override
  String get groupMembersTitle => '群成員';

  @override
  String get groupViewAll => '查看全部';

  @override
  String get groupOwner => '群主';

  @override
  String get groupAdmin => '管理';

  @override
  String get groupInvite => '邀請';

  @override
  String get commonGroupAnnouncement => '群公告';

  @override
  String get commonNotSet => '未設定';

  @override
  String get groupDescription => '群簡介';

  @override
  String get groupPublicGroup => '公開群聊';

  @override
  String get commonClearChatHistory => '清空聊天記錄';

  @override
  String get commonDissolveGroup => '解散群聊';

  @override
  String get commonLeaveGroup => '退出群聊';

  @override
  String get groupChangeGroupName => '修改群名稱';

  @override
  String get commonEnterGroupName => '請輸入群名稱';

  @override
  String get commonConfirm => '確認';

  @override
  String get groupEnterGroupDescription => '請輸入群簡介';

  @override
  String get groupPublish => '發佈';

  @override
  String get chatClearHistoryConfirm => '確定要清空聊天記錄嗎？此操作不可恢復。';

  @override
  String get chatClearAction => '清空';

  @override
  String get commonChatHistoryCleared => '聊天記錄已清空';

  @override
  String get commonDissolve => '解散';

  @override
  String get groupQrCode => '群QR 碼';

  @override
  String get commonSearchChatHistory => '搜尋聊天記錄';

  @override
  String get groupIdCopied => '群ID已複製';

  @override
  String get transferEnterOrPasteAddress => '輸入或貼上錢包地址';

  @override
  String get transferSelectToken => '選擇代幣';

  @override
  String get commonTransferAmount => '轉帳金額';

  @override
  String get transferAvailable => '可用';

  @override
  String get transferMemoOptional => '備註（可選）';

  @override
  String get transferConfirmTransfer => '確認轉帳';

  @override
  String get transferAddressVerified => '地址已驗證';

  @override
  String transferAvailableBalance(Object balance, Object symbol) {
    return '可用餘額: $balance $symbol';
  }

  @override
  String get commonEnterAmount => '請輸入金額';

  @override
  String get commonRedPacketCountMin => '紅包個數至少為1';

  @override
  String get commonViewRedPacketDetails => '查看紅包詳情';

  @override
  String get commonEnterTransferAmount => '請輸入轉帳金額';

  @override
  String get commonTransferTo => '轉帳給';

  @override
  String commonFromSender(String name) {
    return '來自 $name';
  }

  @override
  String get commonConfirmReceive => '確認收款';

  @override
  String get groupProfile => '群資料';

  @override
  String get groupRemoveMember => '移出群聊';

  @override
  String get commonRemove => '移出';

  @override
  String get profileClearStatus => '清除狀態';

  @override
  String get profileClearStatusConfirm => '確定要清除目前狀態嗎？';

  @override
  String get profileStatusCleared => '狀態已清除';

  @override
  String get profileUserNotExist => '使用者不存在';

  @override
  String get profileUserIdCopied => '使用者ID已複製';

  @override
  String get commonReport => '檢舉';

  @override
  String get profileQrCode => 'QR 碼';

  @override
  String get profileAvatarUpdated => '頭像更新成功';

  @override
  String commonSelectImageFailed(Object error) {
    return '選擇圖片失敗: $error';
  }

  @override
  String get profileChangeName => '修改名字';

  @override
  String get profileMale => '男';

  @override
  String get profileFemale => '女';

  @override
  String chatFeatureInDev(String feature) {
    return '$feature功能開發中...';
  }

  @override
  String profileSaveAddressFailed(Object error) {
    return '儲存地址失敗: $error';
  }

  @override
  String get profileAddNew => '新增';

  @override
  String get profileAddAddress => '新增地址';

  @override
  String get profileAddressAdded => '地址新增成功';

  @override
  String get profileAddressUpdated => '地址更新成功';

  @override
  String get profileDeleteAddress => '刪除地址';

  @override
  String get profileAddressDeleted => '地址已刪除';

  @override
  String profileSaveInvoiceFailed(Object error) {
    return '儲存發票抬頭失敗: $error';
  }

  @override
  String get profileMyInvoices => '我的發票抬頭';

  @override
  String get profileAddInvoice => '新增發票抬頭';

  @override
  String get profileInvoiceAdded => '發票抬頭新增成功';

  @override
  String get profileInvoiceUpdated => '發票抬頭更新成功';

  @override
  String get profileDeleteInvoice => '刪除發票抬頭';

  @override
  String get profileInvoiceDeleted => '發票抬頭已刪除';

  @override
  String get profilePersonal => '個人';

  @override
  String get groupSelectAtLeastOne => '請至少選擇一位成員';

  @override
  String get chatFileNotExist => '檔案不存在';

  @override
  String chatSendFailed(String error) {
    return '傳送失敗: $error';
  }

  @override
  String get chatCannotOpenBrowser => '無法開啟瀏覽器';

  @override
  String chatSelectFileFailed(String error) {
    return '選擇檔案失敗: $error';
  }

  @override
  String settingsSetupFailed(String error) {
    return '設定失敗: $error';
  }

  @override
  String get transferEnterValidAmount => '請輸入有效的轉帳金額';

  @override
  String get commonAddressCopied => '地址已複製';

  @override
  String favoriteOpenItem(Object content) {
    return '開啟: $content';
  }

  @override
  String get favoriteDeleted => '已刪除';

  @override
  String get profileWallet => '錢包';

  @override
  String get chatRecording => '錄影';

  @override
  String get chatInvalidVideoUrl => '無效的影片連結';

  @override
  String get chatDownloadFile => '下載檔案';

  @override
  String get chatClearChatHistoryTitle => '清空聊天記錄';

  @override
  String get chatVideoCall => '視訊通話';

  @override
  String get commonVoiceCall => '語音通話';

  @override
  String get callLeaveMeeting => '離開會議';

  @override
  String get chatDetails => '聊天詳情';

  @override
  String get chatViewAllGroupMembers => '查看全部群成員';

  @override
  String get chatGroupName => '群聊名稱';

  @override
  String get chatGroupNameUpdated => '群名稱已更新';

  @override
  String get chatUpdateFailed => '更新失敗';

  @override
  String get chatNoPermissionToModify => '您沒有修改權限';

  @override
  String get chatGroupManagement => '群管理';

  @override
  String get chatMyNicknameInGroup => '我在本群的暱稱';

  @override
  String get chatPinChat => '置頂聊天';

  @override
  String get chatStrongReminder => '強提醒';

  @override
  String get chatSetChatBackground => '設定目前聊天背景';

  @override
  String get chatUnknownFile => '未知檔案';

  @override
  String get chatDownload => '下載';

  @override
  String get chatInvalidLocation => '無效的位置';

  @override
  String get chatTapToCancel => '點按取消';

  @override
  String chatCaptureFailed(Object error) {
    return '拍攝失敗: $error';
  }

  @override
  String get chatProcessingVideo => '正在處理影片...';

  @override
  String get chatVideoFileNotExist => '影片檔案不存在';

  @override
  String get chatVideoDataEmpty => '影片資料為空';

  @override
  String get chatVideoTooLarge => '影片大小不能超過 100MB';

  @override
  String get chatSendingVideo => '影片傳送中...';

  @override
  String chatSendVideoFailed(Object error) {
    return '傳送影片失敗: $error';
  }

  @override
  String get chatImageFileNotExist => '圖片檔案不存在';

  @override
  String get commonImageDataEmpty => '圖片資料為空';

  @override
  String get chatSendingImage => '圖片傳送中...';

  @override
  String chatSendImageFailed(Object error) {
    return '傳送圖片失敗: $error';
  }

  @override
  String get chatSendLocation => '傳送位置';

  @override
  String get chatSelectLocationAndSend => '選擇地點併傳送給對方';

  @override
  String get chatShareRealTimeLocation => '共享實時位置';

  @override
  String get chatShareLocationForOneHour => '與好友共享1小時實時位置';

  @override
  String get chatLocationSent => '位置已傳送';

  @override
  String get chatSelectMessages => '選擇訊息';

  @override
  String chatSelectedCount(int count) {
    return '已選擇 $count';
  }

  @override
  String get chatSelectAll => '全選';

  @override
  String chatGroupChatCount(int count) {
    return '群聊($count)';
  }

  @override
  String get chatPrivateChat => '私聊';

  @override
  String get chatNoMessages => '暫無訊息';

  @override
  String get chatSendFirstMessage => '傳送第一條訊息開始聊天';

  @override
  String get chatEncryptionNotice => '此聊天已啟用端到端加密。只有您和對方可以閱讀訊息。';

  @override
  String get chatMultiForward => '轉發';

  @override
  String get chatCollect => '收藏';

  @override
  String get chatNoMembers => '沒有成員';

  @override
  String get chatMemberNotFound => '未找到成員';

  @override
  String get chatVoiceFileNotExist => '語音檔案不存在';

  @override
  String get chatVoiceFileEmpty => '語音檔案為空';

  @override
  String get chatSendingVoice => '語音傳送中...';

  @override
  String chatSendVoiceFailed(Object error) {
    return '傳送語音失敗: $error';
  }

  @override
  String get chatMessageForwarded => '訊息已轉發';

  @override
  String chatForwardFailed(Object error) {
    return '轉發失敗: $error';
  }

  @override
  String get chatUnfavorited => '已取消收藏';

  @override
  String get chatFavorited => '已收藏';

  @override
  String get chatReactionAdded => '已新增表情回應';

  @override
  String get chatReactionRemoved => '已移除表情回應';

  @override
  String get chatFailedMessageDeleted => '已刪除失敗訊息';

  @override
  String get chatDeleteMessages => '刪除訊息';

  @override
  String chatDeleteMessagesConfirm(Object count) {
    return '確定要刪除 $count 條訊息嗎？';
  }

  @override
  String chatNoteOtherMessages(Object count) {
    return '注意：$count 條訊息來自他人，僅對你刪除。';
  }

  @override
  String chatMyMessagesWillBeRecalled(Object count) {
    return '$count 條你傳送的訊息將對所有人撤回。';
  }

  @override
  String chatRecalledCount(Object count, Object localCount) {
    return '已撤回 $count 條訊息，$localCount 條僅對你刪除';
  }

  @override
  String chatRecalledMessages(Object count) {
    return '已撤回 $count 條訊息';
  }

  @override
  String chatDeletedLocally(Object count) {
    return '$count 條訊息僅對你刪除';
  }

  @override
  String chatForwardedCount(Object count) {
    return '已轉發 $count 條訊息';
  }

  @override
  String chatForwardComplete(Object failed, Object success) {
    return '轉發完成：成功 $success 條，失敗 $failed 條';
  }

  @override
  String get chatRemindOnlyInGroup => '提醒功能僅在群聊中可用';

  @override
  String get chatOnlyTextSearchable => '僅支援搜尋文本訊息';

  @override
  String chatSearchFor(Object text) {
    return '搜尋 \"$text\"';
  }

  @override
  String get chatBaiduSearch => '百度搜尋';

  @override
  String get chatGoogleSearch => 'Google 搜尋';

  @override
  String get chatBingSearch => '必應搜尋';

  @override
  String get chatCalling => '呼叫中...';

  @override
  String get chatRinging => '響鈴中...';

  @override
  String get chatInCall => '通話中';

  @override
  String commonFeatureInDevelopment(Object feature) {
    return '$feature功能開發中...';
  }

  @override
  String chatCollectMessages(Object count) {
    return '已收藏 $count 條訊息';
  }

  @override
  String commonMemberCount(int count) {
    return '$count 人';
  }

  @override
  String groupDone(int count) {
    return '完成($count)';
  }

  @override
  String get profileServices => '服務';

  @override
  String get commonFavorites => '收藏';

  @override
  String get profileOrdersAndCards => '訂單與卡包';

  @override
  String get profileStickers => '表情';

  @override
  String profileStatusSetTo(String status) {
    return '狀態已設定為：$status';
  }

  @override
  String get profileAvatarUploadFailed => '頭像上傳失敗';

  @override
  String get profilePersonalProfile => '個人資訊';

  @override
  String get profileName => '名字';

  @override
  String get profileGender => '性別';

  @override
  String get profileRegion => '地區';

  @override
  String get commonMyQrCode => '我的QR 碼';

  @override
  String get profilePoke => '拍一拍';

  @override
  String get profileRingtone => '來電鈴聲';

  @override
  String get profileDefaultRingtone => '預設鈴聲';

  @override
  String get profileMyAddresses => '我的地址';

  @override
  String profileGenderSetTo(String gender) {
    return '性別已設定為：$gender';
  }

  @override
  String get profileSelectRegion => '選擇地區';

  @override
  String get profileSelectCity => '選擇城市';

  @override
  String profileRegionSetTo(String region) {
    return '地區已設定為：$region';
  }

  @override
  String get profileSetPoke => '設定拍一拍';

  @override
  String get profileFriendPokedMe => '朋友拍了拍我';

  @override
  String get profileExample => '示例';

  @override
  String get profileOnTheShoulder => '的肩膀';

  @override
  String get profilePokeCleared => '拍一拍已清除';

  @override
  String profilePokeSetTo(String suffix) {
    return '拍一拍已設定為：拍了拍我$suffix';
  }

  @override
  String get profileEditSignature => '編輯個性簽名';

  @override
  String get profileIntroduceYourself => '一句話介紹自己';

  @override
  String get profileSignatureCleared => '個性簽名已清除';

  @override
  String get profileSignatureUpdated => '個性簽名已更新';

  @override
  String get profileScanToAddFriend => '掃一掃上面的QR 碼圖案，加我為好友';

  @override
  String profileRingtoneSetTo(String ringtone) {
    return '來電鈴聲已設定為：$ringtone';
  }

  @override
  String commonConfirmDissolveGroup(String name) {
    return '確定要解散群聊「$name」嗎？此操作無法復原。';
  }

  @override
  String get authEnterValidServerAddress => '請輸入有效的伺服器地址';

  @override
  String get authEnterServerAddressFirst => '請先輸入伺服器地址';

  @override
  String get authPasskeyRequiresServer => 'Passkey登入需要伺服器支援';

  @override
  String get authLoginAgreement => '登入即表示同意';

  @override
  String get authPleaseAgreeToTerms => '請先閱讀並同意服務協議和隱私政策';

  @override
  String get authRegisterFailed => '註冊失敗';

  @override
  String get authRegistrationDisabled => '此伺服器已關閉註冊，請聯絡伺服器管理員開放註冊。';

  @override
  String get commonReenterPassword => '請再次輸入密碼';

  @override
  String get commonPasswordsDoNotMatch => '兩次輸入的密碼不一致';

  @override
  String get authInviteCodeBuiltIn => '邀請碼（已內置）';

  @override
  String get authInviteCodeBuiltInNote => '邀請碼已內置，通常無需修改';

  @override
  String get authIHaveReadAndAgree => '我已閱讀並同意';

  @override
  String get mainStartGroupChat => '發起群聊';

  @override
  String get mainAddFriends => '新增朋友';

  @override
  String get mainPaymentAndCollection => '收付款';

  @override
  String contactCount(int count) {
    return '$count位聯絡人';
  }

  @override
  String get contactAddToHomeScreen => '新增到桌面';

  @override
  String contactRecommendedCardTo(String contact, String recipient) {
    return '已將$contact的名片推薦給$recipient';
  }

  @override
  String get contactEnterRemarkName => '請輸入備註名';

  @override
  String contactRemarkSetTo(String remark) {
    return '備註已設定為：$remark';
  }

  @override
  String contactAcceptedFriendRequest(String name) {
    return '已接受$name的好友請求';
  }

  @override
  String contactRejectedFriendRequest(String name) {
    return '已拒絕$name的好友請求';
  }

  @override
  String get commonGroupInvites => '群邀請';

  @override
  String commonMyGroups(int count) {
    return '我的群聊 ($count)';
  }

  @override
  String get commonInvitedToJoinGroup => '邀請加入群聊';

  @override
  String commonConfirmLeaveGroup(String name) {
    return '確定要退出群聊「$name」嗎？';
  }

  @override
  String get commonLeave => '離開';

  @override
  String get commonRecallThisMessage => '撤回該條訊息？';

  @override
  String get commonSavedToGallery => '已儲存到相簿';

  @override
  String get commonFailedToSave => '儲存失敗';

  @override
  String get chatSaving => '儲存中...';

  @override
  String get commonShare => '分享';

  @override
  String get chatSaveToGallery => '儲存到相簿';

  @override
  String get chatFailedToLoadImage => '圖片載入失敗';

  @override
  String get chatVideoRecordingFailed => '影片錄製失敗，請重試';

  @override
  String get profileRedPacket => '紅包';

  @override
  String get commonMusic => '音樂';

  @override
  String get commonCoupon => '卡券';

  @override
  String get commonGift => '禮物';

  @override
  String get commonPoll => '投票';

  @override
  String get favoriteText => '文本';

  @override
  String get favoriteLinkLabel => '連結';

  @override
  String get favoriteNote => '筆記';

  @override
  String get favoriteMyNotes => '我的筆記';

  @override
  String get favoriteToday => '今天';

  @override
  String favoriteDaysAgoText(int count) {
    return '$count天前';
  }

  @override
  String favoriteDateFormat(int month, int day) {
    return '$month月$day日';
  }

  @override
  String get favoriteNoFavorites => '暫無收藏';

  @override
  String get favoriteLongPressToFavorite => '長按訊息進行收藏';

  @override
  String get favoriteNewNote => '新建筆記';

  @override
  String get favoriteLink => '收藏連結';

  @override
  String get favoriteEditTags => '編輯標籤';

  @override
  String get favoriteDeleteFavorite => '刪除收藏';

  @override
  String get favoriteDeleteFavoriteConfirm => '確定要刪除這條收藏嗎？';

  @override
  String get favoriteNoSearchResultsFound => '沒有找到結果';

  @override
  String get commonSendRedPacket => '發紅包';

  @override
  String get transferAmount => '金額';

  @override
  String get commonRedPacketCover => '紅包封面';

  @override
  String get commonRedPacketType => '紅包類型';

  @override
  String get commonNormalRedPacket => '普通紅包';

  @override
  String get commonLuckyRedPacket => '拼手氣';

  @override
  String get commonRedPacketCount => '紅包個數';

  @override
  String get commonPieces => '個';

  @override
  String get commonPutMoneyInRedPacket => '塞錢進紅包';

  @override
  String get commonRedPacketRefundNotice => '未領取的紅包，將於24小時後發起退款';

  @override
  String get commonOpenRedPacket => '開';

  @override
  String get commonRedPacketAllClaimed => '紅包已被領完';

  @override
  String get commonRedPacketExpired => '紅包已過期';

  @override
  String get commonAddTransferNote => '新增轉帳說明';

  @override
  String get commonYuan => '元';

  @override
  String get commonReplyWithEmoji => '用此表情回覆';

  @override
  String get contactEditRemark => '編輯備註';

  @override
  String get contactSetPermissions => '設定權限';

  @override
  String get profileAddToBlacklist => '加入黑名單';

  @override
  String get contactDeleteContact => '刪除聯絡人';

  @override
  String contactDeleteContactConfirm(String name) {
    return '確定要刪除 $name 嗎？';
  }

  @override
  String get transferTitle => '轉帳';

  @override
  String get transferReceiverAddressLabel => '收款地址';

  @override
  String get transferSelectTokenLabel => '選擇代幣';

  @override
  String get transferAmountLabel => '轉帳金額';

  @override
  String get transferMemoLabel => '備註（可選）';

  @override
  String get transferAddMemoHint => '新增備註';

  @override
  String get transferSendPaymentRequest => '傳送收款請求';

  @override
  String get transferQrCodeGenerateFailed => 'QR 碼生成失敗';

  @override
  String get transferScanQrToPayMe => '掃描QR 碼向我付款';

  @override
  String get transferMyWalletAddress => '我的錢包地址';

  @override
  String get transferCreatePaymentRequest => '建立收款請求';

  @override
  String profileN42IdLabel(String id) {
    return 'N42號：$id';
  }

  @override
  String get commonRedPacketDefaultGreeting => '恭喜發財，大吉大利';

  @override
  String commonSenderRedPacket(String name) {
    return '$name的紅包';
  }

  @override
  String get transferEnterValidAddress => '請輸入有效的收款地址';

  @override
  String get transferPleaseSelectToken => '請選擇代幣';

  @override
  String get commonReceivedTransfer => '收到轉帳';

  @override
  String commonSenderSentRedPacket(String name) {
    return '$name發出的紅包';
  }

  @override
  String get commonSavedToBalance => '已存入零錢，可直接轉帳';

  @override
  String get commonRedPacketExpiredOrEmpty => '紅包已過期/已領完';

  @override
  String get transferScanFeatureComingSoon => '掃描功能開發中...';

  @override
  String get contactSetAsStarred => '設為星標朋友';

  @override
  String get contactAddToBlocklist => '加入黑名單';

  @override
  String get commonClaimedYour => '領取了你的';

  @override
  String get commonClaimedText => '領取了';

  @override
  String commonUserTyping(String name) {
    return '$name正在輸入...';
  }

  @override
  String get commonTyping => '對方正在輸入...';

  @override
  String get commonWaitingToReceive => '待對方接收';

  @override
  String get commonTapToClaim => '點按領取';

  @override
  String get commonHasBeenReceived => '已被接收';

  @override
  String get commonGetLucky => '領個好彩頭';

  @override
  String get qrcodeCameraStartFailed => '相機啟動失敗';

  @override
  String get qrcodeUnknownError => '未知錯誤';

  @override
  String get qrcodePlaceQrCodeInFrame => '將QR 碼放入框內掃描';

  @override
  String get qrcodeCloseManualInput => '關閉手動輸入';

  @override
  String get qrcodeManualInputUserId => '手動輸入使用者ID';

  @override
  String get commonAdd => '加入';

  @override
  String get profileSetStatus => '設定狀態';

  @override
  String get profileVisibleToFriends24h => '可被好友看到，24小時後自動清除';

  @override
  String get profileWriteStatus => '寫狀態';

  @override
  String get profileEnterYourStatus => '輸入你的狀態...';

  @override
  String get profileOk => '確定';

  @override
  String get qrcodeCameraPermissionRequired => '掃描QR 碼需要相機權限';

  @override
  String get qrcodeCameraPermissionDenied => '相機權限已被永久拒絕，請在系統設定中開啟。';

  @override
  String qrcodePermissionCheckError(String error) {
    return '檢查權限時出錯: $error';
  }

  @override
  String get qrcodeInvalidQrCode => '無效的QR 碼';

  @override
  String qrcodeCannotAddFriend(String error) {
    return '無法新增好友: $error';
  }

  @override
  String get qrcodeScanQrCode => '掃描QR 碼';

  @override
  String get qrcodeCheckingCameraPermission => '正在檢查相機權限...';

  @override
  String get qrcodeNeedCameraPermission => '需要相機權限';

  @override
  String get qrcodeRetryPermission => '重試';

  @override
  String get qrcodeOpenSettings => '開啟設定';

  @override
  String get groupInviteMembers => '邀請成員';

  @override
  String groupInviteCount(int count) {
    return '邀請($count)';
  }

  @override
  String get profileNoShippingAddress => '暫無收貨地址';

  @override
  String get profileDefaultLabel => '預設';

  @override
  String get profileNoInvoice => '暫無發票抬頭';

  @override
  String get profileCompany => '企業';

  @override
  String get profileTaxNumber => '稅號';

  @override
  String get profileConfirmDeleteAddress => '確定要刪除這個地址嗎？';

  @override
  String get profileConfirmDeleteInvoice => '確定要刪除這個發票抬頭嗎？';

  @override
  String get commonGroupOwner => '群主';

  @override
  String get commonGroupAdmin => '管理員';

  @override
  String get groupSearchMembers => '搜尋成員';

  @override
  String groupTotalMembers(int count) {
    return '$count位成員';
  }

  @override
  String get chatRemoveFromGroup => '移出群聊';

  @override
  String groupConfirmRemoveMember(String name) {
    return '確定要將\"$name\"移出群聊嗎？';
  }

  @override
  String get chatUnknownSong => '未知歌曲';

  @override
  String get chatUnknownArtist => '未知藝術家';

  @override
  String get chatUnknownContact => '未知聯絡人';

  @override
  String get chatPersonalCard => '個人名片';

  @override
  String get chatSingleChoice => '單選';

  @override
  String get chatMultiChoice => '多選';

  @override
  String get chatEnded => '已結束';

  @override
  String get chatEndPollButton => '結束投票';

  @override
  String get chatPollHint => '投票發起後將顯示在聊天中，群成員可以參與投票';

  @override
  String get chatSearchSongOrArtist => '搜尋歌曲或歌手';

  @override
  String get chatNoSongsFound => '沒有找到歌曲';

  @override
  String get chatSongNameOptional => '歌曲名稱（可選）';

  @override
  String get chatEnterSongName => '輸入歌曲名稱';

  @override
  String get chatArtistNameOptional => '歌手名稱（可選）';

  @override
  String get chatEnterArtistName => '輸入歌手名稱';

  @override
  String get chatRealTimeLocationSharing => '實時位置共享功能開發中...';

  @override
  String get profileVoiceCallFeatureInDev => '語音通話功能開發中...';

  @override
  String get profileReportFeatureInDev => '檢舉功能開發中...';

  @override
  String get profileShareFeatureInDev => '分享功能開發中...';

  @override
  String get profileQrCodeFeatureInDev => 'QR 碼功能開發中...';

  @override
  String get qrcodeScanQrToAddMe => '掃一掃上面的QR 碼，加我為好友';

  @override
  String get qrcodeSaveToAlbum => '儲存到相簿';

  @override
  String get qrcodeChangeStyle => '換個樣式';

  @override
  String get qrcodeCopyId => '複製 ID';

  @override
  String get qrcodeIdCopied => '已複製使用者 ID';

  @override
  String get qrcodeMoreStylesFeatureComingSoon => '更多樣式即將推出';

  @override
  String get profileBio => '個性簽名';

  @override
  String get profileHomeServer => '伺服器';

  @override
  String get profileShareContactCard => '分享名片';

  @override
  String get profileRemoveFromBlacklist => '移出黑名單';

  @override
  String get profileConfirmAddBlacklist => '確定將該使用者加入黑名單嗎？你將不再收到對方的訊息';

  @override
  String get profileConfirmRemoveBlacklist => '確定將該使用者移出黑名單嗎？';

  @override
  String get profileRemarkSaved => '備註已儲存';

  @override
  String get profileRemarkCleared => '已清除備註';

  @override
  String get transferReceive => '收款';

  @override
  String get transferPleaseConnectWallet => '請先連接錢包';

  @override
  String get transferSendRequest => '傳送請求';

  @override
  String get transferPleaseEnterValidAmount => '請輸入有效的金額';

  @override
  String get searchPlaceholder => '搜尋聯絡人、群聊、訊息';

  @override
  String get searchEnterKeywordToSearch => '輸入關鍵詞開始搜尋';

  @override
  String get searchClearHistory => '清除';

  @override
  String get searchClearHistoryConfirm => '清除所有最近的搜尋紀錄？';

  @override
  String searchNoResultsForQuery(String query) {
    return '沒有找到\"$query\"相關的結果';
  }

  @override
  String get searchAllResults => '全部';

  @override
  String get searchInChat => '在聊天中搜尋';

  @override
  String get searchContactLabel => '聯絡人';

  @override
  String get searchGroupLabel => '群聊';

  @override
  String get searchConversationLabel => '會話';

  @override
  String get searchMessageLabel => '訊息';

  @override
  String get settingsSecurityTitle => '安全';

  @override
  String get settingsDeleteAccountTitle => '刪除帳戶';

  @override
  String get settingsDeleteAccountSubtitle => '停用此 Matrix 帳戶並清理其本機聊天資料';

  @override
  String get settingsDeleteAccountExplanation =>
      '此操作會要求永久停用 Matrix 帳戶。伺服器確認後，本應用程式會在安全的情況下移除此帳戶的本機聊天工作階段與加密金鑰。其他帳戶及錢包將保留。聯邦網路與伺服器保留規則可能限制資料清除。';

  @override
  String get settingsDeleteAccountPasswordOptional => 'Matrix 密碼（如有要求）';

  @override
  String get settingsDeleteAccountServerErase => '要求清除伺服器資料';

  @override
  String get settingsDeleteAccountServerEraseDetail =>
      '要求此主伺服器在支援的情況下清除帳戶資料。其他伺服器持有的副本或依保留規則儲存的資料可能仍然存在。';

  @override
  String get settingsDeleteAccountChooseStage => '驗證此 Matrix 帳戶';

  @override
  String get settingsDeleteAccountUsePassword => '使用 Matrix 密碼';

  @override
  String get settingsDeleteAccountUseBrowser => '在瀏覽器中繼續';

  @override
  String get settingsDeleteAccountFallbackTitle => '從 Matrix 驗證返回';

  @override
  String get settingsDeleteAccountFallbackExplanation =>
      '從瀏覽器返回不代表刪除已確認。請向 Matrix 伺服器核對此次原始要求。';

  @override
  String get settingsDeleteAccountCheckServer => '向伺服器核對';

  @override
  String get settingsDeleteAccountRequestFailed => 'Matrix 伺服器未確認帳戶刪除。';

  @override
  String get settingsDeleteAccountPendingTitle => '本機帳戶資料待清理';

  @override
  String get settingsDeleteAccountPendingSubtitle => '查看先前已停用 Matrix 帳戶的清理情況';

  @override
  String get settingsDeleteAccountPendingReadError => '無法讀取待清理紀錄。點一下重試。';

  @override
  String get settingsDeleteAccountPendingDetail =>
      'Matrix 帳戶已停用，但本機資料仍待清理。其他帳戶仍可使用。';

  @override
  String get settingsDeleteAccountManagementNotConfirmed =>
      '已在瀏覽器中開啟帳戶管理。本應用程式尚未確認刪除，因此聊天工作階段仍可使用。';

  @override
  String get settingsKeyBackup => '金鑰備份';

  @override
  String get settingsBackupEncryptionKeys => '備份加密金鑰';

  @override
  String settingsKeysBackedUp(int count) {
    return '已備份 $count 個金鑰';
  }

  @override
  String get settingsBackupNotSet => '未設定備份';

  @override
  String get settingsRestoreKeys => '恢復金鑰';

  @override
  String get settingsRestoreKeysFromBackup => '從備份恢復加密金鑰';

  @override
  String get settingsExportKeys => '匯出金鑰';

  @override
  String get settingsExportKeysToFile => '匯出金鑰到檔案';

  @override
  String get settingsLoggedInDevices => '已登入裝置';

  @override
  String get settingsNoOtherDevices => '暫無其他裝置';

  @override
  String get settingsVerified => '已驗證';

  @override
  String get settingsUnverified => '未驗證';

  @override
  String get settingsAdvanced => '進階';

  @override
  String get settingsCrossSigning => '跨裝置簽名';

  @override
  String get settingsEnabled => '已啟用';

  @override
  String get settingsNotEnabled => '未啟用';

  @override
  String get settingsResetEncryption => '重置加密';

  @override
  String get settingsDeleteAllEncryptionKeys => '刪除所有加密金鑰';

  @override
  String get settingsEncryptionNotSupported => '不支援加密';

  @override
  String get settingsNotInitialized => '未初始化';

  @override
  String get settingsBackupKeyTitle => '備份金鑰';

  @override
  String get settingsBackupKeyMessage => '是否建立新的金鑰備份？這將幫助您在新裝置上恢復加密訊息。';

  @override
  String get settingsBackup => '備份';

  @override
  String get settingsRestoreKeyTitle => '恢復金鑰';

  @override
  String get settingsRestoreKeyMessage => '輸入您的恢復密碼或恢復金鑰來恢復加密訊息。';

  @override
  String get settingsRestore => '恢復';

  @override
  String get settingsExportKeyTitle => '匯出金鑰';

  @override
  String get settingsExportKeyMessage => '匯出的金鑰檔案包含您的所有加密金鑰，請妥善保管。';

  @override
  String get settingsExport => '匯出';

  @override
  String settingsDeviceIdLabel(String deviceId) {
    return '裝置ID: $deviceId';
  }

  @override
  String get settingsDeviceStatusVerified => '狀態: 已驗證';

  @override
  String get settingsDeviceStatusUnverified => '狀態: 未驗證';

  @override
  String settingsLastActiveLabel(String lastSeen) {
    return '最後活躍: $lastSeen';
  }

  @override
  String get settingsVerifyThisDevice => '驗證此裝置';

  @override
  String get settingsCrossSigningAlreadyEnabled => '跨裝置簽名已啟用';

  @override
  String get settingsCrossSigningSetupSuccess => '跨裝置簽名設定成功';

  @override
  String get settingsResetEncryptionTitle => '重置加密';

  @override
  String get settingsResetEncryptionWarning =>
      '警告：這將刪除您所有的加密金鑰。您將無法解密之前的加密訊息。此操作不可復原。';

  @override
  String get settingsReset => '重置';

  @override
  String get settingsBackupSuccess => '金鑰備份成功';

  @override
  String get settingsBackupFailed => '備份失敗';

  @override
  String get settingsRecoveryKey => '恢復金鑰';

  @override
  String get settingsRecoveryKeySaveWarning =>
      '請將此恢復金鑰儲存在安全的地方。您需要它在新裝置上恢復加密訊息。';

  @override
  String get settingsRecoveryKeySaved => '我已儲存';

  @override
  String get settingsRestoreSuccess => '金鑰恢復成功';

  @override
  String get settingsRestoreEmpty => '此備份中沒有可恢復的訊息金鑰。';

  @override
  String settingsRestoreSessions(int count) {
    return '已恢復 $count 組訊息金鑰；缺少金鑰的訊息仍可能無法解密。';
  }

  @override
  String get settingsRestoreFailed => '恢復失敗';

  @override
  String get settingsPassword => '密碼';

  @override
  String get settingsEnterRecoveryKey => '輸入恢復金鑰';

  @override
  String get settingsEnterPassword => '輸入密碼';

  @override
  String get settingsExportSuccess => '金鑰已成功匯出到服務端備份';

  @override
  String get settingsExportNeedBackupFirst => '請先建立金鑰備份';

  @override
  String get settingsExportFailed => '匯出失敗';

  @override
  String get settingsResetSuccess => '加密重置成功';

  @override
  String get settingsResetFailed => '重置失敗';

  @override
  String get callLeaveMeetingConfirm => '確定要離開會議嗎？';

  @override
  String chatPokedSomeone(String name, String suffix) {
    return '拍了拍「$name」$suffix';
  }

  @override
  String get chatNoContactsToAdd => '沒有可新增的聯絡人';

  @override
  String get chatAddMembers => '新增成員';

  @override
  String chatInvitedMembers(int count) {
    return '已邀請 $count 位成員';
  }

  @override
  String chatInviteFailed(String error) {
    return '邀請失敗: $error';
  }

  @override
  String get chatMemberRemoved => '已移除成員';

  @override
  String chatRemoveFailed(String error) {
    return '移除失敗: $error';
  }

  @override
  String get chatRealTimeLocationShareMessage => '開始共享後，對方將能看到你的實時位置，共享時長為1小時。';

  @override
  String get chatStartSharing => '開始共享';

  @override
  String get chatLocationServiceNotEnabled => '位置服務未開啟';

  @override
  String get chatEnableLocationService => '請開啟位置服務以使用位置功能';

  @override
  String get chatGoToSettings => '去設定';

  @override
  String get chatLocationPermissionRequired => '需要位置權限才能使用此功能';

  @override
  String get chatLocationPermissionDeniedPermanent => '位置權限已被永久拒絕，請在設定中開啟';

  @override
  String get chatLocationPermissionDenied => '位置權限被拒絕';

  @override
  String get chatGettingLocation => '正在獲取位置...';

  @override
  String chatGetLocationFailed(String error) {
    return '獲取位置失敗: $error';
  }

  @override
  String get chatMapPreview => '地圖預覽';

  @override
  String get chatSearchLocation => '搜尋地點';

  @override
  String chatRedPacketSent(String amount, String token) {
    return '已傳送 $amount $token 紅包';
  }

  @override
  String get chatTransferDefault => '轉帳';

  @override
  String chatTransferSent(String amount, String token) {
    return '已傳送 $amount $token 轉帳';
  }

  @override
  String chatPickFileFailed(String error) {
    return '選擇檔案失敗: $error';
  }

  @override
  String get chatFileSizeLimit => '檔案大小不能超過 50MB';

  @override
  String chatFileSending(String filename) {
    return '檔案傳送中: $filename';
  }

  @override
  String chatSendFileFailed(String error) {
    return '傳送檔案失敗: $error';
  }

  @override
  String chatContactCardSent(String name) {
    return '已傳送 $name 的名片';
  }

  @override
  String get chatFavoritesFeature => '收藏';

  @override
  String get chatCouponsFeature => '卡券';

  @override
  String get chatGiftFeature => '禮物';

  @override
  String chatSharedMusic(String name) {
    return '已分享 $name';
  }

  @override
  String get chatEndPollTitle => '結束投票';

  @override
  String get chatEndPollConfirmMessage => '確定要結束這個投票嗎？結束後將無法繼續投票。';

  @override
  String get chatPollEndedMessage => '投票已結束';

  @override
  String get chatConnectingCall => '正在連接...';

  @override
  String get chatMuteCall => '靜音';

  @override
  String get chatSpeakerOff => '關閉免提';

  @override
  String get chatSpeakerOn => '免提';

  @override
  String get chatCameraOn => '開啟相機';

  @override
  String get chatCameraOff => '關閉相機';

  @override
  String get chatHangUp => '掛斷';

  @override
  String get chatSelectForwardTargetTitle => '選擇轉發對象';

  @override
  String get chatNoForwardableChat => '沒有可轉發的會話';

  @override
  String get chatNoMatchingChat => '沒有找到相關會話';

  @override
  String get chatLocationTitle => '位置';

  @override
  String get chatSendButton => '傳送';

  @override
  String get chatRetryButton => '重試';

  @override
  String get chatSearchContactHint => '搜尋聯絡人';

  @override
  String get chatShareMusic => '分享音樂';

  @override
  String get chatRecentPlayed => '最近播放';

  @override
  String get chatMyFavorites => '我喜歡';

  @override
  String get chatNetworkLink => '網路連結';

  @override
  String get chatLocalFile => '本地檔案';

  @override
  String get chatPasteMusicLink => '貼上音樂連結';

  @override
  String get chatShareMusicButton => '分享音樂';

  @override
  String get chatSelectLocalAudio => '選擇本地音訊檔案';

  @override
  String get chatSupportedAudioFormats => '支援 MP3、M4A、WAV、FLAC 等格式';

  @override
  String get chatSelectFileButton => '選擇檔案';

  @override
  String get chatPleaseEnterMusicLink => '請輸入音樂連結';

  @override
  String get chatPleaseEnterValidLink => '請輸入有效的網路連結';

  @override
  String get chatSharedSong => '分享歌曲';

  @override
  String get chatSelectMember => '選擇成員';

  @override
  String get chatSearchMemberHint => '搜尋成員';

  @override
  String get chatNoMatchingMembers => '未找到匹配的成員';

  @override
  String get commonUnknownMember => '未知';

  @override
  String chatSelectedMessagesCount(int count) {
    return '已選擇 $count 條訊息';
  }

  @override
  String get chatSearchContactsOrGroups => '搜尋聯絡人或群聊';

  @override
  String get chatVideoTitle => '影片';

  @override
  String get chatLoadingText => '載入中...';

  @override
  String get chatVideoLoadFailed => '影片載入失敗';

  @override
  String get chatPlayerInitFailed => '播放器初始化失敗';

  @override
  String get chatCreatePollTitle => '建立投票';

  @override
  String get chatSubmitPoll => '發起';

  @override
  String get chatPollQuestionLabel => '投票問題';

  @override
  String get chatEnterPollQuestionHint => '請輸入投票問題';

  @override
  String get chatPollOptionsLabel => '投票選項';

  @override
  String chatOptionHintWithIndex(int index) {
    return '選項 $index';
  }

  @override
  String get chatAddOptionButton => '新增選項';

  @override
  String get chatPollSettingsLabel => '投票設定';

  @override
  String get chatSelectionType => '選擇類型';

  @override
  String get chatSingleChoiceLabel => '單選';

  @override
  String get chatMultiChoiceLabel => '多選';

  @override
  String get chatAnonymousPollSwitch => '要求隱藏結果（投票紀錄包含帳號 ID）';

  @override
  String get chatPleaseEnterQuestion => '請輸入投票問題';

  @override
  String get chatAtLeastTwoOptions => '至少需要2個選項';

  @override
  String chatConfirmWithCount(int count) {
    return '確定 ($count)';
  }

  @override
  String get authEmailVerificationTitle => '電子郵件驗證';

  @override
  String get authEnterValidEmailAddress => '請輸入有效的電子郵件地址';

  @override
  String authVerificationCodeSentTo(String email) {
    return '驗證碼已傳送到 $email';
  }

  @override
  String authSendCodeFailed(String error) {
    return '傳送驗證碼失敗: $error';
  }

  @override
  String get authVerificationSuccess => '驗證成功';

  @override
  String get authVerificationFailed => '驗證失敗';

  @override
  String authVerificationCodeError(String error) {
    return '驗證碼錯誤: $error';
  }

  @override
  String get commonEnterVerificationCode => '輸入驗證碼';

  @override
  String get authEnterYourEmail => '輸入電子郵件';

  @override
  String authWeSentCodeTo(String email) {
    return '我們已向 $email 傳送了\n6位驗證碼';
  }

  @override
  String get authEnterEmailForCode => '輸入您的電子郵件地址，我們將傳送驗證碼';

  @override
  String get commonSendVerificationCode => '傳送驗證碼';

  @override
  String get authResendVerificationCode => '重新傳送驗證碼';

  @override
  String authCanResendAfter(int seconds) {
    return '$seconds秒後可重新傳送';
  }

  @override
  String get commonChangeEmail => '更換電子郵件';

  @override
  String get contactAddToContacts => '新增到通訊錄';

  @override
  String get contactAddingToContacts => '新增中...';

  @override
  String get contactAddedToContacts => '已新增到通訊錄';

  @override
  String contactAddFailedWithError(String error) {
    return '新增失敗: $error';
  }

  @override
  String get contactAddPhone => '新增電話';

  @override
  String get contactAddTag => '新增標籤';

  @override
  String get contactAddText => '新增文字';

  @override
  String get contactAddPhoto => '新增照片';

  @override
  String contactGroupCountLabel(int count) {
    return '$count個';
  }

  @override
  String get contactAddedViaSearch => '通過搜尋新增';

  @override
  String get contactAddTime => '新增時間';

  @override
  String get contactDoneButton => '完成';

  @override
  String get callWaitingForParticipants => '等待參與者加入...';

  @override
  String callParticipantMe(String name) {
    return '$name（我）';
  }

  @override
  String get callSharingLabel => '共享中';

  @override
  String callScreenSharingBy(String name) {
    return '$name 正在共享螢幕';
  }

  @override
  String callParticipantCount(int count) {
    return '$count 人';
  }

  @override
  String get callMuteLabel => '靜音';

  @override
  String get callUnmuteLabel => '解除靜音';

  @override
  String get callTurnOffVideo => '關閉視訊';

  @override
  String get callTurnOnVideo => '開啟視訊';

  @override
  String get callShareScreen => '共享螢幕';

  @override
  String get callStopSharing => '停止共享';

  @override
  String get callSwitchCameraLabel => '切換';

  @override
  String get callLeaveLabel => '離開';

  @override
  String get callParticipantsLabel => '參與者';

  @override
  String get callJoiningMeeting => '正在加入會議...';

  @override
  String chatPollVotesFormat(int count, String percentage) {
    return '$count 票 ($percentage%)';
  }

  @override
  String chatPollParticipantsFormat(int count) {
    return '$count 人參與';
  }

  @override
  String get chatNoMediaUrlAvailable => '沒有可用的媒體連結';

  @override
  String chatDownloadFailed(String code) {
    return '下載失敗: $code';
  }

  @override
  String chatErrorWithMessage(String message) {
    return '錯誤: $message';
  }

  @override
  String get chatMusicLinkLabel => '音樂連結';

  @override
  String get chatRedPacketTransferCannotForward => '紅包和轉帳訊息無法轉發';

  @override
  String commonShareFailed(String error) {
    return '分享失敗: $error';
  }

  @override
  String get commonTapToRetry => '點按重試';

  @override
  String get chatDefaultRedPacketGreeting => '恭喜發財，大吉大利';

  @override
  String get groupAllowOthersToSearchAndJoin => '允許他人搜尋並加入';

  @override
  String get groupConfirmClearChatHistory => '確定要清空聊天記錄嗎？';

  @override
  String get groupCreateGroupToChat => '建立群聊以開始聊天';

  @override
  String get groupEditGroupAnnouncement => '編輯群公告';

  @override
  String get groupEditGroupDescription => '編輯群描述';

  @override
  String get groupEnterGroupAnnouncement => '請輸入群公告';

  @override
  String groupMemberCountClickToCopy(Object count) {
    return '$count人，點按複製群ID';
  }

  @override
  String get groupNoPermissionToEditGroupName => '你沒有權限修改群名稱';

  @override
  String get authEmailAddress => '電子郵件地址';

  @override
  String get commonEnterEmailAddress => '請輸入電子郵件地址';

  @override
  String get authEmailRecoveryHint => '用於找回密碼';

  @override
  String get commonInvalidEmailFormat => '請輸入有效的電子郵件地址';

  @override
  String get authOptional => '選填';

  @override
  String get authResetPassword => '重置密碼';

  @override
  String get authEnterRegisteredEmail => '請輸入註冊時綁定的電子郵件地址';

  @override
  String get authSendResetCode => '傳送重置驗證碼';

  @override
  String authResetCodeSent(String email) {
    return '重置驗證碼已傳送至 $email';
  }

  @override
  String get authEnterResetCode => '輸入重置驗證碼';

  @override
  String get authSetNewPassword => '設定新密碼';

  @override
  String get commonConfirmNewPassword => '確認新密碼';

  @override
  String get commonNewPassword => '新密碼';

  @override
  String get authPasswordResetSuccess => '密碼重置成功，請使用新密碼登入';

  @override
  String get authResetPasswordFailed => '重置密碼失敗';

  @override
  String get settingsChangePassword => '修改密碼';

  @override
  String get settingsCurrentPassword => '目前密碼';

  @override
  String get settingsEnterCurrentPassword => '請輸入目前密碼';

  @override
  String get settingsEnterNewPassword => '請輸入新密碼';

  @override
  String get settingsPasswordChanged => '密碼修改成功，請使用新密碼重新登入';

  @override
  String get settingsChangePasswordFailed => '修改密碼失敗';

  @override
  String get settingsNewPasswordMustBeDifferent => '新密碼不能與目前密碼相同';

  @override
  String get settingsChangePasswordInfo => '修改密碼後，您將被登出，需要使用新密碼重新登入。';

  @override
  String get settingsPasswordRequirements => '密碼要求：';

  @override
  String get settingsSecurityNote => '為了安全，修改密碼後需要在所有裝置上重新登入。';

  @override
  String get settingsSecurity => '安全';

  @override
  String get settingsCurrentBoundEmail => '目前綁定電子郵件';

  @override
  String get settingsNewEmailAddress => '新電子郵件地址';

  @override
  String get settingsEnterNewEmail => '請輸入新電子郵件地址';

  @override
  String get settingsVerificationCode => '驗證碼';

  @override
  String get settingsVerificationCodeSent => '驗證碼已傳送';

  @override
  String get settingsCodeSentTo => '驗證碼已傳送至';

  @override
  String get settingsDidNotReceiveCode => '沒有收到驗證碼？';

  @override
  String get settingsEmailChangedSuccess => '電子郵件修改成功';

  @override
  String get settingsChangeEmailFailed => '修改電子郵件失敗';

  @override
  String get settingsEmailSecurityNote => '電子郵件用於密碼找回，請確保安全。';

  @override
  String get commonGoogleLogin => '使用 Google 登入';

  @override
  String get commonAppleLogin => '使用 Apple 登入';

  @override
  String get commonWechat => '微信';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageChanged => '語言已更改';

  @override
  String get settingsTranslation => '翻譯';

  @override
  String get settingsTranslateTextTo => '將文字翻譯為';

  @override
  String get settingsTranslateDescription => '選擇你希望將訊息翻譯成的語言。';

  @override
  String get settingsAutoTranslate => '自動翻譯聊天中收到的訊息';

  @override
  String get settingsAutoTranslateDescription => '自動將聊天中收到的訊息翻譯為你選擇的語言。';

  @override
  String get settingsBiometricLogin => '生物識別登入';

  @override
  String authLoginWithBiometric(Object type) {
    return '使用$type登入';
  }

  @override
  String get settingsBiometricLoginEnabled => '生物識別登入已啟用';

  @override
  String get settingsBiometricLoginDisabled => '生物識別登入已停用';

  @override
  String get settingsEnableBiometricLogin => '啟用生物識別登入';

  @override
  String get settingsBiometricEnabled => '已啟用 - 使用生物識別登入';

  @override
  String get settingsBiometricDisabled => '已停用 - 點按啟用';

  @override
  String get settingsBiometricNeedRelogin => '請退出後重新登入以啟用生物識別';

  @override
  String get authOr => '或';

  @override
  String get qrcodeCameraPermissionRestricted => '此裝置上的相機訪問受限';

  @override
  String get authPasskeyLabel => '通行金鑰';

  @override
  String get authGoogleLabel => 'Google';

  @override
  String get authAppleLabel => 'Apple';

  @override
  String get authSsoLabel => '單一登入';

  @override
  String get authSsoNotConfigured => '該伺服器未配置SSO登入提供商';

  @override
  String get transferAmountHintZero => '0.00';

  @override
  String get commonMatrixIdHint => '@username:server.com';

  @override
  String get authServerAddressHint => 'https://m.si46.world';

  @override
  String get authEmailExampleHint => 'example@email.com';

  @override
  String get authVerificationCodePlaceholder => '------';

  @override
  String get profileEnterPokeSuffixHint => '輸入戳一戳後綴，例如：的肩膀';

  @override
  String get groupAlbum => '群相簿';

  @override
  String get groupFiles => '群檔案';

  @override
  String get groupImages => '圖片';

  @override
  String get groupVideos => '影片';

  @override
  String get groupTotal => '全部';

  @override
  String get groupSize => '大小';

  @override
  String get groupNoMedia => '暫無媒體';

  @override
  String get groupNoMediaDescription => '此群還沒有圖片或影片';

  @override
  String get groupDocuments => '文件';

  @override
  String get groupNoFiles => '暫無檔案';

  @override
  String get groupNoFilesDescription => '此群還沒有檔案';

  @override
  String groupDownloadStarted(String filename) {
    return '正在下載 $filename...';
  }

  @override
  String get contactNoCommonGroups => '暫無共同群組';

  @override
  String get contactNoCommonGroupsDescription => '你們沒有共同加入的群組';

  @override
  String get chatVoiceMessage => '語音';

  @override
  String get chatMessage => '訊息';

  @override
  String get conversationHideChat => '隱藏';

  @override
  String get settingsQuickReply => '快捷回覆';

  @override
  String get commonTranslate => '翻譯';

  @override
  String get contactCreateTag => '新建標籤';

  @override
  String get contactEnterTagName => '輸入標籤名稱';

  @override
  String get contactEditTag => '編輯標籤';

  @override
  String get contactDeleteTag => '刪除標籤';

  @override
  String contactDeleteTagConfirm(String tagName) {
    return '確定要刪除標籤 \"$tagName\" 嗎？';
  }

  @override
  String get contactNoTags => '暫無標籤';

  @override
  String get contactFriendPermissions => '朋友權限';

  @override
  String get contactSetChatOnly => '設為僅聊天';

  @override
  String get contactChatOnlyDesc => '只能聊天，其他內容將被隱藏';

  @override
  String get contactHideMyMoments => '不讓他（她）看我的朋友圈';

  @override
  String get contactHideMyMomentsDesc => '該好友無法查看你的朋友圈動態';

  @override
  String get contactHideTheirMoments => '不看他（她）的朋友圈';

  @override
  String get contactHideTheirMomentsDesc => '不會看到該好友的朋友圈動態';

  @override
  String get contactHideMyStatus => '不讓他（她）看我的狀態';

  @override
  String get contactHideMyStatusDesc => '該好友無法查看你的狀態更新';

  @override
  String get contactNoChatOnlyFriends => '暫無僅聊天的朋友';

  @override
  String get contactNoOfficialAccounts => '暫無公眾號';

  @override
  String get contactFollowOfficialAccountsDesc => '關注公眾號，獲取最新資訊';

  @override
  String get contactNoServiceAccounts => '暫無服務號';

  @override
  String get contactSubscribeServiceAccountsDesc => '訂閱服務號，享受便捷服務';

  @override
  String get contactNoEnterpriseContacts => '暫無企業聯絡人';

  @override
  String get contactEnterpriseContactsDesc => '企業通訊錄聯絡人將顯示在這裡';

  @override
  String get profileCardPack => '卡包';

  @override
  String get profileOrders => '訂單';

  @override
  String get profileNoOrders => '暫無訂單';

  @override
  String get profileOrdersDesc => '你的訂單將顯示在這裡';

  @override
  String get profileNoCards => '暫無卡券';

  @override
  String get profileCardsDesc => '你的卡券將顯示在這裡';

  @override
  String get favoriteEnterTagsHint => '輸入標籤，用逗號分隔';

  @override
  String get favoriteTagsUpdated => '標籤已更新';

  @override
  String get favoriteForwardedContent => '內容已轉發';

  @override
  String get favoriteEnterNoteContent => '輸入筆記內容';

  @override
  String get favoriteNoteAdded => '筆記已新增';

  @override
  String get favoriteLinkTitle => '連結標題';

  @override
  String get favoriteLinkUrl => 'https://';

  @override
  String get favoriteLinkAdded => '連結已新增';

  @override
  String get contactPhotoAdded => '照片已新增';

  @override
  String get contactEnterPhone => '輸入手機號碼';

  @override
  String commonConversationWithId(Object roomId) {
    return '會話: $roomId';
  }

  @override
  String commonContactWithId(Object userId) {
    return '聯絡人: $userId';
  }

  @override
  String get commonDiscover => '發現';

  @override
  String commonDeveloping(Object title) {
    return '$title\n(開發中)';
  }

  @override
  String get commonPageNotFound => '頁面不存在';

  @override
  String get commonBackToHome => '返回首頁';

  @override
  String get settingsMessageNotifications => '訊息通知';

  @override
  String get settingsReceiveNewMessageNotifications => '接收新訊息通知';

  @override
  String get settingsShowMessagePreview => '顯示訊息預覽';

  @override
  String get settingsShowMessageContentInNotification => '在通知中顯示訊息內容';

  @override
  String get settingsNotificationSound => '通知聲音';

  @override
  String get settingsPlaySoundOnMessage => '收到訊息時播放聲音';

  @override
  String get commonVibration => '振動';

  @override
  String get settingsVibrateOnMessage => '收到訊息時震動';

  @override
  String get settingsDoNotDisturbMode => '勿擾模式';

  @override
  String get settingsDoNotDisturbDescription => '在指定時間內不接收通知';

  @override
  String get settingsStartTime => '開始時間';

  @override
  String get settingsEndTime => '結束時間';

  @override
  String get settingsDeleteQuickReply => '刪除快捷回覆';

  @override
  String get settingsEditQuickReply => '編輯快捷回覆';

  @override
  String get settingsAddQuickReply => '新增快捷回覆';

  @override
  String get settingsManageQuickReplies => '管理快捷回覆';

  @override
  String get settingsNoQuickReplies => '暫無快捷回覆';

  @override
  String get settingsDefaultQuickReplies => '將顯示預設快捷回覆';

  @override
  String get settingsWhoCanSee => '誰可以查看';

  @override
  String get settingsLastSeen => '最後上線時間';

  @override
  String get settingsHiddenChats => '隱藏的聊天';

  @override
  String get settingsMessagesLabel => '訊息';

  @override
  String get settingsAllowStrangerMessages => '允許陌生人訊息';

  @override
  String get settingsReceiveMessagesFromNonContacts => '接收非聯絡人的訊息';

  @override
  String get settingsReadReceipts => '已讀回執';

  @override
  String get settingsLetOthersKnowYouRead => '讓對方知道你已讀';

  @override
  String get settingsTypingIndicator => '輸入狀態指示';

  @override
  String get settingsLetOthersKnowYouTyping => '讓對方知道你正在輸入';

  @override
  String get settingsEveryone => '所有人';

  @override
  String get settingsContactsOnly => '僅聯絡人';

  @override
  String get settingsNobody => '無人';

  @override
  String settingsWhoCanSeeTitle(String title) {
    return '誰可以看到 $title';
  }

  @override
  String settingsVersionInfo(String version) {
    return '版本 $version';
  }

  @override
  String get settingsCheckForUpdates => '檢查更新';

  @override
  String get settingsOpenSourceLicenses => '開源許可';

  @override
  String get settingsFeedbackAndSuggestions => '回饋與建議';

  @override
  String get settingsBuiltOnMatrix => '基於 Matrix 協議構建';

  @override
  String get settingsNoHiddenChats => '沒有隱藏的聊天';

  @override
  String get settingsNoHiddenChatsDescription => '你隱藏的聊天會顯示在這裡';

  @override
  String get settingsUnhideChat => '取消隱藏';

  @override
  String get settingsDarkMode => '深色模式';

  @override
  String get settingsFontSize => '字體大小';

  @override
  String get settingsBubbleStyle => '氣泡樣式';

  @override
  String get settingsFollowSystem => '跟隨系統';

  @override
  String get settingsAutoSwitchBySystem => '跟隨系統自動切換';

  @override
  String get settingsLightMode => '淺色模式';

  @override
  String get settingsAlwaysUseLightTheme => '始終使用淺色主題';

  @override
  String get settingsDarkModeOption => '深色模式選項';

  @override
  String get settingsAlwaysUseDarkTheme => '始終使用深色主題';

  @override
  String get settingsFontSizeSmall => '小';

  @override
  String get settingsFontSizeStandard => '標準';

  @override
  String get settingsFontSizeLarge => '大';

  @override
  String get settingsFontSizeExtraLarge => '特大';

  @override
  String get settingsBubbleStyleWechat => '微信樣式';

  @override
  String get settingsBubbleStyleWechatDesc => '經典微信氣泡樣式';

  @override
  String get settingsBubbleStyleModern => '現代樣式';

  @override
  String get settingsBubbleStyleModernDesc => '簡潔的現代氣泡樣式';

  @override
  String get settingsBubbleStyleClassic => '經典樣式';

  @override
  String get settingsBubbleStyleClassicDesc => '傳統的氣泡樣式';

  @override
  String get discoverVideoChannels => '影片號';

  @override
  String get discoverLive => '直播';

  @override
  String get discoverListen => '聽一聽';

  @override
  String get discoverWatch => '看一看';

  @override
  String get discoverSearchDiscover => '搜一搜';

  @override
  String get discoverNearbyPeople => '附近的人';

  @override
  String get discoverGames => '遊戲';

  @override
  String get discoverMiniPrograms => '小程式';

  @override
  String get chatAlreadyInCall => '目前正在通話中';

  @override
  String get commonConnectionFailed => '連接失敗';

  @override
  String get chatCallRejected => '對方已拒絕';

  @override
  String get chatNoAnswer => '對方無應答';

  @override
  String get commonClose => '關閉';

  @override
  String get chatSelectContact => '選擇聯絡人';

  @override
  String get chatVoteRemoved => '已取消投票';

  @override
  String get chatVoteChanged => '投票已更改';

  @override
  String get chatVoted => '已投票';

  @override
  String chatReplyTo(String name) {
    return '回覆 $name';
  }

  @override
  String get chatCurrentLocation => '目前位置';

  @override
  String chatNearbyPlace(int index) {
    return '附近地點 $index';
  }

  @override
  String chatApproximateDistance(String distance) {
    return '約 $distance';
  }

  @override
  String get chatAddress => '地址';

  @override
  String get chatLatitude => '緯度';

  @override
  String get chatLongitude => '經度';

  @override
  String get groupDescriptionUpdated => '群簡介已更新';

  @override
  String get groupAvatarUpdated => '群頭像已更新';

  @override
  String get groupVisibilityUpdated => '群可見性已更新';

  @override
  String get groupChannelCreated => '頻道已建立';

  @override
  String get groupChannelUpdated => '頻道已更新';

  @override
  String get groupChannelDeleted => '頻道已刪除';

  @override
  String get callDecline => '拒絕';

  @override
  String get callAnswer => '接聽';

  @override
  String get callIncomingVideoCall => '視訊來電';

  @override
  String get callIncomingVoiceCall => '語音來電';

  @override
  String get callVideoCallInProgress => '視訊通話中';

  @override
  String get callVoiceCallInProgress => '語音通話中';

  @override
  String get callReconnectingCall => '正在重連...';

  @override
  String get callEnded => '通話已結束';

  @override
  String get callFailed => '通話失敗';

  @override
  String get callLivekitNotConfigured => 'LiveKit 未配置';

  @override
  String callJoinMeetingFailed(Object error) {
    return '加入會議失敗: $error';
  }

  @override
  String callScreenShareFailed(Object error) {
    return '螢幕共享失敗: $error';
  }

  @override
  String get profileN42BeanTitle => 'N42豆';

  @override
  String get profileNoN42Bean => '暫無N42豆';

  @override
  String get profileN42BeanDetails => 'N42豆明細';

  @override
  String get profileN42BeanDescription => 'N42豆是用於兌換N42內虛擬物品和服務的道具，目前可用於兌換：';

  @override
  String get profileN42BeanFeature1 => '會員專屬表情和主題';

  @override
  String get profileN42BeanFeature2 => '聊天氣泡個性化';

  @override
  String get profileN42BeanFeature3 => '紅包封面自訂';

  @override
  String get profileN42BeanFeature4 => '專屬暱稱標識';

  @override
  String get profileN42BeanFeature5 => '群聊特權功能';

  @override
  String get profileN42BeanFeature6 => '雲儲存空間擴展';

  @override
  String get profileN42BeanFeature7 => '視訊通話美顏濾鏡';

  @override
  String get profileN42BeanFeature8 => '朋友圈背景更換';

  @override
  String get profileN42BeanFeature9 => 'VIP客服優先服務';

  @override
  String get profileGotIt => '我知道了';

  @override
  String get profileNoN42BeanRecords => '暫無N42豆明細記錄';

  @override
  String get profileMoodAndThoughts => '心情想法';

  @override
  String get profileStatusHappy => '開心';

  @override
  String get profileStatusCracked => '裂開';

  @override
  String get profileStatusLucky => '好運';

  @override
  String get profileStatusSunny => '天氣晴';

  @override
  String get profileStatusTired => '累了';

  @override
  String get profileStatusDaydream => '發呆中';

  @override
  String get profileStatusRushing => '忙碌';

  @override
  String get profileStatusOverthinking => '想太多';

  @override
  String get profileStatusEnergized => '元氣滿滿';

  @override
  String get profileWorkAndStudy => '工作學習';

  @override
  String get profileStatusWorking => '搬磚中';

  @override
  String get profileStatusStudying => '學習中';

  @override
  String get profileStatusBusy => '忙';

  @override
  String get profileStatusSlacking => '摸魚中';

  @override
  String get profileStatusTraveling => '旅行中';

  @override
  String get profileStatusGoingHome => '回家中';

  @override
  String get profileStatusDnd => '請勿打擾';

  @override
  String get profileActivities => '活動';

  @override
  String get profileStatusHanging => '出去浪';

  @override
  String get profileStatusCheckIn => '打卡';

  @override
  String get profileStatusExercising => '運動中';

  @override
  String get profileStatusCoffee => '喝咖啡';

  @override
  String get profileStatusBubbleTea => '奶茶';

  @override
  String get profileStatusEating => '乾飯中';

  @override
  String get profileStatusParenting => '帶娃中';

  @override
  String get profileStatusSavingWorld => '拯救世界';

  @override
  String get profileStatusSelfie => '自拍';

  @override
  String get profileRest => '休息';

  @override
  String get profileStatusRetreat => '閉關';

  @override
  String get profileStatusHome => '宅家';

  @override
  String get profileStatusSleeping => '睡覺中';

  @override
  String get profileStatusCatLover => '吸貓中';

  @override
  String get profileStatusDogWalking => '遛狗中';

  @override
  String get profileStatusGaming => '遊戲中';

  @override
  String get profileStatusListening => '聽歌中';

  @override
  String get profileEditAddress => '編輯地址';

  @override
  String get profileRecipient => '收貨人';

  @override
  String get profileEnterRecipientName => '請輸入收貨人姓名';

  @override
  String get profilePhoneNumber => '手機號碼';

  @override
  String get profileEnterPhoneNumber => '請輸入手機號碼';

  @override
  String get profileRegionHint => '省/市/區';

  @override
  String get profileDetailedAddress => '詳細地址';

  @override
  String get profileDetailedAddressHint => '街道、門牌號等';

  @override
  String get profileSetAsDefaultAddress => '設為預設地址';

  @override
  String get profilePleaseCompleteInfo => '請填寫完整資訊';

  @override
  String get profileEditInvoice => '編輯發票抬頭';

  @override
  String get profileInvoiceType => '抬頭類型';

  @override
  String get profileCompanyName => '企業名稱';

  @override
  String get profilePersonalName => '個人姓名';

  @override
  String get profileEnterCompanyName => '請輸入企業名稱';

  @override
  String get profileEnterName => '請輸入姓名';

  @override
  String get profileTaxIdNumber => '納稅人識別號';

  @override
  String get profileEnterTaxIdNumber => '請輸入納稅人識別號';

  @override
  String get profileBankNameOptional => '開戶銀行（選填）';

  @override
  String get profileEnterBankName => '請輸入開戶銀行';

  @override
  String get profileBankAccountOptional => '銀行帳號（選填）';

  @override
  String get profileEnterBankAccount => '請輸入銀行帳號';

  @override
  String get profileCompanyAddressOptional => '企業地址（選填）';

  @override
  String get profileEnterCompanyAddress => '請輸入企業地址';

  @override
  String get profileCompanyPhoneOptional => '企業電話（選填）';

  @override
  String get profileEnterCompanyPhone => '請輸入企業電話';

  @override
  String get profileSetAsDefaultInvoice => '設為預設抬頭';

  @override
  String get profileRingtoneVibrate => '震動';

  @override
  String get profileRingtoneSilent => '靜音';

  @override
  String get profileVibrateMode => '振動模式';

  @override
  String get profileSilentMode => '靜音模式';

  @override
  String profilePlayFailed(Object ringtoneName) {
    return '播放失敗: $ringtoneName';
  }

  @override
  String profilePlaying(Object ringtoneName) {
    return '正在播放: $ringtoneName';
  }

  @override
  String get profileStop => '停止';

  @override
  String get profileSelectRingtone => '選擇鈴聲';

  @override
  String get profileLoadingRingtones => '載入鈴聲中...';

  @override
  String get profileNoRingtonesFound => '未找到鈴聲';

  @override
  String mainMessagesWithCount(int count) {
    return '訊息($count)';
  }

  @override
  String get storyViewers => '瀏覽者';

  @override
  String get storyNoViewers => '暫無瀏覽';

  @override
  String get storyReplyToStory => '回覆狀態...';

  @override
  String get commonCopiedToClipboard => '已複製到剪貼板';

  @override
  String get commonMore => '更多';

  @override
  String get commonTranslating => '翻譯中...';

  @override
  String commonTranslatedFrom(String language) {
    return '翻譯自$language';
  }

  @override
  String get commonTranslation => '翻譯';

  @override
  String get commonTranslationFailed => '翻譯失敗';

  @override
  String get commonAllRead => '全部已讀';

  @override
  String commonReadCount(Object count) {
    return '$count人已讀';
  }

  @override
  String get commonYouRecalledMessage => '你撤回了一條訊息';

  @override
  String get commonMessageRecalled => '對方撤回了一條訊息';

  @override
  String get commonReEdit => '重新編輯';

  @override
  String get commonWalletArea => '錢包功能區域';

  @override
  String get callIncomingCall => '來電';

  @override
  String get callMissedCall => '未接來電';

  @override
  String get groupRemoveAdmin => '取消管理員';

  @override
  String get chatSelectCurrency => '選擇幣種';

  @override
  String get chatSelectEmoji => '選擇表情';

  @override
  String get chatSelectRedPacketCover => '選擇封面';

  @override
  String get groupSetAsAdmin => '設為管理員';

  @override
  String get chatVideoPlaybackFailed => '影片播放失敗';

  @override
  String get groupViewProfile => '查看資料';

  @override
  String get favoriteAddLinkComingSoon => '新增連結功能即將推出';

  @override
  String get favoriteNewNoteComingSoon => '新建筆記功能即將推出';

  @override
  String get qrcodeSaveFeatureComingSoon => '儲存功能即將推出';

  @override
  String get qrcodeShareFeatureComingSoon => '分享功能即將推出';

  @override
  String qrcodeProcessFailed(String error) {
    return '處理QR 碼失敗: $error';
  }

  @override
  String get securityDeviceIdRequired => '需要裝置 ID';

  @override
  String securityVerificationStartFailed(String error) {
    return '啟動驗證失敗: $error';
  }

  @override
  String get securityVerificationFailed => '驗證失敗';

  @override
  String securityVerificationFailedWithReason(String reason) {
    return '驗證失敗: $reason';
  }

  @override
  String get securityEmojiMismatchRejected => '驗證被拒絕 - 表情不匹配';

  @override
  String get securityWaitingForDeviceAccept => '等待另一臺裝置接受...';

  @override
  String get securityVerifyDevice => '驗證此裝置';

  @override
  String get securityConfirmEmojiMatch => '確認以下表情符號在兩臺裝置上以相同順序顯示';

  @override
  String get securityEmojiDontMatch => '不匹配';

  @override
  String get securityEmojiMatch => '匹配';

  @override
  String get securityWaitingForDeviceConfirm => '等待另一臺裝置確認...';

  @override
  String get securityVerificationSuccess => '驗證成功！';

  @override
  String get securityDeviceVerifiedTrusted => '此裝置已驗證並可信任。';

  @override
  String get securityCompareEmoji => '比較兩臺裝置上的表情符號';

  @override
  String get securityCompareNumbers => '比較兩臺裝置上的數字';

  @override
  String get commonTryAgain => '重試';

  @override
  String get commonDone => '完成';

  @override
  String get chatExportTitle => '匯出聊天記錄';

  @override
  String get chatExportSuccess => '匯出成功';

  @override
  String chatExportFailed(String error) {
    return '匯出失敗: $error';
  }

  @override
  String get chatExportFormat => '匯出格式';

  @override
  String get chatExportHtmlDesc => '可在任何瀏覽器中開啟的精美排版';

  @override
  String get chatExportJsonDesc => '機器可讀的結構化資料格式';

  @override
  String get chatExportDateRange => '日期範圍';

  @override
  String get chatExportAll => '全部訊息';

  @override
  String get chatExportLastWeek => '最近7天';

  @override
  String get chatExportLastMonth => '最近一個月';

  @override
  String get chatExportLast3Months => '最近三個月';

  @override
  String get chatExportMessageCount => '待匯出訊息';

  @override
  String get chatExportButton => '匯出並分享';

  @override
  String get chatMediaGallery => '媒體檔案';

  @override
  String get chatExportHistory => '匯出聊天記錄';

  @override
  String get pdfLoadFailed => '載入 PDF 失敗';

  @override
  String pdfPageIndicator(int current, int total) {
    return '$current / $total';
  }

  @override
  String get mediaAll => '全部';

  @override
  String get mediaImages => '圖片';

  @override
  String get mediaVideos => '影片';

  @override
  String get mediaFiles => '檔案';

  @override
  String get mediaAudio => '音訊';

  @override
  String mediaItemsCount(int count) {
    return '$count 項';
  }

  @override
  String get mediaNoMediaFound => '暫無媒體檔案';

  @override
  String get spacesTitle => '社區';

  @override
  String get spacesCreate => '建立社區';

  @override
  String get spacesJoined => '已加入';

  @override
  String get spacesDiscover => '發現';

  @override
  String get spacesNoJoined => '還沒有加入任何社區';

  @override
  String get spacesExplore => '探索社區';

  @override
  String get spacesNoPublic => '沒有找到公共社區';

  @override
  String get spacesJoin => '加入';

  @override
  String get spacesSubSpaces => '子社區';

  @override
  String get spacesChannels => '頻道';

  @override
  String spacesMembersCount(int count) {
    return '$count 位成員';
  }

  @override
  String get spacesPublic => '公開';

  @override
  String get spacesPrivate => '私密';

  @override
  String get spacesSuggested => '推薦';

  @override
  String spacesChannelsCount(int count) {
    return '$count 個頻道';
  }

  @override
  String get callInCallChat => '通話中聊天';

  @override
  String callMessagesCount(int count) {
    return '$count 條訊息';
  }

  @override
  String get callNoMessagesYet => '暫無訊息\n傳送一條訊息開始聊天';

  @override
  String get callTypeMessage => '輸入訊息...';

  @override
  String get callYouSender => '我';

  @override
  String get callChatLabel => '聊天';

  @override
  String get chatEdited => '已編輯';

  @override
  String get chatEditHistory => '編輯歷史';

  @override
  String get chatOriginalMessage => '原始訊息';

  @override
  String chatEditedAt(String time) {
    return '編輯於 $time';
  }

  @override
  String get chatViewOnce => '閱後即焚';

  @override
  String get chatViewOncePhoto => '閱後即焚照片';

  @override
  String get chatViewOnceVideo => '閱後即焚影片';

  @override
  String get chatViewOnceViewed => '已查看';

  @override
  String get chatViewOnceExpired => '已過期';

  @override
  String get chatViewOnceTap => '點按查看';

  @override
  String get chatAutoFaceBlur => '傳送照片模糊人臉';

  @override
  String get chatAutoFaceBlurDesc => '傳送照片時自動模糊人臉';

  @override
  String get threadReplyInThread => '在討論串中回覆';

  @override
  String threadReplies(int count) {
    return '$count 條回覆';
  }

  @override
  String get threadReply => '1 條回覆';

  @override
  String threadLatestReply(String preview) {
    return '最新: $preview';
  }

  @override
  String get threadTitle => '訊息討論串';

  @override
  String get threadReplyPlaceholder => '在討論串中回覆...';

  @override
  String threadParticipants(int count) {
    return '$count 位參與者';
  }

  @override
  String get voiceRoomTitle => '語音聊天室';

  @override
  String get voiceRoomCreate => '建立語音房間';

  @override
  String get voiceRoomJoin => '加入';

  @override
  String get voiceRoomLeave => '離開';

  @override
  String get voiceRoomEnd => '結束房間';

  @override
  String get voiceRoomRaiseHand => '舉手';

  @override
  String get voiceRoomLowerHand => '放下手';

  @override
  String get voiceRoomMute => '靜音';

  @override
  String get voiceRoomUnmute => '取消靜音';

  @override
  String get voiceRoomHost => '主持人';

  @override
  String get voiceRoomSpeakers => '發言者';

  @override
  String get voiceRoomListeners => '聽眾';

  @override
  String get voiceRoomLive => '直播中';

  @override
  String get voiceRoomEnded => '已結束';

  @override
  String get voiceRoomScheduled => '已預約';

  @override
  String get voiceRoomApprove => '批准發言';

  @override
  String get voiceRoomDemote => '移至聽眾';

  @override
  String voiceRoomHandRaised(String name) {
    return '$name 舉手了';
  }

  @override
  String get voiceRoomName => '房間名稱';

  @override
  String get voiceRoomTopic => '話題（可選）';

  @override
  String get voiceRoomNoActive => '暫無活躍的語音房間';

  @override
  String get voiceRoomConnecting => '連接中...';

  @override
  String get usernameTitle => '使用者名稱';

  @override
  String get usernameSet => '設定使用者名稱';

  @override
  String get usernameChange => '修改使用者名稱';

  @override
  String get usernamePlaceholder => '輸入使用者名稱';

  @override
  String get usernameAvailable => '使用者名稱可用';

  @override
  String get usernameUnavailable => '使用者名稱已被佔用';

  @override
  String get usernameInvalid => '3-30個字元，小寫字母、數字、下劃線，必須以字母開頭';

  @override
  String get usernameReserved => '此使用者名稱為保留名稱';

  @override
  String get usernameSaved => '使用者名稱已儲存';

  @override
  String get usernameSearchHint => '通過 @使用者名稱 搜尋';

  @override
  String get ensName => 'ENS 域名';

  @override
  String get ensLinked => '已關聯 ENS';

  @override
  String get ensResolving => '正在解析 ENS...';

  @override
  String get ensNotFound => '未找到 ENS 域名';

  @override
  String get tokenGateTitle => '代幣門控';

  @override
  String get tokenGateEnable => '啟用代幣門控';

  @override
  String get tokenGateDisable => '停用代幣門控';

  @override
  String get tokenGateAddRule => '新增規則';

  @override
  String get tokenGateRemoveRule => '刪除規則';

  @override
  String get tokenGateContractAddress => '合約地址';

  @override
  String get tokenGateMinBalance => '最低餘額';

  @override
  String get tokenGateTokenId => '代幣 ID（ERC-1155）';

  @override
  String get tokenGateChainId => '鏈 ID';

  @override
  String get tokenGateVerifying => '正在驗證代幣持有...';

  @override
  String get tokenGateVerified => '驗證通過';

  @override
  String get tokenGateDenied => '您未滿足代幣要求';

  @override
  String get tokenGateOperatorAnd => '需滿足所有規則';

  @override
  String get tokenGateOperatorOr => '滿足任一規則即可';

  @override
  String get tokenGateRuleErc20 => 'ERC-20 代幣';

  @override
  String get tokenGateRuleErc721 => 'NFT (ERC-721)';

  @override
  String get tokenGateRuleErc1155 => '多代幣 (ERC-1155)';

  @override
  String get tokenGateRuleNative => '原生代幣';

  @override
  String get tokenGateSaved => '代幣門控已儲存';

  @override
  String get tokenGateEnableDescription => '要求成員持有指定代幣才能加入';

  @override
  String get tokenGateOperator => '規則邏輯';

  @override
  String get tokenGateRules => '規則列表';

  @override
  String get tokenGateSymbol => '代幣符號（可選）';

  @override
  String get tokenGateChain => '區塊鏈';

  @override
  String get tokenGateTokenStandard => '代幣標準';

  @override
  String get tokenGateDenialMessage => '拒絕訊息';

  @override
  String get tokenGateDenialMessageHint => '驗證失敗時顯示的訊息';

  @override
  String get tokenGateVerifyTitle => '代幣驗證';

  @override
  String get tokenGateVerifyPassed => '驗證通過';

  @override
  String get tokenGateVerifyFailed => '驗證未通過';

  @override
  String get tokenGateRetryVerify => '重新驗證';

  @override
  String get tokenGateRequired => '要求';

  @override
  String get tokenGateYourBalance => '你的餘額';

  @override
  String get tokenGateRulesActive => '條規則生效';

  @override
  String get tokenGateDisabled => '未啟用';

  @override
  String get ensNotBound => '未綁定';

  @override
  String get liveLocation => '實時位置';

  @override
  String get stopLiveLocation => '停止共享';

  @override
  String get startLiveLocation => '開始共享';

  @override
  String get selectDuration => '選擇共享時長';

  @override
  String get groupChatFiles => '聊天檔案';

  @override
  String get groupLinks => '連結';

  @override
  String get groupNoLinks => '暫無連結';

  @override
  String get chatBackground => '聊天背景';

  @override
  String get solidColors => '純色';

  @override
  String get gradients => '漸變';

  @override
  String get defaultBackground => '預設';

  @override
  String get settingsFontSizeSlider => '字體大小';

  @override
  String get autoDownload => '自動下載';

  @override
  String get images => '圖片';

  @override
  String get voice => '語音';

  @override
  String get video => '影片';

  @override
  String get files => '檔案';

  @override
  String get mobileData => '行動資料';

  @override
  String get roaming => '漫遊';

  @override
  String get storageManagement => '儲存空間';

  @override
  String get totalUsage => '總用量';

  @override
  String get cache => '快取';

  @override
  String get other => '其他';

  @override
  String get clearCache => '清理快取';

  @override
  String get cacheCleared => '快取已清除';

  @override
  String get clearCacheFailed => '清理快取失敗';

  @override
  String get confirmClearCache => '確認清理所有快取資料？';

  @override
  String get mapView => '地圖檢視';

  @override
  String liveLocationSharingCount(int count) {
    return '$count 人正在共享位置';
  }

  @override
  String get minutes15 => '15 分鐘';

  @override
  String get minutes30 => '30 分鐘';

  @override
  String get hour1 => '1 小時';

  @override
  String get hours8 => '8 小時';

  @override
  String get personalCard => '個人名片';

  @override
  String get downloadFailed => '下載失敗';

  @override
  String get locationExpired => '已過期';

  @override
  String secondsRemaining(int count) {
    return '$count秒';
  }

  @override
  String minutesRemaining(int count) {
    return '$count分鐘';
  }

  @override
  String hoursMinutesRemaining(int hours, int minutes) {
    return '$hours小時$minutes分鐘';
  }

  @override
  String get favoriteMessages => '收藏訊息';

  @override
  String get linksCopied => '連結已複製';

  @override
  String get noLinksFound => '未找到連結';

  @override
  String get roomStorageRanking => '房間儲存排行';

  @override
  String get downloadComplete => '下載完成';

  @override
  String get downloading => '下載中...';

  @override
  String get draftSaved => '草稿已儲存';

  @override
  String get voiceRecording => '語音錄製';

  @override
  String get searchLocation => '搜尋地點';

  @override
  String get tapToSearch => '點按搜尋';

  @override
  String get settingsThisDevice => '本裝置';

  @override
  String get settingsJustNow => '剛剛';

  @override
  String get settingsDeviceId => '裝置 ID';

  @override
  String get settingsStatus => '狀態';

  @override
  String get settingsLastActive => '最後活躍';

  @override
  String get settingsIpAddress => 'IP 地址';

  @override
  String get settingsRenameDevice => '重新命名裝置';

  @override
  String get settingsDeviceNameHint => '輸入裝置名稱';

  @override
  String get settingsDeviceRenamed => '裝置已重新命名';

  @override
  String get settingsRenameFailed => '重新命名失敗';

  @override
  String get settingsRemoteLogout => '遠端登出';

  @override
  String settingsRemoteLogoutConfirm(String deviceName) {
    return '確定要登出「$deviceName」嗎？此操作無法復原。';
  }

  @override
  String get settingsDeviceLoggedOut => '裝置已登出';

  @override
  String get settingsLogoutFailed => '登出失敗';

  @override
  String get settingsLogout => '登出';

  @override
  String get settingsVerifyIdentity => '驗證身分';

  @override
  String get settingsEnterPasswordToConfirm => '請輸入密碼以確認此操作。';

  @override
  String get scheduledSendTitle => '定時傳送';

  @override
  String get scheduledSendInOneHour => '1小時後';

  @override
  String get scheduledSendTonight => '今晚 (20:00)';

  @override
  String get scheduledSendTomorrowMorning => '明早 (9:00)';

  @override
  String get scheduledSendCustom => '自訂時間';

  @override
  String get scheduledMessageLabel => '定時傳送';

  @override
  String get scheduledMessageCancel => '取消定時傳送';

  @override
  String get chatLockTitle => '聊天鎖';

  @override
  String get chatLockEnable => '鎖定此聊天';

  @override
  String get chatLockDisable => '解鎖此聊天';

  @override
  String get chatLockDescription => '鎖定的聊天需要通過生物識別或 PIN 碼驗證才能開啟';

  @override
  String get chatLockVerifyTitle => '聊天已鎖定';

  @override
  String get chatLockVerifySubtitle => '驗證後訪問此聊天';

  @override
  String get chatLockVerifyFailed => '驗證失敗';

  @override
  String get chatLockEnabled => '聊天已鎖定';

  @override
  String get chatLockDisabled => '聊天已解鎖';

  @override
  String get chatLockPinTitle => '輸入 PIN 碼';

  @override
  String get chatLockPinSetTitle => '設定 PIN 碼';

  @override
  String get chatLockPinConfirmTitle => '確認 PIN 碼';

  @override
  String get chatLockPinMismatch => 'PIN 碼不一致';

  @override
  String get chatLockUseBiometric => '使用生物識別';

  @override
  String get chatLockUsePin => '使用 PIN 碼';

  @override
  String get mediaEditorUndo => '復原';

  @override
  String get mediaEditorRedo => '重做';

  @override
  String get mediaEditorCrop => '裁剪';

  @override
  String get mediaEditorFilter => '濾鏡';

  @override
  String get mediaEditorDraw => '塗鴉';

  @override
  String get mediaEditorText => '文字';

  @override
  String get aiAssistant => 'AI 助手';

  @override
  String get aiAssistantWelcome => '你好！我是 N42 AI 助手，有什麼可以幫你的嗎？';

  @override
  String get aiAssistantNotConfigured => 'AI 服務未配置';

  @override
  String get aiAssistantSettings => 'AI 設定';

  @override
  String get aiAssistantClearHistory => '清空對話歷史';

  @override
  String get aiAssistantClearHistoryConfirm => '確定清空所有 AI 對話歷史？';

  @override
  String get aiAssistantStopGenerating => '停止生成';

  @override
  String get aiAssistantModel => '模型';

  @override
  String get aiAssistantTemperature => '溫度';

  @override
  String get aiAssistantMaxTokens => '最大令牌數';

  @override
  String get aiAssistantContextWindow => '上下文窗口';

  @override
  String get aiAssistantServiceStatus => '服務狀態';

  @override
  String get aiAssistantAvailable => '可用';

  @override
  String get aiAssistantUnavailable => '不可用';

  @override
  String get aiSummarize => 'AI 總結';

  @override
  String aiSummarizeUnread(int count) {
    return 'AI 總結 $count 條未讀訊息';
  }

  @override
  String get aiSummarizeLoading => '正在總結...';

  @override
  String get aiSummarizeError => '總結失敗';

  @override
  String get aiRewrite => 'AI 改寫';

  @override
  String get aiRewriteFormal => '正式';

  @override
  String get aiRewriteCasual => '輕鬆';

  @override
  String get aiRewritePlayful => '俏皮';

  @override
  String get aiRewriteProfessional => '專業';

  @override
  String get aiRewriteAccept => '使用';

  @override
  String get aiRewriteCancel => '取消';

  @override
  String get aiRewriteLoading => '正在改寫...';

  @override
  String get aiLinkSummary => 'AI 摘要';

  @override
  String get aiLinkSummaryAnalyzing => '正在分析...';

  @override
  String get chatFolderManagement => '管理資料夾';

  @override
  String get chatFolderSystem => '系統資料夾';

  @override
  String get chatFolderCustom => '自訂資料夾';

  @override
  String get chatFolderEmpty => '暫無自訂資料夾';

  @override
  String get chatFolderCreate => '建立資料夾';

  @override
  String get chatFolderEdit => '編輯資料夾';

  @override
  String get chatFolderNameHint => '資料夾名稱';

  @override
  String get chatFolderAll => '全部';

  @override
  String get chatFolderUnread => '未讀';

  @override
  String get chatFolderPersonal => '私聊';

  @override
  String get chatFolderGroups => '群組';

  @override
  String get chatFolderChannels => '頻道';

  @override
  String get chatFolderMuted => '已靜音';

  @override
  String get storyAddMusic => '新增音樂';

  @override
  String get storyChangeMusic => '更換音樂';

  @override
  String get storyBackgroundMusic => '背景音樂';

  @override
  String get storyMusicPreview => '預覽 (最長15秒)';

  @override
  String get storyChooseFromDevice => '從裝置選擇';

  @override
  String get storyUseThisMusic => '使用此音樂';

  @override
  String get authPasskeyNotSupported => '此裝置不支援 Passkey';

  @override
  String get authPasskeyRegister => '註冊 Passkey';

  @override
  String get authPasskeyNoRegistered => '未註冊 Passkey';

  @override
  String get authPasskeyRegisterHint => '為目前帳號註冊 Passkey，獨立 Passkey 登入入口後續開放。';

  @override
  String get authPasskeyNameYours => '為 Passkey 命名';

  @override
  String get authPasskeyRegistered => 'Passkey 已儲存到目前帳號';

  @override
  String get authPasskeyDeleted => 'Passkey 已從目前帳號移除';

  @override
  String authPasskeyDeleteConfirm(String name) {
    return '刪除 Passkey \"$name\"？如需後續使用 Passkey 登入，需要重新註冊。';
  }

  @override
  String get momentVisibilityPublic => '公開';

  @override
  String get momentVisibilityPrivate => '私密';

  @override
  String get momentVisibilityPartial => '部分可見';

  @override
  String get momentVisibilityExcluded => '不給誰看';

  @override
  String momentUserMoments(String userName) {
    return '$userName的朋友圈';
  }

  @override
  String get momentForwardTo => '轉發給';

  @override
  String get momentForwardSuccess => '轉發成功';

  @override
  String get momentSelectFriends => '選擇好友';

  @override
  String get momentSelectTags => '按標籤選擇';

  @override
  String momentSelectedCount(int count) {
    return '已選擇 ($count)';
  }

  @override
  String get momentNoMomentsYet => '暫無動態';

  @override
  String get momentForwardMoment => '轉發動態';

  @override
  String get momentAddComment => '寫評論...';

  @override
  String momentForwardContent(String content) {
    return '[朋友圈] $content';
  }

  @override
  String get momentDeleteMoment => '刪除動態';

  @override
  String get momentDeleteConfirm => '確定要刪除這條動態嗎？';

  @override
  String get momentComment => '評論';

  @override
  String get momentWriteComment => '寫評論...';

  @override
  String get momentLike => '贊';

  @override
  String get momentUnlike => '取消';

  @override
  String get momentForward => '轉發';

  @override
  String get momentDelete => '刪除';

  @override
  String get momentReply => '回覆';

  @override
  String get momentMoment => '動態';

  @override
  String momentLikesCount(int count) {
    return '$count 個贊';
  }

  @override
  String momentCommentsCount(int count) {
    return '$count 條評論';
  }

  @override
  String get momentNoComments => '暫無評論';

  @override
  String get momentFailedToLoad => '圖片載入失敗';

  @override
  String momentReplyTo(String userName) {
    return '回覆 $userName...';
  }

  @override
  String get momentNoConversations => '暫無會話';

  @override
  String get momentJustNow => '剛剛';

  @override
  String momentMinutesAgo(int count) {
    return '$count分鐘前';
  }

  @override
  String momentHoursAgo(int count) {
    return '$count小時前';
  }

  @override
  String momentDaysAgo(int count) {
    return '$count天前';
  }

  @override
  String get chatGroupAnnouncementHint => '輸入群公告';

  @override
  String get chatGroupAnnouncementEmpty => '暫無群公告';

  @override
  String get chatEditNickname => '編輯群暱稱';

  @override
  String get chatNicknameHint => '輸入你在群裡的暱稱';

  @override
  String get contactAddPhoneHint => '輸入電話號碼';

  @override
  String get contactNotesHint => '新增聯絡人備忘';

  @override
  String get reportTitle => '投訴';

  @override
  String get reportReasonSpam => '垃圾訊息';

  @override
  String get reportReasonHarassment => '騷擾';

  @override
  String get reportReasonFraud => '欺詐';

  @override
  String get reportReasonOther => '其他';

  @override
  String get reportSubmitted => '投訴已提交';

  @override
  String get reportDescription => '補充說明（選填）';

  @override
  String get qrcodeSaved => 'QR 碼已儲存到相簿';

  @override
  String get chatSendRedPacketInChat => '請在聊天中傳送紅包';

  @override
  String get commonSaveFailed => '儲存失敗';

  @override
  String get reportSelectReason => '請選擇投訴原因';

  @override
  String get reportUnavailable => '登入後即可檢舉。';

  @override
  String get reportAccountChanged => '帳戶已切換。請重新開啟此檢舉頁面後傳送。';

  @override
  String get reportUnsupported => '此主伺服器不支援檢舉使用者。';

  @override
  String get reportRoomUnsupported => '此主伺服器不支援檢舉聊天室。';

  @override
  String get reportRateLimited => '檢舉過於頻繁，請稍後重試。';

  @override
  String get reportCouldNotSend => '無法傳送檢舉，請重試。';

  @override
  String get gameCenter => '遊戲中心';

  @override
  String get gameHighScore => '最高分';

  @override
  String get gameScore => '分數';

  @override
  String get gameOver => '遊戲結束';

  @override
  String get gamePlayAgain => '再來一局';

  @override
  String get gameLeaderboard => '排行榜';

  @override
  String get gamePause => '暫停';

  @override
  String get gameResume => '點按繼續';

  @override
  String get gameConfirmExit => '確定退出遊戲？';

  @override
  String get gameNoScores => '暫無記錄';

  @override
  String get game2048 => '2048';

  @override
  String get game2048Desc => '合併數字到 2048';

  @override
  String get gameBlockDrop => '方塊消除';

  @override
  String get gameBlockDropDesc => '消除方塊行';

  @override
  String get gameMinesweeper => '掃雷';

  @override
  String get gameMinesweeperDesc => '找出所有安全格';

  @override
  String get gameMatch3 => '消消樂';

  @override
  String get gameMatch3Desc => '連接3個以上寶石';

  @override
  String get gameMinesweeperEasy => '初級';

  @override
  String get gameMinesweeperMedium => '中級';

  @override
  String get gameMinesLeft => '剩餘雷數';

  @override
  String get gameTimeLeft => '時間';

  @override
  String get gameLevel => '等級';

  @override
  String get gameNext => '下一個';

  @override
  String get gameBestTime => '最佳用時';

  @override
  String get gameNewRecord => '新紀錄！';

  @override
  String get gameLines => '行數';

  @override
  String get storyMyStory => '我的動態';

  @override
  String get storageSmartCleanup => '智慧清理';

  @override
  String get storageOldMediaFiles => '舊媒體檔案';

  @override
  String get storageLargeFiles => '大檔案';

  @override
  String get storageAppCache => '應用快取';

  @override
  String get storageSettings => '儲存設定';

  @override
  String get storageAutoCleanup => '自動清理';

  @override
  String storageAutoCleanupDesc(int days) {
    return '自動清理 $days 天以上未訪問的檔案';
  }

  @override
  String get storageCleanupPeriod => '清理週期';

  @override
  String get storagePreserveThumbnails => '保留縮略圖';

  @override
  String get storagePreserveThumbnailsDesc => '清理時保留圖片縮略圖';

  @override
  String get storageWarningHigh => '儲存空間用量較高，建議清理舊檔案。';

  @override
  String get storageWarningCritical => '儲存空間嚴重不足，請立即清理。';

  @override
  String storageFreed(String size, int count) {
    return '已釋放 $size（$count 個檔案）';
  }

  @override
  String storageDays(int days) {
    return '$days 天';
  }

  @override
  String storageViewAllRooms(int count) {
    return '查看全部 $count 個房間';
  }

  @override
  String get storageNoFiles => '暫無檔案';

  @override
  String get storageFilePinned => '已保留';

  @override
  String storageDeleteSelected(int count) {
    return '刪除 $count 個選中檔案？檔案可從伺服器重新下載。';
  }

  @override
  String get backupRestore => '備份與恢復';

  @override
  String get backupCreate => '建立備份';

  @override
  String get backupCreateDesc => '備份設定和加密金鑰。訊息將在重新登入後從伺服器恢復。';

  @override
  String get backupIncludeKeys => '包含加密金鑰';

  @override
  String get backupIncludeKeysDesc => '讀取加密訊息所必需';

  @override
  String get backupPasswordProtect => '密碼保護';

  @override
  String get backupEnterPassword => '輸入備份密碼';

  @override
  String get backupHistory => '備份歷史';

  @override
  String get backupNoBackups => '暫無備份';

  @override
  String get backupRestore2 => '恢復';

  @override
  String get backupDelete => '刪除';

  @override
  String get backupDeleteConfirm => '確定刪除此備份？此操作不可復原。';

  @override
  String get backupRestoreFromFile => '從檔案恢復';

  @override
  String get backupRestoreFromFileDesc => '匯入來自其他裝置或之前備份的 .n42backup 檔案。';

  @override
  String get backupChooseFile => '選擇備份檔案';

  @override
  String get backupRestoring => '恢復中...';

  @override
  String backupCreated(int rooms, int messages) {
    return '備份已建立：$rooms 個房間，$messages 條訊息';
  }

  @override
  String backupRestored(int settings, int rooms) {
    return '已恢復 $settings 項設定（來自 $rooms 個房間）';
  }

  @override
  String backupFailed(String error) {
    return '備份失敗：$error';
  }

  @override
  String get backupPasswordRequired => '此備份需要密碼';

  @override
  String get blocGroupNotFound => '群組未找到';

  @override
  String blocGroupMembersInvited(int count) {
    return '已邀請$count位成員';
  }

  @override
  String get blocGroupMemberRemoved => '成員已移除';

  @override
  String get blocGroupAdminRemoved => '已取消管理員';

  @override
  String get blocGroupLeft => '已退出群聊';

  @override
  String get blocGroupDisbanded => '群聊已解散';

  @override
  String get blocGroupJoined => '已加入群聊';

  @override
  String get blocGroupInviteDeclined => '已拒絕邀請';

  @override
  String get blocGroupTokenGateUpdated => 'Token 門檻已更新';

  @override
  String get blocTransferProcessing => '轉帳處理中...';

  @override
  String get blocTransferCancelled => '轉帳已取消';

  @override
  String get blocTransferFailed => '轉帳失敗';

  @override
  String get blocPaymentProcessing => '支付處理中...';

  @override
  String get blocPaymentFailed => '支付失敗';

  @override
  String get groupMaxMembers => '群人數上限';

  @override
  String get groupMaxMembersUnlimited => '不限';

  @override
  String get groupMaxMembersHint => '輸入上限（留空表示不限）';

  @override
  String get groupMaxMembersUpdated => '群人數上限已更新';

  @override
  String get groupFull => '群已滿員';

  @override
  String get groupChannels => '話題頻道';

  @override
  String get groupChannelsEmpty => '暫無話題頻道';

  @override
  String get groupChannelsCount => '個頻道';

  @override
  String get groupChannelCreate => '新建頻道';

  @override
  String get groupChannelName => '頻道名稱';

  @override
  String get groupChannelTopic => '頻道話題（可選）';

  @override
  String get groupChannelDelete => '刪除頻道';

  @override
  String get groupChannelDeleteConfirm => '確認刪除此頻道？訊息不可恢復。';

  @override
  String get groupBotSettings => 'Bot 設定';

  @override
  String get groupBotEnabled => '啟用 Bot';

  @override
  String get groupBotWelcomeMessage => '歡迎語模板';

  @override
  String get groupBotWelcomeHint => '用 \'name\' 作為新成員名字佔位符';

  @override
  String get groupBotConfigUpdated => 'Bot 設定已更新';

  @override
  String get groupContentFilter => '關鍵詞過濾';

  @override
  String get groupContentFilterEnabled => '啟用關鍵詞過濾';

  @override
  String get groupContentFilterReplace => '替換為 ***';

  @override
  String get groupContentFilterHide => '隱藏訊息';

  @override
  String get groupContentFilterAddWord => '新增關鍵詞';

  @override
  String get groupContentFilterUpdated => '內容過濾設定已更新';

  @override
  String get chatSlashCommands => '指令';

  @override
  String get chatCommandPoll => '/poll — 建立投票';

  @override
  String get chatCommandAnnounce => '/announce — 發佈公告';

  @override
  String get chatCommandWelcome => '/welcome — 設定歡迎語';

  @override
  String get chatReportMessage => '檢舉';

  @override
  String get chatReportReason => '檢舉原因';

  @override
  String get chatReportSpam => '垃圾訊息';

  @override
  String get chatReportHarassment => '騷擾';

  @override
  String get chatReportInappropriate => '違規內容';

  @override
  String get chatReportOther => '其他';

  @override
  String get chatReportSuccess => '檢舉已提交';

  @override
  String get spacesName => '社區名稱';

  @override
  String get spacesNameHint => '例如：加密交易者';

  @override
  String get spacesNameRequired => '請輸入社區名稱';

  @override
  String get spacesDescription => '簡介';

  @override
  String get spacesDescriptionHint => '介紹一下這個社區';

  @override
  String get spacesType => '社區類型';

  @override
  String get spacesPublicDesc => '任何人均可發現並加入';

  @override
  String get spacesPrivateDesc => '僅受邀成員可加入';

  @override
  String get spacesNotFound => '社區不存在';

  @override
  String get spacesSearch => '搜尋社區...';

  @override
  String get spacesMembers => '成員';

  @override
  String get spacesNoChannels => '暫無頻道';

  @override
  String get spacesLeave => '退出社區';

  @override
  String spacesLeaveConfirm(String name) {
    return '確定要退出「$name」嗎？';
  }

  @override
  String get spacesDelete => '解散社區';

  @override
  String spacesDeleteConfirm(String name) {
    return '此操作將永久刪除「$name」及其所有頻道，且不可復原。';
  }

  @override
  String get spacesCreateChannel => '建立頻道';

  @override
  String get spacesChannelName => '頻道名稱';

  @override
  String get spacesChannelTopic => '話題（可選）';

  @override
  String get spacesDeleteChannel => '刪除頻道';

  @override
  String spacesDeleteChannelConfirm(String name) {
    return '確定要刪除頻道「#$name」嗎？';
  }

  @override
  String get spacesEditName => '修改名稱';

  @override
  String get spacesEditDescription => '修改簡介';

  @override
  String spacesViewAllMembers(int count) {
    return '查看全部 $count 位成員';
  }

  @override
  String spacesKickMemberTitle(String name) {
    return '踢出 $name';
  }

  @override
  String spacesBanMemberTitle(String name) {
    return '封禁 $name';
  }

  @override
  String get spacesPromoteAdmin => '設為管理員';

  @override
  String get spacesDemoteAdmin => '撤銷管理員';

  @override
  String get spacesInviteMember => '邀請成員';

  @override
  String get spacesInviteMemberUserId => '使用者 ID（如 @user:server.com）';

  @override
  String get spacesSave => '儲存';

  @override
  String get settingsScreenshotProtection => '截圖防護';

  @override
  String get settingsScreenshotProtectionDesc => '防止截圖和螢幕錄製';

  @override
  String get chatSelfDestructTimer => '閱後即焚';

  @override
  String get chatTimerPickerTitle => '設定閱後即焚時間';

  @override
  String get chatTimerOff => '關閉';

  @override
  String get onChainNotificationsTitle => '鏈上事件';

  @override
  String get onChainMarkAllRead => '全部已讀';

  @override
  String get onChainNoNotifications => '暫無鏈上事件';

  @override
  String get onChainNoNotificationsDesc => '來自訂閱頻道的事件通知將在此顯示';

  @override
  String get onChainViewDetails => '查看詳情';

  @override
  String get chatCommandHelp => '/help — 查看所有命令';

  @override
  String get chatCommandPrice => '/price — 查詢代幣價格';

  @override
  String get chatCommandBalance => '/balance — 查看錢包餘額';

  @override
  String get chatCommandChains => '/chains — 查看 236+ 條支援鏈';

  @override
  String get chatMiniApps => '應用';

  @override
  String get miniAppMarketTitle => '小程式';

  @override
  String get miniAppCategoryAll => '全部';

  @override
  String get miniAppSearch => '搜尋應用...';

  @override
  String get miniAppFeatured => '精選';

  @override
  String get miniAppAllApps => '全部應用';

  @override
  String get miniAppNoResults => '未找到應用';

  @override
  String get slideToPayLabel => '→→→  滑動確認';

  @override
  String get slideToPayConfirming => '確認中...';

  @override
  String get redPacketBestLuck => '最佳手氣';

  @override
  String get redPacketBestLuckCongrats => '最佳手氣！你搶到了最多！';

  @override
  String redPacketStats(int claimed, int total) {
    return '$claimed / $total 個已領取';
  }

  @override
  String get redPacketStatsTotal => '共計';

  @override
  String redPacketGrabbedViral(String amount, String token) {
    return '🧧 搶到了紅包 • $amount $token';
  }

  @override
  String get web3SearchHint => '@matrix:id  •  0x 錢包地址  •  name.eth';

  @override
  String get web3SearchPlaceholder => '搜尋 ID、錢包地址或 ENS...';

  @override
  String get web3WalletAddress => '錢包地址';

  @override
  String get web3AddressCopied => '地址已複製';

  @override
  String get web3Copy => '複製';

  @override
  String get web3SendMessage => '發訊息';

  @override
  String get web3SendToWallet => '傳送到錢包';

  @override
  String get web3WalletOnlyHint => '該地址尚無 N42 帳號。對方加入後訊息將自動送達。';

  @override
  String get web3NftAvatar => 'NFT 頭像';

  @override
  String get web3ResolveFailed => '身分解析失敗';

  @override
  String web3EnsNotFound(String name) {
    return 'ENS 名稱“$name”未找到';
  }

  @override
  String get web3NoN42AccountTitle => '無 N42 帳號';

  @override
  String get web3NoN42AccountDesc => '該錢包地址尚無 N42 帳號。您可以分享 N42 邀請連結邀請對方加入。';

  @override
  String get web3ShareInvite => '分享邀請';

  @override
  String get nftPickerTitle => '選擇 NFT 頭像';

  @override
  String get nftPickerTabPopular => '熱門';

  @override
  String get nftPickerTabCustom => '自訂';

  @override
  String get nftPickerChain => '鏈';

  @override
  String get nftPickerContract => '合約地址';

  @override
  String get nftPickerTokenId => '代幣 ID';

  @override
  String get nftPickerVerifyOwnership => '驗證所有權並預覽';

  @override
  String get nftPickerUseAsAvatar => '用作頭像';

  @override
  String get nftPickerPreview => '預覽';

  @override
  String get nftPickerNotOwned => '您不擁有這個 NFT';

  @override
  String get nftPickerInvalidTokenId => '無效的 Token ID';

  @override
  String get nftPickerEnterBoth => '請輸入合約地址和 Token ID';

  @override
  String get nftPickerInfoTitle => 'NFT 頭像 — 鏈上身分驗證';

  @override
  String get nftPickerInfoDesc =>
      '綁定您持有的 NFT 作為頭像。任何人均可在鏈上驗證歸屬權。在 N42 全應用中以金色邊框標識。';

  @override
  String get nftPickerPopularCollections => '熱門 NFT 項目';

  @override
  String get nftPickerWalletHint => '連接 N42 錢包，自動發現您在 236+ 條鏈上持有的 NFT。';

  @override
  String get profileBindNftAvatar => '綁定 NFT 頭像';

  @override
  String get profileChangeAvatar => '更換頭像';

  @override
  String get groupTopics => '群話題';

  @override
  String get groupTopicsEmpty => '暫無話題';

  @override
  String get syncInProgress => '正在同步歷史訊息...';

  @override
  String get recoveryKeyReminderTitle => '保護您的訊息';

  @override
  String get recoveryKeyReminderDesc => '建立恢復金鑰以在多裝置上安全同步加密訊息';

  @override
  String get recoveryKeySetupNow => '立即設定';

  @override
  String get recoveryKeyRemindLater => '稍後提醒';

  @override
  String get channelReadOnly => '僅管理員可在此頻道發言';

  @override
  String get channelSubscribers => '訂閱者';

  @override
  String get channelVerified => '已認證頻道';

  @override
  String get redPacketHistory => '紅包記錄';

  @override
  String get redPacketSent => '已發出';

  @override
  String get redPacketReceived => '已收到';

  @override
  String get redPacketExpired => '已過期';

  @override
  String get redPacketClaimed => '已領取';

  @override
  String get redPacketInsufficientBalance => '餘額不足';

  @override
  String selfDestructCountdown(String time) {
    return '$time 後銷燬';
  }

  @override
  String get messageDestroyed => '訊息已銷燬';

  @override
  String miniAppPermissionDenied(String permission) {
    return '權限不足：$permission';
  }

  @override
  String get aiSuggestionGasFee => '什麼是 Gas 費？';

  @override
  String get aiSuggestionDefi => 'DeFi 入門';

  @override
  String get aiSuggestionSecurity => '如何檢查合約安全';

  @override
  String get aiSuggestionBridge => '跨鏈橋接';

  @override
  String get channelDiscoverTitle => '發現頻道';

  @override
  String get channelDiscoverSearch => '搜尋頻道...';

  @override
  String get channelJoin => '加入';

  @override
  String get channelJoined => '已加入';

  @override
  String get channelCategory => '分類';

  @override
  String slowModeCooldown(int seconds) {
    return '慢速模式：請等待 $seconds 秒';
  }

  @override
  String get addressCopyAction => '複製地址';

  @override
  String get addressSendMessage => '發訊息';

  @override
  String get addressViewProfile => '查看資料';

  @override
  String get sendToAddress => '通過錢包地址發訊息';

  @override
  String get blocAuthSendVerificationCodeFailed => '傳送驗證碼失敗';

  @override
  String get blocAuthServerNoEmailPasswordReset => '該伺服器不支援通過電子郵件重置密碼';

  @override
  String get blocAuthResetPasswordFailed => '重置密碼失敗';

  @override
  String get blocAuthChangePasswordFailed => '修改密碼失敗';

  @override
  String get blocAuthOldPasswordWrong => '原密碼錯誤';

  @override
  String get blocAuthLoginCancelled => '登入已取消';

  @override
  String get blocAuthGoogleLoginFailed => 'Google 登入失敗';

  @override
  String get blocAuthAppleLoginFailed => 'Apple 登入失敗';

  @override
  String get blocAuthSsoLoginFailed => 'SSO 登入失敗';

  @override
  String get blocAuthFacebookLoginFailed => 'Facebook 登入失敗';

  @override
  String get blocAuthTwitterLoginFailed => 'Twitter 登入失敗';

  @override
  String get blocAuthWeChatLoginFailed => '微信登入失敗';

  @override
  String get blocAuthWeChatNotConfigured => '微信登入未配置';

  @override
  String get blocAuthWeChatNotInstalled => '請先安裝微信';

  @override
  String get blocAuthPasswordWrong => '密碼錯誤';

  @override
  String get blocAuthEmailAlreadyBound => '該電子郵件已被其他帳號綁定';

  @override
  String get blocAuthChangeEmailFailed => '修改電子郵件失敗';

  @override
  String get blocAuthVerificationCodeInvalid => '驗證碼錯誤或已過期';

  @override
  String get blocAuthSessionExpired => '會話已失效，請重新登入';

  @override
  String get blocAuthSessionIncomplete => '會話資料不完整，請重新登入';

  @override
  String get chatReadingMode => '閱讀模式';

  @override
  String get groupPoints => '積分';

  @override
  String get settingsPrivacySecurity => '隱私與安全';

  @override
  String get settingsSystemAccounts => '系統與帳號';

  @override
  String get settingsNotificationPrivacy => '通知隱私';

  @override
  String get settingsSenderOnly => '僅顯示傳送者';

  @override
  String get settingsHiddenNotification => '隱藏傳送者和訊息';

  @override
  String get settingsSmartFilter => '智慧篩選';

  @override
  String get settingsEmailVerificationSent => '驗證郵件已傳送';

  @override
  String get settingsEmailLinkInstructions => '請開啟郵件中的驗證連結，然後返回此處確認。';

  @override
  String get settingsSendVerificationEmail => '傳送驗證郵件';

  @override
  String get chatLogoutKeyWarning => '登出前請備份加密金鑰，否則可能無法再讀取加密訊息。';

  @override
  String get settingsBiometricUnavailable =>
      '生物識別暫不可用，請檢查系統設定中的臉部或指紋登入及應用程式權限。';

  @override
  String get chatEncryptionNotReady => '安全連線尚未就緒，訊息未傳送。請雙方檢查網路和裝置驗證後重試。';

  @override
  String get contactRequestPending => '等待對方接受';

  @override
  String get chatFriendRequestPending => '好友關係尚未確認，請到「聯絡人 → 新的朋友」查看並處理申請後再傳送。';

  @override
  String contactPhotoCount(int count) {
    return '$count張照片';
  }

  @override
  String get videoPublish => '發佈影片';

  @override
  String get videoGoLive => '發起直播';

  @override
  String get videoSelect => '選擇影片';

  @override
  String get videoLiveUnavailable => '目前無法發起直播';

  @override
  String get qrcodeAlbum => '相簿';

  @override
  String get settingsSwitchAccount => '切換帳號';

  @override
  String get chatFilterUnread => '未讀';

  @override
  String get chatFilterEmpty => '此分類暫無對話';

  @override
  String get accountAdd => '加入帳號';

  @override
  String get accountCurrent => '目前帳號';

  @override
  String get accountSwitching => '正在切換帳號…';

  @override
  String get accountSwitchFailed => '切換失敗，請重試，或加入該帳號重新登入。';

  @override
  String get accountSessionsHint => '在此切換帳號，各帳號的訊息與安全工作階段獨立保留。';

  @override
  String get accountNoSaved => '尚無已儲存的帳號';

  @override
  String get contactRequestSent => '申請已傳送';

  @override
  String get contactRequestsIncoming => '收到的申請';

  @override
  String get contactRequestsOutgoing => '發出的申請';

  @override
  String get contactRequestHint => '申請通過後即可聊天與通話。';

  @override
  String get callReturnToCall => '返回通話';

  @override
  String get chatMessageSending => '傳送中';

  @override
  String get chatMessageSent => '已傳送';

  @override
  String get chatMessageDelivered => '已送達';

  @override
  String get chatMessageRead => '已讀';

  @override
  String get chatMessageFailed => '未傳送，點一下重試。';

  @override
  String get chatMessageUnavailable => '此裝置暫時無法讀取這則訊息，點一下查看復原選項。';

  @override
  String get contactStarredFriends => '星標朋友';

  @override
  String get chatRecipientKeysMissing =>
      '對方暫無可用的加密會話。請對方登入並開啟應用程式後重試。日常換號請使用「切換帳號」，不要登出。';

  @override
  String get chatSwitchForMessaging =>
      '需要換號？請選擇「切換帳號」以保留訊息和安全會話。登出會撤銷此裝置，可能導致收到的加密訊息無法讀取。';

  @override
  String get aiServiceUnavailable => 'AI 總結服務暫不可用，請待服務恢復存取後重試。';

  @override
  String aiSummarizeMessages(int count) {
    return '總結最近 $count 則訊息';
  }

  @override
  String groupMembershipSummary(int joined, int invited) {
    return '$joined 人已加入 · $invited 人待接受';
  }

  @override
  String contactPendingCount(int count) {
    return '$count 則待處理申請';
  }

  @override
  String get chatDraftLabel => '草稿';

  @override
  String get contactIndexLabel => '聯絡人索引';

  @override
  String get transferAssetUnavailable => '支付資產無法使用';

  @override
  String get transferPaymentRequestUnavailable => '收款請求無法使用';

  @override
  String get chatCatchUp => '群聊追趕';

  @override
  String get chatCatchUpMentions => '提及我的';

  @override
  String get chatCatchUpReplies => '回覆我的';

  @override
  String get chatCatchUpPinned => '置頂訊息';

  @override
  String get chatCatchUpScope => '提及和回覆僅篩選已載入訊息，包含已讀訊息。載入更早訊息可尋找更早的回覆。';

  @override
  String get chatCatchUpLoadMore => '載入更早訊息';

  @override
  String get chatActionPreview => '確認日曆建議';

  @override
  String get chatActionPrivacy => '確認後，僅將下方標題和時間交給日曆應用程式。請核對時區。日曆帳戶可能同步此行程。';

  @override
  String get chatActionTitle => '聊天行程';

  @override
  String get chatActionSuggestion => '日曆建議';

  @override
  String get chatUnreadAttention => '未讀提及與回覆';

  @override
  String get chatScanAgain => '重新掃描';

  @override
  String get chatUnreadScope => '依伺服器順序掃描至已讀標記。開啟會話即可閱讀，重新整理可再次掃描。';

  @override
  String get chatScanIncomplete => '尚未完整：歷史、解密或已讀標記無法使用，請同步後重試。';

  @override
  String get chatHistoryShare => '補發選定歷史';

  @override
  String get chatHistoryExplanation =>
      '僅管理員可用。選擇一般文字與已入群成員的現有加密私聊。補發會在群內留下可見稽核訊息。';

  @override
  String get chatHistoryEnable => '啟用補發';

  @override
  String get chatHistoryDisable => '停用補發';

  @override
  String get chatHistoryPolicy => '群歷史補發原則';

  @override
  String get chatHistoryPolicyDetail =>
      '僅管理員可補發。啟用時也將群歷史可見性限制為入群之後。請設定下方文字訊息限制並確認。';

  @override
  String get chatHistoryPolicySaved => '原則已儲存';

  @override
  String get chatHistoryRecipient => '接收人的加密私聊';

  @override
  String get chatHistoryReview => '預覽選定訊息';

  @override
  String get chatHistoryMessages => '則訊息';

  @override
  String get chatHistoryConfirmDetail =>
      '請確認接收人、每則文字與時間後再補發。失敗或結果未知時內容可能已送出，請先核對結果。';

  @override
  String get chatHistoryCompleted => '選定歷史已送出，群內稽核已確認';

  @override
  String get chatHistoryPending => '待核對：請先核對，再確認繼續。傳送結果未知的內容不會重發。';

  @override
  String get chatHistoryReconcile => '核對傳送結果';

  @override
  String get chatHistoryFailed =>
      '無法完成。請檢查管理員權限、群原則、加密、接收人成員身分及選定內容。若已開始傳送，請核對結果。';

  @override
  String get chatDeviceActions => '裝置端操作';

  @override
  String get chatDeviceActionsReview =>
      '確認後，僅將此訊息交給系統的裝置端操作建議。選擇建議可開啟日曆、提醒事項或地圖。';

  @override
  String get chatHistoryMaxMessages => '訊息上限（1–50）';

  @override
  String get chatHistoryMaxHours => '回溯小時數（1–720）';

  @override
  String get chatNotifyAll => '所有訊息';

  @override
  String get chatNotifyAllDescription => '此聊天中的每則新訊息都通知';

  @override
  String get chatNotifyMentions => '僅提及我';

  @override
  String get chatNotifyMentionsDescription => '僅在有人提及你或使用 @room 時通知';

  @override
  String get chatNotifyMutedDescription => '在所有裝置上關閉此聊天的通知';

  @override
  String get scheduledMessagesTitle => '排程訊息';

  @override
  String get scheduledMessagesEmpty => '尚無排程訊息';

  @override
  String get scheduledMessagesHint => '長按傳送、照片、檔案、GIF 或貼圖，即可設定排程傳送。';

  @override
  String get scheduledMessageCancelled => '已取消排程訊息';

  @override
  String scheduledMessageCreatedAt(String time) {
    return '建立於 $time';
  }

  @override
  String get scheduledDeliveryUnconfirmed => '傳送結果尚未確認';

  @override
  String get scheduledRecoveryCopy => '儲存復原副本';

  @override
  String get scheduledRecoveryCopyHint =>
      '副本儲存在此裝置，不會變更或傳送訊息。預覽最多顯示 8,000 個字元。';

  @override
  String get scheduledRecoveryCopies => '復原副本';

  @override
  String get scheduledRecoveryReset => '重設損壞佇列';

  @override
  String get scheduledRecoveryResetHint =>
      '完整副本已儲存在此裝置。要重設此帳號的所有排程訊息嗎？部分訊息可能已傳送。副本和附件將保留，不會重新傳送任何訊息。';

  @override
  String get scheduledRecoveryExportHint =>
      '此檔案包含未加密的草稿文字和帳號資訊，不包含附件。請選擇可信任的儲存或分享位置。';

  @override
  String get scheduledRecoveryImport => '匯入復原副本';

  @override
  String get scheduledRecoveryImportHint =>
      '僅將預覽內容儲存為復原副本，不會排程或傳送訊息。檔案不含附件，檔案作者未經驗證。';

  @override
  String get scheduledRecoveryComposerHint =>
      '將文字附加到目前草稿以供檢查，不會傳送訊息。附件、提及和定時設定不會還原。請確認此訊息是否已送達。';

  @override
  String get backupRecoverLegacyArchive => '復原舊的本機歷史';

  @override
  String get backupLegacyArchiveWarning =>
      '這些歷史記錄的帳號歸屬未經驗證。請僅將屬於你的聊天室複製到下方帳號，原始記錄會保留。';

  @override
  String get backupOlderFiles => '舊備份檔案';

  @override
  String get backupOlderFilesWarning => '這些檔案可能屬於其他帳號。請選擇檔案，核對內容和帳號歸屬後再復原。';

  @override
  String get stickerImportTitle => '匯入貼圖包';

  @override
  String get stickerImportLinkHint => 'Matrix 貼圖包連結';

  @override
  String get stickerImportPreview => '預覽';

  @override
  String get stickerImportUnavailable => '此貼圖包無法使用，或你沒有存取權限。';

  @override
  String get stickerImportCopyNotice => '新增此貼圖包的私人副本。圖片和中繼資料不受端對端加密保護。';

  @override
  String get stickerImportFailed => '無法新增此貼圖包，請重試。';

  @override
  String get stickerImportAccountChanged => '帳號已變更或登入已失效，請重新開啟貼圖匯入。';

  @override
  String get stickerPackSourceRoom => '來源對話';

  @override
  String get stickerPackImages => '圖片';

  @override
  String get stickerPublishNotice =>
      '將此貼圖包發佈到所選群組。圖片和中繼資料不受端對端加密保護。可讀取群組狀態的人可能存取這些內容。';

  @override
  String get stickerPublishFailed => '無法確認發佈結果。請先檢查群組，再決定是否重試。';

  @override
  String get stickerPublishReceiptMissing => '已發佈，但連結未能儲存。離開此頁面前，請先分享或複製連結。';

  @override
  String get stickerSubscribe => '訂閱更新';

  @override
  String get stickerSubscribeNotice =>
      '持續接收貼圖包管理員後續的修改。圖片和中繼資料不受端對端加密保護。你可以稍後取消訂閱；此操作不會加入來源群組。';

  @override
  String get stickerSubscriptions => '貼圖訂閱';

  @override
  String get stickerUnsubscribe => '取消訂閱';

  @override
  String get stickerSubscriptionsEmpty => '尚無貼圖訂閱';

  @override
  String get chatAttachmentEvent => '活動';

  @override
  String get chatRecentMedia => '最近的照片和影片';

  @override
  String get chatRecentMediaLoadFailed => '無法載入最近的照片和影片';

  @override
  String get chatRecentMediaPermission => '需要照片存取權限才能顯示最近的照片和影片';

  @override
  String get chatRecentMediaEmpty => '沒有最近的照片或影片';

  @override
  String get chatRecentPhoto => '最近的照片';

  @override
  String get chatRecentVideo => '最近的影片';

  @override
  String get chatAttachmentTip => '打賞';

  @override
  String get chatAttachmentWhiteboard => '白板';

  @override
  String get chatAttachmentVideoNote => '影片留言';

  @override
  String get chatAttachmentCode => '程式碼';

  @override
  String get chatAttachmentShop => '商店';

  @override
  String chatSelectionLimit(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '最多選擇 $countString 項';
  }

  @override
  String scheduledSendTonightAt(String time) {
    return '今晚 ($time)';
  }

  @override
  String scheduledSendTomorrowMorningAt(String time) {
    return '明早 ($time)';
  }

  @override
  String get a11yScrollToBottom => '捲動到底部';

  @override
  String get ui3EnterMessageBeforeScheduling => '請先輸入訊息再排程傳送';

  @override
  String get ui3SendCode => '傳送程式碼';

  @override
  String get ui3CodeLanguage => '語言';

  @override
  String get ui3PasteCodeHere => '在此貼上程式碼';

  @override
  String ui3ReminderSetAt(String time) {
    return '已設定提醒 · $time';
  }

  @override
  String get ui3RedPacketCreateFailed => '紅包建立失敗';

  @override
  String get ui3SendTip => '打賞';

  @override
  String get ui3TokenLabel => '代幣';

  @override
  String get ui3NoteOptional => '備註（選填）';

  @override
  String ui3TipFailed(String error) {
    return '打賞失敗：$error';
  }

  @override
  String get ui3GiftNftTitle => '贈送 NFT';

  @override
  String get ui3TokenId => '代幣 ID';

  @override
  String ui3NftGiftFailed(String error) {
    return 'NFT 贈送失敗：$error';
  }

  @override
  String get ui3AiAgentSubtitle => '描述任務，開啟合適的小程式';

  @override
  String get ui3GiftNft => '贈送 NFT';

  @override
  String get ui3GiftNftSubtitle => '向此聯絡人傳送 NFT';

  @override
  String get ui3MiniAppUnavailable => '小程式無法使用';

  @override
  String ui3MediaItemsNotSent(int count) {
    return '$count 個所選媒體無法傳送';
  }

  @override
  String get ui3PhotosSubtitle => '以適合聊天的格式傳送相片和影片';

  @override
  String get ui3OriginalImages => '原圖';

  @override
  String get ui3OriginalImagesSubtitle => '以檔案形式傳送未壓縮的相片';

  @override
  String ui3ScheduledFileFor(String filename, String time) {
    return '已排程傳送 $filename：$time';
  }

  @override
  String ui3SendingOriginalImage(String filename) {
    return '正在傳送原圖：$filename';
  }

  @override
  String ui3ScheduledOriginalImage(String filename) {
    return '已排程傳送原圖：$filename';
  }

  @override
  String get ui3PaymentAlreadySent => '已付款';

  @override
  String get ui3PaymentProcessing => '付款處理中';

  @override
  String ui3ChainStatus(String status) {
    return '鏈上狀態：$status';
  }

  @override
  String get ui3NotChecked => '未檢查';

  @override
  String ui3ConfirmationsCount(int confirmations, int required) {
    return '已確認：$confirmations / $required 個區塊';
  }

  @override
  String get ui3CopyTxHash => '複製交易雜湊';

  @override
  String get ui3VerifyAgain => '重新驗證';

  @override
  String get ui3VerifyOnChain => '鏈上驗證';

  @override
  String get ui3TransferMissingChainDetails => '此轉帳未包含確切的鏈與資產資訊。';

  @override
  String get ui3ReceiptPending => '鏈上待確認';

  @override
  String get ui3ReceiptConfirmed => '已確認';

  @override
  String get ui3ReceiptFailed => '鏈上失敗';

  @override
  String get ui3ReceiptMismatch => '交易詳情不符';

  @override
  String get ui3ReceiptUnsupported => '不支援鏈上驗證';

  @override
  String get ui3ReceiptUnavailable => '無法驗證';

  @override
  String get ui3OpenOrSave => '開啟 / 儲存';

  @override
  String get ui3UnableToOpenFile => '無法開啟此檔案。';

  @override
  String ui3AiRewriteFailed(String error) {
    return 'AI 改寫失敗：$error';
  }

  @override
  String get ui3AiShareMessagesTitle => '與 AI 分享訊息？';

  @override
  String get ui3AiShareMessagesBody =>
      '選擇 AI 可用於本次回覆的訊息。此次單次授權將在兩分鐘後失效。關閉快速回覆會取消待處理的結果。此授權不允許付款或匯出。';

  @override
  String get ui3OtherParticipant => '對方';

  @override
  String get ui3ShareSelected => '分享所選';

  @override
  String get ui3BotCommandError => '指令錯誤';

  @override
  String get ui3BotUnknownCommand => '未知指令';

  @override
  String get ui3BotTypeHelp => '輸入 /help 查看可用指令。';

  @override
  String get ui3FilesMediaLinks => '檔案、媒體和連結';

  @override
  String get ui3ChatStorage => '聊天儲存空間';

  @override
  String get ui3EncryptionKeysDevices => '加密金鑰和裝置';

  @override
  String get ui3EncryptionServiceUnavailable => '加密服務暫不可用';

  @override
  String get ui3ExportLoadingHistory => '正在載入更多聊天記錄以供匯出…';

  @override
  String get ui3ExportTxtDesc => '純文字記錄，可用於筆記、備份或合規審查';

  @override
  String get ui3ExportCustomRange => '自訂範圍';

  @override
  String get ui3ExportStart => '開始';

  @override
  String get ui3ExportEnd => '結束';

  @override
  String get ui3ExportSelectDate => '選擇日期';

  @override
  String get ui3FolderFilterUnreadOnly => '僅未讀';

  @override
  String get ui3FolderFilterMutedOnly => '僅勿擾';

  @override
  String get ui3FolderFilterNoDms => '不含私訊';

  @override
  String get ui3FolderFilterNoGroups => '不含群組';

  @override
  String get ui3FolderFilterNoChannels => '不含頻道';

  @override
  String get ui3FolderFilterAllChats => '全部聊天';

  @override
  String get ui3Create => '建立';

  @override
  String ui3DeleteFolderConfirm(String name) {
    return '刪除資料夾「$name」？';
  }

  @override
  String get a11yDecreaseTextSize => '縮小字級';

  @override
  String get a11yIncreaseTextSize => '放大字級';

  @override
  String ui3MinutesRead(int minutes) {
    return '閱讀約 $minutes 分鐘';
  }

  @override
  String get ui3TipOnChain => '已上鏈 ✓';

  @override
  String get ui3ViewSource => '檢視原始碼';

  @override
  String get a11yPreviousPage => '上一頁';

  @override
  String get a11yNextPage => '下一頁';

  @override
  String get ui3OpenExternalLinkTitle => '開啟外部連結？';

  @override
  String get ui3Open => '開啟';

  @override
  String get ui3UnableToOpenLink => '無法開啟此連結。';

  @override
  String get ui3ImageUnavailable => '圖片無法使用';

  @override
  String ui3LoadImageFrom(Object host) {
    return '從 $host 載入圖片';
  }

  @override
  String ui3RetryImageFrom(Object host) {
    return '重新從 $host 載入圖片';
  }

  @override
  String get ui3TranslatedByN42 => '由 N42 翻譯';

  @override
  String ui3TranslatedFromByN42(Object language) {
    return '由 N42 從$language翻譯';
  }

  @override
  String get ui3ClearWhiteboardTitle => '清空白板？';

  @override
  String get ui3ClearWhiteboardMessage => '所有人的筆跡都將被清除，且無法復原。';

  @override
  String get ui3WhiteboardLive => '白板 · 即時';

  @override
  String get a11yPenColor => '畫筆顏色';

  @override
  String get ui3AiDescribeOcr => 'AI 識圖 / 文字辨識';

  @override
  String get ui3DocumentPreviewFailed => '無法安全預覽此檔案。請檢查網路連線與檔案大小（最大 2MB）。';

  @override
  String get ui3AiConsentMessage => '選擇 AI 可用於本次摘要的訊息。此單次授權兩分鐘後失效，不允許付款或匯出。';

  @override
  String get ui3AiSuggestedReplies => '建議回覆';

  @override
  String get ui3AiGeneratingSuggestions => '正在產生建議…';

  @override
  String get ui3StickersEmpty => '還沒有貼圖';

  @override
  String get ui3StickersGet => '取得貼圖';

  @override
  String get a11yFormatBold => '粗體';

  @override
  String get a11yFormatItalic => '斜體';

  @override
  String get a11yFormatStrikethrough => '刪除線';

  @override
  String get a11yFormatInlineCode => '行內程式碼';

  @override
  String get a11yFormatCodeBlock => '程式碼區塊';

  @override
  String get a11yFormatChecklistItem => '待辦事項';

  @override
  String get a11yFormatBulletList => '項目符號清單';

  @override
  String get a11yFormatNumberedList => '編號清單';

  @override
  String get a11yFormatLink => '連結';

  @override
  String get a11yFormatTable => '表格';

  @override
  String get a11yFormatMeetingTemplate => '會議範本';

  @override
  String get a11yEmojiSmileys => '表情與人物';

  @override
  String get a11yEmojiHearts => '愛心';

  @override
  String get a11yEmojiAnimals => '動物與自然';

  @override
  String get a11yEmojiFood => '食物與飲料';

  @override
  String get a11yEmojiTravel => '旅行與地點';

  @override
  String get a11yEmojiActivities => '活動';

  @override
  String get a11yEmojiObjects => '物品';

  @override
  String get a11yEmojiSymbols => '符號';

  @override
  String get ui3FrequentlyUsed => '常用';

  @override
  String get ui3NoEditHistory => '暫無編輯記錄';

  @override
  String get ui3EventNew => '新增行程';

  @override
  String get ui3EventTitleLabel => '標題';

  @override
  String get ui3EventLocationOptional => '地點（選填）';

  @override
  String get ui3EventDescriptionOptional => '描述（選填）';

  @override
  String get ui3EventSend => '傳送行程';

  @override
  String get ui3EventTitleRequired => '請輸入標題';

  @override
  String get ui3EventEndAfterStart => '結束時間必須晚於開始時間';

  @override
  String get ui3MiniAppAgentIntro => '描述你想做的事，我會為你開啟合適的小程式。';

  @override
  String get ui3MiniAppAgentExample => '例如：把 ETH 兌換成 USDC';

  @override
  String get ui3MiniAppAgentNoMatch => '找不到相符的小程式，請換個說法試試。';

  @override
  String ui3MiniAppOpen(Object appName) {
    return '開啟$appName';
  }

  @override
  String get ui3MusicLinkPlatforms => '支援網易雲、QQ音樂、酷狗、酷我等平臺的歌曲連結';

  @override
  String get ui3PollMarkCorrectAnswer => '請為非空選項標記正確答案';

  @override
  String get ui3PollQuizMode => '測驗模式';

  @override
  String get ui3PollAnswerExplanationHint => '答案解析（選填）';

  @override
  String get a11yCorrectAnswer => '正確答案';

  @override
  String get ui3AiSuggestions => 'AI 建議';

  @override
  String get a11yPaste => '貼上';

  @override
  String get a11yRefresh => '重新整理';

  @override
  String get ui3RecoveryKeyStoreWarning =>
      '請妥善保管此金鑰。如果您無法存取所有裝置，這是復原加密訊息的唯一方式。';

  @override
  String ui3SavedToPath(Object path) {
    return '已儲存：$path';
  }

  @override
  String get ui3UnknownAccount => '未知帳號';

  @override
  String get ui3UnknownHomeserver => '未知伺服器';

  @override
  String get ui3ImportRecoveryKey => '匯入復原金鑰';

  @override
  String get ui3ImportRecoveryKeyDesc => '輸入或貼上復原金鑰，以復原加密訊息記錄的聊天室金鑰。';

  @override
  String ui3RecoveryKeyAccountInfo(Object account, Object homeserver) {
    return '帳號：$account\\n伺服器：$homeserver';
  }

  @override
  String get ui3Import => '匯入';

  @override
  String get ui3InvalidRecoveryKeyFormat => '復原金鑰格式無效';

  @override
  String ui3RecoveryKeyPartialRestore(
    Object restored,
    Object total,
    Object failed,
  ) {
    return '已復原 $restored/$total 個金鑰，$failed 個失敗。請檢查帳號、網路和備份後重試。部分歷史訊息可能仍無法讀取。';
  }

  @override
  String ui3RecoveryKeyRestoreSuccess(Object restored, Object total) {
    return '已成功復原 $restored/$total 個金鑰';
  }

  @override
  String ui3ImportFailed(Object error) {
    return '匯入失敗：$error';
  }

  @override
  String ui3PasskeyRegistrationFailed(Object error) {
    return '通行金鑰註冊失敗：$error';
  }

  @override
  String get ui3PasskeyDefaultName => '我的通行金鑰';

  @override
  String get ui3PasskeyNameHint => '例如：iPhone、MacBook';

  @override
  String get ui3PasskeyDeleteFailed => '刪除通行金鑰失敗';

  @override
  String get ui3TwoFactorAuth => '兩步驟驗證';

  @override
  String get ui3TwoFactorOnSubtitle => '已開啟 — 需要驗證器 App 的驗證碼';

  @override
  String get ui3TwoFactorOffSubtitle => '已關閉 — 使用驗證器 App（TOTP）保護';

  @override
  String get ui3ShowRecoveryKey => '顯示復原金鑰';

  @override
  String get ui3ShowRecoveryKeyDesc => '顯示復原金鑰以便備份';

  @override
  String get ui3ImportRecoveryKeyHint => '使用復原金鑰復原訊息';

  @override
  String get ui3RecoveryKeyCreateFailed => '建立復原金鑰失敗';

  @override
  String get ui3TotpIncorrectCode => '驗證碼錯誤，請重試';

  @override
  String get ui3TwoFactorEnabled => '兩步驟驗證已開啟';

  @override
  String get ui3TwoFactorDisabled => '兩步驟驗證已關閉';

  @override
  String get ui3TwoFactorTurnOffTitle => '關閉兩步驟驗證？';

  @override
  String get ui3TwoFactorTurnOffMessage => '將不再需要驗證器 App。之後可以使用新金鑰重新設定。';

  @override
  String get ui3TurnOff => '關閉';

  @override
  String get ui3TwoFactorTotpTitle => '兩步驟驗證（TOTP）';

  @override
  String get ui3TwoFactorIsOn => '兩步驟驗證已開啟';

  @override
  String get ui3TwoFactorCodeRequired => '需要驗證器 App 產生的驗證碼。';

  @override
  String get ui3TotpStepScan =>
      '1. 使用驗證器 App（Google Authenticator、Authy、1Password 等）掃描此 QR 碼，或手動輸入金鑰。';

  @override
  String get ui3TotpKeyCopied => '金鑰已複製';

  @override
  String get ui3TotpStepConfirm => '2. 輸入 6 位數驗證碼以確認。';

  @override
  String get ui3Enable => '開啟';

  @override
  String get ui3BackupSettingsDesc => '備份本機聊天設定。重新登入後將從伺服器復原訊息。';

  @override
  String get ui3BackupKeysSeparate => '加密金鑰另行管理';

  @override
  String get ui3BackupKeysSeparateHint => '請在「安全性 > 復原金鑰」中備份加密訊息的存取權限。';

  @override
  String ui3BackupRoomsSize(Object rooms, Object size) {
    return '$rooms 個聊天室  $size';
  }

  @override
  String get ui3BackupRestoreFromFileDesc =>
      '從其他裝置或先前的備份匯入 .n42backup 檔案。加密金鑰需使用復原金鑰另行復原。';

  @override
  String get ui3UsernameSessionRequired => '設定使用者名稱需要有效的登入工作階段';

  @override
  String get ui3SecuritySessionRequired => '安全性設定需要有效的登入工作階段';

  @override
  String get ui3ConnectedAccountsSessionRequired => '關聯帳號需要有效的登入工作階段';

  @override
  String get ui3SystemAccounts => '系統與帳號';

  @override
  String get ui3AccountIdentity => '帳號與身分';

  @override
  String get ui3Accounts => '帳號';

  @override
  String get ui3DevicesSessions => '裝置與工作階段';

  @override
  String get ui3Integrations => '整合';

  @override
  String get ui3ConnectedAccounts => '關聯帳號';

  @override
  String get ui3ConnectedAccountsDesc => 'Telegram、WhatsApp、Discord 及 API 橋接整合';

  @override
  String get ui3SystemOverview => '系統概覽';

  @override
  String ui3AccountCount(num count) {
    return '$count 個帳號';
  }

  @override
  String ui3DeviceCount(num count) {
    return '$count 臺裝置';
  }

  @override
  String get ui3PrivacySecurityOverview => '端對端加密、螢幕截圖保護和代理控制';

  @override
  String get ui3ConversationPrivacy => '對話隱私';

  @override
  String get ui3NetworkPrivacy => '網路隱私';

  @override
  String get ui3IdentityPrivacy => '身分隱私';

  @override
  String get ui3EncryptionKeyBackup => '加密與金鑰備份';

  @override
  String get ui3DevicesVerification => '裝置與驗證';

  @override
  String get ui3ChipE2eeDefault => '預設端對端加密';

  @override
  String get ui3ChipManualE2ee => '手動端對端加密';

  @override
  String get ui3ChipSelfDestruct => '閱後即焚';

  @override
  String get ui3ChipScreenshotGuard => '螢幕截圖保護';

  @override
  String get ui3ChipIpProxy => 'IP / 代理';

  @override
  String get ui3ChipLinkPreviewsOff => '連結預覽已關閉';

  @override
  String get ui3ChipPublicHandle => '公開使用者名稱';

  @override
  String get a11yShowPassword => '顯示密碼';

  @override
  String get a11yHidePassword => '隱藏密碼';

  @override
  String get a11yCheckServer => '檢查伺服器';

  @override
  String get ui3AuthAnonymousRegistration => '匿名註冊';

  @override
  String get ui3AuthAnonymousRegistrationDesc =>
      '無需綁定手機號碼或電子郵件即可建立帳號，系統將自動產生使用者名稱。';

  @override
  String get ui3AuthAnonymousModeOn => '已開啟匿名模式';

  @override
  String get ui3AuthAnonymousModeOnDesc =>
      '應用程式將為你建立一個隨機的 Matrix 使用者名稱。之後你仍可使用產生的帳號和密碼登入。';

  @override
  String get ui3AuthChooseLoginMethod => '選擇登入方式';

  @override
  String get ui3AuthSsoOpenFailed => '無法開啟 SSO 登入頁面';

  @override
  String get ui3AuthWalletUnavailable => '錢包無法使用';

  @override
  String get ui3ProfileBuySellCrypto => '買賣加密貨幣';

  @override
  String get ui3ProfileOnDeviceAi => '裝置端 AI';

  @override
  String get ui3ProfileSetAUsername => '設定使用者名稱';

  @override
  String get ui3ProfileAvatarStudio => '頭像工作室';

  @override
  String get ui3ProfileAvatarStudioSubtitle => 'NFT 頭像 / 裝飾';

  @override
  String get ui3ProfileCustomize => '自訂';

  @override
  String get ui3ProfileQrSubtitle => '掃描以查看此個人資料或開始聊天';

  @override
  String get ui3PrivacyHardening => '隱私強化';

  @override
  String get ui3HidePhoneNumber => '隱藏手機號碼';

  @override
  String get ui3HidePhoneNumberDesc => '在本裝置的個人資料相關頁面中遮蓋已綁定的手機號碼';

  @override
  String get ui3EncryptNewChatsByDefault => '預設加密新聊天';

  @override
  String get ui3EncryptNewChatsByDefaultDesc => '新建單聊和私密群組時預設啟用端對端加密';

  @override
  String get ui3PrivateChatMode => '私密聊天模式';

  @override
  String get ui3PrivateChatModeDesc => '檢視私密或加密聊天時暫時啟用防截圖';

  @override
  String get ui3DefaultSelfDestructTimer => '預設閱後即焚時長';

  @override
  String get ui3DefaultSelfDestructTimerDesc => '為新傳送的訊息套用預設閱後即焚時長';

  @override
  String get ui3LinkPreviews => '連結預覽';

  @override
  String get ui3LinkPreviewsDesc => '訊息包含網址時擷取標題、描述和縮圖';

  @override
  String get ui3IpAddressProtection => 'IP 位址保護';

  @override
  String get ui3IpAddressProtectionDesc =>
      '可用時透過你設定的 HTTP 隱私代理轉送 Matrix 和連結預覽請求';

  @override
  String get ui3UseTorProxy => '使用 Tor / Privoxy HTTP 代理';

  @override
  String get ui3UseTorProxyDesc =>
      '使用本機 HTTP 代理端點，例如 127.0.0.1:8118 上的 Privoxy。此處不支援原生 SOCKS5 Tor 路由。';

  @override
  String get ui3CustomProxy => '自訂代理';

  @override
  String get ui3CustomProxyDesc => '為 Matrix 流量和連結預覽使用自訂 HTTP 或 HTTPS 代理';

  @override
  String get ui3ProxyEndpoint => '代理位址';

  @override
  String get ui3ProxyEndpointDesc => 'HTTP/HTTPS 代理位址（不支援 SOCKS）';

  @override
  String get ui3InvalidEndpoint => '位址無效';

  @override
  String get ui3CustomProxyStaysOff => '設定有效位址前，自訂代理保持關閉';

  @override
  String get ui3NotificationFilterNote => '優先規則一律通知（略過靜音、僅提及和勿擾）。封鎖關鍵字會抑制通知。';

  @override
  String get ui3PriorityKeywords => '優先關鍵字';

  @override
  String get ui3PriorityKeywordHint => '例如：緊急';

  @override
  String get ui3MutedKeywords => '封鎖關鍵字';

  @override
  String get ui3MutedKeywordHint => '例如：廣告';

  @override
  String get ui3PrioritySenders => '優先傳送者';

  @override
  String get ui3CaseSensitive => '區分大小寫';

  @override
  String get ui3None => '無';

  @override
  String get ui3SmartReplyTranslation => '智慧回覆翻譯';

  @override
  String get ui3SmartReplyTranslationDesc => '傳送前自動將你的訊息翻譯為對方的語言。';

  @override
  String get ui3FromPhotos => '來自相簿';

  @override
  String get ui3ChangePhoto => '更換照片';

  @override
  String get ui3RoamingUsesMobileData => '漫遊沿用行動資料規則';

  @override
  String get ui3RoamingUsesMobileDataDesc => '暫不支援單獨偵測漫遊，因此漫遊時沿用行動資料的自動下載設定。';

  @override
  String ui3DeleteQuickReplyConfirm(String content) {
    return '刪除「$content」？';
  }

  @override
  String get ui3ResetToDefaults => '恢復預設';

  @override
  String get ui3ResetQuickRepliesMessage => '這將刪除所有自訂快速回覆並恢復預設，是否繼續？';

  @override
  String get ui3LocalLlmUnavailable => '此裝置不支援';

  @override
  String get ui3LocalLlmNotDownloaded => '模型未下載';

  @override
  String get ui3LocalLlmReady => '已就緒（裝置端）';

  @override
  String get ui3LocalLlmDescription =>
      '啟用並就緒後，AI 功能（摘要、改寫、翻譯、回覆）完全在裝置上執行，資料不會離開你的手機；否則使用雲端服務。';

  @override
  String get ui3UseOnDeviceAi => '使用裝置端 AI';

  @override
  String get ui3UseOnDeviceAiDesc => '就緒時優先本機推論';

  @override
  String get ui3DownloadModel => '下載模型';

  @override
  String get ui3LocalLlmRuntimeRequired =>
      '裝置端推論需要原生執行環境（Android MediaPipe / iOS Core ML），平臺處理程式可用後將自動啟用。';

  @override
  String get ui3PhotoAvatar => '照片頭像';

  @override
  String get ui3AvatarStyles => '頭像樣式';

  @override
  String get ui3AvatarStylesDesc => '個人資料與頭像入口共用同一套裝飾樣式。';

  @override
  String get ui3ReplaceNftAvatar => '更換 NFT 頭像';

  @override
  String get ui3NftAvatarDesc => '使用鏈上藏品作為頭像。';

  @override
  String get ui3UsePhotoAvatar => '使用照片頭像';

  @override
  String get ui3UsePhotoAvatarDesc => '保留已上傳的頭像並解除 NFT 綁定。';

  @override
  String ui3AvatarStyleSet(Object name) {
    return '頭像樣式已設為：$name';
  }

  @override
  String get ui3NftAvatarUpdated => 'NFT 頭像已更新';

  @override
  String get ui3SwitchedToPhotoAvatar => '已切換回照片頭像';

  @override
  String get ui3SignInToViewRedPacketHistory => '登入後查看紅包記錄';

  @override
  String get ui3RedPacketActive => '進行中';

  @override
  String get ui3RedPacketCompleted => '已領完';

  @override
  String get ui3CardsAndPasses => '卡券與通行證';

  @override
  String get ui3CardsAndPassesDesc => '錢包卡片、優惠券和通行證由主應用管理。';

  @override
  String get ui3CardPackRequiresMainApp => '卡包需要在主應用中使用';

  @override
  String get ui3OpenCardPack => '開啟卡包';

  @override
  String get ui3UnableToOpenChat => '無法與該聯絡人開啟聊天';

  @override
  String get ui3WalletManagedInMainApp => '錢包由主應用管理';

  @override
  String get ui3SaveRemarkFailed => '備註儲存失敗';

  @override
  String get ui3CopyLink => '複製連結';

  @override
  String get ui3Connect => '連接';

  @override
  String get ui3CommonTokens => '共同代幣';

  @override
  String get ui3SharedNfts => '共同 NFT';

  @override
  String get ui3TransactionHistory => '交易紀錄';

  @override
  String get ui3CommonDaos => '共同 DAO';

  @override
  String get ui3SameChains => '相同鏈';

  @override
  String get ui3ChatInitFailed => '聊天初始化失敗';

  @override
  String get ui3CheckNetworkRetry => '請檢查網路後重試';

  @override
  String get ui3FromContacts => '從通訊錄新增';

  @override
  String get ui3FindFriendsFromContacts => '從手機通訊錄尋找好友';

  @override
  String get ui3EnsOrDomain => 'ENS / 網域';

  @override
  String get ui3LoadingContacts => '正在載入通訊錄...';

  @override
  String get ui3ContactsPermissionRequired => '需要通訊錄權限';

  @override
  String get ui3ContactsPermissionMessage => '如需從通訊錄尋找好友，請允許存取通訊錄。';

  @override
  String get ui3AllowAccess => '允許存取';

  @override
  String get ui3NoContactMatches => '找不到相符項目';

  @override
  String get ui3NoContactMatchesMessage => '你的通訊錄聯絡人尚未使用此應用程式，邀請他們加入吧！';

  @override
  String ui3ScannedContacts(Object count) {
    return '已掃描 $count 位聯絡人';
  }

  @override
  String ui3FoundContactMatches(Object count) {
    return '在通訊錄中找到 $count 個相符項目';
  }

  @override
  String ui3InContactsAs(Object name) {
    return '通訊錄中：$name';
  }

  @override
  String get ui3DeletePhotoConfirm => '刪除這張照片？';

  @override
  String get ui3InviteLink => '邀請連結';

  @override
  String get ui3ShareJoinLink => '分享此群組的加入連結';

  @override
  String get ui3ShareRoomReference => '向受邀成員分享群組參照';

  @override
  String get ui3ScanToJoinGroup => '掃碼直接加入此群組';

  @override
  String get ui3ScanToShareRoomReference => '掃碼向受邀成員分享群組參照';

  @override
  String get ui3InviteLinkLoadFailed => '邀請連結載入失敗';

  @override
  String get ui3InviteLinkCopied => '邀請連結已複製';

  @override
  String get ui3ChannelCategoryOptional => '分類（選填）';

  @override
  String get ui3ChannelCategoryHint => '公告 / 產品 / 支援';

  @override
  String get ui3DescriptionOptional => '描述（選填）';

  @override
  String get ui3WebhookEnable => '啟用 Webhook 自動化';

  @override
  String get ui3WebhookEnableDesc => '將成員加入和歡迎事件推送到你的整合端點。';

  @override
  String get ui3WebhookUrl => 'Webhook 網址';

  @override
  String get ui3WebhookSecretOptional => '簽章金鑰（選填）';

  @override
  String get ui3WebhookSecretHint => '用於 X-N42-Signature';

  @override
  String get ui3WebhookNotifyMemberJoined => '成員加入時通知';

  @override
  String get ui3WebhookNotifyWelcomeSent => '傳送歡迎語時通知';

  @override
  String get ui3WebhookTestSend => '傳送測試 Webhook';

  @override
  String get ui3WebhookTestSending => '正在傳送測試 Webhook...';

  @override
  String get ui3WebhookTestSent => '測試 Webhook 傳送成功';

  @override
  String get ui3WebhookTestFailed => '測試 Webhook 傳送失敗';

  @override
  String get ui3WebhookUrlInvalid => 'Webhook 網址必須是公開的 HTTPS 位址';

  @override
  String get ui3WebhookSelectEvent => '請至少選擇一個 Webhook 事件';

  @override
  String get ui3SensitiveDataDetection => '敏感資訊偵測';

  @override
  String get ui3Email => '電子郵件';

  @override
  String get ui3CreditCard => '信用卡';

  @override
  String get ui3DetectEmailDesc => '偵測文字訊息中的電子郵件地址';

  @override
  String get ui3DetectPhoneDesc => '偵測手機號碼與國際號碼';

  @override
  String get ui3DetectCardDesc => '偵測疑似銀行卡號';

  @override
  String get ui3DetectWalletDesc => '偵測以太坊格式的錢包地址';

  @override
  String get ui3GeneralTopic => '綜合';

  @override
  String get a11yPreviousResult => '上一個結果';

  @override
  String get a11yNextResult => '下一個結果';

  @override
  String get ui3TryDifferentKeywords => '試試其他關鍵字';

  @override
  String ui3FiltersActive(Object count) {
    return '已啟用篩選：$count';
  }

  @override
  String ui3MessageFiltersActive(Object count) {
    return '已啟用訊息篩選：$count';
  }

  @override
  String get ui3LoadMore => '載入更多';

  @override
  String get ui3MessageFilters => '訊息篩選';

  @override
  String get ui3SenderUserId => '傳送者使用者 ID';

  @override
  String get ui3FilterType => '類型';

  @override
  String get ui3FilterAny => '全部';

  @override
  String get ui3FilterImage => '圖片';

  @override
  String get ui3FilterTime => '時間';

  @override
  String get ui3AnyTime => '不限時間';

  @override
  String get ui3OnlyMyMessages => '僅我的訊息';

  @override
  String get ui3MediaOnly => '僅媒體';

  @override
  String get ui3Apply => '套用';

  @override
  String get ui3QrStyleClassic => '經典';

  @override
  String get ui3QrStyleOcean => '海洋';

  @override
  String get ui3QrStyleBerry => '莓果';

  @override
  String get a11yFlashlightOn => '開啟手電筒';

  @override
  String get a11yFlashlightOff => '關閉手電筒';

  @override
  String get ui3SocialGraph => '社交圖譜';

  @override
  String get ui3RecommendedConnections => '推薦連結';

  @override
  String get ui3Portfolio => '資產組合';

  @override
  String get ui3Chains => '鏈';

  @override
  String get ui3Tokens => '代幣';

  @override
  String get ui3NoConnectionsFound => '暫無連結';

  @override
  String get ui3ConnectionsHint => '隨著你的鏈上活動增加，連結會逐漸出現';

  @override
  String get ui3SocialGraphLoadFailed => '社交圖譜載入失敗';

  @override
  String get ui3Similarity => '相似度';

  @override
  String get ui3Breakdown => '明細';

  @override
  String get ui3TokenHoldings => '代幣持倉';

  @override
  String get ui3NftCollections => 'NFT 系列';

  @override
  String get ui3ChainUsage => '鏈使用';

  @override
  String get ui3Transactions => '交易';

  @override
  String get ui3DaoMembership => 'DAO 成員資格';

  @override
  String get ui3NotWeighted => '不計權重';

  @override
  String ui3PercentWithWeight(Object percent, Object weight) {
    return '$percent%（權重：$weight）';
  }

  @override
  String get ui3CommonOnChainActivity => '共同鏈上活動';

  @override
  String get ui3SharedTokens => '共同代幣';

  @override
  String get ui3SharedNftCollections => '共同 NFT 系列';

  @override
  String get ui3SharedChains => '共同鏈';

  @override
  String get ui3NoSharedTokens => '未發現共同代幣';

  @override
  String get ui3NoSharedNftCollections => '未發現共同 NFT 系列';

  @override
  String get ui3NoSharedChains => '未發現共同鏈';

  @override
  String get ui3SimilarityFailed => '相似度計算失敗';

  @override
  String ui3ItemsAndMore(Object items, Object count) {
    return '$items 等另外 $count 項';
  }

  @override
  String get a11yGovernance => '治理';

  @override
  String get ui3CommunityLink => '社群連結';

  @override
  String get ui3CommunityQrCode => '社群 QR 碼';

  @override
  String get ui3CommunityQrSubtitle => '掃碼加入此社群並瀏覽其頻道';

  @override
  String get ui3CommunityLinkLoadFailed => '社群連結載入失敗';

  @override
  String get ui3CommunityLinkCopied => '社群連結已複製';

  @override
  String ui3KickMemberConfirm(Object name) {
    return '$name 將被移出此社群。';
  }

  @override
  String ui3BanMemberConfirm(Object name) {
    return '$name 將被移出且無法重新加入。';
  }

  @override
  String get ui3SignInToDiscoverChannels => '登入後即可探索公開頻道';

  @override
  String ui3UnableToJoinChannel(Object name, Object error) {
    return '無法加入 $name：$error';
  }

  @override
  String get ui3CategoryTech => '科技';

  @override
  String get ui3CategorySocial => '社交';

  @override
  String get ui3NoPublicChannels => '找不到公開頻道';

  @override
  String get ui3StoriesAndFun => '故事與趣味';

  @override
  String get ui3SearchMusicHint => '搜尋歌曲、藝人或好友';

  @override
  String get ui3ForYou => '為你推薦';

  @override
  String get ui3Liked => '已喜歡';

  @override
  String get ui3NoLikedMusic => '還沒有喜歡的音樂';

  @override
  String get ui3NoMusicStories => '還沒有音樂動態';

  @override
  String get ui3LikedMusicHint => '點按歌曲旁的愛心即可收藏到這裡。';

  @override
  String get ui3MusicStoriesHint => '動態中分享的音樂會顯示在這裡。';

  @override
  String ui3SharedBy(Object artist, Object name) {
    return '$artist · 由 $name 分享';
  }

  @override
  String ui3UnableToPlay(Object title, Object error) {
    return '無法播放 $title：$error';
  }

  @override
  String get a11yPreviousTrack => '上一首';

  @override
  String get a11yNextTrack => '下一首';

  @override
  String get a11yPlay => '播放';

  @override
  String get a11yPause => '暫停';

  @override
  String get ui3Refresh => '重新整理';

  @override
  String get ui3NearbyIntroTitle => '探索附近的公開動態';

  @override
  String get ui3NearbyIntroBody => '你的位置僅在本裝置上使用一次，用於排序公開動態，不會上傳、廣播或顯示給他人。';

  @override
  String get ui3UseMyLocation => '使用我的位置';

  @override
  String get ui3NearbyUnavailable => '附近功能無法使用';

  @override
  String get ui3NoNearbyPosts => '附近暫無動態';

  @override
  String get ui3NoNearbyPostsHint => '帶位置的公開動態會顯示在這裡。';

  @override
  String get ui3NearbyDistanceNote => '大致距離 · 僅顯示公開的位置動態';

  @override
  String get ui3PublicLocationPost => '公開位置動態';

  @override
  String get ui3LocationServicesOff => '定位服務已關閉';

  @override
  String get ui3LocationPermissionDenied => '定位權限遭拒';

  @override
  String get ui3EnableLocationInSettings => '請在系統設定中開啟定位權限';

  @override
  String get ui3CreateStory => '發佈限時動態';

  @override
  String get ui3CreateStoryDesc => '發佈文字或照片狀態。';

  @override
  String get ui3StoryCamera => '限時動態相機';

  @override
  String get ui3StoryCameraDesc => '直接進入濾鏡和照片編輯。';

  @override
  String get ui3MomentsDesc => '開啟完整動態和留言。';

  @override
  String get ui3MomentCamera => '動態相機';

  @override
  String get ui3MomentCameraDesc => '發佈貼文並立即選擇媒體。';

  @override
  String get ui3GamesDesc => '開啟內建休閒遊戲中心。';

  @override
  String get ui3AvatarStudio => '頭像工作室';

  @override
  String get ui3AvatarStudioDesc => '裝飾、NFT 頭像與身分標誌。';

  @override
  String get ui3SocialGraphDesc => '鏈上追蹤、粉絲與連結。';

  @override
  String get ui3SocialHubHeroTitle => '限時動態、動態、遊戲和頭像';

  @override
  String get ui3SocialHubHeroBody => '統一使用現有社交功能，而不是把入口分散在聊天、個人資料和探索中。';

  @override
  String get ui3SocialGraphNotConfigured => '此版本未設定社交圖譜';

  @override
  String get ui3ConnectWalletForSocialGraph => '連接錢包以查看你的社交圖譜';

  @override
  String get ui3AvatarStudioSignIn => '頭像工作室需要登入';

  @override
  String get a11yRemoveImage => '移除圖片';

  @override
  String get a11yBack => '返回';

  @override
  String get ui3MiniAppConfirmTransactionTitle => '確認交易';

  @override
  String get ui3MiniAppConfirmTransactionBody => '小程式正在請求代表你傳送一筆交易。';

  @override
  String ui3MiniAppOpenTitle(Object name) {
    return '開啟 $name？';
  }

  @override
  String get ui3MiniAppOpenButton => '開啟';

  @override
  String get ui3StoryReplySendFailed => '限時動態回覆傳送失敗';

  @override
  String get ui3RedPacketDemoNotice => '示範紅包——僅為聊天內紀錄，不會轉移真實的鏈上資產。';

  @override
  String get ui3RedPacketCoverClassic => '經典紅';

  @override
  String get ui3RedPacketCoverGolden => '金色';

  @override
  String get ui3RedPacketCoverPurple => '紫色';

  @override
  String get ui3RedPacketCoverOceanBlue => '海洋藍';

  @override
  String get ui3RedPacketCoverNatureGreen => '自然綠';

  @override
  String get ui3RedPacketCoverRosePink => '玫瑰粉';

  @override
  String get ui3RedPacketHistoryEmpty => '尚無紅包';

  @override
  String get ui3TransferMerchantQrWithAmount => '商戶收款碼（含金額）';

  @override
  String get ui3TransferMerchantQrTitle => '商戶收款碼';

  @override
  String get ui3TransferOpenAmountHint => '留空則不限金額';

  @override
  String get ui3FiatRampTitle => '買入 / 賣出加密貨幣';

  @override
  String get ui3FiatRampBuy => '買入';

  @override
  String get ui3FiatRampSell => '賣出';

  @override
  String get ui3FiatRampNotConfigured => '未設定法幣出入金通道';

  @override
  String get a11yPointsAddRule => '新增獎勵規則';

  @override
  String get a11yGovernanceRemoveChoice => '移除選項';

  @override
  String get a11yGovernanceCreateProposal => '建立提案';

  @override
  String get ui3MiniAppUpdateN42 => '更新 N42';

  @override
  String get ui3MiniAppOfficial => '官方';

  @override
  String ui3MiniAppUserCount(Object count) {
    return '$count 位使用者';
  }

  @override
  String a11yStoryBackgroundColor(Object index) {
    return '背景顏色 $index';
  }

  @override
  String get a11yStoryAdd => '新增限時動態';

  @override
  String get ui3StoryPostFailed => '發佈限時動態失敗';

  @override
  String get ui3StoryTapToSelectImage => '點按選擇圖片';

  @override
  String get ui3StoryChangeImage => '更換';

  @override
  String ui3StoryMusicReadFailed(Object error) {
    return '無法讀取所選音樂：$error';
  }

  @override
  String get ui3StoryDeleteConfirm => '刪除這則限時動態？';

  @override
  String get ui3StoryDeleteFailed => '刪除限時動態失敗';

  @override
  String get ui3MomentCreateTitle => '發佈動態';

  @override
  String get ui3MomentContentHint => '這一刻的想法…';

  @override
  String get ui3MomentAddPhotos => '新增照片';

  @override
  String get ui3MomentAddLocation => '新增位置';

  @override
  String ui3MomentSelectedMedia(Object count) {
    return '已選媒體（$count）';
  }

  @override
  String get ui3MomentClearAll => '全部清除';

  @override
  String get ui3MomentClearMediaConfirm => '移除所有已選的照片/影片？';

  @override
  String get ui3MomentVisibilityPublicDesc => '所有朋友可見';

  @override
  String get ui3MomentVisibilityPrivateDesc => '僅自己可見';

  @override
  String get ui3MomentVisibilityPartialDesc => '選擇誰可以看';

  @override
  String get ui3MomentVisibilityExcludedDesc => '不給指定朋友看';

  @override
  String get ui3MomentVideos => '影片';

  @override
  String get ui3MomentNoVideos => '暫無影片';

  @override
  String get a11yCallMinimize => '最小化';

  @override
  String get a11yCallGridView => '格狀檢視';

  @override
  String get a11yCallFocusView => '聚焦檢視';

  @override
  String get ui3CallTools => '通話工具';

  @override
  String get ui3CallMeetingTools => '會議工具';

  @override
  String get ui3CallToolsSubtitle => '無需離開通話即可調整音訊與視訊品質。';

  @override
  String get ui3CallAudioEnhancement => '音訊增強';

  @override
  String get ui3CallNoiseSuppression => '降噪';

  @override
  String get ui3CallNoiseSuppressionDesc => '減少鍵盤聲與背景雜音。';

  @override
  String get ui3CallEchoCancellation => '迴音消除';

  @override
  String get ui3CallEchoCancellationDesc => '防止揚聲器聲音回傳到麥克風。';

  @override
  String get ui3CallAutoGainControl => '自動增益';

  @override
  String get ui3CallAutoGainControlDesc => '讓麥克風音量更穩定。';

  @override
  String get ui3CallVoiceIsolation => '增強人聲隔離';

  @override
  String get ui3CallVoiceIsolationDesc => '使用更強的降噪設定。';

  @override
  String get ui3CallVideoSection => '視訊';

  @override
  String get ui3CallBackgroundBlur => '背景模糊（測試版）';

  @override
  String get ui3CallBlurDescReady => '偏好已生效，實際模糊效果仍取決於視訊處理器的上線。';

  @override
  String get ui3CallBlurDescSaved => '模糊偏好已儲存，相機處理可用時將生效。';

  @override
  String get ui3CallBlurDescCameraOff => '背景處理可用後請開啟相機。';

  @override
  String get ui3CallRecordingSection => '錄製';

  @override
  String get ui3CallRecordingDesc => '需要伺服器端錄製服務後才能儲存錄音。';

  @override
  String ui3CallSettingsUpdateFailed(Object error) {
    return '更新通話設定失敗：$error';
  }

  @override
  String get ui3CallRecordingStarted => '已開始錄製';

  @override
  String get ui3VoiceRoomNotFound => '房間不存在';

  @override
  String get ui3VoiceRoomEndConfirm => '確定要結束這個語音房間嗎？';

  @override
  String get a11yGameMoveUp => '向上移動';

  @override
  String get a11yGameMoveDown => '向下移動';

  @override
  String get a11yGameMoveLeft => '向左移動';

  @override
  String get a11yGameMoveRight => '向右移動';

  @override
  String get a11yGameRotate => '旋轉';

  @override
  String get a11yGameDrop => '落下';

  @override
  String ui3StickerAddedCount(Object count) {
    return '已新增 $count 個貼圖';
  }

  @override
  String ui3StickerAddFailed(Object error) {
    return '新增失敗：$error';
  }

  @override
  String get ui3StickerRemoveTitle => '移除貼圖';

  @override
  String get ui3StickerRemoveConfirm => '要從貼圖包中移除此貼圖嗎？';

  @override
  String get ui3StickerRemoveFailed => '移除失敗';

  @override
  String get ui3StickerRenamePack => '重新命名貼圖包';

  @override
  String get ui3StickerPackName => '貼圖包名稱';

  @override
  String get ui3StickerRenameFailed => '重新命名失敗';

  @override
  String get ui3StickerDeletePack => '刪除貼圖包';

  @override
  String get ui3StickerThisPack => '此貼圖包';

  @override
  String ui3StickerDeletePackConfirm(Object name) {
    return '要刪除「$name」及其所有貼圖嗎？此操作無法復原。';
  }

  @override
  String get ui3StickerDeleteFailed => '刪除失敗';

  @override
  String get ui3StickerPack => '貼圖包';

  @override
  String get ui3StickerAdding => '正在新增…';

  @override
  String get ui3StickerAddStickers => '新增貼圖';

  @override
  String get ui3StickerPackNotFound => '找不到貼圖包';

  @override
  String get ui3StickerEmptyHint => '點按「新增貼圖」上傳圖片';

  @override
  String get ui3StickerNewPack => '新增貼圖包';

  @override
  String get ui3StickerCreate => '建立';

  @override
  String get ui3StickerCreateFailed => '建立貼圖包失敗';

  @override
  String ui3StickerInstalled(Object name) {
    return '已新增「$name」';
  }

  @override
  String get ui3StickerRemovePackTitle => '移除貼圖包';

  @override
  String ui3StickerRemovePackConfirm(Object name) {
    return '要從你的貼圖中移除「$name」嗎？';
  }

  @override
  String ui3StickerRemoved(Object name) {
    return '已移除「$name」';
  }

  @override
  String get ui3StickerAiSticker => 'AI 貼圖';

  @override
  String get ui3StickerStoreTab => '商店';

  @override
  String get ui3StickerMyStickersTab => '我的貼圖';

  @override
  String get ui3StickerNoneFound => '找不到貼圖';

  @override
  String ui3StickerByAuthor(Object author) {
    return '作者：$author';
  }

  @override
  String get ui3StickerManage => '管理';

  @override
  String ui3StickerCount(Object count) {
    return '$count 個貼圖';
  }

  @override
  String get ui3StickerNoneInstalled => '尚未新增貼圖';

  @override
  String get ui3StickerGetFromStore => '前往商店取得貼圖';

  @override
  String get ui3StickerBrowseStore => '瀏覽商店';

  @override
  String get ui3StickerAddedToAi => '已新增至「AI 貼圖」';

  @override
  String get ui3StickerAddOneFailed => '新增貼圖失敗';

  @override
  String get ui3StickerPromptLabel => '描述你的貼圖';

  @override
  String get ui3StickerPromptHint => '例如：一隻戴墨鏡的開心橘貓';

  @override
  String get ui3StickerGenerating => '正在產生…';

  @override
  String get ui3StickerGenerate => '產生';

  @override
  String get ui3StickerAddToStickers => '新增至貼圖';

  @override
  String get ui3StickerGeneratingPreview => '正在產生你的貼圖…';

  @override
  String get ui3StickerGenerateEmpty => '描述一個貼圖，然後點按「產生」';
}
