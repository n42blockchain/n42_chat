import 'package:matrix/matrix.dart' show MatrixEvent;

/// Edits carry their replacement body in m.new_content. The server can also
/// bundle the latest edit in unsigned.m.relations on the original event.
/// Never let an edit remove the original message's lifetime.
Map<Object?, Object?>? ephemeralMarker(MatrixEvent event) =>
    contentMarker(event.content) ?? _bundledMarker(event.unsigned);

Map<Object?, Object?>? _bundledMarker(Map<Object?, Object?>? unsigned) {
  final relations = unsigned?['m.relations'];
  final replacement = relations is Map ? relations['m.replace'] : null;
  final content = replacement is Map ? replacement['content'] : null;
  return content is Map ? contentMarker(content) : null;
}

Map<Object?, Object?>? contentMarker(Map<Object?, Object?> content) {
  final edit = content['m.new_content'];
  for (final body in [content, if (edit is Map) edit]) {
    if (body.containsKey('n42.self_destruct')) {
      final marker = body['n42.self_destruct'];
      // A malformed marker must still suppress previews and exports.
      return marker is Map ? marker : const {};
    }
  }
  return null;
}
