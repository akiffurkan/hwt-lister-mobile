import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../theme/luxury_theme.dart';

class QuickSetupScreen extends StatefulWidget {
  final AppLocale appLocale;
  final ThemeController themeController;
  final VoidCallback onFinished;

  const QuickSetupScreen({
    super.key,
    required this.appLocale,
    required this.themeController,
    required this.onFinished,
  });

  @override
  State<QuickSetupScreen> createState() => _QuickSetupScreenState();
}

class _QuickSetupScreenState extends State<QuickSetupScreen> {
  ScanMode _selectedScanMode = ScanMode.huaweiFolder;
  final List<String> _customFolders = [];
  bool _isFinishing = false;

  Future<void> _pickCustomFolder() async {
    await StorageService.requestPermissions();
    final picked = await StorageService.pickCustomDirectory();
    if (picked != null && mounted) {
      setState(() {
        if (!_customFolders.contains(picked)) {
          _customFolders.add(picked);
        }
        _selectedScanMode = ScanMode.customFolder;
      });
    }
  }

  Future<void> _finishSetup() async {
    setState(() => _isFinishing = true);
    await StorageService.requestPermissions();
    await StorageService.saveScanPreferences(
      _selectedScanMode,
      customFolders: _customFolders,
    );
    await UpdateService.markQuickSetupCompleted();
    await UpdateService.markChangelogSeen();
    if (mounted) {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.themeController.palette;
    final loc = widget.appLocale;

    return Directionality(
      textDirection: loc.textDirection,
      child: Scaffold(
        backgroundColor: p.bg,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo & Başlık
                      Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.card,
                                border: Border.all(color: p.accent, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.accent.withValues(alpha: 0.25),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Icon(Icons.watch_outlined, color: p.accent, size: 42),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              loc.t('quickSetupTitle'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: p.isDark ? p.accentLight : p.accentDark,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              loc.t('quickSetupSubtitle'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.montserrat(
                                color: p.textSecondary,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // 1. Dil Seçimi
                      _sectionTitle('1. ${loc.t('language')}', p),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: AppLanguage.values.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final lang = AppLanguage.values[idx];
                            final selected = loc.current == lang;
                            return ChoiceChip(
                              selected: selected,
                              onSelected: (_) => loc.setLanguage(lang),
                              backgroundColor: p.card,
                              selectedColor: p.accent.withValues(alpha: 0.22),
                              side: BorderSide(color: selected ? p.accent : p.border),
                              avatar: Text(lang.flag, style: const TextStyle(fontSize: 16)),
                              label: Text(
                                lang.nativeName,
                                style: GoogleFonts.montserrat(
                                  color: selected ? p.accent : p.textPrimary,
                                  fontSize: 12,
                                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 2. Tema Seçimi
                      _sectionTitle('2. ${loc.t('theme')}', p),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: AppThemePreset.values.length - 1, // Custom hariç hızlı seçimler
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 2.6,
                        ),
                        itemBuilder: (context, idx) {
                          final preset = AppThemePreset.values[idx];
                          final prev = widget.themeController.paletteFor(preset);
                          final isSelected = widget.themeController.preset == preset;

                          return GestureDetector(
                            onTap: () => widget.themeController.setPreset(preset),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: prev.card,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? prev.accent : prev.border,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(preset.icon, color: prev.accent, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      loc.t(preset.localeKey),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.montserrat(
                                        color: prev.textPrimary,
                                        fontSize: 11,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // 3. HWT Okuma Dizini
                      _sectionTitle('3. ${loc.t('scanSourceTitle')}', p),
                      const SizedBox(height: 10),
                      _buildScanOption(
                        mode: ScanMode.huaweiFolder,
                        icon: Icons.folder_special_outlined,
                        title: loc.t('scanModeHuawei'),
                        subtitle: loc.t('scanModeHuaweiDesc'),
                        p: p,
                      ),
                      const SizedBox(height: 8),
                      _buildScanOption(
                        mode: ScanMode.allDevice,
                        icon: Icons.phone_android_outlined,
                        title: loc.t('scanModeAllDevice'),
                        subtitle: loc.t('scanModeAllDeviceDesc'),
                        p: p,
                      ),
                      const SizedBox(height: 8),
                      _buildScanOption(
                        mode: ScanMode.customFolder,
                        icon: Icons.drive_folder_upload_outlined,
                        title: loc.t('scanModeCustom'),
                        subtitle: _customFolders.isEmpty
                            ? loc.t('scanModeCustomDesc')
                            : loc.t('selectedFoldersCount', {'count': '${_customFolders.length}'}),
                        p: p,
                        onTapOverride: _pickCustomFolder,
                      ),
                      if (_customFolders.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _customFolders.map((folder) {
                            final name = folder.split('/').where((s) => s.isNotEmpty).lastOrNull ?? folder;
                            return Chip(
                              backgroundColor: p.card,
                              side: BorderSide(color: p.accent.withValues(alpha: 0.6)),
                              label: Text(name, style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 11)),
                              deleteIcon: Icon(Icons.close, size: 14, color: p.accent),
                              onDeleted: () => setState(() => _customFolders.remove(folder)),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Alt Başlat Butonu
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isFinishing ? null : _finishSetup,
                    icon: _isFinishing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      loc.t('quickSetupFinish'),
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, AppThemePalette p) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.outfit(
        color: p.isDark ? p.accentLight : p.accentDark,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildScanOption({
    required ScanMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
    required AppThemePalette p,
    VoidCallback? onTapOverride,
  }) {
    final isSelected = _selectedScanMode == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTapOverride ?? () => setState(() => _selectedScanMode = mode),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? p.accent : p.border,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? p.accent : p.textSecondary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.montserrat(
                      color: isSelected ? p.accent : p.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      color: p.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? p.accent : p.textSecondary.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}
