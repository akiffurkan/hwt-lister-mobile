import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/watch_face.dart';
import '../services/collection_service.dart';
import '../services/hwt_service.dart';
import '../services/localization_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../theme/luxury_theme.dart';
import '../widgets/creator_view.dart';
import '../widgets/language_sheet.dart';
import '../widgets/search_filter_bar.dart';
import '../widgets/settings_view.dart';
import '../widgets/stats_header.dart';
import '../widgets/watch_card.dart';
import '../widgets/watch_detail_sheet.dart';

class HomeScreen extends StatefulWidget {
  final AppLocale appLocale;
  final ThemeController themeController;
  final CollectionService collectionService;

  const HomeScreen({
    super.key,
    required this.appLocale,
    required this.themeController,
    required this.collectionService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<WatchFace> _allWatches = [];
  List<WatchFace> _filteredWatches = [];
  bool _isLoading = true;
  String _statusMessage = '';
  ScanMode _scanMode = ScanMode.huaweiFolder;
  List<String> _customFolders = [];
  String _currentPath = StorageService.androidPrimaryHuaweiPath;
  SortOption _currentSort = SortOption.nameAsc;
  int _totalBytes = 0;

  int _currentTabIndex = 0; // 0: Kadranlar, 1: Favoriler, 2: Oluştur, 3: Gruplar, 4: Ayarlar
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runStartupDialogs());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runStartupDialogs() async {
    // 1. Tek seferlik sürüm güncelleme changelog penceresi
    final showChangelog = await UpdateService.shouldShowChangelog();
    if (showChangelog && mounted) {
      await _showChangelogDialog();
      await UpdateService.markChangelogSeen();
    }

    // 2. GitHub Releases üzerinden yeni sürüm kontrolü
    final release = await UpdateService.checkForUpdate();
    if (release != null && mounted) {
      final dismissed = await UpdateService.isUpdateDismissed(release.version);
      if (!dismissed && mounted) {
        _showUpdateAvailableDialog(release, fromManualCheck: false);
      }
    }
  }

  Future<void> _showChangelogDialog() async {
    final p = widget.themeController.palette;
    final loc = widget.appLocale;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.accent, width: 1.4),
        ),
        title: Row(
          children: [
            Icon(Icons.new_releases_outlined, color: p.accent, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.t('changelogTitle', {
                  'version': '${UpdateService.currentVersion} "${UpdateService.codename}"',
                }),
                style: GoogleFonts.outfit(
                  color: p.isDark ? p.accentLight : p.accentDark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            loc.t('changelogBody'),
            style: GoogleFonts.montserrat(
              color: p.textSecondary,
              fontSize: 12.5,
              height: 1.55,
            ),
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                loc.t('okBtn'),
                style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showUpdateAvailableDialog(ReleaseInfo release, {required bool fromManualCheck}) async {
    final p = widget.themeController.palette;
    final loc = widget.appLocale;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.accent, width: 1.4),
        ),
        title: Row(
          children: [
            Icon(Icons.system_update_outlined, color: p.accent, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                loc.t('updateAvailableTitle', {'version': release.version}),
                style: GoogleFonts.outfit(
                  color: p.isDark ? p.accentLight : p.accentDark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                release.title,
                style: GoogleFonts.montserrat(
                  color: p.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (release.body.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  release.body,
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                    color: p.textSecondary,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (!fromManualCheck)
            TextButton(
              onPressed: () async {
                await UpdateService.dismissUpdateVersion(release.version);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(
                loc.t('dontShowAgain'),
                style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 11.5),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              loc.t('laterBtn'),
              style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 12),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final target = Uri.parse(release.apkDownloadUrl ?? release.releaseUrl);
              await launchUrl(target, mode: LaunchMode.externalApplication);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.download_rounded, size: 16),
            label: Text(
              loc.t('downloadUpdate'),
              style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleManualUpdateCheck() async {
    final p = widget.themeController.palette;
    final loc = widget.appLocale;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.card,
        duration: const Duration(seconds: 2),
        content: Text(
          loc.t('checkingUpdates'),
          style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 12.5),
        ),
      ),
    );

    final release = await UpdateService.checkForUpdate();
    if (!mounted) return;

    if (release != null) {
      _showUpdateAvailableDialog(release, fromManualCheck: true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: p.card,
          content: Text(
            loc.t('upToDateMsg', {'version': UpdateService.currentVersion}),
            style: GoogleFonts.montserrat(color: p.accentLight, fontSize: 12.5),
          ),
        ),
      );
    }
  }

  Future<void> _initAndLoad({ScanMode? overrideMode, List<String>? overrideFolders}) async {
    setState(() {
      _isLoading = true;
      _statusMessage = widget.appLocale.t('scanPermissions');
    });

    await StorageService.requestPermissions();

    final (savedMode, savedFolders) = await StorageService.loadScanPreferences();
    final activeMode = overrideMode ?? savedMode;
    final activeFolders = overrideFolders ?? savedFolders;

    if (mounted) {
      setState(() {
        _scanMode = activeMode;
        _customFolders = activeFolders;
        if (activeMode == ScanMode.allDevice) {
          _currentPath = widget.appLocale.t('scanModeAllDevice');
        } else if (activeMode == ScanMode.customFolder && activeFolders.isNotEmpty) {
          _currentPath = activeFolders.length == 1
              ? activeFolders.first
              : widget.appLocale.t('selectedFoldersCount', {'count': '${activeFolders.length}'});
        } else {
          _currentPath = StorageService.androidPrimaryHuaweiPath;
        }
        _statusMessage = widget.appLocale.t('scanSearching');
      });
    }

    final files = await StorageService.scanHwtFiles(
      mode: activeMode,
      customFolders: activeFolders,
    );

    final loadedWatches = <WatchFace>[];
    int totalBytes = 0;

    for (int i = 0; i < files.length; i++) {
      final file = files[i];
      if (mounted) {
        setState(() {
          _statusMessage = widget.appLocale.t('scanParsing', {
            'current': '${i + 1}',
            'total': '${files.length}',
          });
        });
      }
      final parsed = await HwtService.parseHwtFile(file);
      if (parsed != null) {
        loadedWatches.add(parsed);
        totalBytes += parsed.fileSizeBytes;
      }
    }

    if (mounted) {
      setState(() {
        _allWatches = loadedWatches;
        _totalBytes = totalBytes;
        _isLoading = false;
        _applyFilterAndSort();
      });
    }
  }

  void _applyFilterAndSort() {
    final query = _searchController.text.trim().toLowerCase();
    var list = _allWatches.where((w) {
      if (query.isEmpty) return true;
      return w.displayName.toLowerCase().contains(query) ||
          w.author.toLowerCase().contains(query) ||
          w.description.toLowerCase().contains(query) ||
          w.fileName.toLowerCase().contains(query) ||
          w.compatibleModelBadge.toLowerCase().contains(query);
    }).toList();

    switch (_currentSort) {
      case SortOption.nameAsc:
        list.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
        break;
      case SortOption.nameDesc:
        list.sort((a, b) => b.displayName.toLowerCase().compareTo(a.displayName.toLowerCase()));
        break;
      case SortOption.sizeDesc:
        list.sort((a, b) => b.fileSizeBytes.compareTo(a.fileSizeBytes));
        break;
      case SortOption.sizeAsc:
        list.sort((a, b) => a.fileSizeBytes.compareTo(b.fileSizeBytes));
        break;
      case SortOption.dateDesc:
        list.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
        break;
      case SortOption.dateAsc:
        list.sort((a, b) => a.modifiedDate.compareTo(b.modifiedDate));
        break;
    }

    setState(() {
      _filteredWatches = list;
    });
  }

  Future<void> _handleImport() async {
    final p = widget.themeController.palette;
    final imported = await StorageService.pickAndImportHwtFiles();
    if (imported.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: p.card,
          content: Text(
            widget.appLocale.t('importedSuccess', {'count': '${imported.length}'}),
            style: GoogleFonts.montserrat(color: p.accentLight),
          ),
        ),
      );
      _initAndLoad();
    }
  }

  Future<void> _handlePickFolder() async {
    final pickedPath = await StorageService.pickCustomDirectory();
    if (pickedPath != null && mounted) {
      final updated = await StorageService.addCustomFolder(pickedPath);
      _initAndLoad(overrideMode: ScanMode.customFolder, overrideFolders: updated);
    }
  }

  Future<void> _handleRemoveCustomFolder(String folderPath) async {
    final updated = await StorageService.removeCustomFolder(folderPath);
    if (mounted) {
      _initAndLoad(overrideMode: _scanMode, overrideFolders: updated);
    }
  }

  Future<void> _handleScanModeChanged(ScanMode mode) async {
    await StorageService.saveScanPreferences(mode);
    _initAndLoad(overrideMode: mode);
  }

  void _openDetails(WatchFace watch) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WatchDetailSheet(
        watch: watch,
        appLocale: widget.appLocale,
        palette: widget.themeController.palette,
        collectionService: widget.collectionService,
        onDelete: _handleDeleteWatch,
      ),
    );
  }

  Future<void> _handleDeleteWatch(WatchFace watch) async {
    final p = widget.themeController.palette;
    final success = await StorageService.deleteWatchFile(watch.filePath);
    if (!mounted) return;

    if (success) {
      await widget.collectionService.removeWatchFromAll(watch.filePath);
      if (!mounted) return;
      setState(() {
        _allWatches.removeWhere((w) => w.filePath == watch.filePath);
        _totalBytes = _allWatches.fold<int>(0, (sum, w) => sum + w.fileSizeBytes);
        _applyFilterAndSort();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: p.card,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: p.accent, width: 0.8),
          ),
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: p.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.appLocale.t('deletedSuccess', {'name': watch.displayName}),
                  style: GoogleFonts.montserrat(color: p.textPrimary, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade900,
          behavior: SnackBarBehavior.floating,
          content: Text(
            widget.appLocale.t('deleteError'),
            style: GoogleFonts.montserrat(color: Colors.white, fontSize: 13),
          ),
        ),
      );
    }
  }

  void _openLanguagePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LanguageSheet(
        appLocale: widget.appLocale,
        palette: widget.themeController.palette,
      ),
    );
  }

  Future<void> _openCreateGroupDialog() async {
    final controller = TextEditingController();
    Color selectedColor = WatchGroup.presetColors.first;
    final p = widget.themeController.palette;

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
                await widget.collectionService.createGroup(name, selectedColor);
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

  Future<void> _confirmDeleteGroup(WatchGroup group) async {
    final p = widget.themeController.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          widget.appLocale.t('deleteGroup'),
          style: GoogleFonts.outfit(
            color: p.isDark ? p.accentLight : p.accentDark,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          widget.appLocale.t('deleteGroupConfirm', {'name': group.name}),
          style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              widget.appLocale.t('cancel'),
              style: GoogleFonts.montserrat(color: p.textSecondary),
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

    if (confirmed == true) {
      if (_selectedGroupId == group.id) {
        setState(() => _selectedGroupId = null);
      }
      await widget.collectionService.deleteGroup(group.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.themeController.palette;
    final appLocale = widget.appLocale;

    return Directionality(
      textDirection: appLocale.textDirection,
      child: AnimatedBuilder(
        animation: widget.collectionService,
        builder: (context, _) {
          return Scaffold(
            extendBody: true,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  if (_currentTabIndex == 0 || _currentTabIndex == 1 || _currentTabIndex == 3)
                    StatsHeader(
                      totalCount: _allWatches.length,
                      totalSize: HwtService.formatBytes(_totalBytes),
                      currentPath: _currentPath,
                      onRefresh: () => _initAndLoad(),
                      onImport: _handleImport,
                      onPickFolder: _handlePickFolder,
                      onOpenLanguage: _openLanguagePicker,
                      appLocale: appLocale,
                      palette: p,
                    ),
                  Expanded(
                    child: _buildActiveTabBody(p, appLocale),
                  ),
                ],
              ),
            ),
            floatingActionButton: _buildFloatingActionButton(p, appLocale),
            bottomNavigationBar: _buildBottomDock(p, appLocale),
          );
        },
      ),
    );
  }

  Widget _buildActiveTabBody(AppThemePalette p, AppLocale appLocale) {
    switch (_currentTabIndex) {
      case 0:
        return _buildWatchFacesTab(p, appLocale);
      case 1:
        return _buildFavoritesTab(p, appLocale);
      case 2:
        return CreatorView(
          appLocale: appLocale,
          palette: p,
          onProjectPublished: () => _initAndLoad(),
        );
      case 3:
        return _buildGroupsTab(p, appLocale);
      case 4:
      default:
        return SettingsView(
          appLocale: appLocale,
          themeController: widget.themeController,
          currentPath: _currentPath,
          scanMode: _scanMode,
          customFolders: _customFolders,
          onScanModeChanged: _handleScanModeChanged,
          onPickFolder: _handlePickFolder,
          onRemoveCustomFolder: _handleRemoveCustomFolder,
          onCheckUpdates: _handleManualUpdateCheck,
        );
    }
  }

  Widget _buildWatchFacesTab(AppThemePalette p, AppLocale appLocale) {
    return Column(
      children: [
        SearchFilterBar(
          searchController: _searchController,
          onSearchChanged: (_) => _applyFilterAndSort(),
          currentSort: _currentSort,
          onSortChanged: (sort) {
            setState(() {
              _currentSort = sort;
              _applyFilterAndSort();
            });
          },
          appLocale: appLocale,
          palette: p,
        ),
        Expanded(
          child: _isLoading
              ? _buildLoadingState(p)
              : (_filteredWatches.isEmpty
                  ? _buildEmptyState(p)
                  : _buildWatchGrid(p, _filteredWatches)),
        ),
      ],
    );
  }

  Widget _buildFavoritesTab(AppThemePalette p, AppLocale appLocale) {
    final favWatches = _allWatches
        .where((w) => widget.collectionService.isFavorite(w.filePath))
        .toList();

    if (_isLoading) return _buildLoadingState(p);

    if (favWatches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                  border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.5), width: 1.5),
                ),
                child: const Icon(Icons.star_outline_rounded, size: 54, color: Color(0xFFFFD700)),
              ),
              const SizedBox(height: 18),
              Text(
                appLocale.t('favoritesEmptyTitle'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: p.isDark ? p.accentLight : p.accentDark,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                appLocale.t('favoritesEmptyDesc'),
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  color: p.textSecondary,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildWatchGrid(p, favWatches);
  }

  Widget _buildGroupsTab(AppThemePalette p, AppLocale appLocale) {
    final groups = widget.collectionService.groups;

    if (_selectedGroupId != null) {
      final groupIndex = groups.indexWhere((g) => g.id == _selectedGroupId);
      if (groupIndex == -1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedGroupId = null);
        });
        return const SizedBox.shrink();
      }
      final group = groups[groupIndex];
      final groupWatches = _allWatches
          .where((w) => group.watchPaths.contains(w.filePath))
          .toList();

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(bottom: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.accent, size: 18),
                  onPressed: () => setState(() => _selectedGroupId = null),
                ),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: group.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    group.name,
                    style: GoogleFonts.outfit(
                      color: p.isDark ? p.accentLight : p.accentDark,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  appLocale.t('watchCountInGroup', {'count': '${groupWatches.length}'}),
                  style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: groupWatches.isEmpty
                ? Center(
                    child: Text(
                      appLocale.t('emptyTitle'),
                      style: GoogleFonts.montserrat(color: p.textSecondary, fontSize: 13),
                    ),
                  )
                : _buildWatchGrid(p, groupWatches),
          ),
        ],
      );
    }

    if (groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.accent.withValues(alpha: 0.1),
                  border: Border.all(color: p.accent.withValues(alpha: 0.4), width: 1.5),
                ),
                child: Icon(Icons.workspaces_outline, size: 54, color: p.accent),
              ),
              const SizedBox(height: 18),
              Text(
                appLocale.t('groupsEmptyTitle'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: p.isDark ? p.accentLight : p.accentDark,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                appLocale.t('groupsEmptyDesc'),
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  color: p.textSecondary,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _openCreateGroupDialog,
                icon: const Icon(Icons.add),
                label: Text(
                  appLocale.t('createGroup'),
                  style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final group = groups[index];
        final validCount = _allWatches.where((w) => group.watchPaths.contains(w.filePath)).length;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _selectedGroupId = group.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: group.color.withValues(alpha: 0.55), width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: group.color.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: group.color, width: 2),
                    ),
                    child: Icon(Icons.folder_special_outlined, color: group.color, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          style: GoogleFonts.montserrat(
                            color: p.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appLocale.t('watchCountInGroup', {'count': '$validCount'}),
                          style: GoogleFonts.montserrat(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: Colors.redAccent.withValues(alpha: 0.8), size: 20),
                    onPressed: () => _confirmDeleteGroup(group),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.accent),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWatchGrid(AppThemePalette p, List<WatchFace> watches) {
    // Klasör adına göre grupla
    final grouped = <String, List<WatchFace>>{};
    for (final w in watches) {
      grouped.putIfAbsent(w.sourceFolderName, () => []).add(w);
    }
    final folderNames = grouped.keys.toList();

    return RefreshIndicator(
      color: p.accent,
      backgroundColor: p.surface,
      onRefresh: () => _initAndLoad(),
      child: CustomScrollView(
        slivers: [
          for (final folder in folderNames) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  children: [
                    Icon(Icons.folder_outlined, color: p.accent, size: 17),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        folder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: p.isDark ? p.accentLight : p.accentDark,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        '${grouped[folder]!.length}',
                        style: GoogleFonts.montserrat(
                          color: p.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final watch = grouped[folder]![index];
                    final isFav = widget.collectionService.isFavorite(watch.filePath);
                    final groupColor = widget.collectionService.getPrimaryGroupColor(watch.filePath);

                    return WatchCard(
                      watch: watch,
                      palette: p,
                      isFavorite: isFav,
                      groupColor: groupColor,
                      onTap: () => _openDetails(watch),
                    );
                  },
                  childCount: grouped[folder]!.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 104)),
        ],
      ),
    );
  }

  Widget? _buildFloatingActionButton(AppThemePalette p, AppLocale appLocale) {
    if (_currentTabIndex == 0) {
      return FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: Colors.black,
        elevation: 6,
        onPressed: _handleImport,
        icon: const Icon(Icons.add, size: 20),
        label: Text(
          appLocale.t('addHwt'),
          style: GoogleFonts.montserrat(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      );
    }
    if (_currentTabIndex == 3 && _selectedGroupId == null) {
      return FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: Colors.black,
        elevation: 6,
        onPressed: _openCreateGroupDialog,
        icon: const Icon(Icons.create_new_folder_outlined, size: 20),
        label: Text(
          appLocale.t('createGroup'),
          style: GoogleFonts.montserrat(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      );
    }
    return null;
  }

  Widget _buildBottomDock(AppThemePalette p, AppLocale appLocale) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: p.accent.withValues(alpha: 0.38),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.55 : 0.14),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildDockItem(
              index: 0,
              icon: Icons.watch_outlined,
              activeIcon: Icons.watch,
              label: appLocale.t('navWatchFaces'),
              p: p,
            ),
            _buildDockItem(
              index: 1,
              icon: Icons.star_outline_rounded,
              activeIcon: Icons.star_rounded,
              label: appLocale.t('navFavorites'),
              p: p,
            ),
            _buildDockItem(
              index: 2,
              icon: Icons.auto_fix_high_outlined,
              activeIcon: Icons.auto_fix_high,
              label: appLocale.t('navCreator'),
              p: p,
            ),
            _buildDockItem(
              index: 3,
              icon: Icons.workspaces_outline,
              activeIcon: Icons.workspaces,
              label: appLocale.t('navGroups'),
              p: p,
            ),
            _buildDockItem(
              index: 4,
              icon: Icons.settings_outlined,
              activeIcon: Icons.settings,
              label: appLocale.t('navSettings'),
              p: p,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required AppThemePalette p,
  }) {
    final isSelected = _currentTabIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _currentTabIndex = index;
            if (index != 3) _selectedGroupId = null;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: isSelected ? p.accent.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? p.accent : p.textSecondary.withValues(alpha: 0.6),
                size: 21,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(
                  color: isSelected ? p.accent : p.textSecondary.withValues(alpha: 0.7),
                  fontSize: 9.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(AppThemePalette p) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(p.accent),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _statusMessage.isNotEmpty ? _statusMessage : widget.appLocale.t('scanSearching'),
            style: GoogleFonts.montserrat(
              color: p.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppThemePalette p) {
    final appLocale = widget.appLocale;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.accent.withValues(alpha: 0.08),
                border: Border.all(color: p.accent.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Icon(
                Icons.watch_outlined,
                size: 56,
                color: p.accent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              appLocale.t('emptyTitle'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: p.isDark ? p.accentLight : p.accentDark,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              appLocale.t('emptyDesc'),
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                color: p.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Text(
                _currentPath,
                style: GoogleFonts.montserrat(
                  color: p.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _handleImport,
                  icon: const Icon(Icons.file_upload_outlined, size: 18),
                  label: Text(
                    appLocale.t('pickAndImport'),
                    style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: p.accent),
                    foregroundColor: p.accent,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _initAndLoad(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                    appLocale.t('rescan'),
                    style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
