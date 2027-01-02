// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appRouterTitle => 'アプリ・ルーター';

  @override
  String get appRouterSubtitle => '実験的機能 · FlickのUSB出力経由で別のアプリを再生する。';

  @override
  String get appRouterRoutingSection => 'ルーティング';

  @override
  String get appRouterOptionsSection => 'オプション';

  @override
  String get appRouterEnable => 'アプリルーターを有効にする';

  @override
  String get appRouterEnableHint => '操作画面が表示されます。各セッションの開始は、引き続き手動で行ってください。';

  @override
  String get appRouterSilencePhoneOutput => 'ルーティング中に電話の出力をミュートする';

  @override
  String get appRouterPhoneOutputSummary =>
      'Androidのメディア音量をゼロに設定します。これにより、他のアプリにも影響します。DACの音量は変わりません。';

  @override
  String get appRouterSilencePhoneOutputHint =>
      'Androidのメディア音量をゼロに設定します（DACの音量ではありません）。他のメディアアプリもミュートされます。「停止」時に、音量やオーディオ出力を変更していない限り、以前の音量レベルに戻ります。開始する前にこの設定を変更してください。';

  @override
  String get appRouterPhoneOutputSilenced =>
      'Androidのメディア出力がミュートされる・DACの音量は変わらない';

  @override
  String get appRouterUnavailable => 'Android 10以降および互換性のあるUSB DACが必要です。';

  @override
  String get appRouterEchoTitle => '携帯電話から音が出ているか確認してください';

  @override
  String get appRouterEchoWarning =>
      'Androidは、通常の出力を上書きするのではなく、オーディオを複製します。スマートフォンとDACの両方から音が出る場合は、オプションの「スマートフォン出力のミュート」機能を使用するか、Androidのメディア音量をゼロに設定してください。「停止」操作やDACの接続解除後も、ソースアプリは再生を継続します。';

  @override
  String get appRouterCaptureExplanation =>
      '選択したアプリがAndroidによるキャプチャを許可しているオーディオのみルーティング可能です。Flickがオーディオを受信する前に、Android側でミキシングやリサンプリングが行われる場合があります。これはソースからDACまでのビットパーフェクト再生が保証されているわけではなく、またレイテンシーのため、動画には適していません。';

  @override
  String get appRouterSource => '音楽アプリ';

  @override
  String get appRouterChooseSource => 'アプリを選ぶ';

  @override
  String get appRouterDac => 'USB DAC';

  @override
  String get appRouterChooseDac => '接続済みのDACを選択してください';

  @override
  String get appRouterNoDacs => 'USB DACが見つかりません。USB DACを接続してから、ページを更新してください。';

  @override
  String get appRouterRefresh => 'DACの再読み込み';

  @override
  String get appRouterFormat => '録音：48 kHz・16ビット・ステレオPCM';

  @override
  String get appRouterSourceUnverified => '出典の正確性は確認されていません';

  @override
  String appRouterDacRate(int rate) {
    return 'DAC：${rate}Hz';
  }

  @override
  String appRouterBufferFill(int buffer) {
    return 'バッファ：$bufferミリ秒';
  }

  @override
  String get appRouterNoAudio =>
      '今のところ、音が出ない状態です。選択したアプリで音楽を再生してください。電話出力のミュート機能が有効になっている場合は、ルーティングを停止し、その機能をオフにしてから再度試してください。一部のデバイスでは、キャプチャ音もミュートされる場合があります。それ以外の場合は、アプリやデバイスがキャプチャをブロックしている可能性があります。';

  @override
  String get appRouterStop => 'ルーティングを停止する';

  @override
  String get appRouterStart => 'ルーティングを開始する';

  @override
  String get appRouterStartHint =>
      'Androidのオーディオアクセスおよびキャプチャの権限を許可してから、選択したアプリで再生してください。';

  @override
  String get appRouterAfterStart =>
      'その後、音楽アプリを開いてそこで再生してください。Flickでの再生は、ルーティングを停止し、Flickで改めて明示的に再生を開始するまで停止したままになります。';

  @override
  String get appRouterHowItWorks => 'ルーティングの仕組み';

  @override
  String get appRouterPermissions =>
      'Androidは、音声へのアクセス（「マイク」と表示されます）と録音への同意を求めます。Flickは再生音のみをキャプチャし、マイクからの音声はキャプチャしません。何も保存されず、ネットワーク経由で送信されることもありません。';

  @override
  String get appRouterPermissionDenied => '音声の録音またはUSBへのアクセス許可が与えられませんでした。';

  @override
  String get appRouterSearchApps => 'インストール済みのアプリを検索する';

  @override
  String get appRouterNoApps => '一致するアプリはありません。';

  @override
  String get appRouterCheckingPermissions => 'オーディオおよびUSBの権限を確認中…';

  @override
  String get appRouterPreparing => 'Flickの再生を停止中…';

  @override
  String get appRouterConsent => 'Androidの同意待ち中…';

  @override
  String get appRouterStarting => '音声の録音を開始します…';

  @override
  String get appRouterCapturing => 'オーディオのルーティング';

  @override
  String get appRouterStopping => 'USBの接続を停止して解放する…';

  @override
  String get appRouterFailed => 'ルーティングがエラーで停止しました';

  @override
  String get appRouterStopped => 'ルーティングしない';

  @override
  String get appRouterEnableRequired =>
      'まず、Android 10 以降で App Router を有効にしてください。';

  @override
  String get appRouterAlreadyRunning => 'App Router のセッションがすでに開始されているか、実行中です。';

  @override
  String get appRouterStopBeforeChanging =>
      '携帯電話の出力ミュート設定を変更する前に、App Routerを停止してください。';

  @override
  String get appRouterSaveFailed => 'App Routerの設定を保存できませんでした。';

  @override
  String get appRouterDiagnosticsTitle => 'セッションの診断';

  @override
  String get appRouterDiagnosticsHint =>
      'デバイス、アプリ、ストリームの詳細をコピーします（音声やトラック情報は含まれません）。直近のセッションは、Flickのプロセスが実行されている間のみ保持されます。共有する前にレポートを確認してください。';

  @override
  String get appRouterDiagnosticsEmpty =>
      '診断情報を収集するためにルーティングセッションを開始します。コピー操作では、再生やキャプチャは決して開始されません。';

  @override
  String get appRouterDiagnosticsCurrent => '現在のセッション';

  @override
  String get appRouterDiagnosticsLast => '前回のセッション';

  @override
  String appRouterDiagnosticsSummary(
    int seconds,
    String underruns,
    String dropped,
  ) {
    return '$seconds s · アンダーラン：$underruns · サンプルドロップ：$dropped';
  }

  @override
  String get appRouterCopyDiagnostics => '診断情報のコピー';

  @override
  String get appRouterDiagnosticsCopied => 'App Router の診断情報のコピーが完了しました';

  @override
  String get lockScreenVisualizerTitle => 'ロック画面用ビジュアライザー';

  @override
  String get lockScreenVisualizerDescription =>
      'ロック画面上で、真っ黒な背景に滑らかなフルスクリーンのビジュアライザーのみを表示します。AODスタイルで、システムのAODではありません。デバイスはロックされたままです。自動的に起動することはありません。';

  @override
  String get lockScreenVisualizerOpen => 'ビジュアライザー画面を開く';

  @override
  String get lockScreenVisualizerInstructions =>
      'ここで開き、スマートフォンをロックして画面をオンにしてください。ビジュアライザーのスタイル、色、周波数、動きが反映されます。タップするか「戻る」をタップして閉じます。通常の画面タイムアウトは適用されます。システムのAODではアニメーションは表示されません。';

  @override
  String get lockScreenVisualizerHint =>
      'タップするか、「戻る」ボタンをタップして閉じます。デバイスはロックされたままになります。この画面は、システムのAODではアニメーション表示されません。';

  @override
  String get lockScreenVisualizerNoTrack => 'Flickで曲を再生して、そのスペクトルを確認してみましょう。';

  @override
  String get lockScreenVisualizerPaused => '再生が一時停止しました';

  @override
  String get lockScreenVisualizerOpenFailed =>
      '開くことができませんでした。「Flick」のロックを解除したままにし、標準（just_audio）またはFlickのハイクオリティエンジンのPCMを使用し、要求された場合はマイクへのアクセスを許可してください。';

  @override
  String get lockScreenVisualizerSimulatedTitle => 'シミュレーションによるAOD（実験的）';

  @override
  String get lockScreenVisualizerSimulatedDescription =>
      '曲の再生中に画面をロックすると、ディスプレイがオンになり、同じビジュアライザーが表示されます。これはシステムのAOD（常時表示）機能ではありません。画面はオンのままとなり、バッテリー消費量が増加し、他のアプリよりもディスプレイへの優先権が必要です。30分経過するか、バッテリー残量が少なくなると停止します。';

  @override
  String get lockScreenVisualizerSimulatedPermission =>
      'システム設定で「他のアプリの上に表示を許可」を有効にすると、シミュレートされたAODが利用できるようになります。';

  @override
  String get tourCore => '音楽を検索して再生する';

  @override
  String get tourLibrary => 'ライブラリツール';

  @override
  String get tourPlayer => 'プレーヤーとキュー';

  @override
  String get tourAppearance => 'Flickを自分だけのものにしよう';

  @override
  String get tourAudio => 'オーディオと出力';

  @override
  String get tourGuides => 'ガイドを見る';

  @override
  String get tourPickerBody => '簡単なガイドを選んでください。実際の操作を試すか、自分のペースで進めてください。';

  @override
  String get tourWelcomeTitle => 'あなたの音楽、あと一歩のところまで';

  @override
  String get tourWelcomeBody =>
      '曲を選んで再生し、プレーヤーと出会おう。実際の操作を試すことも、試さずにそのまま続けることも、いつでも終了することもできます。';

  @override
  String get tourAddBody =>
      'スキャンする音楽フォルダを選択すると、そのフォルダのみがスキャンされます。フォルダ選択画面をキャンセルしたり、何も追加せずに続行したりすることもできます。ライブラリの準備が整うと、ここに楽曲やプレーヤーの操作ボタンが表示されます。';

  @override
  String get tourSearchBody =>
      'ハイライト表示された検索欄に曲名やアーティスト名を入力してください。ナビゲーションに追加すると、検索機能は専用のタブで表示されます。閲覧したい場合は、そのまま進めてください。';

  @override
  String get tourPlayTitle => '何か遊んでみる';

  @override
  String get tourPlayBody =>
      '聴きたい曲をタップしてください。再生が始まると、ガイドは次のステップに進みます。自動的に再生が始まることはありません。音楽が利用できない場合や再生に失敗した場合でも、ガイドを続行することができます。';

  @override
  String get tourMiniBody =>
      'ミニプレーヤーは再生中の音楽に合わせて表示されます。タップするとフルプレーヤーが開きます。または、下の「プレーヤーを開く」をご利用ください。まず曲を読み込む必要がありますが、曲がない状態でも操作を続けることは可能です。';

  @override
  String get tourFullBody =>
      'プレーヤーを使って、一時停止、スキップ、早送り・巻き戻しを行ってください。再生リスト、歌詞の表示、その他の操作は、選択したレイアウトによって異なります。このガイドでは、音量、再生リスト、オーディオ設定を変更することはありません。';

  @override
  String get tourFinishTitle => 'ここからは任せて';

  @override
  String get tourFinishBody =>
      '「完了」をタップすると、このガイドが閉じられます。いつでも別のガイドを試すことができます。また、「設定」→「アプリ情報」→「インタラクティブチュートリアル」から再度アクセスすることもできます。';

  @override
  String get tourSortBody =>
      'ハイライト表示されている並べ替えコントロールを開いて、並べ替えやフィルタ機能を確認してください。このガイドでは、これを開くだけで十分です。ライブラリの表示を変更する必要はありません。';

  @override
  String get tourActionsBody =>
      '曲を長押しすると、「次に再生」、「キューに追加」、曲の情報などの操作が表示されます。メニューを開いても、キューの内容は変更されません。まだ曲が追加されていない場合は、そのまま続けてください。';

  @override
  String get tourPlaylistsBody =>
      'ライブラリメニューまたはカスタマイズしたナビゲーションからプレイリストを探してください。曲の操作機能を使って、その曲をプレイリストに追加できます。詳細な手順については、プレイリストガイドをご覧ください。';

  @override
  String get tourQueueBody =>
      'フルプレーヤーから「キューを開く」を選択すると、次に再生される曲を確認できます。このボタンの位置はレイアウトによって異なります。曲の順番を変更したり削除したりすることなく、確認することができます。';

  @override
  String get tourLyricsBody =>
      'レイアウトに歌詞表示機能が含まれている場合は、フルプレーヤーで歌詞を表示してください。すべての曲で歌詞が利用可能なわけではありません。コントロールや歌詞が表示されない場合は、そのまま進めるか、マニュアルをお読みください。';

  @override
  String get tourNavBody =>
      'ナビゲーションバーを長押ししてカスタマイズするか、下の「ナビゲーション設定」を開いてください。タブの内容や順序はご自身で選択してください。このガイドによって変更されることはありません。';

  @override
  String get tourPlayerLayoutTitle => 'あなたにぴったりのプレーヤー';

  @override
  String get tourLayoutBody =>
      '「プレーヤーのレイアウト」を確認して、プレーヤーの外観や表示するアクションを選択してください。変更は任意ですので、ご自身で自由に設定してください。';

  @override
  String get tourOutputTitle => '出力を把握する';

  @override
  String get tourOutputBody =>
      'オーディオ設定には、利用可能な出力パスが表示されます。USB DAC およびデバイスのハイレゾ対応は、接続されているハードウェアによって異なります。このガイドでは、特定のモードを有効にしたり、ビットパーフェクトな出力を保証したりするものではありません。プレーヤーの出力インジケーターをご確認ください。';

  @override
  String get tourDspTitle => '意図的に音を形作る';

  @override
  String get tourDspBody =>
      'イコライザーやその他のDSPツールはオプションです。信号処理を行うと信号が変化し、ビットパーフェクトな再生という目標と矛盾する可能性があります。何も有効にせずに各コントロールを試してみて、オーディオパスを変更する前にマニュアルを確認してください。';

  @override
  String get tourNotNow => '今はいい';

  @override
  String get tourEnd => 'ツアー終了';

  @override
  String get tourStart => 'ツアーを開始する';

  @override
  String get tourContinue => '続きを読む';

  @override
  String get tourUseCurrent => '現在の曲を使用する';

  @override
  String get tourReadMore => '取扱説明書でこれを読んでください';

  @override
  String get tourOpenNavigation => 'ナビゲーション設定を開く';

  @override
  String get tourOpenLayout => '「Open Player」のレイアウト';

  @override
  String get tourOpenAudio => '「オーディオ設定」を開く';

  @override
  String get tourActionConfirmed => '了解しました。では、次のステップに進みましょう。';

  @override
  String get tourUnavailable => 'コントロールが表示されませんか？そのまま続行するか、以下のマニュアルをご利用ください。';

  @override
  String get onboardingShowMeAround => 'このあたりを案内してください';

  @override
  String get onboardingStartListening => '再生を開始';

  @override
  String get onboardingExplore => 'Flickを探索する';

  @override
  String get musicImportChooseFolder => '音楽フォルダを選択してください';

  @override
  String get musicImportChooseAnother => '別のフォルダを選択してください';

  @override
  String get musicImportPrivacy =>
      '選択したフォルダのみがスキャンされます。後で「設定」からフォルダを追加することもできます。';

  @override
  String get musicImportPicking =>
      'システムピッカーからフォルダを選択してください。キャンセルして、後で再度試すこともできます。';

  @override
  String get musicImportScanning =>
      '音楽のスキャン中。スキャンが実行されている間も、引き続き探索を続けることができます。';

  @override
  String get musicImportStopping => 'スキャンを停止中…';

  @override
  String get musicImportEmpty =>
      'このフォルダには対応している音楽ファイルが見つかりませんでした。別のフォルダを試してみてください。';

  @override
  String get musicImportCancelled =>
      'インポートがキャンセルされました。すでにインポート済みの曲はライブラリに残ります。いつでも再度お試しください。';

  @override
  String get musicImportUnavailable =>
      'このフォルダは利用できません。ストレージを再接続して再試行するか、フォルダを再度選択してアクセスを復元してください。';

  @override
  String get musicImportFailed =>
      'このフォルダをインポートできませんでした。フォルダにアクセスできることを確認してから、再試行するか、別のフォルダを選択してください。';

  @override
  String get musicImportOverlapping =>
      'このフォルダは、ライブラリにすでに存在するフォルダと重複しています。別のフォルダを選択するか、「設定」で既存のフォルダを再スキャンしてください。';

  @override
  String get musicImportBusy =>
      '別のライブラリ処理が実行中です。インポートする前に、処理が完了するのを待つか、処理を停止してください。';

  @override
  String get musicImportInterrupted =>
      '前回のインポートが中断されました。このフォルダを再度スキャンするか、別のフォルダを選択してください。';

  @override
  String musicImportLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ライブラリに$count曲あります。',
      one: 'ライブラリに1曲あります。',
      zero: 'ライブラリにはまだ曲がありません。',
    );
    return '$_temp0';
  }

  @override
  String musicImportFound(int count) {
    return '$count曲が見つかりました';
  }

  @override
  String musicImportProcessed(int processed, int total) {
    return '$processed件のファイルが処理されました（$total件のうち）';
  }

  @override
  String get filipinoDonationNote => 'Flickをご支援いただき、ありがとうございます。';

  @override
  String get playingLabel => '再生中';

  @override
  String get aDraggableOverlayShowsWhileUsing =>
      '他のアプリを使用中に、ドラッグ可能なオーバーレイが表示される';

  @override
  String get aLittleRecordOfWhatStayed => '繰り返し聴き続けた曲のちょっとした記録。';

  @override
  String get aNewerFlickBuildIsOn => 'PlayストアにFlickの新しいビルドが公開されています。';

  @override
  String get aPlaylistWithThisNameAlready => 'この名前のプレイリストはすでに存在します';

  @override
  String get aPremiumMusicPlayerWithCustom =>
      'Rustを基盤とした独自のUAC 2.0を搭載したプレミアム音楽プレーヤーで、最高のオーディオ体験を実現します。';

  @override
  String get aSmoothContinuousWaveAcrossFrequencies => '周波数帯全体にわたる滑らかな連続波';

  @override
  String get aSongWithALongTitle => 'タイトルが長い曲の試聴';

  @override
  String get aSwipeGestureWhenConfigured =>
      'スワイプ操作（設定済みの場合）を行うと、ミニプレーヤー内のインラインビジュアライザーの表示が切り替わります。';

  @override
  String get aTighterMixOfFavoritesAnd =>
      'お気に入りの曲や、何度も繰り返し聴きたくなる曲が、より凝縮されたラインナップです。';

  @override
  String get aWeekAndCountingYourDedication =>
      '1週間が過ぎ、今も続いていますね――その献身ぶりが伝わってきます。';

  @override
  String get aaudio => 'AAudio';

  @override
  String get aaudioAndroid81 => 'AAudio（Android 8.1以降）';

  @override
  String get aaudioWithOpenslEsFallbackDefault =>
      'OpenSL ES フォールバック付き AAudio（デフォルト）';

  @override
  String get about => '概要';

  @override
  String get aboutFlickPlayer => 'Flick Playerについて';

  @override
  String get aboutThisAlbum => 'このアルバムについて';

  @override
  String get aboutThem => '彼らについて';

  @override
  String get absoluteVolumeSync => '絶対音量同期';

  @override
  String get accentColor => 'アクセントカラー';

  @override
  String get accuraterip => 'AccurateRip';

  @override
  String achieved(Object arg1) {
    return '達成 $arg1';
  }

  @override
  String get achievementUnlocked => '実績が解除されました';

  @override
  String get activateFallback => 'フォールバックを有効にする';

  @override
  String get active => 'アクティブ';

  @override
  String activeBands(Object activeCount) {
    return '$activeCount アクティブなバンド';
  }

  @override
  String get activeDays => '活動日数';

  @override
  String get activeQueue => 'アクティブキュー';

  @override
  String get adaptive => '適応型';

  @override
  String get add => '追加';

  @override
  String get addANextTrackButton => '「次の曲」ボタンを追加する';

  @override
  String get addAPreviousTrackButton => '前の曲に戻るボタンを追加する';

  @override
  String get addAtLeastOneLyricLine => 'まず、歌詞を少なくとも1行追加してください。';

  @override
  String get addDescription => '説明を追加';

  @override
  String get addDescription2 => '説明を追加する';

  @override
  String get addMusicFolder => '音楽フォルダを追加';

  @override
  String get addMusicFoldersInSettings => '「設定」で音楽フォルダを追加する';

  @override
  String get addMusicWithAlbumTagsTo => 'アルバムタグ付きの音楽を追加すると、ここで表示されます';

  @override
  String get addMusicWithArtistTagsTo => 'アーティストタグ付きの音楽を追加すると、ここで表示されます';

  @override
  String get addServer => 'サーバーを追加';

  @override
  String get addSongsFromThePlayerMenu => 'プレーヤーのメニューから曲を追加する';

  @override
  String get addSongsFromThePlayerOr => 'プレーヤーまたは曲のアクションメニューから曲を追加します。';

  @override
  String addSongsToPlaylist(Object arg1) {
    return '$arg1 曲をプレイリストに追加する';
  }

  @override
  String addSongsToPlaylist2(Object arg1) {
    return '$arg1 曲をプレイリストに追加';
  }

  @override
  String get addTheSearchTabVia => 'ナビゲーションバーを長押しして「検索」タブを追加 → 「ボトムバーの設定」。';

  @override
  String get addToFavorites => 'お気に入りに追加';

  @override
  String get addToFavorites2 => 'お気に入りに追加';

  @override
  String get addToPlaylist => 'プレイリストに追加';

  @override
  String get addToPlaylist2 => 'プレイリストに追加';

  @override
  String get addToQueue => 'キューに追加';

  @override
  String get addToQueue2 => 'キューに追加';

  @override
  String addedSongsTo(Object arg1, Object arg2) {
    return '$arg1 曲を「$arg2」に追加しました';
  }

  @override
  String addedSongsTo2(Object arg1, Object playlistName) {
    return '$arg1 曲を$playlistNameに追加しました';
  }

  @override
  String addedSongsToFavorites(Object arg1) {
    return '$arg1 曲を「お気に入り」に追加しました';
  }

  @override
  String addedSongsToFavorites3(Object arg1) {
    return '$arg1 曲を「お気に入り」に追加しました';
  }

  @override
  String addedTo(Object arg1) {
    return '$arg1 に追加されました';
  }

  @override
  String addedTo2(Object arg1) {
    return '「$arg1」に追加されました';
  }

  @override
  String get addedToFavorites => 'お気に入りに追加しました';

  @override
  String addedToFavorites2(Object arg1) {
    return '「$arg1」をお気に入りに追加しました';
  }

  @override
  String get addingFavorites => 'お気に入りに追加する';

  @override
  String get addingTheWidget => 'ウィジェットの追加';

  @override
  String get addsPreDriveAndCatchesPeaks =>
      'ドライブ前の信号を加算し、最終出力の上限値に対してピークを抑制します。';

  @override
  String get adjustAudioFrequencies => '音声の周波数を調整する';

  @override
  String get adjustPlaybackSpeed05x =>
      '再生速度コントロールから再生速度を調整できます（0.5倍～2倍）。音程は維持されます。';

  @override
  String get adjustSpacingBetweenButtons => 'ボタン間の間隔を調整する';

  @override
  String get adjustTheMiniPlayerSurface => 'ミニプレーヤーの表示領域を調整する';

  @override
  String get adjustTheSizeOfTheBottom => '下部バーのサイズを調整する';

  @override
  String get adjustTheSizeOfTheIcons => 'アイコンのサイズを調整する';

  @override
  String get adjustTheWidthOfTheBottom => 'バーを、通常の左右の余白から内側に向かって拡大する';

  @override
  String get advanceToARandomCategory => 'ランダムなカテゴリに進む';

  @override
  String get advanceToTheNextCategoryAlphabetically => 'アルファベット順に次のカテゴリへ進む';

  @override
  String get advanceToTheNextMostRecently => '次に新しく追加されたカテゴリに進む';

  @override
  String get advanced => '上級';

  @override
  String get advancedMode => '詳細モード';

  @override
  String get afterHours => '営業時間外';

  @override
  String get afterScanningMatchFilesWithMissing =>
      'スキャンが完了したら、タグが欠落しているファイルをApple Musicと照合します。確実に一致すると判断されたもののみが自動的に適用されます。';

  @override
  String get air => '空気';

  @override
  String get alacAudio => 'ALACオーディオ';

  @override
  String alacBit(Object arg1) {
    return 'ALAC $arg1ビット';
  }

  @override
  String get album => 'アルバム';

  @override
  String get albumArt => 'ジャケット';

  @override
  String get albumArt2 => 'ジャケット';

  @override
  String get albumArtImport => 'ジャケットのインポート';

  @override
  String get albumArtist => 'アルバムアーティスト';

  @override
  String get albumArtists => 'アルバムアーティスト';

  @override
  String get albumArtwork => 'ジャケット';

  @override
  String get albumColors => 'アルバム『Colors』';

  @override
  String get albumComplete => 'アルバム全体（タグに基づく）';

  @override
  String get albumCompleteExplanation =>
      '埋め込まれたタグによると、予想されるすべてのトラックとディスクがライブラリに含まれています。';

  @override
  String get albumCompleteShort => '完了';

  @override
  String get albumCompleteTitle => 'アルバムが完成しました';

  @override
  String get albumCompleteVerificationNote =>
      'オンラインのトラックリストではなく、ファイルのタグと照合しました。';

  @override
  String get albumCompletenessUnknown => 'トラックのタグからは、アルバムの完全性を確認することはできません。';

  @override
  String get albumCount => 'アルバム数';

  @override
  String get albumDetail => 'アルバムの詳細';

  @override
  String get albumIncompleteShort => '未完了';

  @override
  String get albumLimit => 'アルバムの制限';

  @override
  String albumMissingDiscNumbers(String numbers) {
    return '欠落しているディスク番号：$numbers';
  }

  @override
  String albumMissingDiscs(int count) {
    return '$count枚のディスクが不足しています';
  }

  @override
  String albumMissingPositions(String positions) {
    return '欠落している位置（ディスク：トラック）：$positions';
  }

  @override
  String albumMissingTrackNumbers(String numbers) {
    return 'トラック番号が欠落しています：$numbers';
  }

  @override
  String albumMissingTracks(int count) {
    return '$countトラックが不足しています';
  }

  @override
  String get albumName => 'アルバム名';

  @override
  String get albumOptions => 'アルバムのオプション';

  @override
  String get albums => 'アルバム';

  @override
  String albums2(Object arg1) {
    return '$arg1 アルバム';
  }

  @override
  String albums3(Object _totalAlbums) {
    return '$_totalAlbums アルバム';
  }

  @override
  String get albumsAppearAsAGrid =>
      'アルバムは、ジャケット画像がグリッド状に表示されます。任意のアルバムをタップすると、詳細画面が開き、全曲のトラックリストが表示されます。';

  @override
  String get albumsShownPerPage => '1ページあたりのアルバム表示数';

  @override
  String albumsSongs(Object arg1, Object arg2) {
    return '$arg1 アルバム • $arg2 曲';
  }

  @override
  String get alignLyricTextToTheCenter => '歌詞のテキストを中央揃えにする';

  @override
  String get alignLyricTextToTheLeft => '歌詞のテキストを左揃えにする';

  @override
  String get alignLyricTextToTheRight => '歌詞のテキストを右揃えにする';

  @override
  String get all => 'すべて';

  @override
  String get allArtists => 'すべてのアーティスト';

  @override
  String get allClearNoDuplicates => '問題なし — 重複はありません';

  @override
  String get allDataIsStoredLocallyOn =>
      'ライブラリのメタデータ、再生履歴、プレイリスト、イコライザーのプリセット、およびアプリの設定は、お使いのデバイスにローカルで保存されます。Last.fm、ListenBrainz、Tidal、およびネットワーク音楽ソースとの連携に必要な認証情報は、Android Keystore によって保護されたセキュアストレージに保管されます。Last.fm のパスワードは一切保存されません。データがお使いのデバイスから送信されるのは、連携を有効にした場合のみです。';

  @override
  String get allFavoritedTracksInOne =>
      'お気に入りに登録したすべての楽曲が一か所にまとめられています。ここから再生、シャッフル、または管理ができます。';

  @override
  String get allFolders => 'すべてのフォルダ';

  @override
  String get allFormats => 'すべてのフォーマット';

  @override
  String get allFrequenciesEqually => 'すべての周波数を均等に';

  @override
  String get allPass => 'オールパス';

  @override
  String get allResultsAreHiddenByActive =>
      'すべての結果は、現在適用されているフィルターによって非表示になっています。';

  @override
  String get allSongs => 'すべての曲';

  @override
  String get allWordsStamped => 'すべての単語にスタンプが押されている';

  @override
  String get allowFlickToRunWithoutAggressive =>
      'Flickが、バックグラウンドでの動作制限が厳しくなりすぎないよう実行できるようにし、再スキャンやバックグラウンド機能が正常に動作し続けるようにする';

  @override
  String get allowed => '許可済み';

  @override
  String get alphabetical => 'アルファベット順';

  @override
  String get alphabeticalIndexRailOnTheSongs => '「曲」画面のアルファベット順インデックスバー';

  @override
  String get alsoRespectsYourSystemTextSize => 'お使いのシステムの文字サイズにも適応します';

  @override
  String alt(Object arg1) {
    return '代替テキスト $arg1';
  }

  @override
  String get amber => 'アンバー';

  @override
  String get analyzeLoudnessAndWriteReplaygainTags =>
      'すべての楽曲の音量を分析し、ReplayGainタグを書き込む';

  @override
  String get analyzingAudio => '音声の分析';

  @override
  String get analyzingLoudness => '音量の分析';

  @override
  String get andArtwork => ' およびイラスト';

  @override
  String andMoreInRotation(Object arg1) {
    return '$arg1 ほか、ローテーションで表示';
  }

  @override
  String get android => 'Android';

  @override
  String get androidAudioApi => 'Android オーディオ API';

  @override
  String get androidBlockedWritingToThisFile =>
      'Android によってこのファイルへの書き込みがブロックされました。設定でフォルダを一度削除してから再度追加し、編集権限を付与してから、もう一度お試しください。';

  @override
  String get androidDeveloperOptionsTheReliableWay =>
      'Androidの「開発者向けオプション」 — コーデックを切り替える確実な方法（アプリ内での強制切り替えは、純正Androidではブロックされている非公開のシステムAPIを使用します）';

  @override
  String get androidDidNotReturnGalleryPath =>
      'Androidは、保存された画像のギャラリーパスを返さなかった。';

  @override
  String get androidDockRoute => 'Androidドックの経路';

  @override
  String get androidManagedRustPlaybackPathUsing =>
      'ネイティブのOboeバックエンドを使用した、Androidで管理されるRustの再生パス。';

  @override
  String get androidUsbRoute => 'AndroidのUSB接続方法';

  @override
  String get animatedAlbumArt => 'アニメーション付きジャケット';

  @override
  String get animationStyle => 'アニメーションのスタイル';

  @override
  String get animationStyleAndFrequencyFocus => 'アニメーションのスタイルと頻度に関する重点';

  @override
  String get animations => 'アニメーション';

  @override
  String get animationsAndHapticFeedback => 'アニメーションと触覚フィードバック';

  @override
  String get animationsAndHapticFeedbackToggles =>
      'アニメーションとハプティックフィードバックのオン／オフ切り替え。';

  @override
  String get apiKey => 'APIキー';

  @override
  String get appInfo => 'アプリ情報';

  @override
  String get appTitle => 'Flick Player';

  @override
  String get appearance => '外観';

  @override
  String get appearsInTheOverflowMenu => 'オーバーフローメニューに表示される';

  @override
  String get appleMusicDataUnavailable => 'Apple Musicのデータが利用できません';

  @override
  String get appleMusicDataUpdated => 'Apple Musicのデータが更新されました';

  @override
  String get appleMusicLookupFailedCheckYour =>
      'Apple Music の検索に失敗しました。接続状態を確認してください。';

  @override
  String get appleMusicMotionArtOnAlbums =>
      'アニメーション付きカバーを再生し、静止画のアートワークに控えめなズームとグローを適用します';

  @override
  String appliedAutoeqFor(Object arg1) {
    return '$arg1 に AutoEQ を適用しました';
  }

  @override
  String get apply => '応募する';

  @override
  String apply2(Object arg1) {
    return '$arg1 を適用する';
  }

  @override
  String get applySelected => '選択した項目を適用';

  @override
  String applyTo(int count) {
    return '$count曲に適用';
  }

  @override
  String get applyingNewAudioEngine => '新しいオーディオエンジンを適用中…';

  @override
  String get apr => '4月';

  @override
  String get aptxAdaptive => 'aptX Adaptive';

  @override
  String get aptxHd => 'aptX HD';

  @override
  String get areYouSureYouWantTo => 'このプレイリストを削除してもよろしいですか？';

  @override
  String get areYouSureYouWantTo2 => 'リスニング履歴をすべて削除してもよろしいですか？この操作は元に戻せません。';

  @override
  String get areYouSureYouWantTo3 => 'UAC2の設定をすべてリセットしてもよろしいですか？この操作は元に戻せません。';

  @override
  String get artResolution => 'アート・レゾリューション';

  @override
  String get artist => 'アーティスト';

  @override
  String get artistDetail => 'アーティストの詳細';

  @override
  String get artistIsNotAvailableForThis => 'この曲のアーティスト情報は現在利用できません';

  @override
  String get artistList => 'アーティスト一覧';

  @override
  String get artistName => 'アーティスト名';

  @override
  String artistUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'アーティスト',
    );
    return '$_temp0';
  }

  @override
  String get artists => 'アーティスト';

  @override
  String artists2(Object arg1) {
    return '$arg1 アーティスト';
  }

  @override
  String get artistsInRotation => '注目のアーティスト';

  @override
  String get artwork => 'アートワーク';

  @override
  String get artworkCacheLimit => 'アートワークキャッシュの上限';

  @override
  String artworkCacheLimit2(Object size) {
    return 'アートワークキャッシュの上限: $size';
  }

  @override
  String get artworkCacheLimitUnlimited => 'アートワークキャッシュ無制限';

  @override
  String artworkCachePartialClear(int count) {
    return '$count 件のアートワークファイルを削除できませんでした';
  }

  @override
  String get artworkCacheSizeUnavailable => 'サイズを取得できません';

  @override
  String get artworkLoading => 'アートワークの読み込み';

  @override
  String get artworkLoadingFullLibrary => 'ライブラリ全体';

  @override
  String get artworkLoadingFullLibrarySubtitle =>
      'キャッシュ上限内でバックグラウンドで全カバーを先読みする';

  @override
  String get artworkLoadingSmart => 'スマート';

  @override
  String get artworkLoadingSmartSubtitle => '表示中および再生中の音楽のカバーのみ読み込む';

  @override
  String get clearCachedAlbumArtGeneric =>
      'キャッシュされたアルバムアートを削除します。曲と元のアートワークファイルは保持されます。';

  @override
  String get artworkCacheCleared => 'アートワークのキャッシュがクリアされました';

  @override
  String get artworkCard => 'アートワークカード';

  @override
  String get fluidBackground => '流体の背景';

  @override
  String get fluidBackgroundSubtitle =>
      'Diffuseの流体レンダラーを使用します。有効にするには、Diffuseをインストールしてください。';

  @override
  String get getDiffuseForFluidBackgrounds => '流れるような背景には「Diffuse」を活用しよう';

  @override
  String get diffuseInstallBody =>
      '「Fluid」の背景は「Diffuse」によってレンダリングされます。「Diffuse」をインストールしてから、再度「Fluid」の背景を選択してください。';

  @override
  String get getDiffuse => '「Diffuse」を入手する';

  @override
  String get notNow => '今はいい';

  @override
  String get installDiffuse => 'Diffuse をインストールする';

  @override
  String get installDiffuseSubtitle =>
      '両方のプレーヤーレイアウトで、Diffuseの流体レンダラーが利用可能になります';

  @override
  String artworkLookupFailed(int status) {
    return '画像の取得に失敗しました（HTTP $status）。';
  }

  @override
  String get artworkLookupInvalidData => 'アートワークの検索で無効なデータが返されました。';

  @override
  String get artworkLookupTemporarilyUnavailable => '作品の検索機能は現在一時的にご利用いただけません。';

  @override
  String get artworkPlacement => 'アートワークの配置';

  @override
  String get artworkPlacement2 => 'アートワークの配置';

  @override
  String get artworkSize => '作品のサイズ';

  @override
  String get artworkSize2 => '作品のサイズ';

  @override
  String get asmrDreams => 'ASMRドリームズ';

  @override
  String atKhzBit(Object arg1, Object arg2) {
    return ' ${arg1}kHz/$arg2ビット';
  }

  @override
  String get atLeastOneVersionMustStay => '少なくとも1つのバージョンは残しておく必要があります。';

  @override
  String get attack => '攻撃';

  @override
  String get audio => '音声';

  @override
  String get audioFocus => 'オーディオ特集';

  @override
  String get audioFormat => 'オーディオ形式';

  @override
  String get audioFormatIsDisabled => 'オーディオ形式が無効になっています';

  @override
  String get audioPathSummaryTitle => 'オーディオ経路';

  @override
  String get audioPathProcessing => '処理';

  @override
  String get audioProcessingBypassed => '対応する処理をバイパス済み';

  @override
  String get audioProcessingResampling => 'リサンプリング中';

  @override
  String get audioProcessingDsdToPcm => 'DSD を PCM に変換済み';

  @override
  String get audioProcessingVolumeOnly => '音量のみ';

  @override
  String get audioProcessingDspActive => 'DSP 有効';

  @override
  String get audioProcessingFallback => 'フォールバック経路が有効';

  @override
  String get audioPathChecksBitPerfectOff => 'Bit Perfect オフ';

  @override
  String get passthroughDisabledBySelectedMode => '選択したモードでは無効';

  @override
  String get audioPathExplanationVolumeOnly =>
      'ダイレクト USB で音量のみモードが選択されています。DSP はバイパスされますが、Bit Perfect は意図的に無効です。';

  @override
  String get audioPathExplanationDspActive =>
      'ダイレクト USB で DSP 処理が有効なため、Bit Perfect は利用できません。';

  @override
  String get audioProcessingNotReported => 'この経路では未報告';

  @override
  String get pcmConversion => 'PCM 変換';

  @override
  String get audioPathChecksIncomplete => '再生チェックは未完了です';

  @override
  String get dsdFallbackDopVerificationFailed =>
      'このルートでは DoP を検証できなかったため、DSD は PCM 変換で継続します';

  @override
  String get dsdFallbackDopUnavailable =>
      'このルートでは DoP を利用できないため、DSD は PCM に変換されます';

  @override
  String get dsdFallbackNativeUnavailable =>
      'このルートではネイティブ DSD を利用できないため、次に利用可能なモードを使用します';

  @override
  String get dsdFallbackMultichannelFolddown =>
      'マルチチャンネル DSD はステレオ PCM に折りたたまれます';

  @override
  String get audioPathExplanationDirectUsbPassed =>
      'ダイレクト USB 再生がアクティブです。合格したチェックは設定、フォーマット / クロックロック、ペイロードの健全性、伝送の連続性を対象としており、ソースから有線出力までのバイト一致を証明するものではありません。';

  @override
  String get audioPathExplanationDirectUsbIncomplete =>
      'ダイレクト USB が選択されていますが、すべての再生チェックには合格していません。以下に観測された内容を示します。';

  @override
  String get audioPathExplanationResampling =>
      'このルートではトラックがリサンプリングされています。リサンプリングは意図的な場合がありますが、このストリームはビットパーフェクトではありません。';

  @override
  String get audioPathExplanationDsdNative =>
      'ネイティブ DSD が現在の経路で送信されています。合格したチェックはソースから有線出力までのバイト一致を測定するものではありません。';

  @override
  String get audioPathExplanationDsdDop =>
      'DSD は DSD over PCM（DoP）として送信されています。合格したチェックはソースから有線出力までのバイト一致を測定するものではありません。';

  @override
  String get audioPathExplanationDsdToPcm =>
      'このルートでは DSD が PCM に変換されます。マルチチャンネルやデバイスの互換性のために必要になる場合があります。';

  @override
  String get audioPathExplanationFallback =>
      'Flick はフォールバック出力経路を使用しています。理由は以下に示します。';

  @override
  String get audioPathExplanationManaged =>
      'このルートは Android またはデバイスが管理しています。Flick は選択された設定を報告できますが、これらのチェックは USB ペイロードの健全性やソースから有線出力までのバイト一致を対象としていません。';

  @override
  String get audioPathExplanationAndroidShared =>
      'このルートは Android が管理しています。Flick は選択された設定を説明できますが、USB ペイロードを観測したり、ソースから有線出力までのバイト一致を検証したりすることはできません。';

  @override
  String get audioPathExplanationNoDiagnostics =>
      '利用可能な再生診断はまだありません。再生を開始するとこの概要が更新されます。';

  @override
  String get audioPathChecksPassed => 'チェックに合格';

  @override
  String get audioSignalPath => 'オーディオ信号経路';

  @override
  String get audioTestingEquipment => 'オーディオ試験装置';

  @override
  String get aug => '8月';

  @override
  String get auroraSounds => 'オーロラ・サウンズ';

  @override
  String get authenticationResponseMissingToken => '認証応答にトークンが含まれていない';

  @override
  String get auto => '自動';

  @override
  String get autoAdvance => '自動送り';

  @override
  String get autoBeMsbDefaultOnlyChange =>
      '自動 — BE-MSBがデフォルト設定です。ネイティブDSDでヒスノイズが発生する場合にのみ変更してください。';

  @override
  String get autoBitPerfectForUsbDacs => 'USB DAC向けオート・ビットパーフェクト機能';

  @override
  String get autoCollapse => '自動折りたたみ';

  @override
  String get autoFill => '自動入力';

  @override
  String get autoFocusSearch => '検索時に自動フォーカス';

  @override
  String get autoFullView => '自動フルビュー';

  @override
  String get autoHideTimeout => '自動非表示のタイムアウト';

  @override
  String get autoIdentifyUntaggedAlbums => 'タグが付けられていないアルバムを自動識別する';

  @override
  String get autoNativeDsdOnDapsDop =>
      '自動（推奨）— デバイスの対応状況に応じてネイティブDSD、DoP、PCM変換を使用';

  @override
  String get autoReconnect => '自動再接続';

  @override
  String get autoShowFullViewAfterInactivity => '一定時間操作がない場合に、自動的に全画面表示にする';

  @override
  String get autoShowTheSpotifyStyleImmersive =>
      '一定時間操作がない場合、Spotify風の没入感のある全画面表示を自動的に表示する';

  @override
  String get autoU8ByteInterleavedRecommended => '自動 — U8 バイトインターリーブ（推奨）';

  @override
  String get autoeqHeadphones => 'AutoEQヘッドホン';

  @override
  String get autoeqHeadphones2 => 'AutoEQ ヘッドホン';

  @override
  String get autoeqOnlineSearchFailed =>
      'オンラインプリセットを読み込めませんでした。同梱のプリセットはオフラインでも使用可能です。モデル名または接続状態を確認してください。';

  @override
  String get automatic => '自動';

  @override
  String get albumCompletenessBadge => 'アルバムの完全性バッジ';

  @override
  String get albumCompletenessBadgeDescription => 'ジャケットの右下に状態アイコンを表示する';

  @override
  String get automaticUpdateChecks => '自動更新チェック';

  @override
  String get automaticallyOpenKeyboardWhenSwitchingTo =>
      '検索画面に切り替えたときに、キーボードを自動的に開く';

  @override
  String get autoplayOnQueueEnd => 'キューの終了時の自動再生';

  @override
  String get availableDevices => '利用可能なデバイス';

  @override
  String b(Object arg1) {
    return 'B$arg1';
  }

  @override
  String get back => '戻る';

  @override
  String get backOnline => 'オンラインに戻りました';

  @override
  String get backToLocker => '「ラッチ」に戻る';

  @override
  String get backToReplay => 'リプレイに戻る';

  @override
  String get backend => 'バックエンド';

  @override
  String get background => '背景';

  @override
  String get blurGradient => 'ぼかしグラデーション';

  @override
  String get blurGradientHint => 'ぼやけたアートワークが、曲の詳細に向かって徐々に薄れていく。';

  @override
  String get blackGradient => '黒のグラデーション';

  @override
  String get blackGradientHint => '漆黒のスクリームが、クラシックな雰囲気を保っています。';

  @override
  String get albumArtColorGradient => 'ジャケットの色';

  @override
  String get albumArtColorGradientHint => '表紙から抽出した色を使って、カードに色を塗ってください。';

  @override
  String get cardBackground => 'カードの背景';

  @override
  String get colorGradient => '色のグラデーション';

  @override
  String get backgroundOpacity => '背景の不透明度';

  @override
  String get backgroundPlaybackAnchor => 'バックグラウンド再生アンカー';

  @override
  String get balance => 'バランス';

  @override
  String balance2(Object arg1) {
    return '残高 $arg1';
  }

  @override
  String get balanceTempoDampFilterDelaysSize =>
      'バランス、テンポ、ダンピング、フィルター、ディレイ、サイズ、ミックス、および追加の広がり調整機能。';

  @override
  String get balancedQualityAndStability => '品質と安定性のバランス';

  @override
  String get band => 'バンド';

  @override
  String get bandControls => 'バンドコントロール';

  @override
  String get bandEditors => 'バンド編集者';

  @override
  String get bandPass => 'バンドパス';

  @override
  String bandU2022(Object arg1, Object arg2) {
    return 'バンド $arg1  •  $arg2';
  }

  @override
  String bands(Object arg1) {
    return '$arg1 31組のバンド';
  }

  @override
  String bandsActive(Object activeCount, Object arg1) {
    return '$activeCount$arg1のバンドが活動中';
  }

  @override
  String bandsAdjusted(Object adjustedBands) {
    return '$adjustedBands バンドを調整しました';
  }

  @override
  String bandsAdjusted2(Object adjustedCount, Object arg1) {
    return '$adjustedCount$arg1の帯域を調整しました';
  }

  @override
  String bandsPreampDb(Object arg1, Object arg2, Object arg3) {
    return '$arg1 バンド · プリアンプ $arg2 dB · $arg3';
  }

  @override
  String get barHeight => 'バーの高さ';

  @override
  String get bars => 'バー';

  @override
  String get baseAlbumArtSizeForEach => '各楽曲カードの基本ジャケットサイズ';

  @override
  String get bass => 'ベース';

  @override
  String get bassMidTreble => '低音、中音、高音';

  @override
  String get bassTreble => '低音 + 高音';

  @override
  String battery(Object battery) {
    return '$battery バッテリー残量 %';
  }

  @override
  String get baybayinHeadings => 'バイバイインのラベル';

  @override
  String get baybayinHeadingsDescription =>
      '実験的機能：厳選された見出し、閲覧用ショートカット、ナビゲーションラベル。アクセシビリティラベルはラテン文字のまま表示されます。';

  @override
  String get baybayinPilotDescription => 'タガログ語と英語の混合。校正用の草案。';

  @override
  String get beLsbBigEndianSubslotLsb => 'BE-LSB — ビッグエンディアン・サブスロット、LSB 先頭';

  @override
  String get beMsbBigEndianSubslotMsb =>
      'BE-MSB — ビッグエンディアン・サブスロット、MSB 先頭（デフォルト）';

  @override
  String get beMsbPackingTheDefaultWire => 'BE-MSB パッキング — デフォルトの配線規則';

  @override
  String get besideTheSong => 'その曲のほかに';

  @override
  String get bigEndian32BitSubslotMsb => 'ビッグエンディアン形式の32ビットサブスロット、MSBファーストのビット';

  @override
  String get bigEndianSubslotLsbFirstBit =>
      'ビッグエンディアン・サブスロット、LSBファースト（ビット順が逆）のビット';

  @override
  String bit(Object depth) {
    return '$depthビット';
  }

  @override
  String get bitDepth => 'ビット深度';

  @override
  String get bitDepth2 => 'ビット深度';

  @override
  String get bitDepths => 'ビット深度';

  @override
  String get bitPerfect => 'ビットパーフェクト';

  @override
  String get bitPerfectBadge => 'ビットパーフェクト';

  @override
  String get processedBadge => '処理済み';

  @override
  String get fileInfoLayout => 'ファイル情報のレイアウト';

  @override
  String get fileInfoStacked => '積み重ね';

  @override
  String get fileInfoStackedFlipped => '積み重ね（反転）';

  @override
  String get fileInfoInline => 'インライン';

  @override
  String get fileBadgeSize => 'バッジサイズ';

  @override
  String get formatBadge => 'フォーマットバッジ';

  @override
  String get rateBadge => 'レートバッジ';

  @override
  String get playbackStatusBadge => '再生ステータス';

  @override
  String get bitPerfect2 => 'ビットパーフェクト';

  @override
  String get bitPerfectCapsule => 'ビットパーフェクト・カプセル';

  @override
  String get bitPerfectDapInternal => 'ビットパーフェクト（DAP内蔵）';

  @override
  String get bitPerfectDapInternalDisabledSoftware =>
      'ビットパーフェクト（DAP内部）が無効 — ソフトウェアエフェクトが有効。';

  @override
  String get bitPerfectDapInternalEnabledAll =>
      'ビットパーフェクト（DAP内部）が有効 — すべてのDSPをバイパス。';

  @override
  String get bitPerfectEnabledParametricEqIs =>
      'ビットパーフェクトが有効 — USBダイレクトパス上のパラメトリックEQがバイパスされます。再生設定の変更を反映するには、アプリを再起動してください。';

  @override
  String get bitPerfectUsbDac => 'ビットパーフェクト（USB DAC）';

  @override
  String get bitPerfectUsbDacCouldNot =>
      'ビットパーフェクト（USB DAC）を有効にできませんでした。エラーの原因については、USB 診断を確認してください。';

  @override
  String bitPerfectUsbDacCouldNot2(Object arg1) {
    return '$arg1 では、ビットパーフェクト（USB DAC）を有効にできませんでした。USB 診断を確認してください。';
  }

  @override
  String bitPerfectUsbDacEnabledFor(Object arg1) {
    return '$arg1でビットパーフェクト（USB DAC）機能が有効になっています。';
  }

  @override
  String get bitPerfectVerified => 'ビットパーフェクトであることが検証済み';

  @override
  String get verificationStage => '検証ステージ';

  @override
  String get evidenceScope => '根拠の範囲';

  @override
  String get configurationPlusHealth => '設定 + 信号の健全性';

  @override
  String get configurationOnly => '設定のみ';

  @override
  String get sourceToWireIdentity => 'ソースから有線出力までの同一性';

  @override
  String get notMeasured => '未測定';

  @override
  String get verificationStageIdle => 'アイドル';

  @override
  String get verificationStageNotEligible => '対象外';

  @override
  String get verificationStageConfigured => '設定済み';

  @override
  String get verificationStageFormatClockLocked => 'フォーマットとクロックがロック済み';

  @override
  String get verificationStagePayloadHealthy => 'ペイロード正常';

  @override
  String get verificationStageTransportContinuous => '伝送継続中';

  @override
  String get bitSubslotsLlRrPer => '16ビットサブスロット：1フレームあたりLL|RR';

  @override
  String get bitSubslotsLlllRrrrPer => '32ビットサブスロット：1フレームあたり LLLL|RRRR（レガシー）';

  @override
  String get bitrateAdjustsToSignalQuality => 'ビットレートは信号品質に応じて調整されます';

  @override
  String get blocked => 'ブロック済み';

  @override
  String get blue => '青';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get bluetoothCodecInfo => 'Bluetoothコーデック情報';

  @override
  String get bluetoothOutput => 'Bluetooth出力';

  @override
  String get boldSaturatedColorsFromAlbumArt => 'アルバムジャケットから飛び出す、大胆で鮮やかな色彩。';

  @override
  String get boostBeyond100UpTo200 => '100%を超えるブースト（最大200%）';

  @override
  String get border => '国境';

  @override
  String get bothBitPerfectOptionsAreOff =>
      'このDAPでは、2つのビットパーフェクトオプションがどちらもオフになっているため、標準（just_audio）は利用できません。FlickのハイクオリティエンジンまたはFlickのビットパーフェクトエンジンは引き続き使用できます。';

  @override
  String get bottom => '下部';

  @override
  String get bottomBar => '下部バー';

  @override
  String get bottomBarAlwaysVisible => '下部バーを常に表示する';

  @override
  String get bottomBarWidth => '下部バーの幅';

  @override
  String get bouncy => '弾む';

  @override
  String get browseAllArtistsInYour =>
      'ライブラリ内のすべてのアーティストを閲覧できます。アーティストをタップすると、そのアーティストのアルバムや楽曲が表示されます。';

  @override
  String get browseByArtworkOpenAnyAlbum =>
      '作品ごとに閲覧したり、アルバムを開いたりして、すぐにトラックリストにアクセスできます。';

  @override
  String get browseByFolder => 'フォルダ別に閲覧する';

  @override
  String get browseMore => 'もっと見る';

  @override
  String get browseTheFullControlsGuide => 'コントロールガイドの全文を閲覧する';

  @override
  String get browseYourArtistLibrary => 'アーティストライブラリを閲覧する';

  @override
  String get browseYourArtistsExploreTheirDiscographies =>
      'お気に入りのアーティストを閲覧し、ディスコグラフィーをチェックして、楽曲を再生しましょう。';

  @override
  String get browsingYourLibrary => 'ライブラリを閲覧する';

  @override
  String get buffer => 'バッファ';

  @override
  String build(Object kAppVersion, Object kAppBuild) {
    return '$kAppVersion（ビルド $kAppBuild）';
  }

  @override
  String get buildFlavor => 'ビルド種別';

  @override
  String get buildFlavorFull => 'フル — 直接ダウンロード版';

  @override
  String get buildFlavorPlay => 'play — Google Play ビルド';

  @override
  String get buildingYourMusicHome => '自分だけの音楽空間づくり';

  @override
  String get builtIn => '内蔵';

  @override
  String get buttonSpacing => 'ボタンの間隔';

  @override
  String get buttons => 'ボタン';

  @override
  String get buyMeACoffee => 'コーヒーをご馳走してください';

  @override
  String by(Object arg1, Object arg2) {
    return '「$arg1」 by $arg2';
  }

  @override
  String get bypassAllDspEqDynamicsCrossfade =>
      'ネイティブDAPの内部ハイレゾパスにおけるすべてのDSP（EQ、ダイナミクス、クロスフェード、スピード）をバイパスします。ソフトウェアエフェクトを使用する場合は、この機能を無効にしてください。「ビットパーフェクト（USB DAC）」をオフにすると、この機能も無効になります。';

  @override
  String get byteInterleavedLrlrStream => 'バイトインターリーブ：LRLRストリーム';

  @override
  String get cacheWaveformsAndLoudnessForAll => 'すべての楽曲の波形と音量をキャッシュする';

  @override
  String cachedAlbumArtWillBeRemoved(Object arg1) {
    return 'キャッシュされたジャケット（$arg1）は削除されます。閲覧中にアートワークは自動的に再読み込みされます。';
  }

  @override
  String cachedWavConversionsWillBeRemoved(Object size) {
    return 'キャッシュされたWAV変換ファイル（$size）は削除されます。次回再生時に、ファイルは再度変換されます。';
  }

  @override
  String get calculatingSize => 'サイズを計算中...';

  @override
  String get calmFrequencies => '穏やかな周波数';

  @override
  String get camera => 'カメラ';

  @override
  String get cameraAccessIsNeededYouCan =>
      'カメラへのアクセス権が必要です。Androidの設定で有効にすることができます。';

  @override
  String get cameraAndPhotoLibraryAccessIs =>
      'カメラおよび写真ライブラリへのアクセスは、リスニングのまとめポスター用のカスタム背景を作成する「Flick Replay」機能にのみ使用されます。写真は、ユーザーからの明示的なリクエストがあった場合にのみ使用され、すべてユーザーの端末内に保存されます。画像がアップロードされたり送信されたりすることは一切ありません。';

  @override
  String get cameraAndPhotos => 'カメラと写真';

  @override
  String get cancel => 'キャンセル';

  @override
  String get capAt60hzBalancedSmoothnessAnd => '60Hzに制限 — 滑らかさと消費電力のバランス';

  @override
  String capMs(Object arg1) {
    return 'cap${arg1}ms';
  }

  @override
  String get capabilities => '機能';

  @override
  String get capabilitiesNotAvailable => '利用できない機能';

  @override
  String get capabilityState => '機能状態';

  @override
  String get cardSize => 'カードのサイズ';

  @override
  String get cardWidth => 'カードの幅';

  @override
  String get cast => 'キャスト';

  @override
  String get casting => 'キャスト';

  @override
  String get castingTapToManage => 'キャスティング — タップして管理';

  @override
  String castingTo(Object deviceName) {
    return '$deviceName へのキャスト';
  }

  @override
  String castingTo2(Object arg1) {
    return '$arg1 へのキャスト';
  }

  @override
  String get categories => 'カテゴリー';

  @override
  String get ceiling => '天井';

  @override
  String get center => '中央';

  @override
  String get centerTheTitleAndInfoIn => '詳細ヘッダー内のタイトルと情報を中央揃えにする';

  @override
  String get centeredHeaderTitle => '中央揃えのヘッダー見出し';

  @override
  String get centeredWidensToFitYourControls => '中央揃え；コントロールに合わせて幅が広がる';

  @override
  String get centralTransportControlsPreviousRestarts =>
      '中央の移動操作。3秒以上経過している場合、前の状態からトラックを再開します。';

  @override
  String ch(Object channels) {
    return '$channels ch';
  }

  @override
  String ch2(Object ch) {
    return '$ch ch';
  }

  @override
  String ch3(Object arg1, Object arg2) {
    return '$arg1 / ${arg2}ch';
  }

  @override
  String get changeCover => '表紙を変更する';

  @override
  String get changingSampleRateBitDepthOr =>
      'サンプリングレート、ビット深度、またはチャンネルの処理方法を変更すると、楽曲が再サンプリングされる場合があり、一部のデバイスでは再生品質、ピッチ、再生速度、または安定性に影響が出る可能性があります。';

  @override
  String get channels => 'チャンネル';

  @override
  String channels2(Object arg1) {
    return '$arg1チャンネル';
  }

  @override
  String channels3(Object ch) {
    return '$chチャンネル';
  }

  @override
  String get checkAgain => '再確認';

  @override
  String get checkTheVersionsYouWantTo =>
      '残したいバージョンにチェックを入れてください。チェックが入っていないものはライブラリから削除されます。少なくとも1つは残しておく必要があります。';

  @override
  String get checkVersionsToKeepUncheckedWill =>
      '残すバージョンをチェックしてください。チェックされていないものは削除されます。';

  @override
  String get checking => '確認中…';

  @override
  String get checkingForUpdates => 'アップデートの確認';

  @override
  String get checkingForUpdates2 => '更新の確認中...';

  @override
  String get childrenSPrivacy => '子どものプライバシー';

  @override
  String get chooseAction => 'アクションを選択';

  @override
  String get chooseAudioEngine => 'オーディオエンジンを選択してください';

  @override
  String get chooseFromBuiltInPresets =>
      '内蔵のプリセット（フラット、低音強調、高音強調、ボーカルなど）から選択するか、独自のプリセットを保存してください。';

  @override
  String get chooseLocationU2026 => '場所を選択してください…';

  @override
  String get chooseWhichToKeep => 'どちらを残すか選ぶ';

  @override
  String get chromecast => 'Chromecast';

  @override
  String get circularDotsRadiusFollowsAmplitude => '円形の点 — 半径は振幅に比例する';

  @override
  String get cityBeats => 'シティ・ビーツ';

  @override
  String get claimedByFlick => 'Flickが主張した';

  @override
  String get cleanStraightLineWithPrecisionScrubbing =>
      'きめ細やかな磨きで、すっきりとした直線に仕上げます。';

  @override
  String get clear => 'クリア';

  @override
  String get clearAll => 'すべてクリア';

  @override
  String get clearAllUac2Settings => 'UAC2の設定をすべてクリアする';

  @override
  String get clearArtworkCache => 'アートワークのキャッシュを消去しますか？';

  @override
  String get clearArtworkCache2 => 'アートワークのキャッシュを消去する';

  @override
  String get clearConvertedAudio => 'クリアな変換済み音声';

  @override
  String get clearConvertedAudioCache => '変換済みオーディオのキャッシュを削除しますか？';

  @override
  String get clearFilters => 'フィルターをクリアする';

  @override
  String get clearHistory => '履歴を消去';

  @override
  String get clearLogs => 'ログを消去しますか？';

  @override
  String get clearTheCounterAndAnyUnlocked =>
      'カウンターと、ロックが解除されていない連続達成マイルストーンをすべてリセットする';

  @override
  String get clearWord => '「Clear Word」';

  @override
  String get clearWords => 'わかりやすい言葉';

  @override
  String get clearing => '読み込み中...';

  @override
  String get close => '閉じる';

  @override
  String get closePreview => 'プレビューを閉じる';

  @override
  String codecApplied(Object arg1) {
    return '適用されたコーデック：$arg1';
  }

  @override
  String get codecControl => 'コーデック制御';

  @override
  String get codecForcingUnavailableOnThisDevice =>
      'このデバイスではコーデックの強制設定は利用できません。開発者向けオプション → Bluetooth オーディオコーデックから設定してください。';

  @override
  String get codecInfo => 'コーデック情報';

  @override
  String get codecU0026Audio => 'コーデックとオーディオ';

  @override
  String get collapseAfter => '「折りたたむ」の後';

  @override
  String get collapsed => '折りたたむ';

  @override
  String get collection => 'コレクション';

  @override
  String get color => '色';

  @override
  String get comingSoon => '近日公開';

  @override
  String get comment => 'コメント';

  @override
  String get compatibility => '互換性重視';

  @override
  String get compatibleWithPowerampEq => 'PowerampのEQに対応';

  @override
  String get completelyHiddenFromTheBottomBar => '下部のバーからは完全に非表示';

  @override
  String get compressor => 'コンプレッサー';

  @override
  String get compressorOff => 'コンプレッサー停止';

  @override
  String get compressorOn => 'コンプレッサー作動中';

  @override
  String get configureDefaultStyleAndSensitivity =>
      '「設定」→「ビジュアライザー」で、デフォルトのスタイルと感度を設定します。';

  @override
  String get configureLyricsSavingAndFetching => '歌詞の保存および取得の動作を設定します。';

  @override
  String get configureSwipeBehaviorInSettings =>
      '「設定」→「プレーヤーレイアウト」→「ミニプレーヤーのスワイプ操作」で、スワイプ操作の設定を行ってください。';

  @override
  String get configureUsbDacAmpDevices => 'USB DAC/AMP デバイスの設定';

  @override
  String get configureWidgetAppearanceAndShown =>
      '「設定」→「ウィジェット」で、ウィジェットの外観や表示するコントロールを設定します。';

  @override
  String get configureYourMusicExperience => '音楽体験をカスタマイズする';

  @override
  String get connect => '接続';

  @override
  String get connectAMusicServer => '音楽サーバーを接続する';

  @override
  String get connectASubsonicJellyfinWebdavUpnp =>
      'Subsonic、Jellyfin、WebDAV、UPnP、またはTidalサーバーを接続して、リモートライブラリをストリーミング再生しましょう。';

  @override
  String get connectAUsbDacOrAudio => 'USB DAC またはオーディオインターフェースを接続する';

  @override
  String get connectListenbrainz => 'Connect ListenBrainz';

  @override
  String get connectToScrobbleYourListeningHistory => '接続して、再生履歴をスクロブルしましょう';

  @override
  String get connectToScrobbleYourMusic => '接続して、聴いた音楽をスロボブルしましょう';

  @override
  String get connectToSubmitYourListeningHistory => '接続して、再生履歴を送信してください';

  @override
  String get connectToTheInternetToCheck => 'インターネットに接続して、更新プログラムを確認してください。';

  @override
  String get connected => '接続済み';

  @override
  String get connectedAccount => '連携済みアカウント';

  @override
  String connectedAs(Object username) {
    return '$username として接続されています';
  }

  @override
  String get connecting => '接続中';

  @override
  String get connection => '接続';

  @override
  String get connectionBehavior => '接続の挙動';

  @override
  String get connectionFailedRetry => '接続に失敗しました — 再試行';

  @override
  String get connectionManagement => '接続管理';

  @override
  String get connectionNotices => 'ネットワーク接続に関する通知';

  @override
  String get connectionNoticesDescription => 'オフラインおよびオンライン復帰の通知を表示する';

  @override
  String get connectionOk => '接続完了';

  @override
  String get connectionStatus => '接続状況';

  @override
  String containsValuesOutsideTheSupportedRanges(Object presetName) {
    return '「$presetName」には、サポートされている範囲外の値が含まれていました。これらは調整されました：';
  }

  @override
  String get content => 'コンテンツ';

  @override
  String get contentControls => 'コンテンツと操作';

  @override
  String get contentPlacement2 => 'コンテンツの配置';

  @override
  String get continueLabel => '続きを読む';

  @override
  String get continueThroughTheSearchResults => '検索結果の続きを見る';

  @override
  String get continueThroughYourEntireLibrary => 'ライブラリ全体を順に確認してください';

  @override
  String get contributors => '寄稿者';

  @override
  String get controls => '操作方法';

  @override
  String conversionFailed(Object error) {
    return '変換に失敗しました：$error';
  }

  @override
  String get convertedAudioCacheCleared => '変換済みオーディオキャッシュがクリアされました';

  @override
  String convertedSuccessfully(Object fileName) {
    return '$fileNameの変換に成功しました';
  }

  @override
  String get convertingAudio => 'オーディオの変換中...';

  @override
  String convertingToWav(Object fileName) {
    return '$fileNameをWAVに変換中...';
  }

  @override
  String get convolverImpulseResponse => 'コンボルバー / インパルス応答';

  @override
  String copies(Object arg1, Object arg2) {
    return '$arg1 • $arg2 コピー';
  }

  @override
  String get copy => 'コピー';

  @override
  String get copyLink => 'リンクをコピー';

  @override
  String get copyYourUserTokenFromListenbrainz =>
      'ListenBrainzの設定画面からユーザートークンをコピーし、以下に貼り付けてください。';

  @override
  String get copyright => '著作権';

  @override
  String get cornerRadius => 'コーナー半径';

  @override
  String get cosmicOrchestra => 'コズミック・オーケストラ';

  @override
  String get couldNotCheckForUpdates => '更新の確認ができませんでした';

  @override
  String get couldNotConnectToLastFm =>
      'Last.fm に接続できませんでした。API 認証情報を確認して、もう一度お試しください。';

  @override
  String get couldNotConnectToListenbrainzCheck =>
      'ListenBrainz に接続できませんでした。トークンを確認して、もう一度お試しください。';

  @override
  String get couldNotLoadAlbumSongs => 'アルバムの楽曲を読み込めませんでした';

  @override
  String get couldNotCreateThePosterImage => 'ポスター画像を作成できませんでした。';

  @override
  String get couldNotLoadArtistSongs => 'アーティストの楽曲を読み込めませんでした';

  @override
  String couldNotLoadIr(Object e) {
    return 'IRを読み込めませんでした：$e';
  }

  @override
  String get couldNotLoadSession => 'セッションを読み込めませんでした';

  @override
  String get couldNotOpenBrowser => 'ブラウザを開くことができませんでした。';

  @override
  String get couldNotOpenKoFiPlease => 'Ko-fi を開くことができませんでした。もう一度お試しください。';

  @override
  String get couldNotOpenLink => 'リンクを開くことができませんでした';

  @override
  String couldNotOpenLink2(Object e) {
    return 'リンクを開くことができませんでした：$e';
  }

  @override
  String get couldNotOpenThatPhotoTry => 'その写真を開くことができませんでした。別の画像を試してみてください。';

  @override
  String get couldNotOpenTheLink => 'リンクを開くことができませんでした';

  @override
  String couldNotOpenTheLink2(Object e) {
    return 'リンクを開くことができませんでした：$e';
  }

  @override
  String get couldNotOpenThePlayStore => 'Playストアを開くことができませんでした。';

  @override
  String couldNotOpenThePlayStore2(Object error) {
    return 'Playストアを開くことができませんでした：$error';
  }

  @override
  String get couldNotOpenThePlayStore3 => 'Playストアを開くことができませんでした';

  @override
  String couldNotPrepareTheEditedFile(String error) {
    return '編集したファイルを準備できませんでした：$error';
  }

  @override
  String get couldNotReachTheServer =>
      'サーバーに接続できませんでした。URLと認証情報を確認してから、もう一度お試しください。';

  @override
  String get couldNotReadTheCoverColors => 'カバーの色を読み取れませんでした。信号は引き続き受信可能です。';

  @override
  String get couldNotReadTheSelectedImage => '選択した画像を読み込めませんでした。';

  @override
  String get couldNotReadTheSelectedLyrics => '選択した歌詞ファイルを読み込めませんでした。';

  @override
  String get couldNotResolveTheAlbum => 'この曲のアルバム情報を特定できませんでした。';

  @override
  String get couldNotRenamePlaylist => 'プレイリストの名前を変更できませんでした。';

  @override
  String get couldNotSaveTheLyricsFile => '歌詞ファイルを保存できませんでした。';

  @override
  String get couldNotSaveYourRecapPlease => '要約を保存できませんでした。もう一度お試しください。';

  @override
  String get couldNotUpdatePlaylistCover =>
      'プレイリストのカバー画像を更新できませんでした。別の画像を試してみてください。';

  @override
  String get couldNotUseTheSelectedLyrics => '選択した歌詞ファイルを使用できませんでした。';

  @override
  String get countingFiles => 'ファイルの数を数えています…';

  @override
  String covers(Object done, Object total) {
    return '$done / $total カバー';
  }

  @override
  String get creatingPlaylists => 'プレイリストの作成';

  @override
  String get cropCoverHint => 'ピンチでズーム、ドラッグで位置を変更';

  @override
  String get customActionButtons => 'カスタムアクションボタン';

  @override
  String get customizeTheHomeScreenWidget => 'ホーム画面のウィジェットの外観をカスタマイズします。';

  @override
  String get customizing => 'カスタマイズ';

  @override
  String get dedicatedSearchTab => '「検索」専用タブ';

  @override
  String get drag => 'ドラッグ';

  @override
  String get dragAnywhereOnTheWaveform =>
      '波形の任意の場所をドラッグすると、トラックをスク럽再生できます。波形は、時間の経過に伴う音声の音量を表しています。';

  @override
  String get dragEachFrequencyBandSlider =>
      '各周波数帯域のスライダーをドラッグして、音色を調整してください。このEQの設定は、Flickの出力全体に適用されます。';

  @override
  String get dragScrollHandle => 'スクロールバーをドラッグする';

  @override
  String get dragTheScrollHandleOn =>
      '右端にあるスクロールバーをドラッグすると、アルファベットを順に表示できます。現在の文字は吹き出しで表示されます。';

  @override
  String get dragTracksByTheirHandle =>
      'トラックをハンドルでドラッグして、順番を変更してください。変更は即座に反映されます。';

  @override
  String get eachBrowseTabHasIts =>
      '各閲覧タブの上部には専用の検索バーがあり、入力するとそのタブのコンテンツがリアルタイムで絞り込まれます。';

  @override
  String get editCover => '表紙を編集する';

  @override
  String get editArtwork => 'アートワークを編集する';

  @override
  String get crop => 'トリミング';

  @override
  String get adjust => '調整する';

  @override
  String get editing => '編集';

  @override
  String get enableDisable => '有効にする／無効にする';

  @override
  String get fastScroll => '高速スクロール';

  @override
  String get fastScrollThroughLongLists => '長いリストを素早くスクロールする（「曲」タブ）。';

  @override
  String get favoritesTab => '「お気に入り」タブ';

  @override
  String get fetchingLyrics => '歌詞を取得中';

  @override
  String get filters => 'フィルター';

  @override
  String get brightness => '明るさ';

  @override
  String get contrast => 'コントラスト';

  @override
  String get flickFetchesLyricsAutomaticallyWhen =>
      'Flickでは、歌詞が利用可能な場合、自動的に取得されます。手動で貼り付けたり編集したりすることも可能です。';

  @override
  String get folderPlayback => 'フォルダ再生';

  @override
  String get fromAnySongsLong =>
      '任意の曲の長押しメニューから「次再生」を選択すると、その曲が現在のトラックの直後に挿入されます。';

  @override
  String get gaplessPlaybackCrossfadeViewModes =>
      'ギャップレス再生、クロスフェード、表示モード、テーマの外観。';

  @override
  String get generateAShareCardWith =>
      'ジャケットとトラック情報を記載したシェアカードを作成するか、ファイルを直接共有してください。';

  @override
  String get gestures => 'ジェスチャー';

  @override
  String get gridView => 'グリッド表示';

  @override
  String get homeScreenWidget => 'ホーム画面ウィジェット';

  @override
  String get ifSearchIsInYour =>
      'ナビゲーションバーに「検索」がある場合、曲、アルバム、アーティストを同時に検索し、結果がグループ分けされて表示されます。';

  @override
  String get immersiveView => '没入感のある眺め';

  @override
  String get inAppInfoU2192Interactive =>
      '「アプリ情報」→「インタラクティブチュートリアル」で、スポットライトツアーを再生してください。「オンボーディング」を選択すると、ウェルカム画面が再生されます。';

  @override
  String get inTabSearch => 'タブ内検索';

  @override
  String get inTheFullPlayerTap =>
      'フルプレーヤーで、ビジュアライザーのアイコンをタップして、オンまたはオフに切り替えます。';

  @override
  String get interface => 'インターフェース';

  @override
  String get lastFmAndListenBrainzScrobbling =>
      'Last.fm と ListenBrainz のスクロブ設定。';

  @override
  String get layoutModeSizingMiniPlayer =>
      'レイアウトモード、サイズ調整、ミニプレーヤーのスワイプ操作、およびカスタムクイックアクションボタン。';

  @override
  String get library => 'ライブラリ';

  @override
  String get longPressASong => '曲を長押しする';

  @override
  String get longPressOrTapAgain =>
      '長押しするか、もう一度タップすると、ビジュアライザーのスタイル（バー、波形、放射状など）を切り替えることができます。';

  @override
  String get longPressTheNavBar =>
      'ナビゲーションバーを長押しするか、「設定」→「ボトムバー」を開いて、表示するタブとその順序を選択してください。';

  @override
  String get longPressYourHomeScreen =>
      'ホーム画面を長押し → 「ウィジェットを追加」 → 「Flick」を選択します。サイズを選んで、ホーム画面にドロップしてください。';

  @override
  String get manageScanFoldersTriggerRescans =>
      'スキャン対象フォルダを管理し、再スキャンを実行し、重複ファイル削除ツールを実行します。';

  @override
  String get manualBands => '手動バンド';

  @override
  String get manualBitPerfectCapsule => 'ビットパーフェクト・カプセル';

  @override
  String get manualBottomBar => '下部バー';

  @override
  String get manualLongPress => '長押し';

  @override
  String get manualLyricsSyncStudio => '歌詞＆シンク・スタジオ';

  @override
  String get manualPlayNext => '次を再生';

  @override
  String get manualPlaybackSpeed => '再生速度';

  @override
  String get manualQueue2 => 'キュー';

  @override
  String get manualRemoving => '削除';

  @override
  String get manualSongs => '曲';

  @override
  String get manualSwipeLeftRightOnThe =>
      'メインページエリアで左または右にスワイプすると、ナビゲーションバーのタブ間を移動できます。';

  @override
  String get manualTap => 'タップ';

  @override
  String get nextPreviousTrackOrToggle =>
      '次の曲／前の曲（設定によっては、ビジュアライザーの表示／非表示を切り替えます）。';

  @override
  String get openAPlaylistToReorder =>
      'プレイリストを開いて、曲の順番を変更（ハンドルをドラッグ）、曲を削除（スワイプまたは長押し）、またはメニューからプレイリストの名前を変更・削除できます。';

  @override
  String get openFromTheLyricsEdit =>
      '歌詞の編集アイコンから開きます。各行が再生されるたびに「設定」をタップして、歌詞を音楽にタイミングを合わせて同期させます。同期状態を維持するには保存してください。';

  @override
  String get openTheActionsSheetFor => '曲のアクションシートを開くか、ナビゲーションバーをカスタマイズします。';

  @override
  String get openTheFullPlayer => 'フルスクリーンプレーヤーを開く';

  @override
  String get openTheQueueFromThe =>
      'フルプレーヤーからキューを開きます。現在再生中のトラックがハイライト表示され、その後に再生されるトラックが下に一覧表示されます。';

  @override
  String get openingTheFullPlayer => 'フルプレーヤーを開く';

  @override
  String get opensTheActionsSheetPlay =>
      'アクションシートが開きます：「次を再生」、「キューに追加」、「プレイリストに追加」、「アルバムへ移動」、「アーティストへ移動」、「共有」、「情報を表示」、または「削除」が表示されます。';

  @override
  String get playASongOpenAn => '曲を再生したり、アルバムを開いたり、コントロールの切り替えを行ったりします。';

  @override
  String get playPauseNextPrevious => '再生 / 一時停止 / 次へ / 戻る';

  @override
  String get playTheWholeAlbumShuffle =>
      'アルバム全体を再生したり、シャッフル再生したり、個別の曲を選んだりできます。上部にはジャケット、リリース年、アーティスト名が表示されます。';

  @override
  String get playing => '再生中';

  @override
  String get playingASong => '曲を再生する';

  @override
  String get reSyncALineBy => '適切なタイミングでその行をもう一度タップすると、再同期されます。';

  @override
  String get removeItFromTheQueue => 'キューから削除してください。';

  @override
  String get reordering => '並べ替え';

  @override
  String get replayTutorial => 'チュートリアルの再生';

  @override
  String get saturation => '飽和';

  @override
  String get scrubTheWaveformSeekbarReorder =>
      '波形シークバーをスクラブしたり、キュー内の項目を並べ替えたり、プレイリストのトラックを並べ替えたりできます。';

  @override
  String get seeYourMusicOrganizedBy =>
      'ディスク上のフォルダ構造に従って、音楽ファイルが整理された状態を確認できます。ファイルを手動で整理している場合に便利です。';

  @override
  String get selectionMode => '選択モード';

  @override
  String get setACountdownAfterWhich =>
      '再生を停止するまでのカウントダウンを設定します。選択肢：5、10、15、30、45、60分、またはトラックの終了時。';

  @override
  String get showOrHideHomeScreen => 'ホーム画面のセクションやタブを表示または非表示にします。';

  @override
  String get showsTheArtistsAlbums =>
      'アーティストのアルバムと全曲リストが表示されます。「すべて再生」、「シャッフル」、または再生開始曲を選択できます。';

  @override
  String get shuffleFromTheHeaderPlays =>
      'ヘッダーの「シャッフル」を選択すると、ライブラリ全体の曲がランダムな順序で再生されます。';

  @override
  String get shuffleRepeat => 'シャッフル＆リピート';

  @override
  String get sort => '並べ替え';

  @override
  String get sortAlbumsByTitleArtist =>
      '並べ替えアイコンから、アルバムをタイトル、アーティスト、年、または追加日順に並べ替えることができます。';

  @override
  String get sortPersistsAcrossSessions => '並べ替えの設定はセッションをまたいで保持されます。';

  @override
  String get starRateTheCurrentTrack =>
      '現在再生中の曲に星評価をつけてください。評価は保存され、並べ替えに利用できます。';

  @override
  String get styles => 'スタイル';

  @override
  String get swipeATrackLeftOr => 'トラックを左または右にスワイプすると、キューから削除されます。';

  @override
  String get swipeBetweenTabs => 'タブ間をスワイプする';

  @override
  String get swipeHorizontallyOnMiniPlayer => 'ミニプレーヤー上で横方向にスワイプする';

  @override
  String get swipeLeftRightOnThe =>
      'ミニプレーヤーを左または右にスワイプすると、次の曲または前の曲に移動します（設定で有効になっている場合）。';

  @override
  String get swipeOnAQueueItem => 'キュー内の項目をスワイプする';

  @override
  String get swipeToSwitch => 'スワイプして切り替える';

  @override
  String get syncStudio => 'Sync Studio';

  @override
  String get tapAFolderToPlay =>
      'フォルダをタップすると、そのフォルダ内（サブフォルダを含む）のすべてのトラックが再生されます。';

  @override
  String get tapAPlaylistToPlay =>
      'プレイリストをタップすると順番通りに再生されます。シャッフルボタンをタップすると、ランダムな順序で再生されます。';

  @override
  String get tapAnySongToPlay => '任意の曲をタップすると、すぐに再生されます。再生リストは、その曲から順に再構築されます。';

  @override
  String get tapAnywhereOnTheMini => 'ミニプレーヤーの任意の場所をタップすると、フルサイズプレーヤーに拡大されます。';

  @override
  String get tapShuffleToToggleRandom =>
      '「シャッフル」をタップすると、再生順をランダムに切り替えることができます。「リピート」をタップすると、オフ → すべて → 1曲の順に切り替わります。いずれかを長押しすると、詳細設定が表示されます。';

  @override
  String get tapTheAlbumArtTo => 'ジャケットをタップすると、ジャケット表示と回転するレコードの表示が切り替わります。';

  @override
  String get tapTheButtonToCreate =>
      '「+」ボタンをタップして、新しいプレイリストを作成します。名前を付け、任意の曲を長押しして「プレイリストに追加」を選択し、曲を追加します。';

  @override
  String get tapTheCheckIconIn =>
      'ヘッダーにあるチェックマークをタップして、選択モードに入ります。複数の曲を選択して、再生リストに追加したり、一括で削除したりできます。';

  @override
  String get tapTheEQIconTo => 'EQアイコンをタップすると、プリセットや手動のバンド調整機能を備えたイコライザーが開きます。';

  @override
  String get tapTheEditIconIn => '歌詞内の編集アイコンをタップして、「Lyrics Sync Studio」を開きます。';

  @override
  String get tapTheHeartOnA =>
      '曲のハートマークをタップすると（フルプレーヤーまたは長押しメニュー内）、その曲をお気に入りに登録できます。';

  @override
  String get tapTheLyricsIconIn =>
      'フルプレーヤーで歌詞アイコンをタップしてください。同期されている歌詞は自動的にスクロールしてハイライト表示され、同期されていない歌詞はプレーンテキストとして表示されます。';

  @override
  String get tapTheLyricsIconTo =>
      '歌詞アイコンをタップすると、歌詞画面が開きます。同期された歌詞がある場合、音楽のリズムに合わせてハイライト表示されます。';

  @override
  String get tapTheMiniPlayerThe =>
      'ミニプレーヤーをタップしてください。フルサイズプレーヤーが表示され、ジャケット、波形表示のシークバー、およびすべての再生コントロールが表示されます。';

  @override
  String get tapTheQueueIconTo =>
      'キューのアイコンをタップすると、再生予定の曲を確認したり、順番を変更したりできます。ドラッグして順番を変更し、スワイプして削除します。';

  @override
  String get tapTheSortIconTop =>
      '並べ替えアイコン（ヘッダーの右上）をタップして、「並べ替えとフィルタ」画面を開きます。タイトル、アーティスト、アルバム、追加日、または最終再生日順に並べ替えることができます。ファイル形式（FLAC、MP3など）でフィルタリングすることもできます。';

  @override
  String get tapToHideControlsFor =>
      'タップすると、コントロールが非表示になり、ジャケットのみのすっきりとした表示になります。もう一度タップすると、コントロールが再び表示されます。';

  @override
  String get theLeftAndRightAction =>
      'トランスポート行の上にある左右のアクションボタンは、「設定」→「プレーヤーレイアウト」→「クイックアクション」でカスタマイズできます。';

  @override
  String get theMiniPlayerSitsAbove =>
      'ミニプレーヤーはナビゲーションバーの上に表示され、現在再生中のトラックのアートワーク、タイトル、アーティスト名、および再生進捗インジケーターが表示されます。';

  @override
  String get theSongsTabListsEvery =>
      '「曲」タブには、Flickがスキャンしたすべてのトラックが一覧表示されます。スクロールして閲覧するか、検索バーを使ってタイトルやアーティストで絞り込んでください。';

  @override
  String get theWidgetShowsCurrentTrack =>
      'このウィジェットには、現在再生中の曲のアートワークとタイトルが表示され、再生／一時停止やスキップの操作ボタンも備わっています。アートワークをタップすると、アプリが起動します。';

  @override
  String get thisScreenReopenAnytimeFrom =>
      'この画面です。「設定」→「ヘルプとマニュアル」からいつでも再度開くことができます。';

  @override
  String get toggleTheAudioVisualizerOn =>
      'ビジュアルライザーアイコンから、オーディオビジュアルライザーのオン／オフを切り替えたり、ビジュアルライザーのスタイルを切り替えたりできます。';

  @override
  String get toggleTheMasterSwitchAt =>
      '上部のマスタースイッチを切り替えると、設定を保持したままEQをバイパスできます。';

  @override
  String get toggling => '切り替え';

  @override
  String get uac2USBDACPreferencesAnd => 'UAC2 USB DAC の環境設定とイコライザー設定。';

  @override
  String get useTheWaveformScrubberTo => '波形スクランブラーを使って、聞き逃した行にジャンプしてください。';

  @override
  String get viewingLyrics => '歌詞を表示する';

  @override
  String get viewingTheQueue => '待ち行列の表示';

  @override
  String get cdPlayer => 'CD プレーヤー';

  @override
  String get visualizerToggle => 'ビジュアライザーの表示切り替え';

  @override
  String get warmth => '温もり';

  @override
  String get vignette => 'ヴィネット';

  @override
  String get rotateLeft => '左に回転させる';

  @override
  String get rotateRight => '右に回転';

  @override
  String get flipHorizontal => '水平反転';

  @override
  String get flipVertical => '縦向きに反転';

  @override
  String get filterOriginal => '原文';

  @override
  String get filterMono => 'モノ';

  @override
  String get filterWarm => '暖かい';

  @override
  String get filterCool => 'かっこいい';

  @override
  String get filterFade => 'フェード';

  @override
  String get filterPunch => 'パンチ';

  @override
  String get filterNoir => 'ノワール';

  @override
  String get create => '作成';

  @override
  String get createACollection => 'コレクションを作成する';

  @override
  String get createACustomPreset => 'カスタムプリセットを作成する';

  @override
  String get createAPlaylistImportAnM3u =>
      'プレイリストを作成するか、M3Uファイルをインポートするか、あるいは上記のミックスをそのままセッションで再生しましょう。';

  @override
  String get createLyrics => '歌詞を作成する';

  @override
  String get createNewPlaylist => '新しいプレイリストを作成する';

  @override
  String get createNewPlaylist2 => '新しいプレイリストを作成する';

  @override
  String get createOrRefreshPlaylistsFoundInside =>
      'スキャンされたフォルダ内にあるプレイリストを作成または更新する';

  @override
  String get createPlaylist => 'プレイリストを作成する';

  @override
  String get createPlaylistFromSelected => '選択した項目からプレイリストを作成する';

  @override
  String get createYourFirstPlaylistOrJump =>
      '初めてのプレイリストを作成するか、保存済みのコレクションをすぐに開いてみましょう。';

  @override
  String get createYourFirstPlaylistToOrganize =>
      'お気に入りの曲を整理するために、\n初めてのプレイリストを作成しましょう';

  @override
  String created(Object arg1) {
    return '作成 $arg1';
  }

  @override
  String createdAndAddedSong(Object arg1) {
    return '$arg1を作成し、曲を追加しました';
  }

  @override
  String createdAndAddedSongs(Object name, Object arg1) {
    return '$nameを作成し、$arg1の楽曲を追加しました';
  }

  @override
  String get creativeFx => 'クリエイティブFX';

  @override
  String credentialsRejectedByReEnterThe(Object arg1) {
    return '$arg1 によって認証情報が拒否されました。パスワードを再入力してください。';
  }

  @override
  String get credentialsSavedSuccessfully => '認証情報が正常に保存されました！';

  @override
  String get crispestHeavierDuringFastScrolling => 'Crispest — 高速スクロール時に重くなる';

  @override
  String get crossfade => 'クロスフェード';

  @override
  String get crossfadeIsMostReliableOnThe =>
      'クロスフェードは、標準（just_audio）で最も安定して動作します。Flickのハイクオリティエンジンでは不安定になる場合があります。安定したクロスフェードを実現するには、標準（just_audio）に切り替えてください。';

  @override
  String get crossfeed => 'クロスフィード';

  @override
  String get crossfeedBs2b => 'クロスフィード（BS2B）';

  @override
  String get crossfeedEasy => 'クロスフィードが簡単';

  @override
  String get crossfeedRunsOnTheHighQuality =>
      'Crossfeedは、Flickのハイクオリティエンジンでのみ動作します。標準（just_audio）では、Crossfeedなしで再生されます。';

  @override
  String get crystalCaverns => 'クリスタル・キャバーンズ';

  @override
  String get cueSheetTracksCannotBeEdited => 'CUEシートのトラックは編集できません。';

  @override
  String get cueSheetTracksCannotBeEdited2 => 'CUEシートのトラックは編集できません';

  @override
  String get currentArtwork => '現在展示中の作品';

  @override
  String get currentCustomArt => '現在制作中のオリジナルアート';

  @override
  String get currentPlaybackMode => '現在の再生モード';

  @override
  String currentRoute(Object arg1) {
    return '現在のルート：$arg1。';
  }

  @override
  String get currentSongPreviewOnly => '再生中の曲・試聴のみ';

  @override
  String get currentStreak => '現在の連勝記録';

  @override
  String get curvature => '曲率';

  @override
  String get curvatureSizingDepthAndVisuals => '曲率、サイズ、奥行き、および視覚的要素';

  @override
  String get curve => 'カーブ';

  @override
  String get curveOfTheOrbitArcHigher => '軌道弧の曲率 — 値が大きいほど緩やかになる';

  @override
  String get curvePreview => '曲線のプレビュー';

  @override
  String get curvedWave => '湾曲波';

  @override
  String get custom => 'カスタム';

  @override
  String get customFormat => 'カスタムフォーマット';

  @override
  String get customFormatForcesPlaybackToThe =>
      '「カスタムフォーマット」を選択すると、再生は選択した出力フォーマットで行われます。選択したサンプリングレート、ビット深度、またはチャンネルが楽曲やデバイスに適していない場合、音質の変化、ピッチや再生速度のずれ、あるいは再生が不安定になることがあります。';

  @override
  String get customFormatIsDisabledInBit =>
      'ビットパーフェクト（USB DAC）モードでは、正確なサンプリングレートの整合が必要であるため、カスタムフォーマットは無効になっています。カスタムフォーマットを設定するには、ビットパーフェクト（USB DAC）モードを無効にしてください。';

  @override
  String get customFormatIsUnavailableBecauseAudio =>
      '「設定」で「オーディオ形式」が無効になっているため、カスタム形式は利用できません。';

  @override
  String get customWidth => '幅を指定';

  @override
  String get customizeBottomBar => 'ボトムバーのカスタマイズ';

  @override
  String get customizeHomeScreenWidgets => 'ホーム画面のウィジェットをカスタマイズする';

  @override
  String get customizeOrbital => 'Orbitalをカスタマイズする';

  @override
  String get customizeWhichTabsAppearAndTheir => '表示するタブとそのサイズをカスタマイズする';

  @override
  String dAgo(Object arg1) {
    return '$arg1日前';
  }

  @override
  String dAgo2(Object arg1) {
    return '$arg1日前';
  }

  @override
  String get dacClaim => 'DACの主張';

  @override
  String dacWillBeOfferedAgain(int count) {
    return '$count 台の DAC が再び提示されます。';
  }

  @override
  String get daily => '日';

  @override
  String get damp => '湿気';

  @override
  String get dapNativeBitOrder => 'DAPのネイティブビットオーダー';

  @override
  String get dapNativeByteGrouping => 'DAPのネイティブバイトグループ化';

  @override
  String get dark => 'ダーク';

  @override
  String get dataCollection => 'データ収集';

  @override
  String get date => '日付';

  @override
  String get dateAdded => '追加日';

  @override
  String get dateAddedNewest => '追加日（最新）';

  @override
  String get dateAddedOldest => '追加日（古い順）';

  @override
  String get dayStreak => '連続記録';

  @override
  String get dayStreak2 => '連続記録';

  @override
  String get dayStreak3 => '連続記録';

  @override
  String get dayStreaks => '連続記録';

  @override
  String dayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '日',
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
    return '$arg1 dBカット';
  }

  @override
  String dbMax(Object arg1) {
    return '$arg1 dB（最大）';
  }

  @override
  String get deactivateFallback => 'フォールバックを無効にする';

  @override
  String get dec => '12月';

  @override
  String get decode => 'デコード';

  @override
  String get decodeSongsAfterScanningToCache =>
      'スキャン後に楽曲をデコードし、波形のピーク値と音量指標をキャッシュに保存する';

  @override
  String get deepEarth => '地球深部';

  @override
  String get deepScan => 'ディープスキャン';

  @override
  String get deepScanOff => '詳細スキャンをオフにする';

  @override
  String get deepScanOn => '詳細スキャンを有効にする';

  @override
  String get defaultAndroidPlaybackEngineUsedBy =>
      '現在、Flickで使用されているデフォルトのAndroid再生エンジン。';

  @override
  String get defaultAndroidPlayerPlaysEverything =>
      'Androidの標準プレーヤー — あらゆるファイルを確実に再生します。ほとんどのリスナーにとって最も安全な選択肢です。';

  @override
  String get defaultLabel => 'デフォルト';

  @override
  String get del => 'Del';

  @override
  String get delays => '遅延';

  @override
  String get delete => '削除';

  @override
  String deleteAndAllSongsAndPlaylists(Object arg1) {
    return '「$arg1」を削除し、同期された曲、プレイリスト、キャッシュされた音声、保存されたサインインも削除しますか？ この操作は元に戻せません。';
  }

  @override
  String get deleteFile => 'ファイルを削除する';

  @override
  String get deleteFiles => 'ファイルの削除';

  @override
  String get deletePlaylist => 'プレイリストを削除';

  @override
  String get deletePreset => 'プリセットを削除しますか？';

  @override
  String get deleteSelected => '選択した項目を削除';

  @override
  String get deleteSong => '曲を削除する';

  @override
  String get deleteSong2 => 'この曲を削除しますか？';

  @override
  String get deleteSong3 => '曲を削除する';

  @override
  String deleteSongs(Object arg1) {
    return '$arg1 曲を削除しますか？';
  }

  @override
  String get deleteSongs2 => '曲を削除する';

  @override
  String deleteThisCannotBeUndone(Object arg1) {
    return '「$arg1」を削除しますか？ この操作は元に戻せません。';
  }

  @override
  String deleted(Object arg1) {
    return '「$arg1」を削除しました';
  }

  @override
  String deletedSongs(Object arg1) {
    return '$arg1 曲を削除しました';
  }

  @override
  String get depth => '深さ';

  @override
  String get deselectAll => 'すべて選択を解除';

  @override
  String get designed => 'デザインされた';

  @override
  String get detailScreens => '詳細画面';

  @override
  String get details => '詳細';

  @override
  String get developerMode => '開発者モード';

  @override
  String get developerOptionsIsDisabledEnableIt =>
      '「開発者向けオプション」が無効になっています。「設定」→「端末情報」（「ビルド番号」を7回タップ）から有効にしてから、もう一度お試しください。';

  @override
  String get device => 'デバイス';

  @override
  String get deviceCapabilities => 'デバイスの機能';

  @override
  String get deviceConnected => 'デバイスが接続されました';

  @override
  String get deviceDac => 'デバイスDAC';

  @override
  String get deviceDacVolume => 'デバイスのDAC音量';

  @override
  String get deviceDisconnected => 'デバイスが切断されました';

  @override
  String get deviceInformation => 'デバイス情報';

  @override
  String get deviceType => 'デバイスの種類';

  @override
  String get devices => 'デバイス';

  @override
  String get direct => 'ダイレクト';

  @override
  String get directAlsaOutputIsActiveAnd =>
      'ALSAの直接出力が有効になっており、Androidのオーディオサーバーをバイパスしています。';

  @override
  String get directLibusbIsochronousUsbEngineBest =>
      'libusbのアイソクロナスUSBパスを直接制御します。ビットパーフェクト（USB DAC）と組み合わせると、対応するオーディオを外部DACへ直接送信できます。';

  @override
  String get directUsb => 'USB直接接続';

  @override
  String get directUsbDeviceManaged => 'USBデバイスによる直接管理';

  @override
  String get directUsbExperimental => 'USBダイレクト実験';

  @override
  String get disableBatteryOptimization => 'バッテリーの最適化を無効にする';

  @override
  String get disableBatteryOptimizationRecommended => 'バッテリーの最適化を無効にする（推奨）';

  @override
  String get disabled => '無効';

  @override
  String get disabledInBitPerfectMode => 'ビットパーフェクトモードが無効になっています';

  @override
  String get disabledInBitPerfectUsbDac =>
      'ビットパーフェクト（USB DAC）モードでは無効（正確なレートが必要）';

  @override
  String get disabledWhileBothBitPerfectOptions =>
      'このDAPでは、2つのビットパーフェクト設定が両方ともオフになっていると、再生が停止します。';

  @override
  String get disc => 'ディスク';

  @override
  String get disc2 => 'ディスク番号 #';

  @override
  String get discard => '破棄';

  @override
  String get discardChanges => '変更を破棄しますか？';

  @override
  String get discardChanges2 => '変更を破棄しますか？';

  @override
  String get disconnect => '切断';

  @override
  String get disconnectBehaviorAndCodecInfo => '切断時の動作とコーデック情報';

  @override
  String disconnectFrom(Object arg1) {
    return '$arg1 との接続を切断する';
  }

  @override
  String get disconnectLastFm => 'Last.fm を切断しますか？';

  @override
  String get disconnectListenbrainz => 'ListenBrainz の接続を切断しますか？';

  @override
  String get discord => 'Discord';

  @override
  String get discoversDlnaUpnpAndChromecastReceivers =>
      'ネットワーク上のDLNA、UPnP、Chromecast対応の受信機を検出します';

  @override
  String get dismiss => '閉じる';

  @override
  String get display => '表示';

  @override
  String get displayTextLabelsBelowIcons => 'アイコンの下にテキストラベルを表示する';

  @override
  String get distanceBetweenSongsAlongTheArc => '円弧上の曲間の距離';

  @override
  String get dlnaAndUpnpReceiversAreControlled =>
      'DLNAおよびUPnP対応の受信機は、純粋なDartで直接制御されます。追加の依存関係は一切ありません。 Chromecastのサポートには、ネイティブのCast SDKが使用されています。ネットワークソース（Subsonic、WebDAV、Jellyfin、UPnP）、ローカルファイル、キャッシュされた楽曲はすべてキャスト可能です。ローカルファイルは、このスマートフォンから直接配信されます。キャスト中は、音量キーやシステム音量パネルで接続されたデバイスの音量を調整できます。';

  @override
  String get dlnaUpnp => 'DLNA / UPnP';

  @override
  String get dlnaUpnpAndChromecastReceivers => 'DLNA、UPnP、Chromecast対応レシーバー';

  @override
  String get donTShowAgainToday => '今日はもう表示しない';

  @override
  String get donate => '寄付する';

  @override
  String get donateFundFeaturesAndKeepThe => '寄付をして、機能の開発を支援し、このアプリを存続させましょう';

  @override
  String get done => '完了';

  @override
  String get dop => '撮影監督';

  @override
  String get dots => 'ドット';

  @override
  String get doubleTapABandToReset => 'バンドをダブルタップしてリセットする';

  @override
  String get doubleTapToReset => 'ダブルタップしてリセット';

  @override
  String get doubleTapToResetThisBand => 'このバンドをリセットするには、ダブルタップしてください';

  @override
  String get downloadTheLatestApkFromFlick =>
      'flick-player.site から最新の APK をダウンロードしてください';

  @override
  String get downloadUpdate => 'アップデートのダウンロード';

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
      '境界線をドラッグすると、その手前の単語が伸びたり縮んだりします。最後の境界線をドラッグすると、次の行が移動します。';

  @override
  String get dragBandsUpOrDown => 'バンドを上下にドラッグする';

  @override
  String get dragToChangeFrequencyGain => 'ドラッグして周波数とゲインを変更する';

  @override
  String get dragToMovePinchToWiden => 'ドラッグして移動 • ピンチして拡大／縮小';

  @override
  String get dragVerticallyToChangeGain => '縦方向にドラッグしてゲインを変更します';

  @override
  String get drawTheCurvedArcBehindThe => '曲の背後に曲線を描く';

  @override
  String driftMs(Object arg1) {
    return 'ドリフト $arg1 ms';
  }

  @override
  String get dsdDsfPlayback => 'DSD / DSF 再生';

  @override
  String get dsdMode => 'DSDモード';

  @override
  String get dsdOutputMode => 'DSD出力モード';

  @override
  String get dsdStream => 'DSDストリーム';

  @override
  String get duckOnNotifications => '通知に関するダック';

  @override
  String get duplicateCleaner => '重複ファイルクリーナー';

  @override
  String get duplicatesRemovedUsingRecommendedPicks =>
      '推奨される選択項目を用いて重複を削除しました。';

  @override
  String get duration => '時間';

  @override
  String get durationMatch => '試合時間';

  @override
  String get dynamics => 'ダイナミクス';

  @override
  String get earlier => '以前';

  @override
  String get earlierStandoutsPulledBackIntoView =>
      '以前注目していた曲が、再生履歴から再び目につくようになりました。';

  @override
  String get editCredentials => '認証情報の編集';

  @override
  String get editDescription => '説明を編集';

  @override
  String get editDescription2 => '説明を編集する';

  @override
  String get editMetadata => 'メタデータを編集する';

  @override
  String get editServer => 'サーバーの編集';

  @override
  String get editSync => '編集と同期';

  @override
  String get editText => 'テキストを編集';

  @override
  String get editToken => 'トークンの編集';

  @override
  String get electricSunset => 'エレクトリック・サンセット';

  @override
  String get empty => '空';

  @override
  String get emptyLine => '(空行)';

  @override
  String get emptyTheLibraryFilesOnDisk => 'ライブラリを空にします。ディスク上のファイルは保持されます。';

  @override
  String get enable => '有効にする';

  @override
  String get enable432HzTuning => '432 Hz チューニングを有効にしますか？';

  @override
  String get enableAnimatedTransitionsAndEffects =>
      'アニメーションのトランジションとエフェクトを有効にする';

  @override
  String get enableEqToEdit => 'EQを有効にして編集する';

  @override
  String get enableFullLibraryAccess => 'ライブラリへのフルアクセスを有効にする';

  @override
  String get enableVibrationOnInteractions => '操作時のバイブレーションを有効にする';

  @override
  String get enabled => '有効';

  @override
  String get endpoint => 'エンドポイント';

  @override
  String get engine => 'エンジン';

  @override
  String get engineSelector => 'エンジンセレクター';

  @override
  String get english => '英語';

  @override
  String get french => 'フランス語';

  @override
  String enterAValidNumber(Object label) {
    return '有効な$labelの番号を入力してください';
  }

  @override
  String enterAValueFromTo(Object arg1, Object arg2) {
    return '$arg1％から$arg2％までの値を入力してください';
  }

  @override
  String get enterAYear19999 => '年（1～9999）を入力してください';

  @override
  String get enterYourApiKey => 'APIキーを入力してください';

  @override
  String get enterYourSharedSecret => '共有秘密鍵を入力してください';

  @override
  String ep(Object arg1) {
    return 'EP$arg1';
  }

  @override
  String get eqDynamics => 'EQとダイナミクス';

  @override
  String get equalPower => '平等な力';

  @override
  String get equalizer => 'イコライザー';

  @override
  String error(Object error) {
    return 'エラー：$error';
  }

  @override
  String error2(Object arg1) {
    return 'エラー：$arg1';
  }

  @override
  String get error3 => 'エラー';

  @override
  String errorLoadingCapabilities(Object error) {
    return '機能の読み込みに失敗しました：$error';
  }

  @override
  String get errorLoadingPlaylists => 'プレイリストの読み込みに失敗しました';

  @override
  String errorLoadingPlaylists2(Object error) {
    return 'プレイリストの読み込み中にエラーが発生しました：$error';
  }

  @override
  String get errorLoadingPreference => '設定の読み込みに失敗しました';

  @override
  String get errorLoadingSongs => '曲の読み込み中にエラーが発生しました';

  @override
  String get etherealTones => '幻想的な音色';

  @override
  String get everyAlbumHasArtistAndAlbum => 'どのアルバムにも、アーティストタグとアルバムタグが付いています。';

  @override
  String get everySongIsRemovedFromYour =>
      'ライブラリからすべての曲が削除されました。ディスク上のファイルは残っています。フォルダを再スキャンして、再度追加してください。';

  @override
  String get exactMatch => '完全一致';

  @override
  String get bestMatches => '最適な一致';

  @override
  String get otherEditions => 'その他のエディション';

  @override
  String get otherPossibleMatches => 'その他の候補';

  @override
  String get showBroaderResults => 'ほかの結果を表示';

  @override
  String get hideBroaderResults => 'ほかの結果を隠す';

  @override
  String get noConfidentMatch => '完全一致が見つかりません';

  @override
  String get excludeTinyClipsPreviewsAndAccidental =>
      'ごく短いクリップ、プレビュー、誤って取り込んだ不要な映像は除外する';

  @override
  String get exclusiveDirectPcmIsActiveAnd =>
      '「Exclusive direct PCM」が有効になっており、トラックのネイティブレートでAndroidのミキサーをバイパスしています。';

  @override
  String get exclusiveUsbBitPerfectReEngaged => 'USBビットパーフェクト再生が再び有効になりました。';

  @override
  String get exclusiveUsbDroppedToTheAndroid =>
      'Androidミキサーに専用USBが接続されました。ビットパーフェクトは一時停止中です。';

  @override
  String get exclusiveUsbIsActiveAndBypassing =>
      '「Exclusive USB」が有効になっており、Androidのミキサーをバイパスしています。';

  @override
  String get exclusiveUsbIsStillUnavailableCheck =>
      '「Exclusive USB」は依然として利用できません。USBの診断を確認してください。';

  @override
  String get expanded => '詳細';

  @override
  String get expandedHeaderArt => '拡大されたヘッダーアート';

  @override
  String get expectedAJsonObject => 'JSONオブジェクトが期待されていました。';

  @override
  String get experimental => '実験的';

  @override
  String get experimentalDownTunePlaybackBy432 =>
      '実験的機能 — 再生音程を432/440に下げます。これにより、ビットパーフェクトなパススルーが無効になり、DSPパスが実行されます。';

  @override
  String get exportAsM3u => '.m3u 形式でエクスポート';

  @override
  String get exportAsM3u8 => '.m3u8 形式でエクスポート';

  @override
  String get exportCsv => 'CSVをエクスポート';

  @override
  String get exportCurrentPreset => '現在のプリセットをエクスポートする';

  @override
  String get exportEqualizerPreset => 'イコライザーのプリセットをエクスポートする';

  @override
  String exportFailed(Object e) {
    return 'エクスポートに失敗しました：$e';
  }

  @override
  String get exportFormat => 'エクスポート形式';

  @override
  String get exportTxt => 'TXT形式でエクスポート';

  @override
  String exportedPresetTo(Object savePath) {
    return 'プリセットを$savePathにエクスポートしました';
  }

  @override
  String exportedPresetTo2(Object fallbackPath) {
    return 'プリセットを$fallbackPathにエクスポートしました';
  }

  @override
  String exportedSongsTo(Object arg1, Object arg2) {
    return '$arg1 曲を「$arg2」にエクスポートしました。';
  }

  @override
  String get extendedVolume => '音量ブースト';

  @override
  String get externalLabel => '外部';

  @override
  String get externalSongsCannotBeEdited => '外部の楽曲は編集できません。';

  @override
  String get externalSongsCannotBeEdited2 => '外部の楽曲は編集できません';

  @override
  String get extraCovers => '追加カバー';

  @override
  String get failedToActivateFallback => 'フォールバックの有効化に失敗しました';

  @override
  String failedToAddToFavorites(Object arg1) {
    return '「$arg1」をお気に入りに追加できませんでした';
  }

  @override
  String failedToClearCache(Object e) {
    return 'キャッシュのクリアに失敗しました：$e';
  }

  @override
  String get failedToDeactivateFallback => 'フォールバックの無効化に失敗しました';

  @override
  String failedToDownloadAlbumArt(int status) {
    return 'ジャケットのダウンロードに失敗しました（HTTP $status）。';
  }

  @override
  String failedToGetPersistedUris(String? error) {
    return '永続化されたURIの取得に失敗しました：$error';
  }

  @override
  String get failedToImportPresetFile => 'プリセットファイルのインポートに失敗しました。';

  @override
  String failedToOpenAllFilesAccess(Object e) {
    return '「すべてのファイル」のアクセス設定を開くことができませんでした：$e';
  }

  @override
  String failedToOpenBatteryOptimizationSettings(Object e) {
    return 'バッテリーの最適化の設定を開くことができませんでした：$e';
  }

  @override
  String failedToOpenFolderPicker(String? error) {
    return 'フォルダピッカーを開くことができませんでした：$error';
  }

  @override
  String get failedToPersistFolderAccess => 'フォルダへのアクセスが保存できませんでした';

  @override
  String failedToPersistPermission(String? error) {
    return '権限の永続化に失敗しました：$error';
  }

  @override
  String failedToReadBatteryOptimizationStatus(String? error) {
    return 'バッテリーの最適化の状態を読み取れませんでした：$error';
  }

  @override
  String failedToReleasePermission(String? error) {
    return '権限の解放に失敗しました：$error';
  }

  @override
  String failedToRemoveFolder(Object e) {
    return 'フォルダの削除に失敗しました：$e';
  }

  @override
  String failedToRemoveSongs(Object e) {
    return '曲の削除に失敗しました：$e';
  }

  @override
  String failedToRequestBatteryOptimizationBypass(String? error) {
    return 'バッテリーの最適化のバイパス要求に失敗しました：$error';
  }

  @override
  String get failedToSave => '保存に失敗しました';

  @override
  String failedToSaveMetadata(Object e) {
    return 'メタデータの保存に失敗しました：$e';
  }

  @override
  String get failedToSaveMetadata2 => 'メタデータの保存に失敗しました。';

  @override
  String get failedToSaveTheRecapImage => '要約画像をギャラリーに保存できませんでした。';

  @override
  String get failedToSearchAlbumArtOnline => 'オンラインでのジャケットの検索に失敗しました。';

  @override
  String get failedToStartStreaming => 'ストリーミングの開始に失敗しました';

  @override
  String get failedToStopStreaming => 'ストリーミングの停止に失敗しました';

  @override
  String get failedToWritePlaylistFile => 'プレイリストファイルの書き込みに失敗しました';

  @override
  String get failedToWriteTagsToTheFile => 'ファイルへのタグの書き込みに失敗しました。';

  @override
  String get faintHueShiftFromAlbumArt => 'ジャケットとはわずかに色合いが異なります。';

  @override
  String get fallback => 'フォールバック';

  @override
  String get fallbackAudio => '代替音声';

  @override
  String get fallbackAudioActivated => 'フォールバック音声が有効になりました';

  @override
  String get fallbackAudioDeactivated => 'フォールバックオーディオが無効化されました';

  @override
  String get fallbackAudioWillBeUsedIf => 'UAC2デバイスが故障した場合は、代替オーディオが使用されます';

  @override
  String get fastDirectTrackingImmediateResponse => '高速ダイレクトトラッキング — 瞬時の反応';

  @override
  String get fastIndexScrolling => '高速インデックススクロール';

  @override
  String get favoriteAll => 'すべてをお気に入りに追加';

  @override
  String get favoriteRemoval => '「お気に入り」の削除';

  @override
  String get favoriteSongs => 'お気に入りの曲';

  @override
  String get favorites => 'お気に入り';

  @override
  String get serverIntegration => 'サーバー連携';

  @override
  String get syncFavorites => 'お気に入りを同期';

  @override
  String get syncFavoritesSubtitle => 'このサーバーとお気に入りを同期します。既定ではオフです。';

  @override
  String get reportPlayback => '再生を報告';

  @override
  String get reportPlaybackSubtitle => '再生中の曲と視聴履歴をこのサーバーと共有します。既定ではオフです。';

  @override
  String get fullRescan => '完全再スキャン';

  @override
  String get fullRescanSubtitle => 'このサーバーのライブラリ目録を再構築します';

  @override
  String get metadataEnrichment => 'メタデータの補完';

  @override
  String get metadataEnrichmentSubtitle =>
      '一覧取得後にファイルの先頭を限定的に読み取り、タグと音声情報を補完します。既定ではオフです。';

  @override
  String get favoritesYouHaveNotRevisitedLately => '最近見返していないお気に入り';

  @override
  String get feb => '2月';

  @override
  String get feedback => 'フィードバック';

  @override
  String get file => 'ファイル';

  @override
  String get fileInformation => 'ファイル情報';

  @override
  String get fileIsNoLongerAvailable =>
      'このファイルは利用できなくなりました。移動または削除された可能性があります。ライブラリを再スキャンしてから、もう一度お試しください。';

  @override
  String get filePath => 'ファイルパス';

  @override
  String files(Object done, Object total) {
    return '$done / $total ファイル';
  }

  @override
  String files2(int count) {
    return '$count ファイル';
  }

  @override
  String filesChecked(Object arg1) {
    return '$arg1のファイルを確認しました…';
  }

  @override
  String get filter => 'フィルター';

  @override
  String get filterByFormat => '形式で絞り込む';

  @override
  String get filterFilesSizeLimitsAndPlaylist =>
      'ファイルのフィルタリング、サイズ制限、およびプレイリストのインポートオプション';

  @override
  String get filterLogs => 'ログをフィルタリング…';

  @override
  String get filterNonMusicFilesFolders => '音楽以外のファイルとフォルダをフィルタリングする';

  @override
  String get findAndCleanUpDuplicateSongs => '重複している楽曲を検索して整理する';

  @override
  String get findAndRemoveDuplicateSongs => '重複している曲を見つけて削除する';

  @override
  String get findSongsArtistsAlbumsFolders => '曲、アーティスト、アルバム、フォルダなどを検索…';

  @override
  String get fineTuneTheOverallGain => '全体的なゲインを微調整する';

  @override
  String get finishingMetadataEnrichment => 'メタデータの充実処理を完了中…';

  @override
  String finishingMetadataForSongs(int count) {
    return '$count曲のメタデータを完成させています…';
  }

  @override
  String get finishingUp => 'あと少しで終わります…';

  @override
  String get fix => '修正';

  @override
  String get fixMissingMetadata => '欠落しているメタデータの修正';

  @override
  String get fixedBands => '31の固定帯域';

  @override
  String fixedCenterFrequenciesWithADb(Object arg1) {
    return '${arg1}dBの範囲を持つ固定中心周波数。タップして操作してください。';
  }

  @override
  String get flat => 'フラット';

  @override
  String get flatResponse => 'フラットな応答特性';

  @override
  String get flick => 'Flick';

  @override
  String get flickCanAttemptToPreferA =>
      'Flickでは、上記の特定のコーデックを優先するように設定できますが、正常に動作するかどうかは、お使いのデバイス、ヘッドセット、およびAndroidのバージョンによって異なります。コーデックの強制設定には非公開のシステムAPIが使用されるため、ルート化されていないデバイスでは機能しない場合があります。';

  @override
  String get flickCanReceivePlaybackHandoffsFrom =>
      'Flickは、Latch（Mossの別のアプリ）から再生の引き継ぎを受け取ることができます。再生インテントには、楽曲ファイルのパスやメタデータのみが含まれます。個人情報は一切交換されません。この連携は完全にローカルで行われます。';

  @override
  String get flickChecksFlickPlayerSiteFor =>
      'オンラインのときはいつでも、FlickがGitHub Releasesの更新情報を確認します';

  @override
  String get flickIsBuiltAndMaintainedBy =>
      'Flickは、予算ゼロのたった1人によって開発・運営されています。チームも、資金も、広告もありません。';

  @override
  String get flickLogs => 'Flickのログ';

  @override
  String get flickNoLongerHasPermissionToEditThisFile =>
      'Flickには、このファイルを編集する権限がなくなりました。「設定」でそのフォルダを再度追加して編集権限を付与してから、もう一度お試しください。';

  @override
  String get flickPlayer => 'Flick Player';

  @override
  String get flickPlayerDoesNotCollectStore =>
      'Flick Playerはアカウントを必要とせず、個人情報、利用状況の分析データ、クラッシュレポート、広告識別子などを収集することはありません。また、お客様のデータを販売したり、ライブラリや再生履歴を当社のサーバーに送信したりすることもありません。オプションの連携機能では、有効にしたサービスに直接データが送信されます。詳細は以下のセクションをご覧ください。';

  @override
  String get flickPreview => 'Flick プレビュー';

  @override
  String get flickReplay => 'Flickリプレイ';

  @override
  String get flickScansForPlayStoreUpdates =>
      'Flickは、オンラインになっているたびにPlayストアの更新を確認します';

  @override
  String get flickWillAlwaysBeFreeDonations =>
      'Flickは今後もずっと無料です。寄付のおかげで、有料化や定期購読なしにプロジェクトを継続できています。';

  @override
  String get flickWillForceYourChosenCodec =>
      'Flickは、接続時にユーザーが選択したコーデックを強制的に適用します';

  @override
  String get flickplayer => 'FlickPlayer';

  @override
  String get floatingIsland => 'フローティング・アイランド';

  @override
  String get floatingMiniPlayer => 'フローティングミニプレーヤー';

  @override
  String get folder => 'フォルダ';

  @override
  String get folderAccessLostReselect =>
      'フォルダへのアクセスが失われました。アクセスを復元するには、そのフォルダを再度追加してください。';

  @override
  String get folderLimit => 'フォルダの上限';

  @override
  String get folderName => 'フォルダ名';

  @override
  String folderOf(Object current, Object total) {
    return '$total のフォルダ内の $current';
  }

  @override
  String folderOf2(Object current, Object total) {
    return '$total のフォルダ内の $current';
  }

  @override
  String get folderSongCount => 'フォルダ内の曲数';

  @override
  String get folders => 'フォルダ';

  @override
  String folders2(Object arg1) {
    return '$arg1フォルダ';
  }

  @override
  String get foldersScanningAndDuplicates => 'フォルダ、スキャン、および重複ファイル';

  @override
  String get foldersShownPerPage => '1ページあたりのフォルダ表示数';

  @override
  String get fontScale => 'フォントサイズ';

  @override
  String get footerLine => 'フッター行';

  @override
  String get forceDop => 'DoPを優先';

  @override
  String get forceDopAlwaysUseDsdOver => 'DoPを優先 — DSDをPCMキャリアに載せてUSB DACへ送信';

  @override
  String get forcePcm => 'PCMに変換';

  @override
  String get forcePcmAlwaysConvertDsdTo => 'PCMに変換 — 互換性とDSPのために常にDSDをPCMへ変換';

  @override
  String get format => 'フォーマット';

  @override
  String get formatControlsAreDisabledTheEngine =>
      '書式設定の制御は無効になっています。エンジンはデフォルトの書式を使用します。';

  @override
  String get formatStrategy => 'フォーマット方式';

  @override
  String get formatStrategyAndCustomFormatControls =>
      '書式設定戦略とカスタム書式設定コントロールが有効になっています。';

  @override
  String get formatStrategyIsDisabledInBit =>
      'ビットパーフェクト（USB DAC）モードでは、正確なサンプリングレートの整合が必要であるため、フォーマット設定は無効になっています。フォーマット設定を変更するには、ビットパーフェクト（USB DAC）モードを無効にしてください。';

  @override
  String get formatStrategyIsUnavailableBecauseAudio =>
      '「設定」で「オーディオ形式」が無効になっているため、フォーマット戦略は利用できません。';

  @override
  String foundOnline(Object arg1) {
    return 'ネットで「$arg1」を見つけました。';
  }

  @override
  String foundOnlineVariants(Object arg1) {
    return 'Found $arg1 online presets. Pick a variant.';
  }

  @override
  String frPkt(Object arg1) {
    return '$arg1 fr/pkt';
  }

  @override
  String get freeOpenSource => 'フリー＆オープンソース';

  @override
  String get freq => '周波数';

  @override
  String get frequency => '周波数';

  @override
  String get frequencyFocus => '「周波数特集」';

  @override
  String get freshAdditions => '新着情報';

  @override
  String from(Object sourceLabel) {
    return '$sourceLabel より';
  }

  @override
  String get fromSquareCornersToARounded => '角ばった形状から丸みを帯びたバーへ';

  @override
  String get fullBleedAlbumArtWithThe => '最新のシネマティックな雰囲気を醸し出す、フルブリードのジャケット。';

  @override
  String get fullLibrary => 'ライブラリ全体';

  @override
  String get fullLibraryAccess => 'ライブラリの全コンテンツへのアクセス';

  @override
  String get fullPlayer => 'フルプレーヤー';

  @override
  String get fullScan => '全画面スキャン';

  @override
  String get fullSpectrum => 'フルスペクトル';

  @override
  String get fullViewCardSize => 'カードを全画面表示';

  @override
  String get fullViewCardSize2 => 'カードを全画面表示';

  @override
  String get fullscreen => '全画面表示';

  @override
  String get fundingNativeDsdDsfPlaybackDevelopment =>
      'ネイティブDSD/DSF再生機能の開発資金調達 — オーディオファンから強く要望されている機能です。';

  @override
  String get fxOff => 'FXオフ';

  @override
  String get fxOn => 'FXをオンにする';

  @override
  String get gain => 'ゲイン';

  @override
  String get gallery => 'ギャラリー';

  @override
  String get gapAboveNavigation => 'ナビゲーション上部の余白';

  @override
  String get gaplessPlayback => 'ギャップレス再生';

  @override
  String get gaplessViewModeAndAppearance => 'ギャップレス、表示モード、および外観';

  @override
  String gb(Object arg1) {
    return '$arg1 GB';
  }

  @override
  String get generatedFromYourListeningHabitsFavorites =>
      'あなたの聴取履歴、お気に入り、および最近追加した曲に基づいて生成されました。';

  @override
  String get genre => 'ジャンル';

  @override
  String get geometry => '幾何学';

  @override
  String get getTheLatestApkFromFlick =>
      'flick-player.site から最新の APK を入手してください';

  @override
  String get getYourApiCredentials => 'APIの認証情報を取得する';

  @override
  String get github => 'GitHub';

  @override
  String get goToAlbum => 'アルバムへ移動';

  @override
  String get goToArtist => 'アーティストへ移動';

  @override
  String get goodAfternoon => 'こんにちは';

  @override
  String get goodEvening => 'こんばんは';

  @override
  String get goodMorning => 'おはようございます';

  @override
  String get gotIt => '了解しました';

  @override
  String get grantBluetoothAccess => 'Bluetoothへのアクセスを許可する';

  @override
  String get grantedScansReadEveryVolumeDirectly =>
      '確かに、スキャン機能はDSD/DSF/WavPackを含め、すべてのボリュームを直接読み込みます。';

  @override
  String get graphic => 'グラフィック';

  @override
  String get graphicEq => 'グラフィックEQ';

  @override
  String get green => 'グリーン';

  @override
  String get groupingByTitleArtistThisIs =>
      'タイトルとアーティストでグループ分け — これはたいていすぐに終わります。';

  @override
  String get groups => 'グループ';

  @override
  String groupsToRemove(Object arg1, Object arg2) {
    return '$arg1 グループ • $arg2 削除';
  }

  @override
  String groupsToRemove2(Object arg1, Object toRemove) {
    return '$arg1 グループ • $toRemove 削除';
  }

  @override
  String get growsFurtherIfLargerSystemText =>
      'より大きなシステムテキストにスペースが必要な場合は、さらに拡大します';

  @override
  String hAgo(Object arg1) {
    return '$arg1時間前';
  }

  @override
  String get hapticFeedback => 'ハプティックフィードバック';

  @override
  String get hardwareUsbDac => 'ハードウェア（USB DAC）';

  @override
  String get hardwareVolumeIsDetectedButWrites =>
      'ハードウェアボリュームは検出されていますが、ライブダイレクトUSB再生が有効な間は書き込みがブロックされたままになります。';

  @override
  String get hasArtwork => 'イラストがある';

  @override
  String get havingMoreThan4ButtonsMay =>
      'ボタンが4つ以上あると、テキストラベルが圧縮されてしまう可能性があります。以下のボタンの間隔を狭めることを検討してください。';

  @override
  String get heavyRotation => 'ヘビーローテーション';

  @override
  String get held => '開催された';

  @override
  String get help => 'ヘルプ';

  @override
  String get helpManual => 'ヘルプとマニュアル';

  @override
  String get hiResDirect => 'ハイレゾ・ダイレクト';

  @override
  String get hidden => '非表示';

  @override
  String get hideLyrics => '歌詞を非表示にする';

  @override
  String get hideNavigationButtonsAfterBeingIdle =>
      '一定時間操作がないとナビゲーションボタンを非表示にする';

  @override
  String get hidePassword => 'パスワードを非表示にする';

  @override
  String get hideShortStingersRingtonesAndVoice => '短いスティンガー、着信音、音声の断片を非表示にする';

  @override
  String get hideTheFloatingMiniPlayerPill => '浮いているミニプレーヤーの丸いアイコンを非表示にする';

  @override
  String get hideTheIndexRailAfterInactivity => '一定時間操作がない場合は、インデックスレールを非表示にする';

  @override
  String get hideVisualizer => 'ビジュアライザーを非表示にする';

  @override
  String get hideVisualizer2 => 'ビジュアライザーを非表示にする';

  @override
  String get high => '高い';

  @override
  String get high120hz => '高（120Hz）';

  @override
  String get highFrequenciesOnly => '高周波のみ';

  @override
  String get highPass => 'ハイパス';

  @override
  String get highQuality => 'Flickのハイクオリティエンジン';

  @override
  String get highQualityEngine => 'Flickのハイクオリティエンジン';

  @override
  String get highQualityWidelySupported => '高品質で、幅広いサポートが受けられる';

  @override
  String get highResolutionAptx => '高解像度aptX';

  @override
  String get highShelf => 'ハイシェルフ';

  @override
  String get highestBitrateUpTo990Kbps => '最高ビットレート（最大990 kbps）';

  @override
  String get highestQuality => '最高品質';

  @override
  String get historyCleared => '履歴が消去されました';

  @override
  String get holdASongToUnfavorite => '曲を「お気に入り解除」する';

  @override
  String get homeScreenSections => 'ホーム画面のセクション';

  @override
  String get horizontalReach => '水平リーチ';

  @override
  String hourUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '時間',
    );
    return '$_temp0';
  }

  @override
  String get howFarTheArcOpensFrom => '左端からアークがどれだけ開いているか';

  @override
  String get howFarTheArcOpensFromRight => '右端からアークが開く幅';

  @override
  String get howMuchSideCardsShrinkAway => 'サイドカードは中心からどれくらい離れているか';

  @override
  String get howWeHandleYourData => 'お客様のデータの取り扱いについて';

  @override
  String get howWideEachCardSpansAcross => '各カードが画面上でどのくらいの幅を占めるか';

  @override
  String get httpBasicNeedsItRecoverableStored =>
      'このデバイス上で暗号化されています。HTTP Basic 認証に使用されます。';

  @override
  String hz(Object rate) {
    return '${rate}Hz';
  }

  @override
  String hz3(Object hz) {
    return '${hz}Hz';
  }

  @override
  String get hz5 => 'Hz';

  @override
  String hz6(Object arg1) {
    return '${arg1}Hz';
  }

  @override
  String get hzTuning => '432 Hz チューニング';

  @override
  String get iconSize => 'アイコンのサイズ';

  @override
  String identified(int count, Object note) {
    return '$count曲を特定しました$note。';
  }

  @override
  String get identifyAlbum => 'アルバムを特定する';

  @override
  String get identifyAlbum2 => 'アルバムの特定';

  @override
  String get identifyAlbumsWithUnknownArtistOr => 'アーティスト名やタイトルが不明なアルバムを特定する';

  @override
  String get idle => 'アイドル';

  @override
  String get ifYouConnectYourLastFm =>
      'Last.fm を連携すると、アプリはユーザー名、API キー、共有シークレット、セッションキー、および保留中のサインイントークンをセキュアストレージに保存します。Last.fm のパスワードが保存されることは一切ありません。再生データは Last.fm にのみ送信され、当社ではそのデータを受信・処理することはありません。';

  @override
  String get ignoreTracksUnder500Kb => '500 KB未満のトラックは無視する';

  @override
  String get ignoreTracksUnder60Seconds => '60秒未満のトラックは無視する';

  @override
  String get immersive => '没入感のある';

  @override
  String get immersiveFullViewTimer => '没入型フルビュータイマー';

  @override
  String importFailed(Object e) {
    return 'インポートに失敗しました：$e';
  }

  @override
  String get importM3uM3u8 => 'M3U/M3U8のインポート';

  @override
  String get importM3uM3u8Playlists => 'M3U/M3U8プレイリストのインポート';

  @override
  String get importPresetFile => 'プリセットファイルをインポートする';

  @override
  String imported(Object arg1) {
    return 'インポートされた「$arg1」';
  }

  @override
  String get importedArtIsSavedInsideThe =>
      'インポートしたアートワークはアプリ内に保存され、このアルバムのすべての楽曲と同期されます。';

  @override
  String get importedArtIsSavedInsideThe2 =>
      'インポートされたアートワークは、この曲についてのみアプリ内に保存されます。';

  @override
  String get importedPreset => 'インポートされたプリセット';

  @override
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText) {
    return '$arg2の楽曲を含む「$arg1」をインポートしました。$unmatchedText';
  }

  @override
  String get impulseResponse => 'インパルス応答';

  @override
  String get inAppUpdates => 'アプリ内アップデート';

  @override
  String inLabel(Object folder) {
    return '$folder 内';
  }

  @override
  String inYourLibrary(int count) {
    return 'ライブラリ内の$count曲';
  }

  @override
  String get inactive => '非アクティブ';

  @override
  String get incredibleOverAMonthOfDaily => '信じられない――1ヶ月以上も毎日聴き続けてきたなんて。';

  @override
  String get info2 => '情報';

  @override
  String get initializing => '初期化中…';

  @override
  String get inkCardWithTheReplaySignature => '「Replay」のシグネチャーデザインが施されたインクカード';

  @override
  String get inputGain => '入力ゲイン';

  @override
  String get insertIntoTheCurrentQueueFallBackToResults =>
      '現在のキューに挿入し、結果にフォールバックする';

  @override
  String get inst => 'Inst';

  @override
  String get instructions => '手順';

  @override
  String get instrumental => 'インストゥルメンタル';

  @override
  String get integrations => '連携機能';

  @override
  String get interactiveEq => 'インタラクティブEQ';

  @override
  String get interactiveTutorial => 'インタラクティブ・チュートリアル';

  @override
  String get interfaceClaimed => 'インターフェースが主張した';

  @override
  String get interfaceLabel => 'インターフェース';

  @override
  String get invalidToken => '無効なトークン';

  @override
  String isOfflineRetainedSongsStillListed(Object folder) {
    return '$folderはオフラインです — 保存済みの曲は引き続き表示されています';
  }

  @override
  String get isochronousUsb => 'Flickのビットパーフェクトエンジン';

  @override
  String get itemSpacing => '項目の間隔';

  @override
  String items(Object count) {
    return '$count件';
  }

  @override
  String get jan => '1月';

  @override
  String get jellyfin => 'Jellyfin';

  @override
  String get jellyfinEmby => 'Jellyfin · Emby';

  @override
  String get jul => '7月';

  @override
  String get jumpBackIn => '再び飛び込む';

  @override
  String get jumpToTheFlickListingAnd => '「Flick」のリストページに移動し、そこから更新してください';

  @override
  String get jun => 'ジュン';

  @override
  String get justAudioExoplayer => '標準（just_audio）';

  @override
  String get justAudioExoplayerDefault => '標準（just_audio、デフォルト）';

  @override
  String get justNow => 'ついさっき';

  @override
  String get karaokeEffect => 'カラオケ効果';

  @override
  String get karaokePreview => 'カラオケのプレビュー';

  @override
  String kb(Object arg1) {
    return '${arg1}KB';
  }

  @override
  String get keepAll => 'すべてを保持する';

  @override
  String get keepEditing => '編集を続ける';

  @override
  String get keepItGoingOpenTomorrowTo => 'このまま続けてください。明日も開いて、さらに1日分追加しましょう。';

  @override
  String get keepListeningWithFlick => 'Flickで引き続きお聴きください';

  @override
  String get keepMiniPlayerAndNavVisible => 'ミニプレーヤーとナビゲーションを常に表示する';

  @override
  String get keepPlaybackPausedWhenADevice => 'デバイスが再接続した際、再生を一時停止したままにする';

  @override
  String get keepPlayingOnQuit => '「終了」後もプレイを続ける';

  @override
  String get keepRelativeLevelsInsideEachAlbum => '各アルバム内の相対的な音量を維持する';

  @override
  String get keepTheSessionMovingOrHead =>
      'セッションをスムーズに進めるか、すぐにプレーヤーの画面に戻ってください。';

  @override
  String get keepYourReplay => 'リプレイは手元に残しておいてください。';

  @override
  String keeping(Object type, Object br) {
    return '保存 • $type • $br';
  }

  @override
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount) {
    return '$keptCountを$arg1の近くに配置し、$removeCountを削除する';
  }

  @override
  String get keepingThisVersion => 'このバージョンを維持する';

  @override
  String get keepsBitPerfectAudioAliveIn => 'バックグラウンドでビットパーフェクトなオーディオを再生し続けます';

  @override
  String get keepsSoftwareVolumeAndDspActive =>
      'DAPの共有パス上で、ソフトウェアボリュームとDSPをアクティブな状態に保ちます。';

  @override
  String get keptInSecureStorageToRe =>
      'トークンの有効期限が切れた際に再サインインできるよう、安全な保管場所に保管されています';

  @override
  String keptWillBeRemoved(Object keptCount, Object removeCount) {
    return '$keptCountは残ります • $removeCountは削除されます';
  }

  @override
  String khz(Object arg1) {
    return '${arg1}kHz';
  }

  @override
  String khz2(Object arg1) {
    return '${arg1}kHz';
  }

  @override
  String khzBit(Object arg1, Object arg2) {
    return '${arg1}kHz／$arg2ビット';
  }

  @override
  String khzBit2(Object arg1, Object arg2) {
    return '${arg1}kHz／$arg2ビット';
  }

  @override
  String khzBitCh(Object arg1, Object arg2, Object arg3) {
    return '${arg1}kHz / $arg2ビット / ${arg3}ch';
  }

  @override
  String get koFi => 'Ko-fi';

  @override
  String get label => 'ラベル';

  @override
  String get labelOrganization => 'レーベル／団体';

  @override
  String get landscape => '風景';

  @override
  String get landscapeLayoutReset => '景観レイアウトのリセット';

  @override
  String get language => '言語';

  @override
  String get languageSectionDescription => 'アプリ全体で使用する言語を選択してください。';

  @override
  String get languageSystemDefault => 'システムのデフォルト設定';

  @override
  String get languageChoose => '言語を選択してください';

  @override
  String get languageAvailable => '利用可能な言語';

  @override
  String get languageSearchHint => '検索言語';

  @override
  String get languageNoMatches => '該当する言語が見つかりませんでした';

  @override
  String get languageSaveFailed => '言語設定を保存できませんでした。もう一度お試しください。';

  @override
  String languageSystemDefaultDescription(String language) {
    return 'お使いのデバイスの言語に合わせて表示されます：$language';
  }

  @override
  String get lastFm => 'Last.fm';

  @override
  String get lastFmConfiguration => 'Last.fm の設定';

  @override
  String get lastFmConnected => 'Last.fm 連携';

  @override
  String get lastFmConnected2 => 'Last.fmと連携しました！';

  @override
  String get lastFmListenbrainzScrobbling => 'Last.fm および ListenBrainz のスクロブ機能';

  @override
  String get lastFmScrobbling => 'Last.fmのスクロブ機能';

  @override
  String get lastPick => '最後の指名';

  @override
  String get lastUpdated => '最終更新日';

  @override
  String get lastWeek => '先週';

  @override
  String get lateNightSessions => '深夜のセッション';

  @override
  String get latestArrivalsFromYourLibrary => 'ライブラリの新着';

  @override
  String get latestUpdate => '最新情報';

  @override
  String get layered => 'レイヤード';

  @override
  String get layoutMode => 'レイアウトモード';

  @override
  String get layoutModeSizingAndQuickActions => 'レイアウトモード、サイズ調整、クイックアクション';

  @override
  String get layoutPreviewSongTitle => 'Midnight City';

  @override
  String get ldac330Kbps => 'LDAC 330 kbps';

  @override
  String get ldac660Kbps => 'LDAC 660 kbps';

  @override
  String get ldac990Kbps => 'LDAC 990 kbps';

  @override
  String get ldacAdaptive => 'LDACアダプティブ';

  @override
  String get ldacBitsPerSample => 'LDACの1サンプルあたりのビット数';

  @override
  String get leLsbLittleEndianSubslotLsb => 'LE-LSB — リトルエンディアン・サブスロット、LSB 先頭';

  @override
  String get leMsbLittleEndianSubslotMsb => 'LE-MSB — リトルエンディアン・サブスロット、MSB 先頭';

  @override
  String get leaveEmptyToKeepTheCurrent => '現在の認証情報を維持するには、空のままにしてください';

  @override
  String get left => '左';

  @override
  String get leftBottom => '左（下）';

  @override
  String get leftBottomButton => '左（下）のボタン';

  @override
  String get leftTop => '左（上）';

  @override
  String get leftTopButton => '左（上）のボタン';

  @override
  String get length => '長さ：';

  @override
  String get lengthOfTheOverlap => 'オーバーラップの長さ';

  @override
  String lengthS(Object arg1) {
    return '長さ $arg1秒';
  }

  @override
  String get letAndroidChooseTheBestCodec => 'Androidに最適なコーデックを選ばせる';

  @override
  String get letAndroidChooseTheOutputDevice => 'Androidに出力デバイスの選択を任せる';

  @override
  String get letAndroidNegotiateTheCodecAutomatically =>
      'Androidにコーデックを自動的に選択させる';

  @override
  String get letOboePickTheBestApi =>
      'Oboeに最適なAPIを選ばせる。まずAAudioを優先し、それが不可能な場合はOpenSL ESに切り替える。';

  @override
  String get letTheSystemDecideBestBattery => 'システムに任せる — バッテリー駆動時間を最大限に延ばす';

  @override
  String get letsFlickScanYourEntireLibrary =>
      'Lets Flick を使えば、一部のデバイスではシステムのメディアインデックスから非表示にされている DSD/DSF/WavPack ファイルを含め、ライブラリ全体を直接スキャンできます。';

  @override
  String get level => 'レベル';

  @override
  String get libraryEmptied => 'ライブラリが空になりました';

  @override
  String get libraryGlanceCard => 'ライブラリの概要カード';

  @override
  String get libraryLabel => 'ライブラリ';

  @override
  String get licenses => 'ライセンス';

  @override
  String get light => '光';

  @override
  String likedSongs(Object arg1) {
    return '$arg1 お気に入りの曲';
  }

  @override
  String get likedSongsLiveHere => 'ライブで気に入った曲はここにあります';

  @override
  String get likesAndReplaysBlendedTogether => '「いいね」と「再生」が融合した';

  @override
  String get limit => '上限';

  @override
  String get limitPositiveGainSoTheLevel => 'レベルがフルスケールを超えないように、正のゲインを制限する';

  @override
  String get limiter => 'リミッター';

  @override
  String get limiterOff => 'リミッターオフ';

  @override
  String get limiterOn => 'リミッターオン';

  @override
  String get line => '行';

  @override
  String lineOf(Object arg1, Object arg2) {
    return '$arg2の$arg1行';
  }

  @override
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  ) {
    return '$arg1行目の$arg2  ·  $captured/$segmentCount語';
  }

  @override
  String get lineThickness => '線の太さ';

  @override
  String get lineThicknessDescription => '進行状況ラインの太さを調整します。';

  @override
  String get linear => '線形';

  @override
  String get lines => '行';

  @override
  String lines2(Object arg1) {
    return '$arg1行';
  }

  @override
  String get linkReady => 'リンクの準備完了';

  @override
  String linkedToThisSong(Object arg1) {
    return 'この曲に「$arg1」をリンクしました。';
  }

  @override
  String get list => '一覧';

  @override
  String get listAvailableLocalAudioOutputDevices =>
      '利用可能なローカルのオーディオ出力デバイスを一覧表示する';

  @override
  String get listenbrainz => 'ListenBrainz';

  @override
  String get listenbrainzConnected => 'ListenBrainz 連携';

  @override
  String get listenbrainzConnected2 => 'ListenBrainzと連携しました！';

  @override
  String get listeningHours => '相談受付時間';

  @override
  String listeningToByOnFlick(Object arg1, Object arg2) {
    return 'Flickで$arg2が投稿した$arg1を聴いています';
  }

  @override
  String get littleEndianSubslotLsbFirstBits => 'リトルエンディアンのサブスロット、LSB優先のビット';

  @override
  String get littleEndianSubslotMsbFirstBits => 'リトルエンディアンのサブスロット、MSBファーストのビット';

  @override
  String get livePreview => 'ライブプレビュー';

  @override
  String get livingOrnament => '生きた装飾品';

  @override
  String get loadAJsonOrTxtPreset => 'JSONまたはTXTのプリセットを読み込む';

  @override
  String get loadAnImpulseResponseForRoom =>
      'ルームリバーブ、クロスフィード、キャビネット、または補正用のインパルス応答を読み込みます。';

  @override
  String get loadIr => 'IRを読み込む';

  @override
  String loadedIr(Object displayName) {
    return 'IRを読み込みました：$displayName';
  }

  @override
  String get loadingArtwork => 'アートワークを読み込み中';

  @override
  String get loadingArtwork2 => 'アートワークを読み込み中…';

  @override
  String get loadingFavoritesRecentSessionsGenerated =>
      'お気に入り、最近のセッション、自動生成されたミックス、およびプレイリストを読み込んでいます。';

  @override
  String get loadingPatchNotes => 'パッチノートを読み込み中...';

  @override
  String get loadingReplay => 'リプレイを読み込み中';

  @override
  String get loadingSession => 'セッションを読み込み中...';

  @override
  String get localData => 'ローカルデータ';

  @override
  String get locked => 'ロック中';

  @override
  String get logFrequencyControl => '対数周波数制御';

  @override
  String get logs => 'ログ';

  @override
  String get logsCopied => 'ログがコピーされました';

  @override
  String get longPress => '長押し';

  @override
  String get longSongTitles => '長い曲名';

  @override
  String get look => '見て';

  @override
  String get lookingForTheLatestFlickRelease => '今すぐ最新のFlickのリリースを探しています';

  @override
  String get lookingForTheLatestPlayStore => '今すぐPlayストアの最新アップデートを探しています';

  @override
  String get lossless => ' ロスレス';

  @override
  String get losslessQualityPreservedDuringConversion => '変換時にもロスレス品質が維持されます';

  @override
  String get low => '低';

  @override
  String get lowAndHighFrequenciesScoopedMids => '低音と高音、中音域を削った';

  @override
  String get lowFrequenciesOnly => '低周波のみ';

  @override
  String get lowLatencyGoodQuality => '低遅延、高品質';

  @override
  String get lowLatencyMode => '低遅延モード';

  @override
  String get lowPass => 'ローパス';

  @override
  String get lowShelf => '低い棚';

  @override
  String get lrclib => 'LRCLib';

  @override
  String get lyricsPlus => 'LyricsPlus';

  @override
  String get searchingOtherLyricsSources => 'ほかのソースを検索中…';

  @override
  String get lyric => '歌詞';

  @override
  String get lyrics => '歌詞';

  @override
  String get lyricsPreview => '歌詞のプレビュー';

  @override
  String lyricsSavedFromSource(String source) {
    return '$source から歌詞を保存しました。';
  }

  @override
  String lyricsSourceUnavailable(String source) {
    return '$source にアクセスできませんでした。もう一度試すか、別のソースを選択してください。';
  }

  @override
  String lyricsSourceRateLimited(String source) {
    return '$source によりレート制限されています。後でもう一度試すか、別のソースを選択してください。';
  }

  @override
  String get betterLyrics => 'Better Lyrics';

  @override
  String get kugou => 'KuGou';

  @override
  String get qqMusic => 'QQ Music';

  @override
  String get betterLyricsKeyRequired =>
      'このトラックは Better Lyrics にキャッシュされておらず、API キーが必要です。別のソースを試してください。';

  @override
  String get lyricsExported => '歌詞が保存されました。';

  @override
  String get lyricsEmbedded => 'オーディオファイルに歌詞が埋め込まれています。';

  @override
  String get lyricsEmbeddedButCouldNotVerify =>
      '歌詞は埋め込まれていますが、その内容は確認できませんでした。';

  @override
  String get couldNotEmbedLyrics => 'このファイルには歌詞を埋め込むことができませんでした。';

  @override
  String get thisSongCannotStoreEmbeddedLyrics =>
      'この曲には歌詞を埋め込むことはできません。代わりに.lrcファイルを保存してください。';

  @override
  String get embedLyrics => '歌詞を埋め込む';

  @override
  String get embedTimingsWarning =>
      'このファイル形式では、歌詞のタイムスタンプを保持することはできません。代わりに、タイミング情報を含まないプレーンな歌詞を埋め込んでみてはいかがでしょうか？';

  @override
  String get embedWithoutTimings => 'タイミング情報を含めずに埋め込む';

  @override
  String get saveLyricsFile => '歌詞ファイルを保存';

  @override
  String get tryAnotherSource => '別の情報源を試してみてください';

  @override
  String get romanizeLyrics => '歌詞のローマ字表記';

  @override
  String get showRomanizationUnderKoreanAnd => '韓国語、日本語、中国語の歌詞の下にローマ字表記を表示する。';

  @override
  String get lyricsSavingBehavior => '歌詞の保存に関する動作';

  @override
  String get lyricsSyncHelp => '歌詞同期のヘルプ';

  @override
  String get lyricsSyncStudio => 'Lyrics Sync Studio';

  @override
  String get lyricsText => '歌詞';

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
    return '$arg1分前';
  }

  @override
  String get madeForYou => 'あなたへのおすすめ';

  @override
  String get makeup => 'メイク';

  @override
  String get manual => 'マニュアル';

  @override
  String get manualOrder => '手動注文';

  @override
  String get manualQueue => '手動キュー';

  @override
  String get manufacturer => '製造元';

  @override
  String get mar => '3月';

  @override
  String get masterBypassed => 'マスターがバイパスされた';

  @override
  String get matchAudioFilename => 'オーディオファイル名の一致';

  @override
  String matchByArtistAlbumAndTrack(int count) {
    return 'アーティスト、アルバム、トラック長で$countファイルを照合';
  }

  @override
  String get matchEqToYourHeadphoneModel => 'お使いのヘッドホンモデルに合わせてEQを調整してください';

  @override
  String get matchNavigation => '試合のナビゲーション';

  @override
  String get matches => '試合';

  @override
  String maxB(Object arg1) {
    return 'Max $arg1 B';
  }

  @override
  String get maximumAudioQuality => '最高の音質';

  @override
  String get maximumSmoothnessUsesMoreBattery => '操作感がスムーズになりますが、消費電力が増加します。';

  @override
  String get may => '5月';

  @override
  String get may42026 => '2026年12月4日';

  @override
  String get mayStopInTheBackgroundOn => '一部のデバイスでは、バックグラウンドで停止する場合があります';

  @override
  String mb(Object arg1) {
    return '${arg1}MB';
  }

  @override
  String get media => 'メディア';

  @override
  String get medium => '中';

  @override
  String get menu => 'メニュー';

  @override
  String get metadata => 'メタデータ';

  @override
  String get multiArtistSupport => '複数アーティスト対応';

  @override
  String get artistGrouping => 'アーティストのグループ化';

  @override
  String get recognizeMultipleArtists => '複数のアーティストを認識';

  @override
  String get recognizeMultipleArtistsSubtitle =>
      'コラボレーションをクレジットされた各アーティストの下にグループ化します。ファイルとタグは変更されません。';

  @override
  String get artistSeparators => 'アーティスト区切り文字';

  @override
  String get artistSeparatorsSubtitle => '1 つのクレジットを複数のアーティストに分割する区切り文字を選択します。';

  @override
  String get separatorSemicolon => 'セミコロン（;）';

  @override
  String get separatorComma => 'カンマ（,）';

  @override
  String get separatorFeaturing => 'Featuring（feat. / ft.）';

  @override
  String get separatorAmpersand => 'アンパサンド（&）';

  @override
  String get separatorSlash => 'スラッシュ（/）';

  @override
  String get separatorPlus => 'プラス（+）';

  @override
  String get customSeparators => 'カスタム区切り文字';

  @override
  String get customSeparatorsSubtitle => '追加の区切り文字（1 行に 1 つ）。';

  @override
  String get addCustomSeparator => 'カスタム区切り文字を追加';

  @override
  String get customSeparatorHint => '区切り文字を入力';

  @override
  String get noCustomSeparators => 'カスタム区切り文字はありません';

  @override
  String get artistNameExceptions => 'アーティスト名の例外';

  @override
  String get artistNameExceptionsSubtitle => '区切り文字を含んでいても 1 つの名前として扱うアーティスト名。';

  @override
  String get addArtistNameException => 'アーティスト名を追加';

  @override
  String get artistNameExceptionHint => '例：Tyler, The Creator';

  @override
  String get noArtistNameExceptions => '例外はありません';

  @override
  String get multiArtistLibraryOnly =>
      'これらの設定は Flick がライブラリをグループ化する方法だけを変更します。オーディオファイルは変更されません。';

  @override
  String get resetMultiArtistSettings => 'デフォルトにリセット';

  @override
  String get resetMultiArtistSettingsSubtitle =>
      'セミコロンによるグループ化を復元し、カスタム区切り文字と例外をクリアします。';

  @override
  String get resetMultiArtistSettingsMessage =>
      'これはアーティストのグループ化設定だけをリセットします。ライブラリとオーディオファイルは変更されません。';

  @override
  String get metropolitan => 'メトロポリタン';

  @override
  String mhz(Object arg1) {
    return '${arg1}MHz';
  }

  @override
  String get mid => '中';

  @override
  String get midFrequenciesOnly => '中音域のみ';

  @override
  String get midnightCityDreams => 'ミッドナイト・シティ・ドリームズ';

  @override
  String get midnightDreams => '真夜中の夢';

  @override
  String get milestone => 'マイルストーン';

  @override
  String get milestones => '主な節目';

  @override
  String min(Object arg1) {
    return '$arg1分';
  }

  @override
  String get miniPlayer => 'ミニプレーヤー';

  @override
  String get miniPlayerAppearance => 'ミニプレーヤーの外観';

  @override
  String get miniPlayerDefaultsRestored => 'ミニプレーヤーのデフォルト設定が復元されました';

  @override
  String get miniPlayerHeight => 'ミニプレーヤーの高さ';

  @override
  String get miniPlayerLayout => 'ミニプレーヤーのレイアウト';

  @override
  String get minimal => 'ミニマル';

  @override
  String get minimize => '最小化';

  @override
  String get minimserverServiioKodi => 'MinimServer · Serviio · Kodi';

  @override
  String get mirrored => 'ミラーリングされた';

  @override
  String get mitLicenseCopyrightC2026Flick =>
      '\nMITライセンス\n\nCopyright (c) 2026 Flick Player Contributors\n\n本ソフトウェアおよび関連するドキュメントファイル（以下「本ソフトウェア」という）の\nコピーを入手した者に対し、本ソフトウェアを制限なく取り扱うことを、\n無償で許可する。これには、本ソフトウェアの\n使用、複製、改変、統合、公表、頒布、サブライセンス、および／または\n、および本ソフトウェアの提供を受けた者がこれらを行うことを許可する権利を含みますが、これらに限定されません。ただし、以下の条件に従うものとします：\n\n本ソフトウェアのすべてのコピーまたはその実質的な部分には、上記の著作権表示および本許諾表示を含めなければなりません。\n\n本ソフトウェアは「現状有姿」で提供され、明示的または\n黙示的を問わず、商品性、\n特定目的への適合性、および非侵害性を含みますが、これらに限定されません。いかなる場合においても、\n著作者または著作権者は、本ソフトウェア、その使用、またはその他の取引に起因し、\nこれに関連して生じる、契約、不法行為、その他のいかなる請求、損害、またはその他の\n責任について、いかなる場合においても責任を負いません。\n本ソフトウェア、または本ソフトウェアの使用もしくはその他の取り扱いから、\n生じ、またはこれに関連して生じたものであるか否かを問わず、契約上の請求、不法行為、その他いかなる請求原因に基づくものであっても同様とします。\n';

  @override
  String get mix => 'ミックス';

  @override
  String mix2(Object arg1) {
    return 'ミックス $arg1';
  }

  @override
  String get mixer => 'ミキサー';

  @override
  String get mixerManagement => 'ミキサーの管理';

  @override
  String moAgo(Object arg1) {
    return '$arg1ヶ月前';
  }

  @override
  String get mod => 'Mod';

  @override
  String get moderate => '中程度';

  @override
  String get mono => 'モノ';

  @override
  String get monthly => '月';

  @override
  String get more => 'もっと見る';

  @override
  String more2(Object arg1, Object arg2) {
    return '$arg1 + $arg2 ほか';
  }

  @override
  String get moreActions => 'その他';

  @override
  String get moreArtists => 'その他のアーティスト';

  @override
  String get moreArtists2 => 'その他のアーティスト';

  @override
  String get moreExportOptions => 'その他のエクスポートオプション';

  @override
  String moreFrom(Object arg1) {
    return '$arg1のその他の記事';
  }

  @override
  String get moreFromArtist => 'このアーティストのその他の作品';

  @override
  String get moreFromArtist2 => 'このアーティストのその他の作品';

  @override
  String moreTo(Object arg1, Object arg2) {
    return '$arg1 続きは $arg2';
  }

  @override
  String moreToUnlock(Object remaining, Object unit) {
    return '$remaining さらに $unit を解除するには。';
  }

  @override
  String get mossEcosystem => 'コケの生態系';

  @override
  String get mostDlnaServersNeedNoPassword => 'ほとんどのDLNAサーバーはパスワードを必要としません';

  @override
  String get mostPlayed => '最も再生された';

  @override
  String mostReplayed(Object arg1) {
    return '再生回数トップ · $arg1';
  }

  @override
  String get motionArtInBitPerfect => 'ビットパーフェクトにおけるモーションアート';

  @override
  String get motionArtIsReplacedWhileBit =>
      'ビットパーフェクト出力が有効な間は、モーションアートが置き換えられます';

  @override
  String get motionArtPlaysDuringBitPerfect =>
      'ビットパーフェクトオーディオの再生中にモーションアートが表示されます（一部のDAPでは再生が中断される場合があります）';

  @override
  String get motionArtRefreshed => 'モーションアートの新たな展開';

  @override
  String get moveEveryStampedLyricForwardOr =>
      'スタンプが押された歌詞をすべてまとめて前または後ろに移動します。';

  @override
  String get movement => '動き';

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
  String get multiFilterBands => 'マルチフィルターバンド';

  @override
  String musicFolders(Object arg1) {
    return '$arg1 音楽フォルダ';
  }

  @override
  String get mute => 'ミュート';

  @override
  String my(Object arg1) {
    return '私の$arg1';
  }

  @override
  String nDb(Object arg1, Object arg2) {
    return '$arg1％\n$arg2 dB';
  }

  @override
  String get nameAZ => '名前（A～Z）';

  @override
  String narrow(Object amount) {
    return '$amount 幅を狭くする';
  }

  @override
  String get nativeDsd => 'ネイティブDSD';

  @override
  String get nativeDsdExperimental => 'ネイティブDSDを優先';

  @override
  String get nativeDsdExperimentalMayBeBuggy =>
      'ネイティブDSDを優先 — 対応DACへ生DSDを送信。利用できない場合はDoPまたはPCMへフォールバック';

  @override
  String get nativeFlickPresetFormat => 'Native Flickのプリセット形式';

  @override
  String get naturalEqualizerFeelResponsiveYetSmooth =>
      '自然なイコライザーの感触 — レスポンスが良く、かつ滑らか';

  @override
  String get natureAmbient => 'ネイチャー・アンビエント';

  @override
  String get navidromeAirsonicGonic => 'ナヴィドローム · エアソニック · ゴニック';

  @override
  String get navigationAppearance => 'ナビゲーションの表示';

  @override
  String get navigationBar => 'ナビゲーションバー';

  @override
  String get navigationDefaultsRestored => 'ナビゲーションのデフォルト設定が復元されました';

  @override
  String get needsMetadata => 'メタデータが必要です';

  @override
  String negotiated(Object arg1) {
    return '交渉済み：$arg1';
  }

  @override
  String get neonLimeWithSignalOrangeReplay =>
      'ネオンライムに、シグナルオレンジの「Replay」のアクセント';

  @override
  String get neonNights => 'ネオン・ナイツ';

  @override
  String get neonPulse => 'ネオン・パルス';

  @override
  String get neonSkyline => 'ネオンのスカイライン';

  @override
  String get network => 'ネットワーク';

  @override
  String get networkSources => 'ネットワークソース';

  @override
  String neutral(Object amount) {
    return '$amount中立';
  }

  @override
  String get neverSynced => '一度も同期されていません';

  @override
  String get newLabel => '新着';

  @override
  String get next => '次へ';

  @override
  String get nextSong => '次の曲';

  @override
  String get nextSong2 => '次の曲';

  @override
  String nextToGo(Object arg1, Object remaining, Object unit) {
    return '次：$arg1 — $remaining $unit まで';
  }

  @override
  String get nextcloudOwncloudSabredav => 'Nextcloud · ownCloud · SabreDAV';

  @override
  String get night => '夜';

  @override
  String get no => 'いいえ';

  @override
  String get noAchievementsYetKeepListening => 'まだ実績はありません — 引き続き聴き続けてください';

  @override
  String get noAlbumDataYet => 'アルバム情報はまだありません';

  @override
  String get noAlbumsFound => 'アルバムが見つかりませんでした';

  @override
  String get noAppleMusicReleaseFoundTry =>
      'Apple Musicでの配信が見つかりませんでした。アーティスト名またはアルバム名を編集して、もう一度検索してみてください。';

  @override
  String get noArtistsFound => 'アーティストが見つかりませんでした';

  @override
  String noArtistsMatch(Object _searchQuery) {
    return '「$_searchQuery」に一致するアーティストはいません';
  }

  @override
  String get noAudioWasFoundIfThis =>
      '音声ファイルが見つかりませんでした。このフォルダに音楽ファイルが含まれている場合、.nomedia ファイルによって隠されているか、Android がまだインデックスを作成していない可能性があります。詳細スキャンを有効にするか、.nomedia ファイルを削除して再スキャンしてみてください。';

  @override
  String get noCastingDevicesFoundMakeSure =>
      'キャスト可能なデバイスが見つかりませんでした。お使いのスマートフォンと受信機が同じネットワークに接続されていることを確認してください。';

  @override
  String get noCategoriesSelected => 'カテゴリが選択されていません';

  @override
  String get noChangelogNotesForThisVersion => 'このバージョンに関する変更履歴はまだありません。';

  @override
  String get noCustomAlbumArtIsSet => 'まだカスタムジャケットは設定されていません。';

  @override
  String get noCustomPresetsYet => 'まだカスタムプリセットはありません。';

  @override
  String get noDuplicatesFound => '重複は見つかりませんでした';

  @override
  String get noFavoritesYet => 'まだお気に入りは登録されていません';

  @override
  String get noFeaturedTrackYet => 'まだ注目のトラックはありません';

  @override
  String get noFiltersFoundInPresetFile => 'プリセットファイルにフィルターが見つかりませんでした。';

  @override
  String get noFoldersAdded => 'フォルダは追加されませんでした';

  @override
  String get noHistoryYet => 'まだ履歴がありません';

  @override
  String get noInternetConnectionPleaseCheckYour =>
      'インターネットに接続されていません。ネットワーク設定を確認してから、もう一度お試しください。';

  @override
  String get noLibraryFilesForThisAlbum => 'このアルバムに関連するライブラリファイルは見つかりませんでした。';

  @override
  String get noLogsYet => 'まだログはありません。';

  @override
  String get noLyricsFoundOnlineForThis => 'この曲の歌詞はオンラインで見つかりませんでした。';

  @override
  String get noLyricsYet => '歌詞がありません';

  @override
  String get noMatchFound => '該当する結果が見つかりませんでした';

  @override
  String get noMatches => '一致する結果はありません。';

  @override
  String noMatchesFor(Object _query) {
    return '「$_query」に一致する項目はありません';
  }

  @override
  String get noMatchesFound => '一致する結果が見つかりませんでした';

  @override
  String get noMatchesTryFewerWordsOr =>
      '一致する結果はありません。検索語を減らすか、オンラインで検索してみてください。';

  @override
  String get noMusicYet => 'まだ音楽はありません';

  @override
  String get noNewAdditionsYet => 'まだ新しい追加はありません';

  @override
  String get noNewUpdateFound => '新しい更新情報は見つかりませんでした。';

  @override
  String get noOnlineArtworkFound => 'オンライン上のアートワークが見つかりませんでした';

  @override
  String get noOutputDevicesAvailable => '利用可能な出力デバイスがありません。';

  @override
  String get noPatchNotesAvailableYet => 'パッチノートはまだ公開されていません。';

  @override
  String get noPlaybackYet => 'まだ再生されていません';

  @override
  String get noPlaylistsYet => 'まだプレイリストはありません';

  @override
  String get noPlaylistsYet2 => 'プレイリストはまだありません';

  @override
  String get noPlaylistsYetNcreateOneIn =>
      'まだプレイリストはありません。\n「プレイリスト」タブで作成してください。';

  @override
  String get noRankingDataYet => 'まだランキングデータはありません';

  @override
  String noResultsFor(Object query) {
    return '「$query」の検索結果はありません';
  }

  @override
  String noResultsFoundFor(Object query) {
    return '「$query」の検索結果は見つかりませんでした。';
  }

  @override
  String get noRipData => 'リッピングデータなし';

  @override
  String get noScanResultsYet => 'まだスキャン結果はありません';

  @override
  String get noServerPlaylistsFound => 'サーバーのプレイリストが見つかりませんでした';

  @override
  String get noServersConnected => '接続されているサーバーはありません';

  @override
  String get noSongsFound => '曲が見つかりませんでした';

  @override
  String get noSongsInThisPlaylist => 'このプレイリストには曲がありません';

  @override
  String get noUpcomingQueueItemsYet => 'まだ予定されているキュー項目はありません。';

  @override
  String get noUpdateAvailable => 'アップデートはありません';

  @override
  String get noUrbData => 'URBデータなし';

  @override
  String get noUsbAudioDevicesFound => 'USBオーディオデバイスが見つかりません';

  @override
  String get noWordTimingYetAutoFill =>
      '単語の配置はまだ決まっていません。自動入力機能では、まず単語を均等に配置します。あるいは、「Word Sync」モードで単語を取り込むこともできます。';

  @override
  String get nocturnal => '夜行性';

  @override
  String get none => 'なし';

  @override
  String get normalizeEachTrackToMatchLoudness => '各トラックのラウドネスが一致するようにノーマライズする';

  @override
  String get notAnAlacFile => 'ALACファイルではありません';

  @override
  String get notAvailableInBitPerfectMode => 'ビットパーフェクトモードでは利用できません';

  @override
  String get notGrantedEnableSoScansCover =>
      '許可されません — システムインデックスがスキップする可能性のある DSD/DSF/WavPack ファイルもスキャン対象に含めるように設定してください';

  @override
  String get notHeld => '開催されなかった';

  @override
  String get notRecommendedForNormalUsageDsd =>
      '通常の使用にはお勧めできません。DSD再生は不安定であり、音声の乱れが生じる可能性があります。';

  @override
  String get notRegistered => '未登録';

  @override
  String get notSet => '未設定';

  @override
  String get notStampedYet => 'まだスタンプが押されていません';

  @override
  String get notVerified => '未確認';

  @override
  String get notch => 'ノッチ';

  @override
  String get notchDepth => 'ノッチの深さ';

  @override
  String get noticeableTintingFromAlbumArt => 'アルバムジャケットによる色かぶりが見られる。';

  @override
  String get nov => '11月';

  @override
  String get now => 'さて';

  @override
  String get nowPlaying => '再生中';

  @override
  String get nowPlaying2 => '再生中';

  @override
  String get numberOnArt => 'アートにまつわる数字';

  @override
  String get oceanWaves => '海の波';

  @override
  String get oct => '10月';

  @override
  String get off => 'オフ';

  @override
  String get offCropsToFillTheSquare => '余白を埋めるように作品が配置され、画面いっぱいに作品が広がっている';

  @override
  String get offline => 'オフライン';

  @override
  String get onAndroidTheStandardJustAudio =>
      'Androidでは、標準（just_audio）が、対応デバイスでEQ、ダイナミクス、バランス、空間エフェクトのネイティブ相当処理を適用するようになりました。Flickのハイクオリティエンジンは引き続きこれらのコントロールの最も正確な結果を提供するため、Androidでの結果の一部は近似値となります。';

  @override
  String get onRepeat => 'リピート再生';

  @override
  String get onboardingBrowseBody =>
      'タブをスワイプして、\n曲、アーティスト、アルバム、\nプレイリストを閲覧しましょう。コレクション全体を\n並べ替えたり検索したりできます。';

  @override
  String get onboardingBrowseTitle => '閲覧\nお手持ちの音楽';

  @override
  String get onboardingLibraryBody =>
      '音楽を保存する場所を選んでください。\nFlickはそのフォルダ内をスキャンして、\nMP3、FLAC、AAC、WAVなどのファイルを検出します。\nこの操作は後で実行することも可能です。';

  @override
  String get onboardingLibraryTitle => '自分だけの\nライブラリを作ろう';

  @override
  String get onboardingPlaybackBody =>
      '任意の曲をタップすると、\n波形シークバー、\nイコライザー、歌詞、そして\nジャケットのビジュアルが\n表示されるフルプレーヤーが起動します。';

  @override
  String get onboardingPlaybackTitle => 'リッチ\n再生';

  @override
  String get onboardingReadyBody =>
      '操作方法を簡単に確認するか、\n自分のペースで探検してみてください。\n自動的に再生されるものはありません。';

  @override
  String get onboardingReadyTitle => 'ご都合が\nよろしければ';

  @override
  String get onboardingWelcomeBody =>
      'ローカルライブラリ用に開発された、\n美しく高速な音楽プレーヤー。\n広告なし。追跡なし。音楽だけ。';

  @override
  String get onboardingWelcomeTitle => 'ようこそ\nFlick Playerへ';

  @override
  String get onlineArtistAlbumInformation => 'オンラインでのアーティストおよびアルバム情報';

  @override
  String get onlyLibraryEntriesAreRemovedYour =>
      '削除されるのはライブラリエントリのみです。オーディオファイル自体はディスク上に残ります。';

  @override
  String get onlyReReadFilesThatAre => '新規または変更されたファイルのみを読み直します。';

  @override
  String get open => '開く';

  @override
  String get openAndroidSettings => 'Androidの設定を開く';

  @override
  String get openBluetoothCodecSettings => 'Bluetoothコーデックの設定を開く';

  @override
  String get openFullNotes => 'ノート全文を表示';

  @override
  String get openInAppleMusic => 'Apple Musicで開く';

  @override
  String get openInPlayStore => 'Playストアで開く';

  @override
  String get openLibrary => 'ライブラリを開く';

  @override
  String get openListenbrainzOrgSettings => 'listenbrainz.org/settings を開く';

  @override
  String get openManual => 'マニュアルを開く';

  @override
  String get openPlayer => 'プレーヤーを開く';

  @override
  String get openReleaseNotes => 'リリースノートを表示';

  @override
  String get openSourceLicenses => 'オープンソースライセンス';

  @override
  String get openThePlayStoreToInstall =>
      'Playストアを開いて、Flickの最新ビルドをインストールしてください';

  @override
  String get openedFromLocker => 'ラッチから開く';

  @override
  String get openslEs => 'OpenSL ES';

  @override
  String get openslEsLegacy => 'OpenSL ES（旧バージョン）';

  @override
  String get orRemoveAllUsingRecommendedPicks => 'または、おすすめのアイテムを使ってすべてを削除する';

  @override
  String get orbital => 'オービタル';

  @override
  String get orbitHeaderBoundaryBody =>
      'Orbitカードとパスは、「Your Library」の見出しや検索バーの後ろを通ることができます。これらは「Songs」画面内に留まり、画面の端で切り取られます。';

  @override
  String get orbitHeaderBoundaryTitle => '軌道はライブラリヘッダーの後方を通り過ぎる';

  @override
  String get orbitLandscapeHint => 'アプリのウィンドウの幅が高さよりも広い場合に使用されます。';

  @override
  String get orbitLayoutProfile => 'レイアウトプロファイル';

  @override
  String get orbitLeftSide => '左側';

  @override
  String get orbitPortraitHint => 'アプリのウィンドウの高さが幅よりも大きい場合に使用されます。';

  @override
  String get orbitPreviewHide => 'プレビューを非表示にする';

  @override
  String get orbitPreviewHint => 'スワイプして閲覧してください。再生、キューへの追加、お気に入りの変更は一切行われません。';

  @override
  String get orbitPreviewShow => 'プレビューを表示';

  @override
  String get orbitRightSide => '右側';

  @override
  String get orbitSharedVisuals => '共有された画像';

  @override
  String get orbitSide => 'Orbit の向き';

  @override
  String get orbitSideHint => 'オービットのアークが開く側';

  @override
  String get otherPlaylists => 'その他のプレイリスト';

  @override
  String get ourRustPoweredEngineCleanerSound =>
      'Rustを基盤とした当社のエンジン。よりクリアな音質と滑らかな再生を実現――日常のリスニングに最適です。';

  @override
  String get outlineTheMiniPlayer => 'ミニプレーヤーの概要';

  @override
  String get output => '出力';

  @override
  String get outputDevice => '出力デバイス';

  @override
  String get outputMode => '出力モード';

  @override
  String get outputRate => '出力率';

  @override
  String get overlapTheEndOfATrack => 'あるトラックの終わりと次のトラックの始まりを重ね合わせる';

  @override
  String get overlayPermissionIsRequiredToShow =>
      'フローティングプレーヤーを表示するには、オーバーレイ権限が必要です';

  @override
  String get overviewMetricsChooseUpTo3 => '概要指標 · 最大3つまで選択';

  @override
  String get paired => 'ペア';

  @override
  String get parametric => 'パラメトリック';

  @override
  String parametricBandsWithIndependentFrequency(Object arg1) {
    return '$arg1 周波数、ゲイン、Q値の調整が独立して可能なパラメトリック・バンド。タップして操作してください。';
  }

  @override
  String get parametricEq => 'パラメトリックEQ';

  @override
  String get passthrough => 'パススルー';

  @override
  String get password => 'パスワード';

  @override
  String get pasteOrTypeTheSongLyrics =>
      'ここに歌詞を貼り付けるか、入力してください。1行につき1行ずつ入力してください。';

  @override
  String get pasteYourListenbrainzToken => 'ListenBrainzのトークンを貼り付けてください';

  @override
  String get patchNotes => 'アップデート情報';

  @override
  String get pause => '一時停止';

  @override
  String get pauseOnBluetoothConnect => 'Bluetooth接続時に一時停止する';

  @override
  String get pauseOnDisconnect => '切断時に一時停止';

  @override
  String get pauseOnUsbDacAttach => 'USB DAC接続時の一時停止';

  @override
  String get pauseOnUsbDacDetach => 'USB DACの取り外し時の一時停止';

  @override
  String get pcmFrames => 'PCMフレーム';

  @override
  String get peakHour => 'ラッシュアワー';

  @override
  String get peaking => 'ピーク';

  @override
  String get permission => '許可';

  @override
  String get personalPlaylist => 'マイプレイリスト';

  @override
  String get phoneAndHeadsetVolumeAreIndependent =>
      '携帯電話とヘッドセットの音量はそれぞれ独立しています';

  @override
  String get phoneAndHeadsetVolumeAreLinked => '携帯電話とヘッドセットの音量は連動しています';

  @override
  String get photoFraming => '写真の額装';

  @override
  String get pickALineWithLyrics => '歌詞のある行を選んでください';

  @override
  String get pickALyricLineIn =>
      '1. 「Lines」で歌詞の一節を選び、次に「Tools」に切り替えます。\n2. 再生ボタンを押して、各単語が聞こえるたびに大きな「Tap Word」ボタンをタップします。最初のタップでその行にスタンプが押されます。\n3. 単語チップをタップして、位置を微調整したり、タイミングを調整したり、削除したりできます。\n4. すべての単語にスタンプが押された行は、単語ごとのカラオケタイミング設定が保存されます。';

  @override
  String get pickAgain => 'もう一度選ぶ';

  @override
  String get pickImage => '画像を選択';

  @override
  String get pickUpExactlyWhereYourLast => '前回のセッションの続きから、そのまま再開できます。';

  @override
  String get pinchApartNarrowerHigherQNpinch =>
      'ピンチを広げる = 狭くなる（Q値が高くなる）\nピンチを閉じる = 広くなる（Q値が低くなる）';

  @override
  String get pitch => 'ピッチ';

  @override
  String pitchSemitones(int semitones) {
    return '$semitones 半音';
  }

  @override
  String get pixelatedLightestOnMemory => 'Pixelated — メモリ使用量が最も少ない';

  @override
  String get plain => 'プレーン';

  @override
  String get plainText => 'プレーンテキスト';

  @override
  String get play => '再生';

  @override
  String get playAFewSongsAndThis =>
      '数曲再生すると、このページにミックスやアーティスト、ショートカットが表示され始めます。';

  @override
  String get playAFewTracksTodayTo => '今日は数曲を再生して、その日のまとめを作成しましょう。';

  @override
  String get playARandomLibrarySongWhen => 'キューが終わったら、ライブラリからランダムに1曲を再生する';

  @override
  String get playAgain => 'もう一度再生';

  @override
  String get playAtTheRecordedLevel => '録音された音量で再生する';

  @override
  String get playBadges => 'バッジをプレイする';

  @override
  String get playCategoriesInRandomOrderTracks =>
      'プレイカテゴリはランダム順、トラックは順番通りに再生する';

  @override
  String get playInOrder => '順番通りに再生する';

  @override
  String get playNext => '次を再生';

  @override
  String get playStoreUpdatesUseGooglePlay =>
      'Play Storeでのアップデートには、Google Play In-App Update API（Googleのプライバシーポリシーが適用されます）が使用されます。パッチノートは、個人データを送信することなく、GitHub Releases APIから取得されます。';

  @override
  String get playback => '再生';

  @override
  String get playbackCacheLimit => '再生キャッシュの上限';

  @override
  String playbackCacheLimit2(Object arg1) {
    return '再生キャッシュの上限：$arg1';
  }

  @override
  String get playbackCacheUnlimited => '再生キャッシュ：無制限';

  @override
  String get playbackContinuesWhenABluetoothDevice =>
      'Bluetoothデバイスが接続されると、再生が再開されます';

  @override
  String get playbackContinuesWhenAUsbDac => 'USB DACを接続しても再生は続行されます';

  @override
  String get playbackContinuesWhenAUsbDac2 => 'USB DACを取り外しても再生は続きます';

  @override
  String get playbackContinuesWhenAudioOutput => 'オーディオ出力が切断されても再生は続きます';

  @override
  String get playbackContinuesWhenTheAppIs => 'アプリをスワイプして閉じても、再生は続きます';

  @override
  String get playbackDesynced => '再生がずれている';

  @override
  String get playbackDisplay => '再生と表示';

  @override
  String get playbackEngine => '再生エンジン';

  @override
  String get playbackIsUsingAndroidManagedOutput =>
      '再生にはAndroidが管理する出力を使用しており、リサンプリングされる場合があります。';

  @override
  String get playbackIsUsingTheStandardAndroid =>
      '再生には、Androidの標準出力パスが使用されています。';

  @override
  String get playbackModeWillUpdateAfterThe => '再生モードは、次のルートまたは再生の更新後に更新されます。';

  @override
  String get playbackPath => '再生経路';

  @override
  String get playbackPausesWhenABluetoothAudio =>
      'Bluetoothオーディオデバイスが接続されると、再生が一時停止します';

  @override
  String get playbackPausesWhenAUsbDac => 'USB DACを接続すると、再生が一時停止する';

  @override
  String get playbackPausesWhenAUsbDac2 => 'USB DACを物理的に取り外すと、再生が一時停止します';

  @override
  String get playbackPausesWhenBluetoothOrHeadphones =>
      'Bluetoothやヘッドフォンが切断されると、再生が一時停止します';

  @override
  String get playbackPausesWhileNotificationSoundsPlay =>
      '通知音が鳴っている間、再生が一時停止する';

  @override
  String get playbackResumesWhenADeviceReconnects =>
      '30秒以内にデバイスが再接続されると、再生が再開されます';

  @override
  String get playbackSpeed => '再生速度';

  @override
  String get playbackStopsWhenTheAppIs => 'アプリをスワイプして閉じると、再生が停止します';

  @override
  String played(int count) {
    return '$count曲を再生';
  }

  @override
  String get artworkSide => 'アートワークの表示位置';

  @override
  String get lyricsPlacement => '歌詞を置き換える対象';

  @override
  String get lyricsOnAlbumArt => 'ジャケット';

  @override
  String get lyricsOnSongInfo => '曲情報';

  @override
  String get playerPaneLeft => '左';

  @override
  String get playerPaneRight => '右';

  @override
  String get playerLayout => 'プレーヤーの配置';

  @override
  String get playerMenuAddToPlaylist => 'プレイリストに追加';

  @override
  String get playerMenuAddToQueue => 'キューに追加';

  @override
  String get playerMenuEditMetadata => 'メタデータを編集する';

  @override
  String get playerMenuRefreshAlbumArt => 'リフレッシュ・モーション・アート';

  @override
  String get playerMenuSetAlbumArt => 'ジャケットを設定する';

  @override
  String get playerMenuShare => 'シェア';

  @override
  String get playerMenuSleepTimer => 'スリープタイマー';

  @override
  String playlist(int count) {
    return '$count件のプレイリスト';
  }

  @override
  String get playlist2 => 'プレイリスト';

  @override
  String get playlistCoverRemoved => 'プレイリストのカバー画像が削除されました';

  @override
  String get playlistCoverUpdated => 'プレイリストのカバー画像を更新しました';

  @override
  String playlistCreated(Object arg1) {
    return 'プレイリスト「$arg1」が作成されました';
  }

  @override
  String get playlistExportAndroidOnly =>
      'プレイリストのエクスポート機能は、現在Androidでのみ利用可能です。';

  @override
  String get playlistImportAndroidOnly => 'プレイリストのインポート機能は、現在Androidでのみ利用可能です。';

  @override
  String get playlistName => 'プレイリスト名';

  @override
  String get playlistNotFound => 'プレイリストが見つかりません';

  @override
  String playlistRenamed(Object arg1) {
    return 'プレイリストの名前を「$arg1」に変更しました';
  }

  @override
  String get playlists => 'プレイリスト';

  @override
  String plays(Object arg1) {
    return '$arg1が再生されます';
  }

  @override
  String plays2(int count) {
    return '$count回の再生';
  }

  @override
  String get playsInRotation => '順番に再生される';

  @override
  String get pleaseEnterAPlaylistName => 'プレイリスト名を入力してください';

  @override
  String get pleaseEnterYourListenbrainzUserToken =>
      'ListenBrainzのユーザートークンを入力してください。';

  @override
  String get portrait => '肖像画';

  @override
  String get portraitLayoutReset => 'ポートレート表示のリセット';

  @override
  String posterPreviewPlays(Object arg1, Object arg2) {
    return '$arg1 ポスターのプレビュー。$arg2 再生。';
  }

  @override
  String get preAmp => 'プリアンプ';

  @override
  String get preamp => 'プリアンプ';

  @override
  String get preferences => '設定';

  @override
  String get preloadAudioData => 'オーディオデータのプリロード';

  @override
  String get preloadLibraryAudio => 'ライブラリのオーディオをプリロードする';

  @override
  String get preloadingAudio => 'オーディオのプリロード';

  @override
  String preloadingAudio2(Object arg1, Object arg2) {
    return 'オーディオのプリロード $arg1/$arg2';
  }

  @override
  String get preloadingAudio3 => 'オーディオのプリロード';

  @override
  String get preparing => '準備中…';

  @override
  String get presence => 'プレゼンス';

  @override
  String preset(Object activePresetName) {
    return 'プリセット：$activePresetName';
  }

  @override
  String get presetFileIsEmpty => 'プリセットファイルは空です。';

  @override
  String get presetImportedWithAdjustments => '調整を加えてインポートされたプリセット';

  @override
  String get presetName => 'プリセット名';

  @override
  String get presets => 'プリセット';

  @override
  String get pressBackAgainToExit => 'もう一度「戻る」を押して終了してください';

  @override
  String get preventClipping => 'クリッピングを防ぐ';

  @override
  String get preview => 'プレビュー';

  @override
  String get previewUse => 'プレビューと使用方法';

  @override
  String get previousSong => '前の曲';

  @override
  String get previousSong2 => '前の曲';

  @override
  String get prewarming => '予熱';

  @override
  String get prioritiseConnectionStability => '接続の安定性を最優先にする';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get processingLive => 'ライブ配信中';

  @override
  String get product => '製品';

  @override
  String get productId => '製品ID';

  @override
  String get progress => '進捗状況';

  @override
  String get progressBar => 'プログレスバー';

  @override
  String get protocol => 'プロトコル';

  @override
  String get pulledFromYourLateSessionPlays => 'セッション終盤のプレイから抜粋';

  @override
  String get purple => '紫';

  @override
  String get queue => 'キュー';

  @override
  String queue2(Object count) {
    return 'キュー $count';
  }

  @override
  String get queueIsEmpty => 'キューは空です';

  @override
  String queued(Object arg1) {
    return '「$arg1」がキューに入れられました';
  }

  @override
  String queuedSongs(Object arg1) {
    return '再生待ちの曲 $arg1';
  }

  @override
  String queuedSongs3(Object arg1) {
    return '再生待ちの曲 $arg1';
  }

  @override
  String get quickAccess => 'クイックアクセス';

  @override
  String get quickActions => 'クイックアクション';

  @override
  String get quickOrFullReIndexOf => 'すべてのフォルダのクイック再インデックスまたは完全再インデックス';

  @override
  String get quickScan => 'クイックスキャン';

  @override
  String get random => 'ランダム';

  @override
  String get rate => 'レート';

  @override
  String get rating => '評価';

  @override
  String get ratio => '比率';

  @override
  String get rawDsdStreamToDacRequires =>
      'DACへの生DSDストリーム。ENCODING_DSDのハードウェアサポートが必要です。サポートされていない場合は、自動的にDoPまたはPCMに切り替わります。';

  @override
  String get rawPcm => '→ 生PCM';

  @override
  String get reReadMetadataForEveryFile =>
      'すべてのファイルのメタデータを再読み込みします。処理に時間がかかります。タグが古くなっていると思われる場合に使用してください。';

  @override
  String get readMode => '閲覧モード';

  @override
  String get readingTheCoverColors => '表紙の色を見て…';

  @override
  String readyToRemoveSongKeepingIn(int count, Object kept) {
    return '$count曲を削除する準備ができました — 合計$kept曲を保持します。';
  }

  @override
  String recapSavedAs(Object format) {
    return '要約が $format として保存されました';
  }

  @override
  String recentPicksOnHand(Object arg1) {
    return '$arg1 手元にある最近の選りすぐり';
  }

  @override
  String get recentlyAdded => '最近追加された曲';

  @override
  String get recentlyAddedTracksWaitingForMore => '最近追加された曲で、もっと聴く機会を待っているもの。';

  @override
  String get recentlyPlayed => '最近再生した曲';

  @override
  String get recommended => 'おすすめ';

  @override
  String get recommendedOnly => '「推奨」のみ';

  @override
  String get reconnectAttempts => '再接続の試行回数';

  @override
  String get reconnectNow => '今すぐ再接続';

  @override
  String get reconnectToTheInternetToScan => 'インターネットに再接続して、更新プログラムの確認を行ってください';

  @override
  String get reconnectToWiFiOrMobile =>
      'Wi-Fiまたはモバイルデータ通信に再接続して、Flickが再度スキャンできるようにしてください';

  @override
  String get reconnectionFailed => '再接続に失敗しました';

  @override
  String get reconnectionSuccessful => '再接続に成功しました';

  @override
  String get recorded => '録音済み';

  @override
  String get refreshAppleMusic => 'Apple Music を更新する';

  @override
  String get refreshDevices => 'デバイスを更新';

  @override
  String get refreshDevices2 => 'デバイスを更新する';

  @override
  String get refreshOutputs => '出力を更新する';

  @override
  String get refreshRate => 'リフレッシュレート';

  @override
  String get refreshingAppleMusicData => 'Apple Musicのデータを更新中';

  @override
  String get registeredNotClaimed => '登録済み、未受領';

  @override
  String get reinitializingPlayback => '再生を再初期化しています…';

  @override
  String get release => 'リリース';

  @override
  String get remove => '削除';

  @override
  String get removeAll => 'すべて削除';

  @override
  String get removeAllSongs => 'すべての曲を削除しますか？';

  @override
  String get removeAllSongs2 => 'すべての曲を削除する';

  @override
  String get removeAllWithBestPicks => '「ベストピック」で全部削除する？';

  @override
  String removeAndAllOfItsSongs(Object arg1) {
    return 'ライブラリから「$arg1」とその関連するすべての曲を削除しますか？ ディスク上のファイルは削除されません。';
  }

  @override
  String get removeCustomArt => 'カスタムアートを削除する';

  @override
  String get removeCover => 'カバーを取り外す';

  @override
  String get removeDuplicates => '重複を削除する';

  @override
  String removeDuplicates2(Object toRemove) {
    return '$toRemoveの重複を削除しますか？';
  }

  @override
  String removeDuplicates3(Object toRemove) {
    return '$toRemoveの重複を削除する';
  }

  @override
  String get removeFolder => 'このフォルダを削除しますか？';

  @override
  String get removeFromFavorites => '「お気に入り」から削除';

  @override
  String get removeFromFavorites2 => '「お気に入り」から削除する';

  @override
  String get removeFromLibrary => 'ライブラリから削除する';

  @override
  String get removeFromPlaylist => 'プレイリストから削除';

  @override
  String get removeSelected => '選択を解除';

  @override
  String get removeServer => 'サーバーを削除しますか？';

  @override
  String get removeServer2 => 'サーバーを削除する';

  @override
  String get removeTheDatabaseEntriesOrDelete =>
      'データベースのエントリを削除するか、デバイスからファイルを削除してください。この操作は元に戻せません。';

  @override
  String get removeTheDatabaseEntryOrDelete =>
      'データベースのエントリを削除するか、デバイスからファイルを削除してください。この操作は元に戻せません。';

  @override
  String get removeTheseSongsFromYourLibrary =>
      'ライブラリからこれらの曲を削除してください。デバイス上のファイルには影響ありません。';

  @override
  String get removeThisSongFromYourLibrary =>
      'この曲をライブラリから削除します。デバイス上のファイルには影響ありません。';

  @override
  String removedCustomAlbumArtFor(Object arg1) {
    return '「$arg1」のカスタムジャケットを取り除きました。';
  }

  @override
  String removedCustomAlbumArtFor2(Object arg1) {
    return '「$arg1」のカスタムジャケットを取り除きました。';
  }

  @override
  String removedDuplicatesKept(Object arg1, Object arg2) {
    return '$arg1の重複を削除し、$arg2を残しました。';
  }

  @override
  String removedFromFavorites(Object arg1) {
    return '「$arg1」をお気に入りから削除しました';
  }

  @override
  String removedFromFavorites2(Object arg1) {
    return 'お気に入りから$arg1を削除しました';
  }

  @override
  String get removedFromFavorites3 => '「お気に入り」から削除しました';

  @override
  String removedFromLibrary(Object arg1) {
    return 'ライブラリから「$arg1」を削除しました';
  }

  @override
  String removedSongsFromFavorites(Object arg1) {
    return 'お気に入りから$arg1 曲を削除しました';
  }

  @override
  String removedSongsFromLibrary(Object arg1) {
    return 'ライブラリから$arg1 曲を削除しました';
  }

  @override
  String get removing => '削除中…';

  @override
  String get removingDuplicates => '重複を削除中…';

  @override
  String get rename => '名前の変更';

  @override
  String get renamePreset => 'プリセットの名前を変更する';

  @override
  String repeat(Object arg1) {
    return '繰り返し：$arg1';
  }

  @override
  String get repeatMode => 'リピートモード';

  @override
  String get repeatRewind => 'リピート　巻き戻し';

  @override
  String get replaceAlbumNameWithAVerified =>
      'ビットパーフェクトでストリーミングを行う際は、アルバム名を検証済みのビットパーフェクト・カプセルに置き換えてください';

  @override
  String get replay => 'リプレイ';

  @override
  String get replayCouldnTLoad => 'リプレイを読み込めませんでした。';

  @override
  String get replayStudio => 'リプレイ・スタジオ';

  @override
  String get replayTheTutorialAndFeatureGuide => 'チュートリアルと機能ガイドをもう一度確認する';

  @override
  String get replaygain => 'ReplayGain';

  @override
  String get replaygainScan => 'ReplayGain スキャン';

  @override
  String get reportedOutputRate => '報告された出力率';

  @override
  String get requestedOutputRate => '要求される出力レート';

  @override
  String get requiredToDetectDevicesCodecsAnd =>
      'デバイス、コーデック、およびバッテリー残量を検出するために必要';

  @override
  String get resampler => 'リサンプリング機能';

  @override
  String get rescanLibrary => 'ライブラリを再スキャン';

  @override
  String get reset => 'リセット';

  @override
  String get resetArtwork => 'アートワークをリセット';

  @override
  String get resetArtworkDescription =>
      'このアルバムのファイルからアートワークを再検出しますか？ 自動検出されたカバー画像は、ファイルから読み込まれたアートワークに置き換えられます。カスタムアートワークはそのまま保持されます。';

  @override
  String resetArtworkFor(Object arg1) {
    return '「$arg1」のアートワークをリセットします。';
  }

  @override
  String resetArtworkFor2(Object arg1) {
    return '「$arg1」のアートワークをリセットします。';
  }

  @override
  String get resetCardDesign => 'カードデザインのリセット';

  @override
  String get resetDeclinedUsbDacs => 'リセットが拒否されたUSB DAC';

  @override
  String get resetDynamics => 'ダイナミクスのリセット';

  @override
  String get resetFx => 'FXをリセット';

  @override
  String get resetMiniPlayerToDefaults => 'ミニプレーヤーを初期設定にリセットする';

  @override
  String get resetNavigationToDefaults => 'ナビゲーションをデフォルト設定にリセット';

  @override
  String get resetPreferences => '設定をリセットする';

  @override
  String get resetStreakData => '連続記録データをリセットしますか？';

  @override
  String get resetStreakData2 => '連続記録データをリセットする';

  @override
  String get resetTo0Db => '0 dBにリセット';

  @override
  String get resetToDefaults => 'デフォルト設定に戻す';

  @override
  String get adaptivePlayerLayoutSizeHint => '100% はこの画面に推奨されるサイズです。';

  @override
  String get resetAllPlayerLayoutsDescription =>
      '両方のプレーヤーモードと画面の向きで、この画面に推奨されるサイズと位置に戻します。カスタムレイアウトの調整は削除されます。';

  @override
  String get playerLayoutsReset => 'プレーヤーレイアウトをデフォルトにリセットしました';

  @override
  String get resolution => '解像度';

  @override
  String get resonance => '共鳴';

  @override
  String get restart => '再起動';

  @override
  String get restartRequired => '再起動が必要です';

  @override
  String get restartTheAppToApplyPlayback => '再生設定の変更を反映するには、アプリを再起動してください。';

  @override
  String get restartYourDeviceToApplyOutput =>
      '出力形式の変更を反映させるには、デバイスを再起動してください。';

  @override
  String get restartingFlick => 'Flickの再起動';

  @override
  String get restoreDefaultProgressBarSize =>
      '選択したプログレスバーのスタイルをデフォルトのサイズに戻します。';

  @override
  String get restoreThisProfilesOrbitLayout => 'このプロフィールの元の軌道レイアウトを復元する';

  @override
  String results(Object arg1) {
    return '結果（$arg1）';
  }

  @override
  String get resumeAFamiliarFavoriteOrShuffle =>
      'お気に入りのプレイリストを再開するか、再生履歴に基づいて作成されたミックスのいずれかをランダム再生しましょう。';

  @override
  String get resumeOnReconnect => '再接続時の再開';

  @override
  String get retakePhoto => '写真を撮り直す';

  @override
  String get retroFuture => 'レトロ・フューチャー';

  @override
  String get retry => '再試行';

  @override
  String get reviewBeforeYouClean => '掃除をする前に確認してください';

  @override
  String get right => '右';

  @override
  String get rightBottom => '右（下）';

  @override
  String get rightBottomButton => '右（下）ボタン';

  @override
  String get rightTop => '右（上）';

  @override
  String get rightTopButton => '右（上）ボタン';

  @override
  String get ripSource => '出典';

  @override
  String get root => 'ルート';

  @override
  String get rotationSeek => '回転シーク';

  @override
  String get roundedAlbumArtCardWithA => '背景がぼかされた、丸みを帯びたジャケットカード。';

  @override
  String get route => 'ルート';

  @override
  String get routesBluetoothThroughTheHiRes =>
      'BluetoothをFlickのハイクオリティエンジン（高解像度）経由でルーティングします';

  @override
  String get routesBluetoothThroughTheRustEngine =>
      'BluetoothをFlickのハイクオリティエンジン経由でルーティングします';

  @override
  String get runAnotherPlayStoreUpdateScan => '今すぐ更新を再確認する';

  @override
  String get runAnotherUpdateScanRightNow => '今すぐ更新を再確認する';

  @override
  String get rustViaOboe => 'Flickのハイクオリティエンジン';

  @override
  String get rustViaOboeHighRes => 'Flickのハイクオリティエンジン（高解像度）';

  @override
  String s(Object arg1) {
    return '${arg1}s';
  }

  @override
  String s2(Object arg1) {
    return '$arg1 s';
  }

  @override
  String sAgo(Object arg1) {
    return '$arg1前';
  }

  @override
  String get sCurve => 'S字カーブ';

  @override
  String get sambaWindowsShareTransportPending => 'Samba · Windows 共有';

  @override
  String get sampleArtist => 'アーティストの例';

  @override
  String get samplePreview => 'サンプルプレビュー';

  @override
  String get sampleRate => 'サンプリングレート';

  @override
  String get sampleRate2 => 'サンプリングレート';

  @override
  String get sampleRates => 'サンプリングレート';

  @override
  String get sampleSongPreviewOnly => '試聴用楽曲・プレビューのみ';

  @override
  String get samples => 'サンプル';

  @override
  String get save => '保存';

  @override
  String get saveAsText => 'テキストとして保存';

  @override
  String get saveChanges => '変更を保存';

  @override
  String get saveConnect => '保存して接続';

  @override
  String get saveCreatesAnLrcFileIf =>
      '「保存」を実行すると、`.lrc` ファイルが作成されます。一部の行にまだスタンプが付けられていない場合、Flick はその時刻を自動的に補完するため、ファイルは引き続き使用可能です。単語にスタンプがすべて付けられている行は、単語ごとのカラオケタイミング情報とともにエクスポートされます。';

  @override
  String get saveCurrentAsPreset => '現在の設定をプリセットとして保存する';

  @override
  String get saveCustomizeReplay => 'リプレイの保存・カスタマイズ';

  @override
  String get saveInFlick => 'Flickに保存';

  @override
  String get saveLogs => 'ログを保存する';

  @override
  String get saveLrcFile => 'LRCファイルを保存';

  @override
  String get saveLrcFile2 => 'LRCファイルを保存する';

  @override
  String get saveLyrics => '歌詞を保存';

  @override
  String get savePng => 'PNGとして保存';

  @override
  String get savePreset => 'プリセットを保存';

  @override
  String get saveTheCurrentEqAsJson => '現在のEQをJSONまたはTXT形式で保存する';

  @override
  String get saved => '保存済み';

  @override
  String get savedAgain => '保存済み・また';

  @override
  String get savedAndVerified => '保存済み、確認済み';

  @override
  String savedCollections(Object playlistCount) {
    return '$playlistCount 保存されたコレクション';
  }

  @override
  String get savedLyricsAndLinkedThemTo => '歌詞を保存し、この曲にリンクを貼りました。';

  @override
  String get savedLyricsBesideTheSongAs => '曲の横に、歌詞を `.lrc` ファイルとして保存しました。';

  @override
  String get savedLyricsToTheChosenLocation => '歌詞を選択した場所に保存しました。';

  @override
  String get savedPlaylistsAndQuickJumpsInto =>
      '保存したプレイリストや、ライブラリの整理への素早いアクセス。';

  @override
  String get savedToGallery => 'ギャラリーに保存しました';

  @override
  String savedToNNNshareIt(Object path) {
    return '保存先：\n$path\n\n今すぐ共有しますか？';
  }

  @override
  String savedToYourGallery(Object arg1) {
    return '$arg1がギャラリーに保存されました';
  }

  @override
  String get savedVerificationPending => '保存済み（確認待ち）';

  @override
  String get saving => '保存中...';

  @override
  String get saving2 => '保存';

  @override
  String get savingRecapAndroidOnly => 'リキャップ画像の保存機能は、現在Androidでのみ利用可能です。';

  @override
  String get scaleOfTheCenteredFocusedSong => '中央に配置され、焦点が当てられたソングカードのサイズ';

  @override
  String get scalesWithWidgetSizeAutomatically =>
      'ウィジェットのサイズに合わせて自動的に拡大・縮小されます';

  @override
  String get scanAgain => 'もう一度スキャンしてください';

  @override
  String get scanIssuePermission =>
      'このフォルダへのアクセスが失われました。フォルダへのアクセスを再度許可するかフォルダを選び直してから、再試行してください。';

  @override
  String get scanIssueStorage =>
      'ストレージが利用できないか、空き容量が不足しています。ストレージを再接続して空き容量を確認してから、再試行してください。';

  @override
  String get scanIssueIncomplete =>
      'スキャンを最後まで完了できなかったため、既存の曲は保持されました。ストレージが読み取り可能になってから再試行してください。';

  @override
  String scanTracksAvailable(int count) {
    return '$count トラックが利用可能';
  }

  @override
  String scanTracksAvailableEnriching(int count) {
    return '$count トラックが利用可能 · 任意の詳細を処理中';
  }

  @override
  String get scanReadyDetailsContinue =>
      '曲をブラウズして再生する準備ができました。アートワークとメタデータはバックグラウンドで続行されます。';

  @override
  String get scanResumePrompt =>
      '以前のスキャンが中断されました。再開すると安全に続行できます。見つかった曲は引き続き利用できます。';

  @override
  String get scanProgressiveUpdates => 'プログレッシブスキャン結果';

  @override
  String get scanProgressiveUpdatesSubtitle =>
      '利用可能になった曲をすぐに表示し、アートワークとメタデータはバックグラウンドで完了させます。オフにすると、スキャン完了前にアートワークを待ちます。';

  @override
  String get scanResume => 'スキャンを再開';

  @override
  String get scanComplete => 'スキャンが完了しました';

  @override
  String get scanFailedPleaseTryAgain => 'スキャンに失敗しました。もう一度お試しください。';

  @override
  String get safScanSessionClosed => 'SAF のスキャンセッションが閉じられました';

  @override
  String get mediaStoreScanSessionClosed => 'MediaStore のスキャンセッションが閉じられました';

  @override
  String get safScanStartNoSession => 'SAF スキャンを開始できませんでした：セッションが返されませんでした';

  @override
  String get mediaStoreScanStartNoSession =>
      'MediaStore スキャンを開始できませんでした：セッションが返されませんでした';

  @override
  String get scanForDevices => 'デバイスを検索する';

  @override
  String get scanProgress => 'スキャンの進行状況';

  @override
  String get scanReplaygain => 'ReplayGainをスキャン';

  @override
  String get scanningForDuplicates => '重複を検索中…';

  @override
  String get scanningSettings => 'スキャン設定';

  @override
  String scanningSongsFound(Object count) {
    return 'スキャン中... $count 曲が検出されました';
  }

  @override
  String get scanningYourLibrary => 'ライブラリをスキャン中…';

  @override
  String get scroll => 'スクロール';

  @override
  String get scrollForMore => 'さらに見るにはスクロールしてください';

  @override
  String get scrollingPausesWhenReducedMotionIs =>
      '「動きを抑制」が有効になっていると、スクロールが一時停止します';

  @override
  String get seamlessTransitionBetweenTracks => '曲間のシームレスな切り替え';

  @override
  String get search => '検索';

  @override
  String get searchAgain => 'もう一度検索';

  @override
  String get searchArtistTitle => 'アーティスト名とタイトルを検索...';

  @override
  String get searchArtists => 'アーティストを検索...';

  @override
  String get searchFailed => '検索に失敗しました';

  @override
  String searchFailed2(Object e) {
    return '検索に失敗しました：$e';
  }

  @override
  String get searchHeadphones => 'ヘッドホンを検索…';

  @override
  String searchModelCount(int count) {
    return '$countモデルを検索…';
  }

  @override
  String get searchOnline => 'オンラインで検索';

  @override
  String get searchOnline2 => 'オンラインで検索する';

  @override
  String get searchOnlineCreateYourOwnSynced =>
      'オンラインで検索したり、独自の同期歌詞を作成したり、既存のファイルをインポートしたりできます。';

  @override
  String get searchOnlineLyrics => 'オンラインで歌詞を検索';

  @override
  String get searchPlayback => '検索・再生';

  @override
  String get searchResults => '検索結果';

  @override
  String get searchSongsArtists => '曲やアーティストを検索…';

  @override
  String get searchSongsArtistsAlbums => '曲、アーティスト、アルバムなどを検索…';

  @override
  String get searchTheManual => 'マニュアルを検索...';

  @override
  String get searchSettings => '設定を検索…';

  @override
  String get searchYourLibrary => 'ライブラリを検索';

  @override
  String get searching => '検索中…';

  @override
  String get searchingOnline => 'インターネットで検索する';

  @override
  String get searchingTheLocalNetwork => 'ローカルネットワークを検索中…';

  @override
  String get secondsOfInactivityBeforeCollapsing => '倒れるまでの数秒間の無反応';

  @override
  String get seeAll => 'すべて表示';

  @override
  String seeAll2(Object count) {
    return 'すべて表示 $count';
  }

  @override
  String get seeWhatIsNewInThis => 'このアップデートの新機能をご覧ください';

  @override
  String get select => '選択';

  @override
  String get selectAFolderToScan => 'スキャンするフォルダを選択してください';

  @override
  String get selectALineAndEdit =>
      '1. 行を選択してタイムスタンプを直接編集するか、「現在の時刻を使用」を選択します。\n2. ワードタイムラインで境界線をドラッグして、その手前のセグメントを伸縮させます。編集は10ミリ秒単位でスナップします。\n3. インスペクタで文字をタップして、単語を個別にタイミング設定された音節に分割し（スロー・ザン・ファストのペース）、その境界線をドラッグします。\n4. 最後の境界線をドラッグするか（または「長さ ±」を使用）、次の行のタイミングを調整します。「自動入力」を使用すると、等間隔で単語を配置できます。\n5. シフトコントロールを使用して、タイムスタンプが設定された歌詞をまとめて移動します。\n6. 保存して、最終的な `.lrc` ファイルを生成します。';

  @override
  String get selectARelease => 'リリースを選択してください';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get selectAll2 => 'すべて選択';

  @override
  String get selectDevice => 'デバイスを選択';

  @override
  String selected(Object count) {
    return '$count 曲が選択されました';
  }

  @override
  String get selectedFileIsNotASupported => '選択したファイルは、サポートされている画像形式ではありません。';

  @override
  String selectedOfSong(Object selected, int count) {
    return '$count曲中$selected曲を選択';
  }

  @override
  String get selectedPlaylistFileIsEmpty => '選択したプレイリストファイルは空です';

  @override
  String get selectedSize => '選択したサイズ';

  @override
  String get sep => '9月';

  @override
  String get separateFromNavBar => 'ナビゲーションバーとは別に';

  @override
  String get separateTheMiniPlayerToCustomize =>
      'ミニプレーヤーを分離して、幅や間隔をカスタマイズしてください。結合している間も、カスタマイズした値は保存されます。';

  @override
  String get serialNumber => 'シリアル番号';

  @override
  String serverPlaylistSyncFailed(Object e) {
    return 'サーバーのプレイリストの同期に失敗しました：$e';
  }

  @override
  String get serverUrl => 'サーバーのURL';

  @override
  String get allowInsecureHttp => 'セキュリティ対策が施されていないHTTPを許可する';

  @override
  String get allowInsecureHttpDescription =>
      '認証情報は暗号化されずに送信されます。信頼できるLANサーバーでのみ有効にしてください。';

  @override
  String get serverPasswordReentryRequired =>
      '新しいサーバーのURLまたはアカウントのパスワードをもう一度入力してください。';

  @override
  String get serverUrlContainsCredentials =>
      'サーバーのURLからユーザー名やパスワードを削除し、代わりにユーザー名とパスワードの入力欄を使用してください。';

  @override
  String serverUrlInvalid(String label) {
    return '$label のサーバー URL が無効です。';
  }

  @override
  String serverUrlUnsupportedScheme(String label) {
    return '$label の URL スキームはサポートされていません。';
  }

  @override
  String get serverRequiresHttps =>
      'このサーバーは暗号化されていないHTTPを使用しています。https://形式のURLを使用するか、信頼できるLANサーバーの場合は「安全でないHTTPを許可する」を有効にしてください。';

  @override
  String get credentialStorageVerifyFailed =>
      'セキュアな認証情報の保存を確認できませんでした。もう一度お試しください。';

  @override
  String get credentialStorageSaveFailed => '認証情報を安全に保存できませんでした。もう一度お試しください。';

  @override
  String get credentialStorageDecryptFailed =>
      'このデバイスでは、保存されていた認証情報を復号できませんでした。「設定」＞「ネットワークソース」で、認証情報を再入力してください。';

  @override
  String get credentialStorageUnreadable =>
      '保存されている認証情報は読み取れません。「設定」＞「ネットワークソース」で、認証情報を再入力してください。';

  @override
  String credentialServerMismatch(String label) {
    return '保存されている認証情報は、別のサーバーまたはアカウントのものとなっています。$labelのパスワードを再入力してください。';
  }

  @override
  String credentialMissing(String label) {
    return '$labelの認証情報が不足しています。「設定」＞「ネットワークソース」で再度入力してください。';
  }

  @override
  String get credentialSaveConflict => '編集中にこのサーバーが変更されました。再度開いて、もう一度お試しください。';

  @override
  String get session => 'セッション';

  @override
  String get setAlbumArt => 'ジャケットを設定する';

  @override
  String get setCover => 'セットの表紙';

  @override
  String get setToNow => '「今」に設定';

  @override
  String get settings => '設定';

  @override
  String get shadow => 'シャドウ';

  @override
  String get shadowJazz => 'シャドウ・ジャズ';

  @override
  String get share => 'シェア';

  @override
  String shareFailed(Object e) {
    return '共有に失敗しました：$e';
  }

  @override
  String get sharedSecret => '共有秘密鍵';

  @override
  String get sharpRecommended => 'シャープ（推奨）';

  @override
  String get showASystemOverlayMiniPlayer => '他のアプリの上にシステムオーバーレイのミニプレーヤーを表示する';

  @override
  String get showAThinPlaybackProgressLine => '再生の進行状況を示す細いラインを表示する';

  @override
  String get showAlbum => 'アルバムを表示';

  @override
  String get showAlbum2 => 'アルバムを表示';

  @override
  String get showAlbumArtwork => 'アルバムのアートワークを表示する。';

  @override
  String get showAlbumArtworkOnTheMini => 'ミニプレーヤーにアルバムのアートワークを表示する';

  @override
  String get showAppleMusicBiographiesRecommendationsAnd =>
      'Apple Musicのプロフィール、類似アーティスト、人気曲、アルバムの解説、アーティストのポートレートを表示します。';

  @override
  String get showArtist => 'アーティストを表示';

  @override
  String get showArtist2 => 'アーティストを表示';

  @override
  String get showArtistBelowSongTitle => '曲名の下にアーティスト名を表示する';

  @override
  String get showFileInfo => 'ファイル情報を表示';

  @override
  String get showFileInfo2 => 'ファイル情報を表示';

  @override
  String get showFrame => 'フレームを表示';

  @override
  String get showFrame2 => 'フレームを表示';

  @override
  String get showGlow => '「グロー」を表示';

  @override
  String get showLabels => 'ラベルを表示';

  @override
  String get showLess => '表示を縮小';

  @override
  String get showLyrics => '歌詞を表示';

  @override
  String get showMore => 'もっと見る';

  @override
  String get showMoreArtByFadingOnly =>
      'ヘッダーの下部のみをフェードさせ、本文の内容を下にずらすことで、より多くの作品を表示する';

  @override
  String get showOrHideHomeScreenSections => 'ホーム画面のセクションを表示または非表示にする';

  @override
  String get showOrbitPath => '軌道経路を表示';

  @override
  String get showOtherArtistsOnAlbumPages => 'アルバムページで他のアーティストを表示する';

  @override
  String get showPassword => 'パスワードを表示';

  @override
  String get showPlaylistPreviewsOnTheHome => 'ホーム画面にプレイリストのプレビューを表示する';

  @override
  String get showRecentlyPlayedArtistsOnThe => 'ホーム画面に最近再生したアーティストを表示する';

  @override
  String get showRelatedAlbumsOnAlbumPages => 'アルバムページに関連アルバムを表示する';

  @override
  String get showSmartMixesGeneratedFromYour => 'あなたの聴取履歴から生成されたスマートミックスを表示する';

  @override
  String get showTheArtistBelowTheSong => '曲名の下にアーティスト名を表示する';

  @override
  String get showTheAtAGlanceSummary => 'アーティスト／アルバムの「概要」を表示する';

  @override
  String get showTheAudioEnginePickerCard => 'ホーム画面にオーディオエンジンピッカーカードを表示する';

  @override
  String get showTheAudioVisualizerOffSaves =>
      'オーディオビジュアライザーを表示する（オフにするとバッテリーを節約できます）';

  @override
  String get showTheBrowseChipsForLibrary => 'ホーム画面にライブラリセクションのブラウズチップを表示する';

  @override
  String get showTheFloatingMiniPlayerPill => '画面上に浮遊するミニプレーヤーのピルを表示する';

  @override
  String get showTheGridOfShortcutCards => 'ホーム画面にショートカットカードのグリッドを表示する';

  @override
  String get showTheMiniPlayerAsIts => 'ミニプレーヤーを、ボタンの上にある独立したバーとして表示する';

  @override
  String get showTheNumberOverBlurredArt => 'ぼやけたアートワークの上に数字を表示する。';

  @override
  String showTheTabInTheBottom(Object arg1) {
    return '下部バーに$arg1タブを表示する';
  }

  @override
  String get showTheTrackNumber => 'トラック番号を表示してください。';

  @override
  String get showTheUsbVolumeBarOn => 'ホーム画面にUSBのボリュームバーを表示する';

  @override
  String get showTheUsbVolumeBarOn2 => 'UAC2の設定画面にUSBボリュームバーを表示する';

  @override
  String get showTitle => 'タイトルを表示';

  @override
  String get showTitle2 => 'タイトルを表示';

  @override
  String get showVerboseAudioDiagnosticsAndEngine =>
      '詳細なオーディオ診断情報およびエンジン／セッションのトレースログを表示します。';

  @override
  String get showVisualizer => 'ビジュアライザーを表示';

  @override
  String get showYourRecentListeningHistoryOn => 'ホーム画面に最近再生した履歴を表示する';

  @override
  String showingAllAlbums(Object totalCount) {
    return '$totalCountのアルバムをすべて表示';
  }

  @override
  String showingOfAlbums(Object visibleCount, Object totalCount) {
    return '$totalCount枚のアルバムのうち、$visibleCountを表示中';
  }

  @override
  String get showingYourLastLoadedReplay => '最後に読み込んだリプレイを表示しています。';

  @override
  String get shownWhenThereIsRoomBeside => '操作パネルの横に空きがある場合に表示されます';

  @override
  String get shuffle => 'シャッフル';

  @override
  String shuffle2(Object arg1) {
    return 'シャッフル：$arg1';
  }

  @override
  String get shuffleFavorites => 'お気に入りをシャッフル';

  @override
  String get shuffleMode => 'シャッフルモード';

  @override
  String get shuffleSongsAndJumpBetweenCategories => '曲をシャッフルしたり、カテゴリ間を移動したりする';

  @override
  String get shuffleSongsInCurrentList => '現在のリストの曲をシャッフルする';

  @override
  String get signal => 'シグナル';

  @override
  String get signalAccurateUnverified => 'AccurateRipによる検証は行われていません';

  @override
  String get signalAccurateVerified => 'ログでAccurateRipが検証済み';

  @override
  String get signalAltSetting => 'Alt設定';

  @override
  String get signalBufferCapacity => '緩衝容量';

  @override
  String get signalBufferFill => 'バッファの充填';

  @override
  String get signalBufferOccupancy => '開店時のバッファの稼働率';

  @override
  String get signalBufferTarget => 'バッファの目標値';

  @override
  String get signalCopyCrc => 'CRCのコピー';

  @override
  String get signalCrcCannotCompare => '比較できません';

  @override
  String get signalCrcComparison => 'CRC比較';

  @override
  String get signalCrcMatch => '試合';

  @override
  String get signalCrcMismatch => '不一致';

  @override
  String get signalDriftFromTarget => '目標値からのずれ';

  @override
  String get signalDsdBitRate => 'DSDビットレート';

  @override
  String get signalFileFormat => 'ファイル形式';

  @override
  String get signalFramesPerPacket => 'フレーム／パケット';

  @override
  String get signalMaxPacket => '最大パケット';

  @override
  String get signalNoRipDescription => 'このトラックに関するリッピング情報や検証情報は見つかりませんでした。';

  @override
  String get signalNotReported => '報告なし';

  @override
  String get signalNotVerified => '未確認';

  @override
  String get signalOrangeSurfaceFromTheReplay => '『Replay』の表紙にあるシグナルオレンジ色の表面';

  @override
  String get signalRecordingUnavailable => 'リプの履歴が利用できません';

  @override
  String get signalRipDescription => 'これはリップログからの情報であり、現在の再生パスのステージではありません。';

  @override
  String get signalRipProvenance => 'リプの出所';

  @override
  String get signalRipper => 'リッパー';

  @override
  String get signalServiceInterval => '整備間隔';

  @override
  String get signalSnapshot => 'スナップショット';

  @override
  String get signalSnapshotAtOpen => 'オープン時のスナップショット';

  @override
  String get signalSourceDescription => 'デバイスに送信される出力ではなく、ソースファイルの属性です。';

  @override
  String get signalSourceDetails => 'ソース形式の詳細';

  @override
  String get signalSubslot => 'サブスロット';

  @override
  String get signalSyncType => '同期タイプ';

  @override
  String get signalTarget => 'ターゲット';

  @override
  String get signalTestCrc => 'CRCチェック';

  @override
  String get signalTransportFormat => '輸送';

  @override
  String get signalUnderruns => 'アンダーラン';

  @override
  String get signalUsageType => '使用形態';

  @override
  String get signalUsbDescription =>
      'このシートを開いた時点で利用可能な転送値です。これはリアルタイムのパケットトレースではありません。';

  @override
  String get signalUsbMissingDescription =>
      'URBの詳細は、直接のUSBパスについてのみ報告されます。転送アクティビティは推測されません。';

  @override
  String get signalUsbTransport => 'USB転送';

  @override
  String get signalUsbUnavailable => 'USB転送の詳細が不明です';

  @override
  String get signalVerificationMissing => '検証結果が報告されていない';

  @override
  String get signalVerifiedInLog => 'ログで確認済み';

  @override
  String get silkySmoothBZierCurvesFluid => '絹のように滑らかなベジエ曲線――流れるような有機的な曲線';

  @override
  String get similarArtists => '似たようなアーティスト';

  @override
  String get simple => 'シンプル';

  @override
  String get simpleMode => 'シンプルモード';

  @override
  String get simplifiedChinese => '簡体字中国語';

  @override
  String get single => 'シングル';

  @override
  String get size => 'サイズ';

  @override
  String get sizing => 'サイズ';

  @override
  String get skip => 'スキップ';

  @override
  String get skipUnsupportedFilesAndHiddenNomedia =>
      'サポートされていないファイルと、非表示の .nomedia ディレクトリをスキップする';

  @override
  String skippedUnmatchedEntr(int count) {
    return ' $count件の一致しないエントリをスキップしました。';
  }

  @override
  String get sleepTimer => 'スリープタイマー';

  @override
  String get sleepTimer2 => 'スリープタイマー';

  @override
  String get sleeves => 'スリーブ';

  @override
  String get slope => '傾斜';

  @override
  String get smbInvalidServerUrl =>
      'smb://server/share または smb://server/share/folder を使用してください。認証情報は、URL ではなく、ユーザー名とパスワードの入力欄に入力してください。';

  @override
  String get smbSigningRequired =>
      'このサーバーではSMB署名が必要です。サーバーのセキュリティポリシーで許可されているアカウントを使用してください。ゲストアクセスは許可されない場合があります。';

  @override
  String get smbCacheWriteFailed =>
      'SMBのダウンロードを保存できませんでした。端末の空き容量を確認してから、もう一度お試しください。';

  @override
  String get smbDownloadIncomplete =>
      'SMBのダウンロードが完了しませんでした。接続を確認して、もう一度試してください。ファイルが一部しかダウンロードされていない場合は、再生されません。';

  @override
  String get smbPathNotFound =>
      'SMBフォルダまたはファイルが見つかりませんでした。サーバーのURLにあるフォルダを確認するか、ライブラリを再度同期してください。';

  @override
  String get smbDecodeFailed =>
      'SMBファイルはダウンロードされましたが、再生を開始できませんでした。同じファイルをローカルのFlickで試してみて、選択されているオーディオ出力を確認してください。';

  @override
  String get smbOperationFailed =>
      'SMB 操作が失敗しました。再試行する前に、「接続テスト」を実行し、ログで SMB ステージ/コードを確認してください。';

  @override
  String get smbAccessDenied =>
      'アクセスが拒否されました。このアカウントがこの共有フォルダを読み取りできるかどうかを確認してください。';

  @override
  String get smbAuthFailed =>
      'サーバーがユーザー名またはパスワードを拒否しました。アカウントを確認してください。Samba では、未知のユーザーが「guest」として割り当てられている可能性があります。';

  @override
  String get smbConnectionRefused =>
      '接続が拒否されました。ファイル共有が有効になっていること、およびポート 445 にアクセスできることを確認してください。';

  @override
  String get smbCouldNotReach =>
      'サーバーに接続できませんでした。IPアドレスを確認し、スマートフォンが同じネットワークに接続されているか確認してください。';

  @override
  String get smbHostNotResolved =>
      'サーバー名を解決できませんでした。代わりにIPアドレスを試してください。AndroidではNetBIOS名や.local名を解決できません。';

  @override
  String get smbMissingServerAddress =>
      'サーバーのアドレスが指定されていません。smb://host/share（例：smb://nas/music）を使用してください。';

  @override
  String get smbMissingShareName =>
      '共有名が入力されていません — smb://ホスト/共有名 を使用してください（例：smb://nas/music）。';

  @override
  String get smbServerUnresponsive =>
      'サーバーからの応答が途絶えました。サーバーの状態を確認してから、再試行してください。';

  @override
  String get smbShareNotFound =>
      'サーバーからは応答がありましたが、共有フォルダが見つかりませんでした。URL内の共有名を確認してください。';

  @override
  String get smbSharesCanBeAddedNow =>
      'SMB2/3 共有は、組み込みのクライアントを介して接続します。共有の URL（smb://host/share）を入力し、サーバーから要求された場合はサインインしてください。';

  @override
  String get smbTimedOut =>
      'タイムアウトしました。サーバーのIPアドレス（NetBIOS名や.local名ではなく）を使用し、ポート445を確認してください。また、電話機が同じネットワーク内にあることを確認してください。';

  @override
  String get smooth => '滑らか';

  @override
  String get smoothsPeaksAndRaisesBodyBefore =>
      'リミッターがトランジェントを捕捉する前に、ピークを平滑化し、音圧を向上させます。';

  @override
  String get snappy => 'スナッピー';

  @override
  String get softDetailBalanced => '柔らかなディテール、バランスの取れた';

  @override
  String get softHighlightBehindTheSelectedSong => '選択した曲の背後にソフトなハイライトを表示する';

  @override
  String get softwareAppControlled => 'ソフトウェア（アプリで操作）';

  @override
  String get solid => 'ソリッド';

  @override
  String get soloDeveloper => '個人開発者';

  @override
  String get someOnlineFeaturesMayNotWork => '  ・  一部のオンライン機能が利用できない場合があります';

  @override
  String get someWordsAreStillUntimedFinish =>
      '一部の単語はまだ時刻情報が設定されていません。Word Sync モードで取り込みを完了してください。';

  @override
  String get somethingWentWrong => '何か問題が発生しました';

  @override
  String song2(int count) {
    return '$count曲';
  }

  @override
  String song3(int count, Object server) {
    return '$count曲 · $server';
  }

  @override
  String get songActions => '曲のアクション';

  @override
  String get songArtist => '曲のアーティスト';

  @override
  String get songCount => '曲数';

  @override
  String get songGestures => '歌のジェスチャー';

  @override
  String get songHasNoFilePath => 'この曲にはファイルパスがありません。';

  @override
  String get songMetadata => '楽曲のメタデータ';

  @override
  String get songTitle => '曲名';

  @override
  String songUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '曲',
    );
    return '$_temp0';
  }

  @override
  String get songViewList => '曲の表示：一覧';

  @override
  String get songViewOrbital => '楽曲紹介：Orbital';

  @override
  String songs(Object arg1, Object arg2) {
    return '$arg1 • $arg2の楽曲';
  }

  @override
  String songs12(Object arg1) {
    return '$arg1 曲';
  }

  @override
  String songs13(Object count) {
    return '$count 曲';
  }

  @override
  String get songs14 => '曲';

  @override
  String songs15(Object arg1) {
    return '$arg1 曲';
  }

  @override
  String songs2(Object songCount) {
    return '$songCount 曲';
  }

  @override
  String songs3(Object arg1) {
    return '$arg1 曲';
  }

  @override
  String songs4(Object _totalSongs) {
    return '$_totalSongs 曲';
  }

  @override
  String songs5(Object arg1) {
    return '$arg1 曲';
  }

  @override
  String songs9(Object arg1) {
    return '$arg1 曲';
  }

  @override
  String songsAlbums(Object arg1, Object uniqueAlbums) {
    return '$arg1 曲 • $uniqueAlbums アルバム';
  }

  @override
  String songsAlbums2(Object arg1, Object albumCount) {
    return '$arg1 曲 · $albumCount アルバム';
  }

  @override
  String get songsBeforeTheTappedTrackQueue => '最後に、タップされたトラックのキューの前にある曲';

  @override
  String get songsCategories => '楽曲とカテゴリー';

  @override
  String songsCount(int count) {
    return '$count曲';
  }

  @override
  String songsFound(Object arg1) {
    return '$arg1件の楽曲が見つかりました';
  }

  @override
  String songsIn(int songs, int folders) {
    return '$foldersフォルダ内の$songs曲';
  }

  @override
  String songsInRotation(int count) {
    return 'ローテーション中の$count曲';
  }

  @override
  String songsU2022Albums(Object arg1, Object uniqueAlbums) {
    return '$arg1 曲 • $uniqueAlbums アルバム';
  }

  @override
  String get songsYouPlayWillAppearHere => '再生した曲がここに表示されます';

  @override
  String get songsYouScanIntoYourLibrary => 'ライブラリにスキャンした曲は、ここに表示されます';

  @override
  String get sortBy => '並べ替え';

  @override
  String get startupTab => '起動時のタブ';

  @override
  String get startupTabAutomaticDescription => 'Flick の起動時にデフォルトのタブを使用します';

  @override
  String get sortFilter => '並べ替えとフィルタ';

  @override
  String get sortSongs => '曲を並べ替える';

  @override
  String get source => '出典';

  @override
  String get sourceRate => 'ソースレート';

  @override
  String get spaceBetweenTheTwoBars => '2本のバーの間隔';

  @override
  String get spaceOdyssey => '『2001年宇宙の旅』';

  @override
  String get spanishDraftDescription =>
      'ラテンアメリカ・スペイン語。翻訳草案は、ネイティブスピーカーによる校閲待ちです。';

  @override
  String get spatialTime => '空間と時間';

  @override
  String get speedUp => 'スピードアップ';

  @override
  String get springPhysicsEnergeticAndReactive => '春の物理学――エネルギッシュで反応的';

  @override
  String get squareRoot => '平方根';

  @override
  String get stampNext => '「スタンプ」と「次へ」';

  @override
  String get stampNow => '今すぐスタンプを押す';

  @override
  String get stampThisLineFirstToEdit => 'この行を最初にスタンプして、その単語のタイムラインを編集してください。';

  @override
  String get standard => '標準';

  @override
  String get standard60hz => '標準（60Hz）';

  @override
  String get standardBluetoothRoutingViaAndroid =>
      'Android による標準の Bluetooth ルーティング';

  @override
  String get standardEngine => '標準（just_audio）';

  @override
  String get starlightSerenade => 'スターライト・セレナーデ';

  @override
  String get start => '開始';

  @override
  String get startAtNow => '今すぐ始めよう';

  @override
  String get startBuildingYourHome => 'マイホームづくりを始めましょう';

  @override
  String get startPlayingToPopulateThisSpace => 'プレイを開始して、このスペースにコンテンツを追加しましょう';

  @override
  String get startStreaming => 'ストリーミングを開始する';

  @override
  String get startedPresetDownload => 'プリセットのダウンロードを開始しました。';

  @override
  String get state => '州';

  @override
  String get status => 'ステータス';

  @override
  String get stepByStepWalkthroughOfThe => 'アプリの操作手順を順を追って解説';

  @override
  String get stereo => 'ステレオ';

  @override
  String get stop => '停止';

  @override
  String get stopAtTheEndOfThe => '現在のリストの最後で停止する';

  @override
  String get stopCasting => 'キャスティングを停止';

  @override
  String get stopStreaming => 'ストリーミングを停止する';

  @override
  String get stopUsbOnQuit => '終了時にUSBを停止する';

  @override
  String get stopWhenTheQueueEnds => 'キューが終わったら停止する';

  @override
  String stoppingIn(Object arg1) {
    return '$arg1で停止';
  }

  @override
  String get storage => 'ストレージ';

  @override
  String get storageAccessIsRequiredToScan =>
      '音楽ファイルのスキャンや読み取り、メタデータの抽出、EQプリセットのインポート／エクスポート、およびリキャップ画像の保存を行うには、ストレージへのアクセスが必要です。すべての処理は端末内で行われます。';

  @override
  String get storagePermissionRequiredForRecap =>
      'このAndroidバージョンでは、リキャップ画像を保存するためにストレージへのアクセス権限が必要です。';

  @override
  String get storagePermissions => '保存権限';

  @override
  String get storeOn => '保存先：';

  @override
  String get storedAsASaltedHashNever => 'このデバイスでは、ソルト付きハッシュが暗号化されています';

  @override
  String get storedEncodedPlaybackUnavailableInThis =>
      'このデバイス上で暗号化されています。NTLM によるサインインに使用されます。';

  @override
  String get stormChasers => 'ストームチェイサーズ';

  @override
  String get strategy => '戦略';

  @override
  String get stream => 'ストリーム';

  @override
  String get streamConfigurationNotAvailable => 'ストリームの設定は利用できません';

  @override
  String get streamStable => '流体的に安定';

  @override
  String get streaming => 'ストリーミング';

  @override
  String get streamingFromQueue => 'キューからのストリーミング';

  @override
  String get stretchNonSquareArt => '伸縮性のある非正方形のアート作品';

  @override
  String get strong => '強い';

  @override
  String get studioGradeOutputForExternalDacs =>
      '外部DACやヘッドフォンアンプ向けのスタジオ品質の出力。Androidのオーディオ処理をバイパスし、純粋なサウンドを実現します。';

  @override
  String get sub => 'サブ';

  @override
  String subfolderCount(int count) {
    return '$countサブフォルダ';
  }

  @override
  String get subsonic => '亜音速';

  @override
  String get subsonicServersSyncAndStreaming => 'Subsonicサーバー、同期、およびストリーミング';

  @override
  String get subtle => '繊細な';

  @override
  String get support => 'サポート';

  @override
  String get supportDevelopmentOnBuyMeACoffee => '「Buy Me a Coffee」での開発支援';

  @override
  String get supportDevelopmentOnKoFi => 'Ko-fiでの開発を支援する';

  @override
  String get supportFlick => 'Flickを応援する';

  @override
  String get supportFlickOnKoFi => 'Ko-fiでFlickを応援する';

  @override
  String get surfaceShading => 'サーフェスのシェーディング';

  @override
  String get sweepAHighlightThroughWordsAs => '歌われる言葉に合わせて、ハイライトを滑らせるように動かす';

  @override
  String get swipe => 'スワイプ';

  @override
  String get swipeActions => 'スワイプ操作';

  @override
  String get swipeHorizontallyToFineTuneEach =>
      '各センターバンドを微調整するには、横方向にスワイプしてください。';

  @override
  String get swipeLeftRightToSkipTracks => '左または右にスワイプして曲をスキップする';

  @override
  String get swipeLeftToUnfavoriteASong => '曲を「お気に入り」から外すには、左にスワイプしてください';

  @override
  String get swipeSongsLeftToQueueOr => '曲を左にスワイプして再生リストに追加、右にスワイプしてお気に入りに登録';

  @override
  String get swipeToShowOrHideThe => 'スワイプしてビジュアライザーを表示または非表示にします';

  @override
  String get switchSongs => '曲を切り替える';

  @override
  String get switchToTheExclusiveUsbPath =>
      'DACが接続されると、自動的に専用のUSBパスに切り替わります。非対応のDACは記憶されます。';

  @override
  String get switchedBackToTheAutomaticLyrics => '歌詞のソースを自動表示に戻しました。';

  @override
  String get syllablesTapALetterToSplit => '音節 — 文字をタップして分割または結合します：';

  @override
  String get symmetricalBarsMirroredFromTheCenter => '中心を軸に対称に配置されたバー';

  @override
  String get sync => '同期';

  @override
  String syncFailed(Object e) {
    return '同期に失敗しました：$e';
  }

  @override
  String get syncNow => '今すぐ同期する';

  @override
  String get syncServerPlaylists => 'サーバーのプレイリストを同期する';

  @override
  String get synced => '同期済み';

  @override
  String synced2(Object arg1) {
    return '同期済み $arg1';
  }

  @override
  String get syncedLrc => '同期済みLRC';

  @override
  String syncedPlaylistFromServers(int count) {
    return 'サーバーから$count件のプレイリストを同期しました';
  }

  @override
  String get syncing => '同期中…';

  @override
  String get synthwaveCity => 'シンセウェーブ・シティ';

  @override
  String get system => 'システム';

  @override
  String get systemAndroidMixer => 'システム（Androidミキサー）';

  @override
  String get tagsWereWrittenButCouldNot =>
      'タグは記述されましたが、ファイルを再読み込みしても確認できませんでした。ライブラリを再スキャンすれば、差異は解消されます。';

  @override
  String tap(Object label) {
    return '「$label」をタップしてください';
  }

  @override
  String get tapABandToExpandDrag =>
      'バンドをタップすると展開されます。ノブをドラッグして調整します。数値をタップすると、直接入力できます。';

  @override
  String get tapAllOrEnableAChip => '「すべて」をタップするか、チップを有効にして結果を確認してください';

  @override
  String get tapChipsToFilterCategories => 'チップをタップしてカテゴリを絞り込む';

  @override
  String get tapEditTextTopRight =>
      '1. 「テキストを編集」（右上）をタップし、歌詞を貼り付けます。1行につき1行ずつ入力してください。\n2. 曲を再生します。\n3. 「行」リストから現在の行を選択します。\n4. その行が聞こえたら、「スタンプ＆次へ」をタップします。\n5. 完了したら保存します。';

  @override
  String get tapTheHeartIconOnAny => '任意の曲のハートアイコンをタップして\nお気に入りに追加してください';

  @override
  String get tapToInspect12602280Png => 'タップして詳細を表示 · 1260 × 2280 PNG';

  @override
  String get tapToPreview => 'タップしてプレビューを表示';

  @override
  String targetMs(Object arg1) {
    return 'target $arg1 ms';
  }

  @override
  String get tempo => 'テンポ';

  @override
  String tempoX(Object arg1) {
    return 'テンポ ${arg1}x';
  }

  @override
  String test(Object arg1) {
    return 'テスト：$arg1';
  }

  @override
  String get testConnection => '接続テスト';

  @override
  String get textGestures => 'テキストとジェスチャー';

  @override
  String get textPlacement => 'テキストの配置';

  @override
  String get textPlacement2 => 'テキストの配置';

  @override
  String get textSize => '文字サイズ';

  @override
  String get textSize2 => '文字サイズ';

  @override
  String get theAppDoesNotKnowinglyCollect =>
      '本アプリは、年齢を問わず、いかなる利用者からも故意に情報を収集することはありません。';

  @override
  String get theAppQueriesPublicApisMusicbrainz =>
      'このアプリは、ジャケット、メタデータ、歌詞を取得するために、公開API（MusicBrainz/Cover Art Archive、iTunes/Apple Music、Deezer、LRCLib、lyrics.ovh、Better Lyrics）にアクセスします。検索にはローカルの音楽メタデータが使用され、ダウンロードされたコンテンツはローカルにキャッシュされます。';

  @override
  String get theAudioEngineDeterminesHowYour =>
      'オーディオエンジンは、音楽の再生方法を決定します。各オプションでは、信頼性、音質、互換性のバランスがそれぞれ異なります。';

  @override
  String get theIsochronousUsbEngineWillBe =>
      'アプリを終了すると、Flickのビットパーフェクトエンジンは停止します。';

  @override
  String get theIsochronousUsbEngineWillStay =>
      'Flickのビットパーフェクトエンジンは、アプリが終了しても動作し続けます。';

  @override
  String get theNamesShowingUpAgainAnd => '最近のキューに何度も繰り返し表示される名前。';

  @override
  String get thePosterIsNotReadyYet => 'ポスターはまだ完成していません。もう一度保存してみてください。';

  @override
  String get theTracksDominatingYourWeeklyAnd => 'あなたの週間・月間まとめを彩る楽曲たち。';

  @override
  String get thisAppIsBuiltByA =>
      'このアプリは、予算ゼロの個人開発者によって制作されました。高音質オーディオがお好きな方は、Ko-fiを通じて開発への支援をご検討ください。';

  @override
  String get thisClearsYourCurrentDayStreak =>
      'これにより、現在の連続達成日数およびアンロック済みの連続達成マイルストーンがリセットされます。この操作は元に戻すことができません。';

  @override
  String get thisDevice => 'このデバイス';

  @override
  String get thisFolderAppearsToBeEmpty => 'このフォルダは空のようです';

  @override
  String get thisMonth => '今月';

  @override
  String get thisMonthSRecap => '今月のまとめ';

  @override
  String thisRemovesAllEntriesFromMemory(Object arg1) {
    return 'これにより、メモリからすべての$arg1エントリが削除されます。';
  }

  @override
  String get thisSlowsPlaybackTo432440 =>
      'これにより、再生速度が432/440に低下し（ピッチとテンポが約1.8%低下）、ビットパーフェクトなパススルーが無効になります。音楽の音程がわずかに低くなります。意図的にA=432の調律を使用したい場合のみ、この設定を有効にしてください。';

  @override
  String get thisSongHasNoFilePath => 'この曲にはファイルパスがなく、編集することはできません。';

  @override
  String get thisSongIsMissingAlbumMetadata =>
      'この曲にはアルバムのメタデータがないため、オンラインでの照合には制限があります。';

  @override
  String get thisSongOnly => 'この曲だけ';

  @override
  String get thisWeek => '今週';

  @override
  String get thisWeekSRecap => '今週のまとめ';

  @override
  String get thisYearSRecap => '今年の振り返り';

  @override
  String get threshold => '閾値';

  @override
  String get thunderRoad => 'サンダー・ロード';

  @override
  String get time => '時間';

  @override
  String get timeShift => 'タイムシフト';

  @override
  String get timestamp => 'タイムスタンプ';

  @override
  String get tintedFromTodaySTopCover => '本日のトップカバーから抜粋';

  @override
  String get tips => 'ヒント';

  @override
  String get title => 'タイトル';

  @override
  String get toRemove => '削除するには';

  @override
  String get today => '今日';

  @override
  String get todaySRecap => '本日のまとめ';

  @override
  String get toneControls => 'トーンコントロール';

  @override
  String get tools => 'ツール';

  @override
  String get top => 'トップ';

  @override
  String get topAlbum => 'トップアルバム';

  @override
  String get topArtist => 'トップアーティスト';

  @override
  String get topArtists => 'トップアーティスト';

  @override
  String get topSongs => '人気曲';

  @override
  String get topSongs2 => '人気曲';

  @override
  String get total => '合計';

  @override
  String get track => 'トラック';

  @override
  String track2(Object arg1) {
    return 'トラック $arg1';
  }

  @override
  String get track3 => 'トラック番号 #';

  @override
  String get trackBitDepth => 'トラックビット深度';

  @override
  String get trackChannels => 'トラックチャンネル';

  @override
  String get trackConsecutiveListeningDaysAndShow => '連続再生を記録し、ポップアップを表示する';

  @override
  String get trackCount => '収録曲数';

  @override
  String get trackDsdRate => 'DSDレートを追跡する';

  @override
  String get trackNumber => 'トラック番号';

  @override
  String get trackSampleRate => 'トラックのサンプリングレート';

  @override
  String get trackThumbnails => 'トラックのサムネイル';

  @override
  String get trackTime => '走行時間';

  @override
  String get trackTimeSumsTheFullDuration => '再生時間は、記録された再生の合計時間を指します。';

  @override
  String tracks(Object _totalTracks) {
    return '$_totalTracksのトラック';
  }

  @override
  String tracks2(Object arg1) {
    return '$arg1のトラック';
  }

  @override
  String tracks3(Object arg1) {
    return '$arg1のトラック';
  }

  @override
  String tracks4(Object arg1) {
    return '$arg1のトラック';
  }

  @override
  String tracks5(Object arg1, Object arg2) {
    return '$arg1 · $arg2 トラック';
  }

  @override
  String tracks6(Object arg1) {
    return '$arg1のトラック';
  }

  @override
  String tracks7(Object trackCount, Object arg1) {
    return '$trackCount トラック • $arg1';
  }

  @override
  String tracks8(Object arg1) {
    return '$arg1のトラック';
  }

  @override
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  ) {
    return '$songCount 再生した曲、$favoriteCount お気に入りの曲、$playlistCount プレイリスト';
  }

  @override
  String tracksReadyToRevisit(Object favoritesCount) {
    return '$favoritesCount　改めて聴き直したくなる曲';
  }

  @override
  String get tracksThatFitTheQuieterSide => 'あなたの音楽の好みのうち、より落ち着いた雰囲気に合う楽曲です。';

  @override
  String get transparent => '透明';

  @override
  String get treble => '高音';

  @override
  String get trueRandomMayRepeatBeforeList => '真の乱数（リストの最後まで繰り返される場合あり）';

  @override
  String get truncate => '切り捨て';

  @override
  String get tryAdjustingYourSearchQuery => '検索クエリを調整してみてください';

  @override
  String get tryAgain => 'もう一度試してみてください';

  @override
  String get tryAnotherKeywordOrEnableMore => '別のキーワードを試すか、カテゴリをさらに有効にしてください';

  @override
  String get tryOriginalSearch => '元の検索を試す';

  @override
  String get tryPickingALocalImageIf =>
      'リリースのメタデータが一般的でない場合は、ローカルの画像を選んでみてください。';

  @override
  String get turnOff432HzTuningTo => 'クロスフェードを使用するには、432 Hzのチューニングをオフにしてください';

  @override
  String get turnOff432HzTuningTo2 => 'クロスフィードを使用するには、432 Hzのチューニングをオフにしてください';

  @override
  String get u162ByteSubslotsLlRr => 'U16 — 2バイトのサブスロット、LL|RR';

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
    return ' • $arg1ビット';
  }

  @override
  String get u324ByteSubslotsLlllRrrr => 'U32 — 4バイトのサブスロット、LLLL|RRRR（レガシー）';

  @override
  String get u8ByteInterleavedLrlr => 'U8 — バイトインターリーブ型 LRLR';

  @override
  String get u8ByteInterleavedRecommendedDefault =>
      'U8 — バイトインターリーブ、推奨されるデフォルト設定';

  @override
  String get uac2AndEqualizer => 'UAC2とイコライザー';

  @override
  String get uac2IsNotAvailableOnThis => 'このプラットフォームでは UAC2 を利用できません';

  @override
  String get uac2NotAvailableOnThisPlatform => 'このプラットフォームでは UAC2 を利用できません';

  @override
  String get uac2Preferences => 'UAC2 の設定';

  @override
  String get uac2PreferencesResetSuccessfully => 'UAC2の設定が正常にリセットされました';

  @override
  String get uiCustomization => 'UIのカスタマイズ';

  @override
  String get ultra => 'ウルトラ';

  @override
  String get unableToCheckForUpdatesRight => '現在、更新の確認を行うことができません。';

  @override
  String get unableToLoadPatchNotesRight => '現在、パッチノートを読み込めません。';

  @override
  String get unableToOpenAllFilesAccess => '「すべてのファイル」のアクセス設定を開けません';

  @override
  String get unableToOpenBatteryOptimizationSettings => 'バッテリーの最適化の設定を開けません';

  @override
  String unavailable(Object featureName) {
    return '$featureName 利用不可';
  }

  @override
  String get unavailable2 => '利用不可';

  @override
  String underruns(Object arg1) {
    return '$arg1アンダーラン';
  }

  @override
  String get undo => '元に戻す';

  @override
  String get unfavorite => '「お気に入り解除」';

  @override
  String get unfavoriteSelected => '選択した項目を「お気に入り」から外しました';

  @override
  String get uniqueArtists => 'ユニークなアーティストたち';

  @override
  String get universalCompatibility => 'あらゆる機種に対応';

  @override
  String get unknown => '不明';

  @override
  String get unknownAlbum => 'アルバム名不明';

  @override
  String get unknownArtist => '作者不詳';

  @override
  String get unknownBitrate => 'ビットレート不明';

  @override
  String get unknownFolder => '不明なフォルダ';

  @override
  String get unknownLastFmError => 'Last.fm の不明なエラー';

  @override
  String get unknownTitle => 'タイトル不明';

  @override
  String get unknownTrack => '不明なトラック';

  @override
  String unlocked(Object unlocked, Object arg1) {
    return '$unlocked / $arg1 ロック解除済み';
  }

  @override
  String unlocked3(Object _milestonesUnlocked, Object arg1) {
    return '$_milestonesUnlocked / $arg1 ロック解除済み';
  }

  @override
  String get unmute => 'ミュート解除';

  @override
  String get unreported => '未報告';

  @override
  String get unsavedChanges => '保存されていない変更';

  @override
  String get upNext => '次の曲';

  @override
  String upcomingSong(int count) {
    return '再生予定の $count 曲';
  }

  @override
  String get update => '更新';

  @override
  String get updateAvailable => 'アップデートが利用可能です';

  @override
  String get updateAvailableOnThePlayStore => 'Playストアでアップデートが利用可能です。';

  @override
  String get updateNoticeHidden => '更新通知が非表示になっています。';

  @override
  String get aNewerFlickBuildOnGithub => 'GitHubで、Flickの新しいビルドが公開されています。';

  @override
  String get betaUpdateAvailable => 'ベータ版のアップデートが利用可能になりました';

  @override
  String get betaUpdateSubtitle => 'テスト用のプレリリース版が利用可能です。';

  @override
  String get downloadBetaUpdate => 'ベータ版をダウンロード';

  @override
  String get getBetaUpdate => 'GitHubからベータ版を入手してください。';

  @override
  String get updateAvailableOnGithub => 'GitHubで更新版が利用可能です。';

  @override
  String get updateChannel => '更新チャンネル';

  @override
  String get updateChannelStable => '安定版';

  @override
  String get updateChannelStableSubtitle => '完全にリリース済みのFlickビルドのみを提供してください。';

  @override
  String get updateChannelBeta => '先行リリース';

  @override
  String get updateChannelBetaSubtitle => 'ベータ版はテスト目的でのみ提供してください。';

  @override
  String get updateChannelBoth => '安定版およびプレリリース版';

  @override
  String get updateChannelBothSubtitle => '両方のチャンネルの更新通知を表示する。';

  @override
  String updated(Object arg1) {
    return '更新済み $arg1';
  }

  @override
  String updatedAlbumArtFor(Object arg1) {
    return '「$arg1」のジャケットを更新しました。';
  }

  @override
  String updatedAlbumArtFor2(Object arg1) {
    return '「$arg1」のジャケットを更新しました。';
  }

  @override
  String get updates => '最新情報';

  @override
  String get updatesAboutAndSupport => '最新情報、サイトについて、サポート';

  @override
  String get upload => 'アップロード';

  @override
  String uploadFailed(Object arg1) {
    return 'アップロードに失敗しました（$arg1）。';
  }

  @override
  String uploadFailed2(Object e) {
    return 'アップロードに失敗しました：$e';
  }

  @override
  String get uploadLogsAsALink => 'ログをリンクとしてアップロードする？';

  @override
  String get upnpDlna => 'UPnP / DLNA';

  @override
  String get urbPacket => 'URBパケット';

  @override
  String get urbTransfer => 'URBの送金';

  @override
  String get urbanEchoes => 'アーバン・エコーズ';

  @override
  String get usbAudioClass20Devices =>
      'USBオーディオクラス2.0対応デバイス（外付けDAC/アンプ）をローカルで利用し、ビットパーフェクトなオーディオ再生を実現します。USBデバイスの情報は外部へ送信されません。';

  @override
  String get usbAudioDevice => 'USBオーディオデバイス';

  @override
  String get usbAudioDevices => 'USBオーディオデバイス';

  @override
  String get usbAudioError => 'USBオーディオエラー';

  @override
  String get usbAudioUac2 => 'USBオーディオ (UAC2)';

  @override
  String get usbBufferDelay => 'USBバッファ遅延';

  @override
  String usbBufferDelayEstimate(int ms) {
    return '≈ $ms ms';
  }

  @override
  String get usbBufferDelayNote =>
      'Flick の USB バッファにキューイングされた音声の推定値です。Android の処理、USB 転送、DAC の遅延は含みません。';

  @override
  String get usbDacAutoBitPerfectOffers =>
      'USB DACの「オート・ビットパーフェクト」機能にはリセット機能があります。';

  @override
  String get usbDacsHeadphonesAndReferenceGear =>
      '再生品質をテストし、向上させるためのUSB DAC、ヘッドホン、およびリファレンス機器。';

  @override
  String get usbDeviceAccess => 'USBデバイスのアクセス';

  @override
  String get usbNotConnected => 'USBが接続されていません';

  @override
  String get usbRouteVolume => 'USB ルートボリューム';

  @override
  String get usbStorageNotConnected => 'USBストレージが接続されていません';

  @override
  String get usbVolume => 'USBボリューム';

  @override
  String get usbVolumeInSettings => '「設定」の「USBボリューム」';

  @override
  String get usbVolumeOnHome => 'ホーム画面のUSBボリューム';

  @override
  String get useAFixed48khz16bitOutput => '互換性を優先するため、出力は48kHz/16ビットに固定する';

  @override
  String get useAaudioDirectlyLowestLatencyOn =>
      'AAudioを直接使用してください。Android 8.1以降では、レイテンシーが最小限に抑えられます。';

  @override
  String get useAlbumArtAsBackground => 'ジャケットを背景として使用する';

  @override
  String get useAutoSource => '「自動ソース」を使用する';

  @override
  String get useCurrentTime => '現在時刻を使用する';

  @override
  String get useExistingFile => '既存のファイルを使用する';

  @override
  String get useExistingFileInTheLyrics =>
      '- 歌詞パネルの「既存のファイルを使用」を選択すると、`.lrc`、`.txt`、または`.xml` ファイルがリンクされます。\n- 一部の行にタイムスタンプが設定されていない場合、Flick はそのタイムスタンプを自動的に入力します。\n- 保存操作を行うと、可能な場合は曲の横に書き込まれます。そうでない場合は、Flick がリンクされたコピーを保存します。';

  @override
  String get useFilesystemLevelScanningInsteadOf =>
      'タグの精度を最大限に高めるには、MediaStoreの代わりにファイルシステムレベルのスキャンを使用してください';

  @override
  String get useMmSsCcEG => 'mm:ss.cc の形式を使用してください（例：01:23.45）';

  @override
  String get useTheCurrentAudioFileS => '歌詞を内部に保存する際は、現在のオーディオファイルの名前を使用する';

  @override
  String get useTheDefaultMonochromeTheme => 'デフォルトのモノクロテーマを使用します。';

  @override
  String get useTheHighestFixedOutputRate => '利用可能な最も高い固定出力レートとビット深度を使用する';

  @override
  String get useTheLegacyOpenslEsBackend =>
      '従来の OpenSL ES バックエンドを使用します。古いデバイスや問題のあるデバイスに対するフォールバックのトラブルシューティングです。';

  @override
  String get useTheListSongsBrowser => '「リストの曲」ブラウザを使用する';

  @override
  String get useTheOrbitalSongsBrowser => '「Orbital Songs」ブラウザを使用する';

  @override
  String get useTheVerifiedDirectUsbPath =>
      '検証済みの直接USB接続を使用し、外付けUSB DACでのビットパーフェクト再生を妨げる可能性のあるソフトウェアによるDSP制御を無効にしてください。';

  @override
  String get userToken => 'ユーザートークン';

  @override
  String get username => 'ユーザー名';

  @override
  String using(Object arg1) {
    return '$arg1の使用';
  }

  @override
  String using2(Object arg1) {
    return '$arg1の使用';
  }

  @override
  String get variableBitrateLowLatency => '可変ビットレート、低遅延';

  @override
  String get variousArtists2 => 'アーティスト：Various Artists';

  @override
  String get velvetNoir => 'ベルベット・ノワール';

  @override
  String get vendorId => 'ベンダーID';

  @override
  String get verboseDartRustAndCrashLogs => 'Dart、Rust、およびクラッシュログの詳細情報';

  @override
  String get verified => '認証済み';

  @override
  String version(Object kAppVersion) {
    return 'バージョン $kAppVersion';
  }

  @override
  String version2(Object arg1) {
    return 'バージョン $arg1';
  }

  @override
  String get verticalBarsClassicSpectrumAnalyzer => '縦棒 — 従来のスペクトラムアナライザ';

  @override
  String get verticalBarsThatAnimateAcrossThe => '画面を横切って動く縦のバー。';

  @override
  String get verticalPosition => '垂直位置';

  @override
  String get vibrant => '活気あふれる';

  @override
  String get viewAsGrid => 'グリッド表示';

  @override
  String get viewAsList => 'リスト表示';

  @override
  String get viewMetadata => 'メタデータを表示';

  @override
  String get viewOnboarding => 'オンボーディングを表示';

  @override
  String get viewQueue => 'キューを表示';

  @override
  String get visualizer => 'ビジュアライザー';

  @override
  String get visualizerAlbumColorsDescription =>
      'アルバムのジャケットの色に合わせてください。色が不明な場合はモノクロにしてください。';

  @override
  String get visualizerAnimationsOffApp =>
      'Flickではアニメーションがオフになっています。「設定」→「インターフェース」→「アニメーション」でオンにすると、ビジュアライザーにアニメーションが表示されます。';

  @override
  String get visualizerAnimationsOffSystem =>
      'Androidのアクセシビリティ設定で「アニメーションを非表示」がオンになっています。アニメーションを再びオンにするまで、ビジュアライザーは静止したままになります。';

  @override
  String get visualizerAnimationsOffTitle => 'ビジュアライザーが一時停止しています';

  @override
  String get visualizerUnavailableBitPerfectTitle =>
      'ビットパーフェクトモードではビジュアライザーが利用できません';

  @override
  String get visualizerUnavailableBitPerfectBody =>
      'ビットパーフェクトでは、元のオーディオがDACに直接送信されるため、Flickが分析すべき処理済みのストリームは存在しません。Flickのハイクオリティエンジンに切り替えると、ライブビジュアライザーをご利用いただけます。';

  @override
  String get visualizerSwitchToHighQuality => 'Flickのハイクオリティエンジンに切り替える';

  @override
  String get visualizerKeepBitPerfect => 'ビット単位で正確に保持する';

  @override
  String get visualizerSourceLiveFft => '出典：Live FFT (Rust)';

  @override
  String get visualizerSourceRustBody =>
      'FlickのハイクオリティエンジンのPCMストリームから算出されます。マイクの権限は必要ありません。';

  @override
  String get visualizerSourceLiveAndroid => '出典：Live（Android）';

  @override
  String get visualizerSourceUnavailable => '出典：不明';

  @override
  String get visualizerSourceDsdUnavailable => '出典：DSDについては不明';

  @override
  String get visualizerStandardMicTitle => 'マイクの許可が必要です';

  @override
  String get visualizerStandardMicBody =>
      'Androidのビジュアライザーは、標準（just_audio）の出力ミックスを読み取ります。Flickはオーディオを録音・保存しません。FlickのハイクオリティエンジンはFlick独自のFFTを使用するため、この権限は必要ありません。';

  @override
  String get visualizerUnavailableDsdTitle => 'DSDではビジュアライザーが利用できません';

  @override
  String get visualizerUnavailableDsdBody =>
      'ネイティブおよびDoP形式のDSDはDACに直接送信されるため、解析対象となるPCMストリームは存在しません。PCMトラックの場合、ビジュアライザーが表示されます。';

  @override
  String get visualizerPermissionDenied =>
      'マイクのアクセス許可が拒否されました。この許可がないと、Androidのビジュアライザーは標準（just_audio）の出力を読み取ることができません。';

  @override
  String get visualizerPausedBitPerfect =>
      'ビットパーフェクトな出力を得るため、ビジュアライザーを一時停止しました。';

  @override
  String get visualizerPausedDsd => 'DSD再生のため、ビジュアライザーが一時停止しました。';

  @override
  String get visualizerBlocks => '色あせたブロック';

  @override
  String get visualizerBlocksDescription => '柔らかくフェードアウトする尾を引くセグメント化されたバー';

  @override
  String get visualizerColors => '色';

  @override
  String get visualizerMonochrome => 'モノクロ';

  @override
  String get visualizerMonochromeDescription => '白とグレー。アルバムのジャケットとは関係なく';

  @override
  String get visualizerRainbow => 'レインボー';

  @override
  String get visualizerRainbowDescription => 'ビジュアライザーに広がる色彩のスペクトル';

  @override
  String get visuals => 'ビジュアル';

  @override
  String get volume => '音量';

  @override
  String get volumeControl => '音量調節';

  @override
  String get volumeDipsWhileNotificationSoundsPlay => '通知音が鳴っている間、音量が下がる';

  @override
  String get volumeIsFixedWhileBitPerfect =>
      'ビットパーフェクトパススルー中は、FlickではUSBハードウェアの音量調整機能が利用できないため、音量は固定されます。デバイスのコントロールを使用するか、ビットパーフェクトを無効にしてPCMを再生し、ソフトウェアで音量を調整してください。';

  @override
  String get volumeIsFixedWhileBitPerfect2 =>
      'ビットパーフェクトパススルー中は、FlickではUSBハードウェアの音量調整機能が利用できないため、音量は固定されます。デバイスのコントロールを使用するか、ビットパーフェクトを無効にしてPCMを再生し、ソフトウェアで音量を調整してください。';

  @override
  String get directUsbFormatNotice =>
      'ダイレクトUSB DACが登録されています。ダイレクトUSBは、Androidのミキサーおよびシステム音量をバイパスします。表示されているフォーマットは、要求されたコンテンツのフォーマットであり、測定されたDACの出力レートではありません。';

  @override
  String get usbVolumeSafetyPaused =>
      'DACの音量を確認できませんでした。「再生」ボタンを押して、音量を下げた状態で再試行してください。それでも失敗する場合は、DACを再接続してください。';

  @override
  String get usbHardwareVolumeUnavailable =>
      'Flick では、USB ハードウェアの音量調節機能は利用できません。ビットパーフェクトなパススルー中は、デバイスの物理的な操作ボタンを使用してください。ソフトウェアによる音量調節を行う場合は、ビットパーフェクト機能を無効にして PCM を再生してください。';

  @override
  String usbHardwareVolumeError(String reason) {
    return 'USBハードウェアボリューム：$reason';
  }

  @override
  String wAgo(Object arg1) {
    return '$arg1週間前';
  }

  @override
  String get waitingForBrowserAuthorization => 'ブラウザによる認証を待機中...';

  @override
  String get waitingForPlayback => '再生待ち';

  @override
  String was(Object arg1) {
    return '元：$arg1';
  }

  @override
  String get wave => 'Wave';

  @override
  String get waveform => '波形';

  @override
  String get waveformHeight => '波形の高さ';

  @override
  String get waveformHeightDescription => '波形バーの表示高さを調整します。';

  @override
  String get waveformSeekbar => '波形シークバー';

  @override
  String weLlKeepTheBestQuality(int count) {
    return '各グループで最高品質のバージョン（ジャケットがあるもの、次にビットレートが最も高いもの）を保持し、$count個のコピーを削除します。ディスク上のファイルは削除されません。';
  }

  @override
  String weLlKeepYourCheckedVersion(int kept, int removed) {
    return '$kept個のチェック済みバージョンを保持し、残りの$removed個のコピーをライブラリから削除します。ディスク上のオーディオファイルは削除されません。';
  }

  @override
  String get webdav => 'WebDAV';

  @override
  String get weekly => '週';

  @override
  String get welcomeBackLetSStartA => 'お帰りなさい。さあ、連勝を始めましょう。';

  @override
  String get welcomeToFlick => 'Flickへようこそ！';

  @override
  String get whatItShows => '何が示されているか';

  @override
  String get whatSNew => '新着情報';

  @override
  String get whenBitPerfectOutputIs =>
      'ビットパーフェクト出力が有効になっている場合、カプセルにはDACへ送信されているサンプリングレートとビット深度が表示されます。';

  @override
  String get whenYouPlayOverBluetoothAndroid =>
      'Bluetooth経由で再生する場合、Androidはヘッドフォンやスピーカーとコーデックをネゴシエートします。';

  @override
  String get whereShouldTheLrcFileBe => '.lrc ファイルはどこに保存すればよいですか？';

  @override
  String get whereTheFocalSongSitsVertically => 'その曲の焦点となる部分が縦方向にどこに位置するか';

  @override
  String get whereYourMoneyGoes => 'お金の行き先';

  @override
  String get whisperWorld => 'ウィスパー・ワールド';

  @override
  String get whisperedSecrets => 'ささやかれた秘密';

  @override
  String get white => '白';

  @override
  String get wholeAlbum => 'アルバム全曲';

  @override
  String get whyDonate => '寄付をする理由';

  @override
  String wide(Object amount) {
    return '$amount幅％';
  }

  @override
  String get widgets => 'ウィジェット';

  @override
  String get width => '幅';

  @override
  String get wildWeather => '荒天';

  @override
  String get willBeRemoved => '削除されます';

  @override
  String get willKeep => '引き続き';

  @override
  String get wiredOutput => '有線出力';

  @override
  String word(Object arg1, Object arg2) {
    return 'Word $arg1 · \"$arg2\"';
  }

  @override
  String word2(Object arg1, Object token) {
    return 'Word $arg1 · \"$token\"';
  }

  @override
  String get wordSync => 'Word Sync';

  @override
  String get wordSyncModeKaraoke => 'ワードシンクモード（カラオケ）';

  @override
  String wordTimelineLine(Object arg1) {
    return 'Wordのタイムライン・行 $arg1';
  }

  @override
  String get wrapAroundAndQueueBehavior => 'ラップアラウンドとキューの挙動';

  @override
  String get wrapAroundQueue => 'ラップアラウンド・キュー';

  @override
  String get writeADescription => '説明文を作成してください';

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
    return '$arg1年前';
  }

  @override
  String get year => '年';

  @override
  String get releaseYear => 'リリース年';

  @override
  String get yearly => '年';

  @override
  String get yesterday => '昨日';

  @override
  String get youAlreadyHaveTheLatestFlick => 'すでに最新のFlickがインストールされています';

  @override
  String get youAlreadyHaveTheLatestPlay => 'すでにPlayストアの最新版を入手済みです';

  @override
  String get youCanAlsoChangeTheCodec =>
      'また、Androidの「開発者向けオプション」にある「Bluetoothオーディオコーデック」でコーデックを変更することもできます。';

  @override
  String get youCustomizedWhichVersionsToKeep =>
      'どのバージョンを残すかをカスタマイズしましたね。いいですね。すべて自分でコントロールできています。';

  @override
  String get youHaveUnsavedChangesAreYou => '保存されていない変更があります。これらを破棄してもよろしいですか？';

  @override
  String get youHaveUnsavedLyricEditsLeave =>
      '保存されていない歌詞の編集内容があります。保存せずにSync Studioを終了しますか？';

  @override
  String get youReOffline => 'オフラインになっています';

  @override
  String get youReOfflineSomeOnlineFeatures =>
      '現在、オフラインです。一部のオンライン機能が利用できない場合があります。';

  @override
  String get youVeHitTheThresholdKeep => '目標のラインに達しましたね。このまま頑張ってください！';

  @override
  String get yourCollectionAtAGlance => 'コレクションの概要';

  @override
  String get yourCustomCollections => 'あなただけのコレクション';

  @override
  String get yourHeaviestRotationRightNow => '現在、最も頻繁に再生している曲';

  @override
  String get yourLatestLibraryScans => '最新のライブラリのスキャン結果';

  @override
  String get yourLibrary => 'ライブラリ';

  @override
  String get yourLibraryAtAGlance => 'ライブラリの概要';

  @override
  String get yourLibraryIsTidyWeLl =>
      'お手元のライブラリは整理されています。次回のスキャン後に新たな重複が検出された場合は、お知らせいたします。';

  @override
  String get yourListeningHistoryIsStillYours =>
      '再生履歴は引き続き保存されています。もう一度読み込んでみてください。';

  @override
  String get yourListensWillRemainOnListenbrainz =>
      'ListenBrainzには再生履歴が残りますが、Flickからの送信は停止されます。';

  @override
  String get yourLogsAreUploadedToDpaste =>
      'ログは、30日後に有効期限が切れる非公開リンクとして dpaste.com にアップロードされます。リンクを共有した相手なら誰でもログを読むことができます。ログにはファイルパスやデバイスの詳細情報が含まれている場合があります。';

  @override
  String get yourMonthlyRecapNeedsABit =>
      '今月の月次まとめは、いつもより少し時間をかけてじっくりと聴く必要があります。';

  @override
  String get yourMostReplayedTrack => '最も再生回数の多い曲';

  @override
  String get yourMusicIsBeingScrobbled => 'あなたの音楽がスロボールされています';

  @override
  String get yourMusicIsBeingSubmitted => '音楽の投稿が行われています';

  @override
  String get yourMusicOnRepeat => 'あなたの音楽。リピート再生。';

  @override
  String get yourNewAudioEngineIsReady =>
      '新しいオーディオエンジンが準備できました。Flickを再起動して適用してください。';

  @override
  String get yourNextFavoriteIsWaiting => 'あなたのお気に入りの次の一品が、あなたを待っています。';

  @override
  String get yourNextFavoriteNisWaiting => '次に気に入る一品が\nあなたを待っています。';

  @override
  String get yourPlaylists => 'プレイリスト';

  @override
  String get yourScrobblingHistoryWillRemainOn =>
      'スロボリングの履歴はLast.fmに残りますが、Flickからのスロボリング送信は停止されます。';

  @override
  String get yourSessionHistory => 'セッション履歴';

  @override
  String get yourWeeklyRecapAppearsOnceYou => '今週の再生を開始すると、週間まとめが表示されます。';

  @override
  String get eqPresetUnsupportedSettings =>
      'このプリセットでは、サポートされていない値、フィルターの種類、またはバンド数が使用されています。';

  @override
  String eqPresetInvalidFilter(String line) {
    return '無効なフィルタ行：$line';
  }

  @override
  String eqPresetUnsupportedFilter(String type) {
    return 'サポートされていないフィルタタイプ：$type';
  }

  @override
  String eqPresetDuplicateFilter(String number) {
    return '重複するフィルター番号：$number';
  }

  @override
  String eqPresetMissingGain(String number) {
    return 'フィルター$numberのゲイン値が設定されていません。';
  }

  @override
  String eqPresetValueAdjusted(String field, String value, String adjusted) {
    return '$field：$valueが$adjustedに合わせて調整されました';
  }

  @override
  String get yourYearlyRecapFillsInAs =>
      '1年を通して聴き続けるうちに、その年の振り返りが自然と形になっていきます。';

  @override
  String get audioAnalysis => '音声分析';

  @override
  String get audioAnalysisSubtitle => 'ソースファイルからの読み取り専用測定値。';

  @override
  String get analyzeTrack => 'トラックを分析する';

  @override
  String get analyzeTrackDescription =>
      'ソースファイルからレベル、音量、スペクトルを測定します。再生内容やタグは変更されません。';

  @override
  String get audioAnalysisAnalyzing => '分析中…';

  @override
  String get audioAnalysisCancel => 'キャンセル';

  @override
  String get audioAnalysisCancelled => '分析がキャンセルされました。';

  @override
  String get audioAnalysisBusy => '別のトラック分析がまだ実行中です。しばらくしてからもう一度お試しください。';

  @override
  String get audioAnalysisRetry => '再度分析する';

  @override
  String get audioAnalysisFailed => '分析に失敗しました。ファイルが読み取れない可能性があります。';

  @override
  String get audioAnalysisUnsupportedFormat => 'この形式は、現時点ではソース分析ではサポートされていません。';

  @override
  String get audioAnalysisUnsupportedMultichannel =>
      'ソースの分析では、モノラルおよびステレオのファイルのみがサポートされています。';

  @override
  String get audioAnalysisUnavailable => 'このトラックについては分析結果がありません。';

  @override
  String get audioAnalysisNoAudioStream => 'デコード可能なオーディオストリームが見つかりませんでした。';

  @override
  String get audioAnalysisUnreadable => 'ファイルを開くことができませんでした。';

  @override
  String get audioAnalysisNoSamples => 'このファイルには音声サンプルは含まれていません。';

  @override
  String get audioAnalysisLocalOnly => 'ソース分析は、ローカルファイルに対してのみ利用可能です。';

  @override
  String get audioAnalysisCueUnsupported =>
      'CUEトラックはまだサポートされていません。代わりにソースファイルを解析してください。';

  @override
  String get audioAnalysisDocumentProviderUnsupported =>
      'ドキュメントプロバイダを介して開かれたファイルは分析できません。';

  @override
  String get audioAnalysisFileSection => 'ファイル';

  @override
  String get audioAnalysisLevelsSection => 'レベル';

  @override
  String get audioAnalysisLoudnessSection => '音量';

  @override
  String get audioAnalysisSilenceSection => '沈黙';

  @override
  String get audioAnalysisReplayGainSection => 'ReplayGain';

  @override
  String get audioAnalysisSpectrogramSection => 'スペクトログラム';

  @override
  String get audioAnalysisDuration => 'デコードされた期間';

  @override
  String get audioAnalysisFileSize => 'ファイルサイズ';

  @override
  String get audioAnalysisPeak => 'ピーク';

  @override
  String get audioAnalysisRms => 'RMS';

  @override
  String get audioAnalysisCrest => '振幅比';

  @override
  String get audioAnalysisBalance => 'バランス';

  @override
  String get audioAnalysisSideMid => 'サイド／ミッド';

  @override
  String get audioAnalysisIntegratedLoudness => '統合音量';

  @override
  String get audioAnalysisLoudnessRange => '音量範囲';

  @override
  String get audioAnalysisTruePeak => '真のピーク';

  @override
  String get audioAnalysisHeadroom => 'トゥルーピーク・ヘッドルーム';

  @override
  String get audioAnalysisDynamicRange => 'ダイナミックレンジ（推定値）';

  @override
  String get audioAnalysisSuggestedGain => '推奨トラックゲイン';

  @override
  String audioAnalysisSuggestedGainTarget(String target) {
    return '$targetのLUFSターゲット用。あくまで参考情報であり、適用されることはありません。';
  }

  @override
  String get audioAnalysisClipping => 'クリッピングのサンプル確認';

  @override
  String get audioAnalysisClippingNone => 'なし';

  @override
  String audioAnalysisClippingCount(int count) {
    return 'フルスケール以上のサンプル：$count個';
  }

  @override
  String get audioAnalysisLeadingSilence => '沈黙を導く';

  @override
  String get audioAnalysisTrailingSilence => '続く沈黙';

  @override
  String get audioAnalysisAllSilent => 'トラック全体が静寂閾値（−60 dBFS）を下回っています。';

  @override
  String get audioAnalysisReplayGainTag => 'タグゲイン';

  @override
  String get audioAnalysisReplayGainPeak => 'タグのピーク';

  @override
  String get audioAnalysisNoTag => 'ReplayGainタグなし';

  @override
  String get audioAnalysisNotApplied => 'これらの測定値にはタグが適用されていません。';

  @override
  String get audioAnalysisSpectrogramUnavailable => 'スペクトログラムを作成するには音声が不十分です。';

  @override
  String get audioAnalysisSpectrogramCaption => '0 dBFS ～ −120 dBFS · トラック全体';

  @override
  String get audioAnalysisSourceNote =>
      '別のソースファイルのデコード結果に基づいて測定されています。一部のフォーマットにはデコーダーによるパディングが含まれており、再生時間や無音部分の測定値に影響を与える可能性があります。再生、DSP、およびタグには変更はありません。';

  @override
  String get integrationsPrivacyNoteTitle => 'これらのサービスが受け取るもの';

  @override
  String get integrationsPrivacyNoteSubtitle =>
      'オンにしたもののみ表示されます。詳細を見るにはタップしてください。';

  @override
  String get integrationsPrivacySheetTitle => 'このデバイスから何が排出されるのか';

  @override
  String get integrationsPrivacyIntro =>
      'Flickにはアカウントもクラウド機能もありません。データは、ユーザーが接続したサービスにのみ送信されます。';

  @override
  String get integrationsLastFmHeading => 'Last.fm';

  @override
  String get integrationsLastFmBody =>
      'スロボブルを行うと、Flickは曲名、アーティスト名、アルバム名、再生時間をLast.fmに送信します。ログインキーは、この端末に暗号化された状態で保存されます。';

  @override
  String get integrationsListenBrainzHeading => 'ListenBrainz';

  @override
  String get integrationsListenBrainzBody =>
      '再生すると、Flickは同じ再生情報をListenBrainzに送信します。トークンはこの端末に暗号化された状態で保存されます。';

  @override
  String get integrationsAppleMusicHeading => 'Apple Musicの楽曲カタログ';

  @override
  String get integrationsAppleMusicBody =>
      'Flickがアートワークやメタデータを検索する際、アルバム名、アーティスト名、曲名がAppleに送信されます。Appleアカウントやパスワードは使用されません。';

  @override
  String get integrationsDisconnectHeading => '接続を解除した後';

  @override
  String get integrationsDisconnectBody =>
      'Flickは新しいデータの送信を停止します。過去のスクロブルは、サービス上で削除するまで残ります。';

  @override
  String get networkPrivacyNoteTitle => '接続の仕組み';

  @override
  String get networkPrivacyNoteSubtitle => '直接接続、ログイン情報の保存。詳細はこちらをタップしてください。';

  @override
  String get networkPrivacySheetTitle => 'お客様のサーバー、お客様のデータ';

  @override
  String get networkPrivacyIntro =>
      'Flickは、ユーザーが追加したサーバーに直接接続します。Flickのサーバーを経由するデータは一切ありません。';

  @override
  String get networkCredentialsHeading => 'ログイン';

  @override
  String get networkCredentialsBody =>
      'ユーザー名、パスワード、およびアクセストークンは、このスマートフォン上に平文ではなく、暗号化された状態で保存されています。';

  @override
  String get networkLibraryHeading => 'ライブラリ';

  @override
  String get networkLibraryBody =>
      '同期により、曲の詳細情報やアートワークがこの携帯電話にコピーされます。音声データはサーバー上に残ったまま、ネットワーク経由で再生されます。';

  @override
  String get networkHttpHeading => 'プレーンHTTP';

  @override
  String get networkHttpBody =>
      'HTTP を使用すると、そのネットワーク上の他のユーザーに、ログイン情報や通信内容が読み取られる可能性があります。サーバーが HTTPS をサポートしている場合は、HTTPS を使用してください。HTTP の使用は、信頼できるネットワークに限定してください。';

  @override
  String get networkRemovalHeading => 'サーバーの削除';

  @override
  String get networkRemovalBody =>
      'これを削除すると、このスマートフォンに保存されているサインイン情報と同期された曲が削除されます。サーバー上のデータには一切変更が加わらない点にご注意ください。';

  @override
  String get networkBackupHeading => 'バックアップと転送';

  @override
  String get networkBackupBody =>
      'Androidのバックアップや端末間データ移行の際、保存済みのログイン情報とFlickのデータベースはスキップされます。新しい端末でサーバーを再度追加してください。音楽データはサーバー上に残ります。';

  @override
  String get castPrivacyNoteTitle => '受信機から見えるもの';

  @override
  String get castPrivacyNoteSubtitle => 'パスワードではなく、一時的なリンクです。詳細を見るにはタップしてください。';

  @override
  String get castPrivacySheetTitle => 'キャスティングによるアクセス処理の方法';

  @override
  String get castPrivacyIntro => '「キャスト」機能を使用すると、このスマホの再生内容を、選択したデバイスに送信できます。';

  @override
  String get castLinkHeading => 'サインイン済みのサーバー';

  @override
  String get castLinkBody =>
      '受信側は、この端末から現在のトラックに関する一時的なリンクを受け取ります。サーバーのパスワードやトークンが渡されることは一切ありません。';

  @override
  String get castOpenHeading => 'オープンソース';

  @override
  String get castOpenBody =>
      'UPnPおよびTidalの楽曲は、そのソースから直接読み込まれます。サーバーへのログイン情報は使用されません。';

  @override
  String get castDownloadHeading => '再生前';

  @override
  String get castDownloadBody =>
      'ログイン済みのサーバーからのトラックは、受信側がサーバーへのログイン機能を利用できないため、配信開始前に完全にダウンロードされる場合があります。';

  @override
  String get castStopHeading => '停止';

  @override
  String get castStopBody => 'トラックを切り替えたり、キャストを停止したり、接続を解除したりすると、古いリンクが閉じられます。';

  @override
  String get discordRichPresence => 'Discordのリッチプレゼンス';

  @override
  String get discordRichPresenceSubtitle =>
      'Discordのプロフィールで、今聴いている曲を表示しましょう。詳細や設定手順については、タップしてください。';

  @override
  String get discordPresenceSheetIntro =>
      'Discordのプロフィールに、現在再生中の曲、アーティスト、アルバム、ジャケット画像、および再生時間を表示しましょう。';

  @override
  String get discordPresenceSetupHeading => 'セットアップ';

  @override
  String get discordPresenceSetupBody =>
      '1. DiscordのAndroidアプリをインストールし、このデバイスでサインインします。\n2. Flickで楽曲を再生します。\n3. Discordのリッチプレゼンスを有効にします。\n4. Discordのプロフィールを開いて確認します。再生を一時停止または停止すると、表示が消えます。\n\n利用できない状態が続く場合は、このビルドが Discord Social SDK なしでコンパイルされています。カスタムビルドには、discord_partner_sdk.aar（Social SDK 1.10.18247 以降。2026年11月時点での最新バージョンは 1.11.24259）と Discord アプリケーション ID が必要です。';

  @override
  String get discordPresenceHowItWorksHeading => '仕組み';

  @override
  String get discordPresenceHowItWorksBody =>
      'このデバイスにDiscordのAndroidアプリをインストールしてログインしてください。楽曲を再生してから、この機能をオンにしてください。Discordのプロフィール画面に、楽曲名、アーティスト名、アルバム名、ジャケット、経過時間が表示されます。一時停止または停止すると、表示が消えます。';

  @override
  String get discordPresencePrivacyHeading => 'プライバシー';

  @override
  String get discordPresenceDocsHeading => 'Discordの公式ドキュメント';

  @override
  String get discordPresenceDocsMobileLabel => 'モバイル版Discord Social SDK';

  @override
  String get discordPresenceDocsPresenceLabel => '認証なしでのリッチプレゼンス';

  @override
  String get discordPresenceDocsReleasesLabel => 'Social SDK リリースノート';

  @override
  String get integrationsDiscordHeading => 'Discord';

  @override
  String get integrationsDiscordBody =>
      '再生中は、FlickがDiscordに現在の曲、アーティスト、アルバム、ジャケット、およびリアルタイムの経過時間を送信します。ジャケットがデバイス上にのみ保存されている場合、Flickは公開されているApple iTunes Search APIでアルバムを検索します。この機能をオンにするまでは、何も送信されません。';

  @override
  String get showOutlineBorders => '外枠を表示する';

  @override
  String get showOutlineBordersDescription => 'カード、バー、コントロールの周囲に枠線を引く';

  @override
  String get outlineBordersDisabledGlobally =>
      'まず、インターフェース設定で「アウトラインの境界線を表示」をオンにしてください。';

  @override
  String get networkIntegrations => 'ネットワーク統合';

  @override
  String get networkIntegrationsBody =>
      'オプションの連携機能により、有効にしたサービス（Last.fm、ListenBrainz、Tidal、Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB サーバー、LRCLib 歌詞、Discord Rich Presence、およびキャスト受信機）にデータを直接送信します。 これらのサービスには、機能に必要なリクエストデータに加え、IPアドレスやリクエスト時刻などの標準的な技術データが送信されます。Flickは、ユーザーのライブラリや再生データを受け取るサーバーを運営していません。';

  @override
  String get otherDevicePermissions => 'その他のデバイスの権限';

  @override
  String get otherDevicePermissionsBody =>
      '通知とフォアグラウンドサービスにより、再生が継続され、操作ボタンが表示されます。Bluetoothへのアクセス権限は、接続されたデバイスやコーデックを報告するために使用されます。オーバーレイ権限は、フローティングミニプレーヤーの動作を可能にするために使用されます。マイクへのアクセス権限は、ビジュアライザーおよびオプトイン方式のApp Routerによる再生キャプチャにのみ使用され、マイクからの録音には一切使用されません。 メディア投影は、オプトイン方式のApp Routerによるキャプチャにのみ使用されます。オプションの権限は拒否することも可能ですが、その場合、一部の機能が利用できなくなります。';

  @override
  String get privacyContact => 'お問い合わせ';

  @override
  String get privacyContactBody =>
      'ご質問やご不明な点がありますか？ 問題や具体的な改善案については「Issue」を、自由な議論については「Discussion」を、github.com/moss-apps/Flick で作成してください。また、moss_apps@proton.me 宛てにメールをお送りいただくことも可能です。セキュリティ上の脆弱性については、SECURITY.md に記載されている非公開の報告プロセスをご利用ください。';

  @override
  String get hearingSafetyTitle => 'お客様の安全のため、音量を下げました';

  @override
  String hearingSafetyBodyPercent(int percent) {
    return 'Flickは、お客様の聴覚を保護するため、このデバイスの音量を$percent％に設定しました。音量はいつでも上げることができます。';
  }

  @override
  String hearingSafetyBodyPercentDb(int percent, String db) {
    return 'Flickは、お客様の聴覚を保護するため、このデバイスの音量を$percent%（$db dB）に設定しました。音量はいつでも上げることができます。';
  }

  @override
  String get hearingSafetyGotIt => '了解しました';

  @override
  String get usbDacCompatibility => 'USB DAC の互換性';

  @override
  String get usbDacCompatibilitySubtitle => 'ユーザーが Flick でテストした DAC を確認';

  @override
  String get usbDacCompatibilityScope =>
      'Discord と GitHub からのコミュニティ報告です。結果はデバイス、ファームウェア、再生モードによって異なる場合があります。リストにない DAC も動作する可能性があります。';

  @override
  String get usbDacCompatibilityReportedWorking => '動作報告あり';

  @override
  String usbDacCompatibilityReportedOn(String devices) {
    return '$devices での報告';
  }

  @override
  String usbDacCompatibilityStereoReport(String mode, String device) {
    return '$device でのステレオ $mode';
  }

  @override
  String get usbDacCompatibilityReportDetails =>
      '結果を報告するときは、DAC のモデル、お使いのデバイスと Android のバージョン、Flick のバージョン、再生モード（PCM、DoP、ネイティブ DSD）、および起きたことを含めてください。';

  @override
  String get usbDacCompatibilityShareResult => '結果を共有';

  @override
  String get usbDacCompatibilityMyDacWorks => 'DAC は動作する';

  @override
  String get usbDacCompatibilityMyDacDoesNotWork => 'DAC が動作しない';

  @override
  String get usbDacCompatibilityGitHubDiscussions => 'GitHub Discussions';

  @override
  String get usbDacCompatibilityGitHubIssues => 'GitHub Issues';

  @override
  String experimentalDsdTitle(String rate) {
    return '実験的な $rate 再生';
  }

  @override
  String experimentalDsdBody(String rate) {
    return 'Flick は $rate ソースをデコードできますが、この解像度での再生は対応ハードウェアでまだ検証されていません。';
  }

  @override
  String get experimentalDsdSymptoms =>
      '音切れ、歪み、または無音が発生する可能性があります。続行する前に低い音量から始めてください。';

  @override
  String experimentalDsdOncePerResolution(String rate) {
    return 'この警告は $rate について 1 回だけ表示されます。キャンセルした場合、次に $rate トラックを再生するときに再び確認されます。';
  }

  @override
  String get experimentalDsdCancel => 'キャンセル';

  @override
  String get experimentalDsdContinue => 'そのまま再生';

  @override
  String get experimentalDsdBadge => '実験的';

  @override
  String get experimentalDsdSignalPathHint =>
      'この解像度での再生はハードウェアでまだ検証されていません。タップして詳細を表示します。';

  @override
  String experimentalDsdAutoPlayNotice(String rate) {
    return '$rate は実験的機能であり、ハードウェアで検証されていません。';
  }

  @override
  String get experimentalDsdDetails => '詳細';

  @override
  String get tvListeningTitle => 'TV リスニング';

  @override
  String get tvListeningSubtitle =>
      '実験的 · ローカルネットワーク経由で TV オーディオを受信し、有線イヤフォンで再生します。';

  @override
  String get tvListeningReceiverSection => 'レシーバー';

  @override
  String get tvListeningStatusSection => 'ステータス';

  @override
  String get tvListeningSession => 'セッション';

  @override
  String get tvListeningHelpSection => '知っておきたいこと';

  @override
  String get tvListeningStart => 'リスニングを開始';

  @override
  String get tvListeningStop => 'リスニングを停止';

  @override
  String get tvListeningStarting => 'レシーバーを起動中…';

  @override
  String get tvListeningWaiting => 'TV リレーを待機中';

  @override
  String get tvListeningReceiving => 'TV オーディオを受信中';

  @override
  String get tvListeningStopping => '停止中…';

  @override
  String get tvListeningStopped => 'リスニング停止中';

  @override
  String get tvListeningError => 'TV リスニングがエラーで停止しました';

  @override
  String get tvListeningWiredOutput => '有線出力';

  @override
  String get tvListeningWiredRequired => '開始する前に有線イヤフォンまたは USB DAC を接続してください。';

  @override
  String get tvListeningNoWiredOutput => '有線出力が検出されません';

  @override
  String get tvListeningRelayAddress => 'リレーアドレス';

  @override
  String get tvListeningPairingCode => 'ペアリングコード';

  @override
  String get tvListeningNoAddress => '先に Wi-Fi に接続してください';

  @override
  String get tvListeningSecurityTitle => 'ローカルでプライベート';

  @override
  String get tvListeningSecurityHint =>
      'ローカルネットワーク上のデバイスだけがペアリングできます。オーディオは録音されたりインターネットに送信されたりしません。コードは開始するたびに変わります。';

  @override
  String get tvListeningLatencyTitle => 'リップシンクと忠実度';

  @override
  String get tvListeningLatencyHint =>
      'スムーズな再生のためオーディオはバッファリングされるため、映像のリップシンクは近似になります。Android が出力をリサンプリングする場合があります。これはビットパーフェクトな音楽再生ではありません。';

  @override
  String get tvListeningHowItWorks => '接続方法';

  @override
  String get tvListeningHowItWorksBody =>
      'TV のオーディオ出力に接続したコンピューターまたは小型 Linux マシンで TV リレーを実行します。リレーにアドレスとペアリングコードを入力すると、聴きながら画面をロックしたりアプリを切り替えたりできます。';

  @override
  String tvListeningStats(int seconds, int buffer, int underruns) {
    return '$seconds 秒 · バッファ：$buffer ms · アンダーラン：$underruns';
  }

  @override
  String tvListeningPeer(String peer) {
    return 'リレー：$peer';
  }

  @override
  String get tvListeningRefresh => '更新';

  @override
  String get tvListeningCopy => 'コピー';

  @override
  String get tvListeningCopied => 'コピーしました';

  @override
  String get tvListeningStartHint => 'レシーバーを開始すると Flick の再生は一時停止します。';

  @override
  String get tvListeningUnsupported =>
      'TV リスニングには Android 搭載の最近の Flick ビルドが必要です。';

  @override
  String get tvListeningStartFailed =>
      'TV リスニングを開始できませんでした。有線出力を確認して再試行してください。';

  @override
  String get tvListeningStopAppRouter => 'TV リスニングを開始する前にアプリルーターを停止してください。';

  @override
  String get appRouterStopTvListening => 'アプリルーターを開始する前に TV リスニングを停止してください。';

  @override
  String get audioAnalysisOpenInspector => '全画面スペクトログラムを開く';

  @override
  String get spectrogramInspectorTitle => 'スペクトログラムインスペクター';

  @override
  String get spectrogramInspectorSubtitle => 'デコード済みソースファイル · ドラッグして検査';

  @override
  String get spectrogramInspectorTime => '時間';

  @override
  String get spectrogramInspectorFrequency => '周波数';

  @override
  String get spectrogramInspectorLevel => 'レベル';

  @override
  String get spectrogramInspectorCursorHint => 'プロット上をドラッグして時間、周波数、レベルを読み取ります。';

  @override
  String get spectrogramInspectorWhatShowsTitle => '表示内容';

  @override
  String get spectrogramInspectorWhatShowsBody =>
      'ソースファイルを別にデコードして測定した周波数エネルギー。明るい領域は、その周波数と時刻で音が大きいことを示します。';

  @override
  String get spectrogramInspectorLimitsTitle => '証明できないこと';

  @override
  String get spectrogramInspectorLimitsBody =>
      'ロールオフやカットオフは手がかりにはなりますが、証明ではありません。非可逆エンコード、リサンプリング、低域通過マスタリング、元の録音のいずれも高周波数を制限する可能性があります。ソースの履歴は不明なため、これは可逆品質やアップサンプリングの有無を保証するものではありません。';

  @override
  String get spectrogramInspectorMethodTitle => '測定方法';

  @override
  String get spectrogramInspectorMethodBody =>
      'ハン窓を適用した 2048 サンプル FFT を 50% オーバーラップで使用し、20 Hz からナイキストまでを 192 の対数帯域にまとめ、最大 1024 の時間列で表示します。各セルはその範囲で最も強いレベルを保持し、0 から −120 dBFS にマッピングされます。左右のチャンネルは別々に測定されます。';

  @override
  String get artworkDoubleTapToggleCd => 'CD プレーヤーを切り替える';

  @override
  String get artworkDoubleTapToggleCdDescription => 'ジャケットのどこでもダブルタップします。';

  @override
  String get artworkDoubleTapNavigate => '前 / 次のトラック';

  @override
  String get artworkDoubleTapNavigateDescription =>
      'ジャケットの左または右の 3 分の 1 をダブルタップするとトラックを変更し、中央をダブルタップすると CD プレーヤーを切り替えます。';

  @override
  String get artworkDoubleTapSeek5 => '5 秒シーク';

  @override
  String get artworkDoubleTapSeek5Description =>
      'ジャケットの左または右の 3 分の 1、またはジャケット横の余白をダブルタップすると、5 秒戻るか進みます。中央をダブルタップすると CD プレーヤーを切り替えます。';

  @override
  String get artworkDoubleTapSeek10 => '10 秒シーク';

  @override
  String get artworkDoubleTapSeek10Description =>
      'ジャケットの左または右の 3 分の 1、またはジャケット横の余白をダブルタップすると、10 秒戻るか進みます。中央をダブルタップすると CD プレーヤーを切り替えます。';

  @override
  String get progressiveSweep => 'プログレッシブスイープ';

  @override
  String get progressiveSweepDescription => '歌われるにつれて、単語ごとに柔らかいハイライトが流れます。';

  @override
  String get smoothWordByWord => 'スムーズな単語ごと表示';

  @override
  String get smoothWordByWordDescription => '歌われるにつれて、単語ごとに滑らかにハイライトされます。';

  @override
  String get flickInsights => 'Flick インサイト';

  @override
  String get flickInsightsSubtitle => '分かりやすいオーディオ解説をオフラインで利用できます。';

  @override
  String get insightsIntro =>
      'よくあるオーディオの疑問を、根拠に基づいて短く解説します。ここにある内容はすべてオフラインで動作し、スコアも中断もありません。自分の耳で判断するためのヒントとしてお使いください。';

  @override
  String get insightShortAnswer => '短い答え';

  @override
  String get insightHowItWorks => '仕組み';

  @override
  String get insightInPractice => '実際に大切なこと';

  @override
  String get insightEvidence => '根拠と出典';

  @override
  String get insightLosslessTitle => '可逆圧縮と非可逆圧縮';

  @override
  String get insightLosslessShort =>
      '可逆ファイルは完全なオーディオデータを保持し、非可逆ファイルは容量を節約するために一部のディテールを捨てます。多くのリスナーにとって、よく作られた高品質の非可逆ファイルは可逆ファイルとの区別が非常に難しい場合があります。';

  @override
  String get insightLosslessHow =>
      'FLAC などの可逆コーデックはサンプルをそのまま再現できる形で保存します。AAC、MP3、Opus などの非可逆コーデックは知覚符号化を使って聞こえにくいとされる成分を除去し、低ビットレートや扱いにくい素材では通常より注意が必要です。';

  @override
  String get insightLosslessPractice =>
      'ビットレート、エンコーダー品質、録音はラベルだけでなく重要です。安定したアーカイブや正確なトランスコード元が欲しい場合は可逆を、容量やストリーミングの都合を優先する場合は非可逆を選びましょう。どちらかが常に勝つと決めつけず、自分の耳で判断してください。';

  @override
  String get insightLosslessEvidence =>
      '知覚符号化は心理音響研究に基づいており、公表されたブラインドテストでは ABX 法を使ってリスナーが 2 つのバージョンを見分けられるかを確認するのが一般的です。結果はリスナー、サンプル、エンコーダー、ビットレートによって異なるため、普遍的なランキングを支持するものではありません。';

  @override
  String get insightHiResTitle => 'ハイレゾオーディオ';

  @override
  String get insightHiResShort =>
      'ハイレゾオーディオは CD フォーマットを超えるサンプルレートまたはビット深度を指します。ハイレゾマスターを忠実に保つことはできますが、よく作られた CD 品質のリリースより自動的に良い音になるわけではありません。';

  @override
  String get insightHiResHow =>
      '録音の聴感上のディテールは、配信フォーマットだけでなく、元のマイク、ミックス、マスタリングによって制限されます。サンプルレートを上げるとナイキスト周波数が上がり、ビット深度を増やすと理論上のノイズフロアが下がりますが、どちらも記録されなかったり以前に失われたりしたディテールを取り戻すことはできません。';

  @override
  String get insightHiResPractice =>
      '真のハイレゾマスターがあり、出力経路がそれを伝送できる場合はハイレゾファイルを使用してください。リリースが異なる方法でリマスターされている場合は、数字が高い方が良いと決めつけず、マスタリングを比較してください。CD 品質の良い録音でも十分に満足できることがあります。';

  @override
  String get insightHiResEvidence =>
      'この用語はサンプルレートとビット深度を基準に定義されます（一般に 44.1 kHz または 16 ビットを超えるもの）。試聴研究では、リスナーや素材を問わず一貫した聴感上の優位性は示されていません。聞こえる差は帯域幅と同じくらい、異なるマスターやレベルの一致に起因する場合があります。';

  @override
  String get insightBitPerfectTitle => 'ビットパーフェクト再生';

  @override
  String get insightBitPerfectShort =>
      'ビットパーフェクトモードは、リサンプリング、ミキシング、音量変更を行わずにデコード済みのソースサンプルをオーディオ経路に届けるよう要求します。チェックの合格は設定された経路を説明するものであり、外部 DAC が実際に受け取る内容を証明するものではありません。';

  @override
  String get insightBitPerfectHow =>
      'Flick の経路チェックは、アクティブなルート、フォーマットとクロックロック、ペイロードの健全性、伝送の連続性を対象としています。Flick はソースから有線出力までのバイト一致をエンドツーエンドで測定せず、外部 DAC での受信やアナログ出力をこれらのチェックで確認するものでもありません。';

  @override
  String get insightBitPerfectPractice =>
      'EQ をバイパスした対応 USB DAC など、経路をシンプルで未処理に保ちたい場合はビットパーフェクトモードを使用してください。チェックが未完了だったりフォールバックが報告されたりした場合、概要は観測された内容を示し、ビットパーフェクトでないすべての経路を失敗として扱うわけではありません。DSP や音量機能も、必要に応じて役立ちます。';

  @override
  String get insightBitPerfectEvidence =>
      'USB Audio Class 2.0 などの標準は伝送とクロックの動作を定義しており、診断は設定とストリームの健全性を報告できます。ファイルから外部デバイスまでのすべてのビットを確認するにはデバイス自体での測定が必要であり、Flick はそれを主張していません。';

  @override
  String get insightSampleRatesTitle => 'サンプルレート';

  @override
  String get insightSampleRatesShort =>
      'より高いサンプルレートはより高い周波数を記録・再生できますが、44.1 kHz でも人間の聴覚の通常の範囲はカバーされています。レートが高いからといって、ファイルや設定の音が自動的に良くなるわけではありません。';

  @override
  String get insightSampleRatesHow =>
      'ナイキスト・シャノンの定理によれば、帯域制限された信号はその最高周波数の 2 倍を超えるレートでサンプリングすれば再構成できます。実際には、コンバーターは帯域の上端付近にフィルターを必要とし、96 kHz や 192 kHz に上げるとフィルターの余裕が増えるのであって、それ自体が聴こえる内容を増やすわけではありません。';

  @override
  String get insightSampleRatesPractice =>
      '経路が対応している場合はソースのレートを維持するか、利便性のために出力をデバイスに合わせてください。不必要なレート変換の往復は避けましょう。レートを比較するときはまず音量を揃え、ファイルが実際に異なるマスターかどうかも確認してください。';

  @override
  String get insightSampleRatesEvidence =>
      'サンプリング理論は確立されており、人間の高周波数への聴覚感度は加齢とともに低下し、個人差もあります。管理された試聴研究では、通常の再生でより高いサンプルレートに一般的な聴感上の利点があるとは確立されていません。フィルター設計やマスタリングの方が説明できる部分がよくあります。';

  @override
  String get insightBitDepthTitle => 'ビット深度';

  @override
  String get insightBitDepthShort =>
      'ビット深度は各サンプルの解像度を決め、それに応じて利用可能なダイナミックレンジも決まります。16 ビットはほとんどの試聴に十分ですが、24 ビットは録音、ミックス、静かなパッセージにより大きなヘッドルームを提供します。';

  @override
  String get insightBitDepthHow =>
      'ビットが 1 つ増えるごとに、理論上のダイナミックレンジが約 6 dB 増えます。16 ビット信号は最大レベルと最小レベルの間に約 96 dB の幅があり、24 ビットでは約 144 dB になりますが、実際に達成される値はハードウェアのノイズフロアによって制限されることがほとんどです。';

  @override
  String get insightBitDepthPractice =>
      '24 ビットのソースがある場合は、特にダイナミックレンジが広い録音やゲインが変わる可能性がある処理では、そのまま保持しましょう。静かな環境での試聴では、ファイルの下位ビットよりも部屋、ヘッドフォン、アンプから生じる実際のノイズの方が通常は重要です。音量は快適な範囲で使ってください。';

  @override
  String get insightBitDepthEvidence =>
      '量子化とディザはデジタルオーディオ設計のよく理解された要素であり、標準フォーマットは 16 ビットおよび 24 ビット PCM を正確に定義しています。理論値は固定ですが、それらの間の聴感上の差はビット深度だけでなく、ノイズフロア、ゲインステージング、試聴レベルによって決まります。';

  @override
  String get insightEqTitle => 'イコライゼーションと DSP';

  @override
  String get insightEqShort =>
      'イコライゼーションなどの DSP ツールを使うと、ヘッドフォン、部屋、好みに合わせて音を形作れます。慎重に使えば試聴体験を向上させられます。これらはツールであり、再生が損なわれている証拠ではありません。';

  @override
  String get insightEqHow =>
      'パラメトリックイコライザーは周波数帯域ごとにレベルを調整し、ダイナミック処理は時間に応じてゲインを変化させ、畳み込みは測定された空間応答や補正応答を加えます。いずれも処理を有効にしたときに期待される方法で信号を制御して変化させます。';

  @override
  String get insightEqPractice =>
      '小さなステップで調整し、狭いブーストを上げる前に広いピークをカットし、クリッピングを防ぐためにプリアンプゲインを下げてください。未処理の経路が必要なときやトラブルシューティング時は処理をバイパスします。最良の設定は、自分にとって正しく聞こえ、聴力を守れる設定です。';

  @override
  String get insightEqEvidence =>
      'フィルター設計、イコライゼーション、畳み込みは予測可能な動作を持つ標準的なオーディオ工学手法です。ブラインド比較や耳内測定では、好みがリスナー、トランスデューサー、録音によって異なることが示されています。すべてのセットアップに合う普遍的な目標はありません。';

  @override
  String get insightBluetoothTitle => 'Bluetooth コーデック';

  @override
  String get insightBluetoothShort =>
      'Bluetooth オーディオは無線伝送のために音楽を再エンコードして圧縮します。コーデックの名前だけでなく、コーデック、スマートフォン、ヘッドフォンの対応状況、信号条件、実装が体験に影響します。';

  @override
  String get insightBluetoothHow =>
      'Bluetooth は圧縮ビットストリームを伝送し、通常はリンクを固定サンプルレートに同期します。SBC、AAC、aptX、LDAC などの非可逆コーデックはビットレートとアルゴリズムが異なり、接続品質によって再エンコード、音切れ、低いモードへのフォールバックが起こる場合があります。';

  @override
  String get insightBluetoothPractice =>
      'スマートフォンとヘッドフォンの両方が実際に対応している内容を確認し、デバイスを近くに置き、コーデックの選択を多くの要素の 1 つとして考えてください。弱いリンクで高ビットレートモードを追うよりも、しっかり実装されたコーデックで安定した接続を保つ方がよい場合がよくあります。Bluetooth はオーディオが圧縮されるため、有線の意味でのビットパーフェクトにはなりません。';

  @override
  String get insightBluetoothEvidence =>
      'コーデック仕様はビットレートと符号化の動作を説明するもので、試聴結果の全体を説明するものではありません。ブラインドテストや実測では、性能が実装と条件に依存することが示されています。Bluetooth SIG やコーデックの文書はフォーマットを定義していますが、普遍的な音質ランキングを確立するものではありません。';

  @override
  String get insightDacsTitle => 'DAC とアンプ';

  @override
  String get insightDacsShort =>
      'DAC はデジタルサンプルをアナログに変換し、アンプはヘッドフォンに必要な電力を供給します。価格は聴感性能の信頼できる指標ではありません。出力とヘッドフォンの組み合わせの方が重要です。';

  @override
  String get insightDacsHow =>
      'DAC はノイズ、歪み、クロック、出力フィルタリングが異なり、アンプは出力、出力インピーダンス、ノイズ、ゲインが異なります。高感度のヘッドフォンでは過剰なノイズや出力インピーダンスが周波数特性やヒスノイズに影響することがあり、駆動が難しいヘッドフォンでは出力不足がダイナミクスとヘッドルームを制限します。';

  @override
  String get insightDacsPractice =>
      'ヘッドフォンに十分なクリーンパワーを選び、ゲインと音量を適切に保ち、機器を比較する際はレベルを慎重に揃えましょう。透明なソースとアンプは通常よい土台になります。価格や見た目だけで判断せず、測定値や信頼できる仕様を確認してください。';

  @override
  String get insightDacsEvidence =>
      '出力インピーダンス、歪み、レベルのオーディオ工学標準と測定手法は確立されています。ブラインド試聴では、レベルを揃えた有能なデバイス同士を見分けるのが難しいことがよく示されます。残る差は価格ではなく、トランスデューサー、出力条件、相互作用によって決まります。';

  @override
  String get insightDsdTitle => 'DSD と PCM';

  @override
  String get insightDsdShort =>
      'DSD と PCM はデジタルオーディオを表現する 2 つの方法です。どちらのフォーマットもより良い音質を保証するものではなく、録音、マスタリング、再生チェーンがフォーマット名よりも重要です。';

  @override
  String get insightDsdHow =>
      'PCM は測定されたサンプル値を固定のサンプルレートとビット深度で記録します。DSD は非常に高速な 1 ビットのシグマデルタ変調を使用し、量子化ノイズを超音波帯域に寄せます。DSD64 の基本サンプルレートは多くの PCM リリースより低く、より高い DSD レートは帯域幅とデータサイズを増やします。';

  @override
  String get insightDsdPractice =>
      'Flick は対応する USB DAC にネイティブ DSD を送信でき、デバイスが DSD over PCM に対応している場合は DoP も使用できます。一部の経路では PCM への変換が必要です。デバイスが問題なく扱える経路を使い、マスタリングが同等なら同じマスターの DSD 版が異なって聞こえると決めつけないでください。';

  @override
  String get insightDsdEvidence =>
      'フォーマットとそのノイズシェーピングの動作は数学的に文書化されています。比較ではマスター、変換、フィルターを考慮する必要があります。すべての DAC が DSD をネイティブに扱うわけではなく、DSD から PCM への変換は欠陥ではなく通常の互換性対応です。';

  @override
  String get insightLoudnessTitle => '音量の偏り';

  @override
  String get insightLoudnessShort =>
      '最初は大きい音の方がよく聞こえるのが普通で、2 つの録音がそれ以外は似ていても同じです。音量を揃えることが、比較を公平にし聴力を守る最も簡単な方法です。';

  @override
  String get insightLoudnessHow =>
      '人間の聴覚は周波数やレベルに対して均等に敏感ではなく、耳の応答は音量によって変化します。小さなレベル差がディテールの明瞭さや低音の増加として知覚されることがあり、そのためレベルを揃えない比較では大きい方へ偏りがちです。';

  @override
  String get insightLoudnessPractice =>
      'フォーマット、デバイス、EQ 設定を比較する前に、耳やメーターで音量を揃え、素早く切り替えてください。日常の試聴で役立つならリプレイゲインや音量正規化を使って構いませんが、それがオーディオ経路の処理状態ではなくゲインを変えるものであることを知っておいてください。全体の音量は快適に保ちましょう。';

  @override
  String get insightLoudnessEvidence =>
      '音量測定と正規化は ITU-R BS.1770 と EBU R128 で標準化されており、知覚音量と番組音量の測り方を定義しています。試聴研究はレベル差が好みを偏らせることを一貫して示しており、レベルの揃ったブラインド比較がオーディオ評価の標準的な手法です。';

  @override
  String get listeningLab => 'リスニングラボ';

  @override
  String get labSubtitle => 'デバイス内の音楽を使った制御された試聴実験を行い、公平な解説を読めます。';

  @override
  String get labIntro =>
      'ライブラリから曲を選び、制御された違いを聞き分けてみましょう。Flick は 2 つのバージョンを同じ出力レートで準備し、同じサンプル位置で切り替えるため、比較の公平性を保ちます。';

  @override
  String get labFileA => 'バージョン A';

  @override
  String get labFileB => 'バージョン B';

  @override
  String get labStartSeconds => '開始時間（秒）';

  @override
  String get labLength => '抜粋の長さ';

  @override
  String labSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get labPrepare => '比較を準備';

  @override
  String get labPreparing => 'デコードして音量を揃えています…';

  @override
  String get labStartTest => 'ABX テストを開始';

  @override
  String get labReadyTitle => '比較の準備ができました';

  @override
  String get labReadyDetail =>
      '両方のバージョンは同じサンプルレートでデコードされ、同じ再生経路を使用します。大きい方のバージョンは小さい方に合わせて下げられ、ブーストは適用されません。';

  @override
  String get labChangeFiles => 'ファイルを変更';

  @override
  String labTrialLabel(int trial, int total) {
    return '試行 $trial / $total';
  }

  @override
  String get labTestHint =>
      'A、B、X はいつでも自由に切り替えられます。X は各試行で A または B にランダムに割り当てられます。';

  @override
  String get labListenHint => '回答する前に、抜粋を何度でも再生できます。';

  @override
  String get labButtonA => 'A';

  @override
  String get labButtonB => 'B';

  @override
  String get labButtonX => 'X';

  @override
  String get labReplay => '抜粋を再生し直す';

  @override
  String get labAnswerPrompt => 'X はどちらですか？';

  @override
  String get labXWasA => 'X は A でした';

  @override
  String get labXWasB => 'X は B でした';

  @override
  String get labNextTrial => '次の試行';

  @override
  String get labTrialAnswered => '回答を保存しました。結果は 10 回の試行がすべて終わった後に表示されます。';

  @override
  String labResultIdentified(int identified, int total) {
    return '$total サンプル中 $identified サンプルを見分けました。';
  }

  @override
  String get labResultStrong =>
      'この条件で違いを聞き分けられたという強い根拠があります。これはこの抜粋とセットアップについての結果であり、一般的な聴力を示すものではありません。';

  @override
  String get labResultMixed =>
      'この結果は、場合によっては違いに気づける可能性を示していますが、10 回の試行は証拠として限定的です。テストを繰り返すか、別の抜粋を試せます。';

  @override
  String get labResultNoStrong =>
      'この条件でこれらのバージョンを見分けられたという強い根拠は得られませんでした。好みのバージョンをお楽しみください。';

  @override
  String get labResultNote => 'これは教育用のデモンストレーションであり、聴力検査ではありません。スコアは保存されません。';

  @override
  String get labTryAnother => '別の比較を試す';

  @override
  String get labDone => '完了';

  @override
  String get labErrorAudioBusy => 'リスニングラボを開始する前に、キャストやほかのオーディオ共有を停止してください。';

  @override
  String get labErrorUnsupported =>
      'このファイルはまだラボで対応していません。標準的な可逆または非可逆ファイルを選択してください。';

  @override
  String get labErrorPrepare => 'この比較を準備できませんでした。ファイルと抜粋の長さを確認して再試行してください。';

  @override
  String get labErrorPlayback => 'この比較の再生を開始できませんでした。';

  @override
  String get labErrorAnswer => '回答を保存できませんでした。もう一度お試しください。';

  @override
  String get labModeSong => '曲で実験する';

  @override
  String get labModeVersions => '2 つのバージョンを比較';

  @override
  String get labSong => '曲';

  @override
  String get labChooseSong => '曲を選択';

  @override
  String get labChangeSong => '曲を変更';

  @override
  String get labPickSongTitle => 'ライブラリから選択';

  @override
  String get labSongSearchHint => '曲、アーティスト、アルバムを検索';

  @override
  String get labSongSearchEmpty => '一致する曲がありません';

  @override
  String get labLibraryEmpty => 'ライブラリにはまだ曲がありません。';

  @override
  String get labSongUnavailableNetwork => 'ネットワーク上の曲はリスニングラボでオフライン再生できません。';

  @override
  String get labSongUnavailableDsd => 'DSD ファイルはまだリスニングラボで対応していません。';

  @override
  String get labSongUnavailableWavPack => 'WavPack ファイルはまだリスニングラボで対応していません。';

  @override
  String get labSongUnavailableMissing => 'この曲には開けるローカルファイルがありません。';

  @override
  String get labExperiment => '実験';

  @override
  String get labExperimentLossy => '非可逆圧縮';

  @override
  String get labExperimentLossyDesc => '一方のバージョンを Opus でエンコードし、オリジナルと比較します。';

  @override
  String get labExperimentSampleRate => 'サンプルレート';

  @override
  String get labExperimentSampleRateDesc =>
      '一方のバージョンを低いレートにリサンプリングし、出力レートに戻します。';

  @override
  String get labExperimentBitDepth => 'ビット深度';

  @override
  String get labExperimentBitDepthDesc => 'ディザを使って一方のバージョンをより少ないビット数に減らします。';

  @override
  String get labExperimentEq => '控えめな低音ブースト';

  @override
  String get labExperimentEqDesc => 'オリジナルと、控えめなローシェルフブーストを比較します。';

  @override
  String get labExperimentLoudness => '音量の偏り';

  @override
  String get labExperimentLoudnessDesc => '一方のバージョンを小さくして、どちらを好むか確認します。';

  @override
  String get labExperimentUnavailable => 'この曲では利用できません';

  @override
  String get labUnavailableLossy => 'この実験には可逆圧縮のソースファイルが必要です。';

  @override
  String get labUnavailableSampleRate => 'この曲には下げられる既知の高いサンプルレートがありません。';

  @override
  String get labUnavailableBitDepth => 'この曲には減らせる既知のビット深度がありません。';

  @override
  String get labBitrate => 'ビットレート';

  @override
  String get labSampleRateSetting => '目標サンプルレート';

  @override
  String get labBitDepthSetting => '目標ビット深度';

  @override
  String get labEqSetting => 'ブースト';

  @override
  String get labLoudnessSetting => 'レベル差';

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
    return '$bits ビット';
  }

  @override
  String labDb(int db) {
    return '$db dB';
  }

  @override
  String get labStartPosition => '開始位置';

  @override
  String get labPreview => 'プレビュー';

  @override
  String get labPreviewA => 'A を再生';

  @override
  String get labPreviewB => 'B を再生';

  @override
  String get labPreviewStop => 'プレビューを停止';

  @override
  String get labStartPreference => '好みの試聴を開始';

  @override
  String get labPreferenceHint => 'A と B を何度でも聴いてから、好む方を選んでください。正解はありません。';

  @override
  String get labPreferA => 'A を好む';

  @override
  String get labPreferB => 'B を好む';

  @override
  String labPreferenceResult(String choice) {
    return 'あなたは $choice を好みました。';
  }

  @override
  String labPreferenceReveal(int db) {
    return '公平性のため、A がオリジナルで、B は意図的に $db dB 下げられていました。大きい音の方が最初はよく聞こえるため、音量を揃えることが大切です。';
  }

  @override
  String get labWhatCompared => '比較した内容';

  @override
  String get labOriginal => 'A — オリジナル';

  @override
  String get labTransformed => 'B — 比較バージョン';

  @override
  String labLoudnessMatched(String lufs) {
    return '両方のバージョンを同じ音量（約 $lufs LUFS）に揃えました。';
  }

  @override
  String labLoudnessBiasInfo(int db) {
    return 'この実験では音量を揃えていません。B は意図的に $db dB 小さくしています。';
  }

  @override
  String get labOpenInsight => '関連するインサイトを読む';

  @override
  String get labErrorParameter => '現在の出力レートではこの設定は利用できません。別の値を選択して再試行してください。';

  @override
  String get labErrorNetwork => 'ネットワーク上の曲はリスニングラボでオフライン再生できません。';

  @override
  String get labErrorFile => 'この曲のローカルファイルを開けませんでした。';

  @override
  String get labUseLibrary => 'ライブラリから選択';

  @override
  String get labPickFileFromDevice => 'デバイスからファイルを選択';

  @override
  String get labSuggestedVersions => 'ライブラリ内の候補バージョン';

  @override
  String get labExperimentWithSong => 'リスニングラボで実験';

  @override
  String get automaticDiscovery => '自動検出';

  @override
  String get findMusicAutomatically => '音楽を自動的に検索';

  @override
  String get chooseMusicFolders => 'フォルダを選択';

  @override
  String get automaticDiscoverySubtitle =>
      'フォルダを選択せずに、Android がすでにインデックスしたオーディオを検索します';

  @override
  String get automaticDiscoveryEnabledSubtitle =>
      'フォルダを選択せずに、Android がインデックスしたオーディオを検索し続けます';

  @override
  String get excludeSystemAudioFolders => 'システムオーディオフォルダをスキップ';

  @override
  String get excludeSystemAudioFoldersSubtitle => '着信音、通知音、アラーム、音声録音を無視します';

  @override
  String get excludedFolders => '除外するフォルダ';

  @override
  String get excludedFoldersSubtitle => '自動検出でスキップするフォルダ';

  @override
  String get excludedFolderPathUnavailable =>
      'フォルダパスを解決できませんでした。別のフォルダを試してください。';

  @override
  String get scanIssueAutomaticPermission =>
      '音楽を自動的に見つけるには、Flick にオーディオファイルへのアクセスが必要です。オーディオへのアクセスを許可してから再試行してください。';

  @override
  String get batterySaver => 'バッテリーセーバー';

  @override
  String get batterySaverDescription =>
      'バッテリーを節約するためにアニメーションと視覚効果を抑えます。オーディオ再生と出力品質は変わりません。';

  @override
  String get batterySaverActiveStatus => 'バッテリーセーバーが有効です';

  @override
  String get batterySaverInactiveStatus => 'バッテリーセーバーはオフです';

  @override
  String get batterySaverSystemOn => 'Android のバッテリーセーバーはオンです';

  @override
  String get batterySaverSystemOff => 'Android のバッテリーセーバーはオフです';

  @override
  String get batterySaverFollowSystem => 'システム設定に従う';

  @override
  String get batterySaverFollowSystemDescription =>
      'Android のバッテリーセーバーがオンになったら自動的にオンにします';

  @override
  String get batterySaverAlwaysOn => '常にオン';

  @override
  String get batterySaverAlwaysOnDescription => 'Flick を開いている間はエフェクトを減らします';

  @override
  String get batterySaverOff => 'オフ';

  @override
  String get batterySaverOffDescription => 'すべての視覚効果とアニメーションを有効にします';

  @override
  String get visualizerDisabledByBatterySaver =>
      'バッテリーセーバーが有効な間、オーディオビジュアライザーはオフです。';

  @override
  String get japaneseDraftDescription => '日本語。翻訳草案はネイティブスピーカーによる校閲待ちです。';

  @override
  String get networkSyncQueued => '順番待ち';

  @override
  String get networkSyncRunning => '同期中';

  @override
  String get networkSyncSuccess => '同期済み';

  @override
  String get networkSyncPartial => '一部同期';

  @override
  String get networkSyncCancelled => 'キャンセル済み';

  @override
  String get networkSyncFailed => '同期に失敗しました';

  @override
  String get networkSyncDetails => '同期の詳細';

  @override
  String get networkSyncSyncAll => 'すべてのサーバーを同期';

  @override
  String get networkSyncFailureAuth => 'サインインに失敗しました。認証情報を確認してください。';

  @override
  String get networkSyncFailurePermissionDenied => 'サーバーによってアクセスが拒否されました。';

  @override
  String get networkSyncFailureUnreachable => 'サーバーに接続できませんでした。';

  @override
  String get networkSyncFailureTimeout => 'サーバーの応答がタイムアウトしました。';

  @override
  String get networkSyncFailureRateLimited => 'サーバーが混雑しています。しばらくしてから再試行してください。';

  @override
  String get networkSyncFailureServerError => 'サーバーでエラーが発生しました。';

  @override
  String get networkSyncFailureInvalidResponse => 'サーバーから予期しない応答が返されました。';

  @override
  String get networkSyncFailureIncomplete => 'スキャンが完了しませんでした。既存の曲は保持されています。';

  @override
  String get networkSyncFailureStorage => '同期データを保存できませんでした。';

  @override
  String get networkSyncFailureConfigurationChanged =>
      '同期中にサーバー設定が変更されました。もう一度実行してください。';

  @override
  String get networkSyncFailureInterrupted => '同期が中断されました。再開できます。';

  @override
  String get networkSyncFailureEmptyLibrary =>
      'サーバーから曲が返されませんでした。確認のためもう一度同期してください。';

  @override
  String get networkSyncFailureUnknown => '同期に失敗しました。';

  @override
  String get networkSyncStageConnecting => '接続中';

  @override
  String get networkSyncStageAuthenticating => 'サインイン中';

  @override
  String get networkSyncStageDiscovering => '検出中';

  @override
  String get networkSyncStageFetchingTracks => 'トラックを取得中';

  @override
  String get networkSyncStageFetchingPlaylists => 'プレイリストを取得中';

  @override
  String get networkSyncStageReconciling => 'ライブラリを更新中';

  @override
  String get networkSyncStageFinalizing => '完了処理中';

  @override
  String networkSyncProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String networkSyncSongsCount(int count) {
    return '$count 曲';
  }

  @override
  String networkSyncItemsProcessed(int count) {
    return '$count 件処理済み';
  }

  @override
  String get networkSyncModeAutomatic => '自動同期';

  @override
  String get networkSyncModeFull => '完全同期';

  @override
  String get networkSyncModeIncremental => '増分同期';

  @override
  String get networkSyncModePlaylistsOnly => 'プレイリストのみ';

  @override
  String get networkSyncLastAttempt => '前回の試行';

  @override
  String get networkSyncServerLabel => 'サーバー';

  @override
  String get networkSyncMode => 'モード';

  @override
  String get networkSyncStage => '段階';

  @override
  String get networkServerOnline => 'オンライン';

  @override
  String get networkServerUnreachable => '接続不可';

  @override
  String get networkServerNeedsAttention => '要確認';

  @override
  String get networkConnectionDiagnostics => '接続診断';

  @override
  String get networkDiagnosticsEndpoint => 'サーバーアドレス';

  @override
  String get networkDiagnosticsConnecting => 'サーバーに到達可能';

  @override
  String get networkDiagnosticsAuthenticating => 'サインイン';

  @override
  String get networkDiagnosticsLibraryAccess => 'ライブラリへのアクセス';

  @override
  String get networkDiagnosticsLastChecked => '最終確認';

  @override
  String get networkDiagnosticsNote =>
      '確認はこの端末から直接実行されます。サインイン情報は安全な領域に保存され、ここには表示されません。';

  @override
  String get networkCachedAudio => 'キャッシュされた音声';

  @override
  String get networkPermanentDownloads => '永続ダウンロード';

  @override
  String get networkNoOfflineDownloads => 'オフライン用にダウンロードされていません';

  @override
  String get networkSyncSettings => '同期設定';

  @override
  String get networkCheckConnections => '接続を確認';

  @override
  String get networkChooseServerType => 'サーバーの種類を選択';

  @override
  String get networkChooseServerTypeSubtitle =>
      '音楽サーバーへの接続方法を選びます。次に接続をテストして同期を設定します。';

  @override
  String get networkScanLocalNetwork => 'ローカルネットワークを検索';

  @override
  String get networkNoServersFound => 'サーバーが見つかりません';

  @override
  String get networkNoServersFoundSubtitle => '再試行するか、サーバーを手動で設定してください。';

  @override
  String get networkScanHint => 'スマートフォンとサーバーが同じ Wi-Fi ネットワークにあることを確認してください。';

  @override
  String get networkManualSetup => '手動で設定';

  @override
  String get networkSaveAndSync => '保存して同期';

  @override
  String get networkServerRemovalFailed => 'サーバーを削除できませんでした。もう一度お試しください。';

  @override
  String get networkDiscoveryTapToContinue => '見つかったサーバーをタップして設定します。';

  @override
  String get networkSmbHost => 'ホスト';

  @override
  String get networkSmbPort => 'ポート';

  @override
  String get networkSmbShare => '共有';

  @override
  String get networkSmbFolder => 'フォルダー（任意）';

  @override
  String get networkSmbHostHint => '192.168.1.20 または nas.local';

  @override
  String get networkSmbShareHint => 'ミュージック';

  @override
  String get networkSmbFolderHint => '音楽/アルバム';

  @override
  String get networkCheckConnectionsSubtitle => '接続、サインイン、ライブラリへのアクセスを再確認します。';

  @override
  String get networkBrowseLibrary => 'ライブラリを閲覧';

  @override
  String get networkBrowseEmpty => '同期された曲はまだありません';

  @override
  String get networkSongsLabel => '曲';

  @override
  String get networkSmbBrowse => '共有とフォルダを参照';

  @override
  String get networkSmbBrowseSubtitle => '同期する共有とフォルダを選択します';

  @override
  String get networkSmbChooserTitle => 'フォルダを選択';

  @override
  String get networkSmbChooseShare => '共有を選択';

  @override
  String get networkSmbUseFolder => 'このフォルダを使用';

  @override
  String get networkSmbNoFolders => 'サブフォルダはありません';

  @override
  String get networkSmbParentFolder => '1 つ上の階層へ';

  @override
  String get networkSmbBrowseFailed => 'このフォルダを読み込めませんでした。';

  @override
  String get networkSmbNoShares => '共有が見つかりません';

  @override
  String get unknownGenre => '不明なジャンル';

  @override
  String get librarySource => 'ソース';

  @override
  String get librarySourceAllMusic => 'すべて';

  @override
  String get librarySourceOnDevice => 'このデバイス上';

  @override
  String get librarySourceServers => 'サーバー';

  @override
  String get librarySourceBrowseServer => 'サーバーを閲覧';

  @override
  String get librarySourceManageSources => 'ネットワークソースを管理';

  @override
  String get genreBrowserTitle => 'ジャンル';

  @override
  String get networkBrowseSyncedLibrary => '同期済みライブラリ';

  @override
  String get networkBrowseOnServer => 'サーバー上';

  @override
  String get networkBrowseChooseSync => '同期する項目を選択';

  @override
  String get networkBrowseScopeTitle => '同期する項目を選択';

  @override
  String get networkBrowseScopeEntire => 'サーバー全体';

  @override
  String get networkBrowseScopeSelected => '選択したライブラリとフォルダー';

  @override
  String get networkBrowseScopeHint =>
      '選択解除した音楽は次回の正常な同期後に非表示になります。編集内容とプレイリストは保持されます。';

  @override
  String get networkBrowseSaveScope => '保存して同期';

  @override
  String get networkBrowseLoadMore => 'さらに読み込む';

  @override
  String get networkBrowseUnsupported => 'このサーバーはリモート閲覧に対応していません。';

  @override
  String get networkBrowseOpenFailed => 'サーバーからこのフォルダーを読み込めませんでした。';

  @override
  String get networkBrowseSyncNow => '今すぐ同期';

  @override
  String networkBrowseSelectedRoots(Object count) {
    return '$count 件選択';
  }

  @override
  String get networkStorage => 'ネットワークストレージ';

  @override
  String get offlineDownloadsSection => 'オフラインダウンロード';

  @override
  String get downloadedMusic => 'ダウンロード済みの音楽';

  @override
  String get downloadLocation => 'ダウンロード先';

  @override
  String get availableSpace => '空き容量';

  @override
  String get manageDownloads => 'ダウンロードを管理';

  @override
  String get streamingCache => 'ストリーミングキャッシュ';

  @override
  String get cacheUsage => 'キャッシュ使用量';

  @override
  String get cacheLimit => 'キャッシュ上限';

  @override
  String get clearCache => 'キャッシュを削除';

  @override
  String get clearCacheConfirmTitle => 'ストリーミングキャッシュを削除しますか？';

  @override
  String get clearCacheConfirmBody =>
      '一時キャッシュの音声は削除されます。永続的なオフラインダウンロードは保持されます。';

  @override
  String get clearedCache => 'ストリーミングキャッシュを削除しました';

  @override
  String get networkPreferences => 'ネットワーク設定';

  @override
  String get downloadWifiOnly => 'Wi-Fi のみでダウンロード';

  @override
  String get downloadWifiOnlySubtitle =>
      'オフライン音楽をダウンロードする前に Wi-Fi または有線接続を待ちます。';

  @override
  String get prefetchWifiOnly => 'Wi-Fi のみで先読み';

  @override
  String get prefetchWifiOnlySubtitle => '次の曲を準備する前に Wi-Fi または有線接続を待ちます。';

  @override
  String get storageByServer => 'サーバー別の使用量';

  @override
  String get downloadForOffline => 'オフライン用にダウンロード';

  @override
  String get removeDownload => 'ダウンロードを削除';

  @override
  String get removeDownloadConfirmTitle => '保存済みのコピーを削除しますか？';

  @override
  String get removeDownloadConfirmBody => '保存されたオリジナルはこの端末から削除されます。';

  @override
  String get downloadQueued => 'オフライン用のダウンロードを待機中';

  @override
  String get downloadRemoved => 'オフラインダウンロードを削除しました';

  @override
  String get downloadQueue => 'ダウンロードキュー';

  @override
  String get waitingForWifi => 'Wi-Fi を待機中';

  @override
  String get waitingForStorage => '空き容量を待機中';

  @override
  String get waitingForSdCard => 'SD カードを待機中';

  @override
  String get failedDownloads => '失敗したダウンロード';

  @override
  String get clearQueue => 'キューをクリア';

  @override
  String get offlineAvailable => 'オフラインで利用可能';

  @override
  String get offlineUpdateAvailable => '更新あり';

  @override
  String get offlineServerCopyMissing => 'サーバー側のコピーなし';

  @override
  String get offlineStorageUnavailable => 'SD カードを利用できません';

  @override
  String get downloadAlbumForOffline => 'アルバムをオフライン用にダウンロード';

  @override
  String get downloadPlaylistForOffline => 'プレイリストをオフライン用にダウンロード';

  @override
  String get removeAlbumDownloads => 'アルバムのダウンロードを削除';

  @override
  String get removePlaylistDownloads => 'プレイリストのダウンロードを削除';

  @override
  String get downloadInProgress => 'オフラインコピーをダウンロード中';

  @override
  String get librarySourceDownloaded => 'ダウンロード済み';

  @override
  String get internalStorage => '内部ストレージ';

  @override
  String get sdCardStorage => 'SD カード';

  @override
  String get upnpResourceUnavailable => 'UPnP リソースを利用できません';

  @override
  String get saveLocalCopy => 'ローカルコピーを保存';

  @override
  String get reloadFromServer => 'サーバーから再読み込み';

  @override
  String get reloadedPlaylistFromServer => 'サーバーからプレイリストを再読み込みしました。';

  @override
  String get couldNotReloadPlaylist => 'プレイリストを再読み込みできませんでした。';

  @override
  String get playlistSavedLocally => 'プレイリストにローカルコピーを保存しました。';

  @override
  String get playlistChangedReorder => 'サーバー上でプレイリストが変更されました。並び順は保存されませんでした。';

  @override
  String get playlistChangedRemove => 'サーバー上でプレイリストが変更されました。曲は削除されませんでした。';

  @override
  String get couldNotReorderPlaylist => 'プレイリストを並べ替えできませんでした。';

  @override
  String get couldNotRemoveSong => '曲を削除できませんでした。';

  @override
  String get couldNotDeletePlaylist => 'プレイリストを削除できませんでした。';

  @override
  String get downloadCompleteTitle => 'ダウンロード完了';

  @override
  String downloadCompleteBody(String title) {
    return '$title をオフラインで利用できます';
  }

  @override
  String get downloadsCompleteTitle => 'ダウンロードが完了しました';

  @override
  String downloadsCompleteBody(int count) {
    return '$count 曲をオフラインで利用できます';
  }

  @override
  String get downloadsFinishedTitle => 'ダウンロード終了';

  @override
  String downloadsFinishedBody(int completed, int failed) {
    return '$completed 件完了、$failed 件失敗';
  }

  @override
  String get restoreFolderAccess => 'フォルダへのアクセスを復元';

  @override
  String scanMetadataProgress(int processed, int total) {
    return 'メタデータ $processed/$total ファイル';
  }

  @override
  String scanCueTracksFound(int count) {
    return '$count 個の CUE トラック';
  }

  @override
  String get networkAutoSync => '自動同期';

  @override
  String get networkAutoSyncSubtitle =>
      'このサーバーのライブラリをスケジュールに従ってバックグラウンドで更新します。';

  @override
  String get networkAutoSyncRequiresSync => '自動同期を有効にする前に、ライブラリを一度同期してください。';

  @override
  String get networkAutoSyncFrequency => '頻度';

  @override
  String networkAutoSyncEveryHours(int hours) {
    return '$hours 時間ごと';
  }

  @override
  String get networkAutoSyncWifiOnly => 'Wi-Fi またはイーサネットのみ';

  @override
  String get networkAutoSyncWifiOnlySubtitle => 'モバイルデータ、VPN、不明な接続は使用しません。';

  @override
  String get networkAutoSyncChargingOnly => '充電中のみ';

  @override
  String get networkAutoSyncChargingOnlySubtitle => 'スマートフォンが充電されるまで待機します。';

  @override
  String get networkAutoSyncLastSuccess => '直近の成功したライブラリ同期';

  @override
  String get networkAutoSyncNextEligible => '次回実行可能な同期';

  @override
  String get networkAutoSyncWaiting => '待機中';

  @override
  String get networkAutoSyncWaitingOffline => '接続を待機中';

  @override
  String get networkAutoSyncWaitingWifi => 'Wi-Fi またはイーサネットを待機中';

  @override
  String get networkAutoSyncWaitingCharging => '充電を待機中';

  @override
  String get networkAutoSyncWaitingSuspended => '自動同期は一時停止中です';

  @override
  String get networkAutoSyncWaitingPendingScope => '選択した同期範囲を確認するまで待機中';

  @override
  String get networkAutoSyncWaitingNotDue => '次の間隔を待機中';

  @override
  String get networkAutoSyncPausedAuth =>
      'サインインに失敗したため一時停止しています。認証情報を更新してから再開してください。';

  @override
  String get networkAutoSyncPausedEmpty =>
      'サーバーが空のライブラリを返したため一時停止しています。サーバーを確認してから再開してください。';

  @override
  String get networkAutoSyncResume => '自動同期を再開';

  @override
  String get networkAutoSyncAndroidNote =>
      'Doze モード中、バッテリー残量が少ない場合、または Flick が強制停止された場合、Android はバックグラウンド同期を遅らせることがあります。成功したスケジュール同期は通知を表示しません。';

  @override
  String get networkAutoSyncSaveFailed => '自動同期の設定を保存できませんでした。';

  @override
  String get networkSyncTriggerManual => '手動';

  @override
  String get networkSyncTriggerScheduled => 'スケジュール';

  @override
  String get networkSyncTriggerRetry => '再試行';

  @override
  String get networkSyncTriggerSyncAll => 'すべて同期';

  @override
  String get networkSyncTriggerScopeChange => '範囲の変更';

  @override
  String get networkSyncReconciliationAuthoritative => '完全な一覧';

  @override
  String get networkSyncReconciliationDelta => '変更された項目';

  @override
  String get networkSyncReconciliationUnchanged => 'トラックの変更なし';

  @override
  String get networkSyncHistory => '同期履歴';

  @override
  String get networkSyncHistorySubtitle => '最近の手動およびスケジュール実行';

  @override
  String get networkSyncHistoryEmpty => '同期の実行履歴はまだありません';

  @override
  String get networkSyncHistoryViewAll => 'すべて表示';

  @override
  String get networkSyncHistoryClear => '履歴を消去';

  @override
  String get networkSyncHistoryClearConfirm =>
      'このサーバーの同期履歴をすべて削除しますか？現在のライブラリとダウンロードは保持されます。';

  @override
  String get networkSyncHistoryCleared => '同期履歴を消去しました';

  @override
  String get networkSyncHistoryCounters => '変更';

  @override
  String networkSyncHistoryChanges(int added, int updated, int removed) {
    return '追加 $added · 更新 $updated · 削除 $removed';
  }

  @override
  String networkSyncHistoryRetries(int count) {
    return '再試行 $count 回';
  }

  @override
  String get networkSyncHistoryDuration => '時間';

  @override
  String networkSyncHistoryDurationValue(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get networkSyncHistoryCommitted => 'ライブラリを更新しました';

  @override
  String get networkSyncHistoryNotCommitted => 'ライブラリは変更されていません';

  @override
  String networkSyncHistoryRunTitle(int generation) {
    return '同期実行 #$generation';
  }

  @override
  String get networkSyncHistoryRequestedMode => '要求モード';

  @override
  String get networkSyncHistoryEffectiveMode => '適用モード';

  @override
  String get networkSyncHistoryReconciliation => '照合';

  @override
  String get networkSyncHistoryProtocol => 'プロトコル';

  @override
  String get networkSyncHistoryTrigger => 'トリガー';

  @override
  String get networkSyncHistoryFinishedAt => '完了';

  @override
  String get networkSyncActionUpdateCredentials => '認証情報を更新';

  @override
  String get networkSyncActionTestConnection => '接続をテスト';

  @override
  String get networkSyncActionCheckAccess => 'サーバーへのアクセスを確認';

  @override
  String get networkSyncActionRunDiagnostics => '診断を実行';

  @override
  String get networkSyncActionManageStorage => 'ストレージを管理';

  @override
  String get networkSyncActionRetrySync => '同期を再試行';

  @override
  String get networkSyncActionReviewLibrary => 'ライブラリを確認';

  @override
  String get networkSyncCredentialsUpdatedMessage =>
      '認証情報を更新しました。今すぐ同期を再試行するか、一時停止中の自動同期を再開してください。';

  @override
  String get networkStorageReserveNote =>
      '再生やシステム更新が失敗しないよう、Flick はダウンロードボリュームに 512 MiB の空き容量を確保します。';

  @override
  String get networkStorageCacheNote =>
      '一時キャッシュを消去すると容量が空き、永久オフラインダウンロードは保持されます。';

  @override
  String networkStorageUnavailableFiles(int count) {
    return 'ストレージボリュームがオフラインのため、$count 個のダウンロード済みファイルを利用できません。';
  }

  @override
  String get networkStorageSourceMissingHint =>
      'これらのトラックはサーバーに存在しません。確認して古いダウンロードを削除してください。';

  @override
  String get networkStorageUpdateAvailableHint =>
      'サーバーに新しいコピーがあります。ダウンロードを更新してください。';

  @override
  String get networkStorageRefreshDownloads => '利用可能な更新を更新';

  @override
  String get networkStorageNoVolume =>
      'ダウンロード先のストレージを利用できません。SD カードを接続するか、別の場所を選択してください。';

  @override
  String get networkStorageWaitingJobs => '一部のダウンロードがストレージまたは Wi-Fi を待機しています。';

  @override
  String get networkStorageChangeLocationNote =>
      '場所の変更は新しいダウンロードにのみ適用され、既存のダウンロードは現在の場所に残ります。';

  @override
  String get networkStorageFlaggedDownloads => '対応が必要なダウンロード';

  @override
  String offlineDownloadedOfTotal(int downloaded, int total) {
    return '$downloaded / $total をダウンロード済み';
  }

  @override
  String get matchSource => '曲に合わせる';

  @override
  String get matchSourceFormatDescription =>
      'DAC が対応していれば曲のサンプルレートとビット深度をそのまま使います';

  @override
  String get usbDacChooseOutputTitle => 'USB DAC が接続されました';

  @override
  String usbDacChooseOutputMessage(String device) {
    return '$device でどのように再生しますか？';
  }

  @override
  String get usbDacAndroidShared => 'Android オーディオ（共有ミキサー）';

  @override
  String get usbDacAndroidSharedSubtitle =>
      'Android の USB オーディオ経路とシステム音量を使用します。';

  @override
  String get usbDacDirectDsp => 'DSP 付きダイレクト USB';

  @override
  String get usbDacDirectDspSubtitle =>
      'Flick が EQ・DSP・ソフトウェア音量で DAC を直接制御します。ビットパーフェクトはオフです。';

  @override
  String get usbDacDirectBitPerfect => 'ダイレクト USB（ビットパーフェクト）';

  @override
  String get usbDacDirectBitPerfectSubtitle =>
      'Android のミキシングと DSP を回避し、最もクリーンな経路で再生します。';

  @override
  String get usbDacDirectVolumeOnly => 'ダイレクト USB — 音量のみ';

  @override
  String get usbDacDirectVolumeOnlySubtitle =>
      '対応している場合は元のサンプルレートを維持し、Android のミックスとエフェクトを回避して音量調整を有効にします。ビットパーフェクトはオフです。';

  @override
  String get disabledInVolumeOnlyUsbDac => '音量のみモードでは無効です（元のサンプルレートを維持）';

  @override
  String get enableSoftwareVolume => 'ソフトウェア音量を有効にする';

  @override
  String get enableSoftwareVolumeTitle => 'ソフトウェア音量を使用しますか？';

  @override
  String get enableSoftwareVolumeMessage =>
      '音量のみモードはビットパーフェクトをオフにし、ソフトウェアで減衰を適用するため音声サンプルが変化します。DAC が対応している場合、Flick は元のサンプルレートを維持します。';

  @override
  String get sourceFormat => 'ソース形式';

  @override
  String get requestedOutputFormat => '要求形式';

  @override
  String get negotiatedUsbFormat => 'ネゴシエートされた USB 形式';

  @override
  String get usbOutputFormatStrategy => '出力形式ストラテジー';

  @override
  String get resamplingActiveLabel => 'リサンプリング中';

  @override
  String get resamplingInactiveLabel => 'リサンプリングなし';

  @override
  String get dspProcessingActive => 'DSP 処理が有効';

  @override
  String get bitPerfectProcessingBypassed => 'ビットパーフェクト経路 · DSP バイパス';

  @override
  String usbDacOutputModeApplied(String mode, String device) {
    return '$device で $mode を有効にしました。';
  }

  @override
  String usbDacOutputModeFailed(String mode, String device) {
    return '$device を $mode に切り替えられませんでした。USB 診断を確認してください。';
  }

  @override
  String get buildFlavorCanary => 'nightly — テストビルド';

  @override
  String get canaryUpdateAvailable => 'nightly アップデートあり';

  @override
  String get canaryUpdateSubtitle => 'テスト用の新しい nightly ビルドがあります。';

  @override
  String get downloadCanaryUpdate => 'nightly をダウンロード';

  @override
  String get getCanaryUpdate => 'GitHub から最新の nightly ビルドを入手します。';

  @override
  String get flickChecksCanaryChannelFor =>
      'Flick はオンライン時に GitHub の nightly リリースを確認します';

  @override
  String get canaryUpdateDownloading => 'nightly アップデートをダウンロード中…';

  @override
  String canaryUpdateDownloadingPercent(int percent) {
    return 'nightly アップデートをダウンロード中… $percent%';
  }

  @override
  String get canaryUpdateVerifying => 'nightly アップデートを確認中…';

  @override
  String get canaryUpdateVerificationFailed => 'ダウンロードしたアップデートを検証できませんでした。';

  @override
  String get canaryUpdatePermissionRequired =>
      'Flick Nightly にインストールを許可してから、Flick に戻って続行してください。';

  @override
  String get canaryUpdateAllowInstalls => 'インストールを許可';

  @override
  String get canaryUpdateInstalling => 'システムのインストーラーでアップデートを確認してください。';

  @override
  String get canaryUpdateFailed => 'nightly アップデートをインストールできませんでした。';

  @override
  String get canaryUpdateCanceled => 'nightly アップデートをキャンセルしました。';

  @override
  String get canaryUpdateInstalled => 'nightly アップデートをインストールしました。';

  @override
  String get reduceVolumeOnStartup => '起動時に音量を下げる';

  @override
  String get reduceVolumeOnStartupSubtitle =>
      'ヘッドフォンを接続した状態で Flick を起動したとき、再生音量を安全なレベルまで下げます。新しい接続では常に下げます。';

  @override
  String get scrobbleToLastFm => 'Last.fm にスクロブル';

  @override
  String get scrobbleToLastFmSubtitle =>
      '接続中かつこの設定がオンの場合のみ再生履歴を送信します。オフにすると未送信分は破棄されます。';

  @override
  String get scrobbleToListenBrainz => 'ListenBrainz にスクロブル';

  @override
  String get scrobbleToListenBrainzSubtitle =>
      '接続中かつこの設定がオンの場合のみ再生履歴を送信します。オフにすると未送信分は破棄されます。';

  @override
  String get scrobblingPaused => 'スクロブルは一時停止中です';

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
  String get couldNotEmbedArtwork => 'オーディオファイルにアートワークを埋め込めませんでした。';

  @override
  String couldNotEmbedArtworkWithReason(String error) {
    return 'アートワークを埋め込めませんでした: $error';
  }

  @override
  String get couldNotRestoreOriginalAudioFile =>
      '元のオーディオファイルを復元できませんでした。ファイルが破損している可能性があります。';

  @override
  String get couldNotVerifyEmbeddedArtwork =>
      '埋め込んだアートワークを確認できませんでした。元のファイルを復元しました。';

  @override
  String get fileChangedWhileEmbeddingArtwork =>
      'アートワークの埋め込み中にオーディオファイルが変更されました。もう一度お試しください。';

  @override
  String get onlyLocalSongsCanEmbedArtwork => 'ローカルの曲にのみアートワークを埋め込めます。';

  @override
  String get onlyFlacAndMp3SupportArtworkEmbedding =>
      'アートワークの埋め込みは現在 FLAC と MP3 ファイルのみに対応しています。';

  @override
  String get embedInAudioFile => 'オーディオファイルに埋め込む';

  @override
  String get embedArtworkOnlySong => '埋め込みはこの曲のみに適用されます。';

  @override
  String get embedArtworkOnlineUnavailable =>
      'オンラインのアートワークは埋め込めません。所有しているか使用許可のあるローカルの JPEG または PNG 画像を選択してください。';

  @override
  String get embedArtworkConfirmTitle => 'このファイルにアートワークを埋め込みますか？';

  @override
  String get embedArtworkConfirmBody =>
      'Flick はこのオーディオファイルに埋め込まれたフロントカバーを置き換えます。他のタグ、画像、オーディオデータは保持されます。書き込みに失敗した場合、元のファイルが復元されます。';

  @override
  String get embedArtworkRightsConfirmation => 'この画像を所有しているか、使用許可があります。';

  @override
  String get embedArtworkConfirmButton => '埋め込む';

  @override
  String embeddedArtworkFor(String title) {
    return '$title にアートワークを埋め込みました';
  }

  @override
  String get gridColumns => 'グリッドの列数';

  @override
  String get gridColumnsAutomaticHint => '画面の幅に合わせます';

  @override
  String albumGridColumnsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 列',
      one: '1 列',
    );
    return '$_temp0';
  }

  @override
  String get songViewGrid => '曲の表示：グリッド';

  @override
  String get useTheGridSongsBrowser => 'グリッドの曲ブラウザを使用する';
}
