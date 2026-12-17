import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../models/watch_face.dart';
import '../services/hwt_service.dart';
import '../services/localization_service.dart';
import '../services/storage_service.dart';
import '../theme/luxury_theme.dart';

class WatchTargetModel {
  final String id;
  final String name;
  final int width;
  final int height;
  final bool isRound;

  const WatchTargetModel({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.isRound,
  });

  String get resolutionLabel => '$width×$height';
}

enum CreatorDialType { analog, digital, hybrid }

enum CreatorIndexStyle { ticks, dots, none }

class CreatorView extends StatefulWidget {
  final AppLocale appLocale;
  final AppThemePalette palette;
  final VoidCallback onProjectPublished;

  const CreatorView({
    super.key,
    required this.appLocale,
    required this.palette,
    required this.onProjectPublished,
  });

  @override
  State<CreatorView> createState() => _CreatorViewState();
}

class _CreatorViewState extends State<CreatorView> {
  static const List<WatchTargetModel> _models = [
    WatchTargetModel(id: 'gt4', name: 'Watch GT 3 / GT 4 / GT 5', width: 466, height: 466, isRound: true),
    WatchTargetModel(id: 'gt2_46', name: 'Watch GT 2 / 2e (46mm)', width: 454, height: 454, isRound: true),
    WatchTargetModel(id: 'gt2_42', name: 'Watch GT 2 (42mm)', width: 390, height: 390, isRound: true),
    WatchTargetModel(id: 'w4_ult', name: 'Watch 4 Pro / Ultimate', width: 480, height: 480, isRound: true),
    WatchTargetModel(id: 'fit3', name: 'Watch Fit 3 / Watch D2', width: 408, height: 480, isRound: false),
    WatchTargetModel(id: 'fit2', name: 'Watch Fit 2', width: 336, height: 480, isRound: false),
    WatchTargetModel(id: 'fit1', name: 'Watch Fit / Fit Elegant', width: 280, height: 456, isRound: false),
    WatchTargetModel(id: 'band', name: 'Huawei Band 7 / 8 / 9', width: 194, height: 368, isRound: false),
  ];

  static const List<Color> _bgColors = [
    Color(0xFF090B10),
    Color(0xFF131722),
    Color(0xFF1B0E2E),
    Color(0xFF082032),
    Color(0xFF09261C),
    Color(0xFF2B0B14),
    Color(0xFF1F2937),
    Color(0xFFF5F2EB),
  ];

  static const List<Color> _fgColors = [
    Color(0xFFD4AF37),
    Color(0xFFF5D77F),
    Color(0xFFFFFFFF),
    Color(0xFF38BDF8),
    Color(0xFF34D399),
    Color(0xFFFB7185),
    Color(0xFFC084FC),
    Color(0xFF111827),
  ];

  int _subTab = 0; // 0: Tasarımcı, 1: Projelerim
  WatchTargetModel _selectedModel = _models.first;
  CreatorDialType _dialType = CreatorDialType.hybrid;
  CreatorIndexStyle _indexStyle = CreatorIndexStyle.ticks;
  Color _bgColor = const Color(0xFF090B10);
  Color _accentColor = const Color(0xFFD4AF37);
  Uint8List? _bgImageBytes;
  bool _showDate = true;
  bool _showSteps = true;
  bool _showHeart = true;
  bool _showBattery = true;
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController(text: 'Luxury Custom');
  final TextEditingController _authorController = TextEditingController(text: 'HWT Creator');
  final GlobalKey _canvasKey = GlobalKey();

  List<WatchFace> _projects = [];
  bool _loadingProjects = false;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() => _loadingProjects = true);
    final files = await StorageService.scanCreatorProjects();
    final loaded = <WatchFace>[];
    for (final f in files) {
      final parsed = await HwtService.parseHwtFile(f);
      if (parsed != null) loaded.add(parsed);
    }
    if (mounted) {
      setState(() {
        _projects = loaded;
        _loadingProjects = false;
      });
    }
  }

  Future<void> _pickBackgroundImage() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result.isNotEmpty && result.first.path != null) {
      final bytes = await File(result.first.path!).readAsBytes();
      if (mounted) {
        setState(() => _bgImageBytes = bytes);
      }
    }
  }

  Future<void> _buildAndSaveHwt() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final boundary = _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Canvas not ready');

      final pixelRatio = _selectedModel.width / boundary.size.width;
      final image = await boundary.toImage(pixelRatio: pixelRatio.clamp(1.0, 3.0));
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('PNG encoding failed');
      final pngBytes = byteData.buffer.asUint8List();

      final rawTitle = _nameController.text.trim().isEmpty ? 'Custom Watch' : _nameController.text.trim();
      final author = _authorController.text.trim().isEmpty ? 'HWT Creator' : _authorController.text.trim();
      final safeFileName = rawTitle.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${safeFileName}_$timestamp.hwt';

      final descXml = '''<?xml version="1.0" encoding="UTF-8"?>
<HwTheme>
  <title>$rawTitle</title>
  <title-cn>$rawTitle</title-cn>
  <author>$author</author>
  <designer>$author</designer>
  <version>1.0.0</version>
  <screen>${_selectedModel.width}*${_selectedModel.height}</screen>
  <dpi>${_selectedModel.width}</dpi>
  <device>${_selectedModel.name}</device>
  <briefInfo>Created with HWT Lister Mobile Creator (${_selectedModel.resolutionLabel})</briefInfo>
</HwTheme>''';

      final configXml = '''<?xml version="1.0" encoding="UTF-8"?>
<watchface width="${_selectedModel.width}" height="${_selectedModel.height}">
  <watch_face_info>
    <name>$rawTitle</name>
    <author>$author</author>
    <resolution>${_selectedModel.width}x${_selectedModel.height}</resolution>
    <device>${_selectedModel.name}</device>
  </watch_face_info>
  <layer type="background" src="res/bg.png" />
  <layer type="time" mode="${_dialType.name}" />
  <layer type="widgets" date="$_showDate" steps="$_showSteps" heart="$_showHeart" battery="$_showBattery" />
</watchface>''';

      final archive = Archive();
      archive.addFile(ArchiveFile('description.xml', utf8.encode(descXml).length, utf8.encode(descXml)));
      archive.addFile(ArchiveFile('watchface/watch_face_config.xml', utf8.encode(configXml).length, utf8.encode(configXml)));
      archive.addFile(ArchiveFile('preview/cover.png', pngBytes.length, pngBytes));
      archive.addFile(ArchiveFile('watchface/res/bg.png', pngBytes.length, pngBytes));

      final zipBytes = ZipEncoder().encode(archive);
      final creatorDir = await StorageService.getCreatorProjectsDirectory();
      final outFile = File('${creatorDir.path}/$fileName');
      await outFile.writeAsBytes(zipBytes);

      await _loadProjects();

      if (mounted) {
        setState(() {
          _isSaving = false;
          _subTab = 1;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: widget.palette.card,
            content: Text(
              widget.appLocale.t('creatorSavedSuccess', {'name': rawTitle}),
              style: GoogleFonts.montserrat(color: widget.palette.accentLight, fontSize: 12.5),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade900,
            content: Text(
              widget.appLocale.t('creatorSaveError'),
              style: GoogleFonts.montserrat(color: Colors.white, fontSize: 12.5),
            ),
          ),
        );
      }
    }
  }

  Future<void> _publishProject(WatchFace project) async {
    final copied = await StorageService.publishCreatorProjectToMain(File(project.filePath));
    if (!mounted) return;
    if (copied != null) {
      widget.onProjectPublished();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: widget.palette.card,
          content: Text(
            widget.appLocale.t('creatorPublishedSuccess', {'name': project.displayName}),
            style: GoogleFonts.montserrat(color: widget.palette.accentLight, fontSize: 12.5),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final loc = widget.appLocale;

    return Column(
      children: [
        // Üst Başlık & Alt Sekmeler
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.border)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_fix_high_outlined, color: p.accent, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    loc.t('creatorTitle'),
                    style: GoogleFonts.cinzel(
                      color: p.isDark ? p.accentLight : p.accentDark,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildSegmentBtn(
                      label: loc.t('creatorDesignTab'),
                      icon: Icons.brush_outlined,
                      selected: _subTab == 0,
                      onTap: () => setState(() => _subTab = 0),
                      p: p,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSegmentBtn(
                      label: '${loc.t('creatorProjectsTab')} (${_projects.length})',
                      icon: Icons.folder_copy_outlined,
                      selected: _subTab == 1,
                      onTap: () {
                        setState(() => _subTab = 1);
                        _loadProjects();
                      },
                      p: p,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _subTab == 0 ? _buildDesigner(p, loc) : _buildProjectsList(p, loc),
        ),
      ],
    );
  }

  Widget _buildSegmentBtn({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required AppThemePalette p,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.accent : p.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? p.accent : p.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.black : p.accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.montserrat(
                color: selected ? Colors.black : p.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesigner(AppThemePalette p, AppLocale loc) {
    final aspect = _selectedModel.width / _selectedModel.height;
    final canvasHeight = 220.0;
    final canvasWidth = (canvasHeight * aspect).clamp(115.0, 230.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Saat Modeli Seçimi
          Text(
            loc.t('creatorSelectModel'),
            style: GoogleFonts.cinzel(
              color: p.isDark ? p.accentLight : p.accentDark,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _models.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final m = _models[idx];
                final selected = m.id == _selectedModel.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedModel = m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? p.accent.withValues(alpha: 0.2) : p.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? p.accent : p.border,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: GoogleFonts.montserrat(
                            color: selected ? p.accent : p.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${m.resolutionLabel} • ${m.isRound ? 'Round' : 'Rect'}',
                          style: GoogleFonts.montserrat(
                            color: p.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // 2. Canlı Kadran Önizleme Canvas'ı
          Center(
            child: Column(
              children: [
                RepaintBoundary(
                  key: _canvasKey,
                  child: Container(
                    width: canvasWidth,
                    height: canvasHeight,
                    decoration: BoxDecoration(
                      color: _bgColor,
                      shape: _selectedModel.isRound ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius: _selectedModel.isRound ? null : BorderRadius.circular(30),
                      border: Border.all(color: _accentColor, width: 3),
                      image: _bgImageBytes != null
                          ? DecorationImage(
                              image: MemoryImage(_bgImageBytes!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: CustomPaint(
                      painter: _WatchFacePainter(
                        dialType: _dialType,
                        indexStyle: _indexStyle,
                        accentColor: _accentColor,
                        isRound: _selectedModel.isRound,
                        showDate: _showDate,
                        showSteps: _showSteps,
                        showHeart: _showHeart,
                        showBattery: _showBattery,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_selectedModel.name} (${_selectedModel.resolutionLabel})',
                  style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 3. Özelleştirme Araçları
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: loc.t('creatorFaceName'),
                          labelStyle: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _authorController,
                        style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          labelText: loc.t('creatorAuthorName'),
                          labelStyle: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Saat Tipi
                Text(loc.t('creatorDialType'), style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: CreatorDialType.values.map((t) {
                    final sel = _dialType == t;
                    return ChoiceChip(
                      selected: sel,
                      onSelected: (_) => setState(() => _dialType = t),
                      label: Text(t.name.toUpperCase(), style: GoogleFonts.montserrat(fontSize: 11, fontWeight: FontWeight.bold)),
                      selectedColor: p.accent,
                      labelStyle: TextStyle(color: sel ? Colors.black : p.textPrimary),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // İndeks Stili
                Text(loc.t('creatorIndexStyle'), style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: CreatorIndexStyle.values.map((s) {
                    final sel = _indexStyle == s;
                    return ChoiceChip(
                      selected: sel,
                      onSelected: (_) => setState(() => _indexStyle = s),
                      label: Text(s.name.toUpperCase(), style: GoogleFonts.montserrat(fontSize: 11, fontWeight: FontWeight.bold)),
                      selectedColor: p.accent,
                      labelStyle: TextStyle(color: sel ? Colors.black : p.textPrimary),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Arka Plan Rengi + Fotoğraf Seç
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(loc.t('bgColorLabel'), style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        if (_bgImageBytes != null)
                          TextButton(
                            onPressed: () => setState(() => _bgImageBytes = null),
                            child: Text(loc.t('cancel'), style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                          ),
                        TextButton.icon(
                          onPressed: _pickBackgroundImage,
                          icon: Icon(Icons.photo_library_outlined, size: 15, color: p.accent),
                          label: Text(loc.t('creatorPickBgImage'), style: TextStyle(color: p.accent, fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _bgColors.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final c = _bgColors[idx];
                      final sel = _bgColor.toARGB32() == c.toARGB32() && _bgImageBytes == null;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _bgColor = c;
                          _bgImageBytes = null;
                        }),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: sel ? p.accent : Colors.grey, width: sel ? 2.5 : 1),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // İbre / Yazı Rengi
                Text(loc.t('accentColorLabel'), style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _fgColors.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final c = _fgColors[idx];
                      final sel = _accentColor.toARGB32() == c.toARGB32();
                      return GestureDetector(
                        onTap: () => setState(() => _accentColor = c),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: sel ? Colors.white : Colors.grey, width: sel ? 2.5 : 1),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Widgetlar
                Text(loc.t('creatorWidgets'), style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilterChip(label: const Text('Tarih / Date'), selected: _showDate, onSelected: (v) => setState(() => _showDate = v)),
                    FilterChip(label: const Text('Adım / Steps'), selected: _showSteps, onSelected: (v) => setState(() => _showSteps = v)),
                    FilterChip(label: const Text('Nabız / BPM'), selected: _showHeart, onSelected: (v) => setState(() => _showHeart = v)),
                    FilterChip(label: const Text('Pil / Bat'), selected: _showBattery, onSelected: (v) => setState(() => _showBattery = v)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // HWT Oluştur Butonu
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isSaving ? null : _buildAndSaveHwt,
              icon: _isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.build_circle_outlined),
              label: Text(
                loc.t('creatorBuildHwt'),
                style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectsList(AppThemePalette p, AppLocale loc) {
    if (_loadingProjects) {
      return Center(child: CircularProgressIndicator(color: p.accent));
    }
    if (_projects.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.watch_later_outlined, size: 54, color: p.accent.withValues(alpha: 0.6)),
              const SizedBox(height: 14),
              Text(
                loc.t('creatorNoProjectsTitle'),
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(color: p.isDark ? p.accentLight : p.accentDark, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                loc.t('creatorNoProjectsDesc'),
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      itemCount: _projects.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final proj = _projects[idx];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: proj.isRectangular ? BoxShape.rectangle : BoxShape.circle,
                      borderRadius: proj.isRectangular ? BorderRadius.circular(12) : null,
                      border: Border.all(color: p.accent, width: 1.8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(proj.isRectangular ? 10 : 30),
                      child: proj.coverBytes != null
                          ? Image.memory(proj.coverBytes!, fit: BoxFit.cover)
                          : Icon(Icons.watch_outlined, color: p.accent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          proj.displayName,
                          style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${proj.compatibleModelBadge} • ${proj.formattedSize}',
                          style: GoogleFonts.montserrat(color: p.accent, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () async {
                      await StorageService.deleteWatchFile(proj.filePath);
                      _loadProjects();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.accent),
                        foregroundColor: p.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        SharePlus.instance.share(
                          ShareParams(files: [XFile(proj.filePath)], text: proj.displayName),
                        );
                      },
                      icon: const Icon(Icons.share_outlined, size: 16),
                      label: Text(loc.t('shareHwt'), style: const TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => _publishProject(proj),
                      icon: const Icon(Icons.verified_outlined, size: 16),
                      label: Text(
                        loc.t('creatorApprovePublish'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WatchFacePainter extends CustomPainter {
  final CreatorDialType dialType;
  final CreatorIndexStyle indexStyle;
  final Color accentColor;
  final bool isRound;
  final bool showDate;
  final bool showSteps;
  final bool showHeart;
  final bool showBattery;

  _WatchFacePainter({
    required this.dialType,
    required this.indexStyle,
    required this.accentColor,
    required this.isRound,
    required this.showDate,
    required this.showSteps,
    required this.showHeart,
    required this.showBattery,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(cx, cy) * 0.88;

    // İndeks çizgileri
    if (indexStyle != CreatorIndexStyle.none) {
      final tickPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.85)
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 12; i++) {
        final angle = (i * 30 - 90) * math.pi / 180;
        final isCardinal = i % 3 == 0;
        if (indexStyle == CreatorIndexStyle.ticks) {
          tickPaint.strokeWidth = isCardinal ? 3.0 : 1.6;
          final r1 = radius * (isCardinal ? 0.80 : 0.86);
          final r2 = radius * 0.96;
          canvas.drawLine(
            Offset(cx + math.cos(angle) * r1, cy + math.sin(angle) * r1),
            Offset(cx + math.cos(angle) * r2, cy + math.sin(angle) * r2),
            tickPaint,
          );
        } else {
          final r = radius * 0.88;
          canvas.drawCircle(
            Offset(cx + math.cos(angle) * r, cy + math.sin(angle) * r),
            isCardinal ? 3.2 : 1.8,
            tickPaint,
          );
        }
      }
    }

    // Dijital Saat
    if (dialType == CreatorDialType.digital || dialType == CreatorDialType.hybrid) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: '10:10',
          style: GoogleFonts.cinzel(
            color: accentColor,
            fontSize: dialType == CreatorDialType.digital ? radius * 0.42 : radius * 0.24,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dy = dialType == CreatorDialType.digital ? cy - textPainter.height / 2 : cy - radius * 0.42;
      textPainter.paint(canvas, Offset(cx - textPainter.width / 2, dy));
    }

    // Analog Akrep / Yelkovan
    if (dialType == CreatorDialType.analog || dialType == CreatorDialType.hybrid) {
      final hourPaint = Paint()
        ..color = accentColor
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round;
      final minPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.9)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;

      final hAngle = (-150) * math.pi / 180; // 10
      final mAngle = (-30) * math.pi / 180; // 2
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + math.cos(hAngle) * radius * 0.48, cy + math.sin(hAngle) * radius * 0.48),
        hourPaint,
      );
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + math.cos(mAngle) * radius * 0.72, cy + math.sin(mAngle) * radius * 0.72),
        minPaint,
      );
      canvas.drawCircle(Offset(cx, cy), 4.5, Paint()..color = accentColor);
    }

    // Widget / Komplikasyon metinleri
    void drawMiniLabel(String text, Offset offset) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: GoogleFonts.montserrat(
            color: accentColor.withValues(alpha: 0.9),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(offset.dx - tp.width / 2, offset.dy - tp.height / 2));
    }

    if (showDate) drawMiniLabel('FRI 17', Offset(cx, cy + radius * 0.38));
    if (showSteps) drawMiniLabel('8,420', Offset(cx - radius * 0.42, cy));
    if (showHeart) drawMiniLabel('♥ 72', Offset(cx + radius * 0.42, cy));
    if (showBattery) drawMiniLabel('92%', Offset(cx, cy + radius * 0.62));
  }

  @override
  bool shouldRepaint(covariant _WatchFacePainter oldDelegate) => true;
}
