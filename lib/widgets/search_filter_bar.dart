import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization_service.dart';
import '../theme/luxury_theme.dart';

enum SortOption {
  nameAsc,
  nameDesc,
  sizeDesc,
  sizeAsc,
  dateDesc,
  dateAsc,
}

class SearchFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final SortOption currentSort;
  final ValueChanged<SortOption> onSortChanged;
  final AppLocale appLocale;
  final AppThemePalette palette;

  const SearchFilterBar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.currentSort,
    required this.onSortChanged,
    required this.appLocale,
    required this.palette,
  });

  String _getSortLabel(SortOption option) {
    switch (option) {
      case SortOption.nameAsc:
        return appLocale.t('sortNameAsc');
      case SortOption.nameDesc:
        return appLocale.t('sortNameDesc');
      case SortOption.sizeDesc:
        return appLocale.t('sortSizeDesc');
      case SortOption.sizeAsc:
        return appLocale.t('sortSizeAsc');
      case SortOption.dateDesc:
        return appLocale.t('sortDateDesc');
      case SortOption.dateAsc:
        return appLocale.t('sortDateAsc');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Arama Kutusu
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: p.border,
                  width: 1,
                ),
              ),
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: GoogleFonts.montserrat(
                  color: p.textPrimary,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: appLocale.t('searchHint'),
                  hintStyle: GoogleFonts.montserrat(
                    color: p.textSecondary.withValues(alpha: 0.45),
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(Icons.search, color: p.accent, size: 18),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16, color: Colors.grey),
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Sıralama Butonu
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: p.accent.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: PopupMenuButton<SortOption>(
              icon: Icon(Icons.sort_rounded, color: p.accent, size: 20),
              tooltip: appLocale.t('sortTooltip'),
              color: p.surface,
              onSelected: onSortChanged,
              itemBuilder: (context) => SortOption.values.map((option) {
                final isSelected = option == currentSort;
                return PopupMenuItem<SortOption>(
                  value: option,
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        color: isSelected ? p.accent : Colors.grey,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _getSortLabel(option),
                        style: GoogleFonts.montserrat(
                          color: isSelected ? p.accent : p.textSecondary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
