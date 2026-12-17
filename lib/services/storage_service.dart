import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ScanMode {
  huaweiFolder('scanModeHuawei'),
  allDevice('scanModeAllDevice'),
  customFolder('scanModeCustom');

  final String localeKey;
  const ScanMode(this.localeKey);
}

class StorageService {
  static const String androidPrimaryHuaweiPath = '/storage/emulated/0/Huawei';
  static const String androidDownloadHuaweiPath = '/storage/emulated/0/Download/Huawei';

  static const String _scanModeKey = 'hwt_scan_mode';
  static const String _legacyCustomPathKey = 'hwt_custom_scan_path';
  static const String _customFoldersKey = 'hwt_custom_folders_list';

  static Future<(ScanMode, List<String>)> loadScanPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString(_scanModeKey);
      final mode = ScanMode.values.firstWhere(
        (m) => m.name == modeStr,
        orElse: () => ScanMode.huaweiFolder,
      );

      final folders = prefs.getStringList(_customFoldersKey) ?? <String>[];
      final legacyPath = prefs.getString(_legacyCustomPathKey);
      if (folders.isEmpty && legacyPath != null && legacyPath.isNotEmpty) {
        folders.add(legacyPath);
        await prefs.setStringList(_customFoldersKey, folders);
      }

      return (mode, List<String>.from(folders));
    } catch (_) {
      return (ScanMode.huaweiFolder, <String>[]);
    }
  }

  static Future<void> saveScanPreferences(ScanMode mode, {List<String>? customFolders}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_scanModeKey, mode.name);
      if (customFolders != null) {
        await prefs.setStringList(_customFoldersKey, customFolders);
      }
    } catch (_) {}
  }

  static Future<List<String>> addCustomFolder(String path) async {
    final (_, folders) = await loadScanPreferences();
    if (!folders.contains(path)) {
      folders.add(path);
      await saveScanPreferences(ScanMode.customFolder, customFolders: folders);
    }
    return folders;
  }

  static Future<List<String>> removeCustomFolder(String path) async {
    final (mode, folders) = await loadScanPreferences();
    folders.remove(path);
    await saveScanPreferences(mode, customFolders: folders);
    return folders;
  }

  static Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return true;

    try {
      if (await Permission.manageExternalStorage.isGranted) {
        return true;
      }
      final manageStatus = await Permission.manageExternalStorage.request();
      if (manageStatus.isGranted) {
        return true;
      }

      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Directory>> getTargetDirectories() async {
    final dirs = <Directory>[];

    if (Platform.isAndroid) {
      try {
        final primaryDir = Directory(androidPrimaryHuaweiPath);
        if (!await primaryDir.exists()) {
          await primaryDir.create(recursive: true);
        }
        dirs.add(primaryDir);
      } catch (_) {}

      try {
        final dlDir = Directory(androidDownloadHuaweiPath);
        if (!await dlDir.exists()) {
          await dlDir.create(recursive: true);
        }
        dirs.add(dlDir);
      } catch (_) {}
    }

    try {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final appHuaweiDir = Directory('${extDir.path}/Huawei');
        if (!await appHuaweiDir.exists()) {
          await appHuaweiDir.create(recursive: true);
        }
        dirs.add(appHuaweiDir);
      }
    } catch (_) {}

    try {
      final docDir = await getApplicationDocumentsDirectory();
      final localHuawei = Directory('${docDir.path}/Huawei');
      if (!await localHuawei.exists()) {
        await localHuawei.create(recursive: true);
      }
      dirs.add(localHuawei);
    } catch (_) {}

    return dirs;
  }

  /// Creator projelerinin ana ekrandan izole saklandığı özel klasör
  static Future<Directory> getCreatorProjectsDirectory() async {
    final docDir = await getApplicationDocumentsDirectory();
    final creatorDir = Directory('${docDir.path}/HWT_Creator_Projects');
    if (!await creatorDir.exists()) {
      await creatorDir.create(recursive: true);
    }
    return creatorDir;
  }

  static Future<List<File>> scanCreatorProjects() async {
    final creatorDir = await getCreatorProjectsDirectory();
    final files = <File>[];
    try {
      if (await creatorDir.exists()) {
        for (final entity in creatorDir.listSync(recursive: false, followLinks: false)) {
          if (entity is File && entity.path.toLowerCase().endsWith('.hwt')) {
            files.add(entity);
          }
        }
      }
    } catch (_) {}
    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files;
  }

  /// Onaylanan Creator HWT dosyasını ana Huawei klasörüne kopyalar
  static Future<File?> publishCreatorProjectToMain(File projectFile) async {
    try {
      final dirs = await getTargetDirectories();
      final targetDir = dirs.isNotEmpty ? dirs.first : await getApplicationDocumentsDirectory();
      final fileName = projectFile.uri.pathSegments.last;
      final targetPath = '${targetDir.path}/$fileName';
      return await projectFile.copy(targetPath);
    } catch (_) {
      return null;
    }
  }

  /// Seçilen tarama moduna göre .hwt dosyalarını tarar
  static Future<List<File>> scanHwtFiles({
    ScanMode mode = ScanMode.huaweiFolder,
    List<String> customFolders = const [],
  }) async {
    final hwtFiles = <String, File>{};
    final creatorDir = await getCreatorProjectsDirectory();
    final creatorPathPrefix = creatorDir.path;

    void collectFromDirectorySafe(Directory dir) {
      try {
        if (!dir.existsSync()) return;
        final queue = <Directory>[dir];
        while (queue.isNotEmpty) {
          final current = queue.removeLast();
          final pathLower = current.path.toLowerCase();
          if (current.path.startsWith(creatorPathPrefix)) continue;
          if (pathLower.contains('/android/data') ||
              pathLower.contains('/android/obb') ||
              pathLower.contains('/.thumbnails')) {
            continue;
          }

          List<FileSystemEntity> entities;
          try {
            entities = current.listSync(recursive: false, followLinks: false);
          } catch (_) {
            continue;
          }

          for (final entity in entities) {
            if (entity is Directory) {
              final dirName = entity.uri.pathSegments.where((s) => s.isNotEmpty).lastOrNull ?? '';
              if (!dirName.startsWith('.')) {
                queue.add(entity);
              }
            } else if (entity is File) {
              final lower = entity.path.toLowerCase();
              if (lower.endsWith('.hwt') || (lower.endsWith('.zip') && lower.contains('gt2'))) {
                hwtFiles[entity.path] = entity;
              }
            }
          }
        }
      } catch (_) {}
    }

    if (mode == ScanMode.customFolder && customFolders.isNotEmpty) {
      for (final folderPath in customFolders) {
        collectFromDirectorySafe(Directory(folderPath));
      }
    } else if (mode == ScanMode.allDevice) {
      if (Platform.isAndroid) {
        collectFromDirectorySafe(Directory('/storage/emulated/0'));
      }
      final targetDirs = await getTargetDirectories();
      for (final d in targetDirs) {
        collectFromDirectorySafe(d);
      }
    } else {
      final targetDirs = await getTargetDirectories();
      for (final d in targetDirs) {
        collectFromDirectorySafe(d);
      }
    }

    return hwtFiles.values.toList();
  }

  static Future<List<File>> pickAndImportHwtFiles() async {
    final pickedFiles = await FilePicker.pickFiles(type: FileType.any);
    if (pickedFiles.isEmpty) return [];

    final importedFiles = <File>[];
    final targetDirs = await getTargetDirectories();
    final primaryDir = targetDirs.isNotEmpty ? targetDirs.first : null;

    for (final picked in pickedFiles) {
      if (picked.path != null) {
        final sourceFile = File(picked.path!);
        final lower = picked.name.toLowerCase();

        if (lower.endsWith('.hwt') || lower.endsWith('.zip')) {
          if (primaryDir != null) {
            try {
              final targetPath = '${primaryDir.path}/${picked.name}';
              final copied = await sourceFile.copy(targetPath);
              importedFiles.add(copied);
            } catch (_) {
              importedFiles.add(sourceFile);
            }
          } else {
            importedFiles.add(sourceFile);
          }
        }
      }
    }

    return importedFiles;
  }

  static Future<String?> pickCustomDirectory() async {
    return await FilePicker.getDirectoryPath();
  }

  static Future<bool> deleteWatchFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
    } catch (_) {}
    return false;
  }
}
