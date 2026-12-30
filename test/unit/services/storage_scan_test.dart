import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/core/services/storage_manager_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.root);
  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => '$root/docs';

  @override
  Future<String?> getTemporaryPath() async => '$root/tmp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late PathProviderPlatform original;

  setUp(() {
    original = PathProviderPlatform.instance;
    root = Directory.systemTemp.createTempSync('storage_scan');
    PathProviderPlatform.instance = _Paths(root.path);
  });
  tearDown(() {
    PathProviderPlatform.instance = original;
    root.deleteSync(recursive: true);
  });

  void write(String path, int bytes) => File('${root.path}/$path')
    ..createSync(recursive: true)
    ..writeAsBytesSync(List.filled(bytes, 0));

  test('adds up nested files by kind', () async {
    write('docs/a.jpg', 10);
    write('docs/deep/er/b.MP4', 20);
    write('docs/c.pdf', 5);
    write('docs/d.sqlite', 7);
    write('tmp/e.jpg', 3);
    final info = await StorageManagerService().getStorageUsage();
    expect(info.mediaSize, 30);
    expect(info.fileSize, 5);
    expect(info.otherSize, 7);
    expect(info.cacheSize, 3);
    expect(info.totalSize, 45);
  });

  test('an unreadable directory is an error, not 0 bytes', () async {
    await expectLater(
      StorageManagerService().getStorageUsage(),
      throwsA(isA<FileSystemException>()),
    );
  });
}
