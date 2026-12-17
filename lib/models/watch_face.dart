import 'dart:typed_data';

class WatchFace {
  final String id;
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final String formattedSize;
  final DateTime modifiedDate;
  final Uint8List? coverBytes;
  final Uint8List? aodBytes;
  final String title;
  final String author;
  final String version;
  final String description;
  final String? device;
  final int imageCount;
  final List<String> fileList;
  final Map<String, String> xmlMetadata;
  final int? width;
  final int? height;
  final String sourceFolderName;
  final String sourceFolderPath;

  WatchFace({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.formattedSize,
    required this.modifiedDate,
    this.coverBytes,
    this.aodBytes,
    required this.title,
    required this.author,
    required this.version,
    required this.description,
    this.device,
    required this.imageCount,
    required this.fileList,
    required this.xmlMetadata,
    this.width,
    this.height,
    this.sourceFolderName = 'Huawei',
    this.sourceFolderPath = '',
  });

  String get displayName => title.isNotEmpty
      ? title
      : fileName.replaceAll(RegExp(r'\.hwt$', caseSensitive: false), '');

  String get resolutionText =>
      (width != null && height != null) ? '$width×$height' : '';

  bool get isRectangular {
    if (width != null && height != null && (width! - height!).abs() >= 24) {
      return true;
    }
    final dev = (device ?? '').toLowerCase();
    return dev.contains('fit') || dev.contains('band') || dev.contains('watch d');
  }

  String get compatibleModelBadge {
    final dev = (device ?? '').toLowerCase();
    if (width != null && height != null) {
      final w = width!;
      final h = height!;
      if ((w == 408 && h == 480) || (w == 480 && h == 408) || (w == 368 && h == 448) || (w == 448 && h == 368)) {
        return 'Fit 3 / D2';
      }
      if ((w == 336 && h == 480) || (w == 480 && h == 336)) return 'Watch Fit 2';
      if ((w == 280 && h == 456) || (w == 456 && h == 280)) return 'Watch Fit / D';
      if ((w == 194 && h == 368) || (w == 368 && h == 194)) return 'Band 7/8/9';
      if (w == 480 && h == 480) return 'Watch 4/Ult';
      if (w == 466 && h == 466) return 'GT 3/4/5';
      if (w == 454 && h == 454) return 'GT 2 46mm';
      if (w == 390 && h == 390) return 'GT 2 42mm';
      if (w == 326 && h == 326) return 'Watch GT';
      return '$w×$h';
    }
    if (dev.isNotEmpty) {
      return device!.length > 13 ? '${device!.substring(0, 12)}…' : device!;
    }
    return '';
  }

  String get compatibleModelFull {
    if (width != null && height != null) {
      final w = width!;
      final h = height!;
      if ((w == 408 && h == 480) || (w == 480 && h == 408) || (w == 368 && h == 448) || (w == 448 && h == 368)) {
        return 'Watch Fit 3 / Watch D2 ($w×$h)';
      }
      if ((w == 336 && h == 480) || (w == 480 && h == 336)) return 'Watch Fit 2 ($w×$h)';
      if ((w == 280 && h == 456) || (w == 456 && h == 280)) return 'Watch Fit / Fit Elegant / D ($w×$h)';
      if ((w == 194 && h == 368) || (w == 368 && h == 194)) return 'Huawei Band 7 / 8 / 9 ($w×$h)';
      if (w == 480 && h == 480) return 'Watch 4 Pro / Ultimate ($w×$h)';
      if (w == 466 && h == 466) return 'Watch GT 3 / GT 4 / GT 5 / Watch 4 ($w×$h)';
      if (w == 454 && h == 454) return 'Watch GT 2 46mm / GT 2e / GT 2 Pro ($w×$h)';
      if (w == 390 && h == 390) return 'Watch GT 2 42mm ($w×$h)';
      if (w == 326 && h == 326) return 'Watch GT ($w×$h)';
      return '$w×$h';
    }
    return device ?? '';
  }
}
