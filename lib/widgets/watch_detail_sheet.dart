import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/watch_face.dart';
import '../services/collection_service.dart';
import '../services/localization_service.dart';
import '../theme/luxury_theme.dart';

class WatchDetailSheet extends StatefulWidget {
  final WatchFace watch;
  final AppLocale appLocale;
  final AppThemePalette palette;
  final CollectionService collectionService;
  final Future<void> Function(WatchFace watch)? onDelete;

  const WatchDetailSheet({
    super.key,
    required this.watch,
    required this.appLocale,
    required this.palette,
    required this.collectionService,
    this.onDelete,
  });

  @override
  State<WatchDetailSheet> createState() => _WatchDetailSheetState();
}

class _WatchDetailSheetState extends State<WatchDetailSheet> {
  bool _showAod = false;
  bool _showAllFiles = false;

  void _shareFile() {
    SharePlus.instance.share(
      ShareParams(
        files: [XFile(widget.watch.filePath)],
        text: widget.appLocale.t('shareWatchFaceText', {'name': widget.watch.displayName}),
      ),
    );
  }

  void _openZoomPreview(Uint8List imageBytes) {
    final p = widget.palette;
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5.0,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      shape: widget.watch.isRectangular ? BoxShape.rectangle : BoxShape.circle,
                      borderRadius: widget.watch.isRectangular ? BorderRadius.circular(32) : null,
                      border: Border.all(color: p.accent, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: p.accent.withValues(alpha: 0.3),
                          blurRadius: 32,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: widget.watch.isRectangular
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(29),
                            child: Image.memory(
                              imageBytes,
                              fit: BoxFit.contain,
                            ),
                          )
                        : ClipOval(
                            child: Image.memory(
                              imageBytes,
                              fit: BoxFit.contain,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: p.accentLight,
                ),
                icon: const Icon(Icons.close, size: 26),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            Positioned(
              bottom: 32,
              left: 20,
              right: 20,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.accent.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    widget.watch.displayName,
                    style: GoogleFonts.outfit(
                      color: p.accentLight,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateGroupDialog() async {
    final controller = TextEditingController();
    Color selectedColor = WatchGroup.presetColors.first;
    final p = widget.palette;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: p.border),
          ),
          title: Text(
            widget.appLocale.t('createGroup'),
            style: GoogleFonts.outfit(
              color: p.isDark ? p.accentLight : p.accentDark,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: widget.appLocale.t('groupNameHint'),
                  hintStyle: GoogleFonts.montserrat(color: p.textSecondary.withValues(alpha: 0.5), fontSize: 12),
                  filled: true,
                  fillColor: p.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.accent),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.appLocale.t('selectColor'),
                style: GoogleFonts.montserrat(
                  color: p.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: WatchGroup.presetColors.map((c) {
                  final isSelected = selectedColor.toARGB32() == c.toARGB32();
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedColor = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: isSelected
                            ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 8)]
                            : null,
                      ),
                      child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.black) : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                widget.appLocale.t('cancel'),
                style: GoogleFonts.montserrat(color: p.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                await widget.collectionService.createGroup(
                  name,
                  selectedColor,
                  initialWatchPath: widget.watch.filePath,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(
                widget.appLocale.t('createGroup'),
                style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final p = widget.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_outlined, color: Colors.redAccent, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.appLocale.t('deleteDialogTitle'),
                style: GoogleFonts.outfit(
                  color: p.isDark ? p.accentLight : p.accentDark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          widget.appLocale.t('deleteDialogContent', {'name': widget.watch.displayName}),
          style: GoogleFonts.montserrat(
            color: p.textSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              widget.appLocale.t('cancel'),
              style: GoogleFonts.montserrat(
                color: p.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              widget.appLocale.t('deleteConfirm'),
              style: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
      if (widget.onDelete != null) {
        await widget.onDelete!(widget.watch);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final watch = widget.watch;
    final appLocale = widget.appLocale;
    final p = widget.palette;
    final dateStr = DateFormat('dd.MM.yyyy HH:mm').format(watch.modifiedDate);
    final activeBytes = (_showAod && watch.aodBytes != null) ? watch.aodBytes : watch.coverBytes;

    return AnimatedBuilder(
      animation: widget.collectionService,
      builder: (context, _) {
        final isFav = widget.collectionService.isFavorite(watch.filePath);
        final groups = widget.collectionService.groups;

        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: p.accent, width: 1.5),
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Üst Sürükleme Çubuğu
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Büyük Saat Önizlemesi (Dokununca Yakınlaştır - Yuvarlak veya Watch Fit Dikdörtgen)
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      GestureDetector(
                        onTap: activeBytes != null ? () => _openZoomPreview(activeBytes) : null,
                        child: Container(
                          width: watch.isRectangular
                              ? (210 * ((watch.width != null && watch.height != null) ? (watch.width! / watch.height!).clamp(0.55, 1.0) : 0.72))
                              : 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: watch.isRectangular ? BoxShape.rectangle : BoxShape.circle,
                            borderRadius: watch.isRectangular ? BorderRadius.circular(28) : null,
                            border: Border.all(
                              color: p.accent,
                              width: 3.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.3),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: watch.isRectangular
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(24.5),
                                  child: activeBytes != null
                                      ? Image.memory(activeBytes, fit: BoxFit.cover)
                                      : Container(
                                          color: p.card,
                                          child: Icon(Icons.watch_outlined, size: 70, color: p.accent),
                                        ),
                                )
                              : ClipOval(
                                  child: activeBytes != null
                                      ? Image.memory(activeBytes, fit: BoxFit.cover)
                                      : Container(
                                          color: p.card,
                                          child: Icon(Icons.watch_outlined, size: 70, color: p.accent),
                                        ),
                                ),
                        ),
                      ),
                      if (activeBytes != null)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => _openZoomPreview(activeBytes),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                shape: BoxShape.circle,
                                border: Border.all(color: p.accent.withValues(alpha: 0.8), width: 1),
                              ),
                              child: Icon(Icons.zoom_in_rounded, color: p.accentLight, size: 18),
                            ),
                          ),
                        ),
                      if (watch.aodBytes != null)
                        Positioned(
                          bottom: 0,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () {
                              setState(() {
                                _showAod = !_showAod;
                              });
                            },
                            icon: Icon(_showAod ? Icons.wb_sunny : Icons.nightlight_round, size: 14),
                            label: Text(
                              _showAod ? appLocale.t('normalCover') : appLocale.t('aodPreview'),
                              style: GoogleFonts.montserrat(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (activeBytes != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      appLocale.t('tapToZoom'),
                      style: GoogleFonts.montserrat(
                        color: p.textSecondary.withValues(alpha: 0.65),
                        fontSize: 10,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Kadran İsmi ve Yazar
                  Text(
                    watch.displayName,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: p.isDark ? p.accentLight : p.accentDark,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  if (watch.author.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      appLocale.t('designer', {'author': watch.author}),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        color: p.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),

                  // Aksiyon Butonları: Favori + Paylaş + Sil
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFav ? const Color(0xFFFFD700) : p.card,
                          foregroundColor: isFav ? Colors.black : const Color(0xFFFFD700),
                          side: const BorderSide(color: Color(0xFFFFD700), width: 1),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          elevation: isFav ? 4 : 0,
                        ),
                        onPressed: () => widget.collectionService.toggleFavorite(watch.filePath),
                        icon: Icon(isFav ? Icons.star_rounded : Icons.star_outline_rounded, size: 18),
                        label: Text(
                          isFav ? appLocale.t('removeFromFavorites') : appLocale.t('addToFavorites'),
                          style: GoogleFonts.montserrat(fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: p.accent),
                          foregroundColor: p.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onPressed: _shareFile,
                        icon: const Icon(Icons.share_outlined, size: 17),
                        label: Text(
                          appLocale.t('shareHwt'),
                          style: GoogleFonts.montserrat(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.8)),
                          foregroundColor: Colors.redAccent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onPressed: _confirmDelete,
                        icon: const Icon(Icons.delete_outline, size: 17),
                        label: Text(
                          appLocale.t('deleteHwt'),
                          style: GoogleFonts.montserrat(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // GRUPLAR BÖLÜMÜ (İçeriden grup aç & ekle)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        appLocale.t('manageGroups').toUpperCase(),
                        style: GoogleFonts.outfit(
                          color: p.isDark ? p.accentLight : p.accentDark,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openCreateGroupDialog,
                        icon: Icon(Icons.add_circle_outline, color: p.accent, size: 17),
                        label: Text(
                          appLocale.t('createGroup'),
                          style: GoogleFonts.montserrat(
                            color: p.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (groups.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        appLocale.t('noGroupsYet'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: groups.map((group) {
                          final inGroup = group.watchPaths.contains(watch.filePath);
                          return FilterChip(
                            selected: inGroup,
                            onSelected: (_) => widget.collectionService.toggleWatchInGroup(group.id, watch.filePath),
                            backgroundColor: p.card,
                            selectedColor: group.color.withValues(alpha: 0.25),
                            checkmarkColor: group.color,
                            side: BorderSide(
                              color: inGroup ? group.color : p.border,
                              width: inGroup ? 1.4 : 0.9,
                            ),
                            avatar: CircleAvatar(
                              backgroundColor: group.color,
                              radius: 6,
                            ),
                            label: Text(
                              group.name,
                              style: GoogleFonts.montserrat(
                                color: inGroup ? p.textPrimary : p.textSecondary,
                                fontSize: 12,
                                fontWeight: inGroup ? FontWeight.bold : FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 20),

                  // Özellik Kartları Grid
                  _buildSpecsGrid(watch, appLocale, p, dateStr),
                  const SizedBox(height: 16),

                  // Açıklama Metni (Varsa)
                  if (watch.description.isNotEmpty) ...[
                    _buildSectionHeader(appLocale.t('description'), p),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        watch.description,
                        style: GoogleFonts.montserrat(
                          color: p.textSecondary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // XML Metadata Detayları
                  if (watch.xmlMetadata.isNotEmpty) ...[
                    _buildSectionHeader(appLocale.t('xmlConfig'), p),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: watch.xmlMetadata.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: p.isDark ? Colors.white10 : Colors.black12,
                        ),
                        itemBuilder: (context, index) {
                          final key = watch.xmlMetadata.keys.elementAt(index);
                          final value = watch.xmlMetadata[key] ?? '';
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    key,
                                    style: GoogleFonts.montserrat(
                                      color: p.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    value,
                                    style: GoogleFonts.montserrat(
                                      color: p.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Arşiv Dosya Listesi
                  _buildSectionHeader(appLocale.t('archiveContent', {'count': '${watch.fileList.length}'}), p),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _showAllFiles
                              ? watch.fileList.length
                              : (watch.fileList.length > 6 ? 6 : watch.fileList.length),
                          itemBuilder: (context, index) {
                            final file = watch.fileList[index];
                            final isImg = file.endsWith('.png') || file.endsWith('.jpg') || file.endsWith('.jpeg');
                            return ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: Icon(
                                isImg ? Icons.image_outlined : (file.endsWith('.xml') ? Icons.code : Icons.insert_drive_file_outlined),
                                color: isImg ? p.accent : Colors.grey,
                                size: 16,
                              ),
                              title: Text(
                                file,
                                style: GoogleFonts.montserrat(
                                  color: p.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          },
                        ),
                        if (watch.fileList.length > 6)
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _showAllFiles = !_showAllFiles;
                              });
                            },
                            child: Text(
                              _showAllFiles
                                  ? appLocale.t('showLess')
                                  : appLocale.t('showMore', {'count': '${watch.fileList.length}'}),
                              style: GoogleFonts.montserrat(
                                color: p.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, AppThemePalette p) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.outfit(
          color: p.isDark ? p.accentLight : p.accentDark,
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSpecsGrid(WatchFace watch, AppLocale appLocale, AppThemePalette p, String dateStr) {
    final items = [
      {
        'label': appLocale.t('targetDevice'),
        'value': watch.compatibleModelFull.isNotEmpty ? watch.compatibleModelFull : appLocale.t('defaultDevice'),
        'icon': Icons.watch,
      },
      {
        'label': appLocale.t('resolutionLabel'),
        'value': watch.resolutionText.isNotEmpty ? watch.resolutionText : appLocale.t('notSpecified'),
        'icon': Icons.aspect_ratio,
      },
      {'label': appLocale.t('fileSize'), 'value': watch.formattedSize, 'icon': Icons.data_usage},
      {'label': appLocale.t('version'), 'value': watch.version.isNotEmpty ? watch.version : appLocale.t('notSpecified'), 'icon': Icons.tag},
      {'label': appLocale.t('imageCount'), 'value': appLocale.t('imagesUnit', {'count': '${watch.imageCount}'}), 'icon': Icons.photo_library_outlined},
      {'label': appLocale.t('dateModified'), 'value': dateStr, 'icon': Icons.calendar_today_outlined},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Icon(item['icon'] as IconData, color: p.accent, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item['label'] as String,
                      style: GoogleFonts.montserrat(
                        color: p.textSecondary.withValues(alpha: 0.6),
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item['value'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        color: p.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
