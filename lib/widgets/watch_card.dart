import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/watch_face.dart';
import '../theme/luxury_theme.dart';

class WatchCard extends StatelessWidget {
  final WatchFace watch;
  final VoidCallback onTap;
  final AppThemePalette palette;
  final bool isFavorite;
  final Color? groupColor;

  const WatchCard({
    super.key,
    required this.watch,
    required this.onTap,
    required this.palette,
    this.isFavorite = false,
    this.groupColor,
  });

  @override
  Widget build(BuildContext context) {
    final modelBadge = watch.compatibleModelBadge;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFavorite
                ? const Color(0xFFFFD700).withValues(alpha: 0.65)
                : (groupColor != null
                    ? groupColor!.withValues(alpha: 0.55)
                    : palette.border),
            width: isFavorite || groupColor != null ? 1.2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: palette.isDark
                  ? Colors.black.withValues(alpha: 0.4)
                  : Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Saat Önizleme Alanı (Yuvarlak veya Watch Fit Dikdörtgen)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 22, 12, 6),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: watch.isRectangular
                            ? ((watch.width != null && watch.height != null)
                                ? (watch.width! / watch.height!).clamp(0.55, 1.15)
                                : 0.72)
                            : 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: watch.isRectangular ? BoxShape.rectangle : BoxShape.circle,
                            borderRadius: watch.isRectangular ? BorderRadius.circular(18) : null,
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.85),
                              width: 2.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: palette.accent.withValues(alpha: 0.2),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: watch.isRectangular
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(15.5),
                                  child: watch.coverBytes != null
                                      ? Image.memory(
                                          watch.coverBytes!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => _buildPlaceholder(),
                                        )
                                      : _buildPlaceholder(),
                                )
                              : ClipOval(
                                  child: watch.coverBytes != null
                                      ? Image.memory(
                                          watch.coverBytes!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => _buildPlaceholder(),
                                        )
                                      : _buildPlaceholder(),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Başlık ve Bilgiler
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: Column(
                    children: [
                      Text(
                        watch.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          color: palette.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (watch.author.isNotEmpty) ...[
                        Text(
                          watch.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: palette.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                      ] else ...[
                        const SizedBox(height: 4),
                      ],
                      // Boyut ve Görsel Sayısı Rozeti
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: palette.border,
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              watch.formattedSize,
                              style: GoogleFonts.montserrat(
                                color: palette.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (watch.imageCount > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: palette.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.image_outlined, color: palette.accent, size: 10),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${watch.imageCount}',
                                    style: GoogleFonts.montserrat(
                                      color: palette.accent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Sol Üst Rozet: Favori (Sarı Yıldız) veya Grup Rengi
            if (isFavorite)
              Positioned(
                top: 7,
                left: 7,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.isDark
                        ? Colors.black.withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFFD700), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFFFD700),
                    size: 13,
                  ),
                ),
              )
            else if (groupColor != null)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(
                    color: palette.isDark
                        ? Colors.black.withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(color: groupColor!, width: 1.2),
                  ),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: groupColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),

            // Sağ Üst Rozet: Çözünürlüğe göre uyumlu saat modeli
            if (modelBadge.isNotEmpty)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: palette.isDark
                        ? Colors.black.withValues(alpha: 0.72)
                        : Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: palette.accent.withValues(alpha: 0.55),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    modelBadge,
                    style: GoogleFonts.montserrat(
                      color: palette.isDark ? palette.accentLight : palette.accentDark,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: palette.surface,
      child: Center(
        child: Icon(
          Icons.watch_outlined,
          color: palette.accent.withValues(alpha: 0.5),
          size: 38,
        ),
      ),
    );
  }
}
