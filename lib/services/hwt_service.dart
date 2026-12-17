import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart' as xml;
import '../models/watch_face.dart';

class HwtService {
  static String formatBytes(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    } else if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    } else if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }
    return '$bytes B';
  }

  static bool _isKnownRectWatchResolution(int w, int h) {
    return (w == 408 && h == 480) ||
        (w == 480 && h == 408) ||
        (w == 368 && h == 448) ||
        (w == 448 && h == 368) ||
        (w == 336 && h == 480) ||
        (w == 480 && h == 336) ||
        (w == 280 && h == 456) ||
        (w == 456 && h == 280) ||
        (w == 194 && h == 368) ||
        (w == 368 && h == 194);
  }

  static bool _isKnownRoundWatchResolution(int w, int h) {
    return (w == 480 && h == 480) ||
        (w == 466 && h == 466) ||
        (w == 454 && h == 454) ||
        (w == 390 && h == 390) ||
        (w == 326 && h == 326);
  }

  static bool _isKnownWatchResolution(int w, int h) =>
      _isKnownRectWatchResolution(w, h) || _isKnownRoundWatchResolution(w, h);

  static Future<WatchFace?> parseHwtFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final stat = await file.stat();
      final archive = ZipDecoder().decodeBytes(bytes);

      Uint8List? coverBytes;
      Uint8List? aodBytes;

      final imageFiles = <ArchiveFile>[];
      final fileList = <String>[];
      int imageCount = 0;

      for (final archiveFile in archive.files) {
        if (archiveFile.isFile) {
          final name = archiveFile.name;
          fileList.add(name);
          final lower = name.toLowerCase();

          if (lower.endsWith('.png') ||
              lower.endsWith('.jpg') ||
              lower.endsWith('.jpeg') ||
              lower.endsWith('.webp') ||
              lower.endsWith('.bmp')) {
            imageCount++;
            if (archiveFile.size > 500) {
              imageFiles.add(archiveFile);
            }
          }
        }
      }

      // 1. AOD görselini tespit et
      for (final img in imageFiles) {
        if (img.name.toLowerCase().contains('aod')) {
          aodBytes = Uint8List.fromList(img.content);
          break;
        }
      }

      // 2. Ana Kapak (Cover) Öncelik Sıralaması (AOD hariç)
      ArchiveFile? selectedCover;

      for (final img in imageFiles) {
        final lower = img.name.toLowerCase();
        if (lower.contains('aod')) continue;
        final base = lower.split('/').last;
        if (base == 'cover.jpg' ||
            base == 'cover.png' ||
            base == 'cover.jpeg' ||
            base == 'preview.png' ||
            base == 'preview.jpg') {
          selectedCover = img;
          break;
        }
      }

      if (selectedCover == null) {
        for (final img in imageFiles) {
          final lower = img.name.toLowerCase();
          if (lower.contains('aod')) continue;
          final base = lower.split('/').last;
          if (base.contains('icon_small') || base == 'icon.png' || base == 'icon.jpg') {
            selectedCover = img;
            break;
          }
        }
      }

      if (selectedCover == null) {
        for (final img in imageFiles) {
          final lower = img.name.toLowerCase();
          if (lower.contains('aod')) continue;
          if (lower.contains('preview') || lower.contains('cover') || lower.contains('icon')) {
            selectedCover = img;
            break;
          }
        }
      }

      if (selectedCover == null) {
        final nonAod = imageFiles.where((f) => !f.name.toLowerCase().contains('aod')).toList();
        if (nonAod.isNotEmpty) {
          nonAod.sort((a, b) => b.size.compareTo(a.size));
          selectedCover = nonAod.first;
        }
      }

      if (selectedCover != null) {
        coverBytes = Uint8List.fromList(selectedCover.content);
      }

      // 3. XML Metadata ayrıştırma
      final xmlMetadata = <String, String>{};
      String title = '';
      String author = '';
      String version = '';
      String description = '';
      String? device;
      int? xmlWidth;
      int? xmlHeight;

      final xmlFiles = archive.files
          .where((f) => f.isFile && f.name.toLowerCase().endsWith('.xml'))
          .toList();

      xmlFiles.sort((a, b) {
        final aLow = a.name.toLowerCase();
        final bLow = b.name.toLowerCase();
        final aScore = aLow.contains('watch_face_config') ? 0 : (aLow.contains('description') ? 1 : 2);
        final bScore = bLow.contains('watch_face_config') ? 0 : (bLow.contains('description') ? 1 : 2);
        return aScore.compareTo(bScore);
      });

      void tryParseResolutionString(String raw) {
        final match = RegExp(r'(\d{3,4})\s*[xX*×]\s*(\d{3,4})').firstMatch(raw);
        if (match != null) {
          final w = int.tryParse(match.group(1)!);
          final h = int.tryParse(match.group(2)!);
          if (w != null && h != null && w >= 150 && h >= 150) {
            if (xmlWidth == null || _isKnownWatchResolution(w, h)) {
              xmlWidth = w;
              xmlHeight = h;
            }
          }
          return;
        }
        final single = int.tryParse(raw.trim());
        if (single != null &&
            (single == 480 || single == 466 || single == 454 || single == 390 || single == 326)) {
          if (xmlWidth == null || single > (xmlWidth ?? 0)) {
            xmlWidth = single;
            xmlHeight = single;
          }
        }
      }

      const rootConfigTags = {
        'watchface',
        'watch_face_config',
        'watch_face_info',
        'description',
        'hwtheme',
        'theme',
        'screen',
        'deviceinfo',
      };

      for (final xmlFile in xmlFiles) {
        try {
          final xmlString = utf8.decode(xmlFile.content, allowMalformed: true);
          final document = xml.XmlDocument.parse(xmlString);

          for (final element in document.findAllElements('*')) {
            final tagName = element.name.local.toLowerCase();
            final text = element.innerText.trim();

            if (text.isNotEmpty) {
              xmlMetadata[tagName] = text;

              if (title.isEmpty && (tagName == 'title' || tagName == 'watchname' || tagName == 'name')) {
                title = text;
              }
              if (author.isEmpty && (tagName == 'author' || tagName == 'designer')) {
                author = text;
              }
              if (version.isEmpty && (tagName == 'version' || tagName == 'versionname')) {
                version = text;
              }
              if (description.isEmpty && (tagName == 'description' || tagName == 'briefinfo')) {
                description = text;
              }
              if (device == null && (tagName == 'device' || tagName == 'targetdevice' || tagName == 'devicetype' || tagName == 'hwdevice')) {
                device = text;
              }
              if (tagName == 'screen' || tagName == 'screensize' || tagName == 'resolution' || tagName == 'dpi') {
                tryParseResolutionString(text);
              }
            }

            for (final attr in element.attributes) {
              final attrName = attr.name.local.toLowerCase();
              final attrVal = attr.value.trim();
              if (attrVal.isNotEmpty) {
                xmlMetadata['${tagName}_$attrName'] = attrVal;
                if (attrName == 'screen' || attrName == 'screensize' || attrName == 'resolution' || attrName == 'dpi') {
                  tryParseResolutionString(attrVal);
                }
                if (rootConfigTags.contains(tagName) && attrName == 'width') {
                  final v = int.tryParse(attrVal);
                  if (v != null && v >= 180 && v <= 1000) xmlWidth ??= v;
                }
                if (rootConfigTags.contains(tagName) && attrName == 'height') {
                  final v = int.tryParse(attrVal);
                  if (v != null && v >= 180 && v <= 1000) xmlHeight ??= v;
                }
              }
            }
          }
        } catch (_) {}
      }

      // 4. Tüm görsellerin boyutlarını tarayıp en doğru kadran çözünürlüğünü belirle
      // (Küçük 390x390 önizlemelerin 454x454 GT2 46mm veya dikdörtgen Watch Fit kadranlarını ezmesini önler)
      int? imgRectW;
      int? imgRectH;
      int bestRectArea = 0;

      int? imgRoundW;
      int? imgRoundH;
      int bestRoundArea = 0;

      int? fallbackW;
      int? fallbackH;
      int bestFallbackArea = 0;

      for (final img in imageFiles) {
        final dims = _readImageDimensions(Uint8List.fromList(img.content));
        if (dims == null) continue;
        final w = dims.$1;
        final h = dims.$2;
        if (w < 180 || h < 180 || w > 1000 || h > 1000) continue;

        final area = w * h;
        final isResAsset = img.name.toLowerCase().contains('res/') ||
            img.name.toLowerCase().contains('watchface');

        if (_isKnownRectWatchResolution(w, h)) {
          final score = area + (isResAsset ? 50000 : 0);
          if (score > bestRectArea) {
            bestRectArea = score;
            imgRectW = w;
            imgRectH = h;
          }
        } else if (_isKnownRoundWatchResolution(w, h)) {
          final score = area + (isResAsset ? 50000 : 0);
          if (score > bestRoundArea) {
            bestRoundArea = score;
            imgRoundW = w;
            imgRoundH = h;
          }
        } else if (area > bestFallbackArea) {
          bestFallbackArea = area;
          fallbackW = w;
          fallbackH = h;
        }
      }

      int? detectedWidth = xmlWidth;
      int? detectedHeight = xmlHeight;

      // Eğer dikdörtgen Watch Fit/Band varlığı tespit edildiyse öncelik dikdörtgen çözünürlüğündür
      if (imgRectW != null && imgRectH != null) {
        if (detectedWidth == null ||
            detectedHeight == null ||
            !_isKnownRectWatchResolution(detectedWidth, detectedHeight)) {
          detectedWidth = imgRectW;
          detectedHeight = imgRectH;
        }
      } else if (imgRoundW != null && imgRoundH != null) {
        // XML yoksa veya XML küçük bir değer (ör. 390) verdiyse ama res/ içinde 454x454 / 466x466 varsa onu kullan
        if (detectedWidth == null ||
            detectedHeight == null ||
            (imgRoundW * imgRoundH) > (detectedWidth * detectedHeight)) {
          detectedWidth = imgRoundW;
          detectedHeight = imgRoundH;
        }
      }

      if (detectedWidth == null || detectedHeight == null) {
        detectedWidth = fallbackW;
        detectedHeight = fallbackH;
      }

      // Son çare olarak kapak görseli boyutu
      if ((detectedWidth == null || detectedHeight == null) && coverBytes != null) {
        final dims = _readImageDimensions(coverBytes);
        if (dims != null) {
          detectedWidth = dims.$1;
          detectedHeight = dims.$2;
        }
      }

      final fileName = file.uri.pathSegments.last;
      final parentDir = file.parent;
      final folderName = parentDir.uri.pathSegments.where((s) => s.isNotEmpty).lastOrNull ?? 'Huawei';
      return WatchFace(
        id: file.path,
        filePath: file.path,
        fileName: fileName,
        fileSizeBytes: stat.size,
        formattedSize: formatBytes(stat.size),
        modifiedDate: stat.modified,
        coverBytes: coverBytes,
        aodBytes: aodBytes,
        title: title,
        author: author,
        version: version,
        description: description,
        device: device,
        imageCount: imageCount,
        fileList: fileList,
        xmlMetadata: xmlMetadata,
        width: detectedWidth,
        height: detectedHeight,
        sourceFolderName: folderName,
        sourceFolderPath: parentDir.path,
      );
    } catch (e) {
      return null;
    }
  }

  /// PNG veya JPEG dosya başlığından hızlıca genişlik ve yükseklik okur
  static (int, int)? _readImageDimensions(Uint8List bytes) {
    if (bytes.length < 24) return null;

    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      final w = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final h = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      if (w > 0 && h > 0) return (w, h);
    }

    if (bytes[0] == 0xFF && bytes[1] == 0xD8) {
      int i = 2;
      while (i + 9 < bytes.length) {
        if (bytes[i] != 0xFF) {
          i++;
          continue;
        }
        final marker = bytes[i + 1];
        if (marker == 0xC0 || marker == 0xC1 || marker == 0xC2) {
          final h = (bytes[i + 5] << 8) | bytes[i + 6];
          final w = (bytes[i + 7] << 8) | bytes[i + 8];
          if (w > 0 && h > 0) return (w, h);
          return null;
        }
        if (marker == 0xD8 || marker == 0xD9 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
          i += 2;
        } else {
          if (i + 3 >= bytes.length) break;
          final len = (bytes[i + 2] << 8) | bytes[i + 3];
          if (len < 2) break;
          i += 2 + len;
        }
      }
    }

    return null;
  }
}
