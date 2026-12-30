import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/services/moment_location_resolver.dart';
import '../../widgets/common/common_widgets.dart';

/// 位置选择页面（微信风格）
class ChatLocationPickerPage extends StatefulWidget {
  const ChatLocationPickerPage({super.key, this.tileProvider});

  final TileProvider? tileProvider;

  @override
  State<ChatLocationPickerPage> createState() => _ChatLocationPickerPageState();
}

class _ChatLocationPickerPageState extends State<ChatLocationPickerPage> {
  final _searchController = TextEditingController();
  Position? _currentPosition;
  String _currentAddress = '';
  bool _isLoading = true;
  String? _errorMessage;

  // 地图控制器
  final MapController _mapController = MapController();

  // 地图中心点（拖动地图时更新）
  LatLng? _mapCenter;

  // 附近地点列表
  List<NearbyPlace> _nearbyPlaces = [];
  int _selectedPlaceIndex = 0;
  int _searchGeneration = 0;
  bool _searching = false;
  bool _searchFailed = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _searchGeneration++;
    _searchDebounce?.cancel();
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // 检查位置服务
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              S.of(context)?.chatLocationServiceNotEnabled ??
              'Location service not enabled';
        });
        return;
      }

      // 检查权限
      LocationPermission permission = await Geolocator.checkPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (!mounted) return;
        if (permission == LocationPermission.denied) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                S.of(context)?.chatLocationPermissionDenied ??
                'Location permission denied';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              S.of(context)?.chatLocationPermissionDeniedPermanent ??
              'Location permission permanently denied';
        });
        return;
      }

      // 获取当前位置
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _mapCenter = LatLng(position.latitude, position.longitude);
      });

      // 获取地址
      await _getAddressFromPosition(position);

      if (!mounted) return;
      // 生成附近地点
      _generateNearbyPlaces(position);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            S.of(context)?.chatGetLocationFailed(e.toString()) ??
            'Failed to get location: $e';
      });
    }
  }

  Future<void> _getAddressFromPosition(Position position) async {
    final location = await resolveMomentLocation(
      position.latitude,
      position.longitude,
    );
    if (!mounted) return;
    setState(() {
      _currentAddress =
          location.address ??
          '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    });
  }

  /// 搜索地点（使用 geocoding）
  Timer? _searchDebounce;

  void _searchPlaces(String query) {
    _searchDebounce?.cancel();
    final generation = ++_searchGeneration;
    if (query.trim().isEmpty) {
      // 清空搜索时恢复附近地点
      setState(() {
        _searching = _searchFailed = false;
        if (_currentPosition != null) _generateNearbyPlaces(_currentPosition!);
      });
      return;
    }

    if (!_searching || _searchFailed) {
      setState(() {
        _searching = true;
        _searchFailed = false;
      });
    }
    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final geocoder = geocoding.Geocoding();
        final locations = await geocoder.locationFromAddress(query);
        if (!mounted || generation != _searchGeneration) return;

        final results = <NearbyPlace>[];
        for (final loc in locations.take(5)) {
          final placemarks = await geocoder.placemarkFromCoordinates(
            loc.latitude,
            loc.longitude,
          );
          final pm = placemarks.isNotEmpty ? placemarks.first : null;
          results.add(
            NearbyPlace(
              name: pm?.name ?? query,
              address: [
                pm?.street,
                pm?.locality,
                pm?.country,
              ].where((s) => s != null && s.isNotEmpty).join(', '),
              latitude: loc.latitude,
              longitude: loc.longitude,
              icon: Icons.location_on,
            ),
          );
        }

        if (mounted && generation == _searchGeneration) {
          setState(() {
            _searching = false;
            _nearbyPlaces = results;
            _selectedPlaceIndex = 0;
          });
          // 移动地图到第一个搜索结果
          if (results.isNotEmpty) {
            _mapController.move(
              LatLng(results.first.latitude, results.first.longitude),
              15.0,
            );
          }
        }
      } catch (e) {
        debugLog('Place search error: $e');
        if (mounted && generation == _searchGeneration) {
          setState(() {
            _searching = false;
            _searchFailed = true;
            // Nothing is listed now, so Send must use the visible pin.
            _nearbyPlaces = [];
            _selectedPlaceIndex = -1;
          });
        }
      }
    });
  }

  void _generateNearbyPlaces(Position position) {
    final l10n = S.of(context);
    final myLocation = l10n?.chatMyLocation ?? 'My Location';
    _selectedPlaceIndex = 0;

    _nearbyPlaces = [
      NearbyPlace(
        name: myLocation,
        address: _currentAddress,
        latitude: position.latitude,
        longitude: position.longitude,
        icon: Icons.my_location,
      ),
    ];
  }

  Future<void> _confirmLocation() async {
    if (_currentPosition == null || _isLoading) return;

    final selectedPlace =
        _selectedPlaceIndex >= 0 && _selectedPlaceIndex < _nearbyPlaces.length
        ? _nearbyPlaces[_selectedPlaceIndex]
        : null;

    final latitude =
        selectedPlace?.latitude ??
        _mapCenter?.latitude ??
        _currentPosition!.latitude;
    final longitude =
        selectedPlace?.longitude ??
        _mapCenter?.longitude ??
        _currentPosition!.longitude;
    var address = selectedPlace?.address;
    if (address == null || address.isEmpty) {
      setState(() => _isLoading = true);
      final location = await resolveMomentLocation(latitude, longitude);
      if (!mounted) return;
      address =
          location.address ??
          '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
    }
    if (!mounted) return;
    Navigator.pop(context, {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      // A point picked on the map has no name; it is not "my location".
      'name': selectedPlace?.name ?? address,
    });
  }

  void _moveToCurrentLocation() {
    final position = _currentPosition;
    if (position == null) return;
    _searchDebounce?.cancel();
    _searchGeneration++;
    _searchController.clear();
    setState(() {
      _searching = _searchFailed = false;
      _mapCenter = LatLng(position.latitude, position.longitude);
      _generateNearbyPlaces(position);
    });
    _mapController.move(_mapCenter!, 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _currentPosition != null && !_isLoading;
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        leading: IconButton(
          tooltip: S.of(context)?.commonClose ?? 'Close',
          icon: Icon(Icons.close, color: context.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: S.of(context)?.chatLocationTitle ?? 'Location',
        actions: [
          TextButton(
            onPressed: canSend ? _confirmLocation : null,
            child: Text(
              S.of(context)?.chatSendButton ?? 'Send',
              style: AppTextStyles.headlineSmall.copyWith(
                color: canSend
                    ? AppColors.primaryOf(context)
                    : context.textSecondary,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _errorMessage != null
          ? N42EmptyState(
              icon: Icons.location_off_outlined,
              title: _errorMessage,
              buttonText: S.of(context)?.commonRetry ?? 'Retry',
              onButtonPressed: _getCurrentLocation,
            )
          : Column(
              children: [
                Expanded(child: _buildMap()),
                _buildSearchField(),
                Expanded(child: _buildPlaces()),
              ],
            ),
    );
  }

  /// Same regions as the loaded page: the map, then the list below it.
  Widget _buildLoading() {
    return Column(
      children: [
        Expanded(
          child: ColoredBox(
            color: AppColors.placeholderOf(context.isDarkMode),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: AppDimensions.spacing),
                  Text(
                    S.of(context)?.chatGettingLocation ?? 'Getting location...',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _buildMap() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _mapCenter ?? const LatLng(0, 0),
            initialZoom: 15.0,
            onPositionChanged: (pos, hasGesture) {
              if (!hasGesture) return;
              _mapCenter = pos.center;
              // Runs on every frame of a pan; only the first one changes
              // something on screen.
              if (_selectedPlaceIndex != -1) {
                setState(() => _selectedPlaceIndex = -1);
              }
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.n42.wallet',
              tileProvider: widget.tileProvider,
            ),
          ],
        ),
        // 中心固定 pin（地图拖动时 pin 不动）
        const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: AppDimensions.spacingL),
            child: Icon(Icons.location_on, color: AppColors.error, size: 40),
          ),
        ),
        // 重新定位按钮
        Positioned(
          right: AppDimensions.spacing,
          bottom: AppDimensions.spacing,
          child: FloatingActionButton.small(
            heroTag: 'relocate',
            tooltip: S.of(context)?.chatMyLocation ?? 'My location',
            onPressed: _moveToCurrentLocation,
            elevation: 0,
            backgroundColor: context.surfaceColor,
            child: Icon(Icons.my_location, color: AppColors.primaryOf(context)),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: S.of(context)?.chatSearchLocation ?? 'Search location',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searching
              ? const SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: SizedBox.square(
                      dimension: AppDimensions.spacingL,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : null,
          filled: true,
          fillColor: context.surfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
        ),
        onChanged: _searchPlaces,
      ),
    );
  }

  Widget _buildPlaces() {
    if (_searchFailed) {
      return N42EmptyState(
        title: S.of(context)?.searchError ?? 'Search Error',
        buttonText: S.of(context)?.commonRetry ?? 'Retry',
        onButtonPressed: () => _searchPlaces(_searchController.text),
      );
    }
    if (_nearbyPlaces.isEmpty) {
      return N42EmptyState(
        title: S.of(context)?.searchNoResults ?? 'No Results',
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        0,
        AppDimensions.spacing,
        AppDimensions.spacing + MediaQuery.paddingOf(context).bottom,
      ),
      // At most five results, so there is nothing to gain from a lazy list.
      child: Container(
        decoration: chatCardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final (index, place) in _nearbyPlaces.indexed)
                _buildPlaceTile(index, place),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceTile(int index, NearbyPlace place) {
    final isSelected = index == _selectedPlaceIndex;
    return ListTile(
      selected: isSelected,
      leading: Icon(
        place.icon,
        color: isSelected
            ? AppColors.primaryOf(context)
            : context.textSecondary,
      ),
      title: Text(
        place.name,
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
      ),
      subtitle: Text(
        place.address,
        style: AppTextStyles.bodySmall.copyWith(color: context.textSupporting),
      ),
      trailing: isSelected
          ? Icon(Icons.check, color: AppColors.primaryOf(context))
          : null,
      onTap: () {
        setState(() => _selectedPlaceIndex = index);
        // 移动地图到选中的地点
        _mapController.move(LatLng(place.latitude, place.longitude), 15.0);
      },
    );
  }
}

/// 附近地点数据类
class NearbyPlace {
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final IconData icon;

  NearbyPlace({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.icon,
  });
}

/// 位置详情页面 - 微信/WhatsApp风格
class ChatLocationDetailPage extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String locationName;

  const ChatLocationDetailPage({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.locationName,
  });

  @override
  State<ChatLocationDetailPage> createState() => _ChatLocationDetailPageState();
}

class _ChatLocationDetailPageState extends State<ChatLocationDetailPage> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final center = LatLng(widget.latitude, widget.longitude);

    return Scaffold(
      backgroundColor: context.pageBackground,
      body: Stack(
        children: [
          // 全屏地图
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: center, initialZoom: 15.0),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.n42.wallet',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 56,
                      height: 56,
                      child: Center(
                        child: Icon(
                          Icons.location_on,
                          color: AppColors.primaryOf(context),
                          size: 40,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 顶部导航栏
          Positioned(
            top: MediaQuery.paddingOf(context).top,
            left: AppDimensions.spacingS,
            child: IconButton.filled(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: context.surfaceColor,
                foregroundColor: context.textPrimary,
                minimumSize: const Size.square(44),
              ),
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            ),
          ),
          // 底部位置信息卡片
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.cardRadius),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacing),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.locationName,
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingXS),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${widget.latitude.toStringAsFixed(6)}, ${widget.longitude.toStringAsFixed(6)}',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: context.textSupporting,
                              ),
                            ),
                          ),
                          // 复制坐标
                          TextButton.icon(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: Text(S.of(context)?.chatCopy ?? 'Copy'),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text:
                                      '${widget.latitude}, ${widget.longitude}',
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    S.of(context)?.commonCopiedToClipboard ??
                                        'Copied to clipboard',
                                  ),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.spacing),
                      // 在地图中打开
                      N42Button.primary(
                        text: S.of(context)?.chatMapPreview ?? 'Open in Maps',
                        icon: Icons.navigation_rounded,
                        size: N42ButtonSize.large,
                        onPressed: () async {
                          final url =
                              'https://maps.google.com/?q=${widget.latitude},${widget.longitude}';
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
