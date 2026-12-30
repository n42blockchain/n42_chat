import 'package:matrix/matrix.dart' show Client;

import '../../../core/utils/matrix_utils.dart';
import 'matrix_client_manager.dart';

/// Keeps a profile editor bound to the account that loaded its list.
class ProfileAccountData {
  ProfileAccountData(this._manager, this._key)
    : _client = _manager.client,
      _userId = _manager.client?.userID;

  final MatrixClientManager _manager;
  final String _key;
  final Client? _client;
  final String? _userId;

  bool get current =>
      _userId != null &&
      identical(_manager.client, _client) &&
      _client?.userID == _userId &&
      _client!.isLogged();

  void _requireCurrent() {
    if (!current) throw StateError('Profile account changed');
  }

  Future<Map<String, Object?>> read() async {
    _requireCurrent();
    final Map<String, Object?> data;
    try {
      data = await _client!.getAccountData(_userId!, _key);
    } catch (error) {
      _requireCurrent();
      if (MatrixUtils.isNotFound(error)) return {};
      rethrow;
    }
    _requireCurrent();
    return data;
  }

  Future<void> save(Map<String, Object?> data) async {
    _requireCurrent();
    await _client!.setAccountData(_userId!, _key, data);
    _requireCurrent();
  }
}
