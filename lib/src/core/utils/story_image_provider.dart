import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:matrix/matrix.dart' show Client;

import 'matrix_utils.dart' as mx_utils;

/// Image of a story, decoded to fit a [decodeSide] pixel square.
ImageProvider? storyImageProvider(
  String? source, {
  required Client? client,
  required int decodeSide,
}) {
  if (source == null || source.isEmpty) return null;
  final url = source.startsWith('mxc://')
      ? mx_utils.MatrixUtils.getMediaDownloadUrl(source, client: client)
      : source;
  if (url == null || url.isEmpty) return null;
  return ResizeImage(
    CachedNetworkImageProvider(
      url,
      // The URL comes from the poster: the access token may only go to our
      // own homeserver.
      headers: mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
        url,
        client: client,
      ),
    ),
    width: decodeSide,
    height: decodeSide,
    policy: ResizeImagePolicy.fit,
  );
}
