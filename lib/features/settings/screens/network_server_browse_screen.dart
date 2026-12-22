import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../models/song.dart';
import '../../../providers/providers.dart';
import '../../../features/library/widgets/flick_song_browser.dart';
import '../../../widgets/common/glass_bottom_sheet.dart';
import '../../../services/sources/network_browse.dart';
import '../../../services/sources/network_source_service.dart';

/// Browse one network server. The Synced library tab is local-only; the On
/// server tab queries the protocol adapter on demand and lets the user choose
/// sync roots. Nothing here plays unsynced remote tracks.
class NetworkServerBrowseScreen extends ConsumerStatefulWidget {
  const NetworkServerBrowseScreen({
    super.key,
    required this.server,
    this.initialTabOnServer = false,
    this.browseServiceOverride,
  });

  final NetworkServerEntity server;
  final bool initialTabOnServer;

  /// Test seam for exercising the remote browser without a live protocol
  /// service.
  final NetworkBrowseService? browseServiceOverride;

  @override
  ConsumerState<NetworkServerBrowseScreen> createState() =>
      _NetworkServerBrowseScreenState();
}

class _BrowseCrumb {
  const _BrowseCrumb(this.id, this.name);
  final String? id;
  final String name;
}

class _NetworkServerBrowseScreenState
    extends ConsumerState<NetworkServerBrowseScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<Song>? _songs;
  bool _failed = false;

  NetworkBrowseService? _browseService;
  NetworkBrowseCapabilities? _caps;
  final List<_BrowseCrumb> _crumbs = [const _BrowseCrumb(null, '')];
  List<NetworkBrowseItem> _items = const [];
  String? _nextCursor;
  bool _loadingRemote = false;
  bool _remoteError = false;
  bool _remoteStarted = false;
  int _requestGeneration = 0;

  bool _scopeIsEntire = true;
  final Set<String> _selectedRootIds = {};
  final Map<String, String> _rootLabels = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadSynced();
    _loadScope();
    if (widget.initialTabOnServer) {
      _tabController.index = 1;
      _remoteStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initRemote();
      });
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.index == 1 && !_remoteStarted) {
      _remoteStarted = true;
      _initRemote();
    }
  }

  Future<void> _loadSynced() async {
    try {
      final songs = await ref
          .read(songRepositoryProvider)
          .getSongsForRemoteServer(widget.server.id);
      if (!mounted) return;
      setState(() {
        _songs = songs;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  Future<void> _loadScope() async {
    final scope = await ref
        .read(networkSyncProvider.notifier)
        .getScope(widget.server.id);
    if (!mounted) return;
    setState(() {
      _scopeIsEntire = scope?.activeIsEntire ?? true;
      _selectedRootIds
        ..clear()
        ..addAll(scope?.activeRootIds ?? const []);
      if (scope?.hasPendingScope == true) {
        _scopeIsEntire = scope!.pendingIsEntire;
        _selectedRootIds
          ..clear()
          ..addAll(scope.pendingRootIds);
      }
    });
  }

  Future<void> _initRemote() async {
    final override = widget.browseServiceOverride;
    final NetworkBrowseService service;
    if (override != null) {
      service = override;
    } else {
      final rawService = networkSourceServiceFor(widget.server.protocol);
      if (rawService is! NetworkBrowseService) {
        if (mounted) setState(() => _remoteError = true);
        return;
      }
      service = rawService as NetworkBrowseService;
    }
    setState(() {
      _browseService = service;
      _loadingRemote = true;
      _remoteError = false;
    });
    try {
      final caps = await service.browseCapabilities(widget.server);
      if (!mounted) return;
      setState(() => _caps = caps);
      if (!caps.supportsRemoteBrowsing) {
        setState(() => _loadingRemote = false);
        return;
      }
      await _loadPage();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingRemote = false;
        _remoteError = true;
      });
    }
  }

  Future<void> _loadPage({bool append = false}) async {
    final service = _browseService;
    if (service == null) return;
    final generation = ++_requestGeneration;
    setState(() {
      _loadingRemote = true;
      _remoteError = false;
    });
    try {
      final page = await service.browse(
        widget.server,
        parentId: _crumbs.last.id,
        cursor: append ? _nextCursor : null,
      );
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _items = append ? [..._items, ...page.items] : page.items;
        _nextCursor = page.nextCursor;
        _loadingRemote = false;
        for (final item in page.items) {
          if (item.selectableRootId != null) {
            _rootLabels[item.selectableRootId!] = item.name;
          }
        }
      });
    } catch (_) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loadingRemote = false;
        _remoteError = !append;
      });
    }
  }

  Future<void> _openItem(NetworkBrowseItem item) async {
    if (!item.canBrowse) return;
    AppHaptics.tap();
    _crumbs.add(_BrowseCrumb(item.id, item.name));
    _items = const [];
    _nextCursor = null;
    await _loadPage();
  }

  Future<void> _popCrumb() async {
    if (_crumbs.length <= 1) return;
    _crumbs.removeLast();
    _items = const [];
    _nextCursor = null;
    await _loadPage();
  }

  void _toggleRoot(NetworkBrowseItem item) {
    final rootId = item.selectableRootId;
    if (rootId == null) return;
    AppHaptics.tap();
    setState(() {
      if (_selectedRootIds.contains(rootId)) {
        _selectedRootIds.remove(rootId);
      } else {
        _selectedRootIds.add(rootId);
        _rootLabels[rootId] = item.name;
      }
      _scopeIsEntire = false;
    });
  }

  Future<void> _openScopeSheet() async {
    if (widget.server.id <= 0) return;
    final selection = await showModalBottomSheet<_ScopeSelection>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _ScopeSheet(
          title: l10n.networkBrowseScopeTitle,
          entireLabel: l10n.networkBrowseScopeEntire,
          selectedLabel: l10n.networkBrowseScopeSelected,
          emptyHint: l10n.networkBrowseOnServer,
          scopeHint: l10n.networkBrowseScopeHint,
          saveLabel: l10n.networkBrowseSaveScope,
          initialIsEntire: _scopeIsEntire,
          initialRootIds: _selectedRootIds,
          rootLabels: _rootLabels,
        ),
      ),
    );
    if (selection == null || !mounted) return;
    await ref
        .read(networkSyncProvider.notifier)
        .setSyncScope(
          widget.server.id,
          isEntire: selection.isEntire,
          rootIds: selection.rootIds,
        );
    if (!mounted) return;
    await _loadScope();
    if (!mounted) return;
    await _loadSynced();
  }

  Future<void> _play(List<Song> songs, int index) async {
    AppHaptics.tap();
    await ref.read(playerProvider.notifier).play(songs[index], playlist: songs);
  }

  String _remoteTypeLabel(NetworkBrowseItem item) {
    return switch (item.type) {
      NetworkBrowseItemType.track => l10n.track,
      NetworkBrowseItemType.album => l10n.album,
      NetworkBrowseItemType.library => l10n.networkBrowseSyncedLibrary,
      NetworkBrowseItemType.container => l10n.networkBrowseOnServer,
      NetworkBrowseItemType.folder => l10n.folders,
    };
  }

  String _remoteSubtitle(NetworkBrowseItem item) {
    final parts = <String>[
      if (item.artist != null && item.artist!.trim().isNotEmpty)
        item.artist!.trim(),
      if (item.album != null && item.album!.trim().isNotEmpty)
        item.album!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(' · ');
    if (item.trackCount != null) return l10n.songs2(item.trackCount!);
    return _remoteTypeLabel(item);
  }

  /// Display-only projection of a remote browse item. It is never persisted or
  /// passed to playback; unsynced remote tracks remain browse/select only.
  Song _remoteDisplaySong(NetworkBrowseItem item) {
    final duration = Duration(milliseconds: item.durationMs ?? 0);
    final extensionIndex = item.name.lastIndexOf('.');
    final extension =
        extensionIndex >= 0 && extensionIndex < item.name.length - 1
        ? item.name.substring(extensionIndex + 1)
        : item.type.name;
    return Song(
      id: 'remote:${widget.server.id}:${item.id}',
      title: item.name,
      artist: _remoteSubtitle(item),
      album: item.album,
      duration: duration,
      fileType: item.isTrack ? extension : item.type.name,
      sourceType: widget.server.protocol,
      remoteId: item.id,
      remoteServerId: widget.server.id,
    );
  }

  List<FlickSongBrowserEntry> _buildRemoteEntries() {
    return [
      for (final item in _items)
        _buildRemoteEntry(item, _remoteDisplaySong(item)),
    ];
  }

  FlickSongBrowserEntry _buildRemoteEntry(
    NetworkBrowseItem item,
    Song displaySong,
  ) {
    final selected =
        item.selectableRootId != null &&
        _selectedRootIds.contains(item.selectableRootId);
    final IconData icon = switch (item.type) {
      NetworkBrowseItemType.track => LucideIcons.music2,
      NetworkBrowseItemType.album => LucideIcons.disc3,
      NetworkBrowseItemType.library => LucideIcons.library,
      NetworkBrowseItemType.container => LucideIcons.box,
      NetworkBrowseItemType.folder => LucideIcons.folder,
    };
    final canSelect = item.selectableRootId != null;
    final trailing = canSelect || item.canBrowse
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canSelect)
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Checkbox(
                    value: selected,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (_) => _toggleRoot(item),
                  ),
                ),
              if (item.canBrowse)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: context.adaptiveTextTertiary,
                  ),
                ),
            ],
          )
        : null;
    return FlickSongBrowserEntry(
      song: displaySong,
      subtitle: _remoteSubtitle(item),
      trailingText: item.durationMs != null
          ? displaySong.formattedDuration
          : '',
      leadingIcon: icon,
      selectable: canSelect,
      selected: selected,
      allowSwipe: false,
      trailing: trailing,
      onTap: () {
        if (item.canBrowse) {
          unawaited(_openItem(item));
        } else if (canSelect) {
          _toggleRoot(item);
        }
      },
      onLongPress: canSelect ? () => _toggleRoot(item) : null,
      onToggleSelection: canSelect ? () => _toggleRoot(item) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<int>>(libraryChangeRevisionProvider, (
      previous,
      next,
    ) {
      if (next.hasValue) _loadSynced();
    });
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingXs,
                vertical: AppConstants.spacingSm,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      AppHaptics.tap();
                      if (_tabController.index == 1 && _crumbs.length > 1) {
                        unawaited(_popCrumb());
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: Icon(
                      LucideIcons.chevronLeft,
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingXs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.server.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        Text(
                          '${widget.server.protocol} · ${l10n.networkBrowseLibrary}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.adaptiveTextTertiary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.networkBrowseChooseSync,
                    onPressed: _openScopeSheet,
                    icon: Icon(
                      LucideIcons.slidersHorizontal,
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: l10n.networkBrowseSyncedLibrary),
                Tab(text: l10n.networkBrowseOnServer),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                // Landscape orbital browsing uses horizontal drags.
                physics: const NeverScrollableScrollPhysics(),
                children: [_buildSyncedTab(), _buildRemoteTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncedTab() {
    final songs = _songs;
    if (_failed) {
      return Center(
        child: Text(
          l10n.networkSyncFailureUnknown,
          style: TextStyle(color: context.adaptiveTextTertiary),
        ),
      );
    }
    if (songs == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.music2,
                size: 32,
                color: context.adaptiveTextTertiary,
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                l10n.networkBrowseEmpty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.adaptiveTextSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return FlickSongBrowser(
      key: ValueKey('synced-${widget.server.id}'),
      entries: [for (final song in songs) FlickSongBrowserEntry(song: song)],
      sortOption: SongSortOption.title,
      onPlay: (_, syncedSongs, index) => _play(syncedSongs, index),
      listTopPadding: 8,
      listBottomPadding: AppConstants.spacingLg + bottomInset,
      pathOverflowBottom: bottomInset,
    );
  }

  Widget _buildRemoteTab() {
    final caps = _caps;
    if (!_remoteStarted) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_remoteError && _items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _browseService == null
                    ? l10n.networkBrowseUnsupported
                    : l10n.networkBrowseOpenFailed,
                style: TextStyle(color: context.adaptiveTextTertiary),
              ),
            ),
            TextButton(
              onPressed: () => _initRemote(),
              child: Text(l10n.networkBrowseSyncNow),
            ),
          ],
        ),
      );
    }
    if (caps != null && !caps.supportsRemoteBrowsing) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingXl),
          child: Text(
            caps.note ?? l10n.networkBrowseUnsupported,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.adaptiveTextTertiary),
          ),
        ),
      );
    }
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Column(
      children: [
        if (!_scopeIsEntire)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  l10n.networkBrowseSelectedRoots(_selectedRootIds.length),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                TextButton(
                  onPressed: _openScopeSheet,
                  child: Text(l10n.networkBrowseSaveScope),
                ),
              ],
            ),
          ),
        Expanded(
          child: _items.isEmpty && _loadingRemote
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? Center(
                  child: Text(
                    l10n.networkBrowseEmpty,
                    style: TextStyle(color: context.adaptiveTextTertiary),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: FlickSongBrowser(
                        key: ValueKey(
                          'remote-${widget.server.id}-${_crumbs.last.id}',
                        ),
                        entries: _buildRemoteEntries(),
                        sortOption: SongSortOption.title,
                        swipeActionsEnabled: false,
                        enableSongActions: false,
                        listTopPadding: 4,
                        listBottomPadding: 8 + bottomInset,
                        pathOverflowBottom: bottomInset,
                      ),
                    ),
                    if (_nextCursor != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: TextButton(
                          onPressed: _loadingRemote
                              ? null
                              : () => _loadPage(append: true),
                          child: Text(l10n.networkBrowseLoadMore),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ScopeSelection {
  const _ScopeSelection({required this.isEntire, required this.rootIds});

  final bool isEntire;
  final List<String> rootIds;
}

class _ScopeSheet extends StatefulWidget {
  const _ScopeSheet({
    required this.title,
    required this.entireLabel,
    required this.selectedLabel,
    required this.emptyHint,
    required this.scopeHint,
    required this.saveLabel,
    required this.initialIsEntire,
    required this.initialRootIds,
    required this.rootLabels,
  });

  final String title;
  final String entireLabel;
  final String selectedLabel;
  final String emptyHint;
  final String scopeHint;
  final String saveLabel;
  final bool initialIsEntire;
  final Set<String> initialRootIds;
  final Map<String, String> rootLabels;

  @override
  State<_ScopeSheet> createState() => _ScopeSheetState();
}

class _ScopeSheetState extends State<_ScopeSheet> {
  late bool _isEntire;
  late final Set<String> _selectedRootIds;

  @override
  void initState() {
    super.initState();
    _isEntire = widget.initialIsEntire;
    _selectedRootIds = {...widget.initialRootIds};
  }

  @override
  Widget build(BuildContext context) {
    return GlassBottomSheet(
      title: widget.title,
      maxHeightRatio: 0.8,
      content: RadioGroup<bool>(
        groupValue: _isEntire,
        onChanged: (v) {
          if (v == null) return;
          setState(() => _isEntire = v);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RadioListTile<bool>(
              contentPadding: EdgeInsets.zero,
              value: true,
              title: Text(widget.entireLabel),
            ),
            RadioListTile<bool>(
              contentPadding: EdgeInsets.zero,
              value: false,
              title: Text(widget.selectedLabel),
            ),
            if (!_isEntire) ...[
              if (_selectedRootIds.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    widget.emptyHint,
                    style: TextStyle(color: context.adaptiveTextTertiary),
                  ),
                ),
              for (final id in _selectedRootIds)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text(widget.rootLabels[id] ?? id),
                  onChanged: (_) => setState(() {
                    _selectedRootIds.remove(id);
                  }),
                ),
            ],
            const SizedBox(height: 8),
            Text(
              widget.scopeHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop(
              _ScopeSelection(
                isEntire: _isEntire,
                rootIds: _isEntire ? const [] : _selectedRootIds.toList(),
              ),
            );
          },
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}
