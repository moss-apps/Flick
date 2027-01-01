import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/database.dart';
import '../../../l10n/l10n.dart';
import '../../../models/library_source.dart';
import '../../../providers/library_source_provider.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../providers/playlist_provider.dart';
import '../../../providers/songs_provider.dart';
import '../../../widgets/common/glass_bottom_sheet.dart';
import '../../settings/screens/network_server_browse_screen.dart';
import '../../settings/screens/network_sources_screen.dart';

String librarySourceLabel(
  BuildContext context,
  WidgetRef ref,
  LibrarySource source,
) {
  final l10n = context.l10n.englishForFilipino;
  return switch (source) {
    AllMusic() => l10n.librarySourceAllMusic,
    OnDevice() => l10n.librarySourceOnDevice,
    Downloaded() => l10n.librarySourceDownloaded,
    ServerSource(:final serverId) => _serverLabel(ref, serverId),
  };
}

String _serverLabel(WidgetRef ref, int serverId) {
  final servers = ref.watch(networkServersProvider).value;
  if (servers == null) return 'Server $serverId';
  for (final server in servers) {
    if (server.id == serverId) return server.label;
  }
  return 'Server $serverId';
}

/// Compact selector shown in library headers. Tapping opens the shared source
/// sheet with counts, server browsing, and management shortcuts.
class LibrarySourceSelector extends ConsumerWidget {
  const LibrarySourceSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLg,
        vertical: 4,
      ),
      child: Align(alignment: Alignment.centerLeft, child: LibrarySourceChip()),
    );
  }
}

/// Self-sizing source selector for use inside a custom header row.
class LibrarySourceChip extends ConsumerWidget {
  const LibrarySourceChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(librarySourceProvider);
    final label = librarySourceLabel(context, ref, selected);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showLibrarySourceSheet(context, ref),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.database,
                size: 15,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: context.adaptiveTextPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronDown,
                size: 14,
                color: context.adaptiveTextTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showLibrarySourceSheet(BuildContext context, WidgetRef ref) async {
  final servers = await ref.read(networkServersProvider.future);
  final selected = ref.read(librarySourceProvider);
  if (!context.mounted) return;
  await GlassBottomSheet.show<void>(
    context: context,
    title: context.l10n.englishForFilipino.librarySource,
    maxHeightRatio: 0.78,
    content: Builder(
      builder: (sheetContext) => _LibrarySourceSheet(
        servers: servers,
        selected: selected,
        onSelect: (source) {
          Navigator.of(sheetContext).pop();
          ref.read(librarySourceProvider.notifier).select(source);
        },
        onBrowse: (server) {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => NetworkServerBrowseScreen(server: server),
            ),
          );
        },
        onManage: () {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NetworkSourcesScreen()),
          );
        },
        onSync: () {
          Navigator.of(sheetContext).pop();
          ref.read(networkSyncProvider.notifier).syncAll();
        },
      ),
    ),
  );
}

class _LibrarySourceSheet extends ConsumerWidget {
  const _LibrarySourceSheet({
    required this.servers,
    required this.selected,
    required this.onSelect,
    required this.onBrowse,
    required this.onManage,
    required this.onSync,
  });

  final List<NetworkServerEntity> servers;
  final LibrarySource selected;
  final ValueChanged<LibrarySource> onSelect;
  final ValueChanged<NetworkServerEntity> onBrowse;
  final VoidCallback onManage;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n.englishForFilipino;
    final allCount = ref.watch(librarySongCountProvider).value ?? 0;
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SourceTile(
            icon: LucideIcons.library,
            label: l10n.librarySourceAllMusic,
            selected: selected is AllMusic,
            onTap: () => onSelect(const AllMusic()),
            count: allCount,
          ),
          _SourceTile(
            icon: LucideIcons.smartphone,
            label: l10n.librarySourceOnDevice,
            selected: selected is OnDevice,
            onTap: () => onSelect(const OnDevice()),
            count: ref
                .watch(librarySourceCountProvider(const OnDevice()))
                .value,
          ),
          _SourceTile(
            icon: LucideIcons.download,
            label: l10n.librarySourceDownloaded,
            selected: selected is Downloaded,
            onTap: () => onSelect(const Downloaded()),
            count: ref.watch(librarySourceCountProvider(const Downloaded())).value,
          ),
          if (servers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.librarySourceServers.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                letterSpacing: 1.1,
                color: context.adaptiveTextTertiary,
              ),
            ),
            const SizedBox(height: 4),
          ],
          for (final server in servers)
            _SourceTile(
              icon: LucideIcons.server,
              label: server.label,
              subtitle: server.protocol,
              selected: selected is ServerSource
                  ? (selected as ServerSource).serverId == server.id
                  : false,
              count: ref
                  .watch(librarySourceCountProvider(ServerSource(server.id)))
                  .value,
              onTap: () => onSelect(ServerSource(server.id)),
              action: TextButton(
                onPressed: () => onBrowse(server),
                child: Text(l10n.librarySourceBrowseServer),
              ),
            ),
          const Divider(height: 24),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            dense: true,
            leading: const Icon(LucideIcons.globe, size: 18),
            title: Text(l10n.librarySourceManageSources),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: onManage,
          ),
          if (servers.any(
            (server) =>
                (ref
                        .watch(
                          librarySourceCountProvider(ServerSource(server.id)),
                        )
                        .value ??
                    0) ==
                0,
          ))
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              dense: true,
              leading: const Icon(LucideIcons.refreshCw, size: 18),
              title: Text(l10n.networkBrowseSyncNow),
              onTap: onSync,
            ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.count,
    this.action,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      dense: true,
      leading: Icon(
        selected ? LucideIcons.check : icon,
        size: 18,
        color: selected ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
      trailing:
          action ??
          (count == null
              ? null
              : Text(
                  '$count',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                )),
      onTap: onTap,
    );
  }
}
