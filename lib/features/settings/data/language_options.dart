import 'package:flutter/widgets.dart';

import 'package:flick/l10n/generated/app_localizations.dart';
import 'package:flick/l10n/l10n.dart' show kFilipinoLocale;

/// Display and search metadata for one app language.
///
/// The autonym stays in its own language so the choice is recognizable even
/// when the rest of the interface is translated. [aliases] carries the common
/// English, anglicized and native spellings used by the picker search.
class LanguageOption {
  const LanguageOption({
    required this.locale,
    required this.autonym,
    required this.aliases,
  });

  final Locale locale;
  final String autonym;
  final List<String> aliases;
}

const List<LanguageOption> kLanguageOptions = <LanguageOption>[
  LanguageOption(
    locale: Locale('en'),
    autonym: 'English',
    aliases: <String>[
      'english',
      'anglais',
      'inglés',
      'ingles',
      '英语',
      '英文',
      'en',
    ],
  ),
  LanguageOption(
    locale: Locale('zh', 'CN'),
    autonym: '简体中文',
    aliases: <String>[
      'chinese',
      'simplified chinese',
      'mandarin',
      'chino',
      'chinois',
      '中文',
      '简体中文',
      '汉语',
      '普通话',
      'zh',
    ],
  ),
  LanguageOption(
    locale: Locale('es'),
    autonym: 'Español (Latinoamérica)',
    aliases: <String>[
      'spanish',
      'español',
      'espanol',
      'castellano',
      'latinoamérica',
      'latinoamerica',
      'latin america',
      'espagnol',
      '西班牙语',
      'es',
    ],
  ),
  LanguageOption(
    locale: Locale('fr'),
    autonym: 'Français',
    aliases: <String>[
      'french',
      'français',
      'francais',
      'francophone',
      'francés',
      'frances',
      '法语',
      'fr',
    ],
  ),
  LanguageOption(
    locale: Locale('ja'),
    autonym: '日本語',
    aliases: <String>[
      'japanese',
      'japonais',
      'japonés',
      'japones',
      '日语',
      '日本語',
      'ja',
      'jpn',
    ],
  ),
  LanguageOption(
    locale: kFilipinoLocale,
    autonym: 'Taglish',
    aliases: <String>[
      'taglish',
      'tagalog',
      'filipino',
      'pilipino',
      'baybayin',
      '菲律宾语',
      'tl',
      'fil',
    ],
  ),
];

/// The native name for [locale], falling back to its language code.
String languageAutonym(Locale locale) {
  for (final option in kLanguageOptions) {
    if (option.locale.languageCode == locale.languageCode) {
      return option.autonym;
    }
  }
  return locale.languageCode.toUpperCase();
}

/// The localized description shown beneath a language's autonym.
String languageSubtitle(AppLocalizations l10n, LanguageOption option) {
  return switch (option.locale.languageCode) {
    'en' => l10n.english,
    'zh' => l10n.simplifiedChinese,
    'es' => l10n.spanishDraftDescription,
    'fr' => l10n.french,
    'ja' => l10n.japaneseDraftDescription,
    'tl' => l10n.baybayinPilotDescription,
    _ => option.autonym,
  };
}

// Fold the diacritics that show up in the language names we ship. Combined
// with case-folding and punctuation stripping, "francais" finds "Français"
// and "espanol" finds "Español".
const Map<String, String> _diacriticFolds = <String, String>{
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'œ': 'oe',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};

final RegExp _nonSearchCharacters = RegExp(r'[^\p{L}\p{N}]', unicode: true);

String _fold(String value) {
  final buffer = StringBuffer();
  for (final codePoint in value.toLowerCase().runes) {
    final character = String.fromCharCode(codePoint);
    buffer.write(_diacriticFolds[character] ?? character);
  }
  return buffer.toString().replaceAll(_nonSearchCharacters, '');
}

/// Whether [option] matches [query] by autonym, localized description or one
/// of its aliases.
bool languageOptionMatches(
  LanguageOption option,
  String query,
  AppLocalizations l10n,
) {
  final needle = _fold(query);
  if (needle.isEmpty) return true;
  final haystack = _fold(
    '${option.autonym} ${languageSubtitle(l10n, option)} '
    '${option.aliases.join(' ')}',
  );
  return haystack.contains(needle);
}

/// Whether the system-default row matches [query].
bool languageSystemMatches(String query, AppLocalizations l10n) {
  final needle = _fold(query);
  if (needle.isEmpty) return true;
  final haystack = _fold(
    '${l10n.languageSystemDefault} '
    '${l10n.languageSystemDefaultDescription('')} '
    'system default device automatic auto language '
    'sistema predeterminado appareil système 系统 默认 自动 '
    'システム デフォルト 自動 言語',
  );
  return haystack.contains(needle);
}
