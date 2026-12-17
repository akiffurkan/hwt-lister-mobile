import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../theme/luxury_theme.dart';

class SettingsView extends StatelessWidget {
  final AppLocale appLocale;
  final ThemeController themeController;
  final String currentPath;
  final ScanMode scanMode;
  final List<String> customFolders;
  final ValueChanged<ScanMode> onScanModeChanged;
  final VoidCallback onPickFolder;
  final ValueChanged<String> onRemoveCustomFolder;
  final VoidCallback onCheckUpdates;

  const SettingsView({
    super.key,
    required this.appLocale,
    required this.themeController,
    required this.currentPath,
    required this.scanMode,
    required this.customFolders,
    required this.onScanModeChanged,
    required this.onPickFolder,
    required this.onRemoveCustomFolder,
    required this.onCheckUpdates,
  });

  static const List<Color> _bgSwatches = [
    Color(0xFF090B10), // Obsidian
    Color(0xFF0A0618), // Galaxy Deep
    Color(0xFF06131F), // Midnight Ocean
    Color(0xFF05140E), // Deep Forest
    Color(0xFF17070B), // Deep Crimson
    Color(0xFF18181B), // Zinc Charcoal
    Color(0xFF000000), // Pure AMOLED Black
    Color(0xFFF9F7F2), // Ivory White
    Color(0xFFF1F5F9), // Cool Slate Light
    Color(0xFFFFF1F2), // Soft Rose Light
  ];

  static const List<Color> _cardSwatches = [
    Color(0xFF191F2E),
    Color(0xFF1D123D),
    Color(0xFF122C44),
    Color(0xFF113325),
    Color(0xFF36141E),
    Color(0xFF27272A),
    Color(0xFF121212),
    Color(0xFFFFFFFF),
    Color(0xFFE2E8F0),
    Color(0xFFFFE4E6),
  ];

  static const List<Color> _accentSwatches = [
    Color(0xFFD4AF37), // Gold
    Color(0xFFC084FC), // Cosmic Purple
    Color(0xFF2DD4BF), // Turquoise
    Color(0xFF38BDF8), // Sky Blue
    Color(0xFF34D399), // Emerald
    Color(0xFFFB7185), // Ruby Rose
    Color(0xFFF97316), // Amber Orange
    Color(0xFF00F5D4), // Cyber Neon
    Color(0xFFEC4899), // Pink
    Color(0xFF6366F1), // Indigo
  ];

  @override
  Widget build(BuildContext context) {
    final p = themeController.palette;
    final currentPreset = themeController.preset;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Center(
            child: Column(
              children: [
                Icon(Icons.settings_outlined, color: p.accent, size: 28),
                const SizedBox(height: 6),
                Text(
                  appLocale.t('settings'),
                  style: GoogleFonts.outfit(
                    color: p.isDark ? p.accentLight : p.accentDark,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 1. GÖRÜNÜM TEMALARI
          _buildSectionHeader(appLocale.t('theme'), p),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: AppThemePreset.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.35,
            ),
            itemBuilder: (context, index) {
              final preset = AppThemePreset.values[index];
              final previewPalette = themeController.paletteFor(preset);
              final isSelected = currentPreset == preset;

              return GestureDetector(
                onTap: () => themeController.setPreset(preset),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: previewPalette.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? previewPalette.accent : previewPalette.border,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: previewPalette.accent.withValues(alpha: 0.28),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: previewPalette.bg,
                          shape: BoxShape.circle,
                          border: Border.all(color: previewPalette.accent, width: 2),
                        ),
                        child: Icon(
                          preset.icon,
                          color: previewPalette.accent,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appLocale.t(preset.localeKey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.montserrat(
                            color: previewPalette.textPrimary,
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle, color: previewPalette.accent, size: 16),
                    ],
                  ),
                ),
              );
            },
          ),

          // ÖZEL TEMA RENK STÜDYOSU
          if (currentPreset == AppThemePreset.custom) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.accent.withValues(alpha: 0.6), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.color_lens_outlined, color: p.accent, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        appLocale.t('customThemeStudio'),
                        style: GoogleFonts.outfit(
                          color: p.isDark ? p.accentLight : p.accentDark,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeThumbColor: p.accent,
                    title: Text(
                      appLocale.t('darkTextMode'),
                      style: GoogleFonts.montserrat(
                        color: p.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: themeController.customIsDark,
                    onChanged: (val) => themeController.updateCustomTheme(isDark: val),
                  ),
                  const SizedBox(height: 8),
                  _buildSwatchRow(
                    label: appLocale.t('bgColorLabel'),
                    swatches: _bgSwatches,
                    selectedColor: themeController.customBg,
                    palette: p,
                    onSelect: (c) => themeController.updateCustomTheme(bg: c),
                  ),
                  const SizedBox(height: 10),
                  _buildSwatchRow(
                    label: appLocale.t('cardColorLabel'),
                    swatches: _cardSwatches,
                    selectedColor: themeController.customCard,
                    palette: p,
                    onSelect: (c) => themeController.updateCustomTheme(card: c),
                  ),
                  const SizedBox(height: 10),
                  _buildSwatchRow(
                    label: appLocale.t('accentColorLabel'),
                    swatches: _accentSwatches,
                    selectedColor: themeController.customAccent,
                    palette: p,
                    onSelect: (c) => themeController.updateCustomTheme(accent: c),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),

          // 2. DİL SEÇİMİ
          _buildSectionHeader(appLocale.t('language'), p),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: AppLanguage.values.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: p.isDark ? Colors.white10 : Colors.black12,
              ),
              itemBuilder: (context, index) {
                final lang = AppLanguage.values[index];
                final isSelected = appLocale.current == lang;

                return Material(
                  color: Colors.transparent,
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                    leading: Text(lang.flag, style: const TextStyle(fontSize: 22)),
                    title: Text(
                      lang.nativeName,
                      style: GoogleFonts.montserrat(
                        color: isSelected ? p.accent : p.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      lang.englishName,
                      style: GoogleFonts.montserrat(
                        color: p.textSecondary.withValues(alpha: 0.6),
                        fontSize: 10.5,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle, color: p.accent, size: 20)
                        : Icon(Icons.circle_outlined, color: p.textSecondary.withValues(alpha: 0.25), size: 20),
                    onTap: () => appLocale.setLanguage(lang),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // 3. HWT TARAMA KAYNAĞI & KLASÖR YOLU
          _buildSectionHeader(appLocale.t('scanSourceTitle'), p),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...ScanMode.values.map((mode) {
                  final isSel = scanMode == mode;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: mode == ScanMode.customFolder
                          ? onPickFolder
                          : () => onScanModeChanged(mode),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSel ? p.accent.withValues(alpha: 0.14) : p.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSel ? p.accent : p.border,
                            width: isSel ? 1.4 : 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              mode == ScanMode.huaweiFolder
                                  ? Icons.folder_special_outlined
                                  : (mode == ScanMode.allDevice
                                      ? Icons.phone_android_outlined
                                      : Icons.drive_folder_upload_outlined),
                              color: isSel ? p.accent : p.textSecondary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appLocale.t(mode.localeKey),
                                    style: GoogleFonts.montserrat(
                                      color: isSel ? p.accent : p.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (mode == ScanMode.customFolder && customFolders.isNotEmpty)
                                    Text(
                                      appLocale.t('selectedFoldersCount', {'count': '${customFolders.length}'}),
                                      style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 10.5),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                              color: isSel ? p.accent : p.textSecondary.withValues(alpha: 0.4),
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (scanMode == ScanMode.customFolder || customFolders.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ...customFolders.map((folderPath) {
                    final folderName = folderPath.split('/').where((s) => s.isNotEmpty).lastOrNull ?? folderPath;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.folder_outlined, color: p.accent, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  folderName,
                                  style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  folderPath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(Icons.close, color: Colors.redAccent, size: 16),
                            onPressed: () => onRemoveCustomFolder(folderPath),
                          ),
                        ],
                      ),
                    );
                  }),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.accent),
                        foregroundColor: p.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: onPickFolder,
                      icon: const Icon(Icons.create_new_folder_outlined, size: 17),
                      label: Text(
                        appLocale.t('addFolder'),
                        style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 4. UYGULAMA BİLGİSİ & GÜNCELLEME
          _buildSectionHeader(appLocale.t('appInfo'), p),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      appLocale.t('versionLabel'),
                      style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 12),
                    ),
                    Text(
                      'v${UpdateService.currentVersion} "${UpdateService.codename}"',
                      style: GoogleFonts.montserrat(
                        color: p.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      appLocale.t('developer'),
                      style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 12),
                    ),
                    Text(
                      'Akif Furkan EMİR',
                      style: GoogleFonts.montserrat(
                        color: p.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.accent),
                      foregroundColor: p.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onCheckUpdates,
                    icon: const Icon(Icons.system_update_outlined, size: 18),
                    label: Text(
                      appLocale.t('checkUpdates'),
                      style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwatchRow({
    required String label,
    required List<Color> swatches,
    required Color selectedColor,
    required AppThemePalette palette,
    required ValueChanged<Color> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            color: palette.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: swatches.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final c = swatches[idx];
              final isSelected = c.toARGB32() == selectedColor.toARGB32();
              return GestureDetector(
                onTap: () => onSelect(c),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? palette.accent : Colors.grey.withValues(alpha: 0.4),
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check,
                          size: 14,
                          color: c.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
      ],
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
}
