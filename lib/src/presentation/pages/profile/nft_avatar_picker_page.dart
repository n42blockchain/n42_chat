import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/nft_metadata_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../../integration/wallet_bridge.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_button.dart';

/// NFT avatar picker page — Status.im inspired.
///
/// Allows users to bind an on-chain NFT as their profile avatar.
/// The selected NFT image URL is stored and displayed with a gold ring
/// ("NFT Verified" badge) across the app.
///
/// Flow:
/// 1. User enters NFT contract address + token ID + chain ID
/// 2. App resolves the NFT image URL (via metadata URI)
/// 3. User confirms → avatar URL is returned to caller
///
/// Popular collections are shown as quick-pick shortcuts.
class NftAvatarPickerPage extends StatefulWidget {
  /// Called when the user confirms an NFT as their avatar.
  /// [imageUrl] — the resolved image URL.
  /// [contractAddress] — ERC-721 contract.
  /// [tokenId] — token ID within the contract.
  /// [chainId] — chain where the NFT lives.
  final void Function({
    required String imageUrl,
    required String contractAddress,
    required int tokenId,
    required int chainId,
  })
  onConfirm;

  const NftAvatarPickerPage({super.key, required this.onConfirm});

  @override
  State<NftAvatarPickerPage> createState() => _NftAvatarPickerPageState();
}

class _NftAvatarPickerPageState extends State<NftAvatarPickerPage>
    with SingleTickerProviderStateMixin {
  final _contractController = TextEditingController();
  final _tokenIdController = TextEditingController();

  int _selectedChainId = 1; // Ethereum mainnet default
  bool _isResolving = false;
  _ResolvedNft? _resolved;
  String? _errorText;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _contractController.addListener(_dropStaleResult);
    _tokenIdController.addListener(_dropStaleResult);
  }

  @override
  void dispose() {
    _contractController.dispose();
    _tokenIdController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ─── Resolution ──────────────────────────────────────────────────────────

  bool _isCurrent(String contract, int tokenId, int chainId) =>
      _contractController.text.trim() == contract &&
      int.tryParse(_tokenIdController.text.trim()) == tokenId &&
      _selectedChainId == chainId;

  /// Ownership was verified for one token only: editing any input afterwards
  /// needs a new verification.
  void _dropStaleResult() {
    final resolved = _resolved;
    if (resolved != null &&
        !_isCurrent(resolved.contract, resolved.tokenId, resolved.chainId)) {
      setState(() => _resolved = null);
    }
  }

  Future<void> _resolveNft() async {
    final contract = _contractController.text.trim();
    final tokenIdStr = _tokenIdController.text.trim();

    if (contract.isEmpty || tokenIdStr.isEmpty) {
      setState(
        () => _errorText =
            S.of(context)?.nftPickerEnterBoth ?? 'Enter contract and token ID',
      );
      return;
    }

    final tokenId = int.tryParse(tokenIdStr);
    if (tokenId == null) {
      setState(
        () => _errorText =
            S.of(context)?.nftPickerInvalidTokenId ?? 'Invalid token ID',
      );
      return;
    }

    final chainId = _selectedChainId;
    setState(() {
      _isResolving = true;
      _errorText = null;
      _resolved = null;
    });

    try {
      final walletBridge = getIt<IWalletBridge>();

      // Verify ownership
      final balance = await walletBridge.getErc721Balance(
        contractAddress: contract,
        chainId: chainId,
      );
      if (!mounted) return;

      if (balance <= 0) {
        setState(() {
          _isResolving = false;
          _errorText =
              S.of(context)?.nftPickerNotOwned ?? 'You do not own this NFT';
        });
        return;
      }

      // 获取 tokenURI 并解析元数据中的图片 URL
      String? imageUrl;
      final tokenUri = await walletBridge.getErc721TokenUri(
        contractAddress: contract,
        tokenId: tokenId,
        chainId: chainId,
      );

      if (tokenUri != null && tokenUri.isNotEmpty) {
        final metadataService = getIt.isRegistered<NftMetadataService>()
            ? getIt<NftMetadataService>()
            : NftMetadataService();
        imageUrl = await metadataService.resolveImageUrl(tokenUri);
      }
      if (!mounted) return;

      setState(() {
        _isResolving = false;
        // The inputs may have changed while this request was running.
        if (_isCurrent(contract, tokenId, chainId)) {
          _resolved = _ResolvedNft(
            contract: contract,
            tokenId: tokenId,
            chainId: chainId,
            imageUrl: imageUrl ?? 'nft://$contract/$tokenId@$chainId',
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResolving = false;
        _errorText = e.toString();
      });
    }
  }

  void _confirmSelection(_ResolvedNft nft) {
    widget.onConfirm(
      imageUrl: nft.imageUrl,
      contractAddress: nft.contract,
      tokenId: nft.tokenId,
      chainId: nft.chainId,
    );
    Navigator.of(context).pop();
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        backgroundColor: context.navBarColor,
        leading: IconButton(
          icon: Icon(
            AppIcons.back,
            size: AppDimensions.iconSizeSmall,
            color: context.textPrimary,
          ),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n?.nftPickerTitle ?? 'Select NFT Avatar'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryOf(context),
          dividerHeight: 0,
          labelColor: AppColors.primaryOnTintOf(context),
          unselectedLabelColor: context.textSecondary,
          tabs: [
            Tab(text: l10n?.nftPickerTabPopular ?? 'Popular'),
            Tab(text: l10n?.nftPickerTabCustom ?? 'Custom'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPopularTab(isDark, l10n),
          _buildCustomTab(isDark, l10n),
        ],
      ),
    );
  }

  // ─── Popular tab ─────────────────────────────────────────────────────────

  Widget _buildPopularTab(bool isDark, S? l10n) {
    return ListView(
      padding: mePagePadding,
      children: [
        _InfoBanner(l10n: l10n),
        const SizedBox(height: AppDimensions.spacing),
        Text(
          l10n?.nftPickerPopularCollections ?? 'Popular Collections',
          style: AppTextStyles.headlineSmall.copyWith(
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Height follows the text scale so that names are never cut.
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppDimensions.spacingM,
            crossAxisSpacing: AppDimensions.spacingM,
            mainAxisExtent:
                40 + MediaQuery.textScalerOf(context).scale(18) * 4.2,
          ),
          itemCount: _popularCollections.length,
          itemBuilder: (context, i) => _CollectionCard(
            collection: _popularCollections[i],
            isDark: isDark,
            onTap: () {
              _contractController.text = _popularCollections[i].contract;
              _tabController.animateTo(1); // Switch to custom tab
            },
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXL),
        _WalletConnectHint(isDark: isDark, l10n: l10n),
      ],
    );
  }

  // ─── Custom tab ──────────────────────────────────────────────────────────

  Widget _buildCustomTab(bool isDark, S? l10n) {
    return Column(
      children: [
        Expanded(child: _buildCustomForm(isDark, l10n)),
        _buildAction(l10n),
      ],
    );
  }

  Widget _buildCustomForm(bool isDark, S? l10n) {
    final labelStyle = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );
    final fieldStyle = AppTextStyles.bodyMedium.copyWith(
      color: context.textPrimary,
    );

    return SingleChildScrollView(
      padding: mePagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chain selector
          Text(l10n?.nftPickerChain ?? 'Chain', style: labelStyle),
          const SizedBox(height: AppDimensions.spacingS),
          _ChainSelector(
            selectedChainId: _selectedChainId,
            isDark: isDark,
            onChanged: (id) {
              setState(() => _selectedChainId = id);
              _dropStaleResult();
            },
          ),

          const SizedBox(height: AppDimensions.spacing),

          // Contract address
          Text(
            l10n?.nftPickerContract ?? 'Contract Address',
            style: labelStyle,
          ),
          const SizedBox(height: AppDimensions.spacingS),
          TextField(
            controller: _contractController,
            // A full address is 42 characters: wrap it, never cut it.
            minLines: 1,
            maxLines: 3,
            style: fieldStyle,
            decoration: InputDecoration(
              hintText: '0x...',
              hintStyle: labelStyle,
              filled: true,
              fillColor: context.surfaceColor,
              contentPadding: const EdgeInsets.all(AppDimensions.spacing),
              suffixIcon: IconButton(
                icon: const Icon(Icons.paste_rounded, size: 18),
                tooltip: MaterialLocalizations.of(context).pasteButtonLabel,
                color: AppColors.primaryOf(context),
                onPressed: () async {
                  final data = await Clipboard.getData('text/plain');
                  if (!mounted) return;
                  if (data?.text != null) {
                    _contractController.text = data!.text!;
                  }
                },
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacing),

          // Token ID
          Text(l10n?.nftPickerTokenId ?? 'Token ID', style: labelStyle),
          const SizedBox(height: AppDimensions.spacingS),
          TextField(
            controller: _tokenIdController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: fieldStyle,
            decoration: InputDecoration(
              hintText: '1234',
              hintStyle: labelStyle,
              filled: true,
              fillColor: context.surfaceColor,
              contentPadding: const EdgeInsets.all(AppDimensions.spacing),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXL),

          // Error
          if (_errorText != null)
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: Text(
                _errorText!,
                style: AppTextStyles.bodySmall.copyWith(
                  // Plain red on its 10% tint is 2.8:1 in light mode.
                  color: ChatContrast.onTint(
                    AppColors.error,
                    [context.pageBackground],
                    dark: isDark,
                    alpha: 0.1,
                  ),
                ),
              ),
            ),

          if (_errorText != null) const SizedBox(height: AppDimensions.spacing),

          // Preview
          if (_resolved case final nft?)
            Center(
              child: _NftPreview(imageUrl: nft.imageUrl, l10n: l10n),
            ),
        ],
      ),
    );
  }

  /// One primary action: verify first, then use the verified token.
  Widget _buildAction(S? l10n) {
    final nft = _resolved;
    return SafeArea(
      minimum: const EdgeInsets.all(AppDimensions.spacing),
      child: nft == null
          ? N42Button.primary(
              text:
                  l10n?.nftPickerVerifyOwnership ??
                  'Verify Ownership & Preview',
              isLoading: _isResolving,
              onPressed: _resolveNft,
            )
          : N42Button.primary(
              text: l10n?.nftPickerUseAsAvatar ?? 'Use as Avatar',
              onPressed: () => _confirmSelection(nft),
            ),
    );
  }
}

/// The token whose ownership was verified.
class _ResolvedNft {
  const _ResolvedNft({
    required this.contract,
    required this.tokenId,
    required this.chainId,
    required this.imageUrl,
  });

  final String contract;
  final int tokenId;
  final int chainId;
  final String imageUrl;
}

// ─── NFT Preview ─────────────────────────────────────────────────────────────

class _NftPreview extends StatelessWidget {
  final String imageUrl;
  final S? l10n;

  const _NftPreview({required this.imageUrl, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          l10n?.nftPickerPreview ?? 'Preview',
          style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spacingM),

        // NFT avatar with gold ring preview
        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFFFFD700), Color(0xFFFF8C00), Color(0xFFFFD700)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor,
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: imageUrl.startsWith('nft://')
                    ? Container(
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.image_outlined,
                          size: 40,
                          color: Colors.grey,
                        ),
                      )
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        cacheWidth:
                            (100 * MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        errorBuilder: (_, _, _) => Container(
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.broken_image,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.spacingS),
        Text(
          l10n?.web3NftAvatar ?? 'NFT Avatar',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
        ),
      ],
    );
  }
}

// ─── Info banner ─────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final S? l10n;

  const _InfoBanner({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: chatCardDecoration(
        context,
        color: AppColors.primaryOf(context).withValues(alpha: 0.08),
        radius: AppDimensions.radiusL,
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_outlined,
            color: AppColors.primaryOf(context),
            size: AppDimensions.iconSize,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.nftPickerInfoTitle ?? 'NFT Avatar — Verified On-Chain',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryOnTintOf(context),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  l10n?.nftPickerInfoDesc ?? 'Bind an NFT you own as your avatar. Anyone can verify ownership on-chain. Displayed with a gold ring across N42.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSupporting,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chain selector ──────────────────────────────────────────────────────────

class _ChainSelector extends StatelessWidget {
  final int selectedChainId;
  final bool isDark;
  final ValueChanged<int> onChanged;

  const _ChainSelector({
    required this.selectedChainId,
    required this.isDark,
    required this.onChanged,
  });

  static const _chains = [
    (id: 1, name: 'Ethereum', icon: '⟠'),
    (id: 56, name: 'BNB Chain', icon: '🔶'),
    (id: 137, name: 'Polygon', icon: '🟣'),
    (id: 42161, name: 'Arbitrum', icon: '🔵'),
    (id: 8453, name: 'Base', icon: '🔷'),
    (id: 10, name: 'Optimism', icon: '🔴'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24 + MediaQuery.textScalerOf(context).scale(20),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _chains.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: AppDimensions.spacingS),
        itemBuilder: (context, i) {
          final chain = _chains[i];
          final selected = chain.id == selectedChainId;
          return InkWell(
            onTap: () => onChanged(chain.id),
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingM,
                vertical: AppDimensions.spacingS,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primaryFillOf(context)
                    : ChatColors.of(context)
                          .brandSelectedTint(AppColors.primaryOf(context)),
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                border: Border.all(
                  color: selected
                      ? AppColors.primaryFillOf(context)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Text(chain.icon, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Text(
                    chain.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: selected
                          ? Colors.white
                          : ChatColors.of(context).chipLabelText,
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

// ─── Collection card ─────────────────────────────────────────────────────────

class _CollectionCard extends StatelessWidget {
  final _NftCollection collection;
  final bool isDark;
  final VoidCallback onTap;

  const _CollectionCard({
    required this.collection,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      // Ink (not Container) so the card fill does not hide the ripple.
      child: Ink(
        decoration: chatCardDecoration(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(collection.emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              collection.name,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textPrimary,
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              'ERC-721',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.captionSmall.copyWith(
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Wallet connect hint ──────────────────────────────────────────────────────

class _WalletConnectHint extends StatelessWidget {
  final bool isDark;
  final S? l10n;

  const _WalletConnectHint({required this.isDark, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ChatColors.of(context).placeholderTile,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: context.textSecondary),
          const SizedBox(width: AppDimensions.spacingS),
          Expanded(
            child: Text(
              l10n?.nftPickerWalletHint ?? 'Connect your N42 wallet to automatically discover your NFTs across 236+ chains.',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSupporting,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data ────────────────────────────────────────────────────────────────────

class _NftCollection {
  final String name;
  final String emoji;
  final String contract;

  const _NftCollection({
    required this.name,
    required this.emoji,
    required this.contract,
  });
}

const _popularCollections = [
  _NftCollection(
    name: 'BAYC',
    emoji: '🐒',
    contract: '0xBC4CA0EdA7647A8aB7C2061c2E118A18a936f13D',
  ),
  _NftCollection(
    name: 'CryptoPunks',
    emoji: '👾',
    contract: '0xb47e3cd837dDF8e4c57F05d70Ab865de6e193BBB',
  ),
  _NftCollection(
    name: 'Azuki',
    emoji: '🌸',
    contract: '0xED5AF388653567Af2F388E6224dC7C4b3241C544',
  ),
  _NftCollection(
    name: 'Doodles',
    emoji: '🎨',
    contract: '0x8a90CAb2b38dba80c64b7734e58Ee1dB38B8992e',
  ),
  _NftCollection(
    name: 'CloneX',
    emoji: '🤖',
    contract: '0x49cF6f5d44E70224e2E23fDcdd2C053F30aDA28B',
  ),
  _NftCollection(
    name: 'Moonbirds',
    emoji: '🦉',
    contract: '0x23581767a106ae21c074b2276D25e5C3e136a68b',
  ),
];
