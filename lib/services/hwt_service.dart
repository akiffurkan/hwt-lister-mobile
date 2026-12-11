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

      // Öncelik 1: cover.jpg, cover.png, preview.png, preview.jpg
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

      // Öncelik 2: icon_small veya icon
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

      // Öncelik 3: Adında 'preview', 'cover' veya 'icon' geçen herhangi bir görsel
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

      // Öncelik 4: AOD olmayan en büyük görsel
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
      int? detectedWidth;
      int? detectedHeight;

      final xmlFiles = archive.files.where((f) => f.isFile && f.name.toLowerCase().endsWith('.xml')).toList();

      // Sıralama: watch_face_config -> description -> diğerleri
      xmlFiles.sort((a, b) {
        final aLow = a.name.toLowerCase();
        final bLow = b.name.toLowerCase();
        final aScore = aLow.contains('watch_face_config') ? 0 : (aLow.contains('description') ? 1 : 2);
        final bScore = bLow.contains('watch_face_config') ? 0 : (bLow.contains('description') ? 1 : 2);
        return aScore.compareTo(bScore);
      });

      void tryParseResolutionString(String raw) {
        if (detectedWidth != null && detectedHeight != null) return;
        final match = RegExp(r'(\d{3,4})\s*[xX*×]\s*(\d{3,4})').firstMatch(raw);
        if (match != null) {
          detectedWidth = int.tryParse(match.group(1)!);
          detectedHeight = int.tryParse(match.group(2)!);
          return;
        }
        final single = int.tryParse(raw.trim());
        if (single != null && (single == 466 || single == 454 || single == 390 || single == 480 || single == 326)) {
          detectedWidth = single;
          detectedHeight = single;
        }
      }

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
              if (device == null && (tagName == 'device' || tagName == 'targetdevice' || tagName == 'devicetype')) {
                device = text;
              }
              if (tagName == 'screen' || tagName == 'screensize' || tagName == 'resolution' || tagName == 'dpi') {
                tryParseResolutionString(text);
              }
              if (tagName == 'width' && detectedWidth == null) {
                final v = int.tryParse(text);
                if (v != null && v >= 150 && v <= 1000) detectedWidth = v;
              }
              if (tagName == 'height' && detectedHeight == null) {
                final v = int.tryParse(text);
                if (v != null && v >= 150 && v <= 1000) detectedHeight = v;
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
                if (attrName == 'width' && detectedWidth == null && (tagName.contains('watch') || tagName.contains('screen') || tagName == 'theme')) {
                  final v = int.tryParse(attrVal);
                  if (v != null && v >= 150 && v <= 1000) detectedWidth = v;
                }
                if (attrName == 'height' && detectedHeight == null && (tagName.contains('watch') || tagName.contains('screen') || tagName == 'theme')) {
                  final v = int.tryParse(attrVal);
                  if (v != null && v >= 150 && v <= 1000) detectedHeight = v;
                }
              }
            }
          }
        } catch (_) {}
      }

      // 4. XML'de çözünürlük bulunamadıysa görsel başlıklarından (PNG/JPEG) tespit et
      if (detectedWidth == null || detectedHeight == null) {
        // Önce res/ içindeki veya büyük görsellerin boyutuna bak
        int bestArea = 0;
        for (final img in imageFiles) {
          final dims = _readImageDimensions(Uint8List.fromList(img.content));
          if (dims != null) {
            final w = dims.$1;
            final h = dims.$2;
            // Huawei saat kadranı tipik boyut aralığı (180..600)
            if (w >= 180 && w <= 600 && h >= 180 && h <= 600) {
              final area = w * h;
              // Bilinen tam saat çözünürlüklerine öncelik ver
              final isKnown = (w == 466 && h == 466) ||
                  (w == 454 && h == 454) ||
                  (w == 390 && h == 390) ||
                  (w == 480 && h == 480) ||
                  (w == 408 && h == 480) ||
                  (w == 336 && h == 480) ||
                  (w == 280 && h == 456) ||
                  (w == 194 && h == 368);
              if (isKnown) {
                detectedWidth = w;
                detectedHeight = h;
                break;
              }
              if (area > bestArea) {
                bestArea = area;
                detectedWidth = w;
                detectedHeight = h;
              }
            }
          }
        }
        // Son çare olarak kapak görselinin boyutunu oku
        if ((detectedWidth == null || detectedHeight == null) && coverBytes != null) {
          final dims = _readImageDimensions(coverBytes);
          if (dims != null) {
            detectedWidth = dims.$1;
            detectedHeight = dims.$2;
          }
        }
      }

      final fileName = file.uri.pathSegments.last;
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
      );
    } catch (e) {
      return null;
    }
  }

  /// PNG veya JPEG dosya başlığından hızlıca genişlik ve yükseklik okur
  static (int, int)? _readImageDimensions(Uint8List bytes) {
    if (bytes.length < 24) return null;

    // PNG: 89 50 4E 47 0D 0A 1A 0A, IHDR width@16..20, height@20..24
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      final w = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final h = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      if (w > 0 && h > 0) return (w, h);
    }

    // JPEG: FF D8 ... SOF0 (FF C0) veya SOF2 (FF C2)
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
