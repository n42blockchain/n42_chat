import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get_it/get_it.dart';
import 'package:latlong2/latlong.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/live_location_entity.dart';
import '../../blocs/live_location/live_location_bloc.dart';
import '../../blocs/live_location/live_location_event.dart';
import '../../blocs/live_location/live_location_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 实时位置共享页面
class LiveLocationPage extends StatelessWidget {
  final String roomId;

  const LiveLocationPage({super.key, required this.roomId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LiveLocationBloc>(
      create: (_) =>
          GetIt.instance<LiveLocationBloc>()
            ..add(ObserveLiveLocationRoom(roomId: roomId)),
      child: BlocConsumer<LiveLocationBloc, LiveLocationState>(
        listenWhen: (previous, current) =>
            current.error != null && previous.error != current.error,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(_errorText(context, state.error!))),
          ),
        buildWhen: (previous, current) =>
            previous.activeSharings != current.activeSharings ||
            previous.isSharing != current.isSharing,
        builder: (context, state) {
          return _LiveLocationView(roomId: roomId, state: state);
        },
      ),
    );
  }

  /// The bloc reports the reason in English; show the localized one.
  static String _errorText(BuildContext context, String error) {
    final l10n = S.of(context);
    if (l10n == null) return error;
    if (error.startsWith('Location services')) {
      return l10n.chatLocationServiceNotEnabled;
    }
    if (error.startsWith('Location permission permanently')) {
      return l10n.chatLocationPermissionDeniedPermanent;
    }
    if (error.startsWith('Location permission')) {
      return l10n.chatLocationPermissionDenied;
    }
    return l10n.chatGetLocationFailed(error);
  }
}

class _LiveLocationView extends StatefulWidget {
  final String roomId;
  final LiveLocationState state;

  const _LiveLocationView({required this.roomId, required this.state});

  @override
  State<_LiveLocationView> createState() => _LiveLocationViewState();
}

class _LiveLocationViewState extends State<_LiveLocationView> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(_LiveLocationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The map opens before the first sharer is known, on 0°, 0°. Go to the
    // people once; later updates must not fight the user's own panning.
    if (oldWidget.state.activeSharings.isEmpty &&
        widget.state.activeSharings.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.state.activeSharings.isNotEmpty) {
          _mapController.move(_computeCenter(), 14.0);
        }
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  /// 计算所有用户位置的中心点
  LatLng _computeCenter() {
    final sharings = widget.state.activeSharings.values.toList();
    if (sharings.isEmpty) return const LatLng(0, 0);
    if (sharings.length == 1) {
      return LatLng(sharings.first.latitude, sharings.first.longitude);
    }
    double latSum = 0, lngSum = 0;
    for (final loc in sharings) {
      latSum += loc.latitude;
      lngSum += loc.longitude;
    }
    return LatLng(latSum / sharings.length, lngSum / sharings.length);
  }

  /// 为每个分享者生成 Marker
  List<Marker> _buildMarkers() {
    return widget.state.activeSharings.values.map((location) {
      return Marker(
        point: LatLng(location.latitude, location.longitude),
        width: 48,
        height: 48,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              shape: BoxShape.circle,
            ),
            child: N42Avatar(
              imageUrl: location.avatarUrl,
              name: location.displayName,
              size: 36,
              borderRadius: 18,
            ),
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final center = _computeCenter();
    final markers = _buildMarkers();

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.liveLocation ?? 'Live Location',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: Column(
        children: [
          // 地图区域
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: widget.state.activeSharings.isEmpty ? 2.0 : 14.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.n42.wallet',
                ),
                if (markers.isNotEmpty) MarkerLayer(markers: markers),
              ],
            ),
          ),

          // 底部面板
          _buildBottomPanel(context),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context) {
    final sharings = widget.state.activeSharings.values.toList();
    return Material(
      color: context.surfaceColor,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacing,
                AppDimensions.spacing,
                AppDimensions.spacingS,
              ),
              child: Text(
                S.of(context)?.liveLocationSharingCount(sharings.length) ??
                    '${sharings.length} people sharing location',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSupporting,
                ),
              ),
            ),
            // Bounded, so that a large group never pushes the map away.
            if (sharings.isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.3,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: sharings.length,
                  itemBuilder: (context, index) =>
                      _buildSharingItem(context, sharings[index]),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingS,
                AppDimensions.spacing,
                AppDimensions.spacing,
              ),
              child: widget.state.isSharing
                  ? N42Button.danger(
                      text: S.of(context)?.stopLiveLocation ?? 'Stop Sharing',
                      size: N42ButtonSize.large,
                      onPressed: () => context.read<LiveLocationBloc>().add(
                        StopLiveLocation(roomId: widget.roomId),
                      ),
                    )
                  : N42Button.primary(
                      text:
                          S.of(context)?.startLiveLocation ??
                          'Share My Location',
                      size: N42ButtonSize.large,
                      onPressed: () => _showDurationPicker(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSharingItem(BuildContext context, LiveLocationEntity location) {
    return ListTile(
      leading: N42Avatar(
        imageUrl: location.avatarUrl,
        name: location.displayName,
        size: AppDimensions.avatarSizeChat,
        borderRadius: AppDimensions.radiusL,
      ),
      title: Text(
        location.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
      ),
      subtitle: Text(
        _formatRemaining(context, location),
        style: AppTextStyles.bodySmall.copyWith(color: context.textSupporting),
      ),
      trailing: Icon(
        Icons.my_location,
        color: AppColors.primaryOf(context),
        size: 20,
      ),
      onTap: () {
        // 点击用户名片时移动地图到该用户位置
        _mapController.move(
          LatLng(location.latitude, location.longitude),
          15.0,
        );
      },
    );
  }

  String _formatRemaining(BuildContext context, LiveLocationEntity location) {
    final data = location.remainingTimeData;
    final l10n = S.of(context);
    switch (data.type) {
      case 'expired':
        return l10n?.locationExpired ?? 'Expired';
      case 'seconds':
        return l10n?.secondsRemaining(data.values[0]) ?? '${data.values[0]}s';
      case 'minutes':
        return l10n?.minutesRemaining(data.values[0]) ?? '${data.values[0]}min';
      case 'hoursMinutes':
        return l10n?.hoursMinutesRemaining(data.values[0], data.values[1]) ??
            '${data.values[0]}h ${data.values[1]}min';
      default:
        return '';
    }
  }

  void _showDurationPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Text(
                S.of(context)?.selectDuration ?? 'Select Duration',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ),
            ListTile(
              title: Text(S.of(context)?.minutes15 ?? '15 minutes'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.read<LiveLocationBloc>().add(
                  StartLiveLocation(roomId: widget.roomId, durationMinutes: 15),
                );
              },
            ),
            ListTile(
              title: Text(S.of(context)?.minutes30 ?? '30 minutes'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.read<LiveLocationBloc>().add(
                  StartLiveLocation(roomId: widget.roomId, durationMinutes: 30),
                );
              },
            ),
            ListTile(
              title: Text(S.of(context)?.hour1 ?? '1 hour'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.read<LiveLocationBloc>().add(
                  StartLiveLocation(roomId: widget.roomId, durationMinutes: 60),
                );
              },
            ),
            ListTile(
              title: Text(S.of(context)?.hours8 ?? '8 hours'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.read<LiveLocationBloc>().add(
                  StartLiveLocation(
                    roomId: widget.roomId,
                    durationMinutes: 480,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
