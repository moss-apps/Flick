import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/diffuse_install_service.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

/// Returns true when Diffuse can render fluid backgrounds.
///
/// When Diffuse is missing, shows the install prompt and returns false so the
/// caller leaves the current background selection untouched. The prompt is not
/// limited to once per session: choosing Fluid again should surface the same
/// install path until Diffuse is available.
Future<bool> ensureDiffuseForFluidBackground(BuildContext context) async {
  if (await DiffuseWallpaperService.isAvailable()) return true;
  if (!context.mounted) return false;
  await showDiffuseInstallSheet(context);
  return false;
}

/// Opens the Diffuse install prompt, with the poster from its README.
Future<void> showDiffuseInstallSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _DiffuseInstallSheet(),
  );
}

class _DiffuseInstallSheet extends ConsumerWidget {
  const _DiffuseInstallSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final poster = ref.watch(diffusePosterUrlProvider);
    final posterUrl = poster.value;

    return AppBottomSheetSurface(
      scrollable: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textTertiary,
                borderRadius: BorderRadius.circular(AppConstants.radiusRound),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: posterUrl == null
                  ? _DiffusePosterPlaceholder(isLoading: poster.isLoading)
                  : CachedImageWidget(
                      imagePath: posterUrl,
                      fit: BoxFit.cover,
                      placeholder: const _DiffusePosterPlaceholder(
                        isLoading: true,
                      ),
                      errorWidget: const _DiffusePosterPlaceholder(),
                    ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            l10n.getDiffuseForFluidBackgrounds,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.adaptiveTextPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            l10n.diffuseInstallBody,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 14,
              height: 1.4,
              color: context.adaptiveTextSecondary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.notNow),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(_openDiffuseReleases());
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l10n.getDiffuse),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _openDiffuseReleases() async {
  final uri = DiffuseInstallService.releasesUri;
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  } catch (_) {
    // Nothing to do if no browser or store can handle the link.
  }
}

class _DiffusePosterPlaceholder extends StatelessWidget {
  const _DiffusePosterPlaceholder({this.isLoading = false});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2333), Color(0xFF0B0D12)],
        ),
      ),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.waves_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Diffuse',
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
