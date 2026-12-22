part of '../../n42_chat.dart';

/// N42 Chat 入口Widget
///
/// 根据登录状态自动切换页面：
/// - 检查中：显示加载页
/// - 已登录：显示会话列表
/// - 未登录：显示欢迎页面
class _N42ChatEntryWidget extends StatefulWidget {
  const _N42ChatEntryWidget();

  @override
  State<_N42ChatEntryWidget> createState() => _N42ChatEntryWidgetState();
}

class _N42ChatEntryWidgetState extends State<_N42ChatEntryWidget> {
  Locale _currentLocale = _N42ThemeManager._locale;
  FontSize _fontSize = N42Chat.fontSize;

  // 嵌套 Navigator：承载 chat 内部所有 push 的子页面，使其留在
  // _wrapChatPresentation 的 Theme + textScaler 缩放层之下（否则会逃到
  // 宿主根 Navigator 而丢失字体缩放与主题）。
  final GlobalKey<NavigatorState> _nestedNavKey = GlobalKey<NavigatorState>();
  final HeroController _heroController = HeroController();

  void _onLocaleChanged(Locale locale) {
    if (mounted) setState(() => _currentLocale = locale);
  }

  void _onThemeChanged(ThemeMode _) {
    if (mounted) setState(() {});
  }

  void _onFontSizeChanged(FontSize fontSize) {
    if (mounted) setState(() => _fontSize = fontSize);
  }

  Future<void> _loadAppearanceSettings() async {
    try {
      final appearanceSettings = await N42Chat.getSavedAppearanceSettings();
      if (!mounted) return;
      // 宿主接管明暗模式时不要用自存值覆盖宿主下发的 themeMode，
      // 否则每次打开 chat 都会把宿主设置还原。字体大小仍由 chat 自身管理。
      if (!N42Chat.hostControlsAppearance) {
        N42Chat.setThemeMode(appearanceSettings.themeMode);
      }
      N42Chat.setFontSize(appearanceSettings.fontSize);
    } catch (e) {
      debugLog('N42Chat: Failed to load appearance settings: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    N42Chat.addLocaleListener(_onLocaleChanged);
    N42Chat.addThemeListener(_onThemeChanged);
    N42Chat.addFontSizeListener(_onFontSizeChanged);
    unawaited(_loadAppearanceSettings());
    // 检查当前登录状态
    N42Chat.authBloc.add(const AuthCheckRequested());
  }

  @override
  void dispose() {
    N42Chat.removeLocaleListener(_onLocaleChanged);
    N42Chat.removeThemeListener(_onThemeChanged);
    N42Chat.removeFontSizeListener(_onFontSizeChanged);
    _heroController.dispose();
    super.dispose();
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: N42Chat.authBloc,
          child: const LoginPage(),
        ),
      ),
    );
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: N42Chat.authBloc,
          child: const RegisterPage(),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _wrapChatPresentation(
      context,
      locale: _currentLocale,
      fontSize: _fontSize,
      // 嵌套 Navigator：chat 内部所有 push（会话/设置等）都进入本层导航栈，
      // 从而继承上方 _wrapChatPresentation 的 Theme + textScaler，字体缩放
      // 与主题在子页面同样生效。NavigatorPopHandler 把系统返回键优先转交
      // 嵌套栈；当嵌套栈已在根（无可弹）时放行给外层，弹出整个 chat 路由。
      child: BlocProvider.value(
        value: N42Chat.authBloc,
        child: AccountScopedNavigationBoundary(
          authBloc: N42Chat.authBloc,
          navigatorKey: _nestedNavKey,
          child: NavigatorPopHandler(
            onPopWithResult: (_) => _nestedNavKey.currentState?.maybePop(),
            child: Navigator(
              key: _nestedNavKey,
              observers: [_heroController],
              onGenerateRoute: (settings) => MaterialPageRoute<void>(
                settings: settings,
                builder: (context) => BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    // 检查中或初始状态 - 显示加载
                    if (state.status == AuthStatus.initial ||
                        state.status == AuthStatus.checking) {
                      return const _LoadingPage();
                    }

                    // 已登录 - 显示主框架（微信风格底部Tab）
                    if (state.isAuthenticated) {
                      return ChatMainPage(
                        key: ValueKey(state.user?.userId),
                        onBackToMain: () {
                          N42Chat.requestBackToHost(context);
                        },
                      );
                    }

                    // 未登录 - 显示欢迎页面
                    return WelcomePage(
                      onLogin: () => _navigateToLogin(context),
                      onRegister: () => _navigateToRegister(context),
                      onBack: () => N42Chat.requestBackToHost(context),
                      onTermsOfService: () => _launchUrl(
                        N42Chat._config?.termsOfServiceUrl ??
                            'https://www.n42.world/static/terms_of_use.html',
                      ),
                      onPrivacyPolicy: () => _launchUrl(
                        N42Chat._config?.privacyPolicyUrl ??
                            'https://www.n42.world/static/terms_of_use.html',
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Owns the navigation lifetime of routes that contain account-scoped state.
///
/// Pushed chat routes can hold room timelines and blocs. Replacing only the
/// root page leaves those routes alive, so switching identities must return the
/// package navigator to its root and dispose the previous account's routes.
class AccountScopedNavigationBoundary extends StatelessWidget {
  final AuthBloc authBloc;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const AccountScopedNavigationBoundary({
    super.key,
    required this.authBloc,
    required this.navigatorKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      bloc: authBloc,
      listenWhen: (previous, current) {
        final previousUserId = previous.user?.userId;
        final currentUserId = current.user?.userId;
        return current.isAuthenticated &&
            previousUserId != null &&
            currentUserId != null &&
            previousUserId != currentUserId;
      },
      listener: (context, _) {
        // The account picker also closes itself on success. Reset after its
        // listener has completed so the two pops cannot race and over-pop the
        // package navigator or its host route.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          navigatorKey.currentState?.popUntil((route) => route.isFirst);
        });
      },
      child: child,
    );
  }
}

/// 加载页面
class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.navBarColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF5B6CFF),
                borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
              ),
              child: const Icon(
                Icons.chat_bubble_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            Text(
              'N42 Chat',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimaryOf(isDark),
              ),
            ),
            const SizedBox(height: AppDimensions.spacing),
            const SizedBox(
              width: AppDimensions.spacingXL,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5B6CFF)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _N42ChatBootstrapWidget extends StatefulWidget {
  const _N42ChatBootstrapWidget();

  @override
  State<_N42ChatBootstrapWidget> createState() =>
      _N42ChatBootstrapWidgetState();
}

class _N42ChatBootstrapWidgetState extends State<_N42ChatBootstrapWidget> {
  @override
  void initState() {
    super.initState();
    _waitForInitialization();
  }

  Future<void> _waitForInitialization() async {
    final pendingInitialization = N42Chat._initCompleter;
    if (pendingInitialization == null) return;
    try {
      await pendingInitialization.future;
    } catch (_) {}
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (N42Chat.isInitialized) {
      return const _N42ChatEntryWidget();
    }
    if (N42Chat._initCompleter != null) {
      return const _LoadingPage();
    }
    return const _NotInitializedPage();
  }
}

class _N42ProfileBootstrapWidget extends StatefulWidget {
  final bool showAppBar;

  const _N42ProfileBootstrapWidget({required this.showAppBar});

  @override
  State<_N42ProfileBootstrapWidget> createState() =>
      _N42ProfileBootstrapWidgetState();
}

class _N42ProfileBootstrapWidgetState
    extends State<_N42ProfileBootstrapWidget> {
  @override
  void initState() {
    super.initState();
    _waitForInitialization();
  }

  Future<void> _waitForInitialization() async {
    final pendingInitialization = N42Chat._initCompleter;
    if (pendingInitialization == null) return;
    try {
      await pendingInitialization.future;
    } catch (_) {}
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (N42Chat.isInitialized) {
      return _N42ProfileEntryWidget(showAppBar: widget.showAppBar);
    }
    if (N42Chat._initCompleter != null) {
      return const _LoadingPage();
    }
    return const _NotInitializedPage();
  }
}

/// 未初始化错误页面
class _NotInitializedPage extends StatefulWidget {
  const _NotInitializedPage();

  @override
  State<_NotInitializedPage> createState() => _NotInitializedPageState();
}

class _NotInitializedPageState extends State<_NotInitializedPage> {
  bool _isRetrying = false;

  Future<void> _retry() async {
    if (_isRetrying) return;

    setState(() {
      _isRetrying = true;
    });

    try {
      // 尝试重新初始化
      await N42Chat.initialize(N42Chat.config ?? const N42ChatConfig());
      // 如果成功，触发重建
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugLog('N42Chat retry initialization failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isRetrying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 如果已初始化，返回正常的入口Widget
    if (N42Chat.isInitialized) {
      return const _N42ChatEntryWidget();
    }

    final isDark = context.isDarkMode;
    final bgColor = context.navBarColor;
    final textColor = AppColors.textPrimaryOf(isDark);
    final subtitleColor = AppColors.textSecondaryOf(isDark);

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingXXL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Colors.orange,
                  size: 40,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXL),
              Text(
                'N42 Chat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              Text(
                S.of(context)?.ui3ChatInitFailed ??
                    'Chat initialization failed',
                style: TextStyle(fontSize: 16, color: subtitleColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.spacingS),
              Text(
                S.of(context)?.ui3CheckNetworkRetry ??
                    'Please check your network and try again',
                style: TextStyle(fontSize: 14, color: subtitleColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.spacingXXL),
              SizedBox(
                width: 160,
                height: 44,
                child: ElevatedButton(
                  onPressed: _isRetrying ? null : _retry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryFillOf(context),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusM,
                      ),
                    ),
                    elevation: 0,
                  ),
                  child: _isRetrying
                      ? const SizedBox(
                          width: AppDimensions.spacingL,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          S.of(context)?.commonRetry ?? 'Retry',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// N42 个人资料入口 Widget
///
/// 根据登录状态自动切换页面：
/// - 已登录：显示个人资料页
/// - 未登录：显示欢迎页面（引导登录）
class _N42ProfileEntryWidget extends StatefulWidget {
  final bool showAppBar;

  const _N42ProfileEntryWidget({this.showAppBar = true});

  @override
  State<_N42ProfileEntryWidget> createState() => _N42ProfileEntryWidgetState();
}

class _N42ProfileEntryWidgetState extends State<_N42ProfileEntryWidget> {
  Locale _currentLocale = _N42ThemeManager._locale;
  FontSize _fontSize = N42Chat.fontSize;

  @override
  void initState() {
    super.initState();
    N42Chat.addLocaleListener(_onLocaleChanged);
    N42Chat.addThemeListener(_onThemeChanged);
    N42Chat.addFontSizeListener(_onFontSizeChanged);
    unawaited(_loadAppearanceSettings());
    // 检查当前登录状态
    N42Chat.authBloc.add(const AuthCheckRequested());
  }

  void _onLocaleChanged(Locale locale) {
    if (mounted) setState(() => _currentLocale = locale);
  }

  void _onThemeChanged(ThemeMode _) {
    if (mounted) setState(() {});
  }

  void _onFontSizeChanged(FontSize fontSize) {
    if (mounted) setState(() => _fontSize = fontSize);
  }

  Future<void> _loadAppearanceSettings() async {
    try {
      final appearanceSettings = await N42Chat.getSavedAppearanceSettings();
      if (!mounted) return;
      // 宿主接管明暗模式时不要用自存值覆盖宿主下发的 themeMode，
      // 否则每次打开 chat 都会把宿主设置还原。字体大小仍由 chat 自身管理。
      if (!N42Chat.hostControlsAppearance) {
        N42Chat.setThemeMode(appearanceSettings.themeMode);
      }
      N42Chat.setFontSize(appearanceSettings.fontSize);
    } catch (e) {
      debugLog('N42Chat: Failed to load appearance settings: $e');
    }
  }

  @override
  void dispose() {
    N42Chat.removeLocaleListener(_onLocaleChanged);
    N42Chat.removeThemeListener(_onThemeChanged);
    N42Chat.removeFontSizeListener(_onFontSizeChanged);
    super.dispose();
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: N42Chat.authBloc,
          child: const LoginPage(),
        ),
      ),
    );
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: N42Chat.authBloc,
          child: const RegisterPage(),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _wrapChatPresentation(
      context,
      locale: _currentLocale,
      fontSize: _fontSize,
      child: BlocProvider.value(
        value: N42Chat.authBloc,
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            // 检查中或初始状态 - 显示加载
            if (state.status == AuthStatus.initial ||
                state.status == AuthStatus.checking) {
              return const _LoadingPage();
            }

            // 已登录 - 显示个人资料页
            if (state.isAuthenticated) {
              return ProfilePage(
                key: ValueKey(state.user?.userId),
                showAppBar: widget.showAppBar,
              );
            }

            // 未登录 - 显示欢迎页面
            return WelcomePage(
              onLogin: () => _navigateToLogin(context),
              onRegister: () => _navigateToRegister(context),
              onBack: () => N42Chat.requestBackToHost(context),
              onTermsOfService: () => _launchUrl(
                N42Chat._config?.termsOfServiceUrl ??
                    'https://www.n42.world/static/terms_of_use.html',
              ),
              onPrivacyPolicy: () => _launchUrl(
                N42Chat._config?.privacyPolicyUrl ??
                    'https://www.n42.world/static/terms_of_use.html',
              ),
            );
          },
        ),
      ),
    );
  }
}

double _fontPreferenceScale(FontSize fontSize) {
  switch (fontSize) {
    case FontSize.small:
      return 0.94;
    case FontSize.medium:
      return 1.0;
    case FontSize.large:
      return 1.06;
    case FontSize.extraLarge:
      return 1.12;
  }
}

Widget _wrapChatPresentation(
  BuildContext context, {
  required Widget child,
  required FontSize fontSize,
  Locale? locale,
}) {
  final mediaQuery = MediaQuery.of(context);
  final parentTheme = Theme.of(context);
  final useDark = N42Chat.isDarkMode(context);
  final fallbackTheme = useDark
      ? N42ChatTheme.wechatDark().toThemeData()
      : N42ChatTheme.wechatLight().toThemeData();
  final baseTheme =
      parentTheme.brightness == (useDark ? Brightness.dark : Brightness.light)
      ? parentTheme
      : fallbackTheme.copyWith(
          colorScheme: fallbackTheme.colorScheme.copyWith(
            primary: parentTheme.colorScheme.primary,
            secondary: parentTheme.colorScheme.secondary,
          ),
          primaryColor: parentTheme.colorScheme.primary,
          textTheme: parentTheme.textTheme,
          primaryTextTheme: parentTheme.primaryTextTheme,
          iconTheme: parentTheme.iconTheme,
          platform: parentTheme.platform,
          visualDensity: parentTheme.visualDensity,
          materialTapTargetSize: parentTheme.materialTapTargetSize,
          pageTransitionsTheme: parentTheme.pageTransitionsTheme,
        );
  final scaler = ChatPreferenceTextScaler(
    mediaQuery.textScaler,
    _fontPreferenceScale(fontSize),
  );
  final scopedTheme = buildChatAppearanceTheme(baseTheme, textScaler: scaler);
  Widget wrappedChild = Theme(
    data: scopedTheme,
    child: MediaQuery(
      data: mediaQuery.copyWith(textScaler: scaler),
      // Chat 内部所有页面都在同一个嵌套 Navigator 中，最外层统一包一次
      // SafeArea 即可覆盖横屏刘海 / 灵动岛的左右与上下安全区，避免逐页
      // 遗漏（包括 AppBar 右侧按钮与底部导航栏）。已单独使用 SafeArea 的
      // 页面因 MediaQuery padding 已被移除，不会产生重复内边距。
      child: SafeArea(child: child),
    ),
  );

  if (locale != null) {
    wrappedChild = Localizations.override(
      context: context,
      locale: locale,
      delegates: S.localizationsDelegates,
      child: wrappedChild,
    );
  }

  // SafeArea 本身透明，安全区外的窄条需要铺上聊天背景，避免透出下层页面。
  return ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: wrappedChild,
  );
}
