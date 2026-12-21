import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/settings_l10n.dart';
import '../../../services/sources/network_source_service.dart';
import '../../../widgets/common/brand_icon.dart';

/// Presentation metadata for one registered network protocol.
class NetworkProtocolMeta {
  const NetworkProtocolMeta({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.urlHint,
    required this.passwordHelper,
    this.logoAsset,
  });

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final String urlHint;
  final String passwordHelper;

  /// Official service mark, when the protocol has one. Protocols without a
  /// brand (WebDAV, SMB) fall back to [icon].
  final String? logoAsset;
}

List<NetworkProtocolMeta> networkProtocolsFor(AppLocalizations l10n) => [
  NetworkProtocolMeta(
    id: NetworkProtocol.subsonic,
    label: l10n.englishForFilipino.subsonic,
    subtitle: l10n.navidromeAirsonicGonic,
    icon: LucideIcons.radio,
    logoAsset: BrandAssets.subsonic,
    urlHint: 'https://music.example.com/subsonic',
    passwordHelper: l10n.storedAsASaltedHashNever,
  ),
  NetworkProtocolMeta(
    id: NetworkProtocol.jellyfin,
    label: l10n.englishForFilipino.jellyfin,
    subtitle: l10n.jellyfinEmby,
    icon: LucideIcons.clapperboard,
    logoAsset: BrandAssets.jellyfin,
    urlHint: 'https://jf.example.com',
    passwordHelper: l10n.keptInSecureStorageToRe,
  ),
  NetworkProtocolMeta(
    id: NetworkProtocol.webdav,
    label: l10n.englishForFilipino.webdav,
    subtitle: l10n.nextcloudOwncloudSabredav,
    icon: LucideIcons.cloud,
    urlHint: 'https://cloud.example.com/remote.php/dav/files/user',
    passwordHelper: l10n.httpBasicNeedsItRecoverableStored,
  ),
  NetworkProtocolMeta(
    id: NetworkProtocol.upnp,
    label: l10n.englishForFilipino.upnpDlna,
    subtitle: l10n.minimserverServiioKodi,
    icon: LucideIcons.cast,
    logoAsset: BrandAssets.dlna,
    urlHint: 'http://192.168.1.10:8200/rootDesc.xml',
    passwordHelper: l10n.mostDlnaServersNeedNoPassword,
  ),
  NetworkProtocolMeta(
    id: NetworkProtocol.smb,
    label: 'SMB',
    subtitle: l10n.sambaWindowsShareTransportPending,
    icon: LucideIcons.hardDrive,
    urlHint: 'smb://nas/music',
    passwordHelper: l10n.storedEncodedPlaybackUnavailableInThis,
  ),
];

NetworkProtocolMeta networkProtocolMetaFor(
  AppLocalizations l10n,
  String protocol,
) {
  final protocols = networkProtocolsFor(l10n);
  return protocols.firstWhere(
    (meta) => meta.id == protocol,
    orElse: () => protocols.first,
  );
}
