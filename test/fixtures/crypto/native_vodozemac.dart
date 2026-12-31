import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:vodozemac/vodozemac.dart' as vod;

const _overrideVariable = 'N42_VODOZEMAC_TEST_LIB';

/// flutter_vodozemac ships a prebuilt native library only for macOS. Other
/// hosts run native crypto tests when [_overrideVariable] points at a library
/// built for that host; otherwise the tests are skipped with this reason.
final Object nativeVodozemacSkip =
    Platform.isMacOS || Platform.environment[_overrideVariable] != null
    ? false
    : 'Set $_overrideVariable to the native vodozemac library on this host.';

/// Loads native vodozemac once per test process.
///
/// The library is exposed under the bindings name inside [directory]. Windows
/// needs a privilege to create symlinks and cannot delete a loaded DLL, so
/// there the library is copied into its own temporary directory instead.
Future<void> initNativeVodozemac(Directory directory) async {
  if (vod.isInitialized()) return;
  final native = await nativeVodozemacPath(directory);
  if (Platform.isWindows) {
    final libraryDirectory = await Directory.systemTemp.createTemp(
      'n42-vodozemac-',
    );
    await File(native)
        .copy(p.join(libraryDirectory.path, 'vodozemac_bindings_dart.dll'));
    await vod.init(libraryPath: '${libraryDirectory.path}${p.separator}');
    return;
  }
  final suffix = Platform.isMacOS ? 'dylib' : 'so';
  await Link(p.join(directory.path, 'libvodozemac_bindings_dart.$suffix'))
      .create(native);
  await vod.init(libraryPath: '${directory.path}${p.separator}');
}

// 0.10.0 distributes the macOS binary separately. Pin the same archive as
// the plugin's Package.swift and verify even cached bytes before extraction.
Future<String> nativeVodozemacPath(Directory directory) async {
  final override = Platform.environment[_overrideVariable];
  if (override != null) return File(override).absolute.path;
  const digest =
      '32f03ea2ba37a122f06202d86a90e5e1c703f08e3391bda5c943e5e4ed05facd';
  const url =
      'https://github.com/famedly/dart-vodozemac/releases/download/'
      'v0.10.0/flutter_vodozemac-macos.xcframework.zip';
  const binary =
      'flutter_vodozemac.xcframework/macos-arm64_x86_64/libflutter_vodozemac.dylib';
  final cache = File('.dart_tool/vodozemac-$digest.zip');
  final archive = File(p.join(directory.path, 'macos.zip'));
  if (await cache.exists()) {
    await cache.copy(archive.path);
  } else {
    final result = await Process.run('/usr/bin/curl', [
      '-fsSL',
      '--max-time',
      '120',
      url,
      '-o',
      archive.path,
    ]);
    if (result.exitCode != 0) {
      throw StateError('Set $_overrideVariable for offline tests');
    }
  }
  if ((await sha256.bind(archive.openRead()).first).toString() != digest) {
    throw StateError('Unexpected Vodozemac archive');
  }
  final result = await Process.run('/usr/bin/unzip', [
    '-q',
    '-o',
    archive.path,
    binary,
    '-d',
    directory.path,
  ]);
  if (result.exitCode != 0) throw StateError('Missing macOS Vodozemac binary');
  if (!await cache.exists()) {
    final temp = await Directory('.dart_tool').createTemp('vod-');
    try {
      await (await archive.copy(p.join(temp.path, 'archive')))
          .rename(cache.path);
    } finally {
      await temp.delete(recursive: true);
    }
  }
  return p.join(directory.absolute.path, binary);
}
