// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appRouterTitle => 'Routeur d’applications';

  @override
  String get appRouterSubtitle =>
      'Expérimental · Lisez une autre application via la sortie USB de Flick.';

  @override
  String get appRouterRoutingSection => 'Routage';

  @override
  String get appRouterOptionsSection => 'Options';

  @override
  String get appRouterEnable => 'Activer le routeur d’applications';

  @override
  String get appRouterEnableHint =>
      'Affiche les commandes. Vous démarrez toujours chaque session manuellement.';

  @override
  String get appRouterSilencePhoneOutput =>
      'Couper la sortie du téléphone pendant le routage';

  @override
  String get appRouterPhoneOutputSummary =>
      'Met le volume multimédia Android à zéro, ce qui affecte aussi les autres applications. Le volume du DAC reste inchangé.';

  @override
  String get appRouterSilencePhoneOutputHint =>
      'Met à zéro le volume multimédia Android, pas celui du DAC. Les autres applications multimédias sont aussi coupées. Rétablit le niveau précédent à l’arrêt, sauf si vous modifiez le volume ou les sorties audio. Modifiez ce réglage avant de démarrer.';

  @override
  String get appRouterPhoneOutputSilenced =>
      'Sortie multimédia Android coupée · volume du DAC inchangé';

  @override
  String get appRouterUnavailable =>
      'Nécessite Android 10 ou une version ultérieure et un DAC USB compatible.';

  @override
  String get appRouterEchoTitle => 'Vérifiez si le téléphone émet du son';

  @override
  String get appRouterEchoWarning =>
      'Android duplique l’audio au lieu de remplacer la sortie normale. Si le téléphone et le DAC émettent du son, utilisez la coupure facultative de la sortie du téléphone ou baissez le volume multimédia Android à zéro. L’application source continue de lire après l’arrêt ou la déconnexion du DAC.';

  @override
  String get appRouterCaptureExplanation =>
      'Seul l’audio que l’application sélectionnée autorise Android à capturer peut être routé. Android peut le mixer ou le rééchantillonner avant que Flick ne le reçoive. Il ne s’agit pas d’une lecture bit-perfect vérifiée de la source au DAC, et la latence la rend inadaptée à la vidéo.';

  @override
  String get appRouterSource => 'Application musicale';

  @override
  String get appRouterChooseSource => 'Choisir une application';

  @override
  String get appRouterDac => 'DAC USB';

  @override
  String get appRouterChooseDac => 'Choisir un DAC connecté';

  @override
  String get appRouterNoDacs =>
      'Aucun DAC USB détecté. Connectez-en un, puis actualisez.';

  @override
  String get appRouterRefresh => 'Actualiser les DAC';

  @override
  String get appRouterFormat => 'Capture : 48 kHz · 16 bits · PCM stéréo';

  @override
  String get appRouterSourceUnverified => 'Fidélité de la source non vérifiée';

  @override
  String appRouterDacRate(int rate) {
    return 'DAC : $rate Hz';
  }

  @override
  String appRouterBufferFill(int buffer) {
    return 'Tampon : $buffer ms';
  }

  @override
  String get appRouterNoAudio =>
      'Seul du silence est arrivé jusqu’ici. Lancez la musique dans l’application sélectionnée. Si la coupure de la sortie du téléphone est activée, arrêtez le routage, désactivez-la et réessayez ; certains appareils coupent aussi la capture. Sinon, l’application ou l’appareil bloque peut-être la capture.';

  @override
  String get appRouterStop => 'Arrêter le routage';

  @override
  String get appRouterStart => 'Démarrer le routage';

  @override
  String get appRouterStartHint =>
      'Accordez l’accès audio Android et l’autorisation de capture, puis lancez la lecture dans l’application sélectionnée.';

  @override
  String get appRouterAfterStart =>
      'Ouvrez ensuite votre application musicale et lancez-y la lecture. La lecture dans Flick reste arrêtée jusqu’à ce que vous arrêtiez le routage et relanciez explicitement la lecture dans Flick.';

  @override
  String get appRouterHowItWorks => 'Fonctionnement du routage';

  @override
  String get appRouterPermissions =>
      'Android demandera l’accès audio (libellé microphone) et le consentement de capture. Flick capture uniquement la lecture, pas le microphone. Rien n’est enregistré ni envoyé sur le réseau.';

  @override
  String get appRouterPermissionDenied =>
      'L’autorisation de capture audio ou d’accès USB n’a pas été accordée.';

  @override
  String get appRouterSearchApps => 'Rechercher des applications installées';

  @override
  String get appRouterNoApps => 'Aucune application correspondante.';

  @override
  String get appRouterCheckingPermissions =>
      'Vérification des autorisations audio et USB…';

  @override
  String get appRouterPreparing => 'Arrêt de la lecture dans Flick…';

  @override
  String get appRouterConsent => 'En attente du consentement Android…';

  @override
  String get appRouterStarting => 'Démarrage de la capture audio…';

  @override
  String get appRouterCapturing => 'Routage de l’audio';

  @override
  String get appRouterStopping => 'Arrêt et libération de l’USB…';

  @override
  String get appRouterFailed => 'Le routage s’est arrêté sur une erreur';

  @override
  String get appRouterStopped => 'Routage inactif';

  @override
  String get appRouterEnableRequired =>
      'Activez d’abord le routeur d’applications sous Android 10 ou une version ultérieure.';

  @override
  String get appRouterAlreadyRunning =>
      'Une session du routeur d’applications est déjà en cours de démarrage ou active.';

  @override
  String get appRouterStopBeforeChanging =>
      'Arrêtez le routeur d’applications avant de modifier la coupure de la sortie du téléphone.';

  @override
  String get appRouterSaveFailed =>
      'Impossible d’enregistrer le réglage du routeur d’applications.';

  @override
  String get appRouterDiagnosticsTitle => 'Diagnostics de la session';

  @override
  String get appRouterDiagnosticsHint =>
      'Copiez les détails de l’appareil, de l’application et du flux audio, sans aucune information audio ni piste. La dernière session n’est conservée que pendant l’exécution du processus Flick. Vérifiez le rapport avant de le partager.';

  @override
  String get appRouterDiagnosticsEmpty =>
      'Démarrez une session de routage pour collecter des diagnostics. La copie ne démarre jamais la lecture ni la capture.';

  @override
  String get appRouterDiagnosticsCurrent => 'Session actuelle';

  @override
  String get appRouterDiagnosticsLast => 'Dernière session';

  @override
  String appRouterDiagnosticsSummary(
    int seconds,
    String underruns,
    String dropped,
  ) {
    return '$seconds s · Sous-alimentations : $underruns · Échantillons perdus : $dropped';
  }

  @override
  String get appRouterCopyDiagnostics => 'Copier les diagnostics';

  @override
  String get appRouterDiagnosticsCopied =>
      'Diagnostics du routeur d’applications copiés';

  @override
  String get lockScreenVisualizerTitle => 'Visualiseur d’écran verrouillé';

  @override
  String get lockScreenVisualizerDescription =>
      'Affiche uniquement un visualiseur fluide en plein écran sur fond noir par-dessus l’écran verrouillé. Style AOD, sans être l’AOD système. Votre appareil reste verrouillé. Ne s’ouvre pas automatiquement.';

  @override
  String get lockScreenVisualizerOpen => 'Ouvrir l’écran du visualiseur';

  @override
  String get lockScreenVisualizerInstructions =>
      'Ouvrez ici, puis verrouillez et réveillez votre téléphone. Utilise le style, les couleurs, la fréquence et le mouvement de votre visualiseur. Touchez l’écran ou utilisez Retour pour fermer. Le délai d’extinction normal s’applique toujours ; aucune animation sur l’AOD système.';

  @override
  String get lockScreenVisualizerHint =>
      'Touchez l’écran ou utilisez Retour pour fermer. Votre appareil reste verrouillé. Cette vue ne s’anime pas sur l’AOD système.';

  @override
  String get lockScreenVisualizerNoTrack =>
      'Lancez une chanson dans Flick pour voir son spectre.';

  @override
  String get lockScreenVisualizerPaused => 'Lecture en pause';

  @override
  String get lockScreenVisualizerOpenFailed =>
      'Impossible d’ouvrir. Gardez Flick déverrouillé, utilisez le PCM Standard (just_audio) ou du Moteur haute qualité de Flick et autorisez l’accès au micro si demandé.';

  @override
  String get lockScreenVisualizerSimulatedTitle => 'AOD simulé (expérimental)';

  @override
  String get lockScreenVisualizerSimulatedDescription =>
      'Réveille l’écran lorsque vous le verrouillez pendant la lecture d’une chanson et affiche le même visualiseur. Il ne s’agit pas de l’AOD système : l’écran reste allumé, consomme plus de batterie et nécessite l’autorisation Superposition. S’arrête après 30 minutes ou si la batterie est faible.';

  @override
  String get lockScreenVisualizerSimulatedPermission =>
      'Autorisez la superposition sur les autres applications dans les réglages système pour utiliser l’AOD simulé.';

  @override
  String get tourCore => 'Trouver et lire de la musique';

  @override
  String get tourLibrary => 'Outils de bibliothèque';

  @override
  String get tourPlayer => 'Lecteur et file d’attente';

  @override
  String get tourAppearance => 'Personnalisez Flick';

  @override
  String get tourAudio => 'Audio et sortie';

  @override
  String get tourGuides => 'Découvrir les guides';

  @override
  String get tourPickerBody =>
      'Choisissez un court guide. Essayez les vraies commandes ou avancez à votre rythme.';

  @override
  String get tourWelcomeTitle => 'Votre musique, à deux pas';

  @override
  String get tourWelcomeBody =>
      'Trouvez une chanson, lancez-la et découvrez votre lecteur. Vous pouvez utiliser les vraies commandes, continuer sans les essayer ou quitter à tout moment.';

  @override
  String get tourAddBody =>
      'Choisissez un dossier musical pour analyser uniquement ce dossier. Vous pouvez annuler le sélecteur ou continuer sans rien ajouter. Les morceaux et les commandes du lecteur seront disponibles lorsque votre bibliothèque sera prête.';

  @override
  String get tourSearchBody =>
      'Saisissez une chanson ou un artiste dans le champ de recherche mis en évidence. La recherche dispose de son propre onglet lorsque vous l’ajoutez à votre navigation. Continuez si vous préférez parcourir.';

  @override
  String get tourPlayTitle => 'Choisissez quelque chose à lire';

  @override
  String get tourPlayBody =>
      'Touchez une chanson que vous voulez écouter. Le guide passe à l’étape suivante au démarrage de la lecture. Rien ne démarre automatiquement ; si la musique est indisponible ou si la lecture échoue, vous pouvez continuer.';

  @override
  String get tourMiniBody =>
      'Le mini-lecteur suit votre musique. Touchez-le pour ouvrir le lecteur complet, ou utilisez Ouvrir le lecteur ci-dessous. Une chanson doit d’abord être chargée ; vous pouvez continuer sans.';

  @override
  String get tourFullBody =>
      'Utilisez le lecteur pour mettre en pause, passer et vous déplacer. La file d’attente, les paroles et les autres actions dépendent de la disposition choisie. Le guide ne modifiera ni votre volume, ni votre file d’attente, ni vos réglages audio.';

  @override
  String get tourFinishTitle => 'À vous de jouer';

  @override
  String get tourFinishBody =>
      'Terminer ferme ce guide. Explorez un autre guide quand vous le souhaitez, ou retrouvez-les dans Réglages → Informations sur l’application → Tutoriel interactif.';

  @override
  String get tourSortBody =>
      'Ouvrez la commande de tri mise en évidence pour explorer le tri et les filtres. L’ouvrir suffit pour ce guide ; inutile de modifier l’affichage de votre bibliothèque.';

  @override
  String get tourActionsBody =>
      'Appuyez longuement sur une chanson pour accéder à ses actions, notamment Lire ensuite, la file d’attente et les informations sur la chanson. Ouvrir le menu ne modifie pas votre file d’attente. Continuez s’il n’y a pas encore de chansons.';

  @override
  String get tourPlaylistsBody =>
      'Retrouvez les listes de lecture dans le menu de la bibliothèque ou dans votre navigation personnalisée. Utilisez les actions d’une chanson pour l’ajouter à une liste de lecture. Consultez le guide des listes de lecture pour le déroulement complet.';

  @override
  String get tourQueueBody =>
      'Ouvrez la file d’attente depuis le lecteur complet pour voir les chansons à venir. Son bouton dépend de votre disposition. Vous pouvez regarder sans réorganiser ni supprimer quoi que ce soit.';

  @override
  String get tourLyricsBody =>
      'Ouvrez les paroles dans le lecteur complet si votre disposition les inclut. Les paroles ne sont pas disponibles pour toutes les chansons. Continuez ou consultez le manuel si la commande ou les paroles sont indisponibles.';

  @override
  String get tourNavBody =>
      'Appuyez longuement sur la barre de navigation pour la personnaliser, ou ouvrez les réglages de navigation ci-dessous. Choisissez vos propres onglets et leur ordre ; ce guide ne les modifie jamais à votre place.';

  @override
  String get tourPlayerLayoutTitle => 'Un lecteur à votre image';

  @override
  String get tourLayoutBody =>
      'Explorez la disposition du lecteur pour choisir son apparence et les actions affichées. Les modifications sont facultatives et vous appartiennent.';

  @override
  String get tourOutputTitle => 'Connaître votre sortie';

  @override
  String get tourOutputBody =>
      'Les réglages audio affichent les chemins de sortie disponibles. La prise en charge des DAC USB et du hi-res dépend du matériel connecté. Ce guide n’active aucun mode et ne garantit pas une sortie bit-perfect ; vérifiez l’indicateur de sortie du lecteur.';

  @override
  String get tourDspTitle => 'Façonnez le son en connaissance de cause';

  @override
  String get tourDspBody =>
      'L’égaliseur et les autres outils DSP sont facultatifs. Le traitement modifie le signal et est contourné en mode bit-perfect. Explorez les contrôles sans rien activer et ajustez selon vos goûts.';

  @override
  String get tourNotNow => 'Pas maintenant';

  @override
  String get tourEnd => 'Terminer le guide';

  @override
  String get tourStart => 'Démarrer le guide';

  @override
  String get tourContinue => 'Continuer';

  @override
  String get tourUseCurrent => 'Utiliser la chanson actuelle';

  @override
  String get tourReadMore => 'Lire ceci dans le manuel';

  @override
  String get tourOpenNavigation => 'Ouvrir les réglages de navigation';

  @override
  String get tourOpenLayout => 'Ouvrir la disposition du lecteur';

  @override
  String get tourOpenAudio => 'Ouvrir les réglages audio';

  @override
  String get tourActionConfirmed => 'Compris. Passons à l’étape suivante.';

  @override
  String get tourUnavailable =>
      'Commande invisible ? Vous pouvez continuer ou consulter le manuel ci-dessous.';

  @override
  String get onboardingShowMeAround => 'Me guider';

  @override
  String get onboardingStartListening => 'Écouter ma musique';

  @override
  String get onboardingExplore => 'Explorer Flick';

  @override
  String get musicImportChooseFolder => 'Choisir un dossier musical';

  @override
  String get musicImportChooseAnother => 'Choisir un autre dossier';

  @override
  String get musicImportPrivacy =>
      'Flick peut trouver la musique dans la bibliothèque multimédia d’Android ou analyser les dossiers que vous choisissez. Gérez les sources plus tard dans les réglages.';

  @override
  String get musicImportPicking =>
      'Choisissez un dossier dans le sélecteur du système. Vous pouvez annuler et revenir plus tard.';

  @override
  String get musicImportScanning =>
      'Analyse de votre musique. Vous pouvez continuer à explorer pendant ce temps.';

  @override
  String get musicImportStopping => 'Arrêt de l’analyse…';

  @override
  String get musicImportEmpty =>
      'Aucun morceau compatible trouvé. Essayez une autre source ou un autre dossier.';

  @override
  String get musicImportCancelled =>
      'Importation annulée. Les morceaux déjà importés restent dans votre bibliothèque. Réessayez quand vous le souhaitez.';

  @override
  String get musicImportUnavailable =>
      'Ce dossier est indisponible. Reconnectez le stockage et réessayez, ou choisissez à nouveau le dossier pour rétablir l’accès.';

  @override
  String get musicImportFailed =>
      'Impossible d’importer ce dossier. Vérifiez son accessibilité, puis réessayez ou choisissez-en un autre.';

  @override
  String get musicImportOverlapping =>
      'Ce dossier chevauche un dossier de votre bibliothèque. Choisissez-en un autre ou relancez l’analyse du dossier existant dans les réglages.';

  @override
  String get musicImportBusy =>
      'Une autre tâche de bibliothèque est en cours. Attendez sa fin ou arrêtez-la avant d’importer.';

  @override
  String get musicImportInterrupted =>
      'La dernière importation a été interrompue. Réessayez pour analyser ce dossier ou choisissez-en un autre.';

  @override
  String musicImportLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux dans votre bibliothèque.',
      one: '1 morceau dans votre bibliothèque.',
      zero: 'Aucun morceau dans votre bibliothèque pour le moment.',
    );
    return '$_temp0';
  }

  @override
  String musicImportFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux trouvés',
      one: '$count morceau trouvé',
    );
    return '$_temp0';
  }

  @override
  String musicImportProcessed(int processed, int total) {
    return '$processed fichiers traités sur $total';
  }

  @override
  String get filipinoDonationNote => 'Merci de soutenir Flick.';

  @override
  String get playingLabel => 'Lecture';

  @override
  String get aDraggableOverlayShowsWhileUsing =>
      'Une superposition déplaçable s’affiche lors de l’utilisation d’autres applications';

  @override
  String get aLittleRecordOfWhatStayed =>
      'Un petit enregistrement de ce qui est resté en boucle.';

  @override
  String get aNewerFlickBuildIsOn =>
      'Une version plus récente de Flick est sur le Play Store.';

  @override
  String get aPlaylistWithThisNameAlready =>
      'Une playlist portant ce nom existe déjà';

  @override
  String get aPremiumMusicPlayerWithCustom =>
      'Un lecteur de musique haut de gamme avec UAC 2.0 personnalisé alimenté par Rust pour la meilleure expérience audio.';

  @override
  String get aSmoothContinuousWaveAcrossFrequencies =>
      'Une onde continue et douce sur toutes les fréquences';

  @override
  String get aSongWithALongTitle =>
      'Une chanson avec un titre long à prévisualiser';

  @override
  String get aSwipeGestureWhenConfigured =>
      'Un geste de balayage (une fois configuré) fait basculer un visualiseur en ligne à l’intérieur du mini-lecteur.';

  @override
  String get aTighterMixOfFavoritesAnd =>
      'Un mélange plus serré de favoris et de chansons auxquelles vous revenez sans cesse.';

  @override
  String get aWeekAndCountingYourDedication =>
      'Une semaine et ça compte – votre dévouement se voit.';

  @override
  String get aaudio => 'AAudio';

  @override
  String get aaudioAndroid81 => 'AAudio (Android 8.1+)';

  @override
  String get aaudioWithOpenslEsFallbackDefault =>
      'AAudio avec solution de secours OpenSL ES (par défaut)';

  @override
  String get about => 'À propos';

  @override
  String get aboutFlickPlayer => 'À propos du lecteur Flick';

  @override
  String get aboutThisAlbum => 'À propos de cet album';

  @override
  String get aboutThem => 'À propos d’eux';

  @override
  String get absoluteVolumeSync => 'Synchronisation du volume absolu';

  @override
  String get accentColor => 'Couleur d’accentuation';

  @override
  String get accuraterip => 'AccurateRip';

  @override
  String achieved(Object arg1) {
    return 'Atteint $arg1';
  }

  @override
  String get achievementUnlocked => 'RÉALISATION DÉBLOQUÉE';

  @override
  String get activateFallback => 'Activer le repli';

  @override
  String get active => 'Actif';

  @override
  String activeBands(Object activeCount) {
    return 'Bandes actives $activeCount';
  }

  @override
  String get activeDays => 'Jours actifs';

  @override
  String get activeQueue => 'File d’attente active';

  @override
  String get adaptive => 'Adaptatif';

  @override
  String get add => 'Ajouter';

  @override
  String get addANextTrackButton => 'Ajouter un bouton de piste suivante';

  @override
  String get addAPreviousTrackButton => 'Ajouter un bouton de piste précédente';

  @override
  String get addAtLeastOneLyricLine =>
      'Ajoutez d’abord au moins une ligne de paroles.';

  @override
  String get addDescription => 'Ajouter une description';

  @override
  String get addDescription2 => 'Ajouter une description';

  @override
  String get addMusicFolder => 'Ajouter un dossier musical';

  @override
  String get addMusicFoldersInSettings =>
      'Ajouter des dossiers de musique dans Paramètres';

  @override
  String get addMusicWithAlbumTagsTo =>
      'Ajoutez de la musique avec des balises d’album pour les voir ici';

  @override
  String get addMusicWithArtistTagsTo =>
      'Ajoutez de la musique avec des tags d’artiste pour les voir ici';

  @override
  String get addServer => 'Ajouter un serveur';

  @override
  String get addSongsFromThePlayerMenu =>
      'Ajouter des chansons depuis le menu du lecteur';

  @override
  String get addSongsFromThePlayerOr =>
      'Ajoutez des chansons à partir du menu d’actions du lecteur ou de la chanson.';

  @override
  String addSongsToPlaylist(Object arg1) {
    return 'Ajouter $arg1 chansons à la liste de lecture';
  }

  @override
  String addSongsToPlaylist2(Object arg1) {
    return 'Ajouter $arg1 chansons à la liste de lecture';
  }

  @override
  String get addTheSearchTabVia =>
      'Ajoutez l’onglet Recherche en appuyant longuement sur la barre de navigation → Paramètres de la barre inférieure.';

  @override
  String get addToFavorites => 'Ajouter aux favoris';

  @override
  String get addToFavorites2 => 'Ajouter aux Favoris';

  @override
  String get addToPlaylist => 'Ajouter à la playlist';

  @override
  String get addToPlaylist2 => 'Ajouter à la liste de lecture';

  @override
  String get addToQueue => 'Ajouter à la file d’attente';

  @override
  String get addToQueue2 => 'Ajouter à la file d’attente';

  @override
  String addedSongsTo(Object arg1, Object arg2) {
    return 'Ajout de chansons $arg1 à \"$arg2\"';
  }

  @override
  String addedSongsTo2(Object arg1, Object playlistName) {
    return 'Ajout de chansons $arg1 à $playlistName';
  }

  @override
  String addedSongsToFavorites(Object arg1) {
    return 'Ajout des chansons $arg1 aux favoris';
  }

  @override
  String addedSongsToFavorites3(Object arg1) {
    return 'Ajout des chansons $arg1 aux favoris';
  }

  @override
  String addedTo(Object arg1) {
    return 'Ajouté à $arg1';
  }

  @override
  String addedTo2(Object arg1) {
    return 'Ajouté à \"$arg1\"';
  }

  @override
  String get addedToFavorites => 'Ajouté aux favoris';

  @override
  String addedToFavorites2(Object arg1) {
    return 'Ajout de \"$arg1\" aux favoris';
  }

  @override
  String get addingFavorites => 'Ajout de favoris';

  @override
  String get addingTheWidget => 'Ajout du widget';

  @override
  String get addsPreDriveAndCatchesPeaks =>
      'Ajoute un pré-entraînement et capture les pics par rapport à un plafond de sortie final.';

  @override
  String get adjustAudioFrequencies =>
      'Ajustez le son à vos écouteurs, votre audition et vos préférences';

  @override
  String get adjustPlaybackSpeed05x =>
      'Ajustez la vitesse de lecture (0,5x\\u20132x) à partir du contrôle de vitesse. Le pitch est conservé.';

  @override
  String get adjustSpacingBetweenButtons =>
      'Ajuster l’espacement entre les boutons';

  @override
  String get adjustTheMiniPlayerSurface => 'Ajuster la surface du mini-lecteur';

  @override
  String get adjustTheSizeOfTheBottom =>
      'Ajustez la taille de la barre inférieure';

  @override
  String get adjustTheSizeOfTheIcons => 'Ajuster la taille des icônes';

  @override
  String get adjustTheWidthOfTheBottom =>
      'Réduit la barre depuis ses marges latérales habituelles';

  @override
  String get advanceToARandomCategory => 'Avancez vers une catégorie aléatoire';

  @override
  String get advanceToTheNextCategoryAlphabetically =>
      'Passer à la catégorie suivante par ordre alphabétique';

  @override
  String get advanceToTheNextMostRecently =>
      'Passer à la catégorie suivante la plus récemment ajoutée';

  @override
  String get advanced => 'Avancé';

  @override
  String get advancedMode => 'Mode avancé';

  @override
  String get afterHours => 'Après les heures d’ouverture';

  @override
  String get afterScanningMatchFilesWithMissing =>
      'Après l’analyse, compléter les balises manquantes à partir d’Apple Music. Seules les correspondances fiables sont appliquées automatiquement.';

  @override
  String get air => 'Aérien';

  @override
  String get alacAudio => 'Audio ALAC';

  @override
  String alacBit(Object arg1) {
    return 'ALAC $arg1-bit';
  }

  @override
  String get album => 'Album';

  @override
  String get albumArt => 'Pochette';

  @override
  String get albumArt2 => 'Pochette';

  @override
  String get albumArtImport => 'Importation de pochettes d’album';

  @override
  String get albumArtist => 'Artiste de l’album';

  @override
  String get albumArtists => 'Artistes de l’album';

  @override
  String get albumArtwork => 'Pochette d’album';

  @override
  String get albumColors => 'Couleurs de l’album';

  @override
  String get albumComplete => 'Album complet (basé sur les tags)';

  @override
  String get albumCompleteExplanation =>
      'Tous les morceaux et disques attendus se trouvent dans votre bibliothèque, selon les balises intégrées.';

  @override
  String get albumCompleteShort => 'Terminé';

  @override
  String get albumCompleteTitle => 'L’album est terminé';

  @override
  String get albumCompleteVerificationNote =>
      'Vérifié par rapport aux balises de fichiers, pas à une liste de pistes en ligne.';

  @override
  String get albumCompletenessUnknown =>
      'L’intégralité de l’album ne peut pas être vérifiée à partir des balises des pistes.';

  @override
  String get albumCount => 'Nombre d’albums';

  @override
  String get albumDetail => 'Détail de l’album';

  @override
  String get albumIncompleteShort => 'Incomplet';

  @override
  String get albumLimit => 'LIMITE DES ALBUMS';

  @override
  String albumMissingDiscNumbers(String numbers) {
    return 'Numéros de disque manquants : $numbers';
  }

  @override
  String albumMissingDiscs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count disques manquants',
      one: '$count disque manquant',
    );
    return '$_temp0';
  }

  @override
  String albumMissingPositions(String positions) {
    return 'Positions manquantes (disque:piste) : $positions';
  }

  @override
  String albumMissingTrackNumbers(String numbers) {
    return 'Numéros de piste manquants : $numbers';
  }

  @override
  String albumMissingTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pistes manquantes',
      one: '$count piste manquante',
    );
    return '$_temp0';
  }

  @override
  String get albumName => 'Nom de l’album';

  @override
  String get albumOptions => 'Options d’album';

  @override
  String get albums => 'Albums';

  @override
  String albums2(Object arg1) {
    return 'Albums $arg1';
  }

  @override
  String albums3(Object _totalAlbums) {
    return 'Albums $_totalAlbums';
  }

  @override
  String get albumsAppearAsAGrid =>
      'Les albums apparaissent sous la forme d’une grille de pochettes. Appuyez sur n’importe quel album pour ouvrir son écran de détail avec la liste complète des pistes.';

  @override
  String get albumsShownPerPage => 'Albums affichés par page';

  @override
  String albumsSongs(Object arg1, Object arg2) {
    return 'Albums $arg1 • Chansons $arg2';
  }

  @override
  String get alignLyricTextToTheCenter =>
      'Aligner le texte des paroles au centre';

  @override
  String get alignLyricTextToTheLeft =>
      'Aligner le texte des paroles sur le bord gauche';

  @override
  String get alignLyricTextToTheRight =>
      'Aligner le texte des paroles sur le bord droit';

  @override
  String get all => 'Tous';

  @override
  String get allArtists => 'Tous les artistes';

  @override
  String get allClearNoDuplicates => 'Tout est clair — pas de doublons';

  @override
  String get allDataIsStoredLocallyOn =>
      'Les métadonnées de la bibliothèque, l’historique de lecture, les listes de lecture, les préréglages de l’égaliseur et les préférences de l’application sont stockés localement sur votre appareil. Les identifiants d’intégration pour Last.fm, ListenBrainz et les sources musicales réseau sont conservés dans le stockage sécurisé adossé au Keystore Android. Les mots de passe Last.fm ne sont jamais stockés. Les données ne quittent votre appareil que lorsque vous activez une intégration.';

  @override
  String get allFavoritedTracksInOne =>
      'Tous vos titres favoris au même endroit. Lancez la lecture, choisissez le mode aléatoire ou gérez vos favoris.';

  @override
  String get allFolders => 'Tous les dossiers';

  @override
  String get allFormats => 'Tous les formats';

  @override
  String get allFrequenciesEqually =>
      'Toutes les fréquences de la même manière';

  @override
  String get allPass => 'Tout passe';

  @override
  String get allResultsAreHiddenByActive =>
      'Tous les résultats sont masqués par les filtres actifs.';

  @override
  String get allSongs => 'Toutes les chansons';

  @override
  String get allWordsStamped => 'Tous les mots sont tamponnés';

  @override
  String get allowFlickToRunWithoutAggressive =>
      'Autoriser Flick à s’exécuter sans limites agressives en arrière-plan afin que les nouvelles analyses et les fonctionnalités en arrière-plan continuent de fonctionner';

  @override
  String get allowed => 'Autorisé';

  @override
  String get alphabetical => 'Alphabétique';

  @override
  String get alphabeticalIndexRailOnTheSongs =>
      'Rail d’index alphabétique sur l’écran des chansons';

  @override
  String get alsoRespectsYourSystemTextSize =>
      'Respecte également la taille du texte de votre système';

  @override
  String alt(Object arg1) {
    return 'Alt $arg1';
  }

  @override
  String get amber => 'Ambre';

  @override
  String get analyzeLoudnessAndWriteReplaygainTags =>
      'Analysez le volume et écrivez les balises ReplayGain pour toutes les chansons';

  @override
  String get analyzingAudio => 'Analyse audio';

  @override
  String get analyzingLoudness => 'Analyse du volume';

  @override
  String get andArtwork => ' et illustration';

  @override
  String andMoreInRotation(Object arg1) {
    return '$arg1 et plus en rotation';
  }

  @override
  String get android => 'Android';

  @override
  String get androidAudioApi => 'API audio Android';

  @override
  String get androidBlockedWritingToThisFile =>
      'Android a bloqué l’écriture dans ce fichier. Supprimez et ajoutez à nouveau le dossier dans Paramètres pour accorder l’accès en modification, puis réessayez.';

  @override
  String get androidDeveloperOptionsTheReliableWay =>
      'Options de développement Android — le moyen fiable de changer de codec (le forçage dans l’application utilise une API système cachée qui est bloquée sur le stock Android)';

  @override
  String get androidDidNotReturnGalleryPath =>
      'Android n’a pas renvoyé de chemin de galerie pour l’image enregistrée.';

  @override
  String get androidDockRoute => 'Itinéraire du quai Android';

  @override
  String get androidManagedRustPlaybackPathUsing =>
      'Chemin de lecture Rust géré par Android à l’aide du backend natif Oboe.';

  @override
  String get androidUsbRoute => 'Itinéraire Android USB';

  @override
  String get animatedAlbumArt => 'Pochette d’album animée';

  @override
  String get animationStyle => 'Style d’animation';

  @override
  String get animationStyleAndFrequencyFocus =>
      'Style d’animation et mise au point de fréquence';

  @override
  String get animations => 'Animations';

  @override
  String get animationsAndHapticFeedback => 'Animations et retour haptique';

  @override
  String get animationsAndHapticFeedbackToggles =>
      'Animations et retours haptiques.';

  @override
  String get apiKey => 'Clé API';

  @override
  String get appInfo => 'Informations sur l’application';

  @override
  String get appTitle => 'Lecteur Flick';

  @override
  String get appearance => 'Apparence';

  @override
  String get appearsInTheOverflowMenu => 'Apparaît dans le menu de débordement';

  @override
  String get appleMusicDataUnavailable => 'Données Apple Music indisponibles';

  @override
  String get appleMusicDataUpdated => 'Données Apple Music mises à jour';

  @override
  String get appleMusicLookupFailedCheckYour =>
      'La recherche Apple Music a échoué. Vérifiez votre connexion.';

  @override
  String get appleMusicMotionArtOnAlbums =>
      'Lire les pochettes animées et appliquer un léger zoom et une lueur à la pochette statique';

  @override
  String appliedAutoeqFor(Object arg1) {
    return 'AutoEQ appliqué pour $arg1';
  }

  @override
  String get apply => 'Postuler';

  @override
  String apply2(Object arg1) {
    return 'Appliquer $arg1';
  }

  @override
  String get applySelected => 'Appliquer la sélection';

  @override
  String applyTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return 'Appliquer à $_temp0';
  }

  @override
  String get applyingNewAudioEngine => 'Application du nouveau moteur audio…';

  @override
  String get apr => 'avril';

  @override
  String get aptxAdaptive => 'aptX adaptatif';

  @override
  String get aptxHd => 'aptXHD';

  @override
  String get areYouSureYouWantTo =>
      'Etes-vous sûr de vouloir supprimer cette playlist ?';

  @override
  String get areYouSureYouWantTo2 =>
      'Êtes-vous sûr de vouloir effacer l’intégralité de votre historique d’écoute ? Cela ne peut pas être annulé.';

  @override
  String get areYouSureYouWantTo3 =>
      'Êtes-vous sûr de vouloir réinitialiser toutes les préférences du UAC2 ? Cette action ne peut pas être annulée.';

  @override
  String get artResolution => 'Résolution artistique';

  @override
  String get artist => 'Artiste';

  @override
  String get artistDetail => 'Détail de l’artiste';

  @override
  String get artistIsNotAvailableForThis =>
      'L’artiste n’est pas disponible pour cette chanson';

  @override
  String get artistList => 'Liste des artistes';

  @override
  String get artistName => 'Nom de l’artiste';

  @override
  String artistUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'artistes',
      one: 'artiste',
    );
    return '$_temp0';
  }

  @override
  String get artists => 'Artistes';

  @override
  String artists2(Object arg1) {
    return 'Artistes $arg1';
  }

  @override
  String get artistsInRotation => 'Artistes en rotation';

  @override
  String get artwork => 'Pochette';

  @override
  String get artworkCacheLimit => 'Limite du cache des pochettes';

  @override
  String artworkCacheLimit2(Object size) {
    return 'Limite du cache des pochettes : $size';
  }

  @override
  String get artworkCacheLimitUnlimited => 'Cache des pochettes illimité';

  @override
  String artworkCachePartialClear(int count) {
    return 'Impossible de supprimer $count fichiers de pochettes';
  }

  @override
  String get artworkCacheSizeUnavailable => 'Taille indisponible';

  @override
  String get artworkLoading => 'Chargement des pochettes';

  @override
  String get artworkLoadingFullLibrary => 'Bibliothèque complète';

  @override
  String get artworkLoadingFullLibrarySubtitle =>
      'Précharger toutes les pochettes en arrière-plan dans la limite du cache';

  @override
  String get artworkLoadingSmart => 'Intelligent';

  @override
  String get artworkLoadingSmartSubtitle =>
      'Charger les pochettes uniquement pour la musique visible et en cours de lecture';

  @override
  String get clearCachedAlbumArtGeneric =>
      'Les pochettes en cache seront supprimées. Les morceaux et fichiers originaux sont conservés.';

  @override
  String get artworkCacheCleared => 'Cache des illustrations vidé';

  @override
  String get artworkCard => 'Carte d’illustration';

  @override
  String get fluidBackground => 'Fond fluide';

  @override
  String get fluidBackgroundSubtitle =>
      'Utilise le moteur de rendu fluide de Diffuse. Installez Diffuse pour l’activer';

  @override
  String get getDiffuseForFluidBackgrounds =>
      'Obtenir Diffuse pour les fonds fluides';

  @override
  String get diffuseInstallBody =>
      'Les fonds fluides sont rendus par Diffuse. Installez Diffuse, puis choisissez à nouveau le fond fluide.';

  @override
  String get getDiffuse => 'Obtenir Diffuse';

  @override
  String get notNow => 'Plus tard';

  @override
  String get installDiffuse => 'Installer Diffuse';

  @override
  String get installDiffuseSubtitle =>
      'Débloque le moteur de rendu fluide de Diffuse pour les deux dispositions du lecteur';

  @override
  String artworkLookupFailed(int status) {
    return 'Échec de la recherche de l’illustration (HTTP $status).';
  }

  @override
  String get artworkLookupInvalidData =>
      'La recherche d’illustration a renvoyé des données non valides.';

  @override
  String get artworkLookupTemporarilyUnavailable =>
      'La recherche d’œuvres d’art est temporairement indisponible.';

  @override
  String get artworkPlacement => 'Placement des œuvres d’art';

  @override
  String get artworkPlacement2 => 'Placement des œuvres d’art';

  @override
  String get artworkSize => 'Taille de l’illustration';

  @override
  String get artworkSize2 => 'Taille de l’illustration';

  @override
  String get asmrDreams => 'Rêves ASMR';

  @override
  String atKhzBit(Object arg1, Object arg2) {
    return ' à ${arg1}kHz/${arg2}bit';
  }

  @override
  String get atLeastOneVersionMustStay => 'Au moins une version doit rester.';

  @override
  String get attack => 'Attaque';

  @override
  String get audio => 'Audio';

  @override
  String get audioFocus => 'Mise au point audio';

  @override
  String get audioFormat => 'Format audio';

  @override
  String get audioFormatIsDisabled => 'Le format audio est désactivé';

  @override
  String get audioPathSummaryTitle => 'Votre chemin audio';

  @override
  String get audioPathProcessing => 'Traitement';

  @override
  String get audioProcessingBypassed => 'Traitements pris en charge contournés';

  @override
  String get audioProcessingResampling => 'Rééchantillonnage actif';

  @override
  String get audioProcessingDsdToPcm => 'DSD converti en PCM';

  @override
  String get audioProcessingVolumeOnly => 'Volume uniquement';

  @override
  String get audioProcessingDspActive => 'DSP actif';

  @override
  String get audioProcessingFallback => 'Chemin de repli actif';

  @override
  String get audioPathChecksBitPerfectOff => 'Bit Perfect désactivé';

  @override
  String get passthroughDisabledBySelectedMode =>
      'Désactivé par le mode sélectionné';

  @override
  String get audioPathExplanationVolumeOnly =>
      'Le mode Volume uniquement est sélectionné pour l’USB direct. Le DSP est contourné, mais Bit Perfect est volontairement désactivé.';

  @override
  String get audioPathExplanationDspActive =>
      'Le traitement DSP est actif pour l’USB direct, Bit Perfect n’est donc pas disponible.';

  @override
  String get audioProcessingNotReported => 'Non signalé par ce chemin';

  @override
  String get pcmConversion => 'Conversion en PCM';

  @override
  String get audioPathChecksIncomplete =>
      'Vérifications de lecture incomplètes';

  @override
  String get dsdFallbackDopVerificationFailed =>
      'Le DoP n’a pas pu être vérifié sur ce chemin ; le DSD a continué en conversion PCM';

  @override
  String get dsdFallbackDopUnavailable =>
      'Le DoP n’est pas disponible pour ce chemin ; le DSD est converti en PCM';

  @override
  String get dsdFallbackNativeUnavailable =>
      'Le DSD natif n’est pas disponible pour ce chemin ; le mode disponible suivant est utilisé';

  @override
  String get dsdFallbackMultichannelFolddown =>
      'Le DSD multicanal est réduit en PCM stéréo';

  @override
  String get audioPathExplanationDirectUsbPassed =>
      'La lecture USB directe est active. Les vérifications réussies couvrent la configuration, le verrouillage format/horloge, la santé de la charge utile et la continuité du transport — pas l’identité octet par octet entre la source et le câble.';

  @override
  String get audioPathExplanationDirectUsbIncomplete =>
      'Le chemin USB direct est sélectionné, mais toutes les vérifications de lecture n’ont pas réussi. Les détails ci-dessous montrent ce qui a été observé.';

  @override
  String get audioPathExplanationResampling =>
      'Ce chemin rééchantillonne le morceau. Le rééchantillonnage peut être intentionnel, mais ce flux n’est pas bit-perfect.';

  @override
  String get audioPathExplanationDsdNative =>
      'Le DSD natif est envoyé sur le chemin actif. Les vérifications réussies ne mesurent pas l’identité octet par octet entre la source et le câble.';

  @override
  String get audioPathExplanationDsdDop =>
      'Le DSD est envoyé en DSD sur PCM (DoP). Les vérifications réussies ne mesurent pas l’identité octet par octet entre la source et le câble.';

  @override
  String get audioPathExplanationDsdToPcm =>
      'Le DSD est converti en PCM pour ce chemin. Cela peut être nécessaire pour le multicanal ou la compatibilité de l’appareil.';

  @override
  String get audioPathExplanationFallback =>
      'Flick utilise un chemin de sortie de repli. Les détails ci-dessous en expliquent la raison.';

  @override
  String get audioPathExplanationManaged =>
      'Ce chemin est géré par Android ou l’appareil. Flick peut indiquer la configuration choisie, mais ces vérifications ne couvrent ni la santé de la charge utile USB ni l’identité octet par octet entre la source et le câble.';

  @override
  String get audioPathExplanationAndroidShared =>
      'Ce chemin est géré par Android. Flick peut décrire la configuration choisie, mais ne peut ni observer la charge utile USB ni vérifier l’identité octet par octet entre la source et le câble.';

  @override
  String get audioPathExplanationNoDiagnostics =>
      'Aucun diagnostic de lecture n’est encore disponible. Ce résumé se mettra à jour au début de la lecture.';

  @override
  String get audioPathChecksPassed => 'Vérifications réussies';

  @override
  String get audioSignalPath => 'Chemin du signal audio';

  @override
  String get audioTestingEquipment => 'Équipement de test audio';

  @override
  String get aug => 'Août';

  @override
  String get auroraSounds => 'Sons d’Aurora';

  @override
  String get authenticationResponseMissingToken =>
      'Jeton manquant dans la réponse d’authentification';

  @override
  String get auto => 'Auto';

  @override
  String get autoAdvance => 'Avance automatique';

  @override
  String get autoBeMsbDefaultOnlyChange =>
      'Auto — BE-MSB par défaut ; ne change que si le DSD natif siffle';

  @override
  String get autoBitPerfectForUsbDacs =>
      'Bit-perfect automatique pour les DAC USB';

  @override
  String get autoCollapse => 'Réduire automatiquement';

  @override
  String get autoFill => 'Remplissage automatique';

  @override
  String get autoFocusSearch => 'Recherche avec mise au point automatique';

  @override
  String get autoFullView => 'Vue complète automatique';

  @override
  String get autoHideTimeout => 'Délai d’expiration du masquage automatique';

  @override
  String get autoIdentifyUntaggedAlbums =>
      'Identifier automatiquement les albums non balisés';

  @override
  String get autoNativeDsdOnDapsDop =>
      'Auto (recommandé) — utilise le DSD natif, DoP ou la conversion PCM selon la prise en charge de l\'appareil';

  @override
  String get autoReconnect => 'Reconnexion automatique';

  @override
  String get autoShowFullViewAfterInactivity =>
      'Affichage automatique de la vue complète après inactivité';

  @override
  String get autoShowTheSpotifyStyleImmersive =>
      'Afficher automatiquement la vue complète immersive de style Spotify après inactivité';

  @override
  String get autoU8ByteInterleavedRecommended =>
      'Auto — U8 octets entrelacés (recommandé)';

  @override
  String get autoeqHeadphones => 'Casque AutoEQ';

  @override
  String get autoeqHeadphones2 => 'Casque AutoEQ';

  @override
  String get autoeqOnlineSearchFailed =>
      'Impossible de charger un préréglage en ligne. Les préréglages intégrés restent utilisables hors ligne ; vérifiez le nom du modèle ou la connexion.';

  @override
  String get automatic => 'Automatique';

  @override
  String get albumCompletenessBadge => 'Badge de complétude de l’album';

  @override
  String get albumCompletenessBadgeDescription =>
      'Afficher l’icône d’état dans le coin inférieur droit de la pochette de l’album';

  @override
  String get automaticUpdateChecks =>
      'Vérifications de mise à jour automatiques';

  @override
  String get automaticallyOpenKeyboardWhenSwitchingTo =>
      'Ouvrir automatiquement le clavier lors du passage à la recherche';

  @override
  String get autoplayOnQueueEnd =>
      'Lecture automatique à la fin de la file d’attente';

  @override
  String get availableDevices => 'Appareils disponibles';

  @override
  String b(Object arg1) {
    return 'B$arg1';
  }

  @override
  String get back => 'Retour';

  @override
  String get backOnline => 'Retour en ligne';

  @override
  String get backToLocker => 'Retour à Latch';

  @override
  String get backToReplay => 'Retour à la rediffusion';

  @override
  String get backend => 'Back-end';

  @override
  String get background => 'Arrière-plan';

  @override
  String get blurGradient => 'Dégradé flou';

  @override
  String get blurGradientHint =>
      'La pochette floutée s’estompe vers les détails de la chanson.';

  @override
  String get blackGradient => 'Dégradé noir';

  @override
  String get blackGradientHint =>
      'Un voile noir profond conserve l’apparence classique.';

  @override
  String get albumArtColorGradient => 'Couleur de la pochette';

  @override
  String get albumArtColorGradientHint =>
      'Teinte la carte avec les couleurs prélevées sur la pochette.';

  @override
  String get cardBackground => 'Fond de la carte';

  @override
  String get colorGradient => 'Dégradé de couleurs';

  @override
  String get backgroundOpacity => 'Opacité de l’arrière-plan';

  @override
  String get backgroundPlaybackAnchor => 'Ancre de lecture en arrière-plan';

  @override
  String get balance => 'Balance';

  @override
  String balance2(Object arg1) {
    return 'Solde $arg1';
  }

  @override
  String get balanceTempoDampFilterDelaysSize =>
      'Commandes d’équilibre, de tempo, d’amortissement, de filtre, de délais, de taille, de mixage et de répartition supplémentaire.';

  @override
  String get balancedQualityAndStability => 'Débit équilibré (660 kbps)';

  @override
  String get band => 'Bande';

  @override
  String get bandControls => 'Contrôles de bande';

  @override
  String get bandEditors => 'Éditeurs de groupes';

  @override
  String get bandPass => 'Passe-bande';

  @override
  String bandU2022(Object arg1, Object arg2) {
    return 'Bande $arg1 • $arg2';
  }

  @override
  String bands(Object arg1) {
    return 'Bandes $arg1/31';
  }

  @override
  String bandsActive(Object activeCount, Object arg1) {
    return 'Bandes $activeCount/$arg1 actives';
  }

  @override
  String bandsAdjusted(Object adjustedBands) {
    return 'Bandes $adjustedBands ajustées';
  }

  @override
  String bandsAdjusted2(Object adjustedCount, Object arg1) {
    return 'Bandes $adjustedCount/$arg1 ajustées';
  }

  @override
  String bandsPreampDb(Object arg1, Object arg2, Object arg3) {
    return 'Bandes $arg1 · préampli $arg2 dB · $arg3';
  }

  @override
  String get barHeight => 'Hauteur de la barre';

  @override
  String get bars => 'Barres';

  @override
  String get baseAlbumArtSizeForEach =>
      'Taille de base de la pochette d’album pour chaque carte de chanson';

  @override
  String get bass => 'Graves';

  @override
  String get bassMidTreble => 'Basses, médiums et aigus';

  @override
  String get bassTreble => 'Graves + aigus';

  @override
  String battery(Object battery) {
    return 'Batterie $battery%';
  }

  @override
  String get baybayinHeadings => 'Étiquettes Baybayin';

  @override
  String get baybayinHeadingsDescription =>
      'Expérimental : titres sélectionnés, raccourcis de navigation et étiquettes de navigation. Les étiquettes d’accessibilité restent en écriture latine.';

  @override
  String get baybayinPilotDescription =>
      'Mix tagalog + anglais. Projet de copie pour examen.';

  @override
  String get beLsbBigEndianSubslotLsb =>
      'BE-LSB — sous-emplacement big-endian, LSB en premier';

  @override
  String get beMsbBigEndianSubslotMsb =>
      'BE-MSB — sous-emplacement big-endian, MSB en premier (par défaut)';

  @override
  String get beMsbPackingTheDefaultWire =>
      'Emballage BE-MSB — la convention de fil par défaut';

  @override
  String get besideTheSong => 'A côté de la chanson';

  @override
  String get bigEndian32BitSubslotMsb =>
      'Sous-emplacement big-endian 32 bits, premiers bits MSB';

  @override
  String get bigEndianSubslotLsbFirstBit =>
      'Sous-emplacement big-endian, premiers bits LSB (bit inversé)';

  @override
  String bit(Object depth) {
    return '${depth}bit';
  }

  @override
  String get bitDepth => 'Profondeur de bits';

  @override
  String get bitDepth2 => 'Profondeur de bits';

  @override
  String get bitDepths => 'Profondeurs de bits';

  @override
  String get bitPerfect => 'BIT-PERFECT';

  @override
  String get bitPerfectBadge => 'Bit-perfect';

  @override
  String get processedBadge => 'Traité';

  @override
  String get fileInfoLayout => 'Disposition des infos du fichier';

  @override
  String get fileInfoStacked => 'Empilé';

  @override
  String get fileInfoStackedFlipped => 'Empilé (inversé)';

  @override
  String get fileInfoInline => 'En ligne';

  @override
  String get fileBadgeSize => 'Taille du badge';

  @override
  String get formatBadge => 'Badge de format';

  @override
  String get rateBadge => 'Badge de fréquence';

  @override
  String get playbackStatusBadge => 'État de lecture';

  @override
  String get bitPerfect2 => 'Mode bit-perfect';

  @override
  String get bitPerfectCapsule => 'Capsule Bit-Perfect';

  @override
  String get bitPerfectDapInternal => 'Bit-perfect (DAP interne)';

  @override
  String get bitPerfectDapInternalDisabledSoftware =>
      'Bit-perfect (DAP interne) désactivé — le traitement de Flick est actif.';

  @override
  String get bitPerfectDapInternalEnabledAll =>
      'Bit-perfect (DAP interne) activé — les traitements pris en charge sont contournés.';

  @override
  String get bitPerfectEnabledParametricEqIs =>
      'Bit-perfect activé — l’égaliseur paramétrique est contourné sur le chemin direct USB. Redémarrez l’application pour appliquer les modifications de lecture.';

  @override
  String get bitPerfectUsbDac => 'Bit-perfect (DAC USB)';

  @override
  String get bitPerfectUsbDacCouldNot =>
      'Bit-perfect (USB DAC) n’a pas pu être activé. Vérifiez les diagnostics USB pour connaître la raison de l’échec.';

  @override
  String bitPerfectUsbDacCouldNot2(Object arg1) {
    return 'Bit-perfect (USB DAC) n’a pas pu être activé pour $arg1. Vérifiez les diagnostics USB.';
  }

  @override
  String bitPerfectUsbDacEnabledFor(Object arg1) {
    return 'Bit-perfect (USB DAC) activé pour $arg1.';
  }

  @override
  String get bitPerfectVerified => 'Vérifications de lecture réussies';

  @override
  String get verificationStage => 'Étape de vérification';

  @override
  String get evidenceScope => 'Portée des preuves';

  @override
  String get configurationPlusHealth => 'Configuration + intégrité du signal';

  @override
  String get configurationOnly => 'Configuration uniquement';

  @override
  String get sourceToWireIdentity => 'Identité source-câble';

  @override
  String get notMeasured => 'Non mesuré';

  @override
  String get verificationStageIdle => 'Inactif';

  @override
  String get verificationStageNotEligible => 'Non éligible';

  @override
  String get verificationStageConfigured => 'Configuré';

  @override
  String get verificationStageFormatClockLocked =>
      'Format et horloge verrouillés';

  @override
  String get verificationStagePayloadHealthy => 'Flux de données sain';

  @override
  String get verificationStageTransportContinuous => 'Transport continu';

  @override
  String get bitSubslotsLlRrPer =>
      'Sous-emplacements 16 bits : LL|RR par trame';

  @override
  String get bitSubslotsLlllRrrrPer =>
      'Sous-emplacements 32 bits : LLLL|RRRR par trame (hérité)';

  @override
  String get bitrateAdjustsToSignalQuality =>
      'Le débit binaire s’ajuste à la qualité du signal';

  @override
  String get blocked => 'Bloqué';

  @override
  String get blue => 'Bleu';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get bluetoothCodecInfo => 'Informations sur le codec Bluetooth';

  @override
  String get bluetoothOutput => 'Sortie Bluetooth';

  @override
  String get boldSaturatedColorsFromAlbumArt =>
      'Couleurs vives et saturées de la pochette de l’album.';

  @override
  String get boostBeyond100UpTo200 => 'Boost au-delà de 100% (jusqu’à 200%)';

  @override
  String get border => 'Bordure';

  @override
  String get bothBitPerfectOptionsAreOff =>
      'Les deux options bit-perfect sont désactivées sur cette DAP, Standard (just_audio) n’est donc pas disponible. Vous pouvez toujours utiliser le Moteur haute qualité de Flick ou le Moteur Bit-Perfect de Flick.';

  @override
  String get bottom => 'Bas';

  @override
  String get bottomBar => 'Barre inférieure';

  @override
  String get bottomBarAlwaysVisible => 'Barre inférieure toujours visible';

  @override
  String get bottomBarWidth => 'Largeur de la barre inférieure';

  @override
  String get bouncy => 'Rebondissant';

  @override
  String get browseAllArtistsInYour =>
      'Parcourez tous les artistes de votre bibliothèque. Appuyez sur un artiste pour voir ses albums et ses morceaux.';

  @override
  String get browseByArtworkOpenAnyAlbum =>
      'Parcourez par illustration, ouvrez n’importe quel album et accédez directement à la liste des pistes.';

  @override
  String get browseByFolder => 'Parcourir par dossier';

  @override
  String get browseMore => 'Parcourir davantage';

  @override
  String get browseTheFullControlsGuide =>
      'Parcourez le guide complet des commandes';

  @override
  String get browseYourArtistLibrary =>
      'Parcourez votre bibliothèque d’artistes';

  @override
  String get browseYourArtistsExploreTheirDiscographies =>
      'Parcourez vos artistes, explorez leurs discographies et écoutez leurs morceaux.';

  @override
  String get browsingYourLibrary => 'Parcourir votre bibliothèque';

  @override
  String get buffer => 'Tampon';

  @override
  String build(Object kAppVersion, Object kAppBuild) {
    return '$kAppVersion (version $kAppBuild)';
  }

  @override
  String get buildFlavor => 'Créer une saveur';

  @override
  String get buildFlavorFull => 'complet — version à téléchargement direct';

  @override
  String get buildFlavorPlay => 'play — version Google Play';

  @override
  String get buildingYourMusicHome => 'Construire votre maison musicale';

  @override
  String get builtIn => 'Intégré';

  @override
  String get buttonSpacing => 'Espacement des boutons';

  @override
  String get buttons => 'Boutons';

  @override
  String get buyMeACoffee => 'Achetez-moi un café';

  @override
  String by(Object arg1, Object arg2) {
    return '\"$arg1\" par $arg2';
  }

  @override
  String get bypassAllDspEqDynamicsCrossfade =>
      'Envoie l’audio pris en charge par le chemin interne natif du DAP sans l’EQ, la dynamique, le fondu enchaîné ni le traitement de vitesse de Flick. Désactivez cette option pour utiliser ces outils. Désactiver Bit-perfect (DAC USB) la désactive aussi.';

  @override
  String get byteInterleavedLrlrStream => 'Octets entrelacés : flux LRLR';

  @override
  String get cacheWaveformsAndLoudnessForAll =>
      'Cache les formes d’onde et le volume de toutes les chansons';

  @override
  String cachedAlbumArtWillBeRemoved(Object arg1) {
    return 'Les pochettes d’album mises en cache ($arg1) seront supprimées. Les illustrations se rechargent automatiquement au fur et à mesure que vous naviguez.';
  }

  @override
  String cachedWavConversionsWillBeRemoved(Object size) {
    return 'Les conversions WAV mises en cache ($size) seront supprimées. Les fichiers sont à nouveau convertis lors de la prochaine lecture.';
  }

  @override
  String get calculatingSize => 'Calcul de la taille...';

  @override
  String get calmFrequencies => 'Fréquences calmes';

  @override
  String get camera => 'Caméra';

  @override
  String get cameraAccessIsNeededYouCan =>
      'L’accès à la caméra est nécessaire. Vous pouvez l’activer dans les paramètres Android.';

  @override
  String get cameraAndPhotoLibraryAccessIs =>
      'L’accès à l’appareil photo et à la photothèque est utilisé uniquement pour la fonction Flick Replay afin de créer des arrière-plans d’affiche personnalisés pour écouter des affiches récapitulatives. Les photos ne sont utilisées qu’à votre demande explicite et restent entièrement sur votre appareil. Aucune image n’est téléchargée ou transmise.';

  @override
  String get cameraAndPhotos => 'Appareil photo et photos';

  @override
  String get cancel => 'Annuler';

  @override
  String get capAt60hzBalancedSmoothnessAnd =>
      'Cap à 60 Hz – douceur et batterie équilibrées';

  @override
  String capMs(Object arg1) {
    return 'casquette $arg1 ms';
  }

  @override
  String get capabilities => 'Capacités';

  @override
  String get capabilitiesNotAvailable => 'Capacités non disponibles';

  @override
  String get capabilityState => 'État de capacité';

  @override
  String get cardSize => 'Taille de la carte';

  @override
  String get cardWidth => 'Largeur de la carte';

  @override
  String get cast => 'Casting';

  @override
  String get casting => 'Diffusion';

  @override
  String get castingTapToManage => 'Casting — appuyez pour gérer';

  @override
  String castingTo(Object deviceName) {
    return 'Diffusion vers $deviceName';
  }

  @override
  String castingTo2(Object arg1) {
    return 'Diffusion vers $arg1';
  }

  @override
  String get categories => 'Catégories';

  @override
  String get ceiling => 'Plafond';

  @override
  String get center => 'Centre';

  @override
  String get centerTheTitleAndInfoIn =>
      'Centrez le titre et les informations dans l’en-tête de détail';

  @override
  String get centeredHeaderTitle => 'Titre d’en-tête centré';

  @override
  String get centeredWidensToFitYourControls =>
      'Centré ; s’élargit pour s’adapter à vos commandes';

  @override
  String get centralTransportControlsPreviousRestarts =>
      'Contrôles centraux des transports. Précédent redémarre la piste si vous avez dépassé 3 secondes.';

  @override
  String ch(Object channels) {
    return '$channels canal';
  }

  @override
  String ch2(Object ch) {
    return '$ch canal';
  }

  @override
  String ch3(Object arg1, Object arg2) {
    return '$arg1 / ${arg2}ch';
  }

  @override
  String get changeCover => 'Changer la pochette';

  @override
  String get changingSampleRateBitDepthOr =>
      'Modifier la fréquence d’échantillonnage, la profondeur de bits ou la gestion des canaux peut rééchantillonner les chansons et affecter la hauteur, la vitesse ou la stabilité sur certains appareils.';

  @override
  String get channels => 'Chaînes';

  @override
  String channels2(Object arg1) {
    return 'Canaux $arg1';
  }

  @override
  String channels3(Object ch) {
    return 'Canaux $ch';
  }

  @override
  String get checkAgain => 'Vérifiez à nouveau';

  @override
  String get checkTheVersionsYouWantTo =>
      'Cochez les versions que vous souhaitez conserver — celles non cochées seront supprimées de votre bibliothèque. Au moins un doit rester.';

  @override
  String get checkVersionsToKeepUncheckedWill =>
      'Cochez les versions à conserver — si la case n’est pas cochée, elle sera supprimée';

  @override
  String get checking => 'Vérification…';

  @override
  String get checkingForUpdates => 'Vérification des mises à jour';

  @override
  String get checkingForUpdates2 => 'Vérification des mises à jour...';

  @override
  String get childrenSPrivacy => 'Confidentialité des enfants';

  @override
  String get chooseAction => 'Choisissez une action';

  @override
  String get chooseAudioEngine => 'Choisissez le moteur audio';

  @override
  String get chooseFromBuiltInPresets =>
      'Choisissez parmi les préréglages intégrés (Flat, Bass Boost, Treble Boost, Vocal, etc.) ou enregistrez le vôtre.';

  @override
  String get chooseLocationU2026 => 'Choisissez l’emplacement…';

  @override
  String get chooseWhichToKeep => 'Choisissez lequel conserver';

  @override
  String get chromecast => 'Chromecast';

  @override
  String get circularDotsRadiusFollowsAmplitude =>
      'Points circulaires — le rayon suit l’amplitude';

  @override
  String get cityBeats => 'Battements de la ville';

  @override
  String get claimedByFlick => 'Réclamé par Flick';

  @override
  String get cleanStraightLineWithPrecisionScrubbing =>
      'Ligne droite propre avec un brossage de précision.';

  @override
  String get clear => 'Effacer';

  @override
  String get clearAll => 'Tout effacer';

  @override
  String get clearAllUac2Settings => 'Effacer tous les paramètres UAC2';

  @override
  String get clearArtworkCache => 'Effacer le cache des illustrations ?';

  @override
  String get clearArtworkCache2 => 'Vider le cache des illustrations';

  @override
  String get clearConvertedAudio => 'Effacer l’audio converti';

  @override
  String get clearConvertedAudioCache => 'Effacer le cache audio converti ?';

  @override
  String get clearFilters => 'Effacer les filtres';

  @override
  String get clearHistory => 'Effacer l’historique';

  @override
  String get clearLogs => 'Effacer les journaux ?';

  @override
  String get clearTheCounterAndAnyUnlocked =>
      'Effacez le compteur et tous les jalons de séquence débloqués';

  @override
  String get clearWord => 'Mot clair';

  @override
  String get clearWords => 'Mots clairs';

  @override
  String get clearing => 'Effacement...';

  @override
  String get close => 'Fermer';

  @override
  String get closePreview => 'Fermer l’aperçu';

  @override
  String codecApplied(Object arg1) {
    return 'Codec appliqué : $arg1';
  }

  @override
  String get codecControl => 'Contrôle des codecs';

  @override
  String get codecForcingUnavailableOnThisDevice =>
      'Le forçage du codec n’est pas disponible sur cet appareil — définissez-le via Options du développeur → Codec audio Bluetooth.';

  @override
  String get codecInfo => 'Informations sur le codec';

  @override
  String get codecU0026Audio => 'Codecs et audio';

  @override
  String get collapseAfter => 'Réduire après';

  @override
  String get collapsed => 'Réduit';

  @override
  String get collection => 'Collecte';

  @override
  String get color => 'Couleur';

  @override
  String get comingSoon => 'Bientôt disponible';

  @override
  String get comment => 'Commentaire';

  @override
  String get compatibility => 'Compatibilité';

  @override
  String get compatibleWithPowerampEq => 'Compatible avec Poweramp EQ';

  @override
  String get completelyHiddenFromTheBottomBar =>
      'Complètement masqué dans la barre inférieure';

  @override
  String get compressor => 'Compresseur';

  @override
  String get compressorOff => 'Compresseur éteint';

  @override
  String get compressorOn => 'Compresseur allumé';

  @override
  String get configureDefaultStyleAndSensitivity =>
      'Configurez le style et la sensibilité par défaut dans Paramètres → Visualiseur.';

  @override
  String get configureLyricsSavingAndFetching =>
      'Configurez le comportement d’enregistrement et de récupération des paroles.';

  @override
  String get configureSwipeBehaviorInSettings =>
      'Configurez le comportement de balayage dans Paramètres → Disposition du lecteur → Balayage du mini-lecteur.';

  @override
  String get configureUsbDacAmpDevices =>
      'Configurer les appareils USB DAC/AMP';

  @override
  String get configureWidgetAppearanceAndShown =>
      'Configurez l’apparence du widget et les commandes affichées dans Paramètres → Widgets.';

  @override
  String get configureYourMusicExperience =>
      'Configurez votre expérience musicale';

  @override
  String get connect => 'Connecter';

  @override
  String get connectAMusicServer => 'Connecter un serveur de musique';

  @override
  String get connectASubsonicJellyfinWebdavUpnp =>
      'Connectez un serveur Subsonic, Jellyfin, WebDAV ou UPnP pour diffuser votre bibliothèque distante.';

  @override
  String get connectAUsbDacOrAudio =>
      'Connectez un USB DAC ou une interface audio';

  @override
  String get connectListenbrainz => 'Connectez ListenBrainz';

  @override
  String get connectToScrobbleYourListeningHistory =>
      'Connectez-vous pour parcourir votre historique d’écoute';

  @override
  String get connectToScrobbleYourMusic =>
      'Connectez-vous pour scrobbler votre musique';

  @override
  String get connectToSubmitYourListeningHistory =>
      'Connectez-vous pour soumettre votre historique d’écoute';

  @override
  String get connectToTheInternetToCheck =>
      'Connectez-vous à Internet pour vérifier les mises à jour.';

  @override
  String get connected => 'Connecté';

  @override
  String get connectedAccount => 'Compte connecté';

  @override
  String connectedAs(Object username) {
    return 'Connecté en tant que $username';
  }

  @override
  String get connecting => 'Connexion';

  @override
  String get connection => 'Connexion';

  @override
  String get connectionBehavior => 'Comportement de connexion';

  @override
  String get connectionFailedRetry => 'Échec de la connexion – Réessayez';

  @override
  String get connectionManagement => 'Gestion des connexions';

  @override
  String get connectionNotices => 'Avis de connexion';

  @override
  String get connectionNoticesDescription =>
      'Afficher les avis hors ligne et de retour en ligne';

  @override
  String get connectionOk => 'Connexion OK';

  @override
  String get connectionStatus => 'État de la connexion';

  @override
  String containsValuesOutsideTheSupportedRanges(Object presetName) {
    return '« $presetName » contient des valeurs en dehors des plages prises en charge ; ceux-ci ont été ajustés :';
  }

  @override
  String get content => 'Contenu';

  @override
  String get contentControls => 'Contenu et contrôles';

  @override
  String get contentPlacement2 => 'Placement de contenu';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get continueThroughTheSearchResults =>
      'Continuez à travers les résultats de recherche';

  @override
  String get continueThroughYourEntireLibrary =>
      'Continuez à parcourir toute votre bibliothèque';

  @override
  String get contributors => 'Contributeurs';

  @override
  String get controls => 'Contrôles';

  @override
  String conversionFailed(Object error) {
    return 'Échec de la conversion : $error';
  }

  @override
  String get convertedAudioCacheCleared => 'Cache audio converti effacé';

  @override
  String convertedSuccessfully(Object fileName) {
    return '$fileName converti avec succès';
  }

  @override
  String get convertingAudio => 'Conversion de l’audio...';

  @override
  String convertingToWav(Object fileName) {
    return 'Conversion de $fileName en WAV...';
  }

  @override
  String get convolverImpulseResponse => 'Convolver / Réponse impulsionnelle';

  @override
  String copies(Object arg1, Object arg2) {
    return '$arg1 • Copies $arg2';
  }

  @override
  String get copy => 'Copier';

  @override
  String get copyLink => 'Copier le lien';

  @override
  String get copyYourUserTokenFromListenbrainz =>
      'Copiez votre jeton utilisateur depuis les paramètres de ListenBrainz et collez-le ci-dessous.';

  @override
  String get copyright => 'Droit d’auteur';

  @override
  String get cornerRadius => 'Rayon de coin';

  @override
  String get cosmicOrchestra => 'Orchestre Cosmique';

  @override
  String get couldNotCheckForUpdates =>
      'Impossible de vérifier les mises à jour';

  @override
  String get couldNotConnectToLastFm =>
      'Impossible de se connecter au Last.fm. Vérifiez vos informations d’identification API et réessayez.';

  @override
  String get couldNotConnectToListenbrainzCheck =>
      'Impossible de se connecter à ListenBrainz. Vérifiez votre jeton et réessayez.';

  @override
  String get couldNotLoadAlbumSongs =>
      'Impossible de charger les chansons de l’album';

  @override
  String get couldNotCreateThePosterImage =>
      'Impossible de créer l’image de l’affiche.';

  @override
  String get couldNotLoadArtistSongs =>
      'Impossible de charger les chansons de l’artiste';

  @override
  String couldNotLoadIr(Object e) {
    return 'Impossible de charger l’IR : $e';
  }

  @override
  String get couldNotLoadSession => 'Impossible de charger la session';

  @override
  String get couldNotOpenBrowser => 'Impossible d’ouvrir le navigateur.';

  @override
  String get couldNotOpenKoFiPlease =>
      'Impossible d’ouvrir Ko-fi. Veuillez réessayer.';

  @override
  String get couldNotOpenLink => 'Impossible d’ouvrir le lien';

  @override
  String couldNotOpenLink2(Object e) {
    return 'Impossible d’ouvrir le lien : $e';
  }

  @override
  String get couldNotOpenThatPhotoTry =>
      'Impossible d’ouvrir cette photo. Essayez une autre image.';

  @override
  String get couldNotOpenTheLink => 'Impossible d’ouvrir le lien';

  @override
  String couldNotOpenTheLink2(Object e) {
    return 'Impossible d’ouvrir le lien : $e';
  }

  @override
  String get couldNotOpenThePlayStore => 'Impossible d’ouvrir le Play Store.';

  @override
  String couldNotOpenThePlayStore2(Object error) {
    return 'Impossible d’ouvrir le Play Store : $error';
  }

  @override
  String get couldNotOpenThePlayStore3 => 'Impossible d’ouvrir le Play Store';

  @override
  String couldNotPrepareTheEditedFile(String error) {
    return 'Impossible de préparer le fichier modifié : $error';
  }

  @override
  String get couldNotReachTheServer =>
      'Impossible d’atteindre le serveur. Vérifiez l’URL et les informations d’identification, puis réessayez.';

  @override
  String get couldNotReadTheCoverColors =>
      'Impossible d’analyser les couleurs de la pochette. Les informations audio restent disponibles.';

  @override
  String get couldNotReadTheSelectedImage =>
      'Impossible de lire l’image sélectionnée.';

  @override
  String get couldNotReadTheSelectedLyrics =>
      'Impossible de lire le fichier de paroles sélectionné.';

  @override
  String get couldNotResolveTheAlbum =>
      'Impossible de résoudre l’album pour cette chanson.';

  @override
  String get couldNotRenamePlaylist =>
      'Impossible de renommer la liste de lecture.';

  @override
  String get couldNotSaveTheLyricsFile =>
      'Impossible d’enregistrer le fichier de paroles.';

  @override
  String get couldNotSaveYourRecapPlease =>
      'Impossible d’enregistrer votre récapitulatif. Veuillez réessayer.';

  @override
  String get couldNotUpdatePlaylistCover =>
      'Impossible de modifier la pochette de la liste de lecture. Essayez une autre image.';

  @override
  String get couldNotUseTheSelectedLyrics =>
      'Impossible d’utiliser le fichier de paroles sélectionné.';

  @override
  String get countingFiles => 'Comptage des fichiers…';

  @override
  String covers(Object done, Object total) {
    return 'Housses $done / $total';
  }

  @override
  String get creatingPlaylists => 'Création de listes de lecture';

  @override
  String get cropCoverHint =>
      'Pincez pour zoomer, faites glisser pour repositionner';

  @override
  String get customActionButtons => 'Boutons d’action personnalisés';

  @override
  String get customizeTheHomeScreenWidget =>
      'Personnalisez l’apparence du widget de l’écran d’accueil.';

  @override
  String get customizing => 'Personnalisation';

  @override
  String get dedicatedSearchTab => 'Onglet Recherche dédiée';

  @override
  String get drag => 'Faites glisser';

  @override
  String get dragAnywhereOnTheWaveform =>
      'Faites glisser n’importe où sur la forme d’onde pour parcourir la piste. La forme d’onde reflète le volume de l’audio au fil du temps.';

  @override
  String get dragEachFrequencyBandSlider =>
      'Faites glisser chaque curseur de bande de fréquence pour façonner le son. L’égaliseur s’applique à l’ensemble du système à la sortie du Flick.';

  @override
  String get dragScrollHandle => 'Faites glisser la poignée de défilement';

  @override
  String get dragTheScrollHandleOn =>
      'Faites glisser la poignée de défilement sur le bord droit pour parcourir l’alphabet. Une bulle montre la lettre actuelle.';

  @override
  String get dragTracksByTheirHandle =>
      'Faites glisser les pistes par leur poignée pour les réorganiser. Les modifications s’appliquent immédiatement.';

  @override
  String get eachBrowseTabHasIts =>
      'Chaque onglet de navigation possède sa propre barre de recherche en haut qui filtre le contenu de cet onglet en direct au fur et à mesure que vous tapez.';

  @override
  String get editCover => 'Modifier la pochette';

  @override
  String get editArtwork => 'Modifier la pochette';

  @override
  String get crop => 'Recadrer';

  @override
  String get adjust => 'Ajuster';

  @override
  String get editing => 'Édition';

  @override
  String get enableDisable => 'Activer / Désactiver';

  @override
  String get fastScroll => 'Défilement rapide';

  @override
  String get fastScrollThroughLongLists =>
      'Faites défiler rapidement les longues listes (onglet Chansons).';

  @override
  String get favoritesTab => 'Onglet Favoris';

  @override
  String get fetchingLyrics => 'Récupération des paroles';

  @override
  String get filters => 'Filtres';

  @override
  String get brightness => 'Luminosité';

  @override
  String get contrast => 'Contraste';

  @override
  String get flickFetchesLyricsAutomaticallyWhen =>
      'Flick récupère automatiquement les paroles lorsqu’elles sont disponibles. Vous pouvez également les coller ou les modifier manuellement.';

  @override
  String get folderPlayback => 'Lecture de dossier';

  @override
  String get fromAnySongsLong =>
      'Dans le menu d’appui long de n’importe quelle chanson, choisissez Play Next pour l’insérer juste après la piste en cours.';

  @override
  String get gaplessPlaybackCrossfadeViewModes =>
      'Lecture sans interruption, fondu enchaîné, modes d’affichage et apparence du thème.';

  @override
  String get generateAShareCardWith =>
      'Générez une carte de partage avec la pochette de l’album et les informations sur la piste, ou partagez le fichier directement.';

  @override
  String get gestures => 'Gestes';

  @override
  String get gridView => 'Vue Grille';

  @override
  String get homeScreenWidget => 'Widget de l’écran d’accueil';

  @override
  String get ifSearchIsInYour =>
      'Si la recherche est dans votre barre de navigation, elle recherche simultanément des chansons, des albums et des artistes avec des résultats regroupés.';

  @override
  String get immersiveView => 'Vue immersive';

  @override
  String get inAppInfoU2192Interactive =>
      'Dans Informations sur l’application → Tutoriel interactif, rejouez la visite guidée. View Onboarding rejoue les écrans de bienvenue.';

  @override
  String get inTabSearch => 'Recherche dans l’onglet';

  @override
  String get inTheFullPlayerTap =>
      'Dans le lecteur complet, appuyez sur l’icône du visualiseur pour l’activer ou le désactiver.';

  @override
  String get interface => 'Interface';

  @override
  String get lastFmAndListenBrainzScrobbling =>
      'Configuration de scrobling Last.fm et ListenBrainz.';

  @override
  String get layoutModeSizingMiniPlayer =>
      'Mode de mise en page, dimensionnement, action de balayage du mini-lecteur et boutons d’action rapide personnalisés.';

  @override
  String get library => 'Bibliothèque';

  @override
  String get longPressASong => 'Appuyez longuement sur une chanson';

  @override
  String get longPressOrTapAgain =>
      'Appuyez longuement ou appuyez à nouveau pour parcourir les styles de visualiseur (barres, vague, radial, etc.).';

  @override
  String get longPressTheNavBar =>
      'Appuyez longuement sur la barre de navigation ou ouvrez Paramètres → Barre inférieure pour choisir quels onglets apparaissent et dans quel ordre.';

  @override
  String get longPressYourHomeScreen =>
      'Appuyez longuement sur votre écran d’accueil → Ajouter un widget → Flick. Choisissez une taille et déposez-la sur l’écran d’accueil.';

  @override
  String get manageScanFoldersTriggerRescans =>
      'Gérez les dossiers d’analyse, déclenchez de nouvelles analyses et exécutez le nettoyeur de doublons.';

  @override
  String get manualBands => 'Bandes manuelles';

  @override
  String get manualBitPerfectCapsule => 'Capsule bit-perfect';

  @override
  String get manualBottomBar => 'Barre inférieure';

  @override
  String get manualLongPress => 'Appui long';

  @override
  String get manualLyricsSyncStudio => 'Paroles et synchronisation Studio';

  @override
  String get manualPlayNext => 'Lire ensuite';

  @override
  String get manualPlaybackSpeed => 'Vitesse de lecture';

  @override
  String get manualQueue2 => 'File d’attente';

  @override
  String get manualRemoving => 'Suppression';

  @override
  String get manualSongs => 'Titres';

  @override
  String get manualSwipeLeftRightOnThe =>
      'Faites glisser votre doigt vers la gauche/droite sur la zone de la page principale pour vous déplacer entre les onglets de la barre de navigation.';

  @override
  String get manualTap => 'Appuyez sur';

  @override
  String get nextPreviousTrackOrToggle =>
      'Piste suivante/précédente (ou basculer le visualiseur, selon les paramètres).';

  @override
  String get openAPlaylistToReorder =>
      'Ouvrez une liste de lecture pour réorganiser les pistes (faites glisser la poignée), supprimez des pistes (faites glisser ou appuyez longuement) ou renommez/supprimez la liste de lecture de son menu.';

  @override
  String get openFromTheLyricsEdit =>
      'Ouvrir à partir de l’icône d’édition des paroles. Appuyez sur « Définir » pendant la lecture de chaque ligne pour synchroniser les paroles avec la musique. Enregistrez pour conserver la synchronisation.';

  @override
  String get openTheActionsSheetFor =>
      'Ouvrez le menu d’actions d’un titre ou personnalisez la barre de navigation.';

  @override
  String get openTheFullPlayer => 'Ouvrir le lecteur complet';

  @override
  String get openTheQueueFromThe =>
      'Ouvrez la file d’attente du lecteur complet. La piste en cours de lecture est mise en surbrillance ; les morceaux à venir sont répertoriés ci-dessous.';

  @override
  String get openingTheFullPlayer => 'Ouverture du lecteur complet';

  @override
  String get opensTheActionsSheetPlay =>
      'Ouvre le menu d’actions : Lire ensuite, Ajouter à la file d’attente, Ajouter à une liste de lecture, Aller à l’album, Aller à l’artiste, Partager, Informations ou Supprimer.';

  @override
  String get playASongOpenAn =>
      'Écoutez un titre, ouvrez un album ou utilisez une commande.';

  @override
  String get playPauseNextPrevious => 'Lecture / Pause / Suivant / Précédent';

  @override
  String get playTheWholeAlbumShuffle =>
      'Lisez l’album en entier, mélangez-le ou choisissez des pistes individuelles. La pochette de l’album, l’année et l’artiste sont affichés en haut.';

  @override
  String get playing => 'Lecture';

  @override
  String get playingASong => 'Lecture d’une chanson';

  @override
  String get reSyncALineBy =>
      'Resynchronisez une ligne en appuyant à nouveau dessus au bon moment.';

  @override
  String get removeItFromTheQueue => 'Supprimez-le de la file d’attente.';

  @override
  String get reordering => 'Réorganisation';

  @override
  String get replayTutorial => 'Revoir le tutoriel';

  @override
  String get saturation => 'Saturation';

  @override
  String get scrubTheWaveformSeekbarReorder =>
      'Déplacez le curseur dans la forme d’onde ou réorganisez les titres de la file d’attente et des listes de lecture.';

  @override
  String get seeYourMusicOrganizedBy =>
      'Consultez votre musique organisée selon la structure des dossiers sur le disque. Utile si vous organisez les fichiers manuellement.';

  @override
  String get selectionMode => 'Mode de sélection';

  @override
  String get setACountdownAfterWhich =>
      'Définissez un compte à rebours après lequel la lecture s’arrête. Options : 5, 10, 15, 30, 45, 60 minutes ou fin de morceau.';

  @override
  String get showOrHideHomeScreen =>
      'Afficher ou masquer les sections et les onglets de l’écran d’accueil.';

  @override
  String get showsTheArtistsAlbums =>
      'Affiche les albums de l’artiste et tous ses titres. Écoutez tout, lancez la lecture aléatoire ou choisissez un titre.';

  @override
  String get shuffleFromTheHeaderPlays =>
      'La lecture aléatoire à partir de l’en-tête lit toute la bibliothèque dans un ordre aléatoire.';

  @override
  String get shuffleRepeat => 'Lecture aléatoire et répétition';

  @override
  String get sort => 'Trier';

  @override
  String get sortAlbumsByTitleArtist =>
      'Triez les albums par titre, artiste, année ou date ajoutée à partir de l’icône de tri.';

  @override
  String get sortPersistsAcrossSessions =>
      'Le tri persiste d’une session à l’autre.';

  @override
  String get starRateTheCurrentTrack =>
      'Évaluez la piste actuelle par étoiles. Les notes sont stockées et peuvent être utilisées pour le tri.';

  @override
  String get styles => 'Styles';

  @override
  String get swipeATrackLeftOr =>
      'Faites glisser une piste vers la gauche ou la droite pour la supprimer de la file d’attente.';

  @override
  String get swipeBetweenTabs => 'Glissez entre les onglets';

  @override
  String get swipeHorizontallyOnMiniPlayer =>
      'Faites glisser votre doigt horizontalement sur le mini-lecteur';

  @override
  String get swipeLeftRightOnThe =>
      'Faites glisser votre doigt vers la gauche/droite sur le mini-lecteur pour accéder à la piste suivante/précédente (si activé dans les paramètres).';

  @override
  String get swipeOnAQueueItem => 'Glissez sur un élément de la file d’attente';

  @override
  String get swipeToSwitch => 'Faites glisser pour changer';

  @override
  String get syncStudio => 'Synchronisation Studio';

  @override
  String get tapAFolderToPlay =>
      'Appuyez sur un dossier pour lire toutes les pistes qu’il contient, y compris les sous-dossiers.';

  @override
  String get tapAPlaylistToPlay =>
      'Appuyez sur une liste de lecture pour la lire dans l’ordre, ou utilisez le bouton de lecture aléatoire pour un ordre aléatoire.';

  @override
  String get tapAnySongToPlay =>
      'Appuyez sur n’importe quelle chanson pour la lire immédiatement. La file d’attente est reconstruite à partir de cette chanson.';

  @override
  String get tapAnywhereOnTheMini =>
      'Appuyez n’importe où sur le mini-lecteur pour passer au lecteur complet.';

  @override
  String get tapShuffleToToggleRandom =>
      'Appuyez sur la lecture aléatoire pour basculer dans l’ordre aléatoire. Appuyez sur Répéter pour faire un cycle : désactivé → tout → un. Appuyez longuement sur l’un ou l’autre pour accéder aux options avancées.';

  @override
  String get tapTheAlbumArtTo =>
      'En vue carte, touchez deux fois le centre de la pochette pour charger un CD. Répétez le geste pour revenir à la pochette. Touchez le CD une fois, puis faites-le tourner pour avancer ou reculer dans le morceau. Touchez-le à nouveau pour terminer.';

  @override
  String get tapTheButtonToCreate =>
      'Appuyez sur le bouton + pour créer une nouvelle liste de lecture. Nommez-le, puis ajoutez des chansons en appuyant longuement sur n’importe quelle chanson → Ajouter à la liste de lecture.';

  @override
  String get tapTheCheckIconIn =>
      'Appuyez sur l’icône de coche dans l’en-tête pour accéder au mode de sélection. Sélectionnez plusieurs chansons à mettre en file d’attente, ajoutez-les à une liste de lecture ou supprimez-les en masse.';

  @override
  String get tapTheEQIconTo =>
      'Appuyez sur l’icône EQ pour ouvrir l’égaliseur avec les préréglages et le contrôle manuel de la bande.';

  @override
  String get tapTheEditIconIn =>
      'Appuyez sur l’icône d’édition dans les paroles pour ouvrir Lyrics Sync Studio.';

  @override
  String get tapTheHeartOnA =>
      'Appuyez sur le cœur d’une chanson (dans le menu complet du lecteur ou en appuyant longuement) pour la marquer comme favorite.';

  @override
  String get tapTheLyricsIconIn =>
      'Appuyez sur l’icône des paroles dans le lecteur complet. Les paroles synchronisées défilent et sont automatiquement mises en surbrillance ; les paroles non synchronisées s’affichent sous forme de texte brut.';

  @override
  String get tapTheLyricsIconTo =>
      'Appuyez sur l’icône des paroles pour ouvrir la vue des paroles. Si des paroles synchronisées sont disponibles, elles sont mises en évidence au rythme de la musique.';

  @override
  String get tapTheMiniPlayerThe =>
      'Appuyez sur le mini-lecteur. Le lecteur complet s’étend avec la pochette de l’album, la barre de progression avec forme d’onde et toutes les commandes de lecture.';

  @override
  String get tapTheQueueIconTo =>
      'Appuyez sur l’icône de file d’attente pour afficher et réorganiser les pistes à venir. Faites glisser pour réorganiser, faites glisser pour supprimer.';

  @override
  String get tapTheSortIconTop =>
      'Appuyez sur l’icône de tri (en haut à droite de l’en-tête) pour ouvrir la feuille Trier et filtrer. Réorganisez par titre, artiste, album, date d’ajout ou dernière lecture. Filtrer par type de fichier (FLAC, MP3, etc.).';

  @override
  String get tapToHideControlsFor =>
      'Appuyez pour masquer les commandes pour une vue claire des pochettes d’album uniquement. Appuyez à nouveau pour les ramener.';

  @override
  String get theLeftAndRightAction =>
      'Les boutons d’action gauche et droit au-dessus de la ligne de transport peuvent être personnalisés dans Paramètres → Disposition du lecteur → Actions rapides.';

  @override
  String get theMiniPlayerSitsAbove =>
      'Le mini-lecteur se trouve au-dessus de la barre de navigation et affiche l’illustration, le titre et l’artiste de la piste actuelle avec un indicateur de progression.';

  @override
  String get theSongsTabListsEvery =>
      'L’onglet Titres répertorie toutes les pistes analysées par Flick. Faites défiler pour parcourir ou utilisez la barre de recherche pour filtrer par titre ou artiste.';

  @override
  String get theWidgetShowsCurrentTrack =>
      'Le widget affiche l’illustration et le titre de la piste actuelle avec des commandes de lecture/pause et de saut. En appuyant sur l’art, vous ouvrez l’application.';

  @override
  String get thisScreenReopenAnytimeFrom =>
      'Cet écran. Rouvrez à tout moment depuis Paramètres → Aide et manuel.';

  @override
  String get toggleTheAudioVisualizerOn =>
      'Activez/désactivez le visualiseur audio et parcourez les styles de visualiseur à partir de l’icône du visualiseur.';

  @override
  String get toggleTheMasterSwitchAt =>
      'Basculez l’interrupteur principal en haut pour contourner l’égaliseur sans perdre vos paramètres.';

  @override
  String get toggling => 'Basculement';

  @override
  String get uac2USBDACPreferencesAnd =>
      'Préférences et paramètres de l’égaliseur UAC2 USB DAC.';

  @override
  String get useTheWaveformScrubberTo =>
      'Utilisez le curseur de forme d’onde pour accéder à une ligne que vous avez manquée.';

  @override
  String get viewingLyrics => 'Affichage des paroles';

  @override
  String get viewingTheQueue => 'Affichage de la file d’attente';

  @override
  String get cdPlayer => 'Lecteur CD';

  @override
  String get visualizerToggle => 'Bascule du visualiseur';

  @override
  String get warmth => 'Chaleur';

  @override
  String get vignette => 'Vignette';

  @override
  String get rotateLeft => 'Rotation à gauche';

  @override
  String get rotateRight => 'Rotation à droite';

  @override
  String get flipHorizontal => 'Retourner horizontalement';

  @override
  String get flipVertical => 'Retourner verticalement';

  @override
  String get filterOriginal => 'Original';

  @override
  String get filterMono => 'Mono';

  @override
  String get filterWarm => 'Chaud';

  @override
  String get filterCool => 'Froid';

  @override
  String get filterFade => 'Fondu';

  @override
  String get filterPunch => 'Poinçon';

  @override
  String get filterNoir => 'Noir';

  @override
  String get create => 'Créer';

  @override
  String get createACollection => 'Créer une collection';

  @override
  String get createACustomPreset => 'Créer un préréglage personnalisé';

  @override
  String get createAPlaylistImportAnM3u =>
      'Créez une playlist, importez un M3U ou laissez les mix ci-dessus porter la session.';

  @override
  String get createLyrics => 'Créer des paroles';

  @override
  String get createNewPlaylist => 'Créer une nouvelle playlist';

  @override
  String get createNewPlaylist2 => 'Créer une nouvelle liste de lecture';

  @override
  String get createOrRefreshPlaylistsFoundInside =>
      'Créer ou actualiser les listes de lecture trouvées dans les dossiers analysés';

  @override
  String get createPlaylist => 'Créer une liste de lecture';

  @override
  String get createPlaylistFromSelected =>
      'Créer une playlist à partir de la sélection';

  @override
  String get createYourFirstPlaylistOrJump =>
      'Créez votre première playlist ou accédez à vos collections enregistrées.';

  @override
  String get createYourFirstPlaylistToOrganize =>
      'Créez votre première playlist à organiser\ntes chansons préférées';

  @override
  String created(Object arg1) {
    return 'Créé $arg1';
  }

  @override
  String createdAndAddedSong(Object arg1) {
    return 'Création de $arg1 et chanson ajoutée';
  }

  @override
  String createdAndAddedSongs(Object name, Object arg1) {
    return 'Création de $name et ajout de chansons $arg1';
  }

  @override
  String get creativeFx => 'Effets créatifs';

  @override
  String credentialsRejectedByReEnterThe(Object arg1) {
    return 'Identifiants rejetés par $arg1. Entrez à nouveau le mot de passe.';
  }

  @override
  String get credentialsSavedSuccessfully =>
      'Identifiants enregistrés avec succès !';

  @override
  String get crispestHeavierDuringFastScrolling =>
      'Crispest — plus lourd lors d’un défilement rapide';

  @override
  String get crossfade => 'Fondu enchaîné';

  @override
  String get crossfadeIsMostReliableOnThe =>
      'Le fondu enchaîné est plus fiable avec Standard (just_audio). Avec le Moteur haute qualité de Flick, il peut être instable — passez à Standard (just_audio) pour des fondus enchaînés réguliers.';

  @override
  String get crossfeed => 'Alimentation croisée';

  @override
  String get crossfeedBs2b => 'Alimentation croisée (BS2B)';

  @override
  String get crossfeedEasy => 'Alimentation croisée facile';

  @override
  String get crossfeedRunsOnTheHighQuality =>
      'Le crossfeed est disponible uniquement avec le Moteur haute qualité de Flick. Standard (just_audio) lit sans cet effet.';

  @override
  String get crystalCaverns => 'Cavernes de Cristal';

  @override
  String get cueSheetTracksCannotBeEdited =>
      'Les pistes définies par un fichier CUE ne peuvent pas être modifiées.';

  @override
  String get cueSheetTracksCannotBeEdited2 =>
      'Les pistes définies par un fichier CUE ne peuvent pas être modifiées';

  @override
  String get currentArtwork => 'Illustration actuelle';

  @override
  String get currentCustomArt => 'Art personnalisé actuel';

  @override
  String get currentPlaybackMode => 'Mode de lecture actuel';

  @override
  String currentRoute(Object arg1) {
    return 'Itinéraire actuel : $arg1.';
  }

  @override
  String get currentSongPreviewOnly => 'Chanson actuelle · aperçu uniquement';

  @override
  String get currentStreak => 'Série actuelle';

  @override
  String get curvature => 'Courbure';

  @override
  String get curvatureSizingDepthAndVisuals =>
      'Courbure, dimensionnement, profondeur et visuels';

  @override
  String get curve => 'Courbe';

  @override
  String get curveOfTheOrbitArcHigher =>
      'Courbe de l’arc d’orbite — plus haut est plus doux';

  @override
  String get curvePreview => 'Aperçu de la courbe';

  @override
  String get curvedWave => 'Vague courbe';

  @override
  String get custom => 'Personnalisé';

  @override
  String get customFormat => 'Format personnalisé';

  @override
  String get customFormatForcesPlaybackToThe =>
      'Le format personnalisé force la lecture au format de sortie sélectionné. Si la fréquence d’échantillonnage, la profondeur de bits ou les canaux choisis ne conviennent pas à la chanson ou à l’appareil, vous pouvez entendre une modification du son, de la hauteur, de la vitesse ou de l’instabilité.';

  @override
  String get customFormatIsDisabledInBit =>
      'Le format personnalisé est désactivé en mode Bit-perfect (USB DAC) car une correspondance exacte de la fréquence d’échantillonnage est requise. Désactivez Bit-perfect (USB DAC) pour définir des formats personnalisés.';

  @override
  String get customFormatIsUnavailableBecauseAudio =>
      'Le format personnalisé n’est pas disponible car le format audio est désactivé dans les paramètres.';

  @override
  String get customWidth => 'Largeur personnalisée';

  @override
  String get customizeBottomBar => 'Personnaliser la barre inférieure';

  @override
  String get customizeHomeScreenWidgets =>
      'Personnaliser les widgets de l’écran d’accueil';

  @override
  String get customizeOrbital => 'Personnaliser l’orbitale';

  @override
  String get customizeWhichTabsAppearAndTheir =>
      'Personnalisez les onglets qui apparaissent et leur taille';

  @override
  String dAgo(Object arg1) {
    return '${arg1}d il y a';
  }

  @override
  String dAgo2(Object arg1) {
    return '${arg1}d il y a';
  }

  @override
  String get dacClaim => 'Réclamation DAC';

  @override
  String dacWillBeOfferedAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count DAC seront à nouveau proposés.',
      one: '$count DAC sera à nouveau proposé.',
    );
    return '$_temp0';
  }

  @override
  String get daily => 'Quotidien';

  @override
  String get damp => 'Humide';

  @override
  String get dapNativeBitOrder => 'Ordre des bits natif DAP';

  @override
  String get dapNativeByteGrouping => 'Groupement d’octets natif DAP';

  @override
  String get dark => 'Sombre';

  @override
  String get dataCollection => 'Collecte de données';

  @override
  String get date => 'Date';

  @override
  String get dateAdded => 'Date d’ajout';

  @override
  String get dateAddedNewest => 'Date d’ajout (le plus récent)';

  @override
  String get dateAddedOldest => 'Date d’ajout (le plus ancien)';

  @override
  String get dayStreak => 'journée consécutive';

  @override
  String get dayStreak2 => 'Série de jours';

  @override
  String get dayStreak3 => 'Journée consécutive';

  @override
  String get dayStreaks => 'Séries de jours';

  @override
  String dayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return '$_temp0';
  }

  @override
  String db10(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String db13(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String db15(Object arg1, Object arg2) {
    return '$arg1%  $arg2 dB';
  }

  @override
  String db2(Object value) {
    return '$value dB';
  }

  @override
  String db9(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String dbCut(Object arg1) {
    return 'Coupe $arg1 dB';
  }

  @override
  String dbMax(Object arg1) {
    return '$arg1 dB maximum';
  }

  @override
  String get deactivateFallback => 'Désactiver le repli';

  @override
  String get dec => 'décembre';

  @override
  String get decode => 'Décoder';

  @override
  String get decodeSongsAfterScanningToCache =>
      'Décoder les titres après l’analyse pour mettre en cache les formes d’onde et les mesures de volume';

  @override
  String get deepEarth => 'Terre profonde';

  @override
  String get deepScan => 'Analyse approfondie';

  @override
  String get deepScanOff => 'Analyse approfondie désactivée';

  @override
  String get deepScanOn => 'Analyse approfondie activée';

  @override
  String get defaultAndroidPlaybackEngineUsedBy =>
      'Moteur de lecture Android par défaut utilisé actuellement par Flick.';

  @override
  String get defaultAndroidPlayerPlaysEverything =>
      'Lecteur Android par défaut — lit tout de manière fiable. Le choix le plus sûr pour la plupart des auditeurs.';

  @override
  String get defaultLabel => 'Par défaut';

  @override
  String get del => 'Suppr';

  @override
  String get delays => 'Retards';

  @override
  String get delete => 'Supprimer';

  @override
  String deleteAndAllSongsAndPlaylists(Object arg1) {
    return 'Supprimer « $arg1 » et effacer ses chansons et listes synchronisées, l’audio en cache et la connexion enregistrée ? Cette action est irréversible.';
  }

  @override
  String get deleteFile => 'Supprimer le fichier';

  @override
  String get deleteFiles => 'Supprimer des fichiers';

  @override
  String get deletePlaylist => 'Supprimer la liste de lecture';

  @override
  String get deletePreset => 'Supprimer le préréglage ?';

  @override
  String get deleteSelected => 'Supprimer la sélection';

  @override
  String get deleteSong => 'Supprimer la chanson';

  @override
  String get deleteSong2 => 'Supprimer la chanson ?';

  @override
  String get deleteSong3 => 'Supprimer la chanson';

  @override
  String deleteSongs(Object arg1) {
    return 'Supprimer les chansons $arg1 ?';
  }

  @override
  String get deleteSongs2 => 'Supprimer des chansons';

  @override
  String deleteThisCannotBeUndone(Object arg1) {
    return 'Supprimer « $arg1 » ? Cela ne peut pas être annulé.';
  }

  @override
  String deleted(Object arg1) {
    return '\"$arg1\" supprimé';
  }

  @override
  String deletedSongs(Object arg1) {
    return 'Chansons $arg1 supprimées';
  }

  @override
  String get depth => 'Profondeur';

  @override
  String get deselectAll => 'Tout désélectionner';

  @override
  String get designed => 'Conçu';

  @override
  String get detailScreens => 'Écrans de détails';

  @override
  String get details => 'Détails';

  @override
  String get developerMode => 'Mode développeur';

  @override
  String get developerOptionsIsDisabledEnableIt =>
      'Les options du développeur sont désactivées. Activez-le via Paramètres → À propos du téléphone (appuyez 7 fois sur le numéro de build), puis réessayez.';

  @override
  String get device => 'Appareil';

  @override
  String get deviceCapabilities => 'Capacités de l’appareil';

  @override
  String get deviceConnected => 'Appareil connecté';

  @override
  String get deviceDac => 'Appareil DAC';

  @override
  String get deviceDacVolume => 'Volume de l’appareil DAC';

  @override
  String get deviceDisconnected => 'Appareil déconnecté';

  @override
  String get deviceInformation => 'Informations sur l’appareil';

  @override
  String get deviceType => 'Type d’appareil';

  @override
  String get devices => 'Appareils';

  @override
  String get direct => 'Direct';

  @override
  String get directAlsaOutputIsActiveAnd =>
      'La sortie directe ALSA est active et contourne le serveur audio Android.';

  @override
  String get directLibusbIsochronousUsbEngineBest =>
      'Chemin USB isochrone à libusb direct. Fonctionne avec Bit-perfect (DAC USB) pour envoyer l’audio pris en charge directement vers un DAC externe.';

  @override
  String get directUsb => 'USB direct';

  @override
  String get directUsbDeviceManaged => 'Direct USB géré par l’appareil';

  @override
  String get directUsbExperimental => 'Direct USB expérimental';

  @override
  String get disableBatteryOptimization =>
      'Désactiver l’optimisation de la batterie';

  @override
  String get disableBatteryOptimizationRecommended =>
      'Désactiver l’optimisation de la batterie (recommandé)';

  @override
  String get disabled => 'Désactivé';

  @override
  String get disabledInBitPerfectMode => 'Désactivé en mode bit-perfect';

  @override
  String get disabledInBitPerfectUsbDac =>
      'Désactivé en mode Bit-perfect (USB DAC) (taux exact requis)';

  @override
  String get disabledWhileBothBitPerfectOptions =>
      'Désactivé alors que les deux options bit-perfect sont désactivées sur ce DAP.';

  @override
  String get disc => 'Disque';

  @override
  String get disc2 => 'Numéro de disque';

  @override
  String get discard => 'Jeter';

  @override
  String get discardChanges => 'Annuler les modifications ?';

  @override
  String get discardChanges2 => 'Annuler les modifications ?';

  @override
  String get disconnect => 'Déconnecter';

  @override
  String get disconnectBehaviorAndCodecInfo =>
      'Comportement de déconnexion et informations sur le codec';

  @override
  String disconnectFrom(Object arg1) {
    return 'Déconnexion du $arg1';
  }

  @override
  String get disconnectLastFm => 'Déconnecter le Last.fm ?';

  @override
  String get disconnectListenbrainz => 'Déconnecter ListenBrainz ?';

  @override
  String get discord => 'Discorde';

  @override
  String get discoversDlnaUpnpAndChromecastReceivers =>
      'Détecte les récepteurs DLNA, UPnP et Chromecast sur votre réseau';

  @override
  String get dismiss => 'Ignorer';

  @override
  String get display => 'Affichage';

  @override
  String get displayTextLabelsBelowIcons =>
      'Afficher les étiquettes de texte sous les icônes';

  @override
  String get distanceBetweenSongsAlongTheArc =>
      'Distance entre les chansons le long de l’arc';

  @override
  String get dlnaAndUpnpReceiversAreControlled =>
      'Les récepteurs DLNA et UPnP sont contrôlés directement dans Pure Dart — pas de dépendances supplémentaires. La prise en charge de Chromecast utilise le SDK Cast natif. Les sources réseau (Subsonic, WebDAV, Jellyfin, UPnP), les fichiers locaux et les chansons mises en cache peuvent tous être diffusés — les locaux sont servis directement depuis ce téléphone. Pendant la diffusion, les touches de volume et le panneau de volume du système contrôlent l’appareil connecté.';

  @override
  String get dlnaUpnp => 'DLNA / UPnP';

  @override
  String get dlnaUpnpAndChromecastReceivers =>
      'Récepteurs DLNA, UPnP et Chromecast';

  @override
  String get donTShowAgainToday => 'Ne plus apparaître aujourd’hui';

  @override
  String get donate => 'Faire un don';

  @override
  String get donateFundFeaturesAndKeepThe =>
      'Faites un don, financez des fonctionnalités et maintenez l’application en vie';

  @override
  String get done => 'Terminé';

  @override
  String get dop => 'DoP';

  @override
  String get dots => 'Points';

  @override
  String get doubleTapABandToReset =>
      'Appuyez deux fois sur un bracelet pour réinitialiser';

  @override
  String get doubleTapToReset => 'Appuyez deux fois pour réinitialiser';

  @override
  String get doubleTapToResetThisBand =>
      'Appuyez deux fois pour réinitialiser cette bande';

  @override
  String get downloadTheLatestApkFromFlick =>
      'Téléchargez le dernier APK depuis flick-player.site';

  @override
  String get downloadUpdate => 'Télécharger la mise à jour';

  @override
  String dp(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String dp2(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String dp3(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String get dragABoundaryToStretchOr =>
      'Faites glisser une limite pour étirer ou réduire le mot qui la précède. La dernière limite déplace la ligne suivante.';

  @override
  String get dragBandsUpOrDown =>
      'Faites glisser les bandes vers le haut ou vers le bas';

  @override
  String get dragToChangeFrequencyGain =>
      'Faites glisser pour changer la fréquence et le gain';

  @override
  String get dragToMovePinchToWiden =>
      'Faites glisser pour déplacer • Pincez pour élargir/rétrécir';

  @override
  String get dragVerticallyToChangeGain =>
      'Faites glisser verticalement pour modifier le gain';

  @override
  String get drawTheCurvedArcBehindThe =>
      'Dessinez l’arc courbe derrière les chansons';

  @override
  String driftMs(Object arg1) {
    return 'Dérive $arg1 ms';
  }

  @override
  String get dsdDsfPlayback => 'Lecture DSD / DSF';

  @override
  String get dsdMode => 'Mode DSD';

  @override
  String get dsdOutputMode => 'Mode de sortie DSD';

  @override
  String get dsdStream => 'Flux DSD';

  @override
  String get duckOnNotifications => 'Canard sur les notifications';

  @override
  String get duplicateCleaner => 'Nettoyeur de doublons';

  @override
  String get duplicatesRemovedUsingRecommendedPicks =>
      'Doublons supprimés à l’aide des choix recommandés.';

  @override
  String get duration => 'Durée';

  @override
  String get durationMatch => 'Correspondance de durée';

  @override
  String get dynamics => 'Dynamique';

  @override
  String get earlier => 'Plus tôt';

  @override
  String get earlierStandoutsPulledBackIntoView =>
      'Les points forts précédents sont réapparus dans votre historique d’écoute.';

  @override
  String get editCredentials => 'Modifier les informations d’identification';

  @override
  String get editDescription => 'Modifier la description';

  @override
  String get editDescription2 => 'Modifier la description';

  @override
  String get editMetadata => 'Modifier les métadonnées';

  @override
  String get editServer => 'Modifier le serveur';

  @override
  String get editSync => 'Modifier et synchroniser';

  @override
  String get editText => 'Modifier le texte';

  @override
  String get editToken => 'Modifier le jeton';

  @override
  String get electricSunset => 'Coucher de soleil électrique';

  @override
  String get empty => 'Vide';

  @override
  String get emptyLine => '(Ligne vide)';

  @override
  String get emptyTheLibraryFilesOnDisk =>
      'Videz la bibliothèque ; les fichiers sur le disque sont conservés';

  @override
  String get enable => 'Activer';

  @override
  String get enable432HzTuning => 'Activer le réglage 432 Hz ?';

  @override
  String get enableAnimatedTransitionsAndEffects =>
      'Activer les transitions et les effets animés';

  @override
  String get enableEqToEdit => 'Activer EQ pour modifier';

  @override
  String get enableFullLibraryAccess =>
      'Activer l’accès complet à la bibliothèque';

  @override
  String get enableVibrationOnInteractions =>
      'Activer les vibrations lors des interactions';

  @override
  String get enabled => 'Activé';

  @override
  String get endpoint => 'Point de terminaison';

  @override
  String get engine => 'Moteur';

  @override
  String get engineSelector => 'Sélecteur de moteur';

  @override
  String get english => 'Anglais';

  @override
  String get french => 'Français';

  @override
  String enterAValidNumber(Object label) {
    return 'Entrez un numéro $label valide';
  }

  @override
  String enterAValueFromTo(Object arg1, Object arg2) {
    return 'Entrez une valeur comprise entre $arg1% et $arg2%';
  }

  @override
  String get enterAYear19999 => 'Entrez une année (1–9999)';

  @override
  String get enterYourApiKey => 'Entrez votre clé API';

  @override
  String get enterYourSharedSecret => 'Entrez votre secret partagé';

  @override
  String ep(Object arg1) {
    return 'EP $arg1';
  }

  @override
  String get eqDynamics => 'Égaliseur et dynamique';

  @override
  String get equalPower => 'Puissance égale';

  @override
  String get equalizer => 'Égaliseur';

  @override
  String error(Object error) {
    return 'Erreur : $error';
  }

  @override
  String error2(Object arg1) {
    return 'Erreur : $arg1';
  }

  @override
  String get error3 => 'Erreur';

  @override
  String errorLoadingCapabilities(Object error) {
    return 'Capacités de chargement d’erreur : $error';
  }

  @override
  String get errorLoadingPlaylists =>
      'Erreur lors du chargement des listes de lecture';

  @override
  String errorLoadingPlaylists2(Object error) {
    return 'Erreur lors du chargement des listes de lecture : $error';
  }

  @override
  String get errorLoadingPreference => 'Erreur de chargement des préférences';

  @override
  String get errorLoadingSongs => 'Erreur lors du chargement des chansons';

  @override
  String get etherealTones => 'Tons éthérés';

  @override
  String get everyAlbumHasArtistAndAlbum =>
      'Chaque album comporte des balises d’artiste et d’album.';

  @override
  String get everySongIsRemovedFromYour =>
      'Chaque chanson est supprimée de votre bibliothèque. Les fichiers sur disque sont conservés ; analysez à nouveau vos dossiers pour les ajouter à nouveau.';

  @override
  String get exactMatch => 'Correspondance exacte';

  @override
  String get bestMatches => 'Meilleures correspondances';

  @override
  String get otherEditions => 'Autres éditions';

  @override
  String get otherPossibleMatches => 'Autres correspondances possibles';

  @override
  String get showBroaderResults => 'Afficher d’autres résultats';

  @override
  String get hideBroaderResults => 'Masquer les autres résultats';

  @override
  String get noConfidentMatch => 'Aucune correspondance exacte trouvée';

  @override
  String get excludeTinyClipsPreviewsAndAccidental =>
      'Exclure les petits clips, les aperçus et les restes accidentels';

  @override
  String get exclusiveDirectPcmIsActiveAnd =>
      'Le PCM direct exclusif est actif et contourne le mixeur Android au débit natif de la piste.';

  @override
  String get exclusiveUsbBitPerfectReEngaged =>
      'Réengagement exclusif USB bit-perfect.';

  @override
  String get exclusiveUsbDroppedToTheAndroid =>
      'Le USB exclusif a été ajouté au mélangeur Android. Bit-perfect est en pause.';

  @override
  String get exclusiveUsbIsActiveAndBypassing =>
      'Le USB exclusif est actif et contourne le mélangeur Android.';

  @override
  String get exclusiveUsbIsStillUnavailableCheck =>
      'L’exclusivité USB n’est toujours pas disponible. Vérifiez les diagnostics USB.';

  @override
  String get expanded => 'Développé';

  @override
  String get expandedHeaderArt => 'Illustration d’en-tête étendue';

  @override
  String get expectedAJsonObject => 'Attendu un objet JSON.';

  @override
  String get experimental => 'Expérimental';

  @override
  String get experimentalDownTunePlaybackBy432 =>
      'Expérimental — abaisse l’accord de la lecture de 440 à 432 Hz (rapport 432/440). Cela désactive la transmission directe bit-perfect et exécute le chemin DSP.';

  @override
  String get exportAsM3u => 'Exporter au format .m3u';

  @override
  String get exportAsM3u8 => 'Exporter au format .m3u8';

  @override
  String get exportCsv => 'Exporter CSV';

  @override
  String get exportCurrentPreset => 'Exporter le préréglage actuel';

  @override
  String get exportEqualizerPreset => 'Exporter le préréglage de l’égaliseur';

  @override
  String exportFailed(Object e) {
    return 'Échec de l’exportation : $e';
  }

  @override
  String get exportFormat => 'Format d’exportation';

  @override
  String get exportTxt => 'Exporter TXT';

  @override
  String exportedPresetTo(Object savePath) {
    return 'Préréglage exporté vers $savePath';
  }

  @override
  String exportedPresetTo2(Object fallbackPath) {
    return 'Préréglage exporté vers $fallbackPath';
  }

  @override
  String exportedSongsTo(Object arg1, Object arg2) {
    return 'Exportation des chansons $arg1 vers \"$arg2\".';
  }

  @override
  String get extendedVolume => 'Volume étendu';

  @override
  String get externalLabel => 'Externe';

  @override
  String get externalSongsCannotBeEdited =>
      'Les chansons externes ne peuvent pas être modifiées.';

  @override
  String get externalSongsCannotBeEdited2 =>
      'Les chansons externes ne peuvent pas être modifiées';

  @override
  String get extraCovers => 'Pochettes supplémentaires';

  @override
  String get failedToActivateFallback =>
      'Échec de l’activation de la solution de secours';

  @override
  String failedToAddToFavorites(Object arg1) {
    return 'Échec de l’ajout de \"$arg1\" aux favoris';
  }

  @override
  String failedToClearCache(Object e) {
    return 'Échec de la suppression du cache : $e';
  }

  @override
  String get failedToDeactivateFallback =>
      'Échec de la désactivation du secours';

  @override
  String failedToDownloadAlbumArt(int status) {
    return 'Échec du téléchargement de la pochette de l’album (HTTP $status).';
  }

  @override
  String failedToGetPersistedUris(String? error) {
    return 'Échec de l’obtention des URI persistants : $error';
  }

  @override
  String get failedToImportPresetFile =>
      'Échec de l’importation du fichier prédéfini.';

  @override
  String failedToOpenAllFilesAccess(Object e) {
    return 'Échec de l’ouverture des paramètres d’accès à tous les fichiers : $e';
  }

  @override
  String failedToOpenBatteryOptimizationSettings(Object e) {
    return 'Échec de l’ouverture des paramètres d’optimisation de la batterie : $e';
  }

  @override
  String failedToOpenFolderPicker(String? error) {
    return 'Échec de l’ouverture du sélecteur de dossier : $error';
  }

  @override
  String get failedToPersistFolderAccess =>
      'Échec de la persistance de l’accès au dossier';

  @override
  String failedToPersistPermission(String? error) {
    return 'Échec de la conservation de l’autorisation : $error';
  }

  @override
  String failedToReadBatteryOptimizationStatus(String? error) {
    return 'Échec de la lecture de l’état d’optimisation de la batterie : $error';
  }

  @override
  String failedToReleasePermission(String? error) {
    return 'Échec de la libération de l’autorisation : $error';
  }

  @override
  String failedToRemoveFolder(Object e) {
    return 'Échec de la suppression du dossier : $e';
  }

  @override
  String failedToRemoveSongs(Object e) {
    return 'Échec de la suppression des chansons : $e';
  }

  @override
  String failedToRequestBatteryOptimizationBypass(String? error) {
    return 'Échec de la demande de contournement d’optimisation de la batterie : $error';
  }

  @override
  String get failedToSave => 'Échec de l’enregistrement';

  @override
  String failedToSaveMetadata(Object e) {
    return 'Échec de l’enregistrement des métadonnées : $e';
  }

  @override
  String get failedToSaveMetadata2 =>
      'Échec de l’enregistrement des métadonnées.';

  @override
  String get failedToSaveTheRecapImage =>
      'Échec de l’enregistrement de l’image récapitulative dans votre galerie.';

  @override
  String get failedToSearchAlbumArtOnline =>
      'Échec de la recherche de pochettes d’album en ligne.';

  @override
  String get failedToStartStreaming => 'Échec du démarrage de la diffusion';

  @override
  String get failedToStopStreaming => 'Échec de l’arrêt de la diffusion';

  @override
  String get failedToWritePlaylistFile =>
      'Échec de l’écriture du fichier de liste de lecture';

  @override
  String get failedToWriteTagsToTheFile =>
      'Échec de l’écriture des balises dans le fichier.';

  @override
  String get faintHueShiftFromAlbumArt =>
      'Léger changement de teinte par rapport à la pochette de l’album.';

  @override
  String get fallback => 'Repli';

  @override
  String get fallbackAudio => 'Audio de secours';

  @override
  String get fallbackAudioActivated => 'Audio de secours activé';

  @override
  String get fallbackAudioDeactivated => 'Audio de secours désactivé';

  @override
  String get fallbackAudioWillBeUsedIf =>
      'L’audio de secours sera utilisé en cas de panne du périphérique UAC2';

  @override
  String get fastDirectTrackingImmediateResponse =>
      'Suivi direct rapide — réponse immédiate';

  @override
  String get fastIndexScrolling => 'Défilement rapide de l’index';

  @override
  String get favoriteAll => 'Favoris de tous';

  @override
  String get favoriteRemoval => 'Suppression des favoris';

  @override
  String get favoriteSongs => 'Chansons préférées';

  @override
  String get favorites => 'Favoris';

  @override
  String get serverIntegration => 'Intégration du serveur';

  @override
  String get syncFavorites => 'Synchroniser les favoris';

  @override
  String get syncFavoritesSubtitle =>
      'Gardez vos favoris synchronisés avec ce serveur. Désactivé par défaut.';

  @override
  String get reportPlayback => 'Signaler la lecture';

  @override
  String get reportPlaybackSubtitle =>
      'Partagez la lecture en cours et votre activité d\'écoute avec ce serveur. Désactivé par défaut.';

  @override
  String get fullRescan => 'Réanalyse complète';

  @override
  String get fullRescanSubtitle =>
      'Reconstruire l’inventaire de la bibliothèque de ce serveur';

  @override
  String get metadataEnrichment => 'Enrichissement des métadonnées';

  @override
  String get metadataEnrichmentSubtitle =>
      'Lire des préfixes de fichiers limités après le listage pour compléter les balises et les informations audio. Désactivé par défaut.';

  @override
  String get favoritesYouHaveNotRevisitedLately =>
      'Favoris que vous n’avez pas revisités récemment';

  @override
  String get feb => 'février';

  @override
  String get feedback => 'Commentaires';

  @override
  String get file => 'Fichier';

  @override
  String get fileInformation => 'Informations sur le fichier';

  @override
  String get fileIsNoLongerAvailable =>
      'Ce fichier n’est plus disponible. Il a peut-être été déplacé ou supprimé. Relancez l’analyse de la bibliothèque, puis réessayez.';

  @override
  String get filePath => 'Chemin du fichier';

  @override
  String files(Object done, Object total) {
    return 'Fichiers $done / $total';
  }

  @override
  String files2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '$count fichier',
    );
    return '$_temp0';
  }

  @override
  String filesChecked(Object arg1) {
    return 'Fichiers $arg1 vérifiés…';
  }

  @override
  String get filter => 'Filtrer';

  @override
  String get filterByFormat => 'FILTRER PAR FORMAT';

  @override
  String get filterFilesSizeLimitsAndPlaylist =>
      'Filtrer les fichiers, les limites de taille et les options d’importation de playlist';

  @override
  String get filterLogs => 'Filtrer les journaux…';

  @override
  String get filterNonMusicFilesFolders =>
      'Filtrer les fichiers et dossiers non musicaux';

  @override
  String get findAndCleanUpDuplicateSongs =>
      'Rechercher et nettoyer les chansons en double';

  @override
  String get findAndRemoveDuplicateSongs =>
      'Rechercher et supprimer les chansons en double';

  @override
  String get findSongsArtistsAlbumsFolders =>
      'Rechercher des chansons, des artistes, des albums, des dossiers…';

  @override
  String get fineTuneTheOverallGain => 'Affiner le gain global';

  @override
  String get finishingMetadataEnrichment =>
      'Fin de l’enrichissement des métadonnées…';

  @override
  String finishingMetadataForSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finalisation des métadonnées de $count titres…',
      one: 'Finalisation des métadonnées de $count titre…',
    );
    return '$_temp0';
  }

  @override
  String get finishingUp => 'Finir…';

  @override
  String get fix => 'Correction';

  @override
  String get fixMissingMetadata => 'Correction des métadonnées manquantes';

  @override
  String get fixedBands => '31 bandes fixes';

  @override
  String fixedCenterFrequenciesWithADb(Object arg1) {
    return 'Fréquences centrales fixes avec une gamme $arg1 dB. Appuyez pour interagir.';
  }

  @override
  String get flat => 'Plat';

  @override
  String get flatResponse => 'Réponse plate';

  @override
  String get flick => 'Flick';

  @override
  String get flickCanAttemptToPreferA =>
      'Flick peut tenter de préférer un codec spécifique ci-dessus, mais le succès dépend de votre appareil, de votre casque et de la version de Android. Le forçage du codec utilise une API système cachée et peut ne pas fonctionner sur les appareils non rootés.';

  @override
  String get flickCanReceivePlaybackHandoffsFrom =>
      'Flick peut recevoir des transferts de lecture depuis Latch (une autre application Moss). Les intentions de lecture contiennent uniquement les chemins/métadonnées des fichiers de chansons. Aucune donnée personnelle n’est échangée. L’intégration est entièrement locale.';

  @override
  String get flickChecksFlickPlayerSiteFor =>
      'Flick vérifie les mises à jour sur GitHub Releases chaque fois que vous êtes en ligne';

  @override
  String get flickIsBuiltAndMaintainedBy =>
      'Flick est construit et entretenu par une seule personne sans budget. Pas d’équipe, pas de financement, pas de publicité.';

  @override
  String get flickLogs => 'Journaux Flick';

  @override
  String get flickNoLongerHasPermissionToEditThisFile =>
      'Flick n’a plus l’autorisation de modifier ce fichier. Ajoutez à nouveau son dossier dans les réglages pour accorder l’accès en modification, puis réessayez.';

  @override
  String get flickPlayer => 'Lecteur Flick';

  @override
  String get flickPlayerDoesNotCollectStore =>
      'Flick Player ne nécessite aucun compte et ne collecte ni informations personnelles, ni analyses d’utilisation, ni rapports d’erreur, ni identifiants publicitaires. Nous ne vendons pas vos données et n’envoyons pas votre bibliothèque ni votre historique d’écoute à nos serveurs. Les intégrations facultatives envoient des données directement aux services que vous activez ; consultez les sections ci-dessous.';

  @override
  String get flickPreview => 'Aperçu Flick';

  @override
  String get flickReplay => 'Flick Replay';

  @override
  String get flickScansForPlayStoreUpdates =>
      'Flick recherche les mises à jour du Play Store chaque fois que vous êtes en ligne';

  @override
  String get flickWillAlwaysBeFreeDonations =>
      'Flick sera toujours gratuit. Les dons maintiennent le projet en vie sans paywalls ni abonnements.';

  @override
  String get flickWillForceYourChosenCodec =>
      'Flick forcera le codec choisi lors de la connexion';

  @override
  String get flickplayer => 'FlickPlayer';

  @override
  String get floatingIsland => 'Île flottante';

  @override
  String get floatingMiniPlayer => 'Mini-lecteur flottant';

  @override
  String get folder => 'Dossier';

  @override
  String get folderAccessLostReselect =>
      'L’accès au dossier a été perdu. Ajoutez à nouveau le dossier pour restaurer l’accès.';

  @override
  String get folderLimit => 'LIMITE DE DOSSIER';

  @override
  String get folderName => 'Nom du dossier';

  @override
  String folderOf(Object current, Object total) {
    return 'Dossier $current de $total';
  }

  @override
  String folderOf2(Object current, Object total) {
    return 'Dossier $current de $total';
  }

  @override
  String get folderSongCount => 'Nombre de chansons du dossier';

  @override
  String get folders => 'Dossiers';

  @override
  String folders2(Object arg1) {
    return 'Dossiers $arg1';
  }

  @override
  String get foldersScanningAndDuplicates => 'Dossiers, analyses et doublons';

  @override
  String get foldersShownPerPage => 'Dossiers affichés par page';

  @override
  String get fontScale => 'Échelle de police';

  @override
  String get footerLine => 'Ligne de pied de page';

  @override
  String get forceDop => 'Préférer DoP';

  @override
  String get forceDopAlwaysUseDsdOver =>
      'Préférer DoP — envoie le DSD sur une porteuse PCM vers un DAC USB';

  @override
  String get forcePcm => 'Convertir en PCM';

  @override
  String get forcePcmAlwaysConvertDsdTo =>
      'Convertir en PCM — convertit toujours le DSD en PCM pour la compatibilité et le DSP';

  @override
  String get format => 'Format';

  @override
  String get formatControlsAreDisabledTheEngine =>
      'Les contrôles de format sont désactivés. Le moteur utilise son format par défaut.';

  @override
  String get formatStrategy => 'Stratégie de format';

  @override
  String get formatStrategyAndCustomFormatControls =>
      'La stratégie de format et les contrôles de format personnalisés sont actifs.';

  @override
  String get formatStrategyIsDisabledInBit =>
      'La stratégie de formatage est désactivée en mode Bit-perfect (USB DAC) car une correspondance exacte de la fréquence d’échantillonnage est requise. Désactivez Bit-perfect (USB DAC) pour modifier les préférences de format.';

  @override
  String get formatStrategyIsUnavailableBecauseAudio =>
      'La stratégie de formatage n’est pas disponible car le format audio est désactivé dans les paramètres.';

  @override
  String foundOnline(Object arg1) {
    return 'Trouvé \"$arg1\" en ligne.';
  }

  @override
  String foundOnlineVariants(Object arg1) {
    return 'Found $arg1 online presets. Pick a variant.';
  }

  @override
  String frPkt(Object arg1) {
    return '$arg1 fr/pqt';
  }

  @override
  String get freeOpenSource => 'Gratuit et Open Source';

  @override
  String get freq => 'Fréq.';

  @override
  String get frequency => 'Fréquence';

  @override
  String get frequencyFocus => 'Mise au point de fréquence';

  @override
  String get freshAdditions => 'Nouveaux ajouts';

  @override
  String from(Object sourceLabel) {
    return 'De $sourceLabel';
  }

  @override
  String get fromSquareCornersToARounded =>
      'Des coins carrés à une barre arrondie';

  @override
  String get fullBleedAlbumArtWithThe =>
      'Pochette d’album pleine page avec le look cinématographique actuel.';

  @override
  String get fullLibrary => 'Bibliothèque complète';

  @override
  String get fullLibraryAccess => 'Accès complet à la bibliothèque';

  @override
  String get fullPlayer => 'Lecteur complet';

  @override
  String get fullScan => 'Analyse complète';

  @override
  String get fullSpectrum => 'Spectre complet';

  @override
  String get fullViewCardSize => 'Taille de la carte en vue complète';

  @override
  String get fullViewCardSize2 => 'Taille de la carte en vue complète';

  @override
  String get fullscreen => 'Plein écran';

  @override
  String get fundingNativeDsdDsfPlaybackDevelopment =>
      'Financement du développement de lecture native DSD/DSF — une fonctionnalité très demandée par les audiophiles.';

  @override
  String get fxOff => 'FX désactivé';

  @override
  String get fxOn => 'Effets activés';

  @override
  String get gain => 'Gain';

  @override
  String get gallery => 'Galerie';

  @override
  String get gapAboveNavigation => 'Espace au-dessus de la navigation';

  @override
  String get gaplessPlayback => 'Lecture sans interruption';

  @override
  String get gaplessViewModeAndAppearance =>
      'Lecture sans interruption, mode d’affichage et apparence';

  @override
  String gb(Object arg1) {
    return '$arg1 Go';
  }

  @override
  String get generatedFromYourListeningHabitsFavorites =>
      'Généré à partir de vos habitudes d’écoute, de vos favoris et des derniers ajouts.';

  @override
  String get genre => 'Genre';

  @override
  String get geometry => 'Géométrie';

  @override
  String get getTheLatestApkFromFlick =>
      'Obtenez le dernier APK sur flick-player.site';

  @override
  String get getYourApiCredentials =>
      'Obtenez vos informations d’identification API';

  @override
  String get github => 'GitHub';

  @override
  String get goToAlbum => 'Aller à l’album';

  @override
  String get goToArtist => 'Aller à l’artiste';

  @override
  String get goodAfternoon => 'Bon après-midi';

  @override
  String get goodEvening => 'Bonsoir';

  @override
  String get goodMorning => 'Bonjour';

  @override
  String get gotIt => 'Compris';

  @override
  String get grantBluetoothAccess => 'Accorder l’accès à Bluetooth';

  @override
  String get grantedScansReadEveryVolumeDirectly =>
      'Accordé : les analyses lisent directement chaque volume, y compris DSD/DSF/WavPack';

  @override
  String get graphic => 'Graphique';

  @override
  String get graphicEq => 'Égaliseur graphique';

  @override
  String get green => 'Vert';

  @override
  String get groupingByTitleArtistThisIs =>
      'Regroupement par titre et artiste — c’est généralement rapide.';

  @override
  String get groups => 'Groupes';

  @override
  String groupsToRemove(Object arg1, Object arg2) {
    return 'Groupes $arg1 • $arg2 à supprimer';
  }

  @override
  String groupsToRemove2(Object arg1, Object toRemove) {
    return 'Groupes $arg1 • $toRemove à supprimer';
  }

  @override
  String get growsFurtherIfLargerSystemText =>
      'S’agrandit davantage si un texte système plus grand a besoin d’espace';

  @override
  String hAgo(Object arg1) {
    return 'Il y a ${arg1}h';
  }

  @override
  String get hapticFeedback => 'Retour haptique';

  @override
  String get hardwareUsbDac => 'Matériel (USB DAC)';

  @override
  String get hardwareVolumeIsDetectedButWrites =>
      'Le volume matériel est détecté, mais les écritures restent bloquées pendant que la lecture directe en direct du USB est active.';

  @override
  String get hasArtwork => 'A des illustrations';

  @override
  String get havingMoreThan4ButtonsMay =>
      'Avoir plus de 4 boutons peut entraîner la compression des étiquettes de texte. Pensez à réduire l’espacement des boutons ci-dessous.';

  @override
  String get heavyRotation => 'Rotation lourde';

  @override
  String get held => 'En attente';

  @override
  String get help => 'Aide';

  @override
  String get helpManual => 'Aide et manuel';

  @override
  String get hiResDirect => 'Haute résolution directe';

  @override
  String get hidden => 'Masqué';

  @override
  String get hideLyrics => 'Masquer les paroles';

  @override
  String get hideNavigationButtonsAfterBeingIdle =>
      'Masquer les boutons de navigation après avoir été inactif';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get hideShortStingersRingtonesAndVoice =>
      'Masquer les courtes stingers, les sonneries et les fragments de voix';

  @override
  String get hideTheFloatingMiniPlayerPill =>
      'Masquer la pastille flottante du mini-lecteur';

  @override
  String get hideTheIndexRailAfterInactivity =>
      'Masquer le rail d’index après inactivité';

  @override
  String get hideVisualizer => 'Masquer le visualiseur';

  @override
  String get hideVisualizer2 => 'Masquer le visualiseur';

  @override
  String get high => 'Élevé';

  @override
  String get high120hz => 'Élevé (120 Hz)';

  @override
  String get highFrequenciesOnly => 'Hautes fréquences uniquement';

  @override
  String get highPass => 'Passe-haut';

  @override
  String get highQuality => 'Moteur haute qualité de Flick';

  @override
  String get highQualityEngine => 'Moteur haute qualité de Flick';

  @override
  String get highQualityWidelySupported => 'Efficace, largement pris en charge';

  @override
  String get highResolutionAptx => 'AptX haute résolution';

  @override
  String get highShelf => 'Etagère haute';

  @override
  String get highestBitrateUpTo990Kbps =>
      'Débit binaire le plus élevé (jusqu’à 990 kbps)';

  @override
  String get highestQuality => 'Fréquence maximale prise en charge';

  @override
  String get historyCleared => 'Historique effacé';

  @override
  String get holdASongToUnfavorite => 'Mettre une chanson en favoris';

  @override
  String get homeScreenSections => 'Sections de l’écran d’accueil';

  @override
  String get horizontalReach => 'Portée horizontale';

  @override
  String hourUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'heures',
      one: 'heure',
    );
    return '$_temp0';
  }

  @override
  String get howFarTheArcOpensFrom =>
      'Jusqu’où l’arc s’ouvre à partir du bord gauche';

  @override
  String get howFarTheArcOpensFromRight =>
      'Jusqu’où l’arc s’ouvre à partir du bord droit';

  @override
  String get howMuchSideCardsShrinkAway =>
      'Dans quelle mesure les cartes latérales s’éloignent du centre';

  @override
  String get howWeHandleYourData => 'Comment nous traitons vos données';

  @override
  String get howWideEachCardSpansAcross =>
      'Quelle est la largeur de chaque carte sur l’écran';

  @override
  String get httpBasicNeedsItRecoverableStored =>
      'Chiffré sur cet appareil ; utilisé pour la connexion HTTP Basic';

  @override
  String hz(Object rate) {
    return '$rate Hz';
  }

  @override
  String hz3(Object hz) {
    return '$hz Hz';
  }

  @override
  String get hz5 => 'Hz';

  @override
  String hz6(Object arg1) {
    return '$arg1 Hz';
  }

  @override
  String get hzTuning => '432 Réglage Hz';

  @override
  String get iconSize => 'Taille de l’icône';

  @override
  String identified(int count, Object note) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres identifiés',
      one: '$count titre identifié',
    );
    return '$_temp0$note.';
  }

  @override
  String get identifyAlbum => 'Identifier l’album';

  @override
  String get identifyAlbum2 => 'Identifier l’album';

  @override
  String get identifyAlbumsWithUnknownArtistOr =>
      'Identifiez les albums avec des balises d’artiste ou de titre inconnus';

  @override
  String get idle => 'Inactif';

  @override
  String get ifYouConnectYourLastFm =>
      'Si vous connectez Last.fm, l’application stocke votre nom d’utilisateur, clé API, secret partagé, clé de session et tout jeton de connexion en attente dans le stockage sécurisé. Votre mot de passe Last.fm n’est jamais stocké. Les données de lecture sont envoyées uniquement à Last.fm ; nous ne les recevons ni ne les traitons.';

  @override
  String get ignoreTracksUnder500Kb => 'Ignorer les pistes de moins de 500 Ko';

  @override
  String get ignoreTracksUnder60Seconds =>
      'Ignorer les pistes de moins de 60 secondes';

  @override
  String get immersive => 'Immersif';

  @override
  String get immersiveFullViewTimer => 'Minuterie immersive à vue complète';

  @override
  String importFailed(Object e) {
    return 'Échec de l’importation : $e';
  }

  @override
  String get importM3uM3u8 => 'Importer M3U/M3U8';

  @override
  String get importM3uM3u8Playlists =>
      'Importer des listes de lecture M3U/M3U8';

  @override
  String get importPresetFile => 'Importer un fichier prédéfini';

  @override
  String imported(Object arg1) {
    return '\"$arg1\" importé';
  }

  @override
  String get importedArtIsSavedInsideThe =>
      'Les illustrations importées sont enregistrées dans l’application et synchronisées avec chaque chanson de cet album.';

  @override
  String get importedArtIsSavedInsideThe2 =>
      'Les illustrations importées sont enregistrées dans l’application pour cette chanson uniquement.';

  @override
  String get importedPreset => 'Préréglage importé';

  @override
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText) {
    return '\"$arg1\" importé avec des chansons $arg2.$unmatchedText';
  }

  @override
  String get impulseResponse => 'Réponse impulsionnelle';

  @override
  String get inAppUpdates => 'Mises à jour intégrées à l’application';

  @override
  String inLabel(Object folder) {
    return 'dans $folder';
  }

  @override
  String inYourLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return '$_temp0 dans votre bibliothèque';
  }

  @override
  String get inactive => 'Inactif';

  @override
  String get incredibleOverAMonthOfDaily =>
      'Incroyable — plus d’un mois d’écoute quotidienne.';

  @override
  String get info2 => 'Infos';

  @override
  String get initializing => 'Initialisation…';

  @override
  String get inkCardWithTheReplaySignature =>
      'Carte à encre avec les accents de signature Replay';

  @override
  String get inputGain => 'Gain d’entrée';

  @override
  String get insertIntoTheCurrentQueueFallBackToResults =>
      'Insérer dans la file d’attente actuelle, revenir aux résultats';

  @override
  String get inst => 'Inst.';

  @override
  String get instructions => 'Mode d’emploi';

  @override
  String get instrumental => 'Instrumental';

  @override
  String get integrations => 'Intégrations';

  @override
  String get interactiveEq => 'Égaliseur interactif';

  @override
  String get interactiveTutorial => 'Tutoriel interactif';

  @override
  String get interfaceClaimed => 'Interface réclamée';

  @override
  String get interfaceLabel => 'Interface';

  @override
  String get invalidToken => 'Jeton invalide';

  @override
  String isOfflineRetainedSongsStillListed(Object folder) {
    return '$folder est hors ligne : les chansons conservées sont toujours répertoriées';
  }

  @override
  String get isochronousUsb => 'Moteur Bit-Perfect de Flick';

  @override
  String get itemSpacing => 'Espacement des éléments';

  @override
  String items(Object count) {
    return 'Articles $count';
  }

  @override
  String get jan => 'janvier';

  @override
  String get jellyfin => 'Jellyfin';

  @override
  String get jellyfinEmby => 'Jellyfin · Emby';

  @override
  String get jul => 'juillet';

  @override
  String get jumpBackIn => 'Revenir';

  @override
  String get jumpToTheFlickListingAnd =>
      'Accédez à la liste Flick et mettez à jour à partir de là';

  @override
  String get jun => 'juin';

  @override
  String get justAudioExoplayer => 'Standard (just_audio)';

  @override
  String get justAudioExoplayerDefault => 'Standard (just_audio, par défaut)';

  @override
  String get justNow => 'Tout à l’heure';

  @override
  String get karaokeEffect => 'Effet karaoké';

  @override
  String get karaokePreview => 'Aperçu du karaoké';

  @override
  String kb(Object arg1) {
    return '$arg1 Ko';
  }

  @override
  String get keepAll => 'Gardez tout';

  @override
  String get keepEditing => 'Continuer à modifier';

  @override
  String get keepItGoingOpenTomorrowTo =>
      'Continuez ainsi. Ouvert demain pour ajouter un autre jour.';

  @override
  String get keepListeningWithFlick => 'Continuez à écouter avec Flick';

  @override
  String get keepMiniPlayerAndNavVisible =>
      'Gardez le mini-lecteur et la navigation visibles';

  @override
  String get keepPlaybackPausedWhenADevice =>
      'Maintenir la lecture en pause lorsqu’un appareil se reconnecte';

  @override
  String get keepPlayingOnQuit => 'Continuer la lecture à la fermeture';

  @override
  String get keepRelativeLevelsInsideEachAlbum =>
      'Conservez les niveaux relatifs d’un album tout en réduisant les réglages de volume';

  @override
  String get keepTheSessionMovingOrHead =>
      'Poursuivez votre écoute ou revenez directement au lecteur.';

  @override
  String get keepYourReplay => 'Conservez votre Replay.';

  @override
  String keeping(Object type, Object br) {
    return 'Conservation • $type • $br';
  }

  @override
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount) {
    return 'Conserver $keptCount de $arg1 • $removeCount à supprimer';
  }

  @override
  String get keepingThisVersion => 'Conserver cette version';

  @override
  String get keepsBitPerfectAudioAliveIn =>
      'Maintient l’audio bit-perfect en arrière-plan';

  @override
  String get keepsSoftwareVolumeAndDspActive =>
      'Maintient le volume logiciel et le DSP actifs sur le chemin partagé DAP.';

  @override
  String get keptInSecureStorageToRe =>
      'Conservé dans un stockage sécurisé pour vous reconnecter lorsque le jeton expire';

  @override
  String keptWillBeRemoved(Object keptCount, Object removeCount) {
    return '$keptCount conservé • $removeCount sera supprimé';
  }

  @override
  String khz(Object arg1) {
    return '${arg1}kHz';
  }

  @override
  String khz2(Object arg1) {
    return '$arg1 kHz';
  }

  @override
  String khzBit(Object arg1, Object arg2) {
    return '${arg1}kHz/${arg2}bit';
  }

  @override
  String khzBit2(Object arg1, Object arg2) {
    return '${arg1}kHz/${arg2}bit';
  }

  @override
  String khzBitCh(Object arg1, Object arg2, Object arg3) {
    return '${arg1}kHz / ${arg2}bit / ${arg3}ch';
  }

  @override
  String get koFi => 'Ko-fi';

  @override
  String get label => 'Étiquette';

  @override
  String get labelOrganization => 'Étiquette / Organisation';

  @override
  String get landscape => 'Paysage';

  @override
  String get landscapeLayoutReset => 'Disposition paysage réinitialisée';

  @override
  String get language => 'Langue';

  @override
  String get languageSectionDescription =>
      'Choisissez la langue utilisée dans l’application.';

  @override
  String get languageSystemDefault => 'Langue du système';

  @override
  String get languageChoose => 'Choisir une langue';

  @override
  String get languageAvailable => 'Langues disponibles';

  @override
  String get languageSearchHint => 'Rechercher une langue';

  @override
  String get languageNoMatches => 'Aucune langue trouvée';

  @override
  String get languageSaveFailed =>
      'Impossible d’enregistrer le choix de langue. Réessayez.';

  @override
  String languageSystemDefaultDescription(String language) {
    return 'Suit la langue de l’appareil : $language';
  }

  @override
  String get lastFm => 'Last.fm';

  @override
  String get lastFmConfiguration => 'Configuration Last.fm';

  @override
  String get lastFmConnected => 'Last.fm Connecté';

  @override
  String get lastFmConnected2 => 'Last.fm connecté !';

  @override
  String get lastFmListenbrainzScrobbling => 'Last.fm & ListenBrainz scrobling';

  @override
  String get lastFmScrobbling => 'Last.fm Scrobble';

  @override
  String get lastPick => 'Dernier choix';

  @override
  String get lastUpdated => 'Dernière mise à jour';

  @override
  String get lastWeek => 'La semaine dernière';

  @override
  String get lateNightSessions => 'Séances de fin de soirée';

  @override
  String get latestArrivalsFromYourLibrary =>
      'Derniers arrivages de votre bibliothèque';

  @override
  String get latestUpdate => 'Dernière mise à jour';

  @override
  String get layered => 'En couches';

  @override
  String get layoutMode => 'Mode Mise en page';

  @override
  String get layoutModeSizingAndQuickActions =>
      'Mode de mise en page, dimensionnement et actions rapides';

  @override
  String get layoutPreviewSongTitle => 'Ville de minuit';

  @override
  String get ldac330Kbps => 'LDAC 330 kbps';

  @override
  String get ldac660Kbps => 'LDAC 660 kbps';

  @override
  String get ldac990Kbps => 'LDAC 990 kbps';

  @override
  String get ldacAdaptive => 'LDAC adaptatif';

  @override
  String get ldacBitsPerSample => 'Bits LDAC par échantillon';

  @override
  String get leLsbLittleEndianSubslotLsb =>
      'LE-LSB — sous-emplacement petit-boutiste, LSB en premier';

  @override
  String get leMsbLittleEndianSubslotMsb =>
      'LE-MSB — sous-emplacement petit-boutiste, MSB en premier';

  @override
  String get leaveEmptyToKeepTheCurrent =>
      'Laissez vide pour conserver les informations d’identification actuelles';

  @override
  String get left => 'Gauche';

  @override
  String get leftBottom => 'Gauche (en bas)';

  @override
  String get leftBottomButton => 'Bouton gauche (en bas)';

  @override
  String get leftTop => 'Gauche (en haut)';

  @override
  String get leftTopButton => 'Bouton gauche (haut)';

  @override
  String get length => 'Longueur :';

  @override
  String get lengthOfTheOverlap => 'Longueur du chevauchement';

  @override
  String lengthS(Object arg1) {
    return 'Longueur ${arg1}s';
  }

  @override
  String get letAndroidChooseTheBestCodec =>
      'Laissez Android choisir le meilleur codec';

  @override
  String get letAndroidChooseTheOutputDevice =>
      'Laissez Android choisir le périphérique de sortie';

  @override
  String get letAndroidNegotiateTheCodecAutomatically =>
      'Laissez Android négocier automatiquement le codec';

  @override
  String get letOboePickTheBestApi =>
      'Laissez Oboe choisir la meilleure API. AAudio d’abord, puis solution de secours OpenSL ES.';

  @override
  String get letTheSystemDecideBestBattery =>
      'Laissez le système décider — meilleure durée de vie de la batterie';

  @override
  String get letsFlickScanYourEntireLibrary =>
      'Permet à Flick d’analyser directement l’intégralité de votre bibliothèque, y compris les fichiers DSD/DSF/WavPack que certains appareils cachent dans l’index multimédia du système';

  @override
  String get level => 'Niveau';

  @override
  String get libraryEmptied => 'Bibliothèque vidée';

  @override
  String get libraryGlanceCard => 'Carte d’aperçu de la bibliothèque';

  @override
  String get libraryLabel => 'Bibliothèque';

  @override
  String get licenses => 'Licences';

  @override
  String get light => 'Clair';

  @override
  String likedSongs(Object arg1) {
    return '$arg1 a aimé les chansons';
  }

  @override
  String get likedSongsLiveHere => 'Chansons aimées en direct ici';

  @override
  String get likesAndReplaysBlendedTogether => 'Likes et replays mélangés';

  @override
  String get limit => 'Limite';

  @override
  String get limitPositiveGainSoTheLevel =>
      'Limiter le gain positif afin que le niveau ne dépasse jamais la pleine échelle';

  @override
  String get limiter => 'Limiteur';

  @override
  String get limiterOff => 'Limiteur désactivé';

  @override
  String get limiterOn => 'Limiteur activé';

  @override
  String get line => 'Ligne';

  @override
  String lineOf(Object arg1, Object arg2) {
    return 'Ligne $arg1 de $arg2';
  }

  @override
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  ) {
    return 'Ligne $arg1 de $arg2 · Mots $captured/$segmentCount';
  }

  @override
  String get lineThickness => 'Épaisseur de la ligne';

  @override
  String get lineThicknessDescription =>
      'Réglez l’épaisseur de la ligne de progression.';

  @override
  String get linear => 'Linéaire';

  @override
  String get lines => 'Lignes';

  @override
  String lines2(Object arg1) {
    return 'Lignes $arg1';
  }

  @override
  String get linkReady => 'Lien prêt';

  @override
  String linkedToThisSong(Object arg1) {
    return 'Lié \"$arg1\" à cette chanson.';
  }

  @override
  String get list => 'Liste';

  @override
  String get listAvailableLocalAudioOutputDevices =>
      'Liste des périphériques de sortie audio locaux disponibles';

  @override
  String get listenbrainz => 'ÉcouterBrainz';

  @override
  String get listenbrainzConnected => 'ListenBrainz connecté';

  @override
  String get listenbrainzConnected2 => 'ListenBrainz connecté !';

  @override
  String get listeningHours => 'Heures d’écoute';

  @override
  String listeningToByOnFlick(Object arg1, Object arg2) {
    return 'Ecoute de $arg1 par $arg2 sur Flick';
  }

  @override
  String get littleEndianSubslotLsbFirstBits =>
      'Sous-emplacement Little-Endian, premiers bits LSB';

  @override
  String get littleEndianSubslotMsbFirstBits =>
      'Sous-emplacement Little-Endian, premiers bits MSB';

  @override
  String get livePreview => 'Aperçu en direct';

  @override
  String get livingOrnament => 'Ornement vivant';

  @override
  String get loadAJsonOrTxtPreset => 'Charger un préréglage JSON ou TXT';

  @override
  String get loadAnImpulseResponseForRoom =>
      'Chargez une réponse impulsionnelle pour la réverbération de la pièce, le crossfeed, l’enceinte ou la correction.';

  @override
  String get loadIr => 'Charger IR';

  @override
  String loadedIr(Object displayName) {
    return 'IR chargé : $displayName';
  }

  @override
  String get loadingArtwork => 'Chargement de l’illustration';

  @override
  String get loadingArtwork2 => 'Chargement de l’illustration…';

  @override
  String get loadingFavoritesRecentSessionsGenerated =>
      'Chargement des favoris, des sessions récentes, des mix générés et des playlists.';

  @override
  String get loadingPatchNotes => 'Chargement des notes de mise à jour...';

  @override
  String get loadingReplay => 'Chargement du bilan d’écoute';

  @override
  String get loadingSession => 'Chargement de la session...';

  @override
  String get localData => 'Données locales';

  @override
  String get locked => 'Verrouillé';

  @override
  String get logFrequencyControl => 'Contrôle de fréquence log';

  @override
  String get logs => 'Journaux';

  @override
  String get logsCopied => 'Journaux copiés';

  @override
  String get longPress => 'Appui long';

  @override
  String get longSongTitles => 'Titres de chansons longues';

  @override
  String get look => 'Regardez';

  @override
  String get lookingForTheLatestFlickRelease =>
      'Vous recherchez dès maintenant la dernière version du Flick';

  @override
  String get lookingForTheLatestPlayStore =>
      'Vous recherchez actuellement la dernière mise à jour du Play Store';

  @override
  String get lossless => ' Sans perte';

  @override
  String get losslessQualityPreservedDuringConversion =>
      'Données sans perte conservées pendant la conversion';

  @override
  String get low => 'Faible';

  @override
  String get lowAndHighFrequenciesScoopedMids =>
      'Basses et hautes fréquences, médiums creusés';

  @override
  String get lowFrequenciesOnly => 'Basses fréquences uniquement';

  @override
  String get lowLatencyGoodQuality => 'Faible latence, débit efficace';

  @override
  String get lowLatencyMode => 'Mode faible latence';

  @override
  String get lowPass => 'Passe-bas';

  @override
  String get lowShelf => 'Etagère basse';

  @override
  String get lrclib => 'LRCLib';

  @override
  String get lyricsPlus => 'LyricsPlus';

  @override
  String get searchingOtherLyricsSources => 'Recherche dans d\'autres sources…';

  @override
  String get lyric => 'Paroles';

  @override
  String get lyrics => 'Paroles';

  @override
  String get lyricsPreview => 'Aperçu des paroles';

  @override
  String lyricsSavedFromSource(String source) {
    return 'Paroles enregistrées depuis $source.';
  }

  @override
  String lyricsSourceUnavailable(String source) {
    return 'Impossible de joindre $source. Réessayez ou choisissez une autre source.';
  }

  @override
  String lyricsSourceRateLimited(String source) {
    return 'Limite atteinte pour $source. Réessayez plus tard ou choisissez une autre source.';
  }

  @override
  String get betterLyrics => 'Better Lyrics';

  @override
  String get kugou => 'KuGou';

  @override
  String get qqMusic => 'QQ Music';

  @override
  String get betterLyricsKeyRequired =>
      'Ce titre n’est pas en cache sur Better Lyrics et nécessite une clé API. Choisissez une autre source.';

  @override
  String get lyricsExported => 'Paroles enregistrées.';

  @override
  String get lyricsEmbedded => 'Paroles intégrées au fichier audio.';

  @override
  String get lyricsEmbeddedButCouldNotVerify =>
      'Paroles intégrées, mais impossible de les vérifier.';

  @override
  String get couldNotEmbedLyrics =>
      'Impossible d’intégrer les paroles à ce fichier.';

  @override
  String get thisSongCannotStoreEmbeddedLyrics =>
      'Cette chanson ne peut pas stocker de paroles intégrées. Enregistrez plutôt un fichier .lrc.';

  @override
  String get embedLyrics => 'Intégrer les paroles';

  @override
  String get embedTimingsWarning =>
      'Ce format de fichier ne peut pas conserver les horodatages des paroles. Intégrer les paroles sans horodatage ?';

  @override
  String get embedWithoutTimings => 'Intégrer sans horodatage';

  @override
  String get saveLyricsFile => 'Enregistrer le fichier de paroles';

  @override
  String get tryAnotherSource => 'Essayer une autre source';

  @override
  String get romanizeLyrics => 'Romaniser les paroles';

  @override
  String get showRomanizationUnderKoreanAnd =>
      'Affiche la lecture sous les paroles en coréen, japonais et chinois.';

  @override
  String get lyricsSavingBehavior =>
      'Comportement d’enregistrement des paroles';

  @override
  String get lyricsSyncHelp => 'Aide sur la synchronisation des paroles';

  @override
  String get lyricsSyncStudio => 'Studio de synchronisation des paroles';

  @override
  String get lyricsText => 'Texte des paroles';

  @override
  String m(Object arg1) {
    return '${arg1}m';
  }

  @override
  String m2(Object arg1) {
    return '${arg1}m';
  }

  @override
  String mAgo(Object arg1) {
    return '${arg1}m il y a';
  }

  @override
  String get madeForYou => 'Fait pour vous';

  @override
  String get makeup => 'Maquillage';

  @override
  String get manual => 'Manuel';

  @override
  String get manualOrder => 'Commande manuelle';

  @override
  String get manualQueue => 'File d’attente manuelle';

  @override
  String get manufacturer => 'Fabricant';

  @override
  String get mar => 'mars';

  @override
  String get masterBypassed => 'Maître contourné';

  @override
  String get matchAudioFilename => 'Faire correspondre le nom du fichier audio';

  @override
  String matchByArtistAlbumAndTrack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '$count fichier',
    );
    return 'Identifier $_temp0 selon l’artiste, l’album et la durée';
  }

  @override
  String get matchEqToYourHeadphoneModel =>
      'Faites correspondre l’égaliseur à votre modèle de casque';

  @override
  String get matchNavigation => 'Navigation des matchs';

  @override
  String get matches => 'Correspondances';

  @override
  String maxB(Object arg1) {
    return 'Max $arg1 B';
  }

  @override
  String get maximumAudioQuality => 'Débit LDAC le plus élevé (990 kbps)';

  @override
  String get maximumSmoothnessUsesMoreBattery =>
      'Douceur maximale — utilise plus de batterie';

  @override
  String get may => 'Mai';

  @override
  String get may42026 => '4 décembre 2026';

  @override
  String get mayStopInTheBackgroundOn =>
      'Peut s’arrêter en arrière-plan sur certains appareils';

  @override
  String mb(Object arg1) {
    return '$arg1 Mo';
  }

  @override
  String get media => 'Médias';

  @override
  String get medium => 'Moyen';

  @override
  String get menu => 'Menu';

  @override
  String get metadata => 'Métadonnées';

  @override
  String get multiArtistSupport => 'Prise en charge de plusieurs artistes';

  @override
  String get artistGrouping => 'Regroupement des artistes';

  @override
  String get recognizeMultipleArtists => 'Reconnaître plusieurs artistes';

  @override
  String get recognizeMultipleArtistsSubtitle =>
      'Regrouper les collaborations sous chaque artiste crédité. Vos fichiers et tags restent inchangés.';

  @override
  String get artistSeparators => 'Séparateurs d’artistes';

  @override
  String get artistSeparatorsSubtitle =>
      'Choisissez les séparateurs qui divisent une mention en plusieurs artistes.';

  @override
  String get separatorSemicolon => 'Point-virgule (;)';

  @override
  String get separatorComma => 'Virgule (,)';

  @override
  String get separatorFeaturing => 'Featuring (feat. / ft.)';

  @override
  String get separatorAmpersand => 'Esperluette (&)';

  @override
  String get separatorSlash => 'Barre oblique (/)';

  @override
  String get separatorPlus => 'Plus (+)';

  @override
  String get customSeparators => 'Séparateurs personnalisés';

  @override
  String get customSeparatorsSubtitle =>
      'Séparateurs supplémentaires, un par entrée.';

  @override
  String get addCustomSeparator => 'Ajouter un séparateur personnalisé';

  @override
  String get customSeparatorHint => 'Saisir un séparateur';

  @override
  String get noCustomSeparators => 'Aucun séparateur personnalisé';

  @override
  String get artistNameExceptions => 'Exceptions de noms d’artistes';

  @override
  String get artistNameExceptionsSubtitle =>
      'Noms contenant un séparateur qui doivent rester entiers.';

  @override
  String get addArtistNameException => 'Ajouter un nom d’artiste';

  @override
  String get artistNameExceptionHint => 'ex. Tyler, The Creator';

  @override
  String get noArtistNameExceptions => 'Aucune exception';

  @override
  String get multiArtistLibraryOnly =>
      'Ces réglages changent uniquement le regroupement de votre bibliothèque. Les fichiers audio ne sont pas modifiés.';

  @override
  String get resetMultiArtistSettings => 'Réinitialiser par défaut';

  @override
  String get resetMultiArtistSettingsSubtitle =>
      'Rétablir le regroupement par point-virgule et effacer les séparateurs et exceptions personnalisés.';

  @override
  String get resetMultiArtistSettingsMessage =>
      'Cela réinitialise uniquement les préférences de regroupement. Votre bibliothèque et vos fichiers audio ne sont pas modifiés.';

  @override
  String get metropolitan => 'Métropolitain';

  @override
  String mhz(Object arg1) {
    return '$arg1 MHz';
  }

  @override
  String get mid => 'Milieu';

  @override
  String get midFrequenciesOnly => 'Fréquences moyennes uniquement';

  @override
  String get midnightCityDreams => 'Rêves de minuit dans la ville';

  @override
  String get midnightDreams => 'Rêves de minuit';

  @override
  String get milestone => 'Jalon';

  @override
  String get milestones => 'Jalons';

  @override
  String min(Object arg1) {
    return '$arg1 min';
  }

  @override
  String get miniPlayer => 'Mini-lecteur';

  @override
  String get miniPlayerAppearance => 'Apparence du mini-lecteur';

  @override
  String get miniPlayerDefaultsRestored =>
      'Paramètres par défaut du mini-lecteur restaurés';

  @override
  String get miniPlayerHeight => 'Hauteur du mini-lecteur';

  @override
  String get miniPlayerLayout => 'Disposition du mini-lecteur';

  @override
  String get minimal => 'Minimale';

  @override
  String get minimize => 'Réduire';

  @override
  String get minimserverServiioKodi => 'MinimServer · Serviio · Kodi';

  @override
  String get mirrored => 'En miroir';

  @override
  String get mitLicenseCopyrightC2026Flick =>
      '\nLicence MIT\n\nCopyright (c) 2026 Flick Player Contributors\n\nIl est accordé, gratuitement, à toute personne obtenant une copie de ce logiciel et des fichiers de documentation associés (le « Logiciel »), le droit d’utiliser le Logiciel sans restriction, notamment les droits de l’utiliser, le copier, le modifier, le fusionner, le publier, le distribuer, le concéder sous licence et/ou en vendre des copies, et d’autoriser les personnes auxquelles le Logiciel est fourni à le faire, sous réserve de la condition suivante :\n\nLa mention de copyright ci-dessus et la présente autorisation doivent être incluses dans toutes les copies ou parties substantielles du Logiciel.\n\nLE LOGICIEL EST FOURNI « EN L’ÉTAT », SANS GARANTIE D’AUCUNE SORTE, EXPRESSE OU IMPLICITE, NOTAMMENT SANS GARANTIE DE QUALITÉ MARCHANDE, D’ADÉQUATION À UN USAGE PARTICULIER OU D’ABSENCE DE CONTREFAÇON. LES AUTEURS OU TITULAIRES DU COPYRIGHT NE SAURAIENT ÊTRE TENUS RESPONSABLES D’AUCUNE RÉCLAMATION, D’AUCUN DOMMAGE OU D’AUCUNE AUTRE RESPONSABILITÉ, QUE CE SOIT DANS LE CADRE D’UN CONTRAT, D’UN DÉLIT OU AUTRE, RÉSULTANT DU LOGICIEL, DE SON UTILISATION OU DE TOUTE AUTRE OPÉRATION LE CONCERNANT.\n';

  @override
  String get mix => 'Mélanger';

  @override
  String mix2(Object arg1) {
    return 'Mélanger $arg1';
  }

  @override
  String get mixer => 'Mélangeur';

  @override
  String get mixerManagement => 'Gestion du mixeur';

  @override
  String moAgo(Object arg1) {
    return '$arg1 il y a plusieurs mois';
  }

  @override
  String get mod => 'Mod';

  @override
  String get moderate => 'Modéré';

  @override
  String get mono => 'Mono';

  @override
  String get monthly => 'Mensuel';

  @override
  String get more => 'Plus';

  @override
  String more2(Object arg1, Object arg2) {
    return '$arg1 + $arg2 plus';
  }

  @override
  String get moreActions => 'Plus d’actions';

  @override
  String get moreArtists => 'Plus d’artistes';

  @override
  String get moreArtists2 => 'Plus d’artistes';

  @override
  String get moreExportOptions => 'Plus d’options d’exportation';

  @override
  String moreFrom(Object arg1) {
    return 'Plus de $arg1';
  }

  @override
  String get moreFromArtist => 'Plus de l’artiste';

  @override
  String get moreFromArtist2 => 'Plus de l’artiste';

  @override
  String moreTo(Object arg1, Object arg2) {
    return '$arg1 plus à $arg2';
  }

  @override
  String moreToUnlock(Object remaining, Object unit) {
    return '$remaining plus $unit à débloquer.';
  }

  @override
  String get mossEcosystem => 'Écosystème de mousse';

  @override
  String get mostDlnaServersNeedNoPassword =>
      'La plupart des serveurs DLNA n’ont pas besoin de mot de passe';

  @override
  String get mostPlayed => 'Les plus écoutés';

  @override
  String mostReplayed(Object arg1) {
    return 'Les plus réécoutés · $arg1';
  }

  @override
  String get motionArtInBitPerfect => 'Motion Art en Bit-Perfect';

  @override
  String get motionArtIsReplacedWhileBit =>
      'La pochette animée est remplacée lorsque la sortie bit-perfect est active';

  @override
  String get motionArtPlaysDuringBitPerfect =>
      'Afficher la pochette animée pendant la lecture bit-perfect (peut interrompre le son sur certains baladeurs)';

  @override
  String get motionArtRefreshed => 'Pochette animée actualisée';

  @override
  String get moveEveryStampedLyricForwardOr =>
      'Déplacez chaque parole tamponnée vers l’avant ou vers l’arrière ensemble.';

  @override
  String get movement => 'Mouvement';

  @override
  String ms(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms2(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms3(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms4(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms5(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String get multiFilterBands => 'Bandes multi-filtres';

  @override
  String musicFolders(Object arg1) {
    return 'Dossiers de musique $arg1';
  }

  @override
  String get mute => 'Muet';

  @override
  String my(Object arg1) {
    return 'Mon $arg1';
  }

  @override
  String nDb(Object arg1, Object arg2) {
    return '$arg1%\n$arg2 dB';
  }

  @override
  String get nameAZ => 'Nom (A-Z)';

  @override
  String narrow(Object amount) {
    return '$amount% étroit';
  }

  @override
  String get nativeDsd => 'DSD natif';

  @override
  String get nativeDsdExperimental => 'Préférer le DSD natif';

  @override
  String get nativeDsdExperimentalMayBeBuggy =>
      'Préférer le DSD natif — envoie le DSD brut à un DAC compatible ; revient à DoP ou PCM s\'il n\'est pas disponible';

  @override
  String get nativeFlickPresetFormat => 'Format prédéfini natif Flick';

  @override
  String get naturalEqualizerFeelResponsiveYetSmooth =>
      'Sensation d’égalisation naturelle – réactive mais fluide';

  @override
  String get natureAmbient => 'Ambiance nature';

  @override
  String get navidromeAirsonicGonic => 'Navidrome · Airsonic · Gonic';

  @override
  String get navigationAppearance => 'Apparence de navigation';

  @override
  String get navigationBar => 'Barre de navigation';

  @override
  String get navigationDefaultsRestored => 'Paramètres de navigation restaurés';

  @override
  String get needsMetadata => 'Nécessite des métadonnées';

  @override
  String negotiated(Object arg1) {
    return 'Négocié : $arg1';
  }

  @override
  String get neonLimeWithSignalOrangeReplay =>
      'Citron vert fluo avec accents Replay orange vif';

  @override
  String get neonNights => 'Nuits Néon';

  @override
  String get neonPulse => 'Impulsion Néon';

  @override
  String get neonSkyline => 'Horizon au néon';

  @override
  String get network => 'Réseau';

  @override
  String get networkSources => 'Sources réseau';

  @override
  String neutral(Object amount) {
    return '$amount% neutre';
  }

  @override
  String get neverSynced => 'Jamais synchronisé';

  @override
  String get newLabel => 'Nouveau';

  @override
  String get next => 'Suivant';

  @override
  String get nextSong => 'Titre suivant';

  @override
  String get nextSong2 => 'Titre suivant';

  @override
  String nextToGo(Object arg1, Object remaining, Object unit) {
    return 'Suivant : $arg1 — $remaining $unit à emporter';
  }

  @override
  String get nextcloudOwncloudSabredav => 'Nextcloud · ownCloud · SabreDAV';

  @override
  String get night => 'Nuit';

  @override
  String get no => 'Non';

  @override
  String get noAchievementsYetKeepListening =>
      'Aucune réalisation pour l’instant — continuez à écouter';

  @override
  String get noAlbumDataYet => 'Aucune donnée d’album pour l’instant';

  @override
  String get noAlbumsFound => 'Aucun album trouvé';

  @override
  String get noAppleMusicReleaseFoundTry =>
      'Aucune version Apple Music trouvée. Essayez de modifier le nom de l’artiste ou de l’album et effectuez une nouvelle recherche.';

  @override
  String get noArtistsFound => 'Aucun artiste trouvé';

  @override
  String noArtistsMatch(Object _searchQuery) {
    return 'Aucun artiste ne correspond à \"$_searchQuery\"';
  }

  @override
  String get noAudioWasFoundIfThis =>
      'Aucun son n’a été trouvé. Si ce dossier contient de la musique, il se peut qu’un fichier .nomedia la cache ou que Android ne l’ait pas encore indexé. Essayez d’activer l’analyse approfondie ou supprimez tout fichier .nomedia et effectuez une nouvelle analyse.';

  @override
  String get noCastingDevicesFoundMakeSure =>
      'Aucun appareil de diffusion trouvé. Assurez-vous que votre téléphone et le récepteur sont sur le même réseau.';

  @override
  String get noCategoriesSelected => 'Aucune catégorie sélectionnée';

  @override
  String get noChangelogNotesForThisVersion =>
      'Aucune note du journal des modifications pour cette version pour le moment.';

  @override
  String get noCustomAlbumArtIsSet =>
      'Aucune pochette d’album personnalisée n’est encore définie.';

  @override
  String get noCustomPresetsYet =>
      'Aucun préréglage personnalisé pour l’instant.';

  @override
  String get noDuplicatesFound => 'Aucun doublon trouvé';

  @override
  String get noFavoritesYet => 'Pas encore de favoris';

  @override
  String get noFeaturedTrackYet => 'Aucune piste en vedette pour l’instant';

  @override
  String get noFiltersFoundInPresetFile =>
      'Aucun filtre trouvé dans le fichier prédéfini.';

  @override
  String get noFoldersAdded => 'Aucun dossier ajouté';

  @override
  String get noHistoryYet => 'Pas encore d’historique';

  @override
  String get noInternetConnectionPleaseCheckYour =>
      'Pas de connexion Internet. Veuillez vérifier votre réseau et réessayer.';

  @override
  String get noLibraryFilesForThisAlbum =>
      'Aucun fichier de bibliothèque n’a été trouvé pour cet album.';

  @override
  String get noLogsYet => 'Aucun journal pour l’instant.';

  @override
  String get noLyricsFoundOnlineForThis =>
      'Aucune parole trouvée en ligne pour cette chanson.';

  @override
  String get noLyricsYet => 'Pas encore de paroles';

  @override
  String get noMatchFound => 'Aucune correspondance trouvée';

  @override
  String get noMatches => 'Aucune correspondance.';

  @override
  String noMatchesFor(Object _query) {
    return 'Aucune correspondance pour \"$_query\"';
  }

  @override
  String get noMatchesFound => 'Aucune correspondance trouvée';

  @override
  String get noMatchesTryFewerWordsOr =>
      'Aucune correspondance. Essayez moins de mots ou effectuez une recherche en ligne.';

  @override
  String get noMusicYet => 'Aucun titre pour le moment';

  @override
  String get noNewAdditionsYet => 'Aucun nouvel ajout pour l’instant';

  @override
  String get noNewUpdateFound => 'Aucune nouvelle mise à jour trouvée.';

  @override
  String get noOnlineArtworkFound => 'Aucune illustration en ligne trouvée';

  @override
  String get noOutputDevicesAvailable =>
      'Aucun périphérique de sortie disponible.';

  @override
  String get noPatchNotesAvailableYet =>
      'Aucune note de mise à jour disponible pour l’instant.';

  @override
  String get noPlaybackYet => 'Pas encore de lecture';

  @override
  String get noPlaylistsYet => 'Aucune liste de lecture pour l’instant';

  @override
  String get noPlaylistsYet2 => 'Aucune liste de lecture pour l’instant';

  @override
  String get noPlaylistsYetNcreateOneIn =>
      'Aucune liste de lecture pour l’instant.\nCréez-en une dans l’onglet Playlists.';

  @override
  String get noRankingDataYet => 'Aucune donnée de classement pour l’instant';

  @override
  String noResultsFor(Object query) {
    return 'Aucun résultat pour \"$query\"';
  }

  @override
  String noResultsFoundFor(Object query) {
    return 'Aucun résultat trouvé pour \"$query\".';
  }

  @override
  String get noRipData => 'Aucune donnée d’extraction';

  @override
  String get noScanResultsYet => 'Aucun résultat d’analyse pour l’instant';

  @override
  String get noServerPlaylistsFound => 'Aucune playlist de serveur trouvée';

  @override
  String get noServersConnected => 'Aucun serveur connecté';

  @override
  String get noSongsFound => 'Aucun titre trouvé';

  @override
  String get noSongsInThisPlaylist => 'Aucune chanson dans cette playlist';

  @override
  String get noUpcomingQueueItemsYet =>
      'Aucun élément de file d’attente à venir pour l’instant.';

  @override
  String get noUpdateAvailable => 'Aucune mise à jour disponible';

  @override
  String get noUrbData => 'Aucune donnée URB';

  @override
  String get noUsbAudioDevicesFound => 'Aucun périphérique audio USB trouvé';

  @override
  String get noWordTimingYetAutoFill =>
      'Pas encore de timing de mot. Le remplissage automatique répartit les mots uniformément comme point de départ – ou capturez-les en mode Word Sync.';

  @override
  String get nocturnal => 'Nocturne';

  @override
  String get none => 'Aucun';

  @override
  String get normalizeEachTrackToMatchLoudness =>
      'Gardez une sonorité perçue plus régulière entre les morceaux et réduisez les réglages de volume';

  @override
  String get notAnAlacFile => 'Il ne s’agit pas d’un fichier ALAC';

  @override
  String get notAvailableInBitPerfectMode =>
      'Non disponible en mode bit-perfect';

  @override
  String get notGrantedEnableSoScansCover =>
      'Non accordé — activer pour que les analyses couvrent les fichiers DSD/DSF/WavPack que l’index système peut ignorer';

  @override
  String get notHeld => 'Non retenu';

  @override
  String get notRecommendedForNormalUsageDsd =>
      'Non recommandé pour une utilisation normale. La lecture du DSD est instable et peut provoquer des problèmes audio.';

  @override
  String get notRegistered => 'Non inscrit';

  @override
  String get notSet => 'Non défini';

  @override
  String get notStampedYet => 'Pas encore tamponné';

  @override
  String get notVerified => 'Non vérifié';

  @override
  String get notch => 'Encoche';

  @override
  String get notchDepth => 'Profondeur d’encoche';

  @override
  String get noticeableTintingFromAlbumArt =>
      'Teinte visible sur la pochette de l’album.';

  @override
  String get nov => 'novembre';

  @override
  String get now => 'Maintenant';

  @override
  String get nowPlaying => 'Lecture en cours';

  @override
  String get nowPlaying2 => 'Lecture en cours';

  @override
  String get numberOnArt => 'Numéro sur l’Art';

  @override
  String get oceanWaves => 'Vagues océaniques';

  @override
  String get oct => 'octobre';

  @override
  String get off => 'Désactivé';

  @override
  String get offCropsToFillTheSquare =>
      'Hors cultures pour remplir le carré ; on étire l’illustration d’un bord à l’autre';

  @override
  String get offline => 'Hors ligne';

  @override
  String get onAndroidTheStandardJustAudio =>
      'Sur Android, Standard (just_audio) applique désormais des équivalents natifs pour l’égalisation, la dynamique, la balance et les effets spatiaux sur les appareils pris en charge. Le Moteur haute qualité de Flick fournit toujours la version la plus exacte de ces commandes, donc certains résultats sur Android sont approximatifs.';

  @override
  String get onRepeat => 'En répétition';

  @override
  String get onboardingBrowseBody =>
      'Faites glisser votre doigt entre les onglets pour explorer\nChansons, artistes, albums et\nListes de lecture. Trier et rechercher\ntoute votre collection.';

  @override
  String get onboardingBrowseTitle => 'Parcourir\nVotre musique';

  @override
  String get onboardingLibraryBody =>
      'Trouvez la musique automatiquement\ndans la bibliothèque de l’appareil, ou\nchoisissez les dossiers à analyser.\nVous pouvez modifier cela plus tard.';

  @override
  String get onboardingLibraryTitle => 'Construisez votre\nBibliothèque';

  @override
  String get onboardingPlaybackBody =>
      'Touchez un titre pour ouvrir le lecteur :\nforme d’onde et progression,\négaliseur, paroles et\nanimations de la pochette.';

  @override
  String get onboardingPlaybackTitle => 'Riche\nLecture';

  @override
  String get onboardingReadyBody =>
      'Découvrez les commandes avec un guide\nou explorez à votre rythme.\nLa lecture ne démarre jamais toute seule.';

  @override
  String get onboardingReadyTitle => 'À Votre\nRythme';

  @override
  String get onboardingWelcomeBody =>
      'Un lecteur musical rapide et agréable\npour votre bibliothèque locale.\nSans publicité ni suivi. Juste de la musique.';

  @override
  String get onboardingWelcomeTitle => 'Bienvenue dans\nFlick';

  @override
  String get onlineArtistAlbumInformation =>
      'Informations en ligne sur l’artiste et l’album';

  @override
  String get onlyLibraryEntriesAreRemovedYour =>
      'Seules les entrées de la bibliothèque sont supprimées — vos fichiers audio restent sur le disque.';

  @override
  String get onlyReReadFilesThatAre =>
      'Relisez uniquement les fichiers nouveaux ou modifiés.';

  @override
  String get open => 'Ouvrir';

  @override
  String get openAndroidSettings => 'Ouvrez les paramètres du Android';

  @override
  String get openBluetoothCodecSettings =>
      'Ouvrez les paramètres du codec Bluetooth';

  @override
  String get openFullNotes => 'Ouvrir les notes complètes';

  @override
  String get openInAppleMusic => 'Ouvrir dans Apple Music';

  @override
  String get openInPlayStore => 'Ouvrir dans le Play Store';

  @override
  String get openLibrary => 'Bibliothèque ouverte';

  @override
  String get openListenbrainzOrgSettings => 'Ouvrez Listenbrainz.org/settings';

  @override
  String get openManual => 'Ouvrir le manuel';

  @override
  String get openPlayer => 'Ouvrir le lecteur';

  @override
  String get openReleaseNotes => 'Ouvrir les notes de version';

  @override
  String get openSourceLicenses => 'Licences open source';

  @override
  String get openThePlayStoreToInstall =>
      'Ouvrez le Play Store pour installer la dernière version de Flick';

  @override
  String get openedFromLocker => 'Ouvert depuis Latch';

  @override
  String get openslEs => 'OpenSL ES';

  @override
  String get openslEsLegacy => 'OpenSL ES (hérité)';

  @override
  String get orRemoveAllUsingRecommendedPicks =>
      'Ou supprimez tout en utilisant les choix recommandés';

  @override
  String get orbital => 'Orbitale';

  @override
  String get orbitHeaderBoundaryBody =>
      'Les cartes Orbit et la trajectoire peuvent passer derrière le titre Votre bibliothèque et la barre de recherche. Elles restent dans l’écran Chansons et sont découpées à ses bords.';

  @override
  String get orbitHeaderBoundaryTitle =>
      'Orbit passe derrière l’en-tête de la bibliothèque';

  @override
  String get orbitLandscapeHint =>
      'Utilisé lorsque la fenêtre de l’application est plus large que haute.';

  @override
  String get orbitLayoutProfile => 'Profil de disposition';

  @override
  String get orbitLeftSide => 'Côté gauche';

  @override
  String get orbitPortraitHint =>
      'Utilisé lorsque la fenêtre de l’application est plus haute que large.';

  @override
  String get orbitPreviewHide => 'Masquer l’aperçu';

  @override
  String get orbitPreviewHint =>
      'Balayez pour parcourir. Rien n’est lu, mis en file d’attente ou ajouté à vos favoris.';

  @override
  String get orbitPreviewShow => 'Afficher l’aperçu';

  @override
  String get orbitRightSide => 'Côté droit';

  @override
  String get orbitSharedVisuals => 'Visuels partagés';

  @override
  String get orbitSide => 'Côté d’Orbit';

  @override
  String get orbitSideHint => 'Vers quel bord l’arc de l’orbite s’ouvre';

  @override
  String get otherPlaylists => 'Autres listes de lecture';

  @override
  String get ourRustPoweredEngineCleanerSound =>
      'Moteur basé sur Rust avec prise en charge du DSP et du fondu enchaîné. Adapté à une écoute quotidienne avec effets.';

  @override
  String get outlineTheMiniPlayer =>
      'Afficher un contour autour du mini-lecteur';

  @override
  String get output => 'Sortie';

  @override
  String get outputDevice => 'Périphérique de sortie';

  @override
  String get outputMode => 'Mode de sortie';

  @override
  String get outputRate => 'Taux de sortie';

  @override
  String get overlapTheEndOfATrack =>
      'Superposer la fin d’une piste avec la suivante';

  @override
  String get overlayPermissionIsRequiredToShow =>
      'Une autorisation de superposition est requise pour afficher le lecteur flottant';

  @override
  String get overviewMetricsChooseUpTo3 =>
      'Aperçu des métriques · choisissez jusqu’à 3';

  @override
  String get paired => 'Jumelé';

  @override
  String get parametric => 'Paramétrique';

  @override
  String parametricBandsWithIndependentFrequency(Object arg1) {
    return 'Bandes paramétriques $arg1 avec fréquence, gain et mise en forme Q indépendants. Appuyez pour interagir.';
  }

  @override
  String get parametricEq => 'Égaliseur paramétrique';

  @override
  String get passthrough => 'Transmission directe';

  @override
  String get password => 'Mot de passe';

  @override
  String get pasteOrTypeTheSongLyrics =>
      'Collez ou tapez les paroles de la chanson ici – une ligne par ligne';

  @override
  String get pasteYourListenbrainzToken => 'Collez votre jeton ListenBrainz';

  @override
  String get patchNotes => 'Notes de mise à jour';

  @override
  String get pause => 'Pause';

  @override
  String get pauseOnBluetoothConnect => 'Pause sur Bluetooth Connect';

  @override
  String get pauseOnDisconnect => 'Pause à la déconnexion';

  @override
  String get pauseOnUsbDacAttach => 'Pause sur USB DAC Attacher';

  @override
  String get pauseOnUsbDacDetach => 'Pause sur USB DAC Détacher';

  @override
  String get pcmFrames => 'Trames PCM';

  @override
  String get peakHour => 'Heure de pointe';

  @override
  String get peaking => 'Point culminant';

  @override
  String get permission => 'Autorisation';

  @override
  String get personalPlaylist => 'Liste de lecture personnelle';

  @override
  String get phoneAndHeadsetVolumeAreIndependent =>
      'Le volume du téléphone et du casque est indépendant';

  @override
  String get phoneAndHeadsetVolumeAreLinked =>
      'Les volumes du téléphone et du casque sont liés';

  @override
  String get photoFraming => 'Encadrement photo';

  @override
  String get pickALineWithLyrics => 'Choisissez une ligne avec des paroles';

  @override
  String get pickALyricLineIn =>
      '1. Choisissez une ligne de paroles dans Lignes, puis passez à Outils.\n2. Appuyez sur Play et appuyez sur le gros bouton « Tap Word » pendant que vous entendez chaque mot – le premier tapotement tamponne également la ligne.\n3. Appuyez sur un fragment de mot pour le déplacer, le resynchroniser ou l’effacer.\n4. Les lignes avec chaque mot estampillé sont enregistrées avec un timing karaoké par mot.';

  @override
  String get pickAgain => 'Choisissez à nouveau';

  @override
  String get pickImage => 'Choisir une image';

  @override
  String get pickUpExactlyWhereYourLast =>
      'Reprenez exactement là où vos dernières séances se sont arrêtées.';

  @override
  String get pinchApartNarrowerHigherQNpinch =>
      'Pincement = plus étroit (Q plus élevé)\nPincer ensemble = plus large (Q inférieur)';

  @override
  String get pitch => 'Hauteur';

  @override
  String pitchSemitones(int semitones) {
    String _temp0 = intl.Intl.pluralLogic(
      semitones,
      locale: localeName,
      other: '$semitones demi-tons',
      one: '$semitones demi-ton',
    );
    return '$_temp0';
  }

  @override
  String get pixelatedLightestOnMemory => 'Pixelisé — le plus léger en mémoire';

  @override
  String get plain => 'Plaine';

  @override
  String get plainText => 'Texte brut';

  @override
  String get play => 'Lire';

  @override
  String get playAFewSongsAndThis =>
      'Écoutez quelques titres pour retrouver ici des mix, des artistes et des raccourcis.';

  @override
  String get playAFewTracksTodayTo =>
      'Écoutez quelques titres aujourd’hui pour créer votre récapitulatif quotidien.';

  @override
  String get playARandomLibrarySongWhen =>
      'Lire un titre au hasard dans la bibliothèque à la fin de la file d’attente';

  @override
  String get playAgain => 'Réécouter';

  @override
  String get playAtTheRecordedLevel =>
      'Conservez le niveau sonore enregistré sans ajustement';

  @override
  String get playBadges => 'Badges d’écoute';

  @override
  String get playCategoriesInRandomOrderTracks =>
      'Lire les catégories dans un ordre aléatoire, les pistes dans l’ordre';

  @override
  String get playInOrder => 'Lire dans l’ordre';

  @override
  String get playNext => 'Lire ensuite';

  @override
  String get playStoreUpdatesUseGooglePlay =>
      'Les mises à jour du Play Store utilisent l’API de mise à jour Google Play In-App (régie par les politiques de confidentialité de Google). Les notes de mise à jour sont récupérées à partir de l’API des versions GitHub sans envoyer de données personnelles.';

  @override
  String get playback => 'Lecture';

  @override
  String get playbackCacheLimit => 'Limite du cache de lecture';

  @override
  String playbackCacheLimit2(Object arg1) {
    return 'Limite du cache de lecture : $arg1';
  }

  @override
  String get playbackCacheUnlimited => 'Cache de lecture illimité';

  @override
  String get playbackContinuesWhenABluetoothDevice =>
      'La lecture continue lorsqu’un appareil Bluetooth se connecte';

  @override
  String get playbackContinuesWhenAUsbDac =>
      'La lecture continue lorsqu’un USB DAC est branché';

  @override
  String get playbackContinuesWhenAUsbDac2 =>
      'La lecture continue lorsqu’un USB DAC est débranché';

  @override
  String get playbackContinuesWhenAudioOutput =>
      'La lecture continue lorsque la sortie audio se déconnecte';

  @override
  String get playbackContinuesWhenTheAppIs =>
      'La lecture continue lorsque l’application est supprimée';

  @override
  String get playbackDesynced => 'Lecture désynchronisée';

  @override
  String get playbackDisplay => 'Lecture et affichage';

  @override
  String get playbackEngine => 'Moteur de lecture';

  @override
  String get playbackIsUsingAndroidManagedOutput =>
      'La lecture utilise la sortie gérée par Android et peut être rééchantillonnée.';

  @override
  String get playbackIsUsingTheStandardAndroid =>
      'La lecture utilise le chemin de sortie standard Android.';

  @override
  String get playbackModeWillUpdateAfterThe =>
      'Le ​​mode de lecture sera mis à jour après le prochain itinéraire ou l’actualisation de la lecture.';

  @override
  String get playbackPath => 'Chemin de lecture';

  @override
  String get playbackPausesWhenABluetoothAudio =>
      'La lecture s’interrompt lorsqu’un périphérique audio Bluetooth se connecte';

  @override
  String get playbackPausesWhenAUsbDac =>
      'La lecture s’interrompt lorsqu’un USB DAC est branché';

  @override
  String get playbackPausesWhenAUsbDac2 =>
      'La lecture s’interrompt lorsqu’un USB DAC est physiquement débranché';

  @override
  String get playbackPausesWhenBluetoothOrHeadphones =>
      'La lecture s’interrompt lorsque le Bluetooth ou le casque se déconnecte';

  @override
  String get playbackPausesWhileNotificationSoundsPlay =>
      'La lecture s’interrompt pendant la lecture des sons de notification';

  @override
  String get playbackResumesWhenADeviceReconnects =>
      'La lecture reprend lorsqu’un appareil se reconnecte dans les 30 secondes';

  @override
  String get playbackSpeed => 'Vitesse de lecture';

  @override
  String get playbackStopsWhenTheAppIs =>
      'La lecture s’arrête lorsque l’application est glissée';

  @override
  String played(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres écoutés',
      one: '$count titre écouté',
    );
    return '$_temp0';
  }

  @override
  String get artworkSide => 'Côté de la pochette';

  @override
  String get lyricsPlacement => 'Les paroles remplacent';

  @override
  String get lyricsOnAlbumArt => 'La pochette';

  @override
  String get lyricsOnSongInfo => 'Les informations';

  @override
  String get playerPaneLeft => 'Gauche';

  @override
  String get playerPaneRight => 'Droite';

  @override
  String get playerLayout => 'Disposition du lecteur';

  @override
  String get playerMenuAddToPlaylist => 'Ajouter à la liste de lecture';

  @override
  String get playerMenuAddToQueue => 'Ajouter à la file d’attente';

  @override
  String get playerMenuEditMetadata => 'Modifier les métadonnées';

  @override
  String get playerMenuRefreshAlbumArt => 'Actualiser la pochette animée';

  @override
  String get playerMenuSetAlbumArt => 'Définir la pochette de l’album';

  @override
  String get playerMenuShare => 'Partager';

  @override
  String get playerMenuSleepTimer => 'Minuterie de mise en veille';

  @override
  String playlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listes de lecture',
      one: '$count liste de lecture',
    );
    return '$_temp0';
  }

  @override
  String get playlist2 => 'Liste de lecture';

  @override
  String get playlistCoverRemoved =>
      'Pochette de la liste de lecture supprimée';

  @override
  String get playlistCoverUpdated =>
      'Pochette de la liste de lecture mise à jour';

  @override
  String playlistCreated(Object arg1) {
    return 'Playlist \"$arg1\" créée';
  }

  @override
  String get playlistExportAndroidOnly =>
      'L’exportation de playlist est actuellement prise en charge sur Android uniquement.';

  @override
  String get playlistImportAndroidOnly =>
      'L’importation de playlist est actuellement prise en charge sur Android uniquement.';

  @override
  String get playlistName => 'Nom de la liste de lecture';

  @override
  String get playlistNotFound => 'Liste de lecture introuvable';

  @override
  String playlistRenamed(Object arg1) {
    return 'Liste de lecture renommée \"$arg1\"';
  }

  @override
  String get playlists => 'Listes de lecture';

  @override
  String plays(Object arg1) {
    return '$arg1 écoutes';
  }

  @override
  String plays2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes',
      one: '1 écoute',
    );
    return '$_temp0';
  }

  @override
  String get playsInRotation => 'écoutes dans votre sélection';

  @override
  String get pleaseEnterAPlaylistName => 'Veuillez saisir un nom de playlist';

  @override
  String get pleaseEnterYourListenbrainzUserToken =>
      'Veuillez saisir votre jeton utilisateur ListenBrainz.';

  @override
  String get portrait => 'Portrait';

  @override
  String get portraitLayoutReset => 'Disposition portrait réinitialisée';

  @override
  String posterPreviewPlays(Object arg1, Object arg2) {
    return 'Aperçu de l’affiche $arg1. $arg2 écoutes.';
  }

  @override
  String get preAmp => 'Préampli';

  @override
  String get preamp => 'Préamplification';

  @override
  String get preferences => 'Préférences';

  @override
  String get preloadAudioData => 'Précharger les données audio';

  @override
  String get preloadLibraryAudio => 'Précharger l’audio de la bibliothèque';

  @override
  String get preloadingAudio => 'Préchargement audio';

  @override
  String preloadingAudio2(Object arg1, Object arg2) {
    return 'Préchargement audio $arg1/$arg2';
  }

  @override
  String get preloadingAudio3 => 'Préchargement audio';

  @override
  String get preparing => 'Préparation…';

  @override
  String get presence => 'Présence';

  @override
  String preset(Object activePresetName) {
    return 'Préréglage : $activePresetName';
  }

  @override
  String get presetFileIsEmpty => 'Le fichier de préréglage est vide.';

  @override
  String get presetImportedWithAdjustments =>
      'Préréglage importé avec ajustements';

  @override
  String get presetName => 'Nom du préréglage';

  @override
  String get presets => 'Préréglages';

  @override
  String get pressBackAgainToExit => 'Appuyez à nouveau pour quitter';

  @override
  String get preventClipping => 'Empêcher l’écrêtage';

  @override
  String get preview => 'Aperçu';

  @override
  String get previewUse => 'Aperçu et utilisation';

  @override
  String get previousSong => 'Titre précédent';

  @override
  String get previousSong2 => 'Titre précédent';

  @override
  String get prewarming => 'Préchauffage';

  @override
  String get prioritiseConnectionStability =>
      'Prioriser la stabilité de la connexion';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get processingLive => 'Traitement en direct';

  @override
  String get product => 'Produit';

  @override
  String get productId => 'ID produit';

  @override
  String get progress => 'Progrès';

  @override
  String get progressBar => 'Barre de progression';

  @override
  String get protocol => 'Protocole';

  @override
  String get pulledFromYourLateSessionPlays =>
      'Extrait de vos lectures de fin de session';

  @override
  String get purple => 'Violet';

  @override
  String get queue => 'File d’attente';

  @override
  String queue2(Object count) {
    return 'File d’attente $count';
  }

  @override
  String get queueIsEmpty => 'La file d’attente est vide';

  @override
  String queued(Object arg1) {
    return 'En file d’attente \"$arg1\"';
  }

  @override
  String queuedSongs(Object arg1) {
    return 'Chansons $arg1 en file d’attente';
  }

  @override
  String queuedSongs3(Object arg1) {
    return 'Chansons $arg1 en file d’attente';
  }

  @override
  String get quickAccess => 'Accès rapide';

  @override
  String get quickActions => 'Actions rapides';

  @override
  String get quickOrFullReIndexOf =>
      'Réindexation rapide ou complète de tous les dossiers';

  @override
  String get quickScan => 'Analyse rapide';

  @override
  String get random => 'Aléatoire';

  @override
  String get rate => 'Tarif';

  @override
  String get rating => 'Note';

  @override
  String get ratio => 'Rapport';

  @override
  String get rawDsdStreamToDacRequires =>
      'Flux brut DSD vers DAC. Nécessite la prise en charge matérielle ENCODING_DSD ; sinon, il revient automatiquement à DoP ou PCM.';

  @override
  String get rawPcm => '→ Brut PCM';

  @override
  String get reReadMetadataForEveryFile =>
      'Relisez les métadonnées pour chaque fichier. Ralentissez; à utiliser lorsque les balises semblent obsolètes.';

  @override
  String get readMode => 'Mode lecture';

  @override
  String get readingTheCoverColors => 'Analyse des couleurs de la pochette…';

  @override
  String readyToRemoveSongKeepingIn(int count, Object kept) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return 'Prêt à retirer $_temp0 — total conservé : $kept.';
  }

  @override
  String recapSavedAs(Object format) {
    return 'Récapitulatif enregistré sous $format';
  }

  @override
  String recentPicksOnHand(Object arg1) {
    return 'Sélections récentes $arg1 disponibles';
  }

  @override
  String get recentlyAdded => 'Ajouts récents';

  @override
  String get recentlyAddedTracksWaitingForMore =>
      'Pistes récemment ajoutées en attente de plus de temps de lecture.';

  @override
  String get recentlyPlayed => 'Écoutés récemment';

  @override
  String get recommended => 'Recommandé';

  @override
  String get recommendedOnly => 'Recommandé uniquement';

  @override
  String get reconnectAttempts => 'Tentatives de reconnexion';

  @override
  String get reconnectNow => 'Reconnectez-vous maintenant';

  @override
  String get reconnectToTheInternetToScan =>
      'Reconnectez-vous à Internet pour rechercher des mises à jour';

  @override
  String get reconnectToWiFiOrMobile =>
      'Reconnectez-vous au Wi-Fi ou aux données mobiles pour que le Flick puisse scanner à nouveau';

  @override
  String get reconnectionFailed => 'Échec de la reconnexion';

  @override
  String get reconnectionSuccessful => 'Reconnexion réussie';

  @override
  String get recorded => 'Enregistré';

  @override
  String get refreshAppleMusic => 'Actualiser Apple Music';

  @override
  String get refreshDevices => 'Actualiser les appareils';

  @override
  String get refreshDevices2 => 'Actualiser les appareils';

  @override
  String get refreshOutputs => 'Actualiser les sorties';

  @override
  String get refreshRate => 'Taux de rafraîchissement';

  @override
  String get refreshingAppleMusicData =>
      'Actualisation des données Apple Music';

  @override
  String get registeredNotClaimed => 'Enregistré, non réclamé';

  @override
  String get reinitializingPlayback => 'Réinitialisation de la lecture…';

  @override
  String get release => 'Relâchement';

  @override
  String get remove => 'Retirer';

  @override
  String get removeAll => 'Supprimer tout';

  @override
  String get removeAllSongs => 'Supprimer toutes les chansons ?';

  @override
  String get removeAllSongs2 => 'Supprimer toutes les chansons';

  @override
  String get removeAllWithBestPicks =>
      'Tout supprimer avec les meilleurs choix ?';

  @override
  String removeAndAllOfItsSongs(Object arg1) {
    return 'Supprimer « $arg1 » et toutes ses chansons de votre bibliothèque ? Les fichiers sur le disque ne sont pas supprimés.';
  }

  @override
  String get removeCustomArt => 'Supprimer l’art personnalisé';

  @override
  String get removeCover => 'Retirer le couvercle';

  @override
  String get removeDuplicates => 'Supprimer les doublons';

  @override
  String removeDuplicates2(Object toRemove) {
    return 'Supprimer les doublons $toRemove ?';
  }

  @override
  String removeDuplicates3(Object toRemove) {
    return 'Supprimer les doublons $toRemove';
  }

  @override
  String get removeFolder => 'Supprimer le dossier ?';

  @override
  String get removeFromFavorites => 'Supprimer des favoris';

  @override
  String get removeFromFavorites2 => 'Supprimer des favoris';

  @override
  String get removeFromLibrary => 'Supprimer de la bibliothèque';

  @override
  String get removeFromPlaylist => 'Supprimer de la liste de lecture';

  @override
  String get removeSelected => 'Supprimer la sélection';

  @override
  String get removeServer => 'Supprimer le serveur ?';

  @override
  String get removeServer2 => 'Supprimer le serveur';

  @override
  String get removeTheDatabaseEntriesOrDelete =>
      'Supprimez les entrées de la base de données ou supprimez les fichiers de votre appareil. Cela ne peut pas être annulé.';

  @override
  String get removeTheDatabaseEntryOrDelete =>
      'Supprimez l’entrée de la base de données ou supprimez le fichier de votre appareil. Cela ne peut pas être annulé.';

  @override
  String get removeTheseSongsFromYourLibrary =>
      'Supprimez ces chansons de votre bibliothèque. Les fichiers sur votre appareil ne seront pas affectés.';

  @override
  String get removeThisSongFromYourLibrary =>
      'Supprimez cette chanson de votre bibliothèque. Le fichier sur votre appareil ne sera pas affecté.';

  @override
  String removedCustomAlbumArtFor(Object arg1) {
    return 'Suppression de la pochette d’album personnalisée pour \"$arg1\".';
  }

  @override
  String removedCustomAlbumArtFor2(Object arg1) {
    return 'Suppression de la pochette d’album personnalisée pour \"$arg1\".';
  }

  @override
  String removedDuplicatesKept(Object arg1, Object arg2) {
    return 'Suppression des doublons $arg1 – conservation de $arg2.';
  }

  @override
  String removedFromFavorites(Object arg1) {
    return 'Suppression de \"$arg1\" des favoris';
  }

  @override
  String removedFromFavorites2(Object arg1) {
    return '$arg1 supprimé des favoris';
  }

  @override
  String get removedFromFavorites3 => 'Supprimé des favoris';

  @override
  String removedFromLibrary(Object arg1) {
    return 'Suppression de \"$arg1\" de la bibliothèque';
  }

  @override
  String removedSongsFromFavorites(Object arg1) {
    return 'Chansons $arg1 supprimées des favoris';
  }

  @override
  String removedSongsFromLibrary(Object arg1) {
    return 'Chansons $arg1 supprimées de la bibliothèque';
  }

  @override
  String get removing => 'Suppression…';

  @override
  String get removingDuplicates => 'Suppression des doublons…';

  @override
  String get rename => 'Renommer';

  @override
  String get renamePreset => 'Renommer le préréglage';

  @override
  String repeat(Object arg1) {
    return 'Répéter : $arg1';
  }

  @override
  String get repeatMode => 'Mode répétition';

  @override
  String get repeatRewind => 'Répéter le rembobinage';

  @override
  String get replaceAlbumNameWithAVerified =>
      'Remplace le nom de l’album par une capsule bit-perfect lorsque la sortie bit-perfect est active';

  @override
  String get replay => 'Bilan d’écoute';

  @override
  String get replayCouldnTLoad => 'Impossible de charger le bilan d’écoute.';

  @override
  String get replayStudio => 'Replay Studio';

  @override
  String get replayTheTutorialAndFeatureGuide =>
      'Rejouez le didacticiel et le guide des fonctionnalités';

  @override
  String get replaygain => 'ReplayGain';

  @override
  String get replaygainScan => 'Analyse ReplayGain';

  @override
  String get reportedOutputRate => 'Taux de sortie signalé';

  @override
  String get requestedOutputRate => 'Débit de sortie demandé';

  @override
  String get requiredToDetectDevicesCodecsAnd =>
      'Requis pour détecter les appareils, les codecs et les niveaux de batterie';

  @override
  String get resampler => 'Rééchantillonneur';

  @override
  String get rescanLibrary => 'Analyser à nouveau la bibliothèque';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get resetArtwork => 'Réinitialiser la pochette';

  @override
  String get resetArtworkDescription =>
      'Rechercher à nouveau les pochettes dans les fichiers de cet album ? Les pochettes détectées automatiquement seront remplacées par celles des fichiers ; les pochettes personnalisées seront conservées.';

  @override
  String resetArtworkFor(Object arg1) {
    return 'Réinitialiser la pochette de « $arg1 ».';
  }

  @override
  String resetArtworkFor2(Object arg1) {
    return 'Réinitialiser la pochette de « $arg1 ».';
  }

  @override
  String get resetCardDesign => 'Réinitialiser la conception de la carte';

  @override
  String get resetDeclinedUsbDacs => 'Réinitialiser les DAC USB refusés';

  @override
  String get resetDynamics => 'Réinitialiser la dynamique';

  @override
  String get resetFx => 'Réinitialiser les effets';

  @override
  String get resetMiniPlayerToDefaults =>
      'Réinitialiser le mini-lecteur aux paramètres par défaut';

  @override
  String get resetNavigationToDefaults =>
      'Réinitialiser la navigation aux paramètres par défaut';

  @override
  String get resetPreferences => 'Réinitialiser les préférences';

  @override
  String get resetStreakData => 'Réinitialiser les données de séquence ?';

  @override
  String get resetStreakData2 => 'Réinitialiser les données de séquence';

  @override
  String get resetTo0Db => 'Réinitialisation à 0 dB';

  @override
  String get resetToDefaults => 'Réinitialiser les paramètres par défaut';

  @override
  String get adaptivePlayerLayoutSizeHint =>
      '100 % correspond à la taille recommandée pour votre écran.';

  @override
  String get resetAllPlayerLayoutsDescription =>
      'Rétablit les tailles et les positions recommandées pour votre écran dans les deux modes et orientations du lecteur. Vos réglages de disposition personnalisés seront supprimés.';

  @override
  String get playerLayoutsReset =>
      'Dispositions du lecteur réinitialisées aux valeurs par défaut';

  @override
  String get resolution => 'Résolution';

  @override
  String get resonance => 'Résonance';

  @override
  String get restart => 'Redémarrer';

  @override
  String get restartRequired => 'Redémarrage requis';

  @override
  String get restartTheAppToApplyPlayback =>
      'Redémarrez l’application pour appliquer les modifications de lecture.';

  @override
  String get restartYourDeviceToApplyOutput =>
      'Redémarrez votre appareil pour appliquer les modifications du format de sortie.';

  @override
  String get restartingFlick => 'Redémarrage du Flick';

  @override
  String get restoreDefaultProgressBarSize =>
      'Rétablit la taille par défaut du style de barre de progression sélectionné.';

  @override
  String get restoreThisProfilesOrbitLayout =>
      'Rétablir la disposition Orbit d’origine de ce profil';

  @override
  String results(Object arg1) {
    return 'Résultats ($arg1)';
  }

  @override
  String get resumeAFamiliarFavoriteOrShuffle =>
      'Réécoutez un favori ou lancez un mix en mode aléatoire à partir de votre historique d’écoute.';

  @override
  String get resumeOnReconnect => 'Reprise à la reconnexion';

  @override
  String get retakePhoto => 'Reprendre la photo';

  @override
  String get retroFuture => 'Futur rétro';

  @override
  String get retry => 'Réessayer';

  @override
  String get reviewBeforeYouClean => 'Vérifiez avant de nettoyer';

  @override
  String get right => 'C’est vrai';

  @override
  String get rightBottom => 'Droite (en bas)';

  @override
  String get rightBottomButton => 'Bouton droit (en bas)';

  @override
  String get rightTop => 'Droite (en haut)';

  @override
  String get rightTopButton => 'Bouton droit (haut)';

  @override
  String get ripSource => 'Source d’extraction';

  @override
  String get root => 'Racine';

  @override
  String get rotationSeek => 'Déplacement dans le morceau par rotation';

  @override
  String get roundedAlbumArtCardWithA =>
      'Carte de pochette d’album arrondie avec un fond de pochette d’album flou.';

  @override
  String get route => 'Itinéraire';

  @override
  String get routesBluetoothThroughTheHiRes =>
      'Achemine le Bluetooth via le Moteur haute qualité de Flick (haute résolution)';

  @override
  String get routesBluetoothThroughTheRustEngine =>
      'Achemine le Bluetooth via le Moteur haute qualité de Flick';

  @override
  String get runAnotherPlayStoreUpdateScan =>
      'Exécutez une autre analyse de mise à jour du Play Store dès maintenant';

  @override
  String get runAnotherUpdateScanRightNow =>
      'Exécutez une autre analyse de mise à jour dès maintenant';

  @override
  String get rustViaOboe => 'Moteur haute qualité de Flick';

  @override
  String get rustViaOboeHighRes =>
      'Moteur haute qualité de Flick (haute résolution)';

  @override
  String s(Object arg1) {
    return '${arg1}s';
  }

  @override
  String s2(Object arg1) {
    return '${arg1}s';
  }

  @override
  String sAgo(Object arg1) {
    return 'Il y a ${arg1}s';
  }

  @override
  String get sCurve => 'Courbe en S';

  @override
  String get sambaWindowsShareTransportPending => 'Samba · Partage Windows';

  @override
  String get sampleArtist => 'Exemple d’artiste';

  @override
  String get samplePreview => 'Exemple d’aperçu';

  @override
  String get sampleRate => 'Taux d’échantillonnage';

  @override
  String get sampleRate2 => 'Taux d’échantillonnage';

  @override
  String get sampleRates => 'Exemples de taux';

  @override
  String get sampleSongPreviewOnly => 'Exemple de chanson · aperçu uniquement';

  @override
  String get samples => 'Échantillons';

  @override
  String get save => 'Enregistrer';

  @override
  String get saveAsText => 'Enregistrer sous forme de texte';

  @override
  String get saveChanges => 'Enregistrer les modifications';

  @override
  String get saveConnect => 'Enregistrer et se connecter';

  @override
  String get saveCreatesAnLrcFileIf =>
      'Enregistrer crée un fichier `.lrc`. Si certaines lignes ne sont pas encore tamponnées, Flick remplit automatiquement leurs temps pour que le fichier reste utilisable. Les lignes avec des mots entièrement tamponnés sont exportées avec un timing karaoké par mot.';

  @override
  String get saveCurrentAsPreset => 'Enregistrer le courant comme préréglage';

  @override
  String get saveCustomizeReplay =>
      'Enregistrer / personnaliser le bilan d’écoute';

  @override
  String get saveInFlick => 'Enregistrer dans Flick';

  @override
  String get saveLogs => 'Enregistrer les journaux';

  @override
  String get saveLrcFile => 'Enregistrer le fichier LRC';

  @override
  String get saveLrcFile2 => 'Enregistrer le fichier LRC';

  @override
  String get saveLyrics => 'Enregistrer les paroles';

  @override
  String get savePng => 'Enregistrer PNG';

  @override
  String get savePreset => 'Enregistrer le préréglage';

  @override
  String get saveTheCurrentEqAsJson =>
      'Enregistrez l’égaliseur actuel au format JSON ou TXT';

  @override
  String get saved => 'Enregistré';

  @override
  String get savedAgain => 'Enregistré · à nouveau';

  @override
  String get savedAndVerified => 'Enregistré et vérifié';

  @override
  String savedCollections(Object playlistCount) {
    return 'Collections enregistrées $playlistCount';
  }

  @override
  String get savedLyricsAndLinkedThemTo =>
      'Paroles enregistrées et liées à cette chanson.';

  @override
  String get savedLyricsBesideTheSongAs =>
      'Paroles enregistrées à côté de la chanson sous forme de fichier `.lrc`.';

  @override
  String get savedLyricsToTheChosenLocation =>
      'Paroles enregistrées à l’emplacement choisi.';

  @override
  String get savedPlaylistsAndQuickJumpsInto =>
      'Listes de lecture enregistrées et accès rapides à l’organisation de votre bibliothèque.';

  @override
  String get savedToGallery => 'Enregistré dans la galerie';

  @override
  String savedToNNNshareIt(Object path) {
    return 'Enregistré dans :\n$path\n\nLe partager maintenant ?';
  }

  @override
  String savedToYourGallery(Object arg1) {
    return '$arg1 enregistré dans votre galerie';
  }

  @override
  String get savedVerificationPending => 'Enregistré (vérification en attente)';

  @override
  String get saving => 'Sauvegarde...';

  @override
  String get saving2 => 'Sauvegarde';

  @override
  String get savingRecapAndroidOnly =>
      'L’enregistrement des images récapitulatives est actuellement pris en charge sur le Android uniquement.';

  @override
  String get scaleOfTheCenteredFocusedSong =>
      'Échelle de la carte de chanson centrée et focalisée';

  @override
  String get scalesWithWidgetSizeAutomatically =>
      'S’adapte automatiquement à la taille du widget';

  @override
  String get scanAgain => 'Scannez à nouveau';

  @override
  String get scanIssuePermission =>
      'Flick a perdu l’accès à ce dossier. Autorisez à nouveau l’accès ou sélectionnez le dossier, puis réessayez.';

  @override
  String get scanIssueStorage =>
      'Le stockage est indisponible ou plein. Reconnectez-le, vérifiez l’espace libre, puis réessayez.';

  @override
  String get scanIssueIncomplete =>
      'L’analyse n’a pas pu se terminer complètement ; les morceaux existants ont été conservés. Réessayez lorsque le stockage est lisible.';

  @override
  String scanTracksAvailable(int count) {
    return '$count morceaux disponibles';
  }

  @override
  String scanTracksAvailableEnriching(int count) {
    return '$count morceaux disponibles · fin des détails facultatifs';
  }

  @override
  String get scanReadyDetailsContinue =>
      'Les morceaux sont prêts à être parcourus et lus. Les pochettes et métadonnées continuent en arrière-plan.';

  @override
  String get scanResumePrompt =>
      'Une analyse précédente a été interrompue. Reprenez pour continuer en toute sécurité ; les morceaux déjà trouvés restent disponibles.';

  @override
  String get scanProgressiveUpdates => 'Résultats d’analyse progressifs';

  @override
  String get scanProgressiveUpdatesSubtitle =>
      'Affichez les morceaux dès qu’ils sont disponibles et laissez les pochettes et les métadonnées se terminer en arrière-plan. Désactivez pour attendre les pochettes avant la fin de l’analyse.';

  @override
  String get scanResume => 'Reprendre l’analyse';

  @override
  String get scanComplete => 'Analyse terminée';

  @override
  String get scanFailedPleaseTryAgain =>
      'Échec de l’analyse. Veuillez réessayer.';

  @override
  String get safScanSessionClosed => 'La session d’analyse SAF est fermée';

  @override
  String get mediaStoreScanSessionClosed =>
      'La session d’analyse MediaStore est fermée';

  @override
  String get safScanStartNoSession =>
      'Impossible de démarrer l’analyse SAF : aucune session renvoyée';

  @override
  String get mediaStoreScanStartNoSession =>
      'Impossible de démarrer l’analyse MediaStore : aucune session renvoyée';

  @override
  String get scanForDevices => 'Rechercher des appareils';

  @override
  String get scanProgress => 'Progression de l’analyse';

  @override
  String get scanReplaygain => 'Scanner ReplayGain';

  @override
  String get scanningForDuplicates => 'Recherche de doublons…';

  @override
  String get scanningSettings => 'Options d’analyse';

  @override
  String scanningSongsFound(Object count) {
    return 'Balayage... Chansons $count trouvées';
  }

  @override
  String get scanningYourLibrary => 'Scan de votre bibliothèque…';

  @override
  String get scroll => 'Défilement';

  @override
  String get scrollForMore => 'Faites défiler pour en savoir plus';

  @override
  String get scrollingPausesWhenReducedMotionIs =>
      'Le défilement s’arrête lorsque la réduction du mouvement est activée';

  @override
  String get seamlessTransitionBetweenTracks =>
      'Transition fluide entre les pistes';

  @override
  String get search => 'Rechercher';

  @override
  String get searchAgain => 'Rechercher à nouveau';

  @override
  String get searchArtistTitle => 'Rechercher artiste + titre...';

  @override
  String get searchArtists => 'Rechercher des artistes...';

  @override
  String get searchFailed => 'Échec de la recherche';

  @override
  String searchFailed2(Object e) {
    return 'Échec de la recherche : $e';
  }

  @override
  String get searchHeadphones => 'Rechercher des écouteurs…';

  @override
  String searchModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modèles',
      one: '$count modèle',
    );
    return 'Rechercher parmi $_temp0…';
  }

  @override
  String get searchOnline => 'Recherche en ligne';

  @override
  String get searchOnline2 => 'Recherche en ligne';

  @override
  String get searchOnlineCreateYourOwnSynced =>
      'Recherchez en ligne, créez vos propres paroles synchronisées ou importez un fichier existant.';

  @override
  String get searchOnlineLyrics => 'Rechercher des paroles en ligne';

  @override
  String get searchPlayback => 'Lecture depuis la recherche';

  @override
  String get searchResults => 'Résultats de la recherche';

  @override
  String get searchSongsArtists => 'Rechercher un titre, un artiste…';

  @override
  String get searchSongsArtistsAlbums =>
      'Rechercher des chansons, des artistes, des albums...';

  @override
  String get searchTheManual => 'Recherchez dans le manuel...';

  @override
  String get searchSettings => 'Rechercher un réglage…';

  @override
  String get searchYourLibrary => 'Recherchez dans votre bibliothèque';

  @override
  String get searching => 'Recherche…';

  @override
  String get searchingOnline => 'Recherche en ligne';

  @override
  String get searchingTheLocalNetwork => 'Recherche sur le réseau local…';

  @override
  String get secondsOfInactivityBeforeCollapsing =>
      'Secondes d’inactivité avant de s’effondrer';

  @override
  String get seeAll => 'Voir tout';

  @override
  String seeAll2(Object count) {
    return 'Voir tous les $count';
  }

  @override
  String get seeWhatIsNewInThis =>
      'Découvrez les nouveautés de cette mise à jour';

  @override
  String get select => 'Sélectionner';

  @override
  String get selectAFolderToScan => 'Choisir un dossier à analyser';

  @override
  String get selectALineAndEdit =>
      '1. Sélectionnez une ligne et modifiez directement son horodatage, ou utilisez « Utiliser l’heure actuelle ».\n2. Dans la chronologie des mots, faites glisser une limite pour étirer ou réduire le segment qui la précède — les modifications s’ajustent à 10 ms.\n3. Appuyez sur les lettres dans l’inspecteur pour diviser un mot en syllabes chronométrées séparément (rythme lent puis rapide), puis faites glisser leurs limites.\n4. Faites glisser la dernière limite (ou utilisez Longueur ±) pour resynchroniser la ligne suivante. Utilisez le remplissage automatique pour insérer des mots régulièrement espacés.\n5. Utilisez les commandes Shift pour déplacer toutes les paroles tamponnées ensemble.\n6. Enregistrez pour générer le fichier `.lrc` final.';

  @override
  String get selectARelease => 'Sélectionnez une version';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get selectAll2 => 'Tout sélectionner';

  @override
  String get selectDevice => 'Sélectionnez un appareil';

  @override
  String selected(Object count) {
    return '$count sélectionné';
  }

  @override
  String get selectedFileIsNotASupported =>
      'Le fichier sélectionné n’est pas une image prise en charge.';

  @override
  String selectedOfSong(Object selected, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return '$selected sélectionnés sur $_temp0';
  }

  @override
  String get selectedPlaylistFileIsEmpty =>
      'Le fichier de playlist sélectionné est vide';

  @override
  String get selectedSize => 'Taille sélectionnée';

  @override
  String get sep => 'septembre';

  @override
  String get separateFromNavBar => 'Séparé de la barre de navigation';

  @override
  String get separateTheMiniPlayerToCustomize =>
      'Détachez le mini-lecteur pour régler sa largeur et son espacement. Vos réglages sont conservés lorsqu’il est rattaché.';

  @override
  String get serialNumber => 'Numéro de série';

  @override
  String serverPlaylistSyncFailed(Object e) {
    return 'Échec de la synchronisation de la playlist du serveur : $e';
  }

  @override
  String get serverUrl => 'URL du serveur';

  @override
  String get allowInsecureHttp => 'Autoriser le HTTP non sécurisé';

  @override
  String get allowInsecureHttpDescription =>
      'Les identifiants sont envoyés non chiffrés. Activez uniquement pour un serveur LAN de confiance.';

  @override
  String get serverPasswordReentryRequired =>
      'Saisissez à nouveau le mot de passe pour la nouvelle URL de serveur ou le nouveau compte.';

  @override
  String get serverUrlContainsCredentials =>
      'Retirez le nom d’utilisateur ou le mot de passe de l’URL du serveur ; utilisez plutôt les champs nom d’utilisateur et mot de passe.';

  @override
  String serverUrlInvalid(String label) {
    return 'URL de serveur invalide pour $label.';
  }

  @override
  String serverUrlUnsupportedScheme(String label) {
    return 'Schéma d’URL non pris en charge pour $label.';
  }

  @override
  String get serverRequiresHttps =>
      'Ce serveur utilise HTTP non chiffré. Utilisez une URL https:// ou activez « Autoriser le HTTP non sécurisé » pour un serveur LAN de confiance.';

  @override
  String get credentialStorageVerifyFailed =>
      'Impossible de vérifier le stockage sécurisé des identifiants. Réessayez.';

  @override
  String get credentialStorageSaveFailed =>
      'Impossible d’enregistrer les identifiants de manière sécurisée. Réessayez.';

  @override
  String get credentialStorageDecryptFailed =>
      'Les identifiants enregistrés n’ont pas pu être déchiffrés sur cet appareil. Saisissez-les à nouveau dans Réglages > Sources réseau.';

  @override
  String get credentialStorageUnreadable =>
      'Les identifiants enregistrés sont illisibles. Saisissez-les à nouveau dans Réglages > Sources réseau.';

  @override
  String credentialServerMismatch(String label) {
    return 'Les identifiants enregistrés appartiennent à un autre serveur ou compte. Saisissez à nouveau le mot de passe pour $label.';
  }

  @override
  String credentialMissing(String label) {
    return 'Les identifiants pour $label sont manquants. Saisissez-les à nouveau dans Réglages > Sources réseau.';
  }

  @override
  String get credentialSaveConflict =>
      'Ce serveur a changé pendant votre modification. Rouvrez-le et réessayez.';

  @override
  String get session => 'Séance';

  @override
  String get setAlbumArt => 'Définir la pochette de l’album';

  @override
  String get setCover => 'Définir le couvercle';

  @override
  String get setToNow => 'Régler sur Maintenant';

  @override
  String get settings => 'Réglages';

  @override
  String get shadow => 'Ombre';

  @override
  String get shadowJazz => 'Jazz de l’Ombre';

  @override
  String get share => 'Partager';

  @override
  String shareFailed(Object e) {
    return 'Échec du partage : $e';
  }

  @override
  String get sharedSecret => 'Secret partagé';

  @override
  String get sharpRecommended => 'Sharp (recommandé)';

  @override
  String get showASystemOverlayMiniPlayer =>
      'Afficher un mini-lecteur de superposition système sur d’autres applications';

  @override
  String get showAThinPlaybackProgressLine =>
      'Afficher une fine ligne de progression de la lecture';

  @override
  String get showAlbum => 'Afficher l’album';

  @override
  String get showAlbum2 => 'Afficher l’album';

  @override
  String get showAlbumArtwork => 'Afficher les pochettes de l’album.';

  @override
  String get showAlbumArtworkOnTheMini =>
      'Afficher les pochettes de l’album sur le mini-lecteur';

  @override
  String get showAppleMusicBiographiesRecommendationsAnd =>
      'Afficher les biographies, artistes similaires, meilleurs titres, notes d’album et portraits d’artistes Apple Music.';

  @override
  String get showArtist => 'Afficher l’artiste';

  @override
  String get showArtist2 => 'Afficher l’artiste';

  @override
  String get showArtistBelowSongTitle =>
      'Afficher l’artiste sous le titre de la chanson';

  @override
  String get showFileInfo => 'Afficher les informations sur le fichier';

  @override
  String get showFileInfo2 => 'Afficher les informations sur le fichier';

  @override
  String get showFrame => 'Afficher le cadre';

  @override
  String get showFrame2 => 'Afficher le cadre';

  @override
  String get showGlow => 'Afficher l’éclat';

  @override
  String get showLabels => 'Afficher les étiquettes';

  @override
  String get showLess => 'Afficher moins';

  @override
  String get showLyrics => 'Afficher les paroles';

  @override
  String get showMore => 'Afficher plus';

  @override
  String get showMoreArtByFadingOnly =>
      'Afficher plus d’illustrations en estompant uniquement le bas de l’en-tête et en abaissant le contenu du corps';

  @override
  String get showOrHideHomeScreenSections =>
      'Afficher ou masquer les sections de l’écran d’accueil';

  @override
  String get showOrbitPath => 'Afficher le chemin de l’orbite';

  @override
  String get showOtherArtistsOnAlbumPages =>
      'Afficher d’autres artistes sur les pages de l’album';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get showPlaylistPreviewsOnTheHome =>
      'Afficher les aperçus des listes de lecture sur l’écran d’accueil';

  @override
  String get showRecentlyPlayedArtistsOnThe =>
      'Afficher les artistes écoutés récemment sur l’écran d’accueil';

  @override
  String get showRelatedAlbumsOnAlbumPages =>
      'Afficher les albums associés sur les pages d’album';

  @override
  String get showSmartMixesGeneratedFromYour =>
      'Afficher les mixages intelligents générés à partir de vos habitudes d’écoute';

  @override
  String get showTheArtistBelowTheSong =>
      'Afficher l’artiste sous le titre de la chanson';

  @override
  String get showTheAtAGlanceSummary =>
      'Afficher le résumé \"en un coup d’œil\" sur les artistes/albums';

  @override
  String get showTheAudioEnginePickerCard =>
      'Afficher la carte de sélection du moteur audio sur l’écran d’accueil';

  @override
  String get showTheAudioVisualizerOffSaves =>
      'Afficher le visualiseur audio (désactivé pour économiser la batterie)';

  @override
  String get showTheBrowseChipsForLibrary =>
      'Afficher les puces de navigation pour les sections de la bibliothèque sur l’écran d’accueil';

  @override
  String get showTheFloatingMiniPlayerPill =>
      'Afficher la pastille flottante du mini-lecteur';

  @override
  String get showTheGridOfShortcutCards =>
      'Afficher la grille des cartes de raccourci sur l’écran d’accueil';

  @override
  String get showTheMiniPlayerAsIts =>
      'Afficher le mini-lecteur comme sa propre barre au-dessus des boutons';

  @override
  String get showTheNumberOverBlurredArt =>
      'Afficher le numéro sur une illustration floue.';

  @override
  String showTheTabInTheBottom(Object arg1) {
    return 'Afficher l’onglet $arg1 dans la barre inférieure';
  }

  @override
  String get showTheTrackNumber => 'Afficher le numéro de piste.';

  @override
  String get showTheUsbVolumeBarOn =>
      'Afficher la barre de volume USB sur l’écran d’accueil';

  @override
  String get showTheUsbVolumeBarOn2 =>
      'Afficher la barre de volume du USB sur l’écran des paramètres du UAC2';

  @override
  String get showTitle => 'Afficher le titre';

  @override
  String get showTitle2 => 'Afficher le titre';

  @override
  String get showVerboseAudioDiagnosticsAndEngine =>
      'Afficher les diagnostics audio détaillés et les journaux de trace du moteur/session.';

  @override
  String get showVisualizer => 'Afficher le visualiseur';

  @override
  String get showYourRecentListeningHistoryOn =>
      'Afficher votre historique d’écoute récent sur l’écran d’accueil';

  @override
  String showingAllAlbums(Object totalCount) {
    return 'Affichage de tous les albums $totalCount';
  }

  @override
  String showingOfAlbums(Object visibleCount, Object totalCount) {
    return 'Affichage des albums $visibleCount sur $totalCount';
  }

  @override
  String get showingYourLastLoadedReplay =>
      'Affichage de votre dernière Replay chargée.';

  @override
  String get shownWhenThereIsRoomBeside =>
      'S’affiche lorsqu’il y a de la place à côté des commandes';

  @override
  String get shuffle => 'Lecture aléatoire';

  @override
  String shuffle2(Object arg1) {
    return 'Lecture aléatoire : $arg1';
  }

  @override
  String get shuffleFavorites => 'Écouter les favoris en mode aléatoire';

  @override
  String get shuffleMode => 'Mode aléatoire';

  @override
  String get shuffleSongsAndJumpBetweenCategories =>
      'Lire les titres et les catégories en mode aléatoire';

  @override
  String get shuffleSongsInCurrentList =>
      'Lire les titres de la liste actuelle en mode aléatoire';

  @override
  String get signal => 'Signal';

  @override
  String get signalAccurateUnverified => 'AccurateRip non vérifié';

  @override
  String get signalAccurateVerified => 'AccurateRip vérifié dans le journal';

  @override
  String get signalAltSetting => 'Paramètre Alt';

  @override
  String get signalBufferCapacity => 'Capacité tampon';

  @override
  String get signalBufferFill => 'Remplissage du tampon';

  @override
  String get signalBufferOccupancy => 'Occupation du tampon à l’ouverture';

  @override
  String get signalBufferTarget => 'Cible du tampon';

  @override
  String get signalCopyCrc => 'Copier le CRC';

  @override
  String get signalCrcCannotCompare => 'Impossible de comparer';

  @override
  String get signalCrcComparison => 'Comparaison CRC';

  @override
  String get signalCrcMatch => 'Correspondance';

  @override
  String get signalCrcMismatch => 'Incohérence';

  @override
  String get signalDriftFromTarget => 'Dérive de la cible';

  @override
  String get signalDsdBitRate => 'Débit binaire DSD';

  @override
  String get signalFileFormat => 'Format de fichier';

  @override
  String get signalFramesPerPacket => 'Trames/paquet';

  @override
  String get signalMaxPacket => 'Paquet maximum';

  @override
  String get signalNoRipDescription =>
      'Aucune information d’extraction ou de vérification n’a été trouvée pour cette piste.';

  @override
  String get signalNotReported => 'Non signalé';

  @override
  String get signalNotVerified => 'Non vérifié';

  @override
  String get signalOrangeSurfaceFromTheReplay =>
      'Surface orange signal de la pochette Replay';

  @override
  String get signalRecordingUnavailable =>
      'Historique d’extraction indisponible';

  @override
  String get signalRipDescription =>
      'Informations du journal d’extraction, pas une étape du chemin de lecture actuel.';

  @override
  String get signalRipProvenance => 'Origine de l’extraction';

  @override
  String get signalRipper => 'Éventreur';

  @override
  String get signalServiceInterval => 'Intervalle d’entretien';

  @override
  String get signalSnapshot => 'Instantané';

  @override
  String get signalSnapshotAtOpen => 'Instantané à l’ouverture';

  @override
  String get signalSourceDescription =>
      'Propriétés du fichier source, pas de la sortie envoyée à l’appareil.';

  @override
  String get signalSourceDetails => 'Détails du format source';

  @override
  String get signalSubslot => 'Sous-emplacement';

  @override
  String get signalSyncType => 'Type de synchronisation';

  @override
  String get signalTarget => 'cible';

  @override
  String get signalTestCrc => 'Test CRC';

  @override
  String get signalTransportFormat => 'Transports';

  @override
  String get signalUnderruns => 'Sous-utilisations';

  @override
  String get signalUsageType => 'Type d’utilisation';

  @override
  String get signalUsbDescription =>
      'Valeurs de transport disponibles à l’ouverture de cette feuille. Il ne s’agit pas d’une trace de paquets en direct.';

  @override
  String get signalUsbMissingDescription =>
      'Les détails URB ne sont signalés que pour le chemin direct USB. Aucune activité de transfert n’est déduite.';

  @override
  String get signalUsbTransport => 'Transport USB';

  @override
  String get signalUsbUnavailable => 'Détails du transport USB indisponibles';

  @override
  String get signalVerificationMissing => 'Vérification non signalée';

  @override
  String get signalVerifiedInLog => 'Vérifié dans le journal';

  @override
  String get silkySmoothBZierCurvesFluid =>
      'Courbes de Bézier douces et soyeuses — fluides et organiques';

  @override
  String get similarArtists => 'Artistes similaires';

  @override
  String get simple => 'Simple';

  @override
  String get simpleMode => 'Mode simple';

  @override
  String get simplifiedChinese => 'Chinois simplifié';

  @override
  String get single => 'Unique';

  @override
  String get size => 'Taille';

  @override
  String get sizing => 'Dimensionnement';

  @override
  String get skip => 'Sauter';

  @override
  String get skipUnsupportedFilesAndHiddenNomedia =>
      'Ignorer les fichiers non pris en charge et les répertoires .nomedia masqués';

  @override
  String skippedUnmatchedEntr(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées non reconnues ignorées.',
      one: '$count entrée non reconnue ignorée.',
    );
    return ' $_temp0';
  }

  @override
  String get sleepTimer => 'Minuterie de mise en veille';

  @override
  String get sleepTimer2 => 'Minuterie de mise en veille';

  @override
  String get sleeves => 'Manches';

  @override
  String get slope => 'Pente';

  @override
  String get smbInvalidServerUrl =>
      'Utilisez smb://serveur/partage ou smb://serveur/partage/dossier. Saisissez les identifiants dans les champs nom d’utilisateur et mot de passe, pas dans l’URL.';

  @override
  String get smbSigningRequired =>
      'Le serveur exige la signature SMB. Utilisez un compte autorisé par la politique de sécurité du serveur ; l’accès invité peut être refusé.';

  @override
  String get smbCacheWriteFailed =>
      'Impossible d’enregistrer le téléchargement SMB. Vérifiez l’espace libre sur le téléphone, puis réessayez.';

  @override
  String get smbDownloadIncomplete =>
      'Le téléchargement SMB ne s’est pas terminé. Vérifiez la connexion et réessayez ; aucun fichier partiel ne sera lu.';

  @override
  String get smbPathNotFound =>
      'Le dossier ou fichier SMB est introuvable. Vérifiez le dossier dans l’URL du serveur ou relancez la synchronisation de la bibliothèque.';

  @override
  String get smbDecodeFailed =>
      'Le fichier SMB a été téléchargé, mais la lecture n’a pas pu démarrer. Essayez le même fichier en local dans Flick et vérifiez la sortie audio sélectionnée.';

  @override
  String get smbOperationFailed =>
      'L’opération SMB a échoué. Lancez Tester la connexion et vérifiez l’étape/le code SMB dans le journal avant de réessayer.';

  @override
  String get smbAccessDenied =>
      'Accès refusé. Vérifiez que le compte peut lire ce partage.';

  @override
  String get smbAuthFailed =>
      'Le ​​serveur a rejeté le nom d’utilisateur ou le mot de passe. Vérifiez le compte – Samba peut mapper des utilisateurs inconnus à des invités.';

  @override
  String get smbConnectionRefused =>
      'Connexion refusée. Vérifiez que le partage de fichiers est activé et que le port 445 est accessible.';

  @override
  String get smbCouldNotReach =>
      'Impossible d’atteindre le serveur. Vérifiez l’adresse IP, puis que le téléphone est sur le même réseau.';

  @override
  String get smbHostNotResolved =>
      'Impossible de résoudre le nom du serveur. Essayez plutôt l’adresse IP : Android ne peut pas résoudre les noms NetBIOS/.local.';

  @override
  String get smbMissingServerAddress =>
      'Adresse du serveur manquante — utilisez smb://host/share (par exemple smb://nas/music).';

  @override
  String get smbMissingShareName =>
      'Nom de partage manquant — utilisez smb://host/share (par exemple smb://nas/music).';

  @override
  String get smbServerUnresponsive =>
      'Le serveur ne répond plus. Vérifiez le serveur, puis réessayez.';

  @override
  String get smbShareNotFound =>
      'Le serveur a répondu mais le partage n’a pas été trouvé. Vérifiez le nom du partage dans l’URL.';

  @override
  String get smbSharesCanBeAddedNow =>
      'Les partages SMB2/3 se connectent via le client intégré. Entrez l’URL de partage (smb://host/share) et connectez-vous si le serveur le demande.';

  @override
  String get smbTimedOut =>
      'Délai expiré. Utilisez l’adresse IP du serveur (pas un nom NetBIOS/.local), vérifiez le port 445 et que le téléphone est sur le même réseau.';

  @override
  String get smooth => 'Lisse';

  @override
  String get smoothsPeaksAndRaisesBodyBefore =>
      'Lisse les pics et élève le corps avant que le limiteur ne capte les transitoires.';

  @override
  String get snappy => 'Vif';

  @override
  String get softDetailBalanced => 'Détail doux, équilibré';

  @override
  String get softHighlightBehindTheSelectedSong =>
      'Surbrillance douce derrière la chanson sélectionnée';

  @override
  String get softwareAppControlled => 'Logiciel (contrôlé par l’application)';

  @override
  String get solid => 'Solide';

  @override
  String get soloDeveloper => 'Développeur solo';

  @override
  String get someOnlineFeaturesMayNotWork =>
      '  · Certaines fonctionnalités en ligne peuvent ne pas fonctionner';

  @override
  String get someWordsAreStillUntimedFinish =>
      'Certains mots ne sont toujours pas chronométrés. Terminez la capture en mode Word Sync.';

  @override
  String get somethingWentWrong => 'Quelque chose s’est mal passé';

  @override
  String song2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return '$_temp0';
  }

  @override
  String song3(int count, Object server) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return '$_temp0 · $server';
  }

  @override
  String get songActions => 'Actions de chanson';

  @override
  String get songArtist => 'Artiste de la chanson';

  @override
  String get songCount => 'Nombre de chansons';

  @override
  String get songGestures => 'Gestes de chanson';

  @override
  String get songHasNoFilePath => 'La chanson n’a pas de chemin de fichier.';

  @override
  String get songMetadata => 'Métadonnées de la chanson';

  @override
  String get songTitle => 'Titre de la chanson';

  @override
  String songUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'titres',
      one: 'titre',
    );
    return '$_temp0';
  }

  @override
  String get songViewList => 'Affichage des chansons : liste';

  @override
  String get songViewOrbital => 'Vue chanson : Orbitale';

  @override
  String songs(Object arg1, Object arg2) {
    return '$arg1 • Chansons $arg2';
  }

  @override
  String songs12(Object arg1) {
    return 'Chansons $arg1';
  }

  @override
  String songs13(Object count) {
    return 'Chansons $count';
  }

  @override
  String get songs14 => 'Titres';

  @override
  String songs15(Object arg1) {
    return 'Chansons $arg1';
  }

  @override
  String songs2(Object songCount) {
    return 'Titres : $songCount';
  }

  @override
  String songs3(Object arg1) {
    return 'Chansons $arg1';
  }

  @override
  String songs4(Object _totalSongs) {
    return 'Chansons $_totalSongs';
  }

  @override
  String songs5(Object arg1) {
    return 'Chansons $arg1';
  }

  @override
  String songs9(Object arg1) {
    return 'Chansons $arg1';
  }

  @override
  String songsAlbums(Object arg1, Object uniqueAlbums) {
    return 'Chansons $arg1 • Albums $uniqueAlbums';
  }

  @override
  String songsAlbums2(Object arg1, Object albumCount) {
    return 'Chansons $arg1 · Albums $albumCount';
  }

  @override
  String get songsBeforeTheTappedTrackQueue =>
      'Chansons avant la file d’attente des pistes tapées à la fin';

  @override
  String get songsCategories => 'Chansons et catégories';

  @override
  String songsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return '$_temp0';
  }

  @override
  String songsFound(Object arg1) {
    return 'Chansons $arg1 trouvées';
  }

  @override
  String songsIn(int songs, int folders) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs titres',
      one: '$songs titre',
    );
    String _temp1 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders dossiers',
      one: '$folders dossier',
    );
    return '$_temp0 dans $_temp1';
  }

  @override
  String songsInRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres dans votre sélection',
      one: '$count titre dans votre sélection',
    );
    return '$_temp0';
  }

  @override
  String songsU2022Albums(Object arg1, Object uniqueAlbums) {
    return 'Chansons $arg1 • Albums $uniqueAlbums';
  }

  @override
  String get songsYouPlayWillAppearHere =>
      'Les titres que vous écoutez apparaîtront ici';

  @override
  String get songsYouScanIntoYourLibrary =>
      'Les chansons que vous numérisez dans votre bibliothèque apparaîtront ici';

  @override
  String get sortBy => 'TRIER PAR';

  @override
  String get startupTab => 'Onglet de démarrage';

  @override
  String get startupTabAutomaticDescription =>
      'Utiliser l’onglet par défaut au démarrage de Flick';

  @override
  String get sortFilter => 'Trier et filtrer';

  @override
  String get sortSongs => 'Trier les chansons';

  @override
  String get source => 'Source';

  @override
  String get sourceRate => 'Débit source';

  @override
  String get spaceBetweenTheTwoBars => 'Espace entre les deux barres';

  @override
  String get spaceOdyssey => 'Odyssée de l’espace';

  @override
  String get spanishDraftDescription =>
      'Espagnol latino-américain. Traduction provisoire en attente de relecture par des locuteurs natifs.';

  @override
  String get spatialTime => 'Spatial et temporel';

  @override
  String get speedUp => 'Accélérer';

  @override
  String get springPhysicsEnergeticAndReactive =>
      'Physique du printemps — énergétique et réactive';

  @override
  String get squareRoot => 'Racine carrée';

  @override
  String get stampNext => 'Horodater et suivant';

  @override
  String get stampNow => 'Timbre maintenant';

  @override
  String get stampThisLineFirstToEdit =>
      'Tamponnez d’abord cette ligne pour modifier sa chronologie de mots.';

  @override
  String get standard => 'Norme';

  @override
  String get standard60hz => 'Standard (60 Hz)';

  @override
  String get standardBluetoothRoutingViaAndroid =>
      'Routage standard Bluetooth via Android';

  @override
  String get standardEngine => 'Standard (just_audio)';

  @override
  String get starlightSerenade => 'Sérénade à la lumière des étoiles';

  @override
  String get start => 'Démarrer';

  @override
  String get startAtNow => 'Commencer à maintenant';

  @override
  String get startBuildingYourHome => 'Commencez à construire votre maison';

  @override
  String get startPlayingToPopulateThisSpace =>
      'Lancez la lecture pour remplir cet espace';

  @override
  String get startStreaming => 'Démarrer la diffusion';

  @override
  String get startedPresetDownload =>
      'Démarrage du téléchargement du préréglage.';

  @override
  String get state => 'État';

  @override
  String get status => 'Statut';

  @override
  String get stepByStepWalkthroughOfThe =>
      'Présentation étape par étape de l’application';

  @override
  String get stereo => 'Stéréo';

  @override
  String get stop => 'Arrêter';

  @override
  String get stopAtTheEndOfThe => 'Arrêt à la fin de la liste actuelle';

  @override
  String get stopCasting => 'Arrêter la diffusion';

  @override
  String get stopStreaming => 'Arrêter la diffusion';

  @override
  String get stopUsbOnQuit => 'Arrêtez USB en quittant';

  @override
  String get stopWhenTheQueueEnds =>
      'Arrêtez-vous à la fin de la file d’attente';

  @override
  String stoppingIn(Object arg1) {
    return 'Arrêt dans $arg1';
  }

  @override
  String get storage => 'Stockage';

  @override
  String get storageAccessIsRequiredToScan =>
      'L’accès au stockage est requis pour analyser et lire des fichiers musicaux, extraire des métadonnées, importer/exporter des préréglages d’égalisation et enregistrer des images récapitulatives. Tout le traitement s’effectue sur l’appareil.';

  @override
  String get storagePermissionRequiredForRecap =>
      'Une autorisation de stockage est requise pour enregistrer les images récapitulatives sur cette version Android.';

  @override
  String get storagePermissions => 'Autorisations de stockage';

  @override
  String get storeOn => 'Magasin sur';

  @override
  String get storedAsASaltedHashNever =>
      'Le hachage salé est chiffré sur cet appareil';

  @override
  String get storedEncodedPlaybackUnavailableInThis =>
      'Chiffré sur cet appareil ; utilisé pour la connexion NTLM';

  @override
  String get stormChasers => 'Chasseurs de tempêtes';

  @override
  String get strategy => 'Stratégie';

  @override
  String get stream => 'Flux';

  @override
  String get streamConfigurationNotAvailable =>
      'Configuration du flux non disponible';

  @override
  String get streamStable => 'Flux stable';

  @override
  String get streaming => 'Diffusion';

  @override
  String get streamingFromQueue => 'Streaming depuis la file d’attente';

  @override
  String get stretchNonSquareArt => 'Art extensible non carré';

  @override
  String get strong => 'Fort';

  @override
  String get studioGradeOutputForExternalDacs =>
      'Sortie directe pour DAC externes et amplis casque. Contourne le traitement audio Android lorsque l’appareil connecté le prend en charge.';

  @override
  String get sub => 'Sous';

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sous-dossiers',
      one: '$count sous-dossier',
    );
    return '$_temp0';
  }

  @override
  String get subsonic => 'Subsonic';

  @override
  String get subsonicServersSyncAndStreaming =>
      'Serveurs Subsonic, synchronisation et streaming';

  @override
  String get subtle => 'Subtil';

  @override
  String get support => 'Assistance';

  @override
  String get supportDevelopmentOnBuyMeACoffee =>
      'Soutenir le développement sur Buy Me a Coffee';

  @override
  String get supportDevelopmentOnKoFi => 'Support au développement sur Ko-fi';

  @override
  String get supportFlick => 'Soutenir Flick';

  @override
  String get supportFlickOnKoFi => 'Prise en charge de Flick sur Ko-fi';

  @override
  String get surfaceShading => 'Ombrage de surface';

  @override
  String get sweepAHighlightThroughWordsAs =>
      'Balayez un point culminant dans les mots pendant qu’ils sont chantés';

  @override
  String get swipe => 'Glisser';

  @override
  String get swipeActions => 'Actions de balayage';

  @override
  String get swipeHorizontallyToFineTuneEach =>
      'Faites glisser votre doigt horizontalement pour affiner chaque bande centrale.';

  @override
  String get swipeLeftRightToSkipTracks =>
      'Faites glisser votre doigt vers la gauche/droite pour sauter des pistes';

  @override
  String get swipeLeftToUnfavoriteASong =>
      'Faites glisser votre doigt vers la gauche pour supprimer une chanson des favoris';

  @override
  String get swipeSongsLeftToQueueOr =>
      'Faites glisser les chansons vers la gauche pour les mettre en file d’attente ou vers la droite pour les mettre en favoris';

  @override
  String get swipeToShowOrHideThe =>
      'Faites glisser pour afficher ou masquer le visualiseur';

  @override
  String get switchSongs => 'Changer de chanson';

  @override
  String get switchToTheExclusiveUsbPath =>
      'Basculez automatiquement vers le chemin exclusif USB lorsqu’un DAC est connecté. Les DAC refusés sont mémorisés.';

  @override
  String get switchedBackToTheAutomaticLyrics =>
      'Revenir à la source automatique des paroles.';

  @override
  String get syllablesTapALetterToSplit =>
      'Syllabes — appuyez sur une lettre pour diviser ou fusionner :';

  @override
  String get symmetricalBarsMirroredFromTheCenter =>
      'Barres symétriques en miroir depuis le centre';

  @override
  String get sync => 'Synchronisation';

  @override
  String syncFailed(Object e) {
    return 'Échec de la synchronisation : $e';
  }

  @override
  String get syncNow => 'Synchroniser maintenant';

  @override
  String get syncServerPlaylists =>
      'Listes de lecture du serveur de synchronisation';

  @override
  String get synced => 'Synchronisé';

  @override
  String synced2(Object arg1) {
    return '$arg1 synchronisé';
  }

  @override
  String get syncedLrc => 'LRC synchronisé';

  @override
  String syncedPlaylistFromServers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listes de lecture synchronisées',
      one: '$count liste de lecture synchronisée',
    );
    return '$_temp0 depuis les serveurs';
  }

  @override
  String get syncing => 'Synchronisation…';

  @override
  String get synthwaveCity => 'Synthwave City';

  @override
  String get system => 'Système';

  @override
  String get systemAndroidMixer => 'Système (mélangeur Android)';

  @override
  String get tagsWereWrittenButCouldNot =>
      'Des balises ont été écrites mais n’ont pas pu être confirmées par une relecture du fichier. Une nouvelle analyse de la bibliothèque réconciliera toute différence.';

  @override
  String tap(Object label) {
    return 'Appuyez sur : \"$label\"';
  }

  @override
  String get tapABandToExpandDrag =>
      'Appuyez sur une bande pour la développer. Faites glisser un bouton pour ajuster. Appuyez sur une valeur pour la saisir directement.';

  @override
  String get tapAllOrEnableAChip =>
      'Appuyez sur Tout ou activez une puce pour voir les résultats';

  @override
  String get tapChipsToFilterCategories =>
      'Appuyez sur les puces pour filtrer les catégories';

  @override
  String get tapEditTextTopRight =>
      '1. Appuyez sur « Modifier le texte » (en haut à droite) et collez les paroles – une ligne par ligne.\n2. Lancez la lecture du titre.\n3. Choisissez la ligne actuelle dans la liste Lignes.\n4. Appuyez sur « Horodater et suivant » lorsque vous entendez cette ligne.\n5. Enregistrez une fois terminé.';

  @override
  String get tapTheHeartIconOnAny =>
      'Appuyez sur l’icône en forme de cœur sur n’importe quelle chanson\npour l’ajouter à vos favoris';

  @override
  String get tapToInspect12602280Png =>
      'Appuyez pour inspecter · 1260 × 2280 PNG';

  @override
  String get tapToPreview => 'Appuyez pour prévisualiser';

  @override
  String targetMs(Object arg1) {
    return 'cible $arg1 ms';
  }

  @override
  String get tempo => 'Tempo';

  @override
  String tempoX(Object arg1) {
    return 'Tempo ${arg1}x';
  }

  @override
  String test(Object arg1) {
    return 'Test : $arg1';
  }

  @override
  String get testConnection => 'Test de connexion';

  @override
  String get textGestures => 'Texte et gestes';

  @override
  String get textPlacement => 'Placement du texte';

  @override
  String get textPlacement2 => 'Placement du texte';

  @override
  String get textSize => 'Taille du texte';

  @override
  String get textSize2 => 'Taille du texte';

  @override
  String get theAppDoesNotKnowinglyCollect =>
      'L’application ne collecte sciemment aucune information auprès de qui que ce soit, quel que soit son âge.';

  @override
  String get theAppQueriesPublicApisMusicbrainz =>
      'L’application interroge des API publiques (MusicBrainz/Cover Art Archive, iTunes/Apple Music, Deezer, LRCLIB, lyrics.ovh et Better Lyrics) pour trouver des pochettes, des métadonnées et des paroles. Les recherches utilisent les métadonnées musicales locales, et le contenu téléchargé est mis en cache localement.';

  @override
  String get theAudioEngineDeterminesHowYour =>
      'Le moteur audio détermine la lecture de votre musique. Chaque option équilibre différemment fonctionnalités, compatibilité et fiabilité.';

  @override
  String get theIsochronousUsbEngineWillBe =>
      'Le Moteur Bit-Perfect de Flick sera arrêté à la fermeture de l’application.';

  @override
  String get theIsochronousUsbEngineWillStay =>
      'Le Moteur Bit-Perfect de Flick restera actif lorsque l’application se fermera.';

  @override
  String get theNamesShowingUpAgainAnd =>
      'Les noms apparaissant encore et encore dans votre file d’attente récente.';

  @override
  String get thePosterIsNotReadyYet =>
      'L’affiche n’est pas encore prête. Essayez à nouveau d’enregistrer.';

  @override
  String get theTracksDominatingYourWeeklyAnd =>
      'Les morceaux dominant votre récapitulatif hebdomadaire et mensuel.';

  @override
  String get thisAppIsBuiltByA =>
      'Cette application est construite par un développeur solo avec un budget nul. Si vous aimez l’audio haute fidélité, pensez à soutenir son développement sur Ko-fi.';

  @override
  String get thisClearsYourCurrentDayStreak =>
      'Cela efface votre séquence quotidienne en cours et tous les jalons de séquence débloqués. Cela ne peut pas être annulé.';

  @override
  String get thisDevice => 'Cet appareil';

  @override
  String get thisFolderAppearsToBeEmpty => 'Ce dossier semble vide';

  @override
  String get thisMonth => 'Ce mois-ci';

  @override
  String get thisMonthSRecap => 'Récapitulatif de ce mois-ci';

  @override
  String thisRemovesAllEntriesFromMemory(Object arg1) {
    return 'Cela supprime toutes les entrées $arg1 de la mémoire.';
  }

  @override
  String get thisSlowsPlaybackTo432440 =>
      'Cela ralentit la lecture à 432/440 (~ 1,8 % de hauteur et de tempo inférieurs) et désactive le passthrough bit-perfect. La musique sonnera légèrement plus bas. N’activez cette option que si vous souhaitez intentionnellement un réglage A=432.';

  @override
  String get thisSongHasNoFilePath =>
      'Cette chanson n’a pas de chemin de fichier et ne peut pas être modifiée.';

  @override
  String get thisSongIsMissingAlbumMetadata =>
      'Il manque des métadonnées d’album à cette chanson, la correspondance en ligne est donc limitée.';

  @override
  String get thisSongOnly => 'Cette chanson uniquement';

  @override
  String get thisWeek => 'Cette semaine';

  @override
  String get thisWeekSRecap => 'Récapitulatif de cette semaine';

  @override
  String get thisYearSRecap => 'Récapitulatif de cette année';

  @override
  String get threshold => 'Seuil';

  @override
  String get thunderRoad => 'Route du Tonnerre';

  @override
  String get time => 'Heure';

  @override
  String get timeShift => 'Décalage horaire';

  @override
  String get timestamp => 'Horodatage';

  @override
  String get tintedFromTodaySTopCover =>
      'Teinté du capot supérieur d’aujourd’hui';

  @override
  String get tips => 'Conseils';

  @override
  String get title => 'Titre';

  @override
  String get toRemove => 'Pour supprimer';

  @override
  String get today => 'Aujourd’hui';

  @override
  String get todaySRecap => 'Récapitulatif du jour';

  @override
  String get toneControls => 'Commandes de tonalité';

  @override
  String get tools => 'Outils';

  @override
  String get top => 'Haut';

  @override
  String get topAlbum => 'Meilleur album';

  @override
  String get topArtist => 'Meilleur artiste';

  @override
  String get topArtists => 'Meilleurs artistes';

  @override
  String get topSongs => 'Meilleures chansons';

  @override
  String get topSongs2 => 'Meilleures chansons';

  @override
  String get total => 'Total';

  @override
  String get track => 'Piste';

  @override
  String track2(Object arg1) {
    return 'Piste $arg1';
  }

  @override
  String get track3 => 'Numéro de piste';

  @override
  String get trackBitDepth => 'Résolution en bits du titre';

  @override
  String get trackChannels => 'Suivre les chaînes';

  @override
  String get trackConsecutiveListeningDaysAndShow =>
      'Suivez les jours d’écoute consécutifs et affichez la fenêtre contextuelle';

  @override
  String get trackCount => 'Nombre de pistes';

  @override
  String get trackDsdRate => 'Suivre le taux DSD';

  @override
  String get trackNumber => 'Numéro de piste';

  @override
  String get trackSampleRate => 'Suivre la fréquence d’échantillonnage';

  @override
  String get trackThumbnails => 'Suivre les vignettes';

  @override
  String get trackTime => 'Suivre le temps';

  @override
  String get trackTimeSumsTheFullDuration =>
      'La durée cumulée correspond à la durée totale des écoutes enregistrées.';

  @override
  String tracks(Object _totalTracks) {
    return 'Pistes $_totalTracks';
  }

  @override
  String tracks2(Object arg1) {
    return 'Titres : $arg1';
  }

  @override
  String tracks3(Object arg1) {
    return 'Pistes $arg1';
  }

  @override
  String tracks4(Object arg1) {
    return 'Pistes $arg1';
  }

  @override
  String tracks5(Object arg1, Object arg2) {
    return '$arg1 · Chenilles $arg2';
  }

  @override
  String tracks6(Object arg1) {
    return 'Pistes $arg1';
  }

  @override
  String tracks7(Object trackCount, Object arg1) {
    return 'Chenilles $trackCount • $arg1';
  }

  @override
  String tracks8(Object arg1) {
    return 'Pistes $arg1';
  }

  @override
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  ) {
    return 'Pistes $songCount, chansons appréciées par $favoriteCount, listes de lecture $playlistCount';
  }

  @override
  String tracksReadyToRevisit(Object favoritesCount) {
    return 'Les pistes $favoritesCount prêtes à revisiter';
  }

  @override
  String get tracksThatFitTheQuieterSide =>
      'Des pistes qui correspondent au côté le plus silencieux de vos habitudes d’écoute.';

  @override
  String get transparent => 'Transparent';

  @override
  String get treble => 'Aigus';

  @override
  String get trueRandomMayRepeatBeforeList =>
      'Vrai aléatoire (peut se répéter avant la fin de la liste)';

  @override
  String get truncate => 'Tronquer';

  @override
  String get tryAdjustingYourSearchQuery =>
      'Essayez d’ajuster votre requête de recherche';

  @override
  String get tryAgain => 'Réessayez';

  @override
  String get tryAnotherKeywordOrEnableMore =>
      'Essayez un autre mot-clé ou activez plus de catégories';

  @override
  String get tryOriginalSearch => 'Essayez la recherche originale';

  @override
  String get tryPickingALocalImageIf =>
      'Essayez de choisir une image locale si les métadonnées de la version sont rares.';

  @override
  String get turnOff432HzTuningTo =>
      'Désactivez le réglage du 432 Hz pour utiliser le fondu enchaîné';

  @override
  String get turnOff432HzTuningTo2 =>
      'Désactivez le réglage 432 Hz pour utiliser l’alimentation croisée';

  @override
  String get u162ByteSubslotsLlRr =>
      'U16 — Sous-emplacements de 2 octets, LL|RR';

  @override
  String u2022(Object arg1, Object valueLabel) {
    return '$arg1  •  $valueLabel';
  }

  @override
  String u20223(Object arg1, Object gainLabel) {
    return '$arg1  •  $gainLabel';
  }

  @override
  String u2022Bit(Object arg1) {
    return ' • Bit $arg1';
  }

  @override
  String get u324ByteSubslotsLlllRrrr =>
      'U32 — Sous-emplacements de 4 octets, LLLL|RRRR (hérité)';

  @override
  String get u8ByteInterleavedLrlr => 'U8 — LRLR à octets entrelacés';

  @override
  String get u8ByteInterleavedRecommendedDefault =>
      'U8 — octets entrelacés, valeur par défaut recommandée';

  @override
  String get uac2AndEqualizer => 'UAC2 et égaliseur';

  @override
  String get uac2IsNotAvailableOnThis =>
      'UAC2 n’est pas disponible sur cette plateforme';

  @override
  String get uac2NotAvailableOnThisPlatform =>
      'UAC2 non disponible sur cette plateforme';

  @override
  String get uac2Preferences => 'Préférences UAC2';

  @override
  String get uac2PreferencesResetSuccessfully =>
      'Les préférences UAC2 ont été réinitialisées avec succès';

  @override
  String get uiCustomization => 'Personnalisation de l’interface';

  @override
  String get ultra => 'Ultra';

  @override
  String get unableToCheckForUpdatesRight =>
      'Impossible de vérifier les mises à jour pour le moment.';

  @override
  String get unableToLoadPatchNotesRight =>
      'Impossible de charger les notes de mise à jour pour le moment.';

  @override
  String get unableToOpenAllFilesAccess =>
      'Impossible d’ouvrir les paramètres d’accès à tous les fichiers';

  @override
  String get unableToOpenBatteryOptimizationSettings =>
      'Impossible d’ouvrir les paramètres d’optimisation de la batterie';

  @override
  String unavailable(Object featureName) {
    return '$featureName Indisponible';
  }

  @override
  String get unavailable2 => 'Indisponible';

  @override
  String underruns(Object arg1) {
    return 'Sous-utilisation de $arg1';
  }

  @override
  String get undo => 'Annuler';

  @override
  String get unfavorite => 'Supprimer des favoris';

  @override
  String get unfavoriteSelected => 'Supprimer la sélection sélectionnée';

  @override
  String get uniqueArtists => 'Artistes uniques';

  @override
  String get universalCompatibility => 'Compatibilité universelle';

  @override
  String get unknown => 'Inconnu';

  @override
  String get unknownAlbum => 'Album inconnu';

  @override
  String get unknownArtist => 'Artiste inconnu';

  @override
  String get unknownBitrate => 'Débit binaire inconnu';

  @override
  String get unknownFolder => 'Dossier inconnu';

  @override
  String get unknownLastFmError => 'Erreur Last.fm inconnue';

  @override
  String get unknownTitle => 'Titre inconnu';

  @override
  String get unknownTrack => 'Piste inconnue';

  @override
  String unlocked(Object unlocked, Object arg1) {
    return '$unlocked / $arg1 débloqué';
  }

  @override
  String unlocked3(Object _milestonesUnlocked, Object arg1) {
    return '$_milestonesUnlocked / $arg1 débloqué';
  }

  @override
  String get unmute => 'Activer le son';

  @override
  String get unreported => 'Non signalé';

  @override
  String get unsavedChanges => 'Modifications non enregistrées';

  @override
  String get upNext => 'Suivant';

  @override
  String upcomingSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres à suivre',
      one: '$count titre à suivre',
    );
    return '$_temp0';
  }

  @override
  String get update => 'Mise à jour';

  @override
  String get updateAvailable => 'Mise à jour disponible';

  @override
  String get updateAvailableOnThePlayStore =>
      'Mise à jour disponible sur le Play Store.';

  @override
  String get updateNoticeHidden => 'Avis de mise à jour masqué.';

  @override
  String get aNewerFlickBuildOnGithub =>
      'Une version plus récente de Flick est disponible sur GitHub.';

  @override
  String get betaUpdateAvailable => 'Mise à jour bêta disponible';

  @override
  String get betaUpdateSubtitle =>
      'Une version préliminaire est disponible pour test.';

  @override
  String get downloadBetaUpdate => 'Télécharger la bêta';

  @override
  String get getBetaUpdate => 'Obtenez la version bêta depuis GitHub.';

  @override
  String get updateAvailableOnGithub => 'Mise à jour disponible sur GitHub.';

  @override
  String get updateChannel => 'Canal de mise à jour';

  @override
  String get updateChannelStable => 'Versions stables';

  @override
  String get updateChannelStableSubtitle =>
      'Proposer uniquement les versions de Flick entièrement publiées.';

  @override
  String get updateChannelBeta => 'Préversions';

  @override
  String get updateChannelBetaSubtitle =>
      'Proposer uniquement les versions bêta à des fins de test.';

  @override
  String get updateChannelBoth => 'Versions stables et préversions';

  @override
  String get updateChannelBothSubtitle =>
      'Afficher les notifications de mise à jour pour les deux canaux.';

  @override
  String updated(Object arg1) {
    return '$arg1 mis à jour';
  }

  @override
  String updatedAlbumArtFor(Object arg1) {
    return 'Pochette d’album mise à jour pour \"$arg1\".';
  }

  @override
  String updatedAlbumArtFor2(Object arg1) {
    return 'Pochette d’album mise à jour pour \"$arg1\".';
  }

  @override
  String get updates => 'Mises à jour';

  @override
  String get updatesAboutAndSupport => 'Mises à jour, à propos et assistance';

  @override
  String get upload => 'Télécharger';

  @override
  String uploadFailed(Object arg1) {
    return 'Échec du téléchargement ($arg1).';
  }

  @override
  String uploadFailed2(Object e) {
    return 'Échec du téléchargement : $e';
  }

  @override
  String get uploadLogsAsALink =>
      'Télécharger les journaux sous forme de lien ?';

  @override
  String get upnpDlna => 'UPnP / DLNA';

  @override
  String get urbPacket => 'Paquet URB';

  @override
  String get urbTransfer => 'Virement URB';

  @override
  String get urbanEchoes => 'Échos urbains';

  @override
  String get usbAudioClass20Devices =>
      'Les appareils USB Audio Class 2.0 (DAC/AMP externes) sont accessibles localement pour une lecture audio bit-perfect. Aucune information sur l’appareil USB n’est transmise en externe.';

  @override
  String get usbAudioDevice => 'Périphérique audio USB';

  @override
  String get usbAudioDevices => 'Périphériques audio USB';

  @override
  String get usbAudioError => 'Erreur audio USB';

  @override
  String get usbAudioUac2 => 'Audio USB (UAC2)';

  @override
  String get usbBufferDelay => 'Délai du tampon USB';

  @override
  String usbBufferDelayEstimate(int ms) {
    return '≈ $ms ms';
  }

  @override
  String get usbBufferDelayNote =>
      'Audio estimé mis en file dans le tampon USB de Flick. Exclut le traitement Android, le transfert USB et la latence du DAC.';

  @override
  String get usbDacAutoBitPerfectOffers =>
      'USB DAC offre une réinitialisation automatique bit-perfect.';

  @override
  String get usbDacsHeadphonesAndReferenceGear =>
      'DAC USB, écouteurs et équipement de référence pour tester et améliorer la qualité de lecture.';

  @override
  String get usbDeviceAccess => 'Accès au périphérique USB';

  @override
  String get usbNotConnected => 'USB non connecté';

  @override
  String get usbRouteVolume => 'Volume d’itinéraire USB';

  @override
  String get usbStorageNotConnected => 'Stockage USB non connecté';

  @override
  String get usbVolume => 'Volume USB';

  @override
  String get usbVolumeInSettings => 'Volume USB dans les paramètres';

  @override
  String get usbVolumeOnHome => 'Volume USB sur Accueil';

  @override
  String get useAFixed48khz16bitOutput =>
      'Utilisez une sortie fixe de 48 kHz/16 bits pour une meilleure compatibilité';

  @override
  String get useAaudioDirectlyLowestLatencyOn =>
      'Utilisez directement AAudio. Latence la plus faible sur Android 8.1 et versions ultérieures.';

  @override
  String get useAlbumArtAsBackground =>
      'Utiliser la pochette de l’album comme arrière-plan';

  @override
  String get useAutoSource => 'Utiliser la source automatique';

  @override
  String get useCurrentTime => 'Utiliser l’heure actuelle';

  @override
  String get useExistingFile => 'Utiliser le fichier existant';

  @override
  String get useExistingFileInTheLyrics =>
      '- \"Utiliser un fichier existant\" dans le panneau des paroles relie un fichier `.lrc`, `.txt` ou `.xml`.\n- Si certaines lignes ne sont pas tamponnées, Flick remplit automatiquement leurs horaires.\n- Enregistrez les écritures à côté de la chanson lorsque cela est possible, sinon Flick stocke une copie liée.';

  @override
  String get useFilesystemLevelScanningInsteadOf =>
      'Utilisez l’analyse au niveau du système de fichiers au lieu de MediaStore pour une précision totale des balises';

  @override
  String get useMmSsCcEG => 'Utilisez mm:ss.cc, par ex. 01:23.45';

  @override
  String get useTheCurrentAudioFileS =>
      'Utiliser le nom du fichier audio actuel lors de l’enregistrement des paroles en interne';

  @override
  String get useTheDefaultMonochromeTheme =>
      'Utilisez le thème monochrome par défaut.';

  @override
  String get useTheHighestFixedOutputRate =>
      'Utilisez le débit de sortie fixe et la profondeur de bits les plus élevés disponibles';

  @override
  String get useTheLegacyOpenslEsBackend =>
      'Utilisez l’ancien backend OpenSL ES. Solution de dépannage pour les appareils plus anciens ou problématiques.';

  @override
  String get useTheListSongsBrowser =>
      'Utilisez le navigateur de liste de chansons';

  @override
  String get useTheOrbitalSongsBrowser =>
      'Utilisez le navigateur de chansons orbitales';

  @override
  String get useTheVerifiedDirectUsbPath =>
      'Contourne les traitements logiciels pris en charge et demande le chemin USB direct, afin de préserver le signal numérique d’origine pour un DAC externe.';

  @override
  String get userToken => 'Jeton utilisateur';

  @override
  String get username => 'Nom d’utilisateur';

  @override
  String using(Object arg1) {
    return 'Utilisation de $arg1';
  }

  @override
  String using2(Object arg1) {
    return 'Utilisation de $arg1';
  }

  @override
  String get variableBitrateLowLatency =>
      'Débit binaire variable, faible latence';

  @override
  String get variousArtists2 => 'Artistes variés';

  @override
  String get velvetNoir => 'Velours Noir';

  @override
  String get vendorId => 'ID du fournisseur';

  @override
  String get verboseDartRustAndCrashLogs =>
      'Verbose Dart, Rust et journaux de crash';

  @override
  String get verified => 'Résultat des vérifications';

  @override
  String version(Object kAppVersion) {
    return 'Version $kAppVersion';
  }

  @override
  String version2(Object arg1) {
    return 'Version $arg1';
  }

  @override
  String get verticalBarsClassicSpectrumAnalyzer =>
      'Barres verticales — analyseur de spectre classique';

  @override
  String get verticalBarsThatAnimateAcrossThe =>
      'Barres verticales qui s’animent sur l’écran.';

  @override
  String get verticalPosition => 'Position verticale';

  @override
  String get vibrant => 'Vibrant';

  @override
  String get viewAsGrid => 'Afficher sous forme de grille';

  @override
  String get viewAsList => 'Afficher sous forme de liste';

  @override
  String get viewMetadata => 'Afficher les métadonnées';

  @override
  String get viewOnboarding => 'Voir l’intégration';

  @override
  String get viewQueue => 'Afficher la file d’attente';

  @override
  String get visualizer => 'Visualisation';

  @override
  String get visualizerAlbumColorsDescription =>
      'Utiliser les couleurs de la pochette de l’album ; sinon, utiliser une seule couleur';

  @override
  String get visualizerAnimationsOffApp =>
      'Les animations sont désactivées dans Flick. Activez-les dans Réglages → Interface → Animations pour animer le visualiseur.';

  @override
  String get visualizerAnimationsOffSystem =>
      '« Supprimer les animations » est activé dans les réglages d’accessibilité Android. Le visualiseur reste immobile jusqu’à la réactivation des animations.';

  @override
  String get visualizerAnimationsOffTitle => 'Le visualiseur est en pause';

  @override
  String get visualizerUnavailableBitPerfectTitle =>
      'Visualiseur indisponible en mode bit-perfect';

  @override
  String get visualizerUnavailableBitPerfectBody =>
      'Le mode bit-perfect contourne le traitement sur le chemin USB direct, il n’y a donc pas de flux traité à analyser. Passez au Moteur haute qualité de Flick pour utiliser le visualiseur en direct.';

  @override
  String get visualizerSwitchToHighQuality =>
      'Passer au Moteur haute qualité de Flick';

  @override
  String get visualizerKeepBitPerfect => 'Conserver le bit-perfect';

  @override
  String get visualizerSourceLiveFft => 'Source : FFT en direct (Rust)';

  @override
  String get visualizerSourceRustBody =>
      'Calculé à partir du flux PCM du Moteur haute qualité de Flick. Aucune autorisation de microphone n’est nécessaire.';

  @override
  String get visualizerSourceLiveAndroid => 'Source : direct (Android)';

  @override
  String get visualizerSourceUnavailable => 'Source : indisponible';

  @override
  String get visualizerSourceDsdUnavailable =>
      'Source : indisponible pour le DSD';

  @override
  String get visualizerStandardMicTitle => 'Autorisation microphone requise';

  @override
  String get visualizerStandardMicBody =>
      'Le visualiseur Android lit le mix de sortie de Standard (just_audio). Flick n’enregistre ni ne stocke l’audio. Le Moteur haute qualité de Flick utilise sa propre FFT et n’a pas besoin de cette autorisation.';

  @override
  String get visualizerUnavailableDsdTitle =>
      'Visualiseur indisponible pour le DSD';

  @override
  String get visualizerUnavailableDsdBody =>
      'Le DSD natif et DoP est envoyé directement à votre DAC ; il n’y a donc aucun flux PCM à analyser. Le visualiseur revient pour les pistes PCM.';

  @override
  String get visualizerPermissionDenied =>
      'L’autorisation microphone a été refusée. Le visualiseur Android ne peut pas lire la sortie de Standard (just_audio) sans elle.';

  @override
  String get visualizerPausedBitPerfect =>
      'Visualiseur en pause en mode bit-perfect.';

  @override
  String get visualizerPausedDsd => 'Visualiseur en pause pour la lecture DSD.';

  @override
  String get visualizerBlocks => 'Blocs de décoloration';

  @override
  String get visualizerBlocksDescription =>
      'Barres segmentées avec des traînées qui s’estompent doucement';

  @override
  String get visualizerColors => 'Couleurs';

  @override
  String get visualizerMonochrome => 'Monochrome';

  @override
  String get visualizerMonochromeDescription =>
      'Blanc et gris, indépendant de la pochette de l’album';

  @override
  String get visualizerRainbow => 'Arc-en-ciel';

  @override
  String get visualizerRainbowDescription =>
      'Un spectre de couleurs à travers le visualiseur';

  @override
  String get visuals => 'Visuels';

  @override
  String get volume => 'Volume';

  @override
  String get volumeControl => 'Contrôle du volume';

  @override
  String get volumeDipsWhileNotificationSoundsPlay =>
      'Le volume baisse pendant la lecture des sons de notification';

  @override
  String get volumeIsFixedWhileBitPerfect =>
      'Le volume est fixe en sortie bit-perfect lorsque le réglage matériel du volume USB n’est pas disponible. Utilisez les commandes physiques de l’appareil ou lisez en PCM avec le mode bit-perfect désactivé.';

  @override
  String get volumeIsFixedWhileBitPerfect2 =>
      'Le volume est fixe en sortie bit-perfect lorsque le réglage matériel du volume USB n’est pas disponible. Utilisez les commandes physiques de l’appareil ou lisez en PCM avec le mode bit-perfect désactivé.';

  @override
  String get directUsbFormatNotice =>
      'Un USB DAC direct est enregistré. Direct USB contourne le mixeur et le volume du système du Android. Le format affiché est le format de contenu demandé, et non un débit de sortie DAC mesuré.';

  @override
  String get usbVolumeSafetyPaused =>
      'Le volume du DAC n’a pas pu être confirmé. Appuyez sur Lecture pour réessayer à un niveau faible. Si cela échoue encore, reconnectez le DAC.';

  @override
  String get usbHardwareVolumeUnavailable =>
      'Le réglage matériel du volume USB n’est pas disponible dans Flick. En sortie bit-perfect, utilisez les commandes physiques de l’appareil. Pour régler le volume dans l’application, lisez en PCM avec le mode bit-perfect désactivé.';

  @override
  String usbHardwareVolumeError(String reason) {
    return 'Volume matériel USB : $reason\nIl y a';
  }

  @override
  String wAgo(Object arg1) {
    return '${arg1}w';
  }

  @override
  String get waitingForBrowserAuthorization =>
      'En attente de l’autorisation du navigateur...';

  @override
  String get waitingForPlayback => 'En attente de lecture';

  @override
  String was(Object arg1) {
    return 'était : $arg1';
  }

  @override
  String get wave => 'Vague';

  @override
  String get waveform => 'Forme d’onde';

  @override
  String get waveformHeight => 'Hauteur de la forme d’onde';

  @override
  String get waveformHeightDescription =>
      'Réglez la hauteur des barres de la forme d’onde.';

  @override
  String get waveformSeekbar => 'Barre de progression avec forme d’onde';

  @override
  String weLlKeepTheBestQuality(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies',
      one: 'une copie',
    );
    return 'Nous conserverons la version de meilleure qualité de chaque groupe (pochette, puis débit le plus élevé) et retirerons $_temp0. Les fichiers sur le disque ne seront pas supprimés.';
  }

  @override
  String weLlKeepYourCheckedVersion(int kept, int removed) {
    String _temp0 = intl.Intl.pluralLogic(
      kept,
      locale: localeName,
      other: 'les $kept versions cochées',
      one: 'la version cochée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      removed,
      locale: localeName,
      other: 'les $removed autres copies',
      one: 'l’autre copie',
    );
    return 'Nous conserverons $_temp0 et retirerons $_temp1 de votre bibliothèque. Les fichiers audio sur le disque ne seront pas supprimés.';
  }

  @override
  String get webdav => 'WebDAV';

  @override
  String get weekly => 'Hebdomadaire';

  @override
  String get welcomeBackLetSStartA => 'Bon retour – commençons une séquence.';

  @override
  String get welcomeToFlick => 'Bienvenue sur Flick !';

  @override
  String get whatItShows => 'Ce que ça montre';

  @override
  String get whatSNew => 'Quoi de neuf';

  @override
  String get whenBitPerfectOutputIs =>
      'Lorsque la sortie bit-perfect est active, une capsule affiche la fréquence d’échantillonnage et la profondeur de bits envoyées à votre DAC.';

  @override
  String get whenYouPlayOverBluetoothAndroid =>
      'Lors d’une écoute en Bluetooth, Android négocie le codec avec le casque ou l’enceinte.';

  @override
  String get whereShouldTheLrcFileBe =>
      'Où doit être enregistré le fichier .lrc ?';

  @override
  String get whereTheFocalSongSitsVertically =>
      'Où la chanson focale se trouve verticalement';

  @override
  String get whereYourMoneyGoes => 'Où va votre argent';

  @override
  String get whisperWorld => 'Monde murmurant';

  @override
  String get whisperedSecrets => 'Secrets murmurés';

  @override
  String get white => 'Blanc';

  @override
  String get wholeAlbum => 'Album entier';

  @override
  String get whyDonate => 'Pourquoi faire un don';

  @override
  String wide(Object amount) {
    return '$amount% de largeur';
  }

  @override
  String get widgets => 'Widgets';

  @override
  String get width => 'Largeur';

  @override
  String get wildWeather => 'Météo sauvage';

  @override
  String get willBeRemoved => 'Sera supprimé';

  @override
  String get willKeep => 'Gardera';

  @override
  String get wiredOutput => 'Sortie filaire';

  @override
  String word(Object arg1, Object arg2) {
    return 'Mot $arg1 · \"$arg2\"';
  }

  @override
  String word2(Object arg1, Object token) {
    return 'Mot $arg1 · \"$token\"';
  }

  @override
  String get wordSync => 'Synchronisation des mots';

  @override
  String get wordSyncModeKaraoke => 'Mode Word Sync (karaoké)';

  @override
  String wordTimelineLine(Object arg1) {
    return 'Chronologie Word · Ligne $arg1';
  }

  @override
  String get wrapAroundAndQueueBehavior =>
      'Comportement de bouclage et de file d’attente';

  @override
  String get wrapAroundQueue => 'File d’attente en boucle';

  @override
  String get writeADescription => 'Écrivez une description';

  @override
  String x(Object min) {
    return '${min}x';
  }

  @override
  String x2(Object max) {
    return '${max}x';
  }

  @override
  String x3(Object currentSpeed) {
    return '${currentSpeed}x';
  }

  @override
  String yAgo(Object arg1) {
    return '${arg1}y';
  }

  @override
  String get year => 'Année';

  @override
  String get releaseYear => 'Année de sortie';

  @override
  String get yearly => 'Annuel';

  @override
  String get yesterday => 'Hier';

  @override
  String get youAlreadyHaveTheLatestFlick =>
      'Vous disposez déjà de la dernière version de Flick';

  @override
  String get youAlreadyHaveTheLatestPlay =>
      'Vous disposez déjà de la dernière version du Play Store';

  @override
  String get youCanAlsoChangeTheCodec =>
      'Vous pouvez également modifier le codec dans les options du développeur Android sous « Codec audio Bluetooth ».';

  @override
  String get youCustomizedWhichVersionsToKeep =>
      'Vous avez personnalisé les versions à conserver. Bien, vous avez le contrôle.';

  @override
  String get youHaveUnsavedChangesAreYou =>
      'Vous avez des modifications non enregistrées. Êtes-vous sûr de vouloir les supprimer ?';

  @override
  String get youHaveUnsavedLyricEditsLeave =>
      'Vous avez des modifications de paroles non enregistrées. Quitter Sync Studio sans enregistrer ?';

  @override
  String get youReOffline => 'Vous êtes hors ligne';

  @override
  String get youReOfflineSomeOnlineFeatures =>
      'Vous êtes hors ligne. Certaines fonctionnalités en ligne peuvent ne pas fonctionner.';

  @override
  String get youVeHitTheThresholdKeep =>
      'Vous avez atteint le seuil, continuez comme ça !';

  @override
  String get yourCollectionAtAGlance => 'Votre collection en un coup d’œil';

  @override
  String get yourCustomCollections => 'Vos collections personnalisées';

  @override
  String get yourHeaviestRotationRightNow =>
      'Votre rotation la plus lourde en ce moment';

  @override
  String get yourLatestLibraryScans => 'Vos dernières analyses de bibliothèque';

  @override
  String get yourLibrary => 'Votre bibliothèque';

  @override
  String get yourLibraryAtAGlance => 'Votre bibliothèque en un coup d’œil';

  @override
  String get yourLibraryIsTidyWeLl =>
      'Votre bibliothèque est bien rangée. Nous vous informerons si de nouveaux doublons apparaissent après la prochaine analyse.';

  @override
  String get yourListeningHistoryIsStillYours =>
      'Votre historique d’écoute vous appartient toujours. Essayez de le charger à nouveau.';

  @override
  String get yourListensWillRemainOnListenbrainz =>
      'Vos écoutes resteront sur ListenBrainz, mais Flick cessera de les soumettre.';

  @override
  String get yourLogsAreUploadedToDpaste =>
      'Vos journaux sont téléchargés sur dpaste.com en tant que lien non répertorié qui expire dans 30 jours. Toute personne avec laquelle vous partagez le lien peut les lire : les journaux peuvent contenir des chemins de fichiers et des détails sur les appareils.';

  @override
  String get yourMonthlyRecapNeedsABit =>
      'Votre récapitulatif mensuel a besoin d’un peu plus de temps d’écoute ce mois-ci.';

  @override
  String get yourMostReplayedTrack => 'Votre morceau le plus rejoué';

  @override
  String get yourMusicIsBeingScrobbled =>
      'Votre musique est en cours de scrobble';

  @override
  String get yourMusicIsBeingSubmitted =>
      'Votre musique est en cours de soumission';

  @override
  String get yourMusicOnRepeat => 'Votre musique. En répétition.';

  @override
  String get yourNewAudioEngineIsReady =>
      'Votre nouveau moteur audio est prêt. Redémarrez Flick pour l’appliquer.';

  @override
  String get yourNextFavoriteIsWaiting => 'Votre prochain favori vous attend.';

  @override
  String get yourNextFavoriteNisWaiting => 'Votre prochain favori\nattend.';

  @override
  String get yourPlaylists => 'Vos listes de lecture';

  @override
  String get yourScrobblingHistoryWillRemainOn =>
      'Votre historique de scrobble restera sur Last.fm, mais Flick cessera d’envoyer des scrobbles.';

  @override
  String get yourSessionHistory => 'Historique de vos sessions';

  @override
  String get yourWeeklyRecapAppearsOnceYou =>
      'Votre récapitulatif hebdomadaire apparaît une fois que vous commencez à écouter cette semaine.';

  @override
  String get eqPresetUnsupportedSettings =>
      'Ce préréglage utilise des valeurs, types de filtre ou nombres de bandes non pris en charge.';

  @override
  String eqPresetInvalidFilter(String line) {
    return 'Ligne de filtre invalide : $line';
  }

  @override
  String eqPresetUnsupportedFilter(String type) {
    return 'Type de filtre non pris en charge : $type';
  }

  @override
  String eqPresetDuplicateFilter(String number) {
    return 'Numéro de filtre en double : $number';
  }

  @override
  String eqPresetMissingGain(String number) {
    return 'La valeur de gain du filtre $number est manquante.';
  }

  @override
  String eqPresetValueAdjusted(String field, String value, String adjusted) {
    return '$field : $value ajusté à $adjusted';
  }

  @override
  String get yourYearlyRecapFillsInAs =>
      'Votre récapitulatif annuel se remplit au fur et à mesure que vous continuez à écouter tout au long de l’année.';

  @override
  String get audioAnalysis => 'Analyse audio';

  @override
  String get audioAnalysisSubtitle =>
      'Mesures en lecture seule effectuées sur le fichier source.';

  @override
  String get analyzeTrack => 'Analyser la piste';

  @override
  String get analyzeTrackDescription =>
      'Mesure les niveaux, la sonie et le spectre du fichier source. La lecture et les métadonnées ne sont pas modifiées.';

  @override
  String get audioAnalysisAnalyzing => 'Analyse…';

  @override
  String get audioAnalysisCancel => 'Annuler';

  @override
  String get audioAnalysisCancelled => 'Analyse annulée.';

  @override
  String get audioAnalysisBusy =>
      'Une autre analyse de piste est en cours. Réessayez dans un instant.';

  @override
  String get audioAnalysisRetry => 'Analyser à nouveau';

  @override
  String get audioAnalysisFailed =>
      'L’analyse a échoué. Le fichier est peut-être illisible.';

  @override
  String get audioAnalysisUnsupportedFormat =>
      'Ce format n’est pas encore pris en charge par l’analyse de la source.';

  @override
  String get audioAnalysisUnsupportedMultichannel =>
      'L’analyse de la source prend en charge uniquement les fichiers mono et stéréo.';

  @override
  String get audioAnalysisUnavailable =>
      'L’analyse n’est pas disponible pour cette piste.';

  @override
  String get audioAnalysisNoAudioStream =>
      'Aucun flux audio décodable n’a été trouvé.';

  @override
  String get audioAnalysisUnreadable => 'Le fichier n’a pas pu être ouvert.';

  @override
  String get audioAnalysisNoSamples =>
      'Le fichier ne contient aucun échantillon audio.';

  @override
  String get audioAnalysisLocalOnly =>
      'L’analyse de la source est disponible uniquement pour les fichiers locaux.';

  @override
  String get audioAnalysisCueUnsupported =>
      'Les pistes CUE ne sont pas encore prises en charge. Analysez plutôt le fichier source.';

  @override
  String get audioAnalysisDocumentProviderUnsupported =>
      'Les fichiers ouverts via un fournisseur de documents ne peuvent pas être analysés.';

  @override
  String get audioAnalysisFileSection => 'Fichier';

  @override
  String get audioAnalysisLevelsSection => 'Niveaux';

  @override
  String get audioAnalysisLoudnessSection => 'Sonie';

  @override
  String get audioAnalysisSilenceSection => 'Silence';

  @override
  String get audioAnalysisReplayGainSection => 'ReplayGain';

  @override
  String get audioAnalysisSpectrogramSection => 'Spectrogramme';

  @override
  String get audioAnalysisDuration => 'Durée décodée';

  @override
  String get audioAnalysisFileSize => 'Taille du fichier';

  @override
  String get audioAnalysisPeak => 'Crête';

  @override
  String get audioAnalysisRms => 'RMS';

  @override
  String get audioAnalysisCrest => 'Facteur de crête';

  @override
  String get audioAnalysisBalance => 'Équilibre';

  @override
  String get audioAnalysisSideMid => 'Côté / milieu';

  @override
  String get audioAnalysisIntegratedLoudness => 'Sonie intégrée';

  @override
  String get audioAnalysisLoudnessRange => 'Plage de sonie';

  @override
  String get audioAnalysisTruePeak => 'Crête réelle';

  @override
  String get audioAnalysisHeadroom => 'Marge sous la crête réelle';

  @override
  String get audioAnalysisDynamicRange => 'Plage dynamique (est.)';

  @override
  String get audioAnalysisSuggestedGain => 'Gain de piste suggéré';

  @override
  String audioAnalysisSuggestedGainTarget(String target) {
    return 'Pour une cible de $target LUFS ; à titre indicatif uniquement, jamais appliqué.';
  }

  @override
  String get audioAnalysisClipping => 'Contrôle d’écrêtage des échantillons';

  @override
  String get audioAnalysisClippingNone => 'Aucun';

  @override
  String audioAnalysisClippingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échantillons à pleine échelle ou au-delà',
      one: '1 échantillon à pleine échelle ou au-delà',
    );
    return '$_temp0';
  }

  @override
  String get audioAnalysisLeadingSilence => 'Silence initial';

  @override
  String get audioAnalysisTrailingSilence => 'Silence final';

  @override
  String get audioAnalysisAllSilent =>
      'La piste entière est sous le seuil de silence (−60 dBFS).';

  @override
  String get audioAnalysisReplayGainTag => 'Gain de la balise';

  @override
  String get audioAnalysisReplayGainPeak => 'Crête de la balise';

  @override
  String get audioAnalysisNoTag => 'Aucune balise ReplayGain';

  @override
  String get audioAnalysisNotApplied =>
      'La balise n’est pas appliquée à ces mesures.';

  @override
  String get audioAnalysisSpectrogramUnavailable =>
      'Pas assez d’audio pour un spectrogramme.';

  @override
  String get audioAnalysisSpectrogramCaption =>
      '0 dBFS à −120 dBFS · piste entière';

  @override
  String get audioAnalysisSourceNote =>
      'Mesuré à partir d’un décodage séparé du fichier source. Certains formats incluent un remplissage du décodeur, qui peut affecter la durée et les mesures de silence. La lecture, le DSP et les métadonnées restent inchangés.';

  @override
  String get integrationsPrivacyNoteTitle => 'Ce que ces services reçoivent';

  @override
  String get integrationsPrivacyNoteSubtitle =>
      'Uniquement ce que vous activez. Touchez pour plus de détails.';

  @override
  String get integrationsPrivacySheetTitle => 'Ce qui quitte cet appareil';

  @override
  String get integrationsPrivacyIntro =>
      'Flick n’a ni compte ni cloud. Les données vont uniquement aux services que vous connectez.';

  @override
  String get integrationsLastFmHeading => 'Last.fm';

  @override
  String get integrationsLastFmBody =>
      'Lorsque vous scrobblez, Flick envoie le titre de la piste, l’artiste, l’album et l’heure de lecture à Last.fm. Votre clé de connexion est stockée chiffrée sur ce téléphone.';

  @override
  String get integrationsListenBrainzHeading => 'ListenBrainz';

  @override
  String get integrationsListenBrainzBody =>
      'Lorsque vous écoutez, Flick envoie les mêmes détails d’écoute à ListenBrainz. Votre jeton est stocké chiffré sur ce téléphone.';

  @override
  String get integrationsAppleMusicHeading => 'Catalogue Apple Music';

  @override
  String get integrationsAppleMusicBody =>
      'Les noms d’album, d’artiste et de chanson sont envoyés à Apple lorsque Flick recherche une pochette ou des métadonnées. Aucun compte ni mot de passe Apple n’est utilisé.';

  @override
  String get integrationsDisconnectHeading => 'Après la déconnexion';

  @override
  String get integrationsDisconnectBody =>
      'Flick cesse d’envoyer de nouvelles données. Les scrobbles passés restent sur le service jusqu’à ce que vous les supprimiez.';

  @override
  String get networkPrivacyNoteTitle => 'Fonctionnement des connexions';

  @override
  String get networkPrivacyNoteSubtitle =>
      'Connexion directe, identifiants stockés. Touchez pour plus de détails.';

  @override
  String get networkPrivacySheetTitle => 'Votre serveur, vos données';

  @override
  String get networkPrivacyIntro =>
      'Flick se connecte directement au serveur que vous ajoutez. Rien ne transite par un serveur Flick.';

  @override
  String get networkCredentialsHeading => 'Connexion';

  @override
  String get networkCredentialsBody =>
      'Les noms d’utilisateur, mots de passe et jetons d’accès sont stockés chiffrés sur ce téléphone, et non en texte brut.';

  @override
  String get networkLibraryHeading => 'Bibliothèque';

  @override
  String get networkLibraryBody =>
      'La synchronisation copie les détails des chansons et les pochettes sur ce téléphone. L’audio reste sur votre serveur et est lu sur le réseau.';

  @override
  String get networkHttpHeading => 'HTTP simple';

  @override
  String get networkHttpBody =>
      'Avec HTTP, vos identifiants et données d’écoute peuvent être lus par d’autres personnes sur ce réseau. Utilisez HTTPS lorsque le serveur le prend en charge. N’autorisez HTTP que pour un réseau de confiance.';

  @override
  String get networkRemovalHeading => 'Suppression d’un serveur';

  @override
  String get networkRemovalBody =>
      'La suppression efface de ce téléphone les identifiants enregistrés et les chansons synchronisées. Cela ne modifie rien sur le serveur.';

  @override
  String get networkBackupHeading => 'Sauvegarde et transfert';

  @override
  String get networkBackupBody =>
      'La sauvegarde Android et le transfert de téléphone à téléphone ignorent les identifiants enregistrés et la base de données de Flick. Ajoutez à nouveau le serveur sur un nouveau téléphone. Votre musique reste sur le serveur.';

  @override
  String get castPrivacyNoteTitle => 'Ce que le récepteur peut voir';

  @override
  String get castPrivacyNoteSubtitle =>
      'Liens temporaires vers les pistes, pas votre mot de passe. Touchez pour plus de détails.';

  @override
  String get castPrivacySheetTitle => 'Gestion des accès lors de la diffusion';

  @override
  String get castPrivacyIntro =>
      'La diffusion envoie la lecture de ce téléphone vers l’appareil que vous choisissez.';

  @override
  String get castLinkHeading => 'Serveurs connectés';

  @override
  String get castLinkBody =>
      'Le récepteur reçoit de ce téléphone un lien temporaire pour la piste en cours. Il ne reçoit jamais le mot de passe ni le jeton du serveur.';

  @override
  String get castOpenHeading => 'Sources ouvertes';

  @override
  String get castOpenBody =>
      'Les pistes UPnP se chargent directement depuis cette source. Les identifiants de votre serveur ne sont pas utilisés.';

  @override
  String get castDownloadHeading => 'Avant la lecture';

  @override
  String get castDownloadBody =>
      'Les pistes provenant de serveurs connectés peuvent être entièrement téléchargées avant le début de la diffusion, car le récepteur ne peut pas utiliser les identifiants du serveur.';

  @override
  String get castStopHeading => 'Arrêt';

  @override
  String get castStopBody =>
      'Changer de piste, arrêter la diffusion ou se déconnecter ferme l’ancien lien.';

  @override
  String get discordRichPresence => 'Discord Rich Presence';

  @override
  String get discordRichPresenceSubtitle =>
      'Affichez ce que vous écoutez sur votre profil Discord. Touchez pour plus d’informations et les étapes de configuration.';

  @override
  String get discordPresenceSheetIntro =>
      'Affichez la piste, l’artiste, l’album, la pochette et le temps écoulé sur votre profil Discord.';

  @override
  String get discordPresenceSetupHeading => 'Configuration';

  @override
  String get discordPresenceSetupBody =>
      '1. Installez l’application Discord pour Android et connectez-vous sur cet appareil.\n2. Lancez une piste dans Flick.\n3. Activez Discord Rich Presence.\n4. Ouvrez votre profil Discord pour vérifier. La mise en pause ou l’arrêt efface l’affichage.\n\nSi l’option reste indisponible, cette version a été compilée sans le SDK Discord Social. Une compilation personnalisée nécessite discord_partner_sdk.aar (SDK Social 1.10.18247 ou version ultérieure ; dernière version 1.11.24259 en novembre 2026) et un identifiant d’application Discord.';

  @override
  String get discordPresenceHowItWorksHeading => 'Fonctionnement';

  @override
  String get discordPresenceHowItWorksBody =>
      'Installez et connectez-vous à l’application Discord pour Android sur cet appareil. Lancez une piste, puis activez cette option. Votre profil Discord affiche la piste, l’artiste, l’album, la pochette et le temps écoulé. La mise en pause ou l’arrêt efface l’affichage.';

  @override
  String get discordPresencePrivacyHeading => 'Confidentialité';

  @override
  String get discordPresenceDocsHeading => 'Documentation officielle Discord';

  @override
  String get discordPresenceDocsMobileLabel => 'SDK Discord Social sur mobile';

  @override
  String get discordPresenceDocsPresenceLabel =>
      'Rich Presence sans authentification';

  @override
  String get discordPresenceDocsReleasesLabel =>
      'Notes de version du SDK Social';

  @override
  String get integrationsDiscordHeading => 'Discord';

  @override
  String get integrationsDiscordBody =>
      'Pendant la lecture, Flick envoie à Discord la piste, l’artiste, l’album et la pochette en cours, ainsi qu’un minuteur en direct. Si la pochette est stockée uniquement sur votre appareil, Flick recherche l’album via l’API publique Apple iTunes Search. Rien n’est envoyé tant que vous n’activez pas cette option.';

  @override
  String get showOutlineBorders => 'Afficher les bordures';

  @override
  String get showOutlineBordersDescription =>
      'Dessine des bordures autour des cartes, barres et commandes';

  @override
  String get outlineBordersDisabledGlobally =>
      'Activez d’abord Afficher les bordures dans les réglages Interface.';

  @override
  String get networkIntegrations => 'Intégrations réseau';

  @override
  String get networkIntegrationsBody =>
      'Les intégrations facultatives envoient des données directement aux services que vous activez : Last.fm, ListenBrainz, vos serveurs Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB, les paroles LRCLib, Discord Rich Presence et les récepteurs de diffusion. Ces services reçoivent les données de requête nécessaires à la fonctionnalité, ainsi que des données techniques standard comme votre adresse IP et l’heure de la requête. Flick n’exploite aucun serveur qui reçoit votre bibliothèque ou vos données d’écoute.';

  @override
  String get otherDevicePermissions => 'Autres autorisations de l’appareil';

  @override
  String get otherDevicePermissionsBody =>
      'Les notifications et services de premier plan maintiennent la lecture et affichent les commandes. L’accès Bluetooth permet d’identifier les appareils et codecs connectés. L’autorisation de superposition alimente le mini-lecteur flottant. L’autorisation microphone est utilisée uniquement pour le visualiseur et la capture de lecture facultative du routeur d’applications, jamais pour enregistrer avec le microphone. La projection multimédia est utilisée uniquement pour la capture facultative du routeur d’applications. Vous pouvez refuser les autorisations facultatives, mais certaines fonctionnalités seront indisponibles.';

  @override
  String get privacyContact => 'Contact';

  @override
  String get privacyContactBody =>
      'Des questions ou des préoccupations ? Ouvrez un ticket pour les problèmes et les améliorations concrètes, ou une discussion pour les sujets ouverts, sur github.com/moss-apps/Flick. Vous pouvez aussi écrire à moss_apps@proton.me. Pour les vulnérabilités de sécurité, utilisez le processus de signalement privé décrit dans SECURITY.md.';

  @override
  String get hearingSafetyTitle => 'Volume réduit pour protéger votre audition';

  @override
  String hearingSafetyBodyPercent(int percent) {
    return 'Pour protéger votre audition, Flick a réglé le volume à $percent % pour cet appareil. Vous pouvez l’augmenter à tout moment.';
  }

  @override
  String hearingSafetyBodyPercentDb(int percent, String db) {
    return 'Pour protéger votre audition, Flick a réglé le volume à $percent % ($db dB) pour cet appareil. Vous pouvez l’augmenter à tout moment.';
  }

  @override
  String get hearingSafetyGotIt => 'J’ai compris';

  @override
  String get usbDacCompatibility => 'Compatibilité des DAC USB';

  @override
  String get usbDacCompatibilitySubtitle =>
      'Voir quels DAC ont été testés avec Flick par la communauté';

  @override
  String get usbDacCompatibilityScope =>
      'Retours de la communauté sur Discord et GitHub. Les résultats peuvent varier selon l’appareil, le firmware et le mode de lecture. Les DAC absents de cette liste peuvent tout de même fonctionner.';

  @override
  String get usbDacCompatibilityReportedWorking => 'Fonctionnement signalé';

  @override
  String usbDacCompatibilityReportedOn(String devices) {
    return 'Signalé sur $devices';
  }

  @override
  String usbDacCompatibilityStereoReport(String mode, String device) {
    return '$mode en stéréo avec $device';
  }

  @override
  String get usbDacCompatibilityReportDetails =>
      'Dans votre retour, indiquez le modèle du DAC, votre appareil et sa version d’Android, la version de Flick, le mode de lecture (PCM, DoP ou DSD natif) et le résultat observé.';

  @override
  String get usbDacCompatibilityShareResult => 'Partagez votre retour';

  @override
  String get usbDacCompatibilityMyDacWorks => 'Mon DAC fonctionne';

  @override
  String get usbDacCompatibilityMyDacDoesNotWork => 'Mon DAC ne fonctionne pas';

  @override
  String get usbDacCompatibilityGitHubDiscussions => 'Discussions GitHub';

  @override
  String get usbDacCompatibilityGitHubIssues => 'Tickets GitHub';

  @override
  String experimentalDsdTitle(String rate) {
    return 'Lecture expérimentale en $rate';
  }

  @override
  String experimentalDsdBody(String rate) {
    return 'Flick peut décoder les sources $rate, mais la lecture à cette résolution n’a pas encore été vérifiée sur un matériel compatible.';
  }

  @override
  String get experimentalDsdSymptoms =>
      'Vous pouvez entendre des coupures, de la distorsion ou aucun son. Commencez à faible volume avant de continuer.';

  @override
  String experimentalDsdOncePerResolution(String rate) {
    return 'Cet avertissement apparaît une fois pour $rate. Si vous annulez, Flick vous le redemandera la prochaine fois que vous lirez une piste $rate.';
  }

  @override
  String get experimentalDsdCancel => 'Annuler';

  @override
  String get experimentalDsdContinue => 'Lire quand même';

  @override
  String get experimentalDsdBadge => 'Expérimental';

  @override
  String get experimentalDsdSignalPathHint =>
      'La lecture à cette résolution n’a pas encore été vérifiée sur un matériel. Touchez pour plus de détails.';

  @override
  String experimentalDsdAutoPlayNotice(String rate) {
    return '$rate est expérimental et n’a pas été vérifié sur un matériel.';
  }

  @override
  String get experimentalDsdDetails => 'Détails';

  @override
  String get tvListeningTitle => 'Écoute TV';

  @override
  String get tvListeningSubtitle =>
      'Expérimental · Recevez l’audio du téléviseur par votre réseau local et écoutez-le sur des écouteurs filaires.';

  @override
  String get tvListeningReceiverSection => 'Récepteur';

  @override
  String get tvListeningStatusSection => 'État';

  @override
  String get tvListeningSession => 'Session';

  @override
  String get tvListeningHelpSection => 'Bon à savoir';

  @override
  String get tvListeningStart => 'Démarrer l’écoute';

  @override
  String get tvListeningStop => 'Arrêter l’écoute';

  @override
  String get tvListeningStarting => 'Démarrage du récepteur…';

  @override
  String get tvListeningWaiting => 'En attente du relais TV';

  @override
  String get tvListeningReceiving => 'Réception de l’audio TV';

  @override
  String get tvListeningStopping => 'Arrêt…';

  @override
  String get tvListeningStopped => 'Pas d’écoute';

  @override
  String get tvListeningError => 'L’écoute TV s’est arrêtée sur une erreur';

  @override
  String get tvListeningWiredOutput => 'Sortie filaire';

  @override
  String get tvListeningWiredRequired =>
      'Connectez des écouteurs filaires ou un DAC USB avant de démarrer.';

  @override
  String get tvListeningNoWiredOutput => 'Aucune sortie filaire détectée';

  @override
  String get tvListeningRelayAddress => 'Adresse du relais';

  @override
  String get tvListeningPairingCode => 'Code d’appairage';

  @override
  String get tvListeningNoAddress => 'Connectez-vous d’abord au Wi‑Fi';

  @override
  String get tvListeningSecurityTitle => 'Local et privé';

  @override
  String get tvListeningSecurityHint =>
      'Seuls les appareils de votre réseau local peuvent s’appairer. L’audio n’est ni enregistré ni envoyé sur Internet. Le code change à chaque démarrage.';

  @override
  String get tvListeningLatencyTitle => 'Synchronisation et fidélité';

  @override
  String get tvListeningLatencyHint =>
      'L’audio est mis en mémoire tampon pour une lecture fluide ; la synchronisation avec la vidéo est donc approximative. Android peut rééchantillonner la sortie ; il ne s’agit pas d’une lecture musicale bit-perfect.';

  @override
  String get tvListeningHowItWorks => 'Comment connecter';

  @override
  String get tvListeningHowItWorksBody =>
      'Lancez le relais TV sur un ordinateur ou un petit boîtier Linux relié à la sortie audio du téléviseur. Saisissez l’adresse et le code dans le relais ; vous pouvez ensuite verrouiller l’écran ou changer d’application pendant l’écoute.';

  @override
  String tvListeningStats(int seconds, int buffer, int underruns) {
    return '$seconds s · Tampon : $buffer ms · Sous-alimentations : $underruns';
  }

  @override
  String tvListeningPeer(String peer) {
    return 'Relais : $peer';
  }

  @override
  String get tvListeningRefresh => 'Actualiser';

  @override
  String get tvListeningCopy => 'Copier';

  @override
  String get tvListeningCopied => 'Copié';

  @override
  String get tvListeningStartHint =>
      'La lecture de Flick se met en pause au démarrage du récepteur.';

  @override
  String get tvListeningUnsupported =>
      'L’écoute TV nécessite une version récente de Flick sur Android.';

  @override
  String get tvListeningStartFailed =>
      'Impossible de démarrer l’écoute TV. Vérifiez la sortie filaire et réessayez.';

  @override
  String get tvListeningStopAppRouter =>
      'Arrêtez App Router avant de lancer l’écoute TV.';

  @override
  String get appRouterStopTvListening =>
      'Arrêtez l’écoute TV avant de lancer App Router.';

  @override
  String get audioAnalysisOpenInspector =>
      'Ouvrir le spectrogramme en plein écran';

  @override
  String get spectrogramInspectorTitle => 'Inspecteur de spectrogramme';

  @override
  String get spectrogramInspectorSubtitle =>
      'Fichier source décodé · faites glisser pour examiner';

  @override
  String get spectrogramInspectorTime => 'Temps';

  @override
  String get spectrogramInspectorFrequency => 'Fréquence';

  @override
  String get spectrogramInspectorLevel => 'Niveau';

  @override
  String get spectrogramInspectorCursorHint =>
      'Faites glisser sur le graphique pour lire le temps, la fréquence et le niveau.';

  @override
  String get spectrogramInspectorWhatShowsTitle => 'Ce que ce graphique montre';

  @override
  String get spectrogramInspectorWhatShowsBody =>
      'Énergie par fréquence mesurée à partir d’un décodage séparé du fichier source. Les zones plus claires sont plus fortes à cette fréquence et à cet instant.';

  @override
  String get spectrogramInspectorLimitsTitle => 'Ce qu’il ne peut pas prouver';

  @override
  String get spectrogramInspectorLimitsBody =>
      'Une chute ou une coupure peut être un indice, pas une preuve. L’encodage avec perte, le rééchantillonnage, le mastering avec filtre passe-bas et l’enregistrement d’origine peuvent tous limiter les hautes fréquences. L’historique du fichier est inconnu : ceci ne certifie donc ni une qualité sans perte ni un suréchantillonnage.';

  @override
  String get spectrogramInspectorMethodTitle => 'Méthode de mesure';

  @override
  String get spectrogramInspectorMethodBody =>
      'FFT de 2048 échantillons avec fenêtre de Hann et 50 % de recouvrement, regroupée en 192 bandes logarithmiques de 20 Hz à Nyquist et jusqu’à 1024 colonnes temporelles. Chaque cellule conserve le niveau le plus élevé de sa plage, représenté de 0 à −120 dBFS. Les canaux gauche et droit sont mesurés séparément.';

  @override
  String get artworkDoubleTapToggleCd => 'Afficher ou masquer le lecteur CD';

  @override
  String get artworkDoubleTapToggleCdDescription =>
      'Appuyez deux fois n’importe où sur la pochette.';

  @override
  String get artworkDoubleTapNavigate => 'Piste précédente / suivante';

  @override
  String get artworkDoubleTapNavigateDescription =>
      'Touchez deux fois le tiers gauche ou droit pour changer de morceau, ou le centre pour afficher ou masquer le lecteur CD.';

  @override
  String get artworkDoubleTapSeek5 => 'Avancer ou reculer de 5 secondes';

  @override
  String get artworkDoubleTapSeek5Description =>
      'Touchez deux fois le tiers gauche ou droit, ou la marge à côté de la pochette, pour reculer ou avancer de 5 secondes. Touchez deux fois le centre pour afficher ou masquer le lecteur CD.';

  @override
  String get artworkDoubleTapSeek10 => 'Avancer ou reculer de 10 secondes';

  @override
  String get artworkDoubleTapSeek10Description =>
      'Touchez deux fois le tiers gauche ou droit, ou la marge à côté de la pochette, pour reculer ou avancer de 10 secondes. Touchez deux fois le centre pour afficher ou masquer le lecteur CD.';

  @override
  String get progressiveSweep => 'Balayage progressif';

  @override
  String get progressiveSweepDescription =>
      'Une surbrillance douce traverse chaque mot pendant qu’il est chanté.';

  @override
  String get smoothWordByWord => 'Mot à mot fluide';

  @override
  String get smoothWordByWordDescription =>
      'Chaque mot s’illumine en douceur pendant qu’il est chanté.';

  @override
  String get flickInsights => 'Flick Insights';

  @override
  String get flickInsightsSubtitle =>
      'Des explications audio en langage clair, disponibles hors ligne.';

  @override
  String get insightsIntro =>
      'De courtes explications fondées sur des preuves pour répondre aux questions audio courantes. Tout fonctionne hors ligne, sans score ni interruption : juste du contexte pour vos propres oreilles.';

  @override
  String get insightShortAnswer => 'Réponse courte';

  @override
  String get insightHowItWorks => 'Comment ça marche';

  @override
  String get insightInPractice => 'Ce qui compte en pratique';

  @override
  String get insightEvidence => 'Preuves et sources';

  @override
  String get insightLosslessTitle => 'Formats sans perte et avec perte';

  @override
  String get insightLosslessShort =>
      'Les fichiers sans perte conservent toutes les données audio ; les fichiers avec perte abandonnent certains détails pour économiser de l’espace. Pour la plupart des auditeurs, un fichier avec perte de haute qualité bien encodé est très difficile à distinguer d’un fichier sans perte.';

  @override
  String get insightLosslessHow =>
      'Les codecs sans perte comme FLAC stockent les échantillons de façon à pouvoir les reconstruire exactement. Les codecs avec perte comme AAC, MP3 et Opus utilisent le codage perceptuel pour retirer des composantes jugées moins audibles et demandent généralement plus de soin à bas débit ou sur certains contenus.';

  @override
  String get insightLosslessPractice =>
      'Le débit, la qualité de l’encodeur et l’enregistrement comptent davantage que l’étiquette. Choisissez le sans perte si vous voulez une archive stable ou une source exacte pour transcoder ; choisissez le avec perte lorsque l’espace ou la diffusion le rendent pratique. Laissez vos oreilles décider sans supposer qu’un format gagne toujours.';

  @override
  String get insightLosslessEvidence =>
      'Le codage perceptuel repose sur la recherche en psychoacoustique, et les tests d’écoute en aveugle publiés utilisent souvent la méthode ABX pour vérifier si les auditeurs distinguent deux versions. Les résultats varient selon l’auditeur, l’extrait, l’encodeur et le débit ; ils ne justifient donc pas un classement universel.';

  @override
  String get insightHiResTitle => 'Audio haute résolution';

  @override
  String get insightHiResShort =>
      'L’audio haute résolution (Hi-Res) désigne des fréquences d’échantillonnage ou des résolutions supérieures au format CD. Il peut conserver fidèlement un master haute résolution, mais ne sonne pas automatiquement mieux qu’une édition de qualité CD bien réalisée.';

  @override
  String get insightHiResHow =>
      'Le détail audible d’un enregistrement est limité par les micros d’origine, le mixage et le mastering, autant que par le format de diffusion. Des fréquences d’échantillonnage plus élevées repoussent la fréquence de Nyquist, et une résolution plus élevée abaisse le plancher de bruit théorique ; ni l’une ni l’autre ne retrouve un détail qui n’a pas été capté ou qui a été retiré plus tôt.';

  @override
  String get insightHiResPractice =>
      'Utilisez des fichiers Hi-Res lorsque vous avez un véritable master haute résolution et que votre chaîne de sortie peut le transporter. Si une édition a un mastering différent, comparez le mastering plutôt que de supposer que le nombre le plus élevé est la meilleure version. Un bon enregistrement en qualité CD peut être pleinement satisfaisant.';

  @override
  String get insightHiResEvidence =>
      'Les termes se définissent par la fréquence d’échantillonnage et la résolution (généralement au-dessus de 44,1 kHz ou 16 bits). La recherche en écoute n’a pas montré d’avantage audible systématique selon les auditeurs et les contenus ; les différences perçues peuvent venir autant de masters distincts ou de l’égalisation des niveaux que de la bande passante.';

  @override
  String get insightBitPerfectTitle => 'Lecture bit-perfect';

  @override
  String get insightBitPerfectShort =>
      'Le mode bit-perfect demande à la chaîne audio de transmettre les échantillons décodés de la source sans rééchantillonnage, mixage ni changement de volume. Les contrôles réussis décrivent la chaîne configurée, pas ce que reçoit réellement un DAC externe.';

  @override
  String get insightBitPerfectHow =>
      'Les contrôles de chaîne de Flick couvrent la route active, le verrouillage du format et de l’horloge, la santé du flux et la continuité du transport. Flick ne mesure pas de bout en bout l’identité entre la source et le câble, et ces contrôles n’établissent ni la réception par un DAC externe ni la sortie analogique.';

  @override
  String get insightBitPerfectPractice =>
      'Utilisez le mode bit-perfect lorsque vous voulez une chaîne simple et non traitée, par exemple avec l’égaliseur désactivé et un DAC USB compatible. Si un contrôle est incomplet ou qu’un repli est signalé, le résumé indique ce qui a été observé sans considérer toute route non bit-perfect comme une panne. Les fonctions DSP et de volume restent utiles lorsque vous les souhaitez.';

  @override
  String get insightBitPerfectEvidence =>
      'Des normes comme USB Audio Class 2.0 définissent le comportement du transport et de l’horloge, et les diagnostics peuvent signaler la configuration et la santé du flux. Confirmer chaque bit d’un fichier jusqu’à un appareil externe exigerait de mesurer sur l’appareil lui-même, ce que Flick ne prétend pas faire.';

  @override
  String get insightSampleRatesTitle => 'Fréquences d’échantillonnage';

  @override
  String get insightSampleRatesShort =>
      'Des fréquences d’échantillonnage plus élevées peuvent capter ou restituer des fréquences plus hautes, mais 44,1 kHz couvre déjà la plage habituelle de l’audition humaine. Une fréquence plus élevée ne rend pas automatiquement un fichier ou un réglage meilleur.';

  @override
  String get insightSampleRatesHow =>
      'Le théorème de Nyquist-Shannon indique qu’un signal à bande limitée peut être reconstruit à partir d’échantillons pris à plus du double de sa fréquence la plus haute. En pratique, les convertisseurs ont besoin de filtres près du bord de la bande, et passer à 96 kHz ou 192 kHz leur laisse plus de marge plutôt que d’ajouter en soi du contenu audible.';

  @override
  String get insightSampleRatesPractice =>
      'Conservez la fréquence de la source lorsque votre chaîne la prend en charge, ou laissez la sortie s’adapter à l’appareil pour plus de commodité. Évitez les conversions inutiles d’aller-retour entre fréquences. Lorsque vous comparez des fréquences, égalisez d’abord le volume et vérifiez si les fichiers sont réellement des masters différents.';

  @override
  String get insightSampleRatesEvidence =>
      'La théorie de l’échantillonnage est bien établie, et la sensibilité auditive humaine baisse dans les aigus avec l’âge et varie selon les personnes. Les études d’écoute contrôlée n’ont pas établi de bénéfice audible général des fréquences plus élevées pour la lecture courante ; le design des filtres et le mastering expliquent souvent davantage.';

  @override
  String get insightBitDepthTitle => 'Résolution (profondeur de bits)';

  @override
  String get insightBitDepthShort =>
      'La profondeur de bits détermine la précision de chaque échantillon et, par conséquent, la plage dynamique disponible. 16 bits suffisent pour la plupart des écoutes, tandis que 24 bits offrent plus de marge pour l’enregistrement, le mixage et les passages calmes.';

  @override
  String get insightBitDepthHow =>
      'Chaque bit supplémentaire ajoute environ 6 dB de plage dynamique théorique. Un signal 16 bits dispose d’environ 96 dB entre les niveaux représentables les plus forts et les plus faibles ; le 24 bits offre environ 144 dB, même si le plancher de bruit du matériel réel limite souvent ce qui est atteint.';

  @override
  String get insightBitDepthPractice =>
      'Conservez les sources 24 bits lorsque vous en avez, surtout pour les enregistrements à large plage dynamique ou lorsque le traitement peut modifier le gain. À faible volume, le bruit réel de la pièce, du casque et de l’amplificateur compte souvent plus que les derniers bits du fichier ; réglez le volume confortablement.';

  @override
  String get insightBitDepthEvidence =>
      'La quantification et le dithering sont des aspects bien compris de la conception audio numérique, et les formats standard définissent précisément le PCM 16 et 24 bits. Les chiffres théoriques sont fixes ; la différence audible entre eux dépend du plancher de bruit, de la gestion du gain et du niveau d’écoute, pas seulement de la profondeur de bits.';

  @override
  String get insightEqTitle => 'Égalisation et DSP';

  @override
  String get insightEqShort =>
      'L’égalisation et les autres outils DSP permettent de façonner le son selon vos casques, votre pièce ou vos goûts. Utilisés avec soin, ils peuvent améliorer l’écoute ; ce sont des outils, pas le signe d’une lecture compromise.';

  @override
  String get insightEqHow =>
      'Un égaliseur paramétrique ajuste le niveau par bandes de fréquences, le traitement dynamique modifie le gain dans le temps et la convolution ajoute une réponse spatiale ou de correction mesurée. Chacun modifie le signal de manière contrôlée, ce qui est attendu lorsque le traitement est activé.';

  @override
  String get insightEqPractice =>
      'Ajustez par petits pas, coupez les larges pics avant de pousser des boosts étroits et baissez le gain de préamplification pour éviter l’écrêtage. Désactivez le traitement lorsque vous voulez une chaîne non traitée ou cherchez une panne. Le meilleur réglage est celui qui sonne bien pour vous et protège votre audition.';

  @override
  String get insightEqEvidence =>
      'Le design de filtres, l’égalisation et la convolution sont des techniques d’ingénierie audio standard au comportement prévisible. Les comparaisons en aveugle et les mesures intra-auriculaires montrent que la préférence dépend de l’auditeur, du transducteur et de l’enregistrement ; il n’existe pas de cible universelle adaptée à toutes les installations.';

  @override
  String get insightBluetoothTitle => 'Codecs Bluetooth';

  @override
  String get insightBluetoothShort =>
      'L’audio Bluetooth ré-encode et compresse la musique pour la transmission sans fil. Le codec, la prise en charge par le téléphone et le casque, les conditions du signal et l’implémentation influent plus sur l’expérience que le nom du codec seul.';

  @override
  String get insightBluetoothHow =>
      'Bluetooth transporte un flux compressé et synchronise généralement la liaison sur une fréquence d’échantillonnage fixe. Des codecs avec perte comme SBC, AAC, aptX et LDAC diffèrent par leur débit et leur algorithme, et une mauvaise qualité de connexion peut entraîner un ré-encodage, des coupures ou un repli vers un mode inférieur.';

  @override
  String get insightBluetoothPractice =>
      'Vérifiez ce que prennent réellement en charge le téléphone et le casque, gardez les appareils à portée et considérez le choix du codec comme un facteur parmi d’autres. Une connexion stable avec un codec bien implémenté vaut souvent mieux que de poursuivre un mode à haut débit sur une liaison faible. Bluetooth ne peut pas être bit-perfect au sens filaire, car l’audio est compressé.';

  @override
  String get insightBluetoothEvidence =>
      'Les spécifications de codec décrivent le débit et le comportement du codage, pas un résultat d’écoute complet. Les tests en aveugle et les mesures réelles montrent que les performances dépendent de l’implémentation et des conditions ; le Bluetooth SIG et la documentation des codecs définissent les formats, mais n’établissent pas un classement universel de qualité sonore.';

  @override
  String get insightDacsTitle => 'DAC et amplificateurs';

  @override
  String get insightDacsShort =>
      'Un DAC convertit les échantillons numériques en signal analogique, et un amplificateur fournit la puissance dont vos casques ont besoin. Le prix n’est pas un guide fiable de la performance audible ; l’adéquation entre la sortie et le casque compte davantage.';

  @override
  String get insightDacsHow =>
      'Les DAC diffèrent par le bruit, la distorsion, l’horloge et le filtrage de sortie, tandis que les amplificateurs diffèrent par la puissance, l’impédance de sortie, le bruit et le gain. Avec des casques sensibles, trop de bruit ou une impédance de sortie élevée peuvent modifier la réponse en fréquence et produire du souffle ; avec des casques exigeants, une puissance insuffisante peut limiter la dynamique et la marge.';

  @override
  String get insightDacsPractice =>
      'Choisissez une puissance propre suffisante pour vos casques, gardez gain et volume raisonnables et égalisez soigneusement les niveaux lors des comparaisons de matériel. Une source et un ampli transparents constituent généralement une bonne base. Fiez-vous aux spécifications ou mesures fiables plutôt qu’au prix ou à l’apparence seuls.';

  @override
  String get insightDacsEvidence =>
      'Les normes d’ingénierie audio et les techniques de mesure de l’impédance de sortie, de la distorsion et du niveau sont bien établies. Les tests d’écoute en aveugle constatent souvent que des appareils compétents à niveaux égaux sont difficiles à distinguer ; les différences restantes dépendent du transducteur, des conditions de sortie et de leur interaction, pas du prix.';

  @override
  String get insightDsdTitle => 'DSD et PCM';

  @override
  String get insightDsdShort =>
      'DSD et PCM sont deux façons de représenter l’audio numérique. Aucun format ne garantit un meilleur son ; l’enregistrement, le mastering et la chaîne de lecture comptent davantage que l’étiquette du format.';

  @override
  String get insightDsdHow =>
      'Le PCM stocke des valeurs d’échantillons mesurées à une fréquence et une profondeur de bits fixes. Le DSD utilise une modulation sigma-delta 1 bit à très haute fréquence, avec le bruit de quantification repoussé vers les fréquences ultrasonores. Le DSD64 a une fréquence de base inférieure à celle de nombreuses éditions PCM, tandis que des débits DSD plus élevés augmentent la bande passante et la taille des données.';

  @override
  String get insightDsdPractice =>
      'Flick peut transmettre du DSD natif à des DAC USB compatibles ou utiliser DoP lorsque l’appareil prend en charge le DSD sur PCM ; certaines routes nécessitent une conversion en PCM. Utilisez la chaîne que votre appareil gère proprement et ne supposez pas qu’une version DSD du même master sonnera différemment si le mastering est équivalent.';

  @override
  String get insightDsdEvidence =>
      'Les formats et leur conformation du bruit sont documentés mathématiquement. Les comparaisons doivent tenir compte du master, de la conversion et des filtres ; tous les DAC ne gèrent pas le DSD nativement, et la conversion DSD vers PCM est une étape de compatibilité normale, pas un défaut.';

  @override
  String get insightLoudnessTitle => 'Biais de sonie';

  @override
  String get insightLoudnessShort =>
      'Plus fort paraît généralement meilleur au début, même lorsque deux enregistrements sont par ailleurs similaires. Égaliser la sonie est le moyen le plus simple de comparer équitablement et de protéger votre audition.';

  @override
  String get insightLoudnessHow =>
      'L’ouïe humaine n’est pas également sensible selon les fréquences et les niveaux, et la réponse de l’oreille change avec la sonie. Une petite différence de niveau peut être perçue comme plus de clarté ou plus de basses, c’est pourquoi les comparaisons non égalisées tendent à favoriser l’option la plus forte.';

  @override
  String get insightLoudnessPractice =>
      'Avant de comparer formats, appareils ou réglages d’égalisation, égalisez la sonie à l’oreille ou avec un mesureur et basculez rapidement entre les options. Utilisez le gain de lecture ou la normalisation de sonie au quotidien si cela vous aide, en sachant que cela change le gain, pas l’état de traitement de la chaîne audio. Gardez le volume global confortable.';

  @override
  String get insightLoudnessEvidence =>
      'La mesure et la normalisation de la sonie sont normalisées dans ITU-R BS.1770 et EBU R128, qui décrivent comment mesurer la sonie perçue et la sonie du programme. La recherche en écoute montre systématiquement que les différences de niveau biaisent la préférence ; les comparaisons en aveugle à niveaux égalisés sont donc l’approche standard de l’évaluation audio.';

  @override
  String get listeningLab => 'Labo d’écoute';

  @override
  String get labSubtitle =>
      'Essayez des expériences d’écoute contrôlées avec la musique de votre appareil et lisez une explication neutre.';

  @override
  String get labIntro =>
      'Choisissez une chanson de votre bibliothèque et écoutez une différence contrôlée. Flick prépare deux versions à la même fréquence de sortie, bascule à la même position d’échantillon et garde la comparaison neutre.';

  @override
  String get labFileA => 'Version A';

  @override
  String get labFileB => 'Version B';

  @override
  String get labStartSeconds => 'Début (secondes)';

  @override
  String get labLength => 'Durée de l’extrait';

  @override
  String labSeconds(int seconds) {
    return '$seconds secondes';
  }

  @override
  String get labPrepare => 'Préparer la comparaison';

  @override
  String get labPreparing => 'Décodage et égalisation de la sonorité…';

  @override
  String get labStartTest => 'Démarrer le test ABX';

  @override
  String get labReadyTitle => 'Comparaison prête';

  @override
  String get labReadyDetail =>
      'Les deux versions sont décodées à la même fréquence d’échantillonnage et empruntent le même chemin de lecture. La version la plus forte est baissée pour rejoindre la plus douce, sans aucune amplification.';

  @override
  String get labChangeFiles => 'Changer de fichiers';

  @override
  String labTrialLabel(int trial, int total) {
    return 'Essai $trial sur $total';
  }

  @override
  String get labTestHint =>
      'Passez librement entre A, B et X à tout moment. X est associé au hasard à A ou B à chaque essai.';

  @override
  String get labListenHint =>
      'Vous pouvez réécouter l’extrait autant de fois que vous le souhaitez avant de répondre.';

  @override
  String get labButtonA => 'A';

  @override
  String get labButtonB => 'B';

  @override
  String get labButtonX => 'X';

  @override
  String get labReplay => 'Réécouter l’extrait';

  @override
  String get labAnswerPrompt => 'Quelle version est X ?';

  @override
  String get labXWasA => 'X était A';

  @override
  String get labXWasB => 'X était B';

  @override
  String get labNextTrial => 'Essai suivant';

  @override
  String get labTrialAnswered =>
      'Réponse enregistrée. Le résultat s’affiche après les dix essais.';

  @override
  String labResultIdentified(int identified, int total) {
    return 'Vous avez identifié $identified échantillons sur $total.';
  }

  @override
  String get labResultStrong =>
      'C’est une forte indication que vous avez perçu une différence dans ces conditions. Cela ne décrit que cet extrait et ce réglage, pas votre audition en général.';

  @override
  String get labResultMixed =>
      'Cela suggère que vous percevez parfois une différence, mais dix essais restent une preuve limitée. Vous pouvez recommencer ou essayer un autre extrait.';

  @override
  String get labResultNoStrong =>
      'Cela ne fournit pas de forte preuve que vous puissiez distinguer ces versions dans ces conditions. Choisissez celle que vous préférez.';

  @override
  String get labResultNote =>
      'Ceci est une démonstration pédagogique, pas un test auditif. Aucun score n’est enregistré.';

  @override
  String get labTryAnother => 'Essayer une autre comparaison';

  @override
  String get labDone => 'Terminé';

  @override
  String get labErrorAudioBusy =>
      'Arrêtez la diffusion ou tout autre partage audio avant de lancer le labo.';

  @override
  String get labErrorUnsupported =>
      'Ce fichier n’est pas encore pris en charge par le labo. Choisissez un fichier standard sans perte ou avec perte.';

  @override
  String get labErrorPrepare =>
      'Impossible de préparer cette comparaison. Vérifiez les fichiers et la durée de l’extrait, puis réessayez.';

  @override
  String get labErrorPlayback =>
      'Impossible de lancer la lecture de cette comparaison.';

  @override
  String get labErrorAnswer =>
      'Impossible d’enregistrer cette réponse. Réessayez.';

  @override
  String get labModeSong => 'Expérimenter avec une chanson';

  @override
  String get labModeVersions => 'Comparer deux versions';

  @override
  String get labSong => 'Chanson';

  @override
  String get labChooseSong => 'Choisir une chanson';

  @override
  String get labChangeSong => 'Changer de chanson';

  @override
  String get labPickSongTitle => 'Choisir dans la bibliothèque';

  @override
  String get labSongSearchHint => 'Rechercher des chansons, artistes ou albums';

  @override
  String get labSongSearchEmpty => 'Aucune chanson correspondante';

  @override
  String get labLibraryEmpty =>
      'Aucune chanson dans la bibliothèque pour l’instant.';

  @override
  String get labSongUnavailableNetwork =>
      'Les chansons réseau ne sont pas disponibles hors ligne dans le laboratoire.';

  @override
  String get labSongUnavailableDsd =>
      'Les fichiers DSD ne sont pas encore pris en charge dans le laboratoire.';

  @override
  String get labSongUnavailableWavPack =>
      'Les fichiers WavPack ne sont pas encore pris en charge dans le laboratoire.';

  @override
  String get labSongUnavailableMissing =>
      'Cette chanson n’a pas de fichier local à ouvrir.';

  @override
  String get labExperiment => 'Expérience';

  @override
  String get labExperimentLossy => 'Compression avec perte';

  @override
  String get labExperimentLossyDesc =>
      'Encodez une version avec Opus, puis comparez-la à l’original.';

  @override
  String get labExperimentSampleRate => 'Fréquence d’échantillonnage';

  @override
  String get labExperimentSampleRateDesc =>
      'Rééchantillonnez une version à une fréquence plus basse, puis revenez à la fréquence de sortie.';

  @override
  String get labExperimentBitDepth => 'Résolution en bits';

  @override
  String get labExperimentBitDepthDesc =>
      'Réduisez une version à moins de bits avec dithering.';

  @override
  String get labExperimentEq => 'Léger renfort des graves';

  @override
  String get labExperimentEqDesc =>
      'Comparez l’original à un léger renfort de graves.';

  @override
  String get labExperimentLoudness => 'Biais de sonorité';

  @override
  String get labExperimentLoudnessDesc =>
      'Rendez une version plus douce et remarquez celle que vous préférez.';

  @override
  String get labExperimentUnavailable => 'Indisponible pour cette chanson';

  @override
  String get labUnavailableLossy =>
      'Cette expérience nécessite un fichier source sans perte.';

  @override
  String get labUnavailableSampleRate =>
      'Cette chanson n’a pas de fréquence d’échantillonnage plus élevée connue à réduire.';

  @override
  String get labUnavailableBitDepth =>
      'Cette chanson n’a pas de résolution en bits connue à réduire.';

  @override
  String get labBitrate => 'Débit';

  @override
  String get labSampleRateSetting => 'Fréquence cible';

  @override
  String get labBitDepthSetting => 'Résolution cible';

  @override
  String get labEqSetting => 'Renfort';

  @override
  String get labLoudnessSetting => 'Écart de niveau';

  @override
  String labKbps(int kbps) {
    return '$kbps kbps';
  }

  @override
  String labKhz(String rate) {
    return '$rate kHz';
  }

  @override
  String labBits(int bits) {
    return '$bits bits';
  }

  @override
  String labDb(int db) {
    return '$db dB';
  }

  @override
  String get labStartPosition => 'Position de départ';

  @override
  String get labPreview => 'Aperçu';

  @override
  String get labPreviewA => 'Lire A';

  @override
  String get labPreviewB => 'Lire B';

  @override
  String get labPreviewStop => 'Arrêter l’aperçu';

  @override
  String get labStartPreference => 'Commencer l’écoute de préférence';

  @override
  String get labPreferenceHint =>
      'Écoutez A et B autant que vous voulez, puis choisissez celle que vous préférez. Il n’y a pas de bonne réponse.';

  @override
  String get labPreferA => 'Préférer A';

  @override
  String get labPreferB => 'Préférer B';

  @override
  String labPreferenceResult(String choice) {
    return 'Vous avez préféré $choice.';
  }

  @override
  String labPreferenceReveal(int db) {
    return 'Pour rester neutre : A était l’original et B a été baissé de $db dB. Plus fort paraît souvent meilleur au début, d’où l’importance d’égaliser la sonorité.';
  }

  @override
  String get labWhatCompared => 'Ce qui a été comparé';

  @override
  String get labOriginal => 'A — original';

  @override
  String get labTransformed => 'B — version de comparaison';

  @override
  String labLoudnessMatched(String lufs) {
    return 'Les deux versions ont été égalisées à la même sonorité (environ $lufs LUFS).';
  }

  @override
  String labLoudnessBiasInfo(int db) {
    return 'La sonorité n’a pas été égalisée dans cette expérience ; B a été baissée de $db dB exprès.';
  }

  @override
  String get labOpenInsight => 'Lire l’explication associée';

  @override
  String get labErrorParameter =>
      'Ce réglage n’est pas possible avec la fréquence de sortie actuelle. Choisissez une autre valeur et réessayez.';

  @override
  String get labErrorNetwork =>
      'Les chansons réseau ne sont pas disponibles hors ligne dans le laboratoire.';

  @override
  String get labErrorFile =>
      'Impossible d’ouvrir le fichier local de cette chanson.';

  @override
  String get labUseLibrary => 'Choisir dans la bibliothèque';

  @override
  String get labPickFileFromDevice => 'Choisir un fichier de l’appareil';

  @override
  String get labSuggestedVersions =>
      'Autres versions possibles dans votre bibliothèque';

  @override
  String get labExperimentWithSong => 'Expérimenter dans le laboratoire';

  @override
  String get automaticDiscovery => 'Découverte automatique';

  @override
  String get findMusicAutomatically => 'Trouver la musique automatiquement';

  @override
  String get chooseMusicFolders => 'Choisir des dossiers';

  @override
  String get automaticDiscoverySubtitle =>
      'Trouve l’audio déjà indexé par Android sans choisir de dossier';

  @override
  String get automaticDiscoveryEnabledSubtitle =>
      'Continuer à trouver l’audio indexé par Android sans choisir de dossier';

  @override
  String get excludeSystemAudioFolders => 'Ignorer les dossiers audio système';

  @override
  String get excludeSystemAudioFoldersSubtitle =>
      'Ignore les sonneries, notifications, alarmes et enregistrements vocaux';

  @override
  String get excludedFolders => 'Dossiers exclus';

  @override
  String get excludedFoldersSubtitle =>
      'Dossiers ignorés par la découverte automatique';

  @override
  String get excludedFolderPathUnavailable =>
      'Impossible de résoudre le chemin du dossier. Essayez-en un autre.';

  @override
  String get scanIssueAutomaticPermission =>
      'Flick a besoin d’accéder aux fichiers audio pour trouver la musique automatiquement. Autorisez l’accès puis réessayez.';

  @override
  String get batterySaver => 'Économie de batterie';

  @override
  String get batterySaverDescription =>
      'Réduit les animations et effets visuels pour économiser la batterie. La lecture et la qualité audio restent inchangées.';

  @override
  String get batterySaverActiveStatus => 'L’économie de batterie est active';

  @override
  String get batterySaverInactiveStatus =>
      'L’économie de batterie est désactivée';

  @override
  String get batterySaverSystemOn =>
      'L’économie de batterie Android est activée';

  @override
  String get batterySaverSystemOff =>
      'L’économie de batterie Android est désactivée';

  @override
  String get batterySaverFollowSystem => 'Suivre le réglage système';

  @override
  String get batterySaverFollowSystemDescription =>
      'Activer automatiquement quand l’économie de batterie Android s’active';

  @override
  String get batterySaverAlwaysOn => 'Toujours activée';

  @override
  String get batterySaverAlwaysOnDescription =>
      'Utiliser des effets réduits dès que Flick est ouvert';

  @override
  String get batterySaverOff => 'Désactivée';

  @override
  String get batterySaverOffDescription =>
      'Conserver tous les effets visuels et animations';

  @override
  String get visualizerDisabledByBatterySaver =>
      'Le visualiseur audio est désactivé lorsque l’économie de batterie est active.';

  @override
  String get japaneseDraftDescription =>
      'Japonais. Traduction provisoire en attente de relecture par des locuteurs natifs.';

  @override
  String get networkSyncQueued => 'En attente';

  @override
  String get networkSyncRunning => 'Synchronisation';

  @override
  String get networkSyncSuccess => 'Synchronisé';

  @override
  String get networkSyncPartial => 'Synchronisation partielle';

  @override
  String get networkSyncCancelled => 'Annulé';

  @override
  String get networkSyncFailed => 'Échec de la synchronisation';

  @override
  String get networkSyncDetails => 'Détails de la synchronisation';

  @override
  String get networkSyncSyncAll => 'Synchroniser tous les serveurs';

  @override
  String get networkSyncFailureAuth =>
      'Connexion impossible. Vérifiez vos identifiants.';

  @override
  String get networkSyncFailurePermissionDenied =>
      'L’accès a été refusé par le serveur.';

  @override
  String get networkSyncFailureUnreachable =>
      'Impossible de joindre le serveur.';

  @override
  String get networkSyncFailureTimeout =>
      'Le serveur met trop de temps à répondre.';

  @override
  String get networkSyncFailureRateLimited =>
      'Le serveur est occupé. Réessayez bientôt.';

  @override
  String get networkSyncFailureServerError =>
      'Le serveur a signalé une erreur.';

  @override
  String get networkSyncFailureInvalidResponse =>
      'Le serveur a renvoyé une réponse inattendue.';

  @override
  String get networkSyncFailureIncomplete =>
      'L’analyse est incomplète. Les morceaux existants ont été conservés.';

  @override
  String get networkSyncFailureStorage =>
      'Impossible d’enregistrer les données synchronisées.';

  @override
  String get networkSyncFailureConfigurationChanged =>
      'Les paramètres du serveur ont changé pendant la synchronisation. Relancez-la.';

  @override
  String get networkSyncFailureInterrupted =>
      'La synchronisation a été interrompue. Vous pouvez la reprendre.';

  @override
  String get networkSyncFailureEmptyLibrary =>
      'Le serveur n’a renvoyé aucun morceau. Relancez la synchronisation pour confirmer.';

  @override
  String get networkSyncFailureUnknown => 'Échec de la synchronisation.';

  @override
  String get networkSyncStageConnecting => 'Connexion';

  @override
  String get networkSyncStageAuthenticating => 'Connexion au compte';

  @override
  String get networkSyncStageDiscovering => 'Découverte';

  @override
  String get networkSyncStageFetchingTracks => 'Récupération des pistes';

  @override
  String get networkSyncStageFetchingPlaylists => 'Récupération des playlists';

  @override
  String get networkSyncStageReconciling => 'Mise à jour de la bibliothèque';

  @override
  String get networkSyncStageFinalizing => 'Finalisation';

  @override
  String networkSyncProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String networkSyncSongsCount(int count) {
    return '$count morceaux';
  }

  @override
  String networkSyncItemsProcessed(int count) {
    return '$count traités';
  }

  @override
  String get networkSyncModeAutomatic => 'Synchronisation automatique';

  @override
  String get networkSyncModeFull => 'Synchronisation complète';

  @override
  String get networkSyncModeIncremental => 'Synchronisation incrémentielle';

  @override
  String get networkSyncModePlaylistsOnly => 'Playlists uniquement';

  @override
  String get networkSyncLastAttempt => 'Dernière tentative';

  @override
  String get networkSyncServerLabel => 'Serveur';

  @override
  String get networkSyncMode => 'Mode';

  @override
  String get networkSyncStage => 'Étape';

  @override
  String get networkServerOnline => 'En ligne';

  @override
  String get networkServerUnreachable => 'Inaccessible';

  @override
  String get networkServerNeedsAttention => 'À vérifier';

  @override
  String get networkConnectionDiagnostics => 'Diagnostic de connexion';

  @override
  String get networkDiagnosticsEndpoint => 'Adresse du serveur';

  @override
  String get networkDiagnosticsConnecting => 'Serveur joignable';

  @override
  String get networkDiagnosticsAuthenticating => 'Connexion';

  @override
  String get networkDiagnosticsLibraryAccess => 'Accès à la bibliothèque';

  @override
  String get networkDiagnosticsLastChecked => 'Dernière vérification';

  @override
  String get networkDiagnosticsNote =>
      'Les vérifications se font directement depuis ce téléphone. Les identifiants restent dans le stockage sécurisé et ne s’affichent jamais ici.';

  @override
  String get networkCachedAudio => 'Audio en cache';

  @override
  String get networkPermanentDownloads => 'Téléchargements permanents';

  @override
  String get networkNoOfflineDownloads =>
      'Non téléchargé pour une utilisation hors ligne';

  @override
  String get networkSyncSettings => 'Paramètres de synchronisation';

  @override
  String get networkCheckConnections => 'Vérifier les connexions';

  @override
  String get networkChooseServerType => 'Choisissez un type de serveur';

  @override
  String get networkChooseServerTypeSubtitle =>
      'Choisissez comment accéder à votre serveur de musique. Vous testez ensuite la connexion et configurez la synchronisation.';

  @override
  String get networkScanLocalNetwork => 'Rechercher sur le réseau local';

  @override
  String get networkNoServersFound => 'Aucun serveur trouvé';

  @override
  String get networkNoServersFoundSubtitle =>
      'Réessayez ou configurez votre serveur manuellement.';

  @override
  String get networkScanHint =>
      'Assurez-vous que le téléphone et le serveur sont sur le même réseau Wi-Fi.';

  @override
  String get networkManualSetup => 'Configurer manuellement';

  @override
  String get networkSaveAndSync => 'Enregistrer et synchroniser';

  @override
  String get networkServerRemovalFailed =>
      'Impossible de supprimer le serveur. Réessayez.';

  @override
  String get networkDiscoveryTapToContinue =>
      'Touchez un serveur découvert pour le configurer.';

  @override
  String get networkSmbHost => 'Hôte';

  @override
  String get networkSmbPort => 'Port';

  @override
  String get networkSmbShare => 'Partage';

  @override
  String get networkSmbFolder => 'Dossier (facultatif)';

  @override
  String get networkSmbHostHint => '192.168.1.20 ou nas.local';

  @override
  String get networkSmbShareHint => 'musique';

  @override
  String get networkSmbFolderHint => 'Musique/Albums';

  @override
  String get networkCheckConnectionsSubtitle =>
      'Vérifiez à nouveau la connexion, la connexion du compte et l’accès à la bibliothèque.';

  @override
  String get networkBrowseLibrary => 'Parcourir la bibliothèque';

  @override
  String get networkBrowseEmpty => 'Aucune chanson synchronisée pour l’instant';

  @override
  String get networkSongsLabel => 'Chansons';

  @override
  String get networkSmbBrowse => 'Parcourir les partages et dossiers';

  @override
  String get networkSmbBrowseSubtitle =>
      'Choisissez un partage et le dossier à synchroniser';

  @override
  String get networkSmbChooserTitle => 'Choisir un dossier';

  @override
  String get networkSmbChooseShare => 'Choisissez un partage';

  @override
  String get networkSmbUseFolder => 'Utiliser ce dossier';

  @override
  String get networkSmbNoFolders => 'Aucun sous-dossier ici';

  @override
  String get networkSmbParentFolder => 'Remonter d’un niveau';

  @override
  String get networkSmbBrowseFailed => 'Impossible de charger ce dossier.';

  @override
  String get networkSmbNoShares => 'Aucun partage trouvé';

  @override
  String get unknownGenre => 'Genre inconnu';

  @override
  String get librarySource => 'Source';

  @override
  String get librarySourceAllMusic => 'Toute la musique';

  @override
  String get librarySourceOnDevice => 'Sur cet appareil';

  @override
  String get librarySourceServers => 'Serveurs';

  @override
  String get librarySourceBrowseServer => 'Parcourir le serveur';

  @override
  String get librarySourceManageSources => 'Gérer les sources réseau';

  @override
  String get genreBrowserTitle => 'Genres';

  @override
  String get networkBrowseSyncedLibrary => 'Bibliothèque synchronisée';

  @override
  String get networkBrowseOnServer => 'Sur le serveur';

  @override
  String get networkBrowseChooseSync => 'Choisir quoi synchroniser';

  @override
  String get networkBrowseScopeTitle => 'Choisir quoi synchroniser';

  @override
  String get networkBrowseScopeEntire => 'Tout le serveur';

  @override
  String get networkBrowseScopeSelected =>
      'Bibliothèques et dossiers sélectionnés';

  @override
  String get networkBrowseScopeHint =>
      'La musique désélectionnée est masquée après la prochaine synchronisation réussie. Vos modifications et playlists sont conservées.';

  @override
  String get networkBrowseSaveScope => 'Enregistrer et synchroniser';

  @override
  String get networkBrowseLoadMore => 'Charger plus';

  @override
  String get networkBrowseUnsupported =>
      'Ce serveur ne prend pas en charge la navigation à distance.';

  @override
  String get networkBrowseOpenFailed =>
      'Impossible de charger ce dossier depuis le serveur.';

  @override
  String get networkBrowseSyncNow => 'Synchroniser maintenant';

  @override
  String networkBrowseSelectedRoots(Object count) {
    return '$count sélectionnés';
  }

  @override
  String get networkStorage => 'Stockage réseau';

  @override
  String get offlineDownloadsSection => 'Téléchargements hors ligne';

  @override
  String get downloadedMusic => 'Musique téléchargée';

  @override
  String get downloadLocation => 'Emplacement des téléchargements';

  @override
  String get availableSpace => 'Espace disponible';

  @override
  String get manageDownloads => 'Gérer les téléchargements';

  @override
  String get streamingCache => 'Cache de streaming';

  @override
  String get cacheUsage => 'Utilisation du cache';

  @override
  String get cacheLimit => 'Limite du cache';

  @override
  String get clearCache => 'Vider le cache';

  @override
  String get clearCacheConfirmTitle => 'Vider le cache de streaming ?';

  @override
  String get clearCacheConfirmBody =>
      'Les fichiers audio temporaires en cache seront supprimés. Les téléchargements hors ligne permanents sont conservés.';

  @override
  String get clearedCache => 'Cache de streaming vidé';

  @override
  String get networkPreferences => 'Préférences réseau';

  @override
  String get downloadWifiOnly => 'Télécharger uniquement en Wi-Fi';

  @override
  String get downloadWifiOnlySubtitle =>
      'Attendre le Wi-Fi ou Ethernet avant de télécharger de la musique hors ligne.';

  @override
  String get prefetchWifiOnly => 'Précharger uniquement en Wi-Fi';

  @override
  String get prefetchWifiOnlySubtitle =>
      'Attendre le Wi-Fi ou Ethernet avant de préparer les pistes suivantes.';

  @override
  String get storageByServer => 'Stockage par serveur';

  @override
  String get downloadForOffline => 'Télécharger hors ligne';

  @override
  String get removeDownload => 'Supprimer le téléchargement';

  @override
  String get removeDownloadConfirmTitle => 'Supprimer la copie enregistrée ?';

  @override
  String get removeDownloadConfirmBody =>
      'L’original enregistré sera supprimé de cet appareil.';

  @override
  String get downloadQueued => 'En file pour téléchargement hors ligne';

  @override
  String get downloadRemoved => 'Téléchargement hors ligne supprimé';

  @override
  String get downloadQueue => 'File de téléchargement';

  @override
  String get waitingForWifi => 'En attente du Wi-Fi';

  @override
  String get waitingForStorage => 'En attente d’espace de stockage';

  @override
  String get waitingForSdCard => 'En attente de la carte SD';

  @override
  String get failedDownloads => 'Téléchargements échoués';

  @override
  String get clearQueue => 'Vider la file';

  @override
  String get offlineAvailable => 'Disponible hors ligne';

  @override
  String get offlineUpdateAvailable => 'Mise à jour disponible';

  @override
  String get offlineServerCopyMissing => 'Copie serveur absente';

  @override
  String get offlineStorageUnavailable => 'Carte SD indisponible';

  @override
  String get downloadAlbumForOffline => 'Télécharger l’album hors ligne';

  @override
  String get downloadPlaylistForOffline => 'Télécharger la liste hors ligne';

  @override
  String get removeAlbumDownloads => 'Supprimer les téléchargements de l’album';

  @override
  String get removePlaylistDownloads =>
      'Supprimer les téléchargements de la liste';

  @override
  String get downloadInProgress => 'Téléchargement de la copie hors ligne';

  @override
  String get librarySourceDownloaded => 'Téléchargés';

  @override
  String get internalStorage => 'Stockage interne';

  @override
  String get sdCardStorage => 'Carte SD';

  @override
  String get upnpResourceUnavailable => 'Ressource UPnP indisponible';

  @override
  String get saveLocalCopy => 'Enregistrer une copie locale';

  @override
  String get reloadFromServer => 'Recharger depuis le serveur';

  @override
  String get reloadedPlaylistFromServer => 'Liste rechargée depuis le serveur.';

  @override
  String get couldNotReloadPlaylist => 'Impossible de recharger la liste.';

  @override
  String get playlistSavedLocally =>
      'Une copie locale a été enregistrée dans vos listes.';

  @override
  String get playlistChangedReorder =>
      'La liste a changé sur le serveur. Le nouvel ordre n’a pas été enregistré.';

  @override
  String get playlistChangedRemove =>
      'La liste a changé sur le serveur. Le morceau n’a pas été supprimé.';

  @override
  String get couldNotReorderPlaylist => 'Impossible de réorganiser la liste.';

  @override
  String get couldNotRemoveSong => 'Impossible de supprimer le morceau.';

  @override
  String get couldNotDeletePlaylist => 'Impossible de supprimer la playlist.';

  @override
  String get downloadCompleteTitle => 'Téléchargement terminé';

  @override
  String downloadCompleteBody(String title) {
    return '$title est disponible hors ligne';
  }

  @override
  String get downloadsCompleteTitle => 'Téléchargements terminés';

  @override
  String downloadsCompleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres sont disponibles hors ligne',
      one: '$count titre est disponible hors ligne',
    );
    return '$_temp0';
  }

  @override
  String get downloadsFinishedTitle => 'Téléchargements terminés';

  @override
  String downloadsFinishedBody(int completed, int failed) {
    return '$completed téléchargés, $failed échoués';
  }

  @override
  String get restoreFolderAccess => 'Restaurer l’accès au dossier';

  @override
  String scanMetadataProgress(int processed, int total) {
    return '$processed sur $total fichiers de métadonnées';
  }

  @override
  String scanCueTracksFound(int count) {
    return '$count pistes CUE';
  }

  @override
  String get networkAutoSync => 'Synchronisation automatique';

  @override
  String get networkAutoSyncSubtitle =>
      'Actualisez la bibliothèque de ce serveur en arrière-plan selon un planning.';

  @override
  String get networkAutoSyncRequiresSync =>
      'Lancez une synchronisation de la bibliothèque une fois avant d’activer la synchronisation automatique.';

  @override
  String get networkAutoSyncFrequency => 'Fréquence';

  @override
  String networkAutoSyncEveryHours(int hours) {
    return 'Toutes les $hours heures';
  }

  @override
  String get networkAutoSyncWifiOnly => 'Wi-Fi ou Ethernet uniquement';

  @override
  String get networkAutoSyncWifiOnlySubtitle =>
      'Ignorer les données mobiles, les VPN et les connexions inconnues.';

  @override
  String get networkAutoSyncChargingOnly => 'Uniquement en charge';

  @override
  String get networkAutoSyncChargingOnlySubtitle =>
      'Attendre que le téléphone soit en charge.';

  @override
  String get networkAutoSyncLastSuccess =>
      'Dernière synchronisation réussie de la bibliothèque';

  @override
  String get networkAutoSyncNextEligible =>
      'Prochaine synchronisation éligible';

  @override
  String get networkAutoSyncWaiting => 'En attente';

  @override
  String get networkAutoSyncWaitingOffline => 'En attente d’une connexion';

  @override
  String get networkAutoSyncWaitingWifi => 'En attente de Wi-Fi ou Ethernet';

  @override
  String get networkAutoSyncWaitingCharging => 'En attente de charge';

  @override
  String get networkAutoSyncWaitingSuspended =>
      'La synchronisation automatique est en pause';

  @override
  String get networkAutoSyncWaitingPendingScope =>
      'En attente que vous vérifiiez la portée de synchronisation sélectionnée';

  @override
  String get networkAutoSyncWaitingNotDue =>
      'En attente du prochain intervalle';

  @override
  String get networkAutoSyncPausedAuth =>
      'En pause car la connexion a échoué. Mettez à jour les identifiants, puis reprenez.';

  @override
  String get networkAutoSyncPausedEmpty =>
      'En pause car le serveur a renvoyé une bibliothèque vide. Vérifiez le serveur, puis reprenez.';

  @override
  String get networkAutoSyncResume =>
      'Reprendre la synchronisation automatique';

  @override
  String get networkAutoSyncAndroidNote =>
      'Android peut retarder les synchronisations en arrière-plan lorsque le téléphone est en mode Doze, que la batterie est faible ou que Flick est arrêté de force. Les synchronisations planifiées réussies restent silencieuses.';

  @override
  String get networkAutoSyncSaveFailed =>
      'Impossible d’enregistrer les paramètres de synchronisation automatique.';

  @override
  String get networkSyncTriggerManual => 'Manuel';

  @override
  String get networkSyncTriggerScheduled => 'Planifiée';

  @override
  String get networkSyncTriggerRetry => 'Nouvelle tentative';

  @override
  String get networkSyncTriggerSyncAll => 'Tout synchroniser';

  @override
  String get networkSyncTriggerScopeChange => 'Modification de portée';

  @override
  String get networkSyncReconciliationAuthoritative => 'Inventaire complet';

  @override
  String get networkSyncReconciliationDelta => 'Éléments modifiés';

  @override
  String get networkSyncReconciliationUnchanged =>
      'Aucune modification de piste';

  @override
  String get networkSyncHistory => 'Historique de synchronisation';

  @override
  String get networkSyncHistorySubtitle =>
      'Exécutions récentes manuelles et planifiées';

  @override
  String get networkSyncHistoryEmpty =>
      'Aucune exécution de synchronisation enregistrée';

  @override
  String get networkSyncHistoryViewAll => 'Tout afficher';

  @override
  String get networkSyncHistoryClear => 'Effacer l’historique';

  @override
  String get networkSyncHistoryClearConfirm =>
      'Supprimer tout l’historique de synchronisation de ce serveur ? La bibliothèque et les téléchargements actuels sont conservés.';

  @override
  String get networkSyncHistoryCleared =>
      'Historique de synchronisation effacé';

  @override
  String get networkSyncHistoryCounters => 'Modifications';

  @override
  String networkSyncHistoryChanges(int added, int updated, int removed) {
    return '$added ajoutés · $updated mis à jour · $removed supprimés';
  }

  @override
  String networkSyncHistoryRetries(int count) {
    return '$count nouvelles tentatives';
  }

  @override
  String get networkSyncHistoryDuration => 'Durée';

  @override
  String networkSyncHistoryDurationValue(int seconds) {
    return '$seconds s';
  }

  @override
  String get networkSyncHistoryCommitted => 'Bibliothèque mise à jour';

  @override
  String get networkSyncHistoryNotCommitted => 'Bibliothèque inchangée';

  @override
  String networkSyncHistoryRunTitle(int generation) {
    return 'Exécution de synchronisation #$generation';
  }

  @override
  String get networkSyncHistoryRequestedMode => 'Mode demandé';

  @override
  String get networkSyncHistoryEffectiveMode => 'Mode appliqué';

  @override
  String get networkSyncHistoryReconciliation => 'Rapprochement';

  @override
  String get networkSyncHistoryProtocol => 'Protocole';

  @override
  String get networkSyncHistoryTrigger => 'Déclencheur';

  @override
  String get networkSyncHistoryFinishedAt => 'Terminé';

  @override
  String get networkSyncActionUpdateCredentials =>
      'Mettre à jour les identifiants';

  @override
  String get networkSyncActionTestConnection => 'Tester la connexion';

  @override
  String get networkSyncActionCheckAccess => 'Vérifier l’accès au serveur';

  @override
  String get networkSyncActionRunDiagnostics => 'Lancer les diagnostics';

  @override
  String get networkSyncActionManageStorage => 'Gérer le stockage';

  @override
  String get networkSyncActionRetrySync => 'Relancer la synchronisation';

  @override
  String get networkSyncActionReviewLibrary => 'Vérifier la bibliothèque';

  @override
  String get networkSyncCredentialsUpdatedMessage =>
      'Identifiants mis à jour. Relancez la synchronisation maintenant ou reprenez la synchronisation automatique si elle était en pause.';

  @override
  String get networkStorageReserveNote =>
      'Flick conserve 512 Mio libres sur le volume de téléchargement pour éviter les échecs de lecture et de mises à jour système.';

  @override
  String get networkStorageCacheNote =>
      'Effacer le cache temporaire libère de l’espace et conserve les téléchargements hors ligne permanents.';

  @override
  String networkStorageUnavailableFiles(int count) {
    return '$count fichiers téléchargés sont indisponibles car leur volume de stockage est hors ligne.';
  }

  @override
  String get networkStorageSourceMissingHint =>
      'Le serveur ne dispose plus de ces pistes. Vérifiez-les pour supprimer les téléchargements obsolètes.';

  @override
  String get networkStorageUpdateAvailableHint =>
      'Des copies plus récentes sont disponibles sur le serveur. Actualisez les téléchargements pour les mettre à jour.';

  @override
  String get networkStorageRefreshDownloads =>
      'Actualiser les mises à jour disponibles';

  @override
  String get networkStorageNoVolume =>
      'Le stockage des téléchargements est indisponible. Connectez la carte SD ou choisissez un autre emplacement.';

  @override
  String get networkStorageWaitingJobs =>
      'Certains téléchargements attendent du stockage ou du Wi-Fi.';

  @override
  String get networkStorageChangeLocationNote =>
      'Changer d’emplacement n’affecte que les nouveaux téléchargements ; les existants restent là où ils sont.';

  @override
  String get networkStorageFlaggedDownloads => 'Téléchargements à vérifier';

  @override
  String offlineDownloadedOfTotal(int downloaded, int total) {
    return '$downloaded sur $total téléchargés';
  }

  @override
  String get matchSource => 'Suivre la source';

  @override
  String get matchSourceFormatDescription =>
      'Conserve la fréquence et la profondeur de bits du morceau si le DAC les prend en charge';

  @override
  String get usbDacChooseOutputTitle => 'DAC USB connecté';

  @override
  String usbDacChooseOutputMessage(String device) {
    return 'Comment Flick doit-il lire via $device ?';
  }

  @override
  String get usbDacAndroidShared => 'Audio Android (mixeur partagé)';

  @override
  String get usbDacAndroidSharedSubtitle =>
      'Utilise la voie audio USB d\'Android et le volume système.';

  @override
  String get usbDacDirectDsp => 'USB direct avec DSP';

  @override
  String get usbDacDirectDspSubtitle =>
      'Flick contrôle le DAC directement avec EQ, DSP et volume logiciel. Le bit-perfect est désactivé.';

  @override
  String get usbDacDirectBitPerfect => 'USB direct bit-perfect';

  @override
  String get usbDacDirectBitPerfectSubtitle =>
      'Contourne le mixeur Android et le DSP pour la voie la plus propre.';

  @override
  String get usbDacDirectVolumeOnly => 'USB direct — Volume uniquement';

  @override
  String get usbDacDirectVolumeOnlySubtitle =>
      'Conserve la fréquence d’échantillonnage source lorsqu’elle est prise en charge, contourne le mixage Android et les effets, et permet le réglage du volume. Le bit-perfect est désactivé.';

  @override
  String get disabledInVolumeOnlyUsbDac =>
      'Désactivé en mode Volume uniquement (la fréquence source est conservée)';

  @override
  String get enableSoftwareVolume => 'Activer le volume logiciel';

  @override
  String get enableSoftwareVolumeTitle => 'Utiliser le volume logiciel ?';

  @override
  String get enableSoftwareVolumeMessage =>
      'Volume uniquement désactive le bit-perfect et applique une atténuation logicielle, ce qui modifie les échantillons audio. Flick conserve la fréquence source lorsque votre DAC la prend en charge.';

  @override
  String get sourceFormat => 'Format source';

  @override
  String get requestedOutputFormat => 'Format demandé';

  @override
  String get negotiatedUsbFormat => 'Format USB négocié';

  @override
  String get usbOutputFormatStrategy => 'Stratégie de format de sortie';

  @override
  String get resamplingActiveLabel => 'Rééchantillonnage actif';

  @override
  String get resamplingInactiveLabel => 'Aucun rééchantillonnage';

  @override
  String get dspProcessingActive => 'Traitement DSP actif';

  @override
  String get bitPerfectProcessingBypassed => 'Voie bit-perfect · DSP contourné';

  @override
  String usbDacOutputModeApplied(String mode, String device) {
    return '$mode activé pour $device.';
  }

  @override
  String usbDacOutputModeFailed(String mode, String device) {
    return 'Impossible de passer $device en $mode. Consultez les diagnostics USB.';
  }

  @override
  String get buildFlavorCanary => 'nightly — version de test';

  @override
  String get canaryUpdateAvailable => 'Mise à jour nightly disponible';

  @override
  String get canaryUpdateSubtitle =>
      'Une nouvelle version nightly est disponible pour les tests.';

  @override
  String get downloadCanaryUpdate => 'Télécharger nightly';

  @override
  String get getCanaryUpdate =>
      'Obtenez la dernière version nightly depuis GitHub.';

  @override
  String get flickChecksCanaryChannelFor =>
      'Flick vérifie la version nightly sur GitHub lorsque vous êtes en ligne';

  @override
  String get canaryUpdateDownloading =>
      'Téléchargement de la mise à jour nightly…';

  @override
  String canaryUpdateDownloadingPercent(int percent) {
    return 'Téléchargement de la mise à jour nightly… $percent %';
  }

  @override
  String get canaryUpdateVerifying => 'Vérification de la mise à jour nightly…';

  @override
  String get canaryUpdateVerificationFailed =>
      'La mise à jour téléchargée n\'a pas pu être vérifiée.';

  @override
  String get canaryUpdatePermissionRequired =>
      'Autorisez les installations pour Flick Nightly, puis revenez dans Flick pour continuer.';

  @override
  String get canaryUpdateAllowInstalls => 'Autoriser les installations';

  @override
  String get canaryUpdateInstalling =>
      'Confirmez la mise à jour dans l\'installateur du système.';

  @override
  String get canaryUpdateFailed =>
      'Impossible d\'installer la mise à jour nightly.';

  @override
  String get canaryUpdateCanceled => 'Mise à jour nightly annulée.';

  @override
  String get canaryUpdateInstalled => 'Mise à jour nightly installée.';

  @override
  String get reduceVolumeOnStartup => 'Réduire le volume au démarrage';

  @override
  String get reduceVolumeOnStartupSubtitle =>
      'Abaisse la lecture à un niveau sûr lorsque Flick s\'ouvre avec un casque connecté. Les nouvelles connexions sont toujours abaissées.';

  @override
  String get scrobbleToLastFm => 'Scrobbler sur Last.fm';

  @override
  String get scrobbleToLastFmSubtitle =>
      'N\'envoyer les écoutes que lorsque vous êtes connecté et que cette option est activée. La désactiver supprime les scrobbles non envoyés.';

  @override
  String get scrobbleToListenBrainz => 'Scrobbler sur ListenBrainz';

  @override
  String get scrobbleToListenBrainzSubtitle =>
      'N\'envoyer les écoutes que lorsque vous êtes connecté et que cette option est activée. La désactiver supprime les écoutes non envoyées.';

  @override
  String get scrobblingPaused => 'Le scrobbling est en pause';

  @override
  String get autoeqProviderOpra => 'OPRA';

  @override
  String get autoeqProviderSquiglink => 'Squiglink';

  @override
  String autoeqOnlinePartialFailure(Object arg1) {
    return 'Some online providers failed: $arg1';
  }

  @override
  String autoeqSquiglinkMeasurements(Object arg1) {
    return '$arg1 Squiglink measurements. Pick one to fit EQ.';
  }

  @override
  String get autoeqFitSheetTitle => 'Fit EQ from measurement';

  @override
  String get autoeqFlatTarget => 'Flat target';

  @override
  String get autoeqImportTarget => 'Import target';

  @override
  String get autoeqFitAction => 'Fit EQ';

  @override
  String get autoeqFitting => 'Fitting...';

  @override
  String autoeqFitResult(Object arg1, Object arg2, Object arg3) {
    return '$arg1 bands · residual $arg2 dB RMS · preamp $arg3 dB';
  }

  @override
  String get autoeqFitFailed => 'Could not fit this measurement.';

  @override
  String get autoeqTargetImportFailed => 'Could not read that target curve.';

  @override
  String autoeqMeasurementAttribution(Object arg1, Object arg2) {
    return 'Measurement by $arg1 via $arg2. Preset generated on this device.';
  }

  @override
  String get autoeqOpraAttribution =>
      'OPRA presets by their credited creators via OPRA (Open Profiles for Revealing Audio). OPRA data is licensed CC BY-SA 4.0.';

  @override
  String get autoeqOpraOpenProject => 'Open OPRA project';

  @override
  String get couldNotEmbedArtwork =>
      'Impossible d’intégrer la pochette au fichier audio.';

  @override
  String couldNotEmbedArtworkWithReason(String error) {
    return 'Impossible d’intégrer la pochette : $error';
  }

  @override
  String get couldNotRestoreOriginalAudioFile =>
      'Impossible de restaurer le fichier audio d’origine. Le fichier est peut-être endommagé.';

  @override
  String get couldNotVerifyEmbeddedArtwork =>
      'Impossible de vérifier la pochette intégrée ; le fichier d’origine a été restauré.';

  @override
  String get fileChangedWhileEmbeddingArtwork =>
      'Le fichier audio a été modifié pendant l’intégration de la pochette. Réessayez.';

  @override
  String get onlyLocalSongsCanEmbedArtwork =>
      'Seules les chansons locales peuvent recevoir une pochette intégrée.';

  @override
  String get onlyFlacAndMp3SupportArtworkEmbedding =>
      'L’intégration d’une pochette est actuellement prise en charge uniquement pour les fichiers FLAC et MP3.';

  @override
  String get embedInAudioFile => 'Intégrer au fichier audio';

  @override
  String get embedArtworkOnlySong =>
      'L’intégration ne concerne que ce morceau.';

  @override
  String get embedArtworkOnlineUnavailable =>
      'La pochette en ligne ne peut pas être intégrée. Choisissez une image JPEG ou PNG locale que vous possédez ou que vous avez le droit d’utiliser.';

  @override
  String get embedArtworkConfirmTitle => 'Intégrer une pochette à ce fichier ?';

  @override
  String get embedArtworkConfirmBody =>
      'Flick remplacera la pochette de face intégrée à ce fichier audio. Les autres balises, images et données audio sont conservées. Le fichier d’origine est restauré si l’écriture échoue.';

  @override
  String get embedArtworkRightsConfirmation =>
      'Je possède cette image ou j’ai l’autorisation de l’utiliser.';

  @override
  String get embedArtworkConfirmButton => 'Intégrer';

  @override
  String embeddedArtworkFor(String title) {
    return 'Pochette intégrée dans $title';
  }

  @override
  String get gridColumns => 'Colonnes de la grille';

  @override
  String get gridColumnsAutomaticHint => 'S\'adapte à la largeur de l\'écran';

  @override
  String albumGridColumnsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colonnes',
      one: '1 colonne',
    );
    return '$_temp0';
  }

  @override
  String get songViewGrid => 'Affichage des chansons : grille';

  @override
  String get useTheGridSongsBrowser =>
      'Utilisez le navigateur de chansons en grille';
}
