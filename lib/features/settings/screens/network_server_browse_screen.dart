import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../models/song.dart';
import '../../../providers/providers.dart';
import '../../../data/repositories/song_repository.dart';

/// Synced tracks for one network server. Browsing is local-only; nothing here
/// contacts the server or triggers a sync.
class NetworkServerBrowseScreen extends ConsumerStatefulWidget {
  const NetworkServerBrowseScreen({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  ConsumerState<NetworkServerBrowseScreen> createState() =>
      _NetworkServerBrowseScreenState();
}

class _NetworkServerBrowseScreenState
    extends ConsumerState<NetworkServerBrowseScreen> {
  List<Song>? _songs;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final songs = await SongRepository()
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

  Future<void> _play(List<Song> songs, int index) async {
    AppHaptics.tap();
    await ref
        .read(playerProvider.notifier)
        .play(songs[index], playlist: songs);
  }

  @override
  Widget build(BuildContext context) {
    final songs = _songs;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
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
                        Navigator.of(context).pop();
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
                            l10n.networkBrowseLibrary,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: context.adaptiveTextPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          Text(
                            widget.server.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.adaptiveTextTertiary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _failed
                    ? Center(
                        child: Text(
                          l10n.networkSyncFailureUnknown,
                          style: TextStyle(color: context.adaptiveTextTertiary),
                        ),
                      )
                    : songs == null
                    ? const Center(child: CircularProgressIndicator())
                    : songs.isEmpty
                    ? Center(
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
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: context.adaptiveTextSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingMd,
                          0,
                          AppConstants.spacingMd,
                          AppConstants.spacingLg,
                        ),
                        itemCount: songs.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: context.flickOutlineColor(
                            AppColors.glassBorder,
                          ),
                        ),
                        itemBuilder: (context, index) {
                          final song = songs[index];
                          final subtitle = [
                            if (song.artist.trim().isNotEmpty) song.artist,
                            if (song.album?.trim().isNotEmpty == true) song.album!,
                          ].join('  ·  ');
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spacingXs,
                              vertical: 2,
                            ),
                            title: Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.adaptiveTextPrimary,
                              ),
                            ),
                            subtitle: subtitle.isEmpty
                                ? null
                                : Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: context.adaptiveTextTertiary,
                                    ),
                                  ),
                            trailing: Text(
                              song.formattedDuration,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: context.adaptiveTextTertiary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            onTap: () => _play(songs, index),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
