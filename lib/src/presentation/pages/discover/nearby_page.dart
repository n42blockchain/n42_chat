import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/utils/friendly_display_name.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/moment_entity.dart';
import '../../../domain/repositories/moment_repository.dart';
import '../../../n42_chat.dart';
import '../../widgets/common/common_widgets.dart';
import 'directory_list.dart';

/// A coarse coordinate used by Nearby. Keeping the location loader injectable
/// makes the privacy and sorting behaviour testable without a platform plugin.
class NearbyCoordinate {
  final double latitude;
  final double longitude;

  const NearbyCoordinate(this.latitude, this.longitude);
}

/// A reason the location could not be read, already worded for the user.
class _LocationException implements Exception {
  final String message;

  const _LocationException(this.message);
}

typedef NearbyLocationLoader = Future<NearbyCoordinate> Function();

/// Privacy-preserving nearby discovery.
///
/// N42 does not publish continuous device presence. The page only reads the
/// current location after an explicit tap and compares it with locations that
/// people deliberately attached to *public* Moments. Exact coordinates are
/// never rendered; only rounded distance bands are shown.
class NearbyPage extends StatefulWidget {
  final IMomentRepository? momentRepository;
  final NearbyLocationLoader? locationLoader;

  const NearbyPage({super.key, this.momentRepository, this.locationLoader});

  @override
  State<NearbyPage> createState() => _NearbyPageState();
}

class _NearbyPageState extends State<NearbyPage> {
  bool _enabled = false;
  bool _loading = false;
  String? _error;
  List<_NearbyPerson> _people = const [];

  IMomentRepository get _repository =>
      widget.momentRepository ?? getIt<IMomentRepository>();

  Future<void> _enableAndLoad() async {
    if (_loading) return;
    setState(() {
      _enabled = true;
      _loading = true;
      _error = null;
    });

    try {
      final current = await (widget.locationLoader ?? _loadDeviceLocation)();
      final moments = await _repository.getMoments(limit: 100);
      final latestByUser = <String, _NearbyPerson>{};

      for (final moment in moments) {
        final location = moment.location;
        if (location == null ||
            moment.isDeleted ||
            moment.visibility != MomentVisibility.public ||
            moment.userId.isEmpty) {
          continue;
        }

        final distance = Geolocator.distanceBetween(
          current.latitude,
          current.longitude,
          location.latitude,
          location.longitude,
        );
        final candidate = _NearbyPerson(
          moment: moment,
          distanceMeters: distance,
        );
        final existing = latestByUser[moment.userId];
        if (existing == null ||
            moment.timestamp.isAfter(existing.moment.timestamp)) {
          latestByUser[moment.userId] = candidate;
        }
      }

      final people = latestByUser.values.toList()
        ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
      if (!mounted) return;
      setState(() {
        _people = people;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is _LocationException
            ? error.message
            : S.of(context)?.ui3CheckNetworkRetry ??
                  'Check your network and try again';
        _loading = false;
      });
    }
  }

  Future<NearbyCoordinate> _loadDeviceLocation() async {
    // Read strings before the first await (no BuildContext across gaps).
    final l10n = S.of(context);
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw _LocationException(
        l10n?.ui3LocationServicesOff ?? 'Location Services are turned off',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw _LocationException(
        l10n?.ui3LocationPermissionDenied ?? 'Location permission was denied',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw _LocationException(
        l10n?.ui3EnableLocationInSettings ??
            'Enable location permission in system settings',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return NearbyCoordinate(position.latitude, position.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final title = S.of(context)?.discoverNearbyPeople ?? 'Nearby';
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: title,
        actions: [
          if (_enabled)
            IconButton(
              tooltip: S.of(context)?.ui3Refresh ?? 'Refresh',
              onPressed: _loading ? null : _enableAndLoad,
              icon: Icon(Icons.refresh, color: AppColors.primaryOf(context)),
            ),
        ],
      ),
      body: !_enabled ? _buildPrivacyGate(context) : _buildResults(context),
    );
  }

  Widget _buildPrivacyGate(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.spacingXL),
                child: Column(
                  children: [
                    Icon(
                      Icons.near_me_outlined,
                      color: context.textSecondary,
                      size: 56,
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),
                    Text(
                      S.of(context)?.ui3NearbyIntroTitle ??
                          'Discover nearby public posts',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headlineLarge.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    Text(
                      S.of(context)?.ui3NearbyIntroBody ??
                          'Your location is used once on this device to sort '
                              'public Moments. It is not uploaded, broadcast, '
                              'or shown to other people.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: N42Button(
              key: const ValueKey('nearby-enable'),
              text: S.of(context)?.ui3UseMyLocation ?? 'Use my location',
              onPressed: _enableAndLoad,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    if (_loading && _people.isEmpty) return const DirectorySkeleton();
    if (_error != null) {
      return N42EmptyState(
        icon: Icons.location_off_outlined,
        iconSize: 56,
        title: S.of(context)?.ui3NearbyUnavailable ?? 'Nearby is unavailable',
        description: _error,
        buttonText: S.of(context)?.commonTryAgain ?? 'Try again',
        onButtonPressed: _enableAndLoad,
      );
    }
    if (_people.isEmpty) {
      return N42EmptyState(
        iconSize: 56,
        icon: Icons.people_outline,
        title: S.of(context)?.ui3NoNearbyPosts ?? 'No nearby posts yet',
        description:
            S.of(context)?.ui3NoNearbyPostsHint ??
            'Public Moments with a location will appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _enableAndLoad,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppDimensions.spacing),
        itemCount: _people.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Text(
                S.of(context)?.ui3NearbyDistanceNote ??
                    'Approximate distance · public location posts only',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSupporting,
                ),
              ),
            );
          }
          return _buildPerson(context, _people[index - 1], index - 1);
        },
      ),
    );
  }

  Widget _buildPerson(BuildContext context, _NearbyPerson person, int index) {
    final friendlyName = FriendlyDisplayName.resolve(
      displayName: person.moment.userName,
      userId: person.moment.userId,
    );
    return DirectoryRow(
      key: ValueKey('nearby-${person.moment.userId}'),
      index: index,
      count: _people.length,
      onTap: () =>
          N42Chat.openUserProfile(person.moment.userId, context: context),
      child: Row(
        children: [
          N42Avatar(
            name: friendlyName,
            imageUrl: person.moment.userAvatarUrl,
            size: 48,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friendlyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  person.moment.content?.trim().isNotEmpty == true
                      ? person.moment.content!.trim()
                      : S.of(context)?.ui3PublicLocationPost ??
                            'Public location post',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spacingS),
          Text(
            _formatDistance(person.distanceMeters),
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters < 100) return '<100 m';
    if (meters < 1000) return '${(meters / 100).round() * 100} m';
    if (meters < 10000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${(meters / 1000).round()} km';
  }
}

class _NearbyPerson {
  final MomentEntity moment;
  final double distanceMeters;

  const _NearbyPerson({required this.moment, required this.distanceMeters});
}
