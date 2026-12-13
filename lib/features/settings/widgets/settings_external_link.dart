import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';

const flickGitHubUrl = 'https://github.com/moss-apps/Flick';
const flickDiscordUrl = 'https://discord.gg/5hgcrdnKY6';

Future<void> openSettingsExternalLink(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  String message;
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication) ||
        await launchUrl(uri, mode: LaunchMode.platformDefault)) {
      return;
    }
    message = l10n.couldNotOpenTheLink;
  } catch (error) {
    message = l10n.couldNotOpenTheLink2(error);
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
