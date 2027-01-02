// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appRouterTitle => '应用音频路由';

  @override
  String get appRouterSubtitle => '实验性功能 · 通过 Flick 的 USB 输出播放其他应用的音频。';

  @override
  String get appRouterRoutingSection => '路由';

  @override
  String get appRouterOptionsSection => '选项';

  @override
  String get appRouterEnable => '启用应用音频路由';

  @override
  String get appRouterEnableHint => '显示路由控件。每次会话仍需手动开始。';

  @override
  String get appRouterSilencePhoneOutput => '路由时静音手机输出';

  @override
  String get appRouterPhoneOutputSummary =>
      '将 Android 媒体音量设为零，其他应用也会受影响。DAC 音量保持不变。';

  @override
  String get appRouterSilencePhoneOutputHint =>
      '将 Android 媒体音量设为零，不改变 DAC 音量。其他媒体应用也会静音。停止时恢复原音量，但若你更改了音量或音频输出，则不恢复。请在开始前设置。';

  @override
  String get appRouterPhoneOutputSilenced => 'Android 媒体输出已静音 · DAC 音量未改变';

  @override
  String get appRouterUnavailable => '需要 Android 10 或更高版本以及兼容的 USB DAC。';

  @override
  String get appRouterEchoTitle => '检查手机是否也在发声';

  @override
  String get appRouterEchoWarning =>
      'Android 会复制音频，而不是替代正常输出。如果手机和 DAC 同时发声，可启用手机输出静音选项，或将 Android 媒体音量降至零。停止路由或拔出 DAC 后，源应用仍会继续播放。';

  @override
  String get appRouterCaptureExplanation =>
      '只能路由所选应用允许 Android 采集的音频。音频到达 Flick 前可能已被 Android 混音或重采样。这不是经过验证的源到 DAC 位完美播放，延迟也不适合视频。';

  @override
  String get appRouterSource => '音乐应用';

  @override
  String get appRouterChooseSource => '选择应用';

  @override
  String get appRouterDac => 'USB 数模转换器';

  @override
  String get appRouterChooseDac => '选择已连接的 DAC';

  @override
  String get appRouterNoDacs => '未发现 USB DAC。请连接后刷新。';

  @override
  String get appRouterRefresh => '刷新 DAC';

  @override
  String get appRouterFormat => '采集：48 kHz · 16 位 · 立体声 PCM';

  @override
  String get appRouterSourceUnverified => '源音频保真度未验证';

  @override
  String appRouterDacRate(int rate) {
    return 'DAC：$rate Hz';
  }

  @override
  String appRouterBufferFill(int buffer) {
    return '缓冲：$buffer ms';
  }

  @override
  String get appRouterNoAudio =>
      '目前只收到静音。请在所选应用中播放音乐。如果启用了手机输出静音，请停止路由、关闭该选项后重试；部分设备也会将采集静音。否则，可能是应用或设备禁止采集。';

  @override
  String get appRouterStop => '停止路由';

  @override
  String get appRouterStart => '开始路由';

  @override
  String get appRouterStartHint => '在 Android 中授予音频访问和采集权限，然后在所选应用中播放。';

  @override
  String get appRouterAfterStart =>
      '然后打开音乐应用并在那里播放。Flick 将保持停止，直到你停止路由并手动在 Flick 中再次播放。';

  @override
  String get appRouterHowItWorks => '路由如何工作';

  @override
  String get appRouterPermissions =>
      'Android 将请求音频权限（标为麦克风）及采集授权。Flick 只采集播放音频，不使用麦克风。不保存音频，也不通过网络发送。';

  @override
  String get appRouterPermissionDenied => '未授予音频采集或 USB 权限。';

  @override
  String get appRouterSearchApps => '搜索已安装的应用';

  @override
  String get appRouterNoApps => '没有匹配的应用。';

  @override
  String get appRouterCheckingPermissions => '正在检查音频和 USB 权限…';

  @override
  String get appRouterPreparing => '正在停止 Flick 播放…';

  @override
  String get appRouterConsent => '正在等待 Android 授权…';

  @override
  String get appRouterStarting => '正在启动音频采集…';

  @override
  String get appRouterCapturing => '正在路由音频';

  @override
  String get appRouterStopping => '正在停止并释放 USB…';

  @override
  String get appRouterFailed => '路由因错误而停止';

  @override
  String get appRouterStopped => '未在路由';

  @override
  String get appRouterEnableRequired => '请先在 Android 10 或更高版本上启用应用音频路由。';

  @override
  String get appRouterAlreadyRunning => '已有应用音频路由会话正在启动或运行。';

  @override
  String get appRouterStopBeforeChanging => '请先停止应用音频路由，再更改手机输出静音设置。';

  @override
  String get appRouterSaveFailed => '无法保存应用音频路由设置。';

  @override
  String get appRouterDiagnosticsTitle => '会话诊断';

  @override
  String get appRouterDiagnosticsHint =>
      '复制设备、应用和音频流信息，不包含音频或曲目信息。上一会话仅在 Flick 进程运行期间保留。分享前请检查报告。';

  @override
  String get appRouterDiagnosticsEmpty => '开始路由会话以收集诊断信息。复制操作不会开始播放或采集。';

  @override
  String get appRouterDiagnosticsCurrent => '当前会话';

  @override
  String get appRouterDiagnosticsLast => '上一会话';

  @override
  String appRouterDiagnosticsSummary(
    int seconds,
    String underruns,
    String dropped,
  ) {
    return '$seconds 秒 · 欠载：$underruns · 丢失采样：$dropped';
  }

  @override
  String get appRouterCopyDiagnostics => '复制诊断信息';

  @override
  String get appRouterDiagnosticsCopied => '已复制应用音频路由诊断信息';

  @override
  String get lockScreenVisualizerTitle => '锁屏可视化';

  @override
  String get lockScreenVisualizerDescription =>
      '在锁屏上方仅显示纯黑背景的流畅全屏可视化。外观类似息屏显示，但不是系统息屏显示。设备仍保持锁定，不会自动打开。';

  @override
  String get lockScreenVisualizerOpen => '打开可视化页面';

  @override
  String get lockScreenVisualizerInstructions =>
      '在此打开，然后锁定并唤醒手机。沿用可视化样式、颜色、频率和动态。轻点屏幕或返回即可关闭。屏幕仍会正常超时关闭，不会在系统息屏显示中播放动画。';

  @override
  String get lockScreenVisualizerHint =>
      '轻点屏幕或返回即可关闭，设备仍保持锁定。此页面不会在系统息屏显示中播放动画。';

  @override
  String get lockScreenVisualizerNoTrack => '在 Flick 中播放歌曲以查看频谱。';

  @override
  String get lockScreenVisualizerPaused => '播放已暂停';

  @override
  String get lockScreenVisualizerOpenFailed =>
      '无法打开。请保持 Flick 解锁，使用标准（just_audio）或 Flick 高品质引擎 PCM，并按需允许麦克风权限。';

  @override
  String get lockScreenVisualizerSimulatedTitle => '模拟息屏显示（实验性）';

  @override
  String get lockScreenVisualizerSimulatedDescription =>
      '锁屏且正在播放歌曲时点亮屏幕并显示相同的可视化。这不是系统息屏显示：屏幕会保持亮起、更耗电，并需要“显示在其他应用上层”权限。30 分钟后或电量低时停止。';

  @override
  String get lockScreenVisualizerSimulatedPermission =>
      '请在系统设置中允许“显示在其他应用上层”以使用模拟息屏显示。';

  @override
  String get tourCore => '查找和播放音乐';

  @override
  String get tourLibrary => '音乐库工具';

  @override
  String get tourPlayer => '播放器和队列';

  @override
  String get tourAppearance => '打造你的 Flick';

  @override
  String get tourAudio => '音频和输出';

  @override
  String get tourGuides => '探索指南';

  @override
  String get tourPickerBody => '选择一个简短指南。试用真实控件，或按自己的节奏继续。';

  @override
  String get tourWelcomeTitle => '离你的音乐，只差一步';

  @override
  String get tourWelcomeBody => '找一首歌，播放它，再认识一下播放器。你可以操作真实控件，也可以直接继续，或随时退出。';

  @override
  String get tourAddBody =>
      '选择一个音乐文件夹，Flick 只会扫描该文件夹。你可以取消选择，也可以不添加任何内容直接继续。音乐库准备好后，即可使用歌曲列表和播放器控件。';

  @override
  String get tourSearchBody =>
      '在高亮的搜索框中输入歌曲或歌手。若导航栏已添加搜索，搜索会位于独立标签页。想直接浏览也可以继续。';

  @override
  String get tourPlayTitle => '选一首想听的歌';

  @override
  String get tourPlayBody =>
      '点按你想听的歌曲。播放成功后，指南会进入下一步。不会自动开始播放；没有音乐或播放失败时，也可以继续。';

  @override
  String get tourMiniBody =>
      '迷你播放器随音乐出现。点按它可打开完整播放器，也可以使用下方按钮。需要先加载一首歌；没有歌曲也可以继续。';

  @override
  String get tourFullBody =>
      '在播放器中暂停、切歌和调整进度。队列、歌词及其他操作取决于你选择的布局。指南不会更改音量、队列或音频设置。';

  @override
  String get tourFinishTitle => '接下来，交给你';

  @override
  String get tourFinishBody =>
      '点按「完成」关闭指南。你可以探索其他指南，也可以随时前往 设置 → 应用信息 → 交互式教程 再次查看。';

  @override
  String get tourSortBody => '打开高亮的排序控件，了解排序和筛选。只需打开即可，无须更改音乐库视图。';

  @override
  String get tourActionsBody =>
      '长按歌曲可查看下一首播放、队列和歌曲信息等操作。仅打开菜单不会更改队列。没有歌曲时可以继续。';

  @override
  String get tourPlaylistsBody =>
      '在音乐库菜单或自定义导航中找到播放列表。通过歌曲操作将其加入播放列表。完整操作可查看播放列表指南。';

  @override
  String get tourQueueBody =>
      '从完整播放器打开队列，查看即将播放的歌曲。按钮位置取决于布局。你可以仅查看，不必调整顺序或移除歌曲。';

  @override
  String get tourLyricsBody =>
      '如果布局中有歌词按钮，可在完整播放器中打开。并非每首歌都有歌词。控件或歌词不可用时，可以继续或阅读手册。';

  @override
  String get tourNavBody => '长按导航栏进行自定义，或使用下方按钮打开导航设置。标签和顺序由你决定，指南不会替你更改。';

  @override
  String get tourPlayerLayoutTitle => '适合你的播放器';

  @override
  String get tourLayoutBody => '在播放器布局中选择外观和显示的操作。是否更改，完全由你决定。';

  @override
  String get tourOutputTitle => '了解音频输出';

  @override
  String get tourOutputBody =>
      '音频设置显示可用的输出路径。USB DAC 和设备高解析度支持取决于硬件。指南不会启用模式，也不保证位完美输出；请查看播放器的输出指示。';

  @override
  String get tourDspTitle => '有意识地调整声音';

  @override
  String get tourDspBody =>
      '均衡器和其他 DSP 工具均可选。处理会改变信号，位完美模式会绕过受支持的处理。可以只浏览控件而不启用任何功能，再按喜好调整。';

  @override
  String get tourNotNow => '暂时不用';

  @override
  String get tourEnd => '结束教程';

  @override
  String get tourStart => '开始教程';

  @override
  String get tourContinue => '继续';

  @override
  String get tourUseCurrent => '使用当前歌曲';

  @override
  String get tourReadMore => '在手册中阅读此节';

  @override
  String get tourOpenNavigation => '打开导航设置';

  @override
  String get tourOpenLayout => '打开播放器布局';

  @override
  String get tourOpenAudio => '打开音频设置';

  @override
  String get tourActionConfirmed => '操作成功，进入下一步。';

  @override
  String get tourUnavailable => '看不到控件？可以继续，或查看下方手册。';

  @override
  String get onboardingShowMeAround => '带我了解';

  @override
  String get onboardingStartListening => '开始聆听';

  @override
  String get onboardingExplore => '探索 Flick';

  @override
  String get musicImportChooseFolder => '选择音乐文件夹';

  @override
  String get musicImportChooseAnother => '选择其他文件夹';

  @override
  String get musicImportPrivacy =>
      'Flick 可以通过 Android 媒体库自动查找音乐，也可以扫描你选择的文件夹。之后可在设置中管理来源。';

  @override
  String get musicImportPicking => '请在系统选择器中选择文件夹。也可以取消，稍后再来。';

  @override
  String get musicImportScanning => '正在扫描音乐。你可以在扫描期间继续探索。';

  @override
  String get musicImportStopping => '正在停止扫描…';

  @override
  String get musicImportEmpty => '未找到支持的音频。请尝试其他来源或文件夹。';

  @override
  String get musicImportCancelled => '已取消导入。已导入的歌曲会保留在音乐库中，你可以随时重试。';

  @override
  String get musicImportUnavailable => '此文件夹不可用。请重新连接存储设备后重试，或重新选择该文件夹以恢复访问权限。';

  @override
  String get musicImportFailed => '无法导入此文件夹。请确认能够访问，然后重试或选择其他文件夹。';

  @override
  String get musicImportOverlapping =>
      '此文件夹与音乐库中的已有文件夹重叠。请选择其他文件夹，或在设置中重新扫描已有文件夹。';

  @override
  String get musicImportBusy => '另一项音乐库任务正在运行。请等待完成，或停止该任务后再导入。';

  @override
  String get musicImportInterrupted => '上次导入已中断。你可以重试扫描此文件夹，或选择其他文件夹。';

  @override
  String musicImportLibraryCount(int count) {
    return '音乐库中有 $count 首歌曲。';
  }

  @override
  String musicImportFound(int count) {
    return '已找到 $count 首歌曲';
  }

  @override
  String musicImportProcessed(int processed, int total) {
    return '已处理 $processed / $total 个文件';
  }

  @override
  String get filipinoDonationNote => '感谢你支持 Flick。';

  @override
  String get playingLabel => '播放中';

  @override
  String get aDraggableOverlayShowsWhileUsing => '使用其他应用时显示可拖动的悬浮窗';

  @override
  String get aLittleRecordOfWhatStayed => '记录下那些被你反复播放的旋律。';

  @override
  String get aNewerFlickBuildIsOn => 'Play Store 上有更新的 Flick 版本。';

  @override
  String get aPlaylistWithThisNameAlready => '已存在同名播放列表';

  @override
  String get aPremiumMusicPlayerWithCustom =>
      '一款内置自定义 UAC 2.0、由 Rust 驱动的高品质音乐播放器，带来最佳音频体验。';

  @override
  String get aSmoothContinuousWaveAcrossFrequencies => '横跨各频率的平滑连续波形';

  @override
  String get aSongWithALongTitle => '一首标题很长的歌曲，用于预览';

  @override
  String get aSwipeGestureWhenConfigured => '配置好滑动手势后，可用它在迷你播放器内切换内嵌的可视化效果。';

  @override
  String get aTighterMixOfFavoritesAnd => '收藏与反复回味的歌曲更紧凑的混合。';

  @override
  String get aWeekAndCountingYourDedication => '已坚持一周，你的用心看得见。';

  @override
  String get aaudio => 'AAudio';

  @override
  String get aaudioAndroid81 => 'AAudio（Android 8.1+）';

  @override
  String get aaudioWithOpenslEsFallbackDefault => 'AAudio（回退 OpenSL ES，默认）';

  @override
  String get about => '关于';

  @override
  String get aboutFlickPlayer => '关于 Flick Player';

  @override
  String get aboutThisAlbum => '关于这张专辑';

  @override
  String get aboutThem => '关于他们';

  @override
  String get absoluteVolumeSync => '绝对音量同步';

  @override
  String get accentColor => '强调色';

  @override
  String get accuraterip => 'AccurateRip';

  @override
  String achieved(Object arg1) {
    return '已达成 $arg1';
  }

  @override
  String get achievementUnlocked => '成就已解锁';

  @override
  String get activateFallback => '启用回退';

  @override
  String get active => '已启用';

  @override
  String activeBands(Object activeCount) {
    return '$activeCount 个已启用频段';
  }

  @override
  String get activeDays => '活跃天数';

  @override
  String get activeQueue => '当前队列';

  @override
  String get adaptive => '自适应';

  @override
  String get add => '添加';

  @override
  String get addANextTrackButton => '添加“下一首”按钮';

  @override
  String get addAPreviousTrackButton => '添加“上一首”按钮';

  @override
  String get addAtLeastOneLyricLine => '请先添加至少一行歌词。';

  @override
  String get addDescription => '添加说明';

  @override
  String get addDescription2 => '添加说明';

  @override
  String get addMusicFolder => '添加音乐文件夹';

  @override
  String get addMusicFoldersInSettings => '在设置中添加音乐文件夹';

  @override
  String get addMusicWithAlbumTagsTo => '添加带专辑标签的音乐即可在此看到';

  @override
  String get addMusicWithArtistTagsTo => '添加带艺术家标签的音乐即可在此看到';

  @override
  String get addServer => '添加服务器';

  @override
  String get addSongsFromThePlayerMenu => '从播放器菜单添加歌曲';

  @override
  String get addSongsFromThePlayerOr => '从播放器或歌曲操作菜单添加歌曲';

  @override
  String addSongsToPlaylist(Object arg1) {
    return '添加 $arg1 首歌曲到播放列表';
  }

  @override
  String addSongsToPlaylist2(Object arg1) {
    return '添加 $arg1 首歌曲到播放列表';
  }

  @override
  String get addTheSearchTabVia => '长按导航栏 →「底栏设置」即可添加「搜索」标签页。';

  @override
  String get addToFavorites => '添加到收藏';

  @override
  String get addToFavorites2 => '添加到收藏';

  @override
  String get addToPlaylist => '添加到播放列表';

  @override
  String get addToPlaylist2 => '添加到播放列表';

  @override
  String get addToQueue => '添加到队列';

  @override
  String get addToQueue2 => '添加到播放队列';

  @override
  String addedSongsTo(Object arg1, Object arg2) {
    return '已将 $arg1 首歌曲添加到“$arg2”';
  }

  @override
  String addedSongsTo2(Object arg1, Object playlistName) {
    return '已将 $arg1 首歌曲添加到 $playlistName';
  }

  @override
  String addedSongsToFavorites(Object arg1) {
    return '已将 $arg1 首歌曲添加到收藏';
  }

  @override
  String addedSongsToFavorites3(Object arg1) {
    return '已将 $arg1 首歌曲添加到收藏';
  }

  @override
  String addedTo(Object arg1) {
    return '已添加到 $arg1';
  }

  @override
  String addedTo2(Object arg1) {
    return '已添加到“$arg1”';
  }

  @override
  String get addedToFavorites => '已加入收藏';

  @override
  String addedToFavorites2(Object arg1) {
    return '已将“$arg1”添加到收藏';
  }

  @override
  String get addingFavorites => '添加收藏';

  @override
  String get addingTheWidget => '添加小组件';

  @override
  String get addsPreDriveAndCatchesPeaks => '增加前置驱动，并针对最终输出上限抑制峰值。';

  @override
  String get adjustAudioFrequencies => '根据耳机、听力和个人喜好调整声音';

  @override
  String get adjustPlaybackSpeed05x => '在倍速控制中调整播放速度（0.5x–2x），音高保持不变。';

  @override
  String get adjustSpacingBetweenButtons => '调整按钮之间的间距';

  @override
  String get adjustTheMiniPlayerSurface => '调整迷你播放器的表面';

  @override
  String get adjustTheSizeOfTheBottom => '调整底部栏的大小';

  @override
  String get adjustTheSizeOfTheIcons => '调整图标的大小';

  @override
  String get adjustTheWidthOfTheBottom => '从两侧向中间收窄底栏';

  @override
  String get advanceToARandomCategory => '随机切换到一个分类';

  @override
  String get advanceToTheNextCategoryAlphabetically => '按字母顺序切换至下一个分类';

  @override
  String get advanceToTheNextMostRecently => '切换至最近添加的下一个分类';

  @override
  String get advanced => '高级';

  @override
  String get advancedMode => '高级模式';

  @override
  String get afterHours => '深夜时光';

  @override
  String get afterScanningMatchFilesWithMissing =>
      '扫描后，把标签缺失的文件与 Apple Music 匹配。只有高置信度的匹配会自动应用。';

  @override
  String get air => '空气感';

  @override
  String get alacAudio => 'ALAC 音频';

  @override
  String alacBit(Object arg1) {
    return 'ALAC ${arg1}bit';
  }

  @override
  String get album => '专辑';

  @override
  String get albumArt => '专辑封面';

  @override
  String get albumArt2 => '专辑封面';

  @override
  String get albumArtImport => '专辑封面导入';

  @override
  String get albumArtist => '专辑艺术家';

  @override
  String get albumArtists => '专辑艺术家';

  @override
  String get albumArtwork => '专辑封面';

  @override
  String get albumColors => '专辑配色';

  @override
  String get albumComplete => '专辑完整（根据标签）';

  @override
  String get albumCompleteExplanation => '根据文件标签，所有预期的曲目和光盘都已收录在音乐库中。';

  @override
  String get albumCompleteShort => '完整';

  @override
  String get albumCompleteTitle => '专辑曲目已齐全';

  @override
  String get albumCompleteVerificationNote => '仅依据文件标签，未与在线曲目列表比对。';

  @override
  String get albumCompletenessUnknown => '无法根据曲目标签确认专辑是否完整。';

  @override
  String get albumCount => '专辑数量';

  @override
  String get albumDetail => '专辑详情';

  @override
  String get albumIncompleteShort => '不完整';

  @override
  String get albumLimit => '专辑上限';

  @override
  String albumMissingDiscNumbers(String numbers) {
    return '缺少光盘编号：$numbers';
  }

  @override
  String albumMissingDiscs(int count) {
    return '缺少 $count 张光盘';
  }

  @override
  String albumMissingPositions(String positions) {
    return '缺少位置（光盘:曲目）：$positions';
  }

  @override
  String albumMissingTrackNumbers(String numbers) {
    return '缺少曲目编号：$numbers';
  }

  @override
  String albumMissingTracks(int count) {
    return '缺少 $count 首曲目';
  }

  @override
  String get albumName => '专辑名称';

  @override
  String get albumOptions => '专辑选项';

  @override
  String get albums => '专辑';

  @override
  String albums2(Object arg1) {
    return '$arg1 张专辑';
  }

  @override
  String albums3(Object _totalAlbums) {
    return '$_totalAlbums 张专辑';
  }

  @override
  String get albumsAppearAsAGrid => '专辑以封面网格展示。点击任意专辑打开详情页，查看完整曲目列表。';

  @override
  String get albumsShownPerPage => '每页显示的专辑数';

  @override
  String albumsSongs(Object arg1, Object arg2) {
    return '$arg1 张专辑 • $arg2 首歌曲';
  }

  @override
  String get alignLyricTextToTheCenter => '歌词文本居中对齐';

  @override
  String get alignLyricTextToTheLeft => '歌词文本左对齐';

  @override
  String get alignLyricTextToTheRight => '歌词文本靠右对齐';

  @override
  String get all => '全部';

  @override
  String get allArtists => '全部艺术家';

  @override
  String get allClearNoDuplicates => '全部干净 — 无重复项';

  @override
  String get allDataIsStoredLocallyOn =>
      '音乐库元数据、播放历史、播放列表、均衡器预设和应用偏好设置均存储在设备本地。Last.fm、ListenBrainz 和网络音乐源的凭据保存在由 Android Keystore 支持的安全存储中。Last.fm 密码绝不会被存储。只有你启用集成时，数据才会离开设备。';

  @override
  String get allFavoritedTracksInOne => '所有收藏曲目集中在这里。可播放、随机播放或在此管理。';

  @override
  String get allFolders => '所有文件夹';

  @override
  String get allFormats => '所有格式';

  @override
  String get allFrequenciesEqually => '所有频率均衡显示';

  @override
  String get allPass => '全通';

  @override
  String get allResultsAreHiddenByActive => '所有结果均被当前筛选条件隐藏。';

  @override
  String get allSongs => '所有歌曲';

  @override
  String get allWordsStamped => '所有词已标记';

  @override
  String get allowFlickToRunWithoutAggressive =>
      '允许 Flick 不受严格后台限制运行，以保持重新扫描和后台功能正常';

  @override
  String get allowed => '允许';

  @override
  String get alphabetical => '按字母顺序';

  @override
  String get alphabeticalIndexRailOnTheSongs => '歌曲界面的字母索引栏';

  @override
  String get alsoRespectsYourSystemTextSize => '同时遵循系统文字大小';

  @override
  String alt(Object arg1) {
    return 'Alt $arg1';
  }

  @override
  String get amber => '琥珀色';

  @override
  String get analyzeLoudnessAndWriteReplaygainTags =>
      '分析响度并为所有歌曲写入 ReplayGain 标签';

  @override
  String get analyzingAudio => '正在分析音频';

  @override
  String get analyzingLoudness => '正在分析响度';

  @override
  String get andArtwork => ' 和封面';

  @override
  String andMoreInRotation(Object arg1) {
    return '$arg1 等更多常听';
  }

  @override
  String get android => 'Android';

  @override
  String get androidAudioApi => 'Android 音频 API';

  @override
  String get androidBlockedWritingToThisFile =>
      'Android 禁止写入此文件。请在设置中移除并重新添加该文件夹以授予编辑权限，然后重试。';

  @override
  String get androidDeveloperOptionsTheReliableWay =>
      'Android 开发者选项——切换编解码器最可靠的方式（应用内强制走的是被官方 Android 屏蔽的隐藏系统 API）';

  @override
  String get androidDidNotReturnGalleryPath => 'Android 没有返回已保存图片的相册路径。';

  @override
  String get androidDockRoute => 'Android 底座路由';

  @override
  String get androidManagedRustPlaybackPathUsing =>
      '由 Android 管理的 Rust 播放路径，使用原生 Oboe 后端。';

  @override
  String get androidUsbRoute => 'Android USB 路由';

  @override
  String get animatedAlbumArt => '动态专辑封面';

  @override
  String get animationStyle => '动画样式';

  @override
  String get animationStyleAndFrequencyFocus => '动画样式与频率焦点';

  @override
  String get animations => '动画';

  @override
  String get animationsAndHapticFeedback => '动画与触感反馈';

  @override
  String get animationsAndHapticFeedbackToggles => '动画与触感反馈开关。';

  @override
  String get apiKey => 'API 密钥';

  @override
  String get appInfo => '应用信息';

  @override
  String get appTitle => 'Flick 音乐播放器';

  @override
  String get appearance => '外观';

  @override
  String get appearsInTheOverflowMenu => '显示在溢出菜单中';

  @override
  String get appleMusicDataUnavailable => 'Apple Music 数据不可用';

  @override
  String get appleMusicDataUpdated => 'Apple Music 数据已更新';

  @override
  String get appleMusicLookupFailedCheckYour => 'Apple Music 查询失败，请检查网络连接。';

  @override
  String get appleMusicMotionArtOnAlbums => '播放动态封面，并为静态封面添加轻微的缩放和光晕效果';

  @override
  String appliedAutoeqFor(Object arg1) {
    return '已为 $arg1 应用 AutoEQ';
  }

  @override
  String get apply => '应用';

  @override
  String apply2(Object arg1) {
    return '应用 $arg1';
  }

  @override
  String get applySelected => '应用所选';

  @override
  String applyTo(int count) {
    return '应用到 $count 首歌曲';
  }

  @override
  String get applyingNewAudioEngine => '正在应用新的音频引擎…';

  @override
  String get apr => '4 月';

  @override
  String get aptxAdaptive => 'aptX Adaptive';

  @override
  String get aptxHd => 'aptX HD';

  @override
  String get areYouSureYouWantTo => '确定要删除此播放列表吗？';

  @override
  String get areYouSureYouWantTo2 => '确定要清空全部收听历史吗？此操作无法撤销。';

  @override
  String get areYouSureYouWantTo3 => '确定要重置所有 UAC2 偏好设置吗？此操作无法撤销。';

  @override
  String get artResolution => '封面分辨率';

  @override
  String get artist => '艺术家';

  @override
  String get artistDetail => '艺术家详情';

  @override
  String get artistIsNotAvailableForThis => '此歌曲没有可用的艺术家';

  @override
  String get artistList => '艺术家列表';

  @override
  String get artistName => '艺术家名称';

  @override
  String artistUnit(int count) {
    return '位';
  }

  @override
  String get artists => '艺术家';

  @override
  String artists2(Object arg1) {
    return '$arg1 位艺术家';
  }

  @override
  String get artistsInRotation => '高频播放的艺术家';

  @override
  String get artwork => '封面';

  @override
  String get artworkCacheLimit => '封面缓存上限';

  @override
  String artworkCacheLimit2(Object size) {
    return '封面缓存上限：$size';
  }

  @override
  String get artworkCacheLimitUnlimited => '封面缓存无限制';

  @override
  String artworkCachePartialClear(int count) {
    return '无法删除 $count 个封面文件';
  }

  @override
  String get artworkCacheSizeUnavailable => '无法获取大小';

  @override
  String get artworkLoading => '封面加载';

  @override
  String get artworkLoadingFullLibrary => '整个音乐库';

  @override
  String get artworkLoadingFullLibrarySubtitle => '在缓存上限内后台预加载所有封面';

  @override
  String get artworkLoadingSmart => '智能';

  @override
  String get artworkLoadingSmartSubtitle => '仅加载可见和正在播放的音乐封面';

  @override
  String get clearCachedAlbumArtGeneric => '将移除缓存的专辑封面。歌曲和原始封面文件会保留。';

  @override
  String get artworkCacheCleared => '封面缓存已清除';

  @override
  String get artworkCard => '封面卡片';

  @override
  String get fluidBackground => '流体背景';

  @override
  String get fluidBackgroundSubtitle => '使用 Diffuse 的流体渲染器。安装 Diffuse 后即可启用';

  @override
  String get getDiffuseForFluidBackgrounds => '获取 Diffuse 以使用流体背景';

  @override
  String get diffuseInstallBody => '流体背景由 Diffuse 渲染。请安装 Diffuse，然后再次选择流体背景。';

  @override
  String get getDiffuse => '获取 Diffuse';

  @override
  String get notNow => '以后再说';

  @override
  String get installDiffuse => '安装 Diffuse';

  @override
  String get installDiffuseSubtitle => '为两种播放器布局解锁 Diffuse 的流体渲染器';

  @override
  String artworkLookupFailed(int status) {
    return '封面查询失败（HTTP $status）。';
  }

  @override
  String get artworkLookupInvalidData => '封面查询返回了无效数据。';

  @override
  String get artworkLookupTemporarilyUnavailable => '封面查询暂时不可用。';

  @override
  String get artworkPlacement => '封面位置';

  @override
  String get artworkPlacement2 => '封面位置';

  @override
  String get artworkSize => '封面大小';

  @override
  String get artworkSize2 => '封面尺寸';

  @override
  String get asmrDreams => 'ASMR 之梦';

  @override
  String atKhzBit(Object arg1, Object arg2) {
    return ' ${arg1}kHz/${arg2}bit';
  }

  @override
  String get atLeastOneVersionMustStay => '至少需保留一个版本。';

  @override
  String get attack => '起音';

  @override
  String get audio => '音频';

  @override
  String get audioFocus => '音频焦点';

  @override
  String get audioFormat => '音频格式';

  @override
  String get audioFormatIsDisabled => '音频格式已禁用';

  @override
  String get audioPathSummaryTitle => '你的音频路径';

  @override
  String get audioPathProcessing => '处理';

  @override
  String get audioProcessingBypassed => '已绕过受支持的处理';

  @override
  String get audioProcessingResampling => '重采样已启用';

  @override
  String get audioProcessingDsdToPcm => 'DSD 已转换为 PCM';

  @override
  String get audioProcessingVolumeOnly => '仅音量';

  @override
  String get audioProcessingDspActive => 'DSP 已启用';

  @override
  String get audioProcessingFallback => '正在使用备用路径';

  @override
  String get audioPathChecksBitPerfectOff => 'Bit Perfect 已关闭';

  @override
  String get passthroughDisabledBySelectedMode => '已因所选模式禁用';

  @override
  String get audioPathExplanationVolumeOnly =>
      '已为直连 USB 选择“仅音量”模式。DSP 已绕过，但 Bit Perfect 被有意关闭。';

  @override
  String get audioPathExplanationDspActive =>
      '直连 USB 正在启用 DSP 处理，因此无法使用 Bit Perfect。';

  @override
  String get audioProcessingNotReported => '此路径未报告';

  @override
  String get pcmConversion => 'PCM 转换';

  @override
  String get audioPathChecksIncomplete => '播放检查未完成';

  @override
  String get dsdFallbackDopVerificationFailed => '无法在此路径上验证 DoP；DSD 已继续转换为 PCM';

  @override
  String get dsdFallbackDopUnavailable => '此路径不支持 DoP；DSD 将转换为 PCM';

  @override
  String get dsdFallbackNativeUnavailable => '此路径不支持原生 DSD；将使用下一个可用模式';

  @override
  String get dsdFallbackMultichannelFolddown => '多声道 DSD 已缩减为立体声 PCM';

  @override
  String get audioPathExplanationDirectUsbPassed =>
      'USB 直通播放已启用。已通过的检查涵盖配置、格式/时钟锁定、负载健康和传输连续性——不包括源头到线缆的字节一致性。';

  @override
  String get audioPathExplanationDirectUsbIncomplete =>
      '已选择 USB 直通路径，但并非所有播放检查都已通过。下方详情显示实际观察到的情况。';

  @override
  String get audioPathExplanationResampling =>
      '此路径正在对曲目重采样。重采样可能是有意为之，但此音频流并非位完美。';

  @override
  String get audioPathExplanationDsdNative =>
      '正在通过当前路径发送原生 DSD。已通过的检查不会测量源头到线缆的字节一致性。';

  @override
  String get audioPathExplanationDsdDop =>
      'DSD 正在以 DSD over PCM（DoP）方式发送。已通过的检查不会测量源头到线缆的字节一致性。';

  @override
  String get audioPathExplanationDsdToPcm =>
      'DSD 已为此路径转换为 PCM。多声道或设备兼容性可能需要这样做。';

  @override
  String get audioPathExplanationFallback => 'Flick 正在使用备用输出路径。下方详情说明了原因。';

  @override
  String get audioPathExplanationManaged =>
      '此路径由 Android 或设备管理。Flick 可以报告所选配置，但这些检查不涵盖 USB 负载健康或源头到线缆的字节一致性。';

  @override
  String get audioPathExplanationAndroidShared =>
      '此路径由 Android 管理。Flick 可以描述所选配置，但无法观察 USB 负载，也无法验证源头到线缆的字节一致性。';

  @override
  String get audioPathExplanationNoDiagnostics =>
      '暂时没有可用的播放诊断信息。播放开始后，此摘要会自动更新。';

  @override
  String get audioPathChecksPassed => '检查已通过';

  @override
  String get audioSignalPath => '音频信号路径';

  @override
  String get audioTestingEquipment => '音频测试设备';

  @override
  String get aug => '8 月';

  @override
  String get auroraSounds => '极光之声';

  @override
  String get authenticationResponseMissingToken => '登录响应里没有令牌';

  @override
  String get auto => '自动';

  @override
  String get autoAdvance => '自动前进';

  @override
  String get autoBeMsbDefaultOnlyChange => '自动 —— 默认 BE-MSB；仅在原生 DSD 出现嘶声时更改';

  @override
  String get autoBitPerfectForUsbDacs => 'USB DAC 自动位完美';

  @override
  String get autoCollapse => '自动收起';

  @override
  String get autoFill => '自动填充';

  @override
  String get autoFocusSearch => '自动聚焦搜索';

  @override
  String get autoFullView => '自动全屏视图';

  @override
  String get autoHideTimeout => '自动隐藏超时';

  @override
  String get autoIdentifyUntaggedAlbums => '自动识别无标签专辑';

  @override
  String get autoNativeDsdOnDapsDop => '自动（推荐）—— 根据设备支持情况选择原生 DSD、DoP 或 PCM 转换';

  @override
  String get autoReconnect => '自动重连';

  @override
  String get autoShowFullViewAfterInactivity => '无操作后自动显示全屏视图';

  @override
  String get autoShowTheSpotifyStyleImmersive => '无操作后自动显示 Spotify 风格沉浸全屏视图';

  @override
  String get autoU8ByteInterleavedRecommended => '自动 — U8 字节交错（推荐）';

  @override
  String get autoeqHeadphones => 'AutoEQ 耳机';

  @override
  String get autoeqHeadphones2 => 'AutoEQ 耳机';

  @override
  String get autoeqOnlineSearchFailed => '无法加载在线预设。内置预设仍可离线使用；请检查型号名称或网络连接。';

  @override
  String get automatic => '自动';

  @override
  String get albumCompletenessBadge => '专辑完整度标记';

  @override
  String get albumCompletenessBadgeDescription => '在专辑封面右下角显示状态图标';

  @override
  String get automaticUpdateChecks => '自动检查更新';

  @override
  String get automaticallyOpenKeyboardWhenSwitchingTo => '切到搜索时自动弹出键盘';

  @override
  String get autoplayOnQueueEnd => '队列结束时自动播放';

  @override
  String get availableDevices => '可用设备';

  @override
  String b(Object arg1) {
    return 'B$arg1';
  }

  @override
  String get back => '返回';

  @override
  String get backOnline => '已恢复在线';

  @override
  String get backToLocker => '返回 Latch';

  @override
  String get backToReplay => '返回回顾';

  @override
  String get backend => '后端';

  @override
  String get background => '背景';

  @override
  String get blurGradient => '模糊渐变';

  @override
  String get blurGradientHint => '模糊的封面渐渐过渡到歌曲信息。';

  @override
  String get blackGradient => '黑色渐变';

  @override
  String get blackGradientHint => '深黑色遮罩，保留经典外观。';

  @override
  String get albumArtColorGradient => '封面颜色';

  @override
  String get albumArtColorGradientHint => '用封面提取的颜色为卡片着色。';

  @override
  String get cardBackground => '卡片背景';

  @override
  String get colorGradient => '色彩渐变';

  @override
  String get backgroundOpacity => '背景不透明度';

  @override
  String get backgroundPlaybackAnchor => '后台播放锚点';

  @override
  String get balance => '平衡';

  @override
  String balance2(Object arg1) {
    return '平衡 $arg1';
  }

  @override
  String get balanceTempoDampFilterDelaysSize =>
      '平衡、速度、阻尼、滤波、延迟、空间大小、混合以及额外扩展控制。';

  @override
  String get balancedQualityAndStability => '均衡比特率（660 kbps）';

  @override
  String get band => '频段';

  @override
  String get bandControls => '频段控制';

  @override
  String get bandEditors => '频段编辑器';

  @override
  String get bandPass => '带通';

  @override
  String bandU2022(Object arg1, Object arg2) {
    return '频段 $arg1  •  $arg2';
  }

  @override
  String bands(Object arg1) {
    return '$arg1/31 个频段';
  }

  @override
  String bandsActive(Object activeCount, Object arg1) {
    return '已启用 $activeCount/$arg1 个频段';
  }

  @override
  String bandsAdjusted(Object adjustedBands) {
    return '已调整 $adjustedBands 个频段';
  }

  @override
  String bandsAdjusted2(Object adjustedCount, Object arg1) {
    return '已调整 $adjustedCount/$arg1 个频段';
  }

  @override
  String bandsPreampDb(Object arg1, Object arg2, Object arg3) {
    return '$arg1 个频段 · 前置放大 $arg2 dB · $arg3';
  }

  @override
  String get barHeight => '栏高度';

  @override
  String get bars => '柱状';

  @override
  String get baseAlbumArtSizeForEach => '每张歌曲卡片的基础封面尺寸';

  @override
  String get bass => '低音';

  @override
  String get bassMidTreble => '低音、中音与高音';

  @override
  String get bassTreble => '低频 + 高频';

  @override
  String battery(Object battery) {
    return '电量 $battery%';
  }

  @override
  String get baybayinHeadings => '贝贝因文标签';

  @override
  String get baybayinHeadingsDescription =>
      '实验功能：将选定标题、浏览快捷方式和导航标签显示为贝贝因文。无障碍标签仍使用拉丁字母。';

  @override
  String get baybayinPilotDescription => '他加禄语与英语混合，翻译草稿待审核。';

  @override
  String get beLsbBigEndianSubslotLsb => 'BE-LSB — 大端子槽，LSB 在前';

  @override
  String get beMsbBigEndianSubslotMsb => 'BE-MSB —— 大端子槽，MSB 优先（默认）';

  @override
  String get beMsbPackingTheDefaultWire => 'BE-MSB 打包 — 默认传输约定';

  @override
  String get besideTheSong => '与歌曲同目录';

  @override
  String get bigEndian32BitSubslotMsb => '大端 32bit 子槽，MSB 在前';

  @override
  String get bigEndianSubslotLsbFirstBit => '大端子槽，LSB 在前（位反转）';

  @override
  String bit(Object depth) {
    return '${depth}bit';
  }

  @override
  String get bitDepth => '位深';

  @override
  String get bitDepth2 => '位深';

  @override
  String get bitDepths => '位深';

  @override
  String get bitPerfect => '位完美';

  @override
  String get bitPerfectBadge => '位完美';

  @override
  String get processedBadge => '已处理';

  @override
  String get fileInfoLayout => '文件信息布局';

  @override
  String get fileInfoStacked => '堆叠';

  @override
  String get fileInfoStackedFlipped => '堆叠（反转）';

  @override
  String get fileInfoInline => '单行';

  @override
  String get fileBadgeSize => '徽章大小';

  @override
  String get formatBadge => '格式徽章';

  @override
  String get rateBadge => '采样率徽章';

  @override
  String get playbackStatusBadge => '播放状态';

  @override
  String get bitPerfect2 => '位完美模式';

  @override
  String get bitPerfectCapsule => '位完美胶囊';

  @override
  String get bitPerfectDapInternal => '位完美（DAP 内置）';

  @override
  String get bitPerfectDapInternalDisabledSoftware =>
      '位完美（DAP 内部）已关闭——Flick 的处理已启用。';

  @override
  String get bitPerfectDapInternalEnabledAll => '位完美（DAP 内部）已启用——已绕过受支持的处理。';

  @override
  String get bitPerfectEnabledParametricEqIs =>
      '位完美已开启——参数均衡器在 USB 直连通路上已被旁路。重启应用以应用播放改动。';

  @override
  String get bitPerfectUsbDac => '位完美（USB DAC）';

  @override
  String get bitPerfectUsbDacCouldNot => '无法启用位完美（USB DAC）。请查看 USB 诊断了解失败原因。';

  @override
  String bitPerfectUsbDacCouldNot2(Object arg1) {
    return '无法为 $arg1 启用位完美（USB DAC）。请检查 USB 诊断。';
  }

  @override
  String bitPerfectUsbDacEnabledFor(Object arg1) {
    return '已为 $arg1 启用位完美（USB DAC）。';
  }

  @override
  String get bitPerfectVerified => '播放检查已通过';

  @override
  String get verificationStage => '验证阶段';

  @override
  String get evidenceScope => '证据范围';

  @override
  String get configurationPlusHealth => '配置 + 信号健康';

  @override
  String get configurationOnly => '仅配置';

  @override
  String get sourceToWireIdentity => '源到线身份';

  @override
  String get notMeasured => '未测量';

  @override
  String get verificationStageIdle => '空闲';

  @override
  String get verificationStageNotEligible => '不符合条件';

  @override
  String get verificationStageConfigured => '已配置';

  @override
  String get verificationStageFormatClockLocked => '格式与时钟已锁定';

  @override
  String get verificationStagePayloadHealthy => '负载健康';

  @override
  String get verificationStageTransportContinuous => '传输连续';

  @override
  String get bitSubslotsLlRrPer => '16bit 子槽：每帧 LL|RR';

  @override
  String get bitSubslotsLlllRrrrPer => '32bit 子槽：每帧 LLLL|RRRR（旧版）';

  @override
  String get bitrateAdjustsToSignalQuality => '码率随信号质量调整';

  @override
  String get blocked => '已阻止';

  @override
  String get blue => '蓝色';

  @override
  String get bluetooth => '蓝牙';

  @override
  String get bluetoothCodecInfo => '蓝牙编解码器信息';

  @override
  String get bluetoothOutput => '蓝牙输出';

  @override
  String get boldSaturatedColorsFromAlbumArt => '来自专辑封面的浓郁饱和色彩。';

  @override
  String get boostBeyond100UpTo200 => '超过 100% 的增强（最高 200%）';

  @override
  String get border => '边框';

  @override
  String get bothBitPerfectOptionsAreOff =>
      '此 DAP 上两个位完美选项均已关闭，因此标准（just_audio）不可用。你仍可使用 Flick 高品质引擎或 Flick 位完美引擎。';

  @override
  String get bottom => '底部';

  @override
  String get bottomBar => '底部栏';

  @override
  String get bottomBarAlwaysVisible => '底栏始终可见';

  @override
  String get bottomBarWidth => '底栏宽度';

  @override
  String get bouncy => '弹跳';

  @override
  String get browseAllArtistsInYour => '浏览音乐库中的所有艺术家。点击某位艺术家可查看其专辑与曲目。';

  @override
  String get browseByArtworkOpenAnyAlbum => '按封面浏览，打开任意专辑，直接进入曲目列表。';

  @override
  String get browseByFolder => '按文件夹浏览';

  @override
  String get browseMore => '浏览更多';

  @override
  String get browseTheFullControlsGuide => '浏览完整的操作指南';

  @override
  String get browseYourArtistLibrary => '浏览你的艺术家库';

  @override
  String get browseYourArtistsExploreTheirDiscographies =>
      '浏览你的艺术家，探索他们的作品，播放他们的曲目。';

  @override
  String get browsingYourLibrary => '浏览音乐库';

  @override
  String get buffer => '缓冲区';

  @override
  String build(Object kAppVersion, Object kAppBuild) {
    return '$kAppVersion（build $kAppBuild）';
  }

  @override
  String get buildFlavor => '发行渠道';

  @override
  String get buildFlavorFull => 'full — 直接下载版本';

  @override
  String get buildFlavorPlay => 'play — Google Play 版本';

  @override
  String get buildingYourMusicHome => '正在构建你的音乐主页';

  @override
  String get builtIn => '内置';

  @override
  String get buttonSpacing => '按钮间距';

  @override
  String get buttons => '按钮';

  @override
  String get buyMeACoffee => '请我喝杯咖啡';

  @override
  String by(Object arg1, Object arg2) {
    return '$arg2 的《$arg1》';
  }

  @override
  String get bypassAllDspEqDynamicsCrossfade =>
      '通过 DAP 原生内部路径发送受支持的音频，不应用 Flick 的 EQ、动态处理、交叉淡入淡出或变速处理。关闭后可使用这些工具。关闭位完美（USB DAC）也会停用此项。';

  @override
  String get byteInterleavedLrlrStream => '字节交错：LRLR 流';

  @override
  String get cacheWaveformsAndLoudnessForAll => '缓存所有歌曲的波形与响度';

  @override
  String cachedAlbumArtWillBeRemoved(Object arg1) {
    return '已缓存的专辑封面（$arg1）将被移除。浏览时封面会自动重新加载。';
  }

  @override
  String cachedWavConversionsWillBeRemoved(Object size) {
    return '缓存的 WAV 转换文件（$size）将被删除，下次播放时会重新转换。';
  }

  @override
  String get calculatingSize => '正在计算大小…';

  @override
  String get calmFrequencies => '平静频率';

  @override
  String get camera => '相机';

  @override
  String get cameraAccessIsNeededYouCan => '需要相机权限。可在 Android 设置中开启。';

  @override
  String get cameraAndPhotoLibraryAccessIs =>
      '相机和照片库访问权限仅用于 Flick Replay 功能，为收听回顾海报创建自定义海报背景。照片仅在你明确请求时使用，并完全保留在你的设备上。不会上传或传输任何图像。';

  @override
  String get cameraAndPhotos => '相机与照片';

  @override
  String get cancel => '取消';

  @override
  String get capAt60hzBalancedSmoothnessAnd => '锁定 60Hz——流畅度与续航兼顾';

  @override
  String capMs(Object arg1) {
    return '上限 $arg1 ms';
  }

  @override
  String get capabilities => '支持能力';

  @override
  String get capabilitiesNotAvailable => '功能不可用';

  @override
  String get capabilityState => '能力状态';

  @override
  String get cardSize => '卡片尺寸';

  @override
  String get cardWidth => '卡片宽度';

  @override
  String get cast => '投放';

  @override
  String get casting => '投放';

  @override
  String get castingTapToManage => '正在投放 — 点按管理';

  @override
  String castingTo(Object deviceName) {
    return '正在投放到 $deviceName';
  }

  @override
  String castingTo2(Object arg1) {
    return '正在投放到 $arg1';
  }

  @override
  String get categories => '分类';

  @override
  String get ceiling => '上限';

  @override
  String get center => '居中';

  @override
  String get centerTheTitleAndInfoIn => '在详情页头部居中显示标题与信息';

  @override
  String get centeredHeaderTitle => '头部标题居中';

  @override
  String get centeredWidensToFitYourControls => '居中；会加宽以容纳控件';

  @override
  String get centralTransportControlsPreviousRestarts =>
      '中央的播放控制。若已播放超过 3 秒，「上一首」会重新开始当前曲目。';

  @override
  String ch(Object channels) {
    return '$channels 声道';
  }

  @override
  String ch2(Object ch) {
    return '$ch 声道';
  }

  @override
  String ch3(Object arg1, Object arg2) {
    return '$arg1 / ${arg2}ch';
  }

  @override
  String get changeCover => '更换封面';

  @override
  String get changingSampleRateBitDepthOr =>
      '更改采样率、位深或声道处理可能导致歌曲被重采样，并在某些设备上影响音调、速度或稳定性。';

  @override
  String get channels => '声道';

  @override
  String channels2(Object arg1) {
    return '$arg1 声道';
  }

  @override
  String channels3(Object ch) {
    return '$ch 声道';
  }

  @override
  String get checkAgain => '再次检查';

  @override
  String get checkTheVersionsYouWantTo => '勾选你要保留的版本 — 未勾选的将从音乐库中移除。至少需保留一个。';

  @override
  String get checkVersionsToKeepUncheckedWill => '勾选要保留的版本 — 未勾选的将被移除';

  @override
  String get checking => '检查中…';

  @override
  String get checkingForUpdates => '正在检查更新';

  @override
  String get checkingForUpdates2 => '正在检查更新…';

  @override
  String get childrenSPrivacy => '儿童隐私';

  @override
  String get chooseAction => '选择操作';

  @override
  String get chooseAudioEngine => '选择音频引擎';

  @override
  String get chooseFromBuiltInPresets => '可选择内置预设（平坦、低音增强、高音增强、人声等），也可保存自己的预设。';

  @override
  String get chooseLocationU2026 => '选择位置…';

  @override
  String get chooseWhichToKeep => '选择要保留的版本';

  @override
  String get chromecast => 'Chromecast';

  @override
  String get circularDotsRadiusFollowsAmplitude => '环形圆点——半径随振幅变化';

  @override
  String get cityBeats => '城市节拍';

  @override
  String get claimedByFlick => '已被 Flick 占用';

  @override
  String get cleanStraightLineWithPrecisionScrubbing => '简洁直线，支持精细拖动定位。';

  @override
  String get clear => '清除';

  @override
  String get clearAll => '全部清空';

  @override
  String get clearAllUac2Settings => '清除所有 UAC2 设置';

  @override
  String get clearArtworkCache => '清除封面缓存？';

  @override
  String get clearArtworkCache2 => '清除封面缓存';

  @override
  String get clearConvertedAudio => '清除转码音频';

  @override
  String get clearConvertedAudioCache => '清除转码音频缓存？';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get clearHistory => '清空历史';

  @override
  String get clearLogs => '清除日志？';

  @override
  String get clearTheCounterAndAnyUnlocked => '清除计数与已解锁的连续收听里程碑';

  @override
  String get clearWord => '清除该词';

  @override
  String get clearWords => '清除分词';

  @override
  String get clearing => '清除中…';

  @override
  String get close => '关闭';

  @override
  String get closePreview => '关闭预览';

  @override
  String codecApplied(Object arg1) {
    return '已应用编解码器：$arg1';
  }

  @override
  String get codecControl => '编解码器控制';

  @override
  String get codecForcingUnavailableOnThisDevice =>
      '此设备不支持强制指定编解码器——请通过「开发者选项 → 蓝牙音频编解码器」设置。';

  @override
  String get codecInfo => '编解码器信息';

  @override
  String get codecU0026Audio => '编解码器与音频';

  @override
  String get collapseAfter => '收起延时';

  @override
  String get collapsed => '收起';

  @override
  String get collection => '收藏';

  @override
  String get color => '色彩';

  @override
  String get comingSoon => '即将推出';

  @override
  String get comment => '评论';

  @override
  String get compatibility => '兼容性';

  @override
  String get compatibleWithPowerampEq => '兼容 Poweramp EQ';

  @override
  String get completelyHiddenFromTheBottomBar => '已从底栏完全隐藏';

  @override
  String get compressor => '压缩器';

  @override
  String get compressorOff => '压缩器关';

  @override
  String get compressorOn => '压缩器开';

  @override
  String get configureDefaultStyleAndSensitivity => '在「设置 → 可视化」中配置默认样式与灵敏度。';

  @override
  String get configureLyricsSavingAndFetching => '配置歌词的保存与获取行为。';

  @override
  String get configureSwipeBehaviorInSettings =>
      '在「设置 → 播放器布局 → 迷你播放器滑动」中配置滑动行为。';

  @override
  String get configureUsbDacAmpDevices => '配置 USB DAC/AMP 设备';

  @override
  String get configureWidgetAppearanceAndShown => '在「设置 → 小组件」中配置小组件的外观与显示的控件。';

  @override
  String get configureYourMusicExperience => '配置你的音乐体验';

  @override
  String get connect => '连接';

  @override
  String get connectAMusicServer => '连接音乐服务器';

  @override
  String get connectASubsonicJellyfinWebdavUpnp =>
      '连接 Subsonic、Jellyfin、WebDAV 或 UPnP 服务器，串流你的远程音乐库。';

  @override
  String get connectAUsbDacOrAudio => '连接 USB DAC 或音频接口';

  @override
  String get connectListenbrainz => '连接 ListenBrainz';

  @override
  String get connectToScrobbleYourListeningHistory => '连接以记录你的收听历史';

  @override
  String get connectToScrobbleYourMusic => '连接以记录你的收听';

  @override
  String get connectToSubmitYourListeningHistory => '连接以提交你的收听记录';

  @override
  String get connectToTheInternetToCheck => '连接网络以检查更新。';

  @override
  String get connected => '已连接';

  @override
  String get connectedAccount => '已连接账号';

  @override
  String connectedAs(Object username) {
    return '已连接为 $username';
  }

  @override
  String get connecting => '连接中';

  @override
  String get connection => '连接';

  @override
  String get connectionBehavior => '连接行为';

  @override
  String get connectionFailedRetry => '连接失败 —— 重试';

  @override
  String get connectionManagement => '连接管理';

  @override
  String get connectionNotices => '网络连接提示';

  @override
  String get connectionNoticesDescription => '显示离线和恢复连接提示';

  @override
  String get connectionOk => '连接正常';

  @override
  String get connectionStatus => '连接状态';

  @override
  String containsValuesOutsideTheSupportedRanges(Object presetName) {
    return '「$presetName」包含超出支持范围的数值，已做调整：';
  }

  @override
  String get content => '内容';

  @override
  String get contentControls => '内容与控件';

  @override
  String get contentPlacement2 => '内容位置';

  @override
  String get continueLabel => '继续';

  @override
  String get continueThroughTheSearchResults => '在搜索结果中继续播放';

  @override
  String get continueThroughYourEntireLibrary => '在整个音乐库中继续播放';

  @override
  String get contributors => '贡献者';

  @override
  String get controls => '控件';

  @override
  String conversionFailed(Object error) {
    return '转换失败：$error';
  }

  @override
  String get convertedAudioCacheCleared => '转换音频缓存已清除';

  @override
  String convertedSuccessfully(Object fileName) {
    return '$fileName 转换成功';
  }

  @override
  String get convertingAudio => '正在转换音频…';

  @override
  String convertingToWav(Object fileName) {
    return '正在将 $fileName 转换为 WAV…';
  }

  @override
  String get convolverImpulseResponse => '卷积 / 脉冲响应';

  @override
  String copies(Object arg1, Object arg2) {
    return '$arg1 • $arg2 个副本';
  }

  @override
  String get copy => '复制';

  @override
  String get copyLink => '复制链接';

  @override
  String get copyYourUserTokenFromListenbrainz =>
      '请从 ListenBrainz 设置中复制用户令牌，粘贴到下方。';

  @override
  String get copyright => '版权';

  @override
  String get cornerRadius => '圆角半径';

  @override
  String get cosmicOrchestra => '宇宙管弦乐团';

  @override
  String get couldNotCheckForUpdates => '无法检查更新';

  @override
  String get couldNotConnectToLastFm => '无法连接到 Last.fm。请检查 API 凭据后重试。';

  @override
  String get couldNotConnectToListenbrainzCheck =>
      '无法连接到 ListenBrainz。请检查令牌后重试。';

  @override
  String get couldNotLoadAlbumSongs => '无法加载专辑歌曲';

  @override
  String get couldNotCreateThePosterImage => '无法生成海报图片。';

  @override
  String get couldNotLoadArtistSongs => '无法加载艺术家歌曲';

  @override
  String couldNotLoadIr(Object e) {
    return '无法加载 IR：$e';
  }

  @override
  String get couldNotLoadSession => '无法加载会话';

  @override
  String get couldNotOpenBrowser => '无法打开浏览器。';

  @override
  String get couldNotOpenKoFiPlease => '无法打开 Ko-fi，请重试。';

  @override
  String get couldNotOpenLink => '无法打开链接';

  @override
  String couldNotOpenLink2(Object e) {
    return '无法打开链接：$e';
  }

  @override
  String get couldNotOpenThatPhotoTry => '无法打开该照片，请换一张。';

  @override
  String get couldNotOpenTheLink => '无法打开链接';

  @override
  String couldNotOpenTheLink2(Object e) {
    return '无法打开链接：$e';
  }

  @override
  String get couldNotOpenThePlayStore => '无法打开 Play Store。';

  @override
  String couldNotOpenThePlayStore2(Object error) {
    return '无法打开 Play Store：$error';
  }

  @override
  String get couldNotOpenThePlayStore3 => '无法打开 Play Store';

  @override
  String couldNotPrepareTheEditedFile(String error) {
    return '无法准备待写入的文件：$error';
  }

  @override
  String get couldNotReachTheServer => '无法连接服务器。请检查地址与凭据后重试。';

  @override
  String get couldNotReadTheCoverColors => '无法读取封面配色。信号图仍可使用。';

  @override
  String get couldNotReadTheSelectedImage => '无法读取所选的图片。';

  @override
  String get couldNotReadTheSelectedLyrics => '无法读取所选歌词文件。';

  @override
  String get couldNotResolveTheAlbum => '无法确定这首歌所属的专辑。';

  @override
  String get couldNotRenamePlaylist => '无法重命名播放列表。';

  @override
  String get couldNotSaveTheLyricsFile => '无法保存歌词文件。';

  @override
  String get couldNotSaveYourRecapPlease => '无法保存回顾，请重试。';

  @override
  String get couldNotUpdatePlaylistCover => '无法更新播放列表封面，请换一张图片重试。';

  @override
  String get couldNotUseTheSelectedLyrics => '无法使用所选歌词文件。';

  @override
  String get countingFiles => '正在统计文件…';

  @override
  String covers(Object done, Object total) {
    return '$done / $total 张封面';
  }

  @override
  String get creatingPlaylists => '新建播放列表';

  @override
  String get cropCoverHint => '双指缩放，拖动调整位置';

  @override
  String get customActionButtons => '自定义动作按钮';

  @override
  String get customizeTheHomeScreenWidget => '自定义主屏幕小组件的外观。';

  @override
  String get customizing => '自定义';

  @override
  String get dedicatedSearchTab => '独立「搜索」标签页';

  @override
  String get drag => '拖动';

  @override
  String get dragAnywhereOnTheWaveform => '在波形上任意位置拖动即可定位。波形反映音频随时间的响度变化。';

  @override
  String get dragEachFrequencyBandSlider => '拖动各频段滑块塑造音色。均衡器会作用于 Flick 的全部输出。';

  @override
  String get dragScrollHandle => '拖动滚动条';

  @override
  String get dragTheScrollHandleOn => '拖动右边缘的滚动条可在字母间快速跳转，气泡会显示当前字母。';

  @override
  String get dragTracksByTheirHandle => '拖动曲目右侧的手柄即可重新排序，改动立即生效。';

  @override
  String get eachBrowseTabHasIts => '每个浏览标签页顶部都有自己的搜索栏，输入时会实时筛选该标签页的内容。';

  @override
  String get editCover => '编辑封面';

  @override
  String get editArtwork => '编辑图片';

  @override
  String get crop => '裁剪';

  @override
  String get adjust => '调整';

  @override
  String get editing => '编辑';

  @override
  String get enableDisable => '启用／停用';

  @override
  String get fastScroll => '快速滚动';

  @override
  String get fastScrollThroughLongLists => '在长列表（歌曲标签页）中快速滚动。';

  @override
  String get favoritesTab => '收藏标签页';

  @override
  String get fetchingLyrics => '获取歌词';

  @override
  String get filters => '滤镜';

  @override
  String get brightness => '亮度';

  @override
  String get contrast => '对比度';

  @override
  String get flickFetchesLyricsAutomaticallyWhen =>
      'Flick 会在有歌词时自动获取。你也可以手动粘贴或编辑歌词。';

  @override
  String get folderPlayback => '文件夹播放';

  @override
  String get fromAnySongsLong => '在任意歌曲的长按菜单中选择「下一首播放」，可把它插到当前曲目之后。';

  @override
  String get gaplessPlaybackCrossfadeViewModes => '无缝播放、淡入淡出、视图模式与主题外观。';

  @override
  String get generateAShareCardWith => '生成带专辑封面与曲目信息的分享卡片，或直接分享文件。';

  @override
  String get gestures => '手势';

  @override
  String get gridView => '网格视图';

  @override
  String get homeScreenWidget => '主屏幕小组件';

  @override
  String get ifSearchIsInYour => '如果导航栏中有「搜索」，它会同时搜索歌曲、专辑与艺术家，并按类别分组显示结果。';

  @override
  String get immersiveView => '沉浸视图';

  @override
  String get inAppInfoU2192Interactive =>
      '在「应用信息 → 交互教程」中可重看聚光灯式导览；「查看引导」可重看欢迎页。';

  @override
  String get inTabSearch => '标签页内搜索';

  @override
  String get inTheFullPlayerTap => '在完整播放器中点击可视化图标即可开启或关闭。';

  @override
  String get interface => '界面';

  @override
  String get lastFmAndListenBrainzScrobbling =>
      'Last.fm 与 ListenBrainz 的收听记录设置。';

  @override
  String get layoutModeSizingMiniPlayer => '布局模式、尺寸、迷你播放器滑动手势，以及自定义快捷按钮。';

  @override
  String get library => '音乐库';

  @override
  String get longPressASong => '长按歌曲';

  @override
  String get longPressOrTapAgain => '长按或再次点击可循环切换可视化样式（柱状、波形、环形等）。';

  @override
  String get longPressTheNavBar => '长按导航栏，或打开「设置 → 底栏」，选择显示哪些标签页以及它们的顺序。';

  @override
  String get longPressYourHomeScreen => '长按主屏幕 →「添加小组件」→ Flick，选择尺寸后拖到主屏幕上。';

  @override
  String get manageScanFoldersTriggerRescans => '管理扫描文件夹、触发重新扫描，以及运行重复项清理。';

  @override
  String get manualBands => '手动调节频段';

  @override
  String get manualBitPerfectCapsule => '位完美胶囊';

  @override
  String get manualBottomBar => '底栏';

  @override
  String get manualLongPress => '长按';

  @override
  String get manualLyricsSyncStudio => '歌词与同步工作室';

  @override
  String get manualPlayNext => '下一首播放';

  @override
  String get manualPlaybackSpeed => '播放速度';

  @override
  String get manualQueue2 => '播放队列';

  @override
  String get manualRemoving => '移除曲目';

  @override
  String get manualSongs => '歌曲';

  @override
  String get manualSwipeLeftRightOnThe => '在主内容区域左右滑动，可在导航栏标签页之间切换。';

  @override
  String get manualTap => '点击';

  @override
  String get nextPreviousTrackOrToggle => '切换到下一首／上一首（或按设置切换可视化效果）。';

  @override
  String get openAPlaylistToReorder => '打开播放列表可拖动排序、滑动或长按删除曲目，也可从菜单重命名或删除整个列表。';

  @override
  String get openFromTheLyricsEdit => '从歌词编辑图标打开。每句播放时点击「设定」即可为其打上时间轴，保存后同步生效。';

  @override
  String get openTheActionsSheetFor => '打开歌曲的操作面板，或自定义导航栏。';

  @override
  String get openTheFullPlayer => '打开完整播放器';

  @override
  String get openTheQueueFromThe => '从完整播放器打开队列。正在播放的曲目会高亮显示，待播曲目列在下方。';

  @override
  String get openingTheFullPlayer => '展开完整播放器';

  @override
  String get opensTheActionsSheetPlay =>
      '打开操作面板：下一首播放、加入队列、加入播放列表、前往专辑、前往艺术家、分享、查看信息或删除。';

  @override
  String get playASongOpenAn => '播放歌曲、打开专辑、切换控件。';

  @override
  String get playPauseNextPrevious => '播放／暂停／下一首／上一首';

  @override
  String get playTheWholeAlbumShuffle => '可整张播放、随机播放，或单独挑选曲目。顶部会显示封面、年份与艺术家。';

  @override
  String get playing => '播放';

  @override
  String get playingASong => '播放歌曲';

  @override
  String get reSyncALineBy => '在正确时机再次点击某句即可重新同步。';

  @override
  String get removeItFromTheQueue => '把它从队列中移除。';

  @override
  String get reordering => '调整顺序';

  @override
  String get replayTutorial => '重看教程';

  @override
  String get saturation => '饱和度';

  @override
  String get scrubTheWaveformSeekbarReorder => '拖动波形进度条、调整队列顺序、调整播放列表曲目顺序。';

  @override
  String get seeYourMusicOrganizedBy => '按磁盘上的文件夹结构查看音乐。如果你习惯手动整理文件，这种方式很有用。';

  @override
  String get selectionMode => '多选模式';

  @override
  String get setACountdownAfterWhich =>
      '设置倒计时，到点后自动停止播放。可选 5、10、15、30、45、60 分钟，或播完当前曲目。';

  @override
  String get showOrHideHomeScreen => '显示或隐藏主屏幕区块与标签页。';

  @override
  String get showsTheArtistsAlbums => '显示该艺术家的专辑与完整曲目列表。可全部播放、随机播放，或指定一首作为起点。';

  @override
  String get shuffleFromTheHeaderPlays => '用标题栏的随机播放会以随机顺序播放整个音乐库。';

  @override
  String get shuffleRepeat => '随机播放与循环';

  @override
  String get sort => '排序';

  @override
  String get sortAlbumsByTitleArtist => '用排序图标按标题、艺术家、年份或添加日期排序专辑。';

  @override
  String get sortPersistsAcrossSessions => '排序方式会跨会话保留。';

  @override
  String get starRateTheCurrentTrack => '为当前曲目打星。评分会被保存，并可用于排序。';

  @override
  String get styles => '样式';

  @override
  String get swipeATrackLeftOr => '向左或向右滑动曲目即可将其从队列中移除。';

  @override
  String get swipeBetweenTabs => '在标签页间滑动';

  @override
  String get swipeHorizontallyOnMiniPlayer => '在迷你播放器上横向滑动';

  @override
  String get swipeLeftRightOnThe => '在迷你播放器上左右滑动可切换到下一首／上一首（需在设置中启用）。';

  @override
  String get swipeOnAQueueItem => '在队列曲目上滑动';

  @override
  String get swipeToSwitch => '滑动切歌';

  @override
  String get syncStudio => '同步工作室';

  @override
  String get tapAFolderToPlay => '点击某个文件夹可播放其中的所有曲目，包括子文件夹。';

  @override
  String get tapAPlaylistToPlay => '点击播放列表按顺序播放，或用随机播放按钮以随机顺序播放。';

  @override
  String get tapAnySongToPlay => '点击任意歌曲立即播放，播放队列会从这首歌开始重建。';

  @override
  String get tapAnywhereOnTheMini => '点击迷你播放器的任意位置即可展开完整播放器。';

  @override
  String get tapShuffleToToggleRandom =>
      '点击随机播放开关切换随机顺序。点击循环依次切换：关闭 → 全部 → 单曲。长按任一按钮可打开高级选项。';

  @override
  String get tapTheAlbumArtTo =>
      '在封面卡片视图中，双击封面中央即可装入 CD。再次双击可返回封面。单击 CD 后，旋转光盘即可快进或快退。再次单击即可结束操作。';

  @override
  String get tapTheButtonToCreate => '点击 + 按钮新建播放列表，命名后长按任意歌曲 →「加入播放列表」即可添加。';

  @override
  String get tapTheCheckIconIn => '点击标题栏的对勾图标进入多选模式，可批量加入队列、加入播放列表或删除。';

  @override
  String get tapTheEQIconTo => '点击均衡器图标打开均衡器，可选预设或手动调节各频段。';

  @override
  String get tapTheEditIconIn => '点击歌词中的编辑图标可打开「歌词同步工作室」。';

  @override
  String get tapTheHeartOnA => '点击歌曲上的爱心（在完整播放器或长按菜单中）将其标记为收藏。';

  @override
  String get tapTheLyricsIconIn => '点击完整播放器中的歌词图标。同步歌词会自动滚动并高亮；未同步的歌词以纯文本显示。';

  @override
  String get tapTheLyricsIconTo => '点击歌词图标打开歌词视图。若为同步歌词，会随时间逐句高亮。';

  @override
  String get tapTheMiniPlayerThe => '点击迷你播放器即可展开完整播放器，包含专辑封面、波形进度条与全部播放控制。';

  @override
  String get tapTheQueueIconTo => '点击队列图标查看并调整待播曲目。拖动可排序，滑动可移除。';

  @override
  String get tapTheSortIconTop =>
      '点击排序图标（标题栏右上角）打开「排序与筛选」面板。可按标题、艺术家、专辑、添加日期或最近播放重新排序，也可按文件类型（FLAC、MP3 等）筛选。';

  @override
  String get tapToHideControlsFor => '点击可隐藏控件，只留下干净的专辑封面视图。再次点击恢复。';

  @override
  String get theLeftAndRightAction =>
      '播放控制行上方的左右两个动作按钮可在「设置 → 播放器布局 → 快捷操作」中自定义。';

  @override
  String get theMiniPlayerSitsAbove => '迷你播放器位于导航栏上方，显示当前曲目的封面、标题与艺术家，并带进度指示。';

  @override
  String get theSongsTabListsEvery =>
      '「歌曲」标签页会列出 Flick 扫描到的所有曲目。滚动浏览，或用搜索栏按标题、艺术家筛选。';

  @override
  String get theWidgetShowsCurrentTrack =>
      '小组件显示当前曲目的封面与标题，并提供播放／暂停与切歌控件。点击封面会打开应用。';

  @override
  String get thisScreenReopenAnytimeFrom => '就是当前这个页面。随时可从「设置 → 帮助与手册」重新打开。';

  @override
  String get toggleTheAudioVisualizerOn => '从可视化图标处可开关音频可视化效果，并循环切换可视化样式。';

  @override
  String get toggleTheMasterSwitchAt => '用顶部的总开关旁通均衡器，同时保留你的设置。';

  @override
  String get toggling => '开关可视化';

  @override
  String get uac2USBDACPreferencesAnd => 'UAC2 USB DAC 偏好设置与均衡器设置。';

  @override
  String get useTheWaveformScrubberTo => '用波形进度条可跳回错过的句子。';

  @override
  String get viewingLyrics => '查看歌词';

  @override
  String get viewingTheQueue => '查看队列';

  @override
  String get cdPlayer => 'CD 播放器';

  @override
  String get visualizerToggle => '可视化开关';

  @override
  String get warmth => '色温';

  @override
  String get vignette => '暗角';

  @override
  String get rotateLeft => '向左旋转';

  @override
  String get rotateRight => '向右旋转';

  @override
  String get flipHorizontal => '水平翻转';

  @override
  String get flipVertical => '垂直翻转';

  @override
  String get filterOriginal => '原图';

  @override
  String get filterMono => '黑白';

  @override
  String get filterWarm => '暖色';

  @override
  String get filterCool => '冷色';

  @override
  String get filterFade => '褪色';

  @override
  String get filterPunch => '鲜明';

  @override
  String get filterNoir => '暗调';

  @override
  String get create => '创建';

  @override
  String get createACollection => '创建合集';

  @override
  String get createACustomPreset => '创建自定义预设';

  @override
  String get createAPlaylistImportAnM3u => '新建播放列表、导入 M3U，或让上方的混合歌单接着播。';

  @override
  String get createLyrics => '创建歌词';

  @override
  String get createNewPlaylist => '新建播放列表';

  @override
  String get createNewPlaylist2 => '新建播放列表';

  @override
  String get createOrRefreshPlaylistsFoundInside => '为扫描到的文件夹创建或刷新播放列表';

  @override
  String get createPlaylist => '新建播放列表';

  @override
  String get createPlaylistFromSelected => '用所选歌曲新建播放列表';

  @override
  String get createYourFirstPlaylistOrJump => '新建播放列表，或直接进入已保存的合集。';

  @override
  String get createYourFirstPlaylistToOrganize => '创建第一个播放列表，\n把喜欢的歌曲归到一起';

  @override
  String created(Object arg1) {
    return '创建于 $arg1';
  }

  @override
  String createdAndAddedSong(Object arg1) {
    return '已创建 $arg1 并添加歌曲';
  }

  @override
  String createdAndAddedSongs(Object name, Object arg1) {
    return '已创建 $name 并添加 $arg1 首歌曲';
  }

  @override
  String get creativeFx => '创意效果';

  @override
  String credentialsRejectedByReEnterThe(Object arg1) {
    return '$arg1 拒绝了凭据。请重新输入密码。';
  }

  @override
  String get credentialsSavedSuccessfully => '凭据已成功保存！';

  @override
  String get crispestHeavierDuringFastScrolling => '最清晰 — 快速滚动时负载更高';

  @override
  String get crossfade => '淡入淡出';

  @override
  String get crossfadeIsMostReliableOnThe =>
      '淡入淡出在标准（just_audio）上最可靠。在 Flick 高品质引擎上可能不稳定——想要稳定的淡入淡出请切换到标准（just_audio）。';

  @override
  String get crossfeed => '交叉馈送';

  @override
  String get crossfeedBs2b => '交叉馈送（BS2B）';

  @override
  String get crossfeedEasy => '简易交叉馈送';

  @override
  String get crossfeedRunsOnTheHighQuality =>
      '交叉馈送仅在 Flick 高品质引擎上可用。标准（just_audio）不提供此功能。';

  @override
  String get crystalCaverns => '水晶洞窟';

  @override
  String get cueSheetTracksCannotBeEdited => 'CUE 表曲目无法编辑。';

  @override
  String get cueSheetTracksCannotBeEdited2 => 'CUE 表曲目无法编辑';

  @override
  String get currentArtwork => '当前封面';

  @override
  String get currentCustomArt => '当前自定义封面';

  @override
  String get currentPlaybackMode => '当前播放模式';

  @override
  String currentRoute(Object arg1) {
    return '当前路由：$arg1。';
  }

  @override
  String get currentSongPreviewOnly => '当前歌曲 · 仅供预览';

  @override
  String get currentStreak => '当前连续';

  @override
  String get curvature => '曲率';

  @override
  String get curvatureSizingDepthAndVisuals => '曲率、尺寸、深度与视觉效果';

  @override
  String get curve => '曲线';

  @override
  String get curveOfTheOrbitArcHigher => '轨道弧线曲率 — 越高越平缓';

  @override
  String get curvePreview => '曲线预览';

  @override
  String get curvedWave => '曲线波';

  @override
  String get custom => '自定义';

  @override
  String get customFormat => '自定义格式';

  @override
  String get customFormatForcesPlaybackToThe =>
      '自定义格式会强制播放使用所选输出格式。若所选采样率、位深或声道不适合歌曲或设备，可能会出现声音异常、音调或速度改变、播放不稳定。';

  @override
  String get customFormatIsDisabledInBit =>
      '位完美（USB DAC）模式下自定义格式已禁用，因为需要精确匹配采样率。禁用位完美（USB DAC）才能设置自定义格式。';

  @override
  String get customFormatIsUnavailableBecauseAudio => '由于设置中已禁用音频格式，自定义格式不可用。';

  @override
  String get customWidth => '自定义宽度';

  @override
  String get customizeBottomBar => '自定义底部栏';

  @override
  String get customizeHomeScreenWidgets => '自定义主屏幕小组件';

  @override
  String get customizeOrbital => '自定义 Orbital';

  @override
  String get customizeWhichTabsAppearAndTheir => '自定义显示哪些标签页及其大小';

  @override
  String dAgo(Object arg1) {
    return '$arg1 天前';
  }

  @override
  String dAgo2(Object arg1) {
    return '$arg1 天前';
  }

  @override
  String get dacClaim => 'DAC 占用';

  @override
  String dacWillBeOfferedAgain(int count) {
    return '$count 个 DAC 将重新提示。';
  }

  @override
  String get daily => '每日';

  @override
  String get damp => '阻尼';

  @override
  String get dapNativeBitOrder => 'DAP 原生位序';

  @override
  String get dapNativeByteGrouping => 'DAP 原生字节分组';

  @override
  String get dark => '深色';

  @override
  String get dataCollection => '数据收集';

  @override
  String get date => '日期';

  @override
  String get dateAdded => '添加日期';

  @override
  String get dateAddedNewest => '添加日期（最新）';

  @override
  String get dateAddedOldest => '添加日期（最早）';

  @override
  String get dayStreak => '天连续播放';

  @override
  String get dayStreak2 => '连续天数';

  @override
  String get dayStreak3 => '连续天数';

  @override
  String get dayStreaks => '连续收听';

  @override
  String dayUnit(int count) {
    return '天';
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
    return '削减 $arg1 dB';
  }

  @override
  String dbMax(Object arg1) {
    return '最大 $arg1 dB';
  }

  @override
  String get deactivateFallback => '停用回退';

  @override
  String get dec => '12 月';

  @override
  String get decode => '解码';

  @override
  String get decodeSongsAfterScanningToCache => '扫描后解码歌曲，缓存波形峰值与响度指标';

  @override
  String get deepEarth => '大地深处';

  @override
  String get deepScan => '深度扫描';

  @override
  String get deepScanOff => '深度扫描关';

  @override
  String get deepScanOn => '深度扫描开';

  @override
  String get defaultAndroidPlaybackEngineUsedBy =>
      'Flick 当前使用的默认 Android 播放引擎。';

  @override
  String get defaultAndroidPlayerPlaysEverything =>
      'Android 默认播放器，什么都能稳定播放。对大多数听众来说最稳妥。';

  @override
  String get defaultLabel => '默认';

  @override
  String get del => '删除';

  @override
  String get delays => '延迟';

  @override
  String get delete => '删除';

  @override
  String deleteAndAllSongsAndPlaylists(Object arg1) {
    return '删除「$arg1」并移除已同步的歌曲、播放列表、缓存音频和保存的登录信息？此操作无法撤销。';
  }

  @override
  String get deleteFile => '删除文件';

  @override
  String get deleteFiles => '删除文件';

  @override
  String get deletePlaylist => '删除播放列表';

  @override
  String get deletePreset => '删除预设？';

  @override
  String get deleteSelected => '删除所选';

  @override
  String get deleteSong => '删除歌曲';

  @override
  String get deleteSong2 => '删除歌曲？';

  @override
  String get deleteSong3 => '删除歌曲';

  @override
  String deleteSongs(Object arg1) {
    return '删除 $arg1 首歌曲？';
  }

  @override
  String get deleteSongs2 => '删除歌曲';

  @override
  String deleteThisCannotBeUndone(Object arg1) {
    return '删除「$arg1」？此操作无法撤销。';
  }

  @override
  String deleted(Object arg1) {
    return '已删除“$arg1”';
  }

  @override
  String deletedSongs(Object arg1) {
    return '已删除 $arg1 首歌曲';
  }

  @override
  String get depth => '深度';

  @override
  String get deselectAll => '取消全选';

  @override
  String get designed => '设计';

  @override
  String get detailScreens => '详情页面';

  @override
  String get details => '细节';

  @override
  String get developerMode => '开发者模式';

  @override
  String get developerOptionsIsDisabledEnableIt =>
      '开发者选项已关闭。请在「设置 → 关于手机」里连点「版本号」7 次开启，然后重试。';

  @override
  String get device => '设备';

  @override
  String get deviceCapabilities => '设备能力';

  @override
  String get deviceConnected => '设备已连接';

  @override
  String get deviceDac => '设备 DAC';

  @override
  String get deviceDacVolume => '设备 DAC 音量';

  @override
  String get deviceDisconnected => '设备已断开';

  @override
  String get deviceInformation => '设备信息';

  @override
  String get deviceType => '设备类型';

  @override
  String get devices => '设备';

  @override
  String get direct => '直通';

  @override
  String get directAlsaOutputIsActiveAnd => '直接 ALSA 输出已启用，正在绕过 Android 音频服务。';

  @override
  String get directLibusbIsochronousUsbEngineBest =>
      '直接调用 libusb 的等时 USB 路径。可配合位完美（USB DAC）将受支持的音频直接发送到外接 DAC。';

  @override
  String get directUsb => 'USB 直连';

  @override
  String get directUsbDeviceManaged => '由 USB 设备直接管理';

  @override
  String get directUsbExperimental => '直接 USB（实验性）';

  @override
  String get disableBatteryOptimization => '关闭电池优化';

  @override
  String get disableBatteryOptimizationRecommended => '关闭电池优化（推荐）';

  @override
  String get disabled => '已禁用';

  @override
  String get disabledInBitPerfectMode => '位完美模式下禁用';

  @override
  String get disabledInBitPerfectUsbDac => '位完美（USB DAC）模式下禁用（需精确采样率）';

  @override
  String get disabledWhileBothBitPerfectOptions => '此 DAP 上两个位完美选项均关闭时禁用。';

  @override
  String get disc => '碟号';

  @override
  String get disc2 => '碟片编号';

  @override
  String get discard => '放弃';

  @override
  String get discardChanges => '放弃更改？';

  @override
  String get discardChanges2 => '放弃更改？';

  @override
  String get disconnect => '断开';

  @override
  String get disconnectBehaviorAndCodecInfo => '断连行为与编解码器信息';

  @override
  String disconnectFrom(Object arg1) {
    return '断开与 $arg1 的连接';
  }

  @override
  String get disconnectLastFm => '断开 Last.fm 连接？';

  @override
  String get disconnectListenbrainz => '断开 ListenBrainz 连接？';

  @override
  String get discord => 'Discord';

  @override
  String get discoversDlnaUpnpAndChromecastReceivers =>
      '发现网络中的 DLNA、UPnP 与 Chromecast 接收器';

  @override
  String get dismiss => '忽略';

  @override
  String get display => '显示';

  @override
  String get displayTextLabelsBelowIcons => '在图标下方显示文字标签';

  @override
  String get distanceBetweenSongsAlongTheArc => '弧线上歌曲之间的距离';

  @override
  String get dlnaAndUpnpReceiversAreControlled =>
      'DLNA 与 UPnP 接收端完全由纯 Dart 控制——不依赖额外组件。Chromecast 走原生 Cast SDK。网络音源（Subsonic、WebDAV、Jellyfin、UPnP）、本地文件和已缓存歌曲都能投放——本地文件直接从这台手机提供。投放期间，音量键与系统音量面板控制的是已连接的设备。';

  @override
  String get dlnaUpnp => 'DLNA / UPnP';

  @override
  String get dlnaUpnpAndChromecastReceivers => 'DLNA、UPnP 与 Chromecast 接收器';

  @override
  String get donTShowAgainToday => '今天不再显示';

  @override
  String get donate => '捐赠';

  @override
  String get donateFundFeaturesAndKeepThe => '捐赠、支持新功能，让应用持续发展';

  @override
  String get done => '完成';

  @override
  String get dop => 'DoP';

  @override
  String get dots => '圆点';

  @override
  String get doubleTapABandToReset => '双击频段即可重置';

  @override
  String get doubleTapToReset => '双击重置';

  @override
  String get doubleTapToResetThisBand => '双击重置此频段';

  @override
  String get downloadTheLatestApkFromFlick => '从 flick-player.site 下载最新的 APK';

  @override
  String get downloadUpdate => '下载更新';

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
  String get dragABoundaryToStretchOr => '拖动分界点可拉长或缩短它前面的词。最后一个分界点移动的是下一行。';

  @override
  String get dragBandsUpOrDown => '上下拖动频段';

  @override
  String get dragToChangeFrequencyGain => '拖动调整频率与增益';

  @override
  String get dragToMovePinchToWiden => '拖动移动 • 捏合加宽/收窄';

  @override
  String get dragVerticallyToChangeGain => '垂直拖动调整增益';

  @override
  String get drawTheCurvedArcBehindThe => '在歌曲后方绘制弧线';

  @override
  String driftMs(Object arg1) {
    return '漂移 $arg1 ms';
  }

  @override
  String get dsdDsfPlayback => 'DSD / DSF 播放';

  @override
  String get dsdMode => 'DSD 模式';

  @override
  String get dsdOutputMode => 'DSD 输出模式';

  @override
  String get dsdStream => 'DSD 流';

  @override
  String get duckOnNotifications => '通知时压低音量';

  @override
  String get duplicateCleaner => '重复项清理';

  @override
  String get duplicatesRemovedUsingRecommendedPicks => '已按推荐选择移除重复项。';

  @override
  String get duration => '时长';

  @override
  String get durationMatch => '时长匹配';

  @override
  String get dynamics => '动态';

  @override
  String get earlier => '更早';

  @override
  String get earlierStandoutsPulledBackIntoView => '从收听历史中重新捞起的昔日佳作。';

  @override
  String get editCredentials => '编辑凭据';

  @override
  String get editDescription => '编辑说明';

  @override
  String get editDescription2 => '编辑说明';

  @override
  String get editMetadata => '编辑元数据';

  @override
  String get editServer => '编辑服务器';

  @override
  String get editSync => '编辑并同步';

  @override
  String get editText => '编辑文本';

  @override
  String get editToken => '编辑令牌';

  @override
  String get electricSunset => '电子日落';

  @override
  String get empty => '空';

  @override
  String get emptyLine => '（空行）';

  @override
  String get emptyTheLibraryFilesOnDisk => '清空音乐库；磁盘上的文件会保留';

  @override
  String get enable => '启用';

  @override
  String get enable432HzTuning => '启用 432 Hz 调音？';

  @override
  String get enableAnimatedTransitionsAndEffects => '启用过渡动画与视觉效果';

  @override
  String get enableEqToEdit => '启用均衡器后可编辑';

  @override
  String get enableFullLibraryAccess => '启用完整音乐库访问权限';

  @override
  String get enableVibrationOnInteractions => '交互时振动';

  @override
  String get enabled => '已启用';

  @override
  String get endpoint => '端点';

  @override
  String get engine => '引擎';

  @override
  String get engineSelector => '引擎选择器';

  @override
  String get english => '英语';

  @override
  String get french => '法语';

  @override
  String enterAValidNumber(Object label) {
    return '输入有效的 $label 数值';
  }

  @override
  String enterAValueFromTo(Object arg1, Object arg2) {
    return '请输入 $arg1% 到 $arg2% 之间的值';
  }

  @override
  String get enterAYear19999 => '输入年份（1–9999）';

  @override
  String get enterYourApiKey => '输入你的 API 密钥';

  @override
  String get enterYourSharedSecret => '输入你的共享密钥';

  @override
  String ep(Object arg1) {
    return 'EP $arg1';
  }

  @override
  String get eqDynamics => '均衡器与动态';

  @override
  String get equalPower => '等功率';

  @override
  String get equalizer => '均衡器';

  @override
  String error(Object error) {
    return '错误：$error';
  }

  @override
  String error2(Object arg1) {
    return '错误：$arg1';
  }

  @override
  String get error3 => '错误';

  @override
  String errorLoadingCapabilities(Object error) {
    return '加载能力失败：$error';
  }

  @override
  String get errorLoadingPlaylists => '加载播放列表失败';

  @override
  String errorLoadingPlaylists2(Object error) {
    return '加载播放列表失败：$error';
  }

  @override
  String get errorLoadingPreference => '加载偏好设置出错';

  @override
  String get errorLoadingSongs => '加载歌曲失败';

  @override
  String get etherealTones => '空灵音色';

  @override
  String get everyAlbumHasArtistAndAlbum => '每张专辑都带有艺术家与专辑标签。';

  @override
  String get everySongIsRemovedFromYour =>
      '所有歌曲都会从音乐库中移除。磁盘上的文件会保留；重新扫描文件夹即可再次加入。';

  @override
  String get exactMatch => '精确匹配';

  @override
  String get bestMatches => '最佳匹配';

  @override
  String get otherEditions => '其他版本';

  @override
  String get otherPossibleMatches => '其他可能匹配';

  @override
  String get showBroaderResults => '显示其他结果';

  @override
  String get hideBroaderResults => '隐藏其他结果';

  @override
  String get noConfidentMatch => '未找到精确匹配';

  @override
  String get excludeTinyClipsPreviewsAndAccidental => '排除过短的片段、试听与误录文件';

  @override
  String get exclusiveDirectPcmIsActiveAnd =>
      '独占直接 PCM 已启用，正以曲目原生采样率绕过 Android 混音器。';

  @override
  String get exclusiveUsbBitPerfectReEngaged => '已重新启用 USB 独占位完美。';

  @override
  String get exclusiveUsbDroppedToTheAndroid =>
      '独占 USB 已回退到 Android 混音器。位完美已暂停。';

  @override
  String get exclusiveUsbIsActiveAndBypassing => '独占 USB 已启用，正在绕过 Android 混音器。';

  @override
  String get exclusiveUsbIsStillUnavailableCheck => 'USB 独占仍不可用。请检查 USB 诊断。';

  @override
  String get expanded => '展开';

  @override
  String get expandedHeaderArt => '扩展头部封面';

  @override
  String get expectedAJsonObject => '这里应该是一个 JSON 对象。';

  @override
  String get experimental => '实验性';

  @override
  String get experimentalDownTunePlaybackBy432 =>
      '实验性——将播放降调至 432/440。这会禁用位完美直通并改用 DSP 处理路径。';

  @override
  String get exportAsM3u => '导出为 .m3u';

  @override
  String get exportAsM3u8 => '导出为 .m3u8';

  @override
  String get exportCsv => '导出 CSV';

  @override
  String get exportCurrentPreset => '导出当前预设';

  @override
  String get exportEqualizerPreset => '导出均衡器预设';

  @override
  String exportFailed(Object e) {
    return '导出失败：$e';
  }

  @override
  String get exportFormat => '导出格式';

  @override
  String get exportTxt => '导出 TXT';

  @override
  String exportedPresetTo(Object savePath) {
    return '已将预设导出到 $savePath';
  }

  @override
  String exportedPresetTo2(Object fallbackPath) {
    return '已将预设导出到 $fallbackPath';
  }

  @override
  String exportedSongsTo(Object arg1, Object arg2) {
    return '已导出 $arg1 首歌曲到“$arg2”。';
  }

  @override
  String get extendedVolume => '扩展音量';

  @override
  String get externalLabel => '外部';

  @override
  String get externalSongsCannotBeEdited => '外部歌曲无法编辑。';

  @override
  String get externalSongsCannotBeEdited2 => '外部歌曲无法编辑';

  @override
  String get extraCovers => '额外封面';

  @override
  String get failedToActivateFallback => '启用回退失败';

  @override
  String failedToAddToFavorites(Object arg1) {
    return '无法将“$arg1”添加到收藏';
  }

  @override
  String failedToClearCache(Object e) {
    return '清除缓存失败：$e';
  }

  @override
  String get failedToDeactivateFallback => '停用回退失败';

  @override
  String failedToDownloadAlbumArt(int status) {
    return '下载专辑封面失败（HTTP $status）。';
  }

  @override
  String failedToGetPersistedUris(String? error) {
    return '无法获取已保存的 URI：$error';
  }

  @override
  String get failedToImportPresetFile => '导入预设文件失败。';

  @override
  String failedToOpenAllFilesAccess(Object e) {
    return '打开所有文件访问权限设置失败：$e';
  }

  @override
  String failedToOpenBatteryOptimizationSettings(Object e) {
    return '打开电池优化设置失败：$e';
  }

  @override
  String failedToOpenFolderPicker(String? error) {
    return '无法打开文件夹选择器：$error';
  }

  @override
  String get failedToPersistFolderAccess => '无法保存文件夹访问权限';

  @override
  String failedToPersistPermission(String? error) {
    return '无法保存权限：$error';
  }

  @override
  String failedToReadBatteryOptimizationStatus(String? error) {
    return '无法读取电池优化状态：$error';
  }

  @override
  String failedToReleasePermission(String? error) {
    return '无法释放权限：$error';
  }

  @override
  String failedToRemoveFolder(Object e) {
    return '移除文件夹失败：$e';
  }

  @override
  String failedToRemoveSongs(Object e) {
    return '移除歌曲失败：$e';
  }

  @override
  String failedToRequestBatteryOptimizationBypass(String? error) {
    return '无法请求忽略电池优化：$error';
  }

  @override
  String get failedToSave => '保存失败';

  @override
  String failedToSaveMetadata(Object e) {
    return '保存元数据失败：$e';
  }

  @override
  String get failedToSaveMetadata2 => '保存元数据失败。';

  @override
  String get failedToSaveTheRecapImage => '把回顾图保存到相册失败。';

  @override
  String get failedToSearchAlbumArtOnline => '在线搜索专辑封面失败。';

  @override
  String get failedToStartStreaming => '无法启动音频流';

  @override
  String get failedToStopStreaming => '无法停止音频流';

  @override
  String get failedToWritePlaylistFile => '写入播放列表文件失败';

  @override
  String get failedToWriteTagsToTheFile => '写入文件标签失败。';

  @override
  String get faintHueShiftFromAlbumArt => '来自专辑封面的轻微色相偏移。';

  @override
  String get fallback => '回退';

  @override
  String get fallbackAudio => '备用音频';

  @override
  String get fallbackAudioActivated => '已启用回退音频';

  @override
  String get fallbackAudioDeactivated => '已停用回退音频';

  @override
  String get fallbackAudioWillBeUsedIf => '若 UAC2 设备失效，将使用备用音频';

  @override
  String get fastDirectTrackingImmediateResponse => '快速直接跟随——即时响应';

  @override
  String get fastIndexScrolling => '快速索引滚动';

  @override
  String get favoriteAll => '全部收藏';

  @override
  String get favoriteRemoval => '取消收藏';

  @override
  String get favoriteSongs => '收藏的歌曲';

  @override
  String get favorites => '收藏';

  @override
  String get serverIntegration => '服务器集成';

  @override
  String get syncFavorites => '同步收藏';

  @override
  String get syncFavoritesSubtitle => '与此服务器保持收藏同步。默认关闭。';

  @override
  String get reportPlayback => '报告播放';

  @override
  String get reportPlaybackSubtitle => '与此服务器分享正在播放和收听活动。默认关闭。';

  @override
  String get fullRescan => '完全重新扫描';

  @override
  String get fullRescanSubtitle => '重建此服务器的音乐库清单';

  @override
  String get metadataEnrichment => '元数据补全';

  @override
  String get metadataEnrichmentSubtitle => '列出文件后读取有限的文件开头以补全标签和音频信息。默认关闭。';

  @override
  String get favoritesYouHaveNotRevisitedLately => '你最近没有重温的收藏';

  @override
  String get feb => '2 月';

  @override
  String get feedback => '反馈';

  @override
  String get file => '文件';

  @override
  String get fileInformation => '文件信息';

  @override
  String get fileIsNoLongerAvailable => '此文件已不可用，可能已被移动或删除。请重新扫描媒体库后重试。';

  @override
  String get filePath => '文件路径';

  @override
  String files(Object done, Object total) {
    return '$done / $total 个文件';
  }

  @override
  String files2(int count) {
    return '$count 个文件';
  }

  @override
  String filesChecked(Object arg1) {
    return '已检查 $arg1 个文件…';
  }

  @override
  String get filter => '滤波器';

  @override
  String get filterByFormat => '按格式筛选';

  @override
  String get filterFilesSizeLimitsAndPlaylist => '文件过滤、大小限制与播放列表导入选项';

  @override
  String get filterLogs => '筛选日志…';

  @override
  String get filterNonMusicFilesFolders => '过滤非音乐文件与文件夹';

  @override
  String get findAndCleanUpDuplicateSongs => '查找并清理重复歌曲';

  @override
  String get findAndRemoveDuplicateSongs => '查找并移除重复歌曲';

  @override
  String get findSongsArtistsAlbumsFolders => '查找歌曲、艺术家、专辑、文件夹…';

  @override
  String get fineTuneTheOverallGain => '微调整体增益';

  @override
  String get finishingMetadataEnrichment => '正在完成元数据补充…';

  @override
  String finishingMetadataForSongs(int count) {
    return '正在完成 $count 首歌曲的元数据…';
  }

  @override
  String get finishingUp => '即将完成…';

  @override
  String get fix => '修复';

  @override
  String get fixMissingMetadata => '修正缺失的元数据';

  @override
  String get fixedBands => '31 个固定频段';

  @override
  String fixedCenterFrequenciesWithADb(Object arg1) {
    return '固定中心频率，范围 $arg1 dB。点按可交互。';
  }

  @override
  String get flat => '平坦';

  @override
  String get flatResponse => '平直响应';

  @override
  String get flick => 'Flick';

  @override
  String get flickCanAttemptToPreferA =>
      'Flick 可以尝试优先使用上方的指定编解码器，但能否成功取决于你的设备、耳机与 Android 版本。强制指定编解码器使用隐藏的系统 API，在未 root 的设备上可能无效。';

  @override
  String get flickCanReceivePlaybackHandoffsFrom =>
      'Flick 可以接收来自 Latch（另一款 Moss 应用）的播放接力。播放意图仅包含歌曲文件路径/元数据。不交换任何个人数据。该集成完全在本地进行。';

  @override
  String get flickChecksFlickPlayerSiteFor =>
      '联网时 Flick 会通过 GitHub Releases 检查更新';

  @override
  String get flickIsBuiltAndMaintainedBy =>
      'Flick 由一个人零预算开发与维护。没有团队，没有资金，没有广告。';

  @override
  String get flickLogs => 'Flick 日志';

  @override
  String get flickNoLongerHasPermissionToEditThisFile =>
      'Flick 已没有编辑此文件的权限。请在设置中移除并重新添加该文件夹以授予编辑权限，然后重试。';

  @override
  String get flickPlayer => 'Flick 音乐播放器';

  @override
  String get flickPlayerDoesNotCollectStore =>
      'Flick Player 无需账号，不会收集个人信息、使用分析、崩溃报告或广告标识符。我们不会出售你的数据，也不会将你的音乐库或收听历史发送到我们的服务器。可选集成会将数据直接发送到你启用的服务；请参阅下文。';

  @override
  String get flickPreview => 'Flick 预览';

  @override
  String get flickReplay => 'Flick 回顾';

  @override
  String get flickScansForPlayStoreUpdates => '联网时 Flick 会检查 Play Store 更新';

  @override
  String get flickWillAlwaysBeFreeDonations =>
      'Flick 永远免费。捐赠让项目得以延续，没有付费墙，也没有订阅。';

  @override
  String get flickWillForceYourChosenCodec => '连接时 Flick 将强制使用你选择的编解码器';

  @override
  String get flickplayer => 'FlickPlayer';

  @override
  String get floatingIsland => '浮动岛';

  @override
  String get floatingMiniPlayer => '浮动迷你播放器';

  @override
  String get folder => '文件夹';

  @override
  String get folderAccessLostReselect => '文件夹访问权限已丢失。请重新添加该文件夹以恢复访问。';

  @override
  String get folderLimit => '文件夹上限';

  @override
  String get folderName => '文件夹名称';

  @override
  String folderOf(Object current, Object total) {
    return '第 $current 个文件夹，共 $total 个';
  }

  @override
  String folderOf2(Object current, Object total) {
    return '第 $current 个文件夹，共 $total 个';
  }

  @override
  String get folderSongCount => '文件夹歌曲数';

  @override
  String get folders => '文件夹';

  @override
  String folders2(Object arg1) {
    return '$arg1 个文件夹';
  }

  @override
  String get foldersScanningAndDuplicates => '文件夹、扫描与重复项';

  @override
  String get foldersShownPerPage => '每页显示的文件夹数';

  @override
  String get fontScale => '字体缩放';

  @override
  String get footerLine => '页脚文字';

  @override
  String get forceDop => '优先 DoP';

  @override
  String get forceDopAlwaysUseDsdOver =>
      '优先 DoP —— 将 DSD 封装在 PCM 载波中发送到 USB DAC';

  @override
  String get forcePcm => '转换为 PCM';

  @override
  String get forcePcmAlwaysConvertDsdTo =>
      '转换为 PCM —— 为兼容性和 DSP 始终将 DSD 转换为 PCM';

  @override
  String get format => '格式';

  @override
  String get formatControlsAreDisabledTheEngine => '格式控件已禁用。引擎将使用其默认格式。';

  @override
  String get formatStrategy => '格式策略';

  @override
  String get formatStrategyAndCustomFormatControls => '格式策略与自定义格式控件已启用。';

  @override
  String get formatStrategyIsDisabledInBit =>
      '位完美（USB DAC）模式下格式策略已禁用，因为需要精确匹配采样率。禁用位完美（USB DAC）才能更改格式偏好。';

  @override
  String get formatStrategyIsUnavailableBecauseAudio => '由于设置中已禁用音频格式，格式策略不可用。';

  @override
  String foundOnline(Object arg1) {
    return '已在线找到“$arg1”。';
  }

  @override
  String foundOnlineVariants(Object arg1) {
    return 'Found $arg1 online presets. Pick a variant.';
  }

  @override
  String frPkt(Object arg1) {
    return '$arg1 帧/包';
  }

  @override
  String get freeOpenSource => '免费与开源';

  @override
  String get freq => '频率';

  @override
  String get frequency => '频率';

  @override
  String get frequencyFocus => '频率聚焦';

  @override
  String get freshAdditions => '新鲜入库';

  @override
  String from(Object sourceLabel) {
    return '来自 $sourceLabel';
  }

  @override
  String get fromSquareCornersToARounded => '从直角到圆角栏';

  @override
  String get fullBleedAlbumArtWithThe => '满幅专辑封面，呈现当前的电影质感。';

  @override
  String get fullLibrary => '整个音乐库';

  @override
  String get fullLibraryAccess => '完整音乐库访问权限';

  @override
  String get fullPlayer => '完整播放器';

  @override
  String get fullScan => '完整扫描';

  @override
  String get fullSpectrum => '全频段';

  @override
  String get fullViewCardSize => '全视图卡片大小';

  @override
  String get fullViewCardSize2 => '全屏视图卡片尺寸';

  @override
  String get fullscreen => '全屏';

  @override
  String get fundingNativeDsdDsfPlaybackDevelopment =>
      '资助原生 DSD/DSF 播放功能的开发——发烧友呼声极高的功能。';

  @override
  String get fxOff => 'FX 关';

  @override
  String get fxOn => 'FX 开';

  @override
  String get gain => '增益';

  @override
  String get gallery => '相册';

  @override
  String get gapAboveNavigation => '导航栏上方间距';

  @override
  String get gaplessPlayback => '无缝播放';

  @override
  String get gaplessViewModeAndAppearance => '无缝播放、视图模式与外观';

  @override
  String gb(Object arg1) {
    return '$arg1 GB';
  }

  @override
  String get generatedFromYourListeningHabitsFavorites => '根据你的收听习惯、收藏和最新添加生成。';

  @override
  String get genre => '流派';

  @override
  String get geometry => '几何';

  @override
  String get getTheLatestApkFromFlick => '从 flick-player.site 获取最新 APK';

  @override
  String get getYourApiCredentials => '获取你的 API 凭据';

  @override
  String get github => 'GitHub';

  @override
  String get goToAlbum => '前往专辑';

  @override
  String get goToArtist => '前往艺术家';

  @override
  String get goodAfternoon => '下午好';

  @override
  String get goodEvening => '晚上好';

  @override
  String get goodMorning => '早上好';

  @override
  String get gotIt => '知道了';

  @override
  String get grantBluetoothAccess => '授予蓝牙权限';

  @override
  String get grantedScansReadEveryVolumeDirectly =>
      '已授予 —— 扫描会直接读取所有卷，包括 DSD/DSF/WavPack';

  @override
  String get graphic => '图示';

  @override
  String get graphicEq => '图形均衡器';

  @override
  String get green => '绿色';

  @override
  String get groupingByTitleArtistThisIs => '按标题与艺术家分组 — 通常很快。';

  @override
  String get groups => '分组';

  @override
  String groupsToRemove(Object arg1, Object arg2) {
    return '$arg1 组 • 待移除 $arg2';
  }

  @override
  String groupsToRemove2(Object arg1, Object toRemove) {
    return '$arg1 组 • 待移除 $toRemove';
  }

  @override
  String get growsFurtherIfLargerSystemText => '系统文字更大时还会增高';

  @override
  String hAgo(Object arg1) {
    return '$arg1 小时前';
  }

  @override
  String get hapticFeedback => '触感反馈';

  @override
  String get hardwareUsbDac => '硬件（USB DAC）';

  @override
  String get hardwareVolumeIsDetectedButWrites =>
      '检测到硬件音量，但 USB 直连实时播放期间写入仍被阻止。';

  @override
  String get hasArtwork => '有封面';

  @override
  String get havingMoreThan4ButtonsMay => '超过 4 个按钮可能导致文字标签被压缩。建议减小下方的按钮间距。';

  @override
  String get heavyRotation => '高频循环';

  @override
  String get held => '已持有';

  @override
  String get help => '帮助';

  @override
  String get helpManual => '帮助与手册';

  @override
  String get hiResDirect => '高解析直通';

  @override
  String get hidden => '已隐藏';

  @override
  String get hideLyrics => '隐藏歌词';

  @override
  String get hideNavigationButtonsAfterBeingIdle => '空闲后隐藏导航按钮';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get hideShortStingersRingtonesAndVoice => '隐藏短过门、铃声与语音片段';

  @override
  String get hideTheFloatingMiniPlayerPill => '隐藏悬浮迷你播放条';

  @override
  String get hideTheIndexRailAfterInactivity => '无操作后隐藏索引栏';

  @override
  String get hideVisualizer => '隐藏可视化';

  @override
  String get hideVisualizer2 => '隐藏可视化';

  @override
  String get high => '高';

  @override
  String get high120hz => '高（120Hz）';

  @override
  String get highFrequenciesOnly => '仅高频';

  @override
  String get highPass => '高通';

  @override
  String get highQuality => 'Flick 高品质引擎';

  @override
  String get highQualityEngine => 'Flick 高品质引擎';

  @override
  String get highQualityWidelySupported => '高效，广泛支持';

  @override
  String get highResolutionAptx => '高解析 aptX';

  @override
  String get highShelf => '高架';

  @override
  String get highestBitrateUpTo990Kbps => '最高码率（可达 990 kbps）';

  @override
  String get highestQuality => '最高支持采样率';

  @override
  String get historyCleared => '历史已清空';

  @override
  String get holdASongToUnfavorite => '按住歌曲取消收藏';

  @override
  String get homeScreenSections => '主屏幕区块';

  @override
  String get horizontalReach => '水平延伸';

  @override
  String hourUnit(int count) {
    return '小时';
  }

  @override
  String get howFarTheArcOpensFrom => '弧线从左边延伸的距离';

  @override
  String get howFarTheArcOpensFromRight => '弧线从右边延伸的距离';

  @override
  String get howMuchSideCardsShrinkAway => '侧边卡片相对中心缩小的程度';

  @override
  String get howWeHandleYourData => '我们如何处理你的数据';

  @override
  String get howWideEachCardSpansAcross => '每张卡片在屏幕上的宽度';

  @override
  String get httpBasicNeedsItRecoverableStored => '在此设备上加密，用于 HTTP Basic 登录';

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
  String get hzTuning => '432 Hz 调音';

  @override
  String get iconSize => '图标大小';

  @override
  String identified(int count, Object note) {
    return '已识别 $count 首歌曲$note。';
  }

  @override
  String get identifyAlbum => '识别专辑';

  @override
  String get identifyAlbum2 => '识别专辑';

  @override
  String get identifyAlbumsWithUnknownArtistOr => '识别艺术家或标题标签未知的专辑';

  @override
  String get idle => '空闲';

  @override
  String get ifYouConnectYourLastFm =>
      '如果你连接 Last.fm，应用会将你的用户名、API 密钥、共享密钥、会话密钥和任何待处理的登录令牌保存在安全存储中。你的 Last.fm 密码绝不会被存储。播放数据仅发送至 Last.fm；我们不会接收或处理这些数据。';

  @override
  String get ignoreTracksUnder500Kb => '忽略小于 500 KB 的曲目';

  @override
  String get ignoreTracksUnder60Seconds => '忽略短于 60 秒的曲目';

  @override
  String get immersive => '沉浸式';

  @override
  String get immersiveFullViewTimer => '沉浸全屏视图定时';

  @override
  String importFailed(Object e) {
    return '导入失败：$e';
  }

  @override
  String get importM3uM3u8 => '导入 M3U/M3U8';

  @override
  String get importM3uM3u8Playlists => '导入 M3U/M3U8 播放列表';

  @override
  String get importPresetFile => '导入预设文件';

  @override
  String imported(Object arg1) {
    return '已导入「$arg1」';
  }

  @override
  String get importedArtIsSavedInsideThe => '导入的封面保存在应用内，并同步到本专辑的每首歌曲。';

  @override
  String get importedArtIsSavedInsideThe2 => '导入的封面仅保存在应用内，且仅用于此歌曲。';

  @override
  String get importedPreset => '导入的预设';

  @override
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText) {
    return '已导入“$arg1”，共 $arg2 首歌曲。$unmatchedText';
  }

  @override
  String get impulseResponse => '脉冲响应';

  @override
  String get inAppUpdates => '应用内更新';

  @override
  String inLabel(Object folder) {
    return '位于 $folder';
  }

  @override
  String inYourLibrary(int count) {
    return '音乐库中共有 $count 首歌曲';
  }

  @override
  String get inactive => '未启用';

  @override
  String get incredibleOverAMonthOfDaily => '太棒了，每日收听已超过一个月。';

  @override
  String get info2 => '信息';

  @override
  String get initializing => '初始化中…';

  @override
  String get inkCardWithTheReplaySignature => '墨色卡片，配 Replay 标志性的点缀色';

  @override
  String get inputGain => '输入增益';

  @override
  String get insertIntoTheCurrentQueueFallBackToResults =>
      '插入当前队列，队列为空时回退到搜索结果';

  @override
  String get inst => '纯音乐';

  @override
  String get instructions => '使用说明';

  @override
  String get instrumental => '纯音乐';

  @override
  String get integrations => '集成';

  @override
  String get interactiveEq => '交互式均衡器';

  @override
  String get interactiveTutorial => '交互式教程';

  @override
  String get interfaceClaimed => '接口已占用';

  @override
  String get interfaceLabel => '界面';

  @override
  String get invalidToken => '令牌无效';

  @override
  String isOfflineRetainedSongsStillListed(Object folder) {
    return '$folder 已离线 — 保留的歌曲仍会列出';
  }

  @override
  String get isochronousUsb => 'Flick 位完美引擎';

  @override
  String get itemSpacing => '项目间距';

  @override
  String items(Object count) {
    return '$count 项';
  }

  @override
  String get jan => '1 月';

  @override
  String get jellyfin => 'Jellyfin';

  @override
  String get jellyfinEmby => 'Jellyfin · Emby';

  @override
  String get jul => '7 月';

  @override
  String get jumpBackIn => '继续收听';

  @override
  String get jumpToTheFlickListingAnd => '前往 Flick 应用商店页面并在那里更新';

  @override
  String get jun => '6 月';

  @override
  String get justAudioExoplayer => '标准（just_audio）';

  @override
  String get justAudioExoplayerDefault => '标准（just_audio，默认）';

  @override
  String get justNow => '刚刚';

  @override
  String get karaokeEffect => '卡拉 OK 效果';

  @override
  String get karaokePreview => '卡拉 OK 预览';

  @override
  String kb(Object arg1) {
    return '$arg1 KB';
  }

  @override
  String get keepAll => '全部保留';

  @override
  String get keepEditing => '继续编辑';

  @override
  String get keepItGoingOpenTomorrowTo => '保持下去，明天打开就能再添一天。';

  @override
  String get keepListeningWithFlick => '继续用 Flick 听歌';

  @override
  String get keepMiniPlayerAndNavVisible => '保持迷你播放器与导航栏可见';

  @override
  String get keepPlaybackPausedWhenADevice => '设备重新连接时保持暂停播放';

  @override
  String get keepPlayingOnQuit => '退出后继续播放';

  @override
  String get keepRelativeLevelsInsideEachAlbum => '保持专辑内的相对响度，同时减少调节音量的次数';

  @override
  String get keepTheSessionMovingOrHead => '让音乐继续，或直接回到播放器。';

  @override
  String get keepYourReplay => '留住你的回顾。';

  @override
  String keeping(Object type, Object br) {
    return '保留 • $type • $br';
  }

  @override
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount) {
    return '保留 $keptCount/$arg1 • 待移除 $removeCount';
  }

  @override
  String get keepingThisVersion => '保留此版本';

  @override
  String get keepsBitPerfectAudioAliveIn => '让位完美音频在后台保持运行';

  @override
  String get keepsSoftwareVolumeAndDspActive => '在 DAP 共享路径上保持软件音量与 DSP 启用。';

  @override
  String get keptInSecureStorageToRe => '保存在安全存储中，以便令牌过期后重新登录';

  @override
  String keptWillBeRemoved(Object keptCount, Object removeCount) {
    return '已保留 $keptCount 个 • 将移除 $removeCount 个';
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
  String get label => '标签';

  @override
  String get labelOrganization => '厂牌 / 组织';

  @override
  String get landscape => '横屏';

  @override
  String get landscapeLayoutReset => '横屏布局已重置';

  @override
  String get language => '语言';

  @override
  String get languageSectionDescription => '选择应用界面使用的语言。';

  @override
  String get languageSystemDefault => '跟随系统';

  @override
  String get languageChoose => '选择语言';

  @override
  String get languageAvailable => '可用语言';

  @override
  String get languageSearchHint => '搜索语言';

  @override
  String get languageNoMatches => '未找到语言';

  @override
  String get languageSaveFailed => '无法保存语言选择。请重试。';

  @override
  String languageSystemDefaultDescription(String language) {
    return '跟随设备语言：$language';
  }

  @override
  String get lastFm => 'Last.fm';

  @override
  String get lastFmConfiguration => 'Last.fm 配置';

  @override
  String get lastFmConnected => 'Last.fm 已连接';

  @override
  String get lastFmConnected2 => 'Last.fm 已连接！';

  @override
  String get lastFmListenbrainzScrobbling => 'Last.fm 与 ListenBrainz 记录收听';

  @override
  String get lastFmScrobbling => 'Last.fm 记录收听';

  @override
  String get lastPick => '上次选择';

  @override
  String get lastUpdated => '最后更新';

  @override
  String get lastWeek => '上周';

  @override
  String get lateNightSessions => '深夜场';

  @override
  String get latestArrivalsFromYourLibrary => '音乐库里的最新加入';

  @override
  String get latestUpdate => '最新更新';

  @override
  String get layered => '层叠';

  @override
  String get layoutMode => '布局模式';

  @override
  String get layoutModeSizingAndQuickActions => '布局模式、尺寸与快捷操作';

  @override
  String get layoutPreviewSongTitle => '午夜城市';

  @override
  String get ldac330Kbps => 'LDAC 330 kbps';

  @override
  String get ldac660Kbps => 'LDAC 660 kbps';

  @override
  String get ldac990Kbps => 'LDAC 990 kbps';

  @override
  String get ldacAdaptive => 'LDAC 自适应';

  @override
  String get ldacBitsPerSample => 'LDAC 采样位深';

  @override
  String get leLsbLittleEndianSubslotLsb => 'LE-LSB — 小端子槽，LSB 在前';

  @override
  String get leMsbLittleEndianSubslotMsb => 'LE-MSB — 小端子槽，MSB 在前';

  @override
  String get leaveEmptyToKeepTheCurrent => '留空则保留当前凭据';

  @override
  String get left => '左对齐';

  @override
  String get leftBottom => '左侧（下）';

  @override
  String get leftBottomButton => '左侧（下）按钮';

  @override
  String get leftTop => '左侧（上）';

  @override
  String get leftTopButton => '左侧（上）按钮';

  @override
  String get length => '长度：';

  @override
  String get lengthOfTheOverlap => '重叠时长';

  @override
  String lengthS(Object arg1) {
    return '长度 ${arg1}s';
  }

  @override
  String get letAndroidChooseTheBestCodec => '让 Android 选择最佳编解码器';

  @override
  String get letAndroidChooseTheOutputDevice => '让 Android 选择输出设备';

  @override
  String get letAndroidNegotiateTheCodecAutomatically => '让 Android 自动协商编解码器';

  @override
  String get letOboePickTheBestApi =>
      '由 Oboe 自动选择最佳 API。优先 AAudio，其次回退到 OpenSL ES。';

  @override
  String get letTheSystemDecideBestBattery => '由系统决定——最省电';

  @override
  String get letsFlickScanYourEntireLibrary =>
      '让 Flick 直接扫描你的整个音乐库，包括部分设备对系统媒体索引隐藏的 DSD/DSF/WavPack 文件';

  @override
  String get level => '电平';

  @override
  String get libraryEmptied => '音乐库已清空';

  @override
  String get libraryGlanceCard => '音乐库速览卡片';

  @override
  String get libraryLabel => '音乐库';

  @override
  String get licenses => '许可证';

  @override
  String get light => '浅色';

  @override
  String likedSongs(Object arg1) {
    return '$arg1 首喜欢的歌曲';
  }

  @override
  String get likedSongsLiveHere => '喜欢的歌曲都在这里';

  @override
  String get likesAndReplaysBlendedTogether => '喜欢的与反复播放的融合在一起';

  @override
  String get limit => '限制';

  @override
  String get limitPositiveGainSoTheLevel => '限制正向增益，使电平不超过满刻度';

  @override
  String get limiter => '限制器';

  @override
  String get limiterOff => '限制器关';

  @override
  String get limiterOn => '限制器开';

  @override
  String get line => '线条';

  @override
  String lineOf(Object arg1, Object arg2) {
    return '第 $arg1 行 / 共 $arg2 行';
  }

  @override
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  ) {
    return '第 $arg1 行 / 共 $arg2 行  ·  $captured/$segmentCount 个词';
  }

  @override
  String get lineThickness => '线条粗细';

  @override
  String get lineThicknessDescription => '调整进度线条的粗细。';

  @override
  String get linear => '线性';

  @override
  String get lines => '歌词行';

  @override
  String lines2(Object arg1) {
    return '$arg1 行';
  }

  @override
  String get linkReady => '链接已就绪';

  @override
  String linkedToThisSong(Object arg1) {
    return '已将「$arg1」关联到这首歌曲。';
  }

  @override
  String get list => '列表';

  @override
  String get listAvailableLocalAudioOutputDevices => '列出可用的本地音频输出设备';

  @override
  String get listenbrainz => 'ListenBrainz';

  @override
  String get listenbrainzConnected => 'ListenBrainz 已连接';

  @override
  String get listenbrainzConnected2 => 'ListenBrainz 已连接！';

  @override
  String get listeningHours => '收听时长';

  @override
  String listeningToByOnFlick(Object arg1, Object arg2) {
    return '正在 Flick 上收听 $arg2 的 $arg1';
  }

  @override
  String get littleEndianSubslotLsbFirstBits => '小端子槽，LSB 在前';

  @override
  String get littleEndianSubslotMsbFirstBits => '小端子槽，MSB 在前';

  @override
  String get livePreview => '实时预览';

  @override
  String get livingOrnament => '动态装饰';

  @override
  String get loadAJsonOrTxtPreset => '加载 JSON 或 TXT 预设';

  @override
  String get loadAnImpulseResponseForRoom => '加载脉冲响应，用于房间混响、交叉馈送、箱体模拟或校正。';

  @override
  String get loadIr => '加载 IR';

  @override
  String loadedIr(Object displayName) {
    return '已加载 IR：$displayName';
  }

  @override
  String get loadingArtwork => '正在加载封面';

  @override
  String get loadingArtwork2 => '正在加载封面…';

  @override
  String get loadingFavoritesRecentSessionsGenerated =>
      '正在加载收藏、最近播放、生成的混音和播放列表。';

  @override
  String get loadingPatchNotes => '正在加载更新日志…';

  @override
  String get loadingReplay => '正在载入回顾';

  @override
  String get loadingSession => '正在加载会话…';

  @override
  String get localData => '本地数据';

  @override
  String get locked => '未解锁';

  @override
  String get logFrequencyControl => '对数频率控制';

  @override
  String get logs => '日志';

  @override
  String get logsCopied => '日志已复制';

  @override
  String get longPress => '长按';

  @override
  String get longSongTitles => '长歌名';

  @override
  String get look => '外观';

  @override
  String get lookingForTheLatestFlickRelease => '正在检查最新的 Flick 版本';

  @override
  String get lookingForTheLatestPlayStore => '正在检查 Play Store 的最新更新';

  @override
  String get lossless => ' 无损';

  @override
  String get losslessQualityPreservedDuringConversion => '转换过程中保留无损数据';

  @override
  String get low => '低';

  @override
  String get lowAndHighFrequenciesScoopedMids => '低频与高频突出，中频衰减';

  @override
  String get lowFrequenciesOnly => '仅低频';

  @override
  String get lowLatencyGoodQuality => '低延迟，高效比特率';

  @override
  String get lowLatencyMode => '低延迟模式';

  @override
  String get lowPass => '低通';

  @override
  String get lowShelf => '低架';

  @override
  String get lrclib => 'LRCLib';

  @override
  String get lyricsPlus => 'LyricsPlus';

  @override
  String get searchingOtherLyricsSources => '正在搜索其他来源…';

  @override
  String get lyric => '歌词';

  @override
  String get lyrics => '歌词';

  @override
  String get lyricsPreview => '歌词预览';

  @override
  String lyricsSavedFromSource(String source) {
    return '已保存来自 $source 的歌词。';
  }

  @override
  String lyricsSourceUnavailable(String source) {
    return '无法连接 $source。请重试或选择其他来源。';
  }

  @override
  String lyricsSourceRateLimited(String source) {
    return '$source 已达到请求限制。请稍后重试或选择其他来源。';
  }

  @override
  String get betterLyrics => 'Better Lyrics';

  @override
  String get kugou => 'KuGou';

  @override
  String get qqMusic => 'QQ Music';

  @override
  String get betterLyricsKeyRequired =>
      'Better Lyrics 未缓存此曲目，需要 API 密钥。请选择其他来源。';

  @override
  String get lyricsExported => '歌词已保存。';

  @override
  String get lyricsEmbedded => '歌词已嵌入音频文件。';

  @override
  String get lyricsEmbeddedButCouldNotVerify => '歌词已嵌入，但无法验证。';

  @override
  String get couldNotEmbedLyrics => '无法将歌词嵌入此文件。';

  @override
  String get thisSongCannotStoreEmbeddedLyrics => '此歌曲无法存储嵌入歌词。请改为保存 .lrc 文件。';

  @override
  String get embedLyrics => '嵌入歌词';

  @override
  String get embedTimingsWarning => '此文件格式无法保留歌词时间戳。是否改为嵌入不含时间戳的纯文本歌词？';

  @override
  String get embedWithoutTimings => '嵌入时不保留时间戳';

  @override
  String get saveLyricsFile => '保存歌词文件';

  @override
  String get tryAnotherSource => '尝试其他来源';

  @override
  String get romanizeLyrics => '歌词罗马化';

  @override
  String get showRomanizationUnderKoreanAnd => '在韩文、日文和中文歌词下方显示读音。';

  @override
  String get lyricsSavingBehavior => '歌词保存行为';

  @override
  String get lyricsSyncHelp => '歌词同步帮助';

  @override
  String get lyricsSyncStudio => '歌词同步工作室';

  @override
  String get lyricsText => '歌词文本';

  @override
  String m(Object arg1) {
    return '$arg1 分钟';
  }

  @override
  String m2(Object arg1) {
    return '$arg1 分钟';
  }

  @override
  String mAgo(Object arg1) {
    return '$arg1 分钟前';
  }

  @override
  String get madeForYou => '为你打造';

  @override
  String get makeup => '补偿增益';

  @override
  String get manual => '使用手册';

  @override
  String get manualOrder => '手动排序';

  @override
  String get manualQueue => '手动队列';

  @override
  String get manufacturer => '制造商';

  @override
  String get mar => '3 月';

  @override
  String get masterBypassed => '主控已旁路';

  @override
  String get matchAudioFilename => '与音频文件名一致';

  @override
  String matchByArtistAlbumAndTrack(int count) {
    return '按艺术家、专辑和曲目长度匹配 $count 个文件';
  }

  @override
  String get matchEqToYourHeadphoneModel => '将均衡器匹配到你的耳机型号';

  @override
  String get matchNavigation => '匹配导航栏';

  @override
  String get matches => '匹配结果';

  @override
  String maxB(Object arg1) {
    return '最大 $arg1 B';
  }

  @override
  String get maximumAudioQuality => '最高 LDAC 比特率（990 kbps）';

  @override
  String get maximumSmoothnessUsesMoreBattery => '最流畅——更耗电';

  @override
  String get may => '5 月';

  @override
  String get may42026 => '2026 年 12 月 4 日';

  @override
  String get mayStopInTheBackgroundOn => '在某些设备上可能在后台停止';

  @override
  String mb(Object arg1) {
    return '$arg1 MB';
  }

  @override
  String get media => '媒体';

  @override
  String get medium => '中';

  @override
  String get menu => '菜单';

  @override
  String get metadata => '元数据';

  @override
  String get multiArtistSupport => '多位艺术家支持';

  @override
  String get artistGrouping => '艺术家分组';

  @override
  String get recognizeMultipleArtists => '识别多位艺术家';

  @override
  String get recognizeMultipleArtistsSubtitle => '将合作曲目归入每位参与艺术家。你的文件和标签保持不变。';

  @override
  String get artistSeparators => '艺术家分隔符';

  @override
  String get artistSeparatorsSubtitle => '选择用于将一条署名拆分为多位艺术家的分隔符。';

  @override
  String get separatorSemicolon => '分号 (;)';

  @override
  String get separatorComma => '逗号 (,)';

  @override
  String get separatorFeaturing => '合作 (feat. / ft.)';

  @override
  String get separatorAmpersand => '& 符号 (&)';

  @override
  String get separatorSlash => '斜杠 (/)';

  @override
  String get separatorPlus => '加号 (+)';

  @override
  String get customSeparators => '自定义分隔符';

  @override
  String get customSeparatorsSubtitle => '其他分隔符，每项一个。';

  @override
  String get addCustomSeparator => '添加自定义分隔符';

  @override
  String get customSeparatorHint => '输入分隔符';

  @override
  String get noCustomSeparators => '没有自定义分隔符';

  @override
  String get artistNameExceptions => '艺术家名称例外';

  @override
  String get artistNameExceptionsSubtitle => '含有分隔符但必须保持完整的名称。';

  @override
  String get addArtistNameException => '添加艺术家名称';

  @override
  String get artistNameExceptionHint => '例如 Tyler, The Creator';

  @override
  String get noArtistNameExceptions => '没有例外';

  @override
  String get multiArtistLibraryOnly => '这些设置只会改变 Flick 对音乐库的分组方式。不会修改音频文件。';

  @override
  String get resetMultiArtistSettings => '恢复默认';

  @override
  String get resetMultiArtistSettingsSubtitle => '恢复分号分组并清除自定义分隔符和例外。';

  @override
  String get resetMultiArtistSettingsMessage => '这只会重置艺术家分组偏好。你的音乐库和音频文件不会改变。';

  @override
  String get metropolitan => '大都会';

  @override
  String mhz(Object arg1) {
    return '$arg1 MHz';
  }

  @override
  String get mid => '中音';

  @override
  String get midFrequenciesOnly => '仅中频';

  @override
  String get midnightCityDreams => '午夜城市之梦';

  @override
  String get midnightDreams => '午夜之梦';

  @override
  String get milestone => '里程碑';

  @override
  String get milestones => '里程碑';

  @override
  String min(Object arg1) {
    return '$arg1 分钟';
  }

  @override
  String get miniPlayer => '迷你播放器';

  @override
  String get miniPlayerAppearance => '迷你播放器外观';

  @override
  String get miniPlayerDefaultsRestored => '迷你播放器已恢复默认设置';

  @override
  String get miniPlayerHeight => '迷你播放器高度';

  @override
  String get miniPlayerLayout => '迷你播放器布局';

  @override
  String get minimal => '极简';

  @override
  String get minimize => '最小化';

  @override
  String get minimserverServiioKodi => 'MinimServer · Serviio · Kodi';

  @override
  String get mirrored => '镜像';

  @override
  String get mitLicenseCopyrightC2026Flick =>
      '\nMIT 许可证\n\n版权所有 (c) 2026 Flick Player Contributors\n\n特此免费授予任何获得本软件及相关文档文件（以下称「软件」）副本的人不受限制地处置本软件的权利，包括但不限于使用、复制、修改、合并、发布、分发、再许可和/或销售本软件副本的权利，并允许获得本软件的人在符合以下条件的前提下这样做：\n\n上述版权声明与本许可声明应包含在本软件的所有副本或主要部分中。\n\n本软件按「原样」提供，不附带任何形式的明示或暗示担保，包括但不限于对适销性、特定用途适用性和非侵权的担保。在任何情况下，作者或版权持有人均不对任何索赔、损害或其他责任承担责任，无论是在合同诉讼、侵权行为还是其他情形下，均由本软件或本软件的使用或其他处置引起、与之相关或由此产生。\n';

  @override
  String get mix => '混合';

  @override
  String mix2(Object arg1) {
    return '混合 $arg1';
  }

  @override
  String get mixer => '混音器';

  @override
  String get mixerManagement => '混音器管理';

  @override
  String moAgo(Object arg1) {
    return '$arg1 个月前';
  }

  @override
  String get mod => '修改';

  @override
  String get moderate => '适中';

  @override
  String get mono => '单声道';

  @override
  String get monthly => '每月';

  @override
  String get more => '更多';

  @override
  String more2(Object arg1, Object arg2) {
    return '$arg1 + 另外 $arg2 位';
  }

  @override
  String get moreActions => '更多操作';

  @override
  String get moreArtists => '更多艺术家';

  @override
  String get moreArtists2 => '更多艺术家';

  @override
  String get moreExportOptions => '更多导出选项';

  @override
  String moreFrom(Object arg1) {
    return '更多来自 $arg1';
  }

  @override
  String get moreFromArtist => '艺术家的更多内容';

  @override
  String get moreFromArtist2 => '该艺术家的更多作品';

  @override
  String moreTo(Object arg1, Object arg2) {
    return '还差 $arg1 即可 $arg2';
  }

  @override
  String moreToUnlock(Object remaining, Object unit) {
    return '再 $remaining $unit 即可解锁。';
  }

  @override
  String get mossEcosystem => 'Moss 生态';

  @override
  String get mostDlnaServersNeedNoPassword => '大多数 DLNA 服务器无需密码';

  @override
  String get mostPlayed => '最常播放';

  @override
  String mostReplayed(Object arg1) {
    return '播放最多 · $arg1';
  }

  @override
  String get motionArtInBitPerfect => '位完美模式下的动态封面';

  @override
  String get motionArtIsReplacedWhileBit => '位完美输出启用时动态封面会被替换';

  @override
  String get motionArtPlaysDuringBitPerfect =>
      '位完美音频播放时播放动态封面（在某些 DAP 上可能中断播放）';

  @override
  String get motionArtRefreshed => '动态封面已刷新';

  @override
  String get moveEveryStampedLyricForwardOr => '将所有已标记时间的歌词一起前移或后移。';

  @override
  String get movement => '动态';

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
  String get multiFilterBands => '多滤波器频段';

  @override
  String musicFolders(Object arg1) {
    return '$arg1 个音乐文件夹';
  }

  @override
  String get mute => '静音';

  @override
  String my(Object arg1) {
    return '我的 $arg1';
  }

  @override
  String nDb(Object arg1, Object arg2) {
    return '$arg1%\n$arg2 dB';
  }

  @override
  String get nameAZ => '名称（A-Z）';

  @override
  String narrow(Object amount) {
    return '$amount% 窄';
  }

  @override
  String get nativeDsd => '原生 DSD';

  @override
  String get nativeDsdExperimental => '优先原生 DSD';

  @override
  String get nativeDsdExperimentalMayBeBuggy =>
      '优先原生 DSD —— 将原始 DSD 发送到兼容的 DAC；不可用时回退到 DoP 或 PCM';

  @override
  String get nativeFlickPresetFormat => 'Flick 原生预设格式';

  @override
  String get naturalEqualizerFeelResponsiveYetSmooth => '自然的均衡器手感——灵敏又顺滑';

  @override
  String get natureAmbient => '自然氛围';

  @override
  String get navidromeAirsonicGonic => 'Navidrome · Airsonic · Gonic';

  @override
  String get navigationAppearance => '导航栏外观';

  @override
  String get navigationBar => '导航栏';

  @override
  String get navigationDefaultsRestored => '导航栏默认设置已恢复';

  @override
  String get needsMetadata => '缺少元数据';

  @override
  String negotiated(Object arg1) {
    return '已协商：$arg1';
  }

  @override
  String get neonLimeWithSignalOrangeReplay => '霓虹青柠色，配信号橙的 Replay 点缀';

  @override
  String get neonNights => '霓虹之夜';

  @override
  String get neonPulse => '霓虹脉冲';

  @override
  String get neonSkyline => '霓虹天际';

  @override
  String get network => '网络';

  @override
  String get networkSources => '网络来源';

  @override
  String neutral(Object amount) {
    return '$amount% 中性';
  }

  @override
  String get neverSynced => '从未同步';

  @override
  String get newLabel => '新增';

  @override
  String get next => '下一步';

  @override
  String get nextSong => '下一首';

  @override
  String get nextSong2 => '下一首';

  @override
  String nextToGo(Object arg1, Object remaining, Object unit) {
    return '下一个：$arg1 — 还需 $remaining $unit';
  }

  @override
  String get nextcloudOwncloudSabredav => 'Nextcloud · ownCloud · SabreDAV';

  @override
  String get night => '夜色';

  @override
  String get no => '否';

  @override
  String get noAchievementsYetKeepListening => '暂无成就 —— 继续收听吧';

  @override
  String get noAlbumDataYet => '暂无专辑数据';

  @override
  String get noAlbumsFound => '未找到专辑';

  @override
  String get noAppleMusicReleaseFoundTry =>
      '未找到 Apple Music 发行版。请尝试修改艺术家或专辑名后重新搜索。';

  @override
  String get noArtistsFound => '未找到艺术家';

  @override
  String noArtistsMatch(Object _searchQuery) {
    return '没有匹配“$_searchQuery”的艺术家';
  }

  @override
  String get noAudioWasFoundIfThis =>
      '未找到音频。如果这个文件夹里确实有音乐，可能是被 `.nomedia` 文件隐藏了，或者 Android 还没索引到。可以试试开启深度扫描，或删除 `.nomedia` 文件后重新扫描。';

  @override
  String get noCastingDevicesFoundMakeSure => '未发现投放设备。请确保手机与接收端处于同一网络。';

  @override
  String get noCategoriesSelected => '未选择分类';

  @override
  String get noChangelogNotesForThisVersion => '此版本暂无更新说明。';

  @override
  String get noCustomAlbumArtIsSet => '尚未设置自定义专辑封面。';

  @override
  String get noCustomPresetsYet => '还没有自定义预设。';

  @override
  String get noDuplicatesFound => '未发现重复项';

  @override
  String get noFavoritesYet => '还没有收藏';

  @override
  String get noFeaturedTrackYet => '暂无精选曲目';

  @override
  String get noFiltersFoundInPresetFile => '预设文件里没有找到任何滤波器。';

  @override
  String get noFoldersAdded => '未添加文件夹';

  @override
  String get noHistoryYet => '暂无历史';

  @override
  String get noInternetConnectionPleaseCheckYour => '无网络连接。请检查网络后重试。';

  @override
  String get noLibraryFilesForThisAlbum => '在音乐库中没有找到这张专辑的文件。';

  @override
  String get noLogsYet => '暂无日志。';

  @override
  String get noLyricsFoundOnlineForThis => '未在网上找到这首歌曲的歌词。';

  @override
  String get noLyricsYet => '暂无歌词';

  @override
  String get noMatchFound => '未找到匹配项';

  @override
  String get noMatches => '无匹配项。';

  @override
  String noMatchesFor(Object _query) {
    return '没有匹配“$_query”的结果';
  }

  @override
  String get noMatchesFound => '未找到匹配项';

  @override
  String get noMatchesTryFewerWordsOr => '无匹配结果。试试减少关键词或在线搜索。';

  @override
  String get noMusicYet => '还没有音乐';

  @override
  String get noNewAdditionsYet => '暂无新增内容';

  @override
  String get noNewUpdateFound => '未发现新版本。';

  @override
  String get noOnlineArtworkFound => '未找到在线封面';

  @override
  String get noOutputDevicesAvailable => '无可用输出设备。';

  @override
  String get noPatchNotesAvailableYet => '暂无更新说明。';

  @override
  String get noPlaybackYet => '暂无播放';

  @override
  String get noPlaylistsYet => '还没有播放列表';

  @override
  String get noPlaylistsYet2 => '暂无播放列表';

  @override
  String get noPlaylistsYetNcreateOneIn => '还没有播放列表。\n在「播放列表」标签页里创建一个。';

  @override
  String get noRankingDataYet => '暂无排行数据';

  @override
  String noResultsFor(Object query) {
    return '未找到“$query”的结果';
  }

  @override
  String noResultsFoundFor(Object query) {
    return '未找到与「$query」相关的结果。';
  }

  @override
  String get noRipData => '无抓轨数据';

  @override
  String get noScanResultsYet => '尚无扫描结果';

  @override
  String get noServerPlaylistsFound => '未找到服务器播放列表';

  @override
  String get noServersConnected => '未连接服务器';

  @override
  String get noSongsFound => '未找到歌曲';

  @override
  String get noSongsInThisPlaylist => '此播放列表暂无歌曲';

  @override
  String get noUpcomingQueueItemsYet => '暂无待播曲目';

  @override
  String get noUpdateAvailable => '无可用更新';

  @override
  String get noUrbData => '无 URB 数据';

  @override
  String get noUsbAudioDevicesFound => '未找到 USB 音频设备';

  @override
  String get noWordTimingYetAutoFill =>
      '尚无逐词时间轴。自动填充会先均匀分配各词时间作为起点，也可在逐词同步模式下采集。';

  @override
  String get nocturnal => '夜行';

  @override
  String get none => '无';

  @override
  String get normalizeEachTrackToMatchLoudness => '让歌曲的感知响度更一致，减少调节音量的次数';

  @override
  String get notAnAlacFile => '不是 ALAC 文件';

  @override
  String get notAvailableInBitPerfectMode => '位完美模式下不可用';

  @override
  String get notGrantedEnableSoScansCover =>
      '未授予 —— 启用后扫描可覆盖系统索引可能跳过的 DSD/DSF/WavPack 文件';

  @override
  String get notHeld => '未持有';

  @override
  String get notRecommendedForNormalUsageDsd =>
      '不建议日常使用。DSD 播放不稳定，可能导致音频卡顿或爆音。';

  @override
  String get notRegistered => '未注册';

  @override
  String get notSet => '未设置';

  @override
  String get notStampedYet => '尚未标记';

  @override
  String get notVerified => '未验证';

  @override
  String get notch => '陷波';

  @override
  String get notchDepth => '陷波深度';

  @override
  String get noticeableTintingFromAlbumArt => '来自专辑封面的明显着色。';

  @override
  String get nov => '11 月';

  @override
  String get now => '现在';

  @override
  String get nowPlaying => '正在播放';

  @override
  String get nowPlaying2 => '正在播放';

  @override
  String get numberOnArt => '封面编号';

  @override
  String get oceanWaves => '海浪';

  @override
  String get oct => '10 月';

  @override
  String get off => '关闭';

  @override
  String get offCropsToFillTheSquare => '关闭则裁剪填满方形；开启则把封面拉伸到边到边';

  @override
  String get offline => '离线';

  @override
  String get onAndroidTheStandardJustAudio =>
      '在 Android 上，标准（just_audio）现在会在受支持的设备上应用 EQ、动态、平衡与空间音效的原生对应实现。Flick 高品质引擎仍能提供这些控制最精确的版本，因此部分 Android 上的效果只是近似。';

  @override
  String get onRepeat => '循环热播';

  @override
  String get onboardingBrowseBody =>
      '左右滑动标签页，浏览歌曲、\n艺术家、专辑与播放列表。\n可对整个音乐库排序和搜索。';

  @override
  String get onboardingBrowseTitle => '浏览你的\n音乐';

  @override
  String get onboardingLibraryBody =>
      '自动从设备媒体库查找音乐，\n或选择要让 Flick 扫描的文件夹。\n之后可在设置中更改。';

  @override
  String get onboardingLibraryTitle => '建立你的\n音乐库';

  @override
  String get onboardingPlaybackBody =>
      '点开任意歌曲进入完整播放器：\n波形进度条、均衡器、歌词，\n以及沉浸式的专辑封面效果。';

  @override
  String get onboardingPlaybackTitle => '丰富的\n播放体验';

  @override
  String get onboardingReadyBody => '通过简短导览了解控件，\n或按自己的节奏探索。\n不会自动开始播放。';

  @override
  String get onboardingReadyTitle => '随时\n开始';

  @override
  String get onboardingWelcomeBody => '一款为本地音乐库打造的\n漂亮、快速播放器。\n无广告，无追踪，只有音乐。';

  @override
  String get onboardingWelcomeTitle => '欢迎使用\nFlick 播放器';

  @override
  String get onlineArtistAlbumInformation => '在线歌手与专辑信息';

  @override
  String get onlyLibraryEntriesAreRemovedYour => '仅移除音乐库条目——音频文件仍保留在磁盘上。';

  @override
  String get onlyReReadFilesThatAre => '只重新读取新增或有改动的文件。';

  @override
  String get open => '打开';

  @override
  String get openAndroidSettings => '打开 Android 设置';

  @override
  String get openBluetoothCodecSettings => '打开蓝牙编解码器设置';

  @override
  String get openFullNotes => '查看完整说明';

  @override
  String get openInAppleMusic => '在 Apple Music 中打开';

  @override
  String get openInPlayStore => '在 Play 商店中打开';

  @override
  String get openLibrary => '打开音乐库';

  @override
  String get openListenbrainzOrgSettings => '打开 listenbrainz.org/settings';

  @override
  String get openManual => '打开手册';

  @override
  String get openPlayer => '打开播放器';

  @override
  String get openReleaseNotes => '打开发行说明';

  @override
  String get openSourceLicenses => '开源许可证';

  @override
  String get openThePlayStoreToInstall => '打开 Play Store 安装最新的 Flick 版本';

  @override
  String get openedFromLocker => '从 Latch 打开';

  @override
  String get openslEs => 'OpenSL ES';

  @override
  String get openslEsLegacy => 'OpenSL ES（旧版）';

  @override
  String get orRemoveAllUsingRecommendedPicks => '或使用推荐选择移除全部';

  @override
  String get orbital => 'Orbital';

  @override
  String get orbitHeaderBoundaryBody =>
      '轨道卡片和轨道路径可以穿过媒体库标题与搜索栏后方。它们只保留在“歌曲”屏幕内，并在屏幕边缘被裁切。';

  @override
  String get orbitHeaderBoundaryTitle => '轨道从媒体库顶栏后方穿过';

  @override
  String get orbitLandscapeHint => '当应用窗口宽大于高时使用。';

  @override
  String get orbitLayoutProfile => '布局配置';

  @override
  String get orbitLeftSide => '左侧';

  @override
  String get orbitPortraitHint => '当应用窗口高大于宽时使用。';

  @override
  String get orbitPreviewHide => '隐藏预览';

  @override
  String get orbitPreviewHint => '滑动即可浏览。不会播放、加入队列或更改收藏。';

  @override
  String get orbitPreviewShow => '显示预览';

  @override
  String get orbitRightSide => '右侧';

  @override
  String get orbitSharedVisuals => '共享视觉效果';

  @override
  String get orbitSide => '轨道所在侧';

  @override
  String get orbitSideHint => '轨道弧线向哪一侧展开';

  @override
  String get otherPlaylists => '其他播放列表';

  @override
  String get ourRustPoweredEngineCleanerSound =>
      '由 Rust 驱动的引擎，支持 DSP 和交叉淡入淡出。适合日常配合音效聆听。';

  @override
  String get outlineTheMiniPlayer => '为迷你播放器描边';

  @override
  String get output => '输出';

  @override
  String get outputDevice => '输出设备';

  @override
  String get outputMode => '输出模式';

  @override
  String get outputRate => '输出采样率';

  @override
  String get overlapTheEndOfATrack => '将曲目结尾与下一首重叠';

  @override
  String get overlayPermissionIsRequiredToShow => '显示浮动播放器需要悬浮窗权限';

  @override
  String get overviewMetricsChooseUpTo3 => '概览指标 · 最多选 3 项';

  @override
  String get paired => '已配对';

  @override
  String get parametric => '参数';

  @override
  String parametricBandsWithIndependentFrequency(Object arg1) {
    return '$arg1 个参数频段，频率、增益与 Q 值独立可调。点按可交互。';
  }

  @override
  String get parametricEq => '参数均衡器';

  @override
  String get passthrough => '直通';

  @override
  String get password => '密码';

  @override
  String get pasteOrTypeTheSongLyrics => '在此粘贴或输入歌词 —— 每行一句';

  @override
  String get pasteYourListenbrainzToken => '粘贴你的 ListenBrainz 令牌';

  @override
  String get patchNotes => '更新日志';

  @override
  String get pause => '暂停';

  @override
  String get pauseOnBluetoothConnect => '蓝牙连接时暂停';

  @override
  String get pauseOnDisconnect => '断开时暂停';

  @override
  String get pauseOnUsbDacAttach => '接入 USB DAC 时暂停';

  @override
  String get pauseOnUsbDacDetach => '断开 USB DAC 时暂停';

  @override
  String get pcmFrames => 'PCM 帧';

  @override
  String get peakHour => '高峰时段';

  @override
  String get peaking => '峰值';

  @override
  String get permission => '权限';

  @override
  String get personalPlaylist => '个人播放列表';

  @override
  String get phoneAndHeadsetVolumeAreIndependent => '手机与耳机音量相互独立';

  @override
  String get phoneAndHeadsetVolumeAreLinked => '手机与耳机音量已联动';

  @override
  String get photoFraming => '照片取景';

  @override
  String get pickALineWithLyrics => '选择含歌词的行';

  @override
  String get pickALyricLineIn =>
      '1. 在「歌词行」里选一行，然后切到「工具」。\n2. 播放并逐词点击大按钮「打点」——第一次点击同时给整行打点。\n3. 点击词块可以微调、重新计时或清除。\n4. 每个词都打过点的行会保存为逐词卡拉 OK 时间轴。';

  @override
  String get pickAgain => '重新选择';

  @override
  String get pickImage => '选择图片';

  @override
  String get pickUpExactlyWhereYourLast => '从上次播放的地方接着听。';

  @override
  String get pinchApartNarrowerHigherQNpinch =>
      '双指分开 = 更窄（Q 值更高）\n双指合拢 = 更宽（Q 值更低）';

  @override
  String get pitch => '音高';

  @override
  String pitchSemitones(int semitones) {
    return '$semitones 个半音';
  }

  @override
  String get pixelatedLightestOnMemory => '像素化 — 内存占用最低';

  @override
  String get plain => '纯文本';

  @override
  String get plainText => '纯文本';

  @override
  String get play => '播放';

  @override
  String get playAFewSongsAndThis => '播放几首歌曲，这个页面就会开始出现混音、艺术家和快捷方式。';

  @override
  String get playAFewTracksTodayTo => '今天播放几首曲目，即可生成你的每日回顾。';

  @override
  String get playARandomLibrarySongWhen => '队列结束时随机播放音乐库中的歌曲';

  @override
  String get playAgain => '再次播放';

  @override
  String get playAtTheRecordedLevel => '不调整响度，保持录制时的响度';

  @override
  String get playBadges => '播放徽标';

  @override
  String get playCategoriesInRandomOrderTracks => '分类随机顺序播放，曲目按顺序播放';

  @override
  String get playInOrder => '按顺序播放';

  @override
  String get playNext => '下一首播放';

  @override
  String get playStoreUpdatesUseGooglePlay =>
      'Play 商店更新使用 Google Play 应用内更新 API（受 Google 隐私政策约束）。补丁说明从 GitHub Releases API 获取，不会发送个人数据。';

  @override
  String get playback => '播放';

  @override
  String get playbackCacheLimit => '播放缓存上限';

  @override
  String playbackCacheLimit2(Object arg1) {
    return '播放缓存上限：$arg1';
  }

  @override
  String get playbackCacheUnlimited => '播放缓存无限制';

  @override
  String get playbackContinuesWhenABluetoothDevice => 'Bluetooth 设备连接时继续播放';

  @override
  String get playbackContinuesWhenAUsbDac => 'USB DAC 插入时继续播放';

  @override
  String get playbackContinuesWhenAUsbDac2 => 'USB DAC 拔出时继续播放';

  @override
  String get playbackContinuesWhenAudioOutput => '音频输出断开时继续播放';

  @override
  String get playbackContinuesWhenTheAppIs => '应用被划掉后仍继续播放';

  @override
  String get playbackDesynced => '播放状态不同步';

  @override
  String get playbackDisplay => '播放与显示';

  @override
  String get playbackEngine => '播放引擎';

  @override
  String get playbackIsUsingAndroidManagedOutput =>
      '播放正在使用 Android 托管的输出，可能会被重采样。';

  @override
  String get playbackIsUsingTheStandardAndroid => '播放正在使用标准 Android 输出路径。';

  @override
  String get playbackModeWillUpdateAfterThe => '播放模式将在下次路由或播放刷新后更新。';

  @override
  String get playbackPath => '播放路径';

  @override
  String get playbackPausesWhenABluetoothAudio => 'Bluetooth 音频设备连接时暂停播放';

  @override
  String get playbackPausesWhenAUsbDac => 'USB DAC 插入时暂停播放';

  @override
  String get playbackPausesWhenAUsbDac2 => 'USB DAC 物理拔出时暂停播放';

  @override
  String get playbackPausesWhenBluetoothOrHeadphones => 'Bluetooth 或耳机断开时暂停播放';

  @override
  String get playbackPausesWhileNotificationSoundsPlay => '通知音播放时暂停播放';

  @override
  String get playbackResumesWhenADeviceReconnects => '设备在 30 秒内重新连接时恢复播放';

  @override
  String get playbackSpeed => '播放速度';

  @override
  String get playbackStopsWhenTheAppIs => '应用被划掉后停止播放';

  @override
  String played(int count) {
    return '已播放 $count 首歌曲';
  }

  @override
  String get artworkSide => '封面所在一侧';

  @override
  String get lyricsPlacement => '歌词替换';

  @override
  String get lyricsOnAlbumArt => '封面';

  @override
  String get lyricsOnSongInfo => '歌曲信息';

  @override
  String get playerPaneLeft => '左侧';

  @override
  String get playerPaneRight => '右侧';

  @override
  String get playerLayout => '播放器布局';

  @override
  String get playerMenuAddToPlaylist => '添加到播放列表';

  @override
  String get playerMenuAddToQueue => '添加到队列';

  @override
  String get playerMenuEditMetadata => '编辑元数据';

  @override
  String get playerMenuRefreshAlbumArt => '刷新动态封面';

  @override
  String get playerMenuSetAlbumArt => '设置专辑封面';

  @override
  String get playerMenuShare => '分享';

  @override
  String get playerMenuSleepTimer => '睡眠定时';

  @override
  String playlist(int count) {
    return '$count 个播放列表';
  }

  @override
  String get playlist2 => '播放列表';

  @override
  String get playlistCoverRemoved => '播放列表封面已移除';

  @override
  String get playlistCoverUpdated => '播放列表封面已更新';

  @override
  String playlistCreated(Object arg1) {
    return '播放列表“$arg1”已创建';
  }

  @override
  String get playlistExportAndroidOnly => '目前仅支持在 Android 上导出播放列表。';

  @override
  String get playlistImportAndroidOnly => '目前仅支持在 Android 上导入播放列表。';

  @override
  String get playlistName => '播放列表名称';

  @override
  String get playlistNotFound => '找不到该播放列表';

  @override
  String playlistRenamed(Object arg1) {
    return '播放列表已重命名为“$arg1”';
  }

  @override
  String get playlists => '播放列表';

  @override
  String plays(Object arg1) {
    return '$arg1 次播放';
  }

  @override
  String plays2(int count) {
    return '$count 次播放';
  }

  @override
  String get playsInRotation => '循环播放次数';

  @override
  String get pleaseEnterAPlaylistName => '请输入播放列表名称';

  @override
  String get pleaseEnterYourListenbrainzUserToken => '请输入你的 ListenBrainz 用户令牌。';

  @override
  String get portrait => '竖屏';

  @override
  String get portraitLayoutReset => '竖屏布局已重置';

  @override
  String posterPreviewPlays(Object arg1, Object arg2) {
    return '$arg1 海报预览。$arg2 次播放。';
  }

  @override
  String get preAmp => '前置放大';

  @override
  String get preamp => '前置放大';

  @override
  String get preferences => '偏好设置';

  @override
  String get preloadAudioData => '预载音频数据';

  @override
  String get preloadLibraryAudio => '预载音乐库音频';

  @override
  String get preloadingAudio => '预载音频';

  @override
  String preloadingAudio2(Object arg1, Object arg2) {
    return '正在预载音频 $arg1/$arg2';
  }

  @override
  String get preloadingAudio3 => '正在预加载音频';

  @override
  String get preparing => '正在准备…';

  @override
  String get presence => '临场感';

  @override
  String preset(Object activePresetName) {
    return '预设：$activePresetName';
  }

  @override
  String get presetFileIsEmpty => '预设文件是空的。';

  @override
  String get presetImportedWithAdjustments => '预设已导入，并做了调整';

  @override
  String get presetName => '预设名称';

  @override
  String get presets => '预设';

  @override
  String get pressBackAgainToExit => '再按一次返回键退出';

  @override
  String get preventClipping => '防止削波';

  @override
  String get preview => '预览';

  @override
  String get previewUse => '预览并使用';

  @override
  String get previousSong => '上一首';

  @override
  String get previousSong2 => '上一首';

  @override
  String get prewarming => '预热中';

  @override
  String get prioritiseConnectionStability => '优先连接稳定性';

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get processingLive => '实时处理中';

  @override
  String get product => '产品';

  @override
  String get productId => '产品 ID';

  @override
  String get progress => '进度';

  @override
  String get progressBar => '进度条';

  @override
  String get protocol => '协议';

  @override
  String get pulledFromYourLateSessionPlays => '取自你深夜时段的播放';

  @override
  String get purple => '紫色';

  @override
  String get queue => '队列';

  @override
  String queue2(Object count) {
    return '队列 $count';
  }

  @override
  String get queueIsEmpty => '播放队列为空';

  @override
  String queued(Object arg1) {
    return '已加入队列「$arg1」';
  }

  @override
  String queuedSongs(Object arg1) {
    return '已加入队列 $arg1 首歌曲';
  }

  @override
  String queuedSongs3(Object arg1) {
    return '已加入队列 $arg1 首歌曲';
  }

  @override
  String get quickAccess => '快速访问';

  @override
  String get quickActions => '快捷操作';

  @override
  String get quickOrFullReIndexOf => '对所有文件夹做快速或完整重建索引';

  @override
  String get quickScan => '快速扫描';

  @override
  String get random => '随机';

  @override
  String get rate => '速率';

  @override
  String get rating => '评分';

  @override
  String get ratio => '压缩比';

  @override
  String get rawDsdStreamToDacRequires =>
      '向 DAC 输出原始 DSD 流。需要硬件支持 ENCODING_DSD；否则会自动回退到 DoP 或 PCM。';

  @override
  String get rawPcm => '→ 原始 PCM';

  @override
  String get reReadMetadataForEveryFile => '重新读取每个文件的元数据。较慢；标签看起来过期时使用。';

  @override
  String get readMode => '读取模式';

  @override
  String get readingTheCoverColors => '正在读取封面配色…';

  @override
  String readyToRemoveSongKeepingIn(int count, Object kept) {
    return '将移除 $count 首歌曲，共保留 $kept 首。';
  }

  @override
  String recapSavedAs(Object format) {
    return '回顾已保存为 $format';
  }

  @override
  String recentPicksOnHand(Object arg1) {
    return '$arg1 首最近常听';
  }

  @override
  String get recentlyAdded => '最近添加';

  @override
  String get recentlyAddedTracksWaitingForMore => '最近添加、还等着更多播放的曲目。';

  @override
  String get recentlyPlayed => '最近播放';

  @override
  String get recommended => '推荐';

  @override
  String get recommendedOnly => '仅推荐项';

  @override
  String get reconnectAttempts => '重连次数';

  @override
  String get reconnectNow => '立即重连';

  @override
  String get reconnectToTheInternetToScan => '重新连接网络以扫描更新';

  @override
  String get reconnectToWiFiOrMobile => '重新连接 Wi-Fi 或移动数据，以便 Flick 再次扫描';

  @override
  String get reconnectionFailed => '重连失败';

  @override
  String get reconnectionSuccessful => '重连成功';

  @override
  String get recorded => '已录制';

  @override
  String get refreshAppleMusic => '刷新 Apple Music';

  @override
  String get refreshDevices => '刷新设备';

  @override
  String get refreshDevices2 => '刷新设备';

  @override
  String get refreshOutputs => '刷新输出';

  @override
  String get refreshRate => '刷新率';

  @override
  String get refreshingAppleMusicData => '正在刷新 Apple Music 数据';

  @override
  String get registeredNotClaimed => '已注册，未占用';

  @override
  String get reinitializingPlayback => '正在重新初始化播放…';

  @override
  String get release => '释放';

  @override
  String get remove => '移除';

  @override
  String get removeAll => '全部移除';

  @override
  String get removeAllSongs => '移除所有歌曲？';

  @override
  String get removeAllSongs2 => '移除所有歌曲';

  @override
  String get removeAllWithBestPicks => '用最佳选择移除全部？';

  @override
  String removeAndAllOfItsSongs(Object arg1) {
    return '从音乐库中移除「$arg1」及其全部歌曲？磁盘上的文件不会被删除。';
  }

  @override
  String get removeCustomArt => '移除自定义封面';

  @override
  String get removeCover => '移除封面';

  @override
  String get removeDuplicates => '移除重复项';

  @override
  String removeDuplicates2(Object toRemove) {
    return '移除 $toRemove 个重复项？';
  }

  @override
  String removeDuplicates3(Object toRemove) {
    return '移除 $toRemove 个重复项';
  }

  @override
  String get removeFolder => '移除文件夹？';

  @override
  String get removeFromFavorites => '取消收藏';

  @override
  String get removeFromFavorites2 => '取消收藏';

  @override
  String get removeFromLibrary => '从音乐库移除';

  @override
  String get removeFromPlaylist => '从播放列表移除';

  @override
  String get removeSelected => '移除所选';

  @override
  String get removeServer => '移除服务器？';

  @override
  String get removeServer2 => '移除服务器';

  @override
  String get removeTheDatabaseEntriesOrDelete => '移除数据库条目或从设备删除文件。此操作无法撤销。';

  @override
  String get removeTheDatabaseEntryOrDelete => '移除数据库条目或从设备删除文件。此操作无法撤销。';

  @override
  String get removeTheseSongsFromYourLibrary => '从音乐库移除这些歌曲。设备上的文件不受影响。';

  @override
  String get removeThisSongFromYourLibrary => '从音乐库移除这首歌曲。设备上的文件不受影响。';

  @override
  String removedCustomAlbumArtFor(Object arg1) {
    return '已移除“$arg1”的自定义专辑封面。';
  }

  @override
  String removedCustomAlbumArtFor2(Object arg1) {
    return '已移除“$arg1”的自定义专辑封面。';
  }

  @override
  String removedDuplicatesKept(Object arg1, Object arg2) {
    return '已移除 $arg1 个重复项 — 保留 $arg2 个。';
  }

  @override
  String removedFromFavorites(Object arg1) {
    return '已将“$arg1”从收藏中移除';
  }

  @override
  String removedFromFavorites2(Object arg1) {
    return '已将 $arg1 从收藏中移除';
  }

  @override
  String get removedFromFavorites3 => '已从收藏移除';

  @override
  String removedFromLibrary(Object arg1) {
    return '已从音乐库移除“$arg1”';
  }

  @override
  String removedSongsFromFavorites(Object arg1) {
    return '已从收藏移除 $arg1 首歌曲';
  }

  @override
  String removedSongsFromLibrary(Object arg1) {
    return '已从音乐库移除 $arg1 首歌曲';
  }

  @override
  String get removing => '正在移除…';

  @override
  String get removingDuplicates => '正在移除重复项…';

  @override
  String get rename => '重命名';

  @override
  String get renamePreset => '重命名预设';

  @override
  String repeat(Object arg1) {
    return '循环：$arg1';
  }

  @override
  String get repeatMode => '循环模式';

  @override
  String get repeatRewind => '重温回放';

  @override
  String get replaceAlbumNameWithAVerified => '位完美输出启用时，用位完美标识替换专辑名';

  @override
  String get replay => '回顾';

  @override
  String get replayCouldnTLoad => '回顾加载失败。';

  @override
  String get replayStudio => '回顾工作室';

  @override
  String get replayTheTutorialAndFeatureGuide => '重新观看教程与功能指南';

  @override
  String get replaygain => 'ReplayGain';

  @override
  String get replaygainScan => 'ReplayGain 扫描';

  @override
  String get reportedOutputRate => '报告输出速率';

  @override
  String get requestedOutputRate => '请求输出速率';

  @override
  String get requiredToDetectDevicesCodecsAnd => '用于检测设备、编解码器与电量';

  @override
  String get resampler => '重采样器';

  @override
  String get rescanLibrary => '重新扫描音乐库';

  @override
  String get reset => '重置';

  @override
  String get resetArtwork => '重置专辑封面';

  @override
  String get resetArtworkDescription =>
      '重新从该专辑的文件中检测封面？自动识别的封面将被替换为从文件中读取的封面；自定义封面将保留。';

  @override
  String resetArtworkFor(Object arg1) {
    return '已重置“$arg1”的专辑封面。';
  }

  @override
  String resetArtworkFor2(Object arg1) {
    return '已重置“$arg1”的专辑封面。';
  }

  @override
  String get resetCardDesign => '重置卡片设计';

  @override
  String get resetDeclinedUsbDacs => '重置已拒绝的 USB DAC';

  @override
  String get resetDynamics => '重置动态';

  @override
  String get resetFx => '重置效果';

  @override
  String get resetMiniPlayerToDefaults => '将迷你播放器重置为默认值';

  @override
  String get resetNavigationToDefaults => '恢复导航栏默认设置';

  @override
  String get resetPreferences => '重置偏好设置';

  @override
  String get resetStreakData => '重置连续收听数据？';

  @override
  String get resetStreakData2 => '重置连续收听数据';

  @override
  String get resetTo0Db => '重置为 0 dB';

  @override
  String get resetToDefaults => '恢复默认';

  @override
  String get adaptivePlayerLayoutSizeHint => '100% 表示适合当前屏幕的推荐大小。';

  @override
  String get resetAllPlayerLayoutsDescription =>
      '将两种播放器模式的横屏和竖屏布局恢复为适合当前屏幕的推荐大小和位置。你的自定义布局调整将被清除。';

  @override
  String get playerLayoutsReset => '播放器布局已恢复默认';

  @override
  String get resolution => '音频分辨率';

  @override
  String get resonance => '谐振';

  @override
  String get restart => '重启';

  @override
  String get restartRequired => '需要重启';

  @override
  String get restartTheAppToApplyPlayback => '重启应用以应用播放设置更改。';

  @override
  String get restartYourDeviceToApplyOutput => '重启设备以应用输出格式更改。';

  @override
  String get restartingFlick => '正在重启 Flick';

  @override
  String get restoreDefaultProgressBarSize => '将所选进度条样式恢复为默认大小。';

  @override
  String get restoreThisProfilesOrbitLayout => '恢复此配置的原始轨道布局';

  @override
  String results(Object arg1) {
    return '结果（$arg1）';
  }

  @override
  String get resumeAFamiliarFavoriteOrShuffle => '继续播放熟悉的收藏，或随机播放由你的收听生成的混音。';

  @override
  String get resumeOnReconnect => '重新连接时继续';

  @override
  String get retakePhoto => '重拍照片';

  @override
  String get retroFuture => '复古未来';

  @override
  String get retry => '重试';

  @override
  String get reviewBeforeYouClean => '清理前先确认';

  @override
  String get right => '右对齐';

  @override
  String get rightBottom => '右侧（下）';

  @override
  String get rightBottomButton => '右侧（下）按钮';

  @override
  String get rightTop => '右侧（上）';

  @override
  String get rightTopButton => '右侧（上）按钮';

  @override
  String get ripSource => '抓轨来源';

  @override
  String get root => '根目录';

  @override
  String get rotationSeek => '旋转跳转';

  @override
  String get roundedAlbumArtCardWithA => '圆角专辑封面卡片，配模糊的专辑封面背景。';

  @override
  String get route => '路由';

  @override
  String get routesBluetoothThroughTheHiRes =>
      '通过 Flick 高品质引擎（高解析）路由 Bluetooth';

  @override
  String get routesBluetoothThroughTheRustEngine =>
      '通过 Flick 高品质引擎路由 Bluetooth';

  @override
  String get runAnotherPlayStoreUpdateScan => '立即再次扫描 Play Store 更新';

  @override
  String get runAnotherUpdateScanRightNow => '立即再次扫描更新';

  @override
  String get rustViaOboe => 'Flick 高品质引擎';

  @override
  String get rustViaOboeHighRes => 'Flick 高品质引擎（高解析）';

  @override
  String s(Object arg1) {
    return '${arg1}s';
  }

  @override
  String s2(Object arg1) {
    return '$arg1 秒';
  }

  @override
  String sAgo(Object arg1) {
    return '$arg1 秒前';
  }

  @override
  String get sCurve => 'S 曲线';

  @override
  String get sambaWindowsShareTransportPending => 'Samba · Windows 共享';

  @override
  String get sampleArtist => '示例艺术家';

  @override
  String get samplePreview => '示例预览';

  @override
  String get sampleRate => '采样率';

  @override
  String get sampleRate2 => '采样率';

  @override
  String get sampleRates => '采样率';

  @override
  String get sampleSongPreviewOnly => '示例歌曲 · 仅供预览';

  @override
  String get samples => '采样数';

  @override
  String get save => '保存';

  @override
  String get saveAsText => '保存为文本';

  @override
  String get saveChanges => '保存更改';

  @override
  String get saveConnect => '保存并连接';

  @override
  String get saveCreatesAnLrcFileIf =>
      '保存会生成 `.lrc` 文件。若部分行尚未标记时间，Flick 会自动补全时间，让文件仍可使用。所有词均已标记时间的行会按逐词卡拉 OK 时间轴导出。';

  @override
  String get saveCurrentAsPreset => '将当前设置存为预设';

  @override
  String get saveCustomizeReplay => '保存 / 自定义回顾';

  @override
  String get saveInFlick => '保存到 Flick';

  @override
  String get saveLogs => '保存日志';

  @override
  String get saveLrcFile => '保存 LRC 文件';

  @override
  String get saveLrcFile2 => '保存 LRC 文件';

  @override
  String get saveLyrics => '保存歌词';

  @override
  String get savePng => '保存 PNG';

  @override
  String get savePreset => '保存预设';

  @override
  String get saveTheCurrentEqAsJson => '将当前均衡器保存为 JSON 或 TXT';

  @override
  String get saved => '已保存';

  @override
  String get savedAgain => '已保存 · 再次';

  @override
  String get savedAndVerified => '已保存并验证';

  @override
  String savedCollections(Object playlistCount) {
    return '已保存 $playlistCount 个合集';
  }

  @override
  String get savedLyricsAndLinkedThemTo => '歌词已保存并关联到这首歌曲。';

  @override
  String get savedLyricsBesideTheSongAs => '歌词已作为 `.lrc` 文件保存在歌曲旁。';

  @override
  String get savedLyricsToTheChosenLocation => '歌词已保存到所选位置。';

  @override
  String get savedPlaylistsAndQuickJumpsInto => '已保存的播放列表，以及快速进入音乐库整理的入口。';

  @override
  String get savedToGallery => '已保存到相册';

  @override
  String savedToNNNshareIt(Object path) {
    return '已保存到：\n$path\n\n现在分享？';
  }

  @override
  String savedToYourGallery(Object arg1) {
    return '$arg1 已保存到相册';
  }

  @override
  String get savedVerificationPending => '已保存（待验证）';

  @override
  String get saving => '保存中…';

  @override
  String get saving2 => '保存中';

  @override
  String get savingRecapAndroidOnly => '目前仅支持在 Android 上保存回顾图。';

  @override
  String get scaleOfTheCenteredFocusedSong => '居中聚焦歌曲卡片的缩放';

  @override
  String get scalesWithWidgetSizeAutomatically => '随小组件尺寸自动缩放';

  @override
  String get scanAgain => '重新扫描';

  @override
  String get scanIssuePermission => 'Flick 无法访问此文件夹。请重新授予访问权限或重新选择文件夹，然后重试。';

  @override
  String get scanIssueStorage => '存储不可用或已满。请重新连接存储、检查可用空间，然后重试。';

  @override
  String get scanIssueIncomplete => '扫描未能完全结束，已保留现有歌曲。请在存储可读取后重试。';

  @override
  String scanTracksAvailable(int count) {
    return '可用曲目 $count 首';
  }

  @override
  String scanTracksAvailableEnriching(int count) {
    return '可用曲目 $count 首 · 正在完成可选信息';
  }

  @override
  String get scanReadyDetailsContinue => '曲目已可浏览和播放。封面和元数据将在后台继续处理。';

  @override
  String get scanResumePrompt => '上次扫描被中断。恢复可安全继续；已找到的歌曲仍可使用。';

  @override
  String get scanProgressiveUpdates => '渐进式扫描结果';

  @override
  String get scanProgressiveUpdatesSubtitle =>
      '曲目可用后立即显示，并让封面和元数据在后台继续处理。关闭后将等待封面处理完成再结束扫描。';

  @override
  String get scanResume => '恢复扫描';

  @override
  String get scanComplete => '扫描完成';

  @override
  String get scanFailedPleaseTryAgain => '扫描失败，请重试。';

  @override
  String get safScanSessionClosed => 'SAF 扫描会话已关闭';

  @override
  String get mediaStoreScanSessionClosed => 'MediaStore 扫描会话已关闭';

  @override
  String get safScanStartNoSession => '无法启动 SAF 扫描：未返回会话';

  @override
  String get mediaStoreScanStartNoSession => '无法启动 MediaStore 扫描：未返回会话';

  @override
  String get scanForDevices => '扫描设备';

  @override
  String get scanProgress => '扫描进度';

  @override
  String get scanReplaygain => '扫描 ReplayGain';

  @override
  String get scanningForDuplicates => '正在扫描重复项…';

  @override
  String get scanningSettings => '扫描设置';

  @override
  String scanningSongsFound(Object count) {
    return '正在扫描…已找到 $count 首歌曲';
  }

  @override
  String get scanningYourLibrary => '正在扫描音乐库…';

  @override
  String get scroll => '滚动';

  @override
  String get scrollForMore => '滚动加载更多';

  @override
  String get scrollingPausesWhenReducedMotionIs => '启用“减弱动态效果”时暂停滚动';

  @override
  String get seamlessTransitionBetweenTracks => '曲目间无缝衔接';

  @override
  String get search => '搜索';

  @override
  String get searchAgain => '重新搜索';

  @override
  String get searchArtistTitle => '搜索艺术家 + 标题…';

  @override
  String get searchArtists => '搜索艺术家…';

  @override
  String get searchFailed => '搜索失败';

  @override
  String searchFailed2(Object e) {
    return '搜索失败：$e';
  }

  @override
  String get searchHeadphones => '搜索耳机…';

  @override
  String searchModelCount(int count) {
    return '搜索 $count 款型号…';
  }

  @override
  String get searchOnline => '在线搜索';

  @override
  String get searchOnline2 => '在线搜索';

  @override
  String get searchOnlineCreateYourOwnSynced => '可在线搜索、自制同步歌词，或导入现有文件。';

  @override
  String get searchOnlineLyrics => '在线搜索歌词';

  @override
  String get searchPlayback => '搜索播放';

  @override
  String get searchResults => '搜索结果';

  @override
  String get searchSongsArtists => '搜索歌曲、艺术家…';

  @override
  String get searchSongsArtistsAlbums => '搜索歌曲、艺术家、专辑…';

  @override
  String get searchTheManual => '搜索使用手册…';

  @override
  String get searchSettings => '搜索设置…';

  @override
  String get searchYourLibrary => '搜索音乐库';

  @override
  String get searching => '正在搜索…';

  @override
  String get searchingOnline => '正在在线搜索';

  @override
  String get searchingTheLocalNetwork => '正在搜索本地网络…';

  @override
  String get secondsOfInactivityBeforeCollapsing => '无操作多少秒后收起';

  @override
  String get seeAll => '查看全部';

  @override
  String seeAll2(Object count) {
    return '查看全部 $count';
  }

  @override
  String get seeWhatIsNewInThis => '查看本次更新的新内容';

  @override
  String get select => '选择';

  @override
  String get selectAFolderToScan => '选择要扫描的文件夹';

  @override
  String get selectALineAndEdit =>
      '1. 选中一行直接编辑它的时间戳，或使用「使用当前时间」。\n2. 在词时间轴上拖动分界点，可拉长或缩短它前面的片段——编辑会吸附到 10ms。\n3. 在检查器里点击字母，可把一个词拆成分别计时的音节（适合先慢后快的节奏），再拖动它们的分界点。\n4. 拖动最后一个分界点（或用「长度 ±」）来给下一行重新计时。用「自动填充」可均匀铺开词。\n5. 用位移控件可整体移动所有已打点的歌词。\n6. 保存即可生成最终的 `.lrc` 文件。';

  @override
  String get selectARelease => '选择发行版';

  @override
  String get selectAll => '全选';

  @override
  String get selectAll2 => '全选';

  @override
  String get selectDevice => '选择设备';

  @override
  String selected(Object count) {
    return '已选择 $count 项';
  }

  @override
  String get selectedFileIsNotASupported => '所选文件不是支持的图片格式。';

  @override
  String selectedOfSong(Object selected, int count) {
    return '已选择 $selected 首，共 $count 首';
  }

  @override
  String get selectedPlaylistFileIsEmpty => '所选的播放列表文件是空的';

  @override
  String get selectedSize => '选中尺寸';

  @override
  String get sep => '9 月';

  @override
  String get separateFromNavBar => '与导航栏分离';

  @override
  String get separateTheMiniPlayerToCustomize =>
      '分离迷你播放器后可自定义其宽度和间距。合并时你的自定义值会保留。';

  @override
  String get serialNumber => '序列号';

  @override
  String serverPlaylistSyncFailed(Object e) {
    return '服务器播放列表同步失败：$e';
  }

  @override
  String get serverUrl => '服务器 URL';

  @override
  String get allowInsecureHttp => '允许不安全的 HTTP';

  @override
  String get allowInsecureHttpDescription => '凭据将以未加密方式发送。仅对受信任的局域网服务器启用。';

  @override
  String get serverPasswordReentryRequired => '请重新输入新服务器 URL 或账户的密码。';

  @override
  String get serverUrlContainsCredentials => '请从服务器 URL 中移除用户名或密码；请改用用户名和密码字段。';

  @override
  String serverUrlInvalid(String label) {
    return '$label 的服务器 URL 无效。';
  }

  @override
  String serverUrlUnsupportedScheme(String label) {
    return '$label 的 URL 协议不受支持。';
  }

  @override
  String get serverRequiresHttps =>
      '此服务器使用未加密的 HTTP。请使用 https:// URL，或为受信任的局域网服务器启用“允许不安全的 HTTP”。';

  @override
  String get credentialStorageVerifyFailed => '无法验证安全凭据存储。请重试。';

  @override
  String get credentialStorageSaveFailed => '无法安全保存凭据。请重试。';

  @override
  String get credentialStorageDecryptFailed =>
      '无法在此设备上解密已保存的凭据。请在“设置”>“网络来源”中重新输入。';

  @override
  String get credentialStorageUnreadable => '已保存的凭据无法读取。请在“设置”>“网络来源”中重新输入。';

  @override
  String credentialServerMismatch(String label) {
    return '已保存的凭据属于其他服务器或账户。请重新输入 $label 的密码。';
  }

  @override
  String credentialMissing(String label) {
    return '缺少 $label 的凭据。请在“设置”>“网络来源”中重新输入。';
  }

  @override
  String get credentialSaveConflict => '此服务器在编辑期间已更改。请重新打开后再试。';

  @override
  String get session => '会话';

  @override
  String get setAlbumArt => '设置专辑封面';

  @override
  String get setCover => '设置封面';

  @override
  String get setToNow => '设为当前';

  @override
  String get settings => '设置';

  @override
  String get shadow => '阴影';

  @override
  String get shadowJazz => '暗影爵士';

  @override
  String get share => '分享';

  @override
  String shareFailed(Object e) {
    return '分享失败：$e';
  }

  @override
  String get sharedSecret => '共享密钥';

  @override
  String get sharpRecommended => '锐利（推荐）';

  @override
  String get showASystemOverlayMiniPlayer => '在其他应用上层显示系统悬浮迷你播放器';

  @override
  String get showAThinPlaybackProgressLine => '显示一条细播放进度线';

  @override
  String get showAlbum => '显示专辑';

  @override
  String get showAlbum2 => '显示专辑';

  @override
  String get showAlbumArtwork => '显示专辑封面。';

  @override
  String get showAlbumArtworkOnTheMini => '在迷你播放器上显示专辑封面';

  @override
  String get showAppleMusicBiographiesRecommendationsAnd =>
      '显示 Apple Music 的简介、相似歌手、热门歌曲、专辑介绍和歌手照片。';

  @override
  String get showArtist => '显示艺术家';

  @override
  String get showArtist2 => '显示艺术家';

  @override
  String get showArtistBelowSongTitle => '在歌曲标题下显示艺术家';

  @override
  String get showFileInfo => '显示文件信息';

  @override
  String get showFileInfo2 => '显示文件信息';

  @override
  String get showFrame => '显示边框';

  @override
  String get showFrame2 => '显示边框';

  @override
  String get showGlow => '显示辉光';

  @override
  String get showLabels => '显示标签';

  @override
  String get showLess => '收起';

  @override
  String get showLyrics => '显示歌词';

  @override
  String get showMore => '显示更多';

  @override
  String get showMoreArtByFadingOnly => '仅淡化头部底部并下移正文内容，以展示更多封面';

  @override
  String get showOrHideHomeScreenSections => '显示或隐藏主屏幕板块';

  @override
  String get showOrbitPath => '显示轨道路径';

  @override
  String get showOtherArtistsOnAlbumPages => '在专辑页显示其他艺术家';

  @override
  String get showPassword => '显示密码';

  @override
  String get showPlaylistPreviewsOnTheHome => '在主屏幕显示播放列表预览';

  @override
  String get showRecentlyPlayedArtistsOnThe => '在主屏幕显示最近播放的艺术家';

  @override
  String get showRelatedAlbumsOnAlbumPages => '在专辑页显示相关专辑';

  @override
  String get showSmartMixesGeneratedFromYour => '显示根据你的收听习惯生成的智能混音';

  @override
  String get showTheArtistBelowTheSong => '在歌名下方显示艺术家';

  @override
  String get showTheAtAGlanceSummary => '在艺术家/专辑页显示速览摘要';

  @override
  String get showTheAudioEnginePickerCard => '在主屏幕显示音频引擎选择卡片';

  @override
  String get showTheAudioVisualizerOffSaves => '显示音频可视化（关闭可省电）';

  @override
  String get showTheBrowseChipsForLibrary => '在主屏幕显示音乐库各板块的浏览标签';

  @override
  String get showTheFloatingMiniPlayerPill => '在界面上显示悬浮迷你播放条';

  @override
  String get showTheGridOfShortcutCards => '在主屏幕显示快捷卡片网格';

  @override
  String get showTheMiniPlayerAsIts => '将迷你播放器显示为按钮上方的独立栏';

  @override
  String get showTheNumberOverBlurredArt => '在模糊封面上显示编号。';

  @override
  String showTheTabInTheBottom(Object arg1) {
    return '在底部栏显示 $arg1 标签页';
  }

  @override
  String get showTheTrackNumber => '显示曲目编号。';

  @override
  String get showTheUsbVolumeBarOn => '在主屏幕显示 USB 音量条';

  @override
  String get showTheUsbVolumeBarOn2 => '在 UAC2 设置界面显示 USB 音量条';

  @override
  String get showTitle => '显示标题';

  @override
  String get showTitle2 => '显示标题';

  @override
  String get showVerboseAudioDiagnosticsAndEngine => '显示详细的音频诊断信息与引擎/会话跟踪日志。';

  @override
  String get showVisualizer => '显示可视化';

  @override
  String get showYourRecentListeningHistoryOn => '在主屏幕显示你的最近收听记录';

  @override
  String showingAllAlbums(Object totalCount) {
    return '显示全部 $totalCount 张专辑';
  }

  @override
  String showingOfAlbums(Object visibleCount, Object totalCount) {
    return '显示 $totalCount 张专辑中的 $visibleCount 张';
  }

  @override
  String get showingYourLastLoadedReplay => '显示上次载入的回顾。';

  @override
  String get shownWhenThereIsRoomBeside => '控件旁边有空间时显示';

  @override
  String get shuffle => '随机播放';

  @override
  String shuffle2(Object arg1) {
    return '随机播放：$arg1';
  }

  @override
  String get shuffleFavorites => '随机播放收藏';

  @override
  String get shuffleMode => '随机播放模式';

  @override
  String get shuffleSongsAndJumpBetweenCategories => '随机播放歌曲并在分类间跳转';

  @override
  String get shuffleSongsInCurrentList => '随机播放当前列表中的歌曲';

  @override
  String get signal => '信号';

  @override
  String get signalAccurateUnverified => 'AccurateRip 未验证';

  @override
  String get signalAccurateVerified => '在日志中已通过 AccurateRip 校验';

  @override
  String get signalAltSetting => '备用接口设置';

  @override
  String get signalBufferCapacity => '缓冲区容量';

  @override
  String get signalBufferFill => '缓冲区填充量';

  @override
  String get signalBufferOccupancy => '打开时的缓冲区占用量';

  @override
  String get signalBufferTarget => '缓冲区目标值';

  @override
  String get signalCopyCrc => '复制 CRC';

  @override
  String get signalCrcCannotCompare => '无法比对';

  @override
  String get signalCrcComparison => 'CRC 比对';

  @override
  String get signalCrcMatch => '一致';

  @override
  String get signalCrcMismatch => '不一致';

  @override
  String get signalDriftFromTarget => '相对目标值的偏差';

  @override
  String get signalDsdBitRate => 'DSD 比特率';

  @override
  String get signalFileFormat => '文件格式';

  @override
  String get signalFramesPerPacket => '每包帧数';

  @override
  String get signalMaxPacket => '最大数据包';

  @override
  String get signalNoRipDescription => '未找到此曲目的抓轨或校验信息。';

  @override
  String get signalNotReported => '未报告';

  @override
  String get signalNotVerified => '未验证';

  @override
  String get signalOrangeSurfaceFromTheReplay => '取自 Replay 封面的信号橙底色';

  @override
  String get signalRecordingUnavailable => '抓轨记录不可用';

  @override
  String get signalRipDescription => '此信息来自抓轨日志，并非当前播放路径中的一个环节。';

  @override
  String get signalRipProvenance => '抓轨溯源';

  @override
  String get signalRipper => '抓轨软件';

  @override
  String get signalServiceInterval => '服务间隔';

  @override
  String get signalSnapshot => '快照';

  @override
  String get signalSnapshotAtOpen => '打开时的快照';

  @override
  String get signalSourceDescription => '源文件的属性，并非发送到设备的输出属性。';

  @override
  String get signalSourceDetails => '源文件格式详情';

  @override
  String get signalSubslot => '子槽';

  @override
  String get signalSyncType => '同步类型';

  @override
  String get signalTarget => '目标值';

  @override
  String get signalTestCrc => '测试 CRC';

  @override
  String get signalTransportFormat => '传输';

  @override
  String get signalUnderruns => '缓冲区欠载次数';

  @override
  String get signalUsageType => '用途类型';

  @override
  String get signalUsbDescription => '打开此面板时可获取的传输数据。这不是实时数据包跟踪。';

  @override
  String get signalUsbMissingDescription => '仅在直连 USB 路径下报告 URB 详情。不会推断任何传输活动。';

  @override
  String get signalUsbTransport => 'USB 传输';

  @override
  String get signalUsbUnavailable => 'USB 传输详情不可用';

  @override
  String get signalVerificationMissing => '未报告校验结果';

  @override
  String get signalVerifiedInLog => '在日志中已验证';

  @override
  String get silkySmoothBZierCurvesFluid => '丝滑的贝塞尔曲线——流畅自然';

  @override
  String get similarArtists => '相似艺术家';

  @override
  String get simple => '简单';

  @override
  String get simpleMode => '简单模式';

  @override
  String get simplifiedChinese => '简体中文';

  @override
  String get single => '单张';

  @override
  String get size => '大小';

  @override
  String get sizing => '尺寸';

  @override
  String get skip => '跳过';

  @override
  String get skipUnsupportedFilesAndHiddenNomedia =>
      '跳过不支持的文件与隐藏的 `.nomedia` 目录';

  @override
  String skippedUnmatchedEntr(int count) {
    return '已跳过 $count 个未匹配项。';
  }

  @override
  String get sleepTimer => '睡眠定时';

  @override
  String get sleepTimer2 => '睡眠定时';

  @override
  String get sleeves => '封套';

  @override
  String get slope => '斜率';

  @override
  String get smbInvalidServerUrl =>
      '请使用 smb://服务器/共享名 或 smb://服务器/共享名/文件夹。请在用户名和密码栏中填写凭据，不要将其放入网址。';

  @override
  String get smbSigningRequired => '服务器要求 SMB 签名。请使用符合服务器安全策略的账号；可能不允许访客访问。';

  @override
  String get smbCacheWriteFailed => '无法保存 SMB 下载文件。请检查手机的剩余存储空间，然后重试。';

  @override
  String get smbDownloadIncomplete => 'SMB 下载未完成。请检查连接后重试；不会播放未下载完整的文件。';

  @override
  String get smbPathNotFound => '找不到 SMB 文件夹或文件。请检查服务器网址中的文件夹，或重新同步音乐库。';

  @override
  String get smbDecodeFailed =>
      'SMB 文件已下载，但无法开始播放。请在 Flick 中尝试播放同一本地文件，并检查所选音频输出。';

  @override
  String get smbOperationFailed =>
      'SMB 操作失败。请运行“测试连接”，并在重试前检查日志中的 SMB stage/code。';

  @override
  String get smbAccessDenied => '访问被拒绝。请确认该账号有权读取此共享。';

  @override
  String get smbAuthFailed => '服务器拒绝了用户名或密码。请检查该账号，Samba 可能把未知用户映射为访客。';

  @override
  String get smbConnectionRefused => '连接被拒绝。请确认服务器已开启文件共享，且 445 端口可达。';

  @override
  String get smbCouldNotReach => '无法连接服务器。请检查 IP 地址，并确认手机与服务器在同一网络。';

  @override
  String get smbHostNotResolved =>
      '无法解析服务器名称。请改用 IP 地址，Android 无法解析 NetBIOS/.local 名称。';

  @override
  String get smbMissingServerAddress =>
      '缺少服务器地址。格式为 smb://主机/共享名（例如 smb://nas/music）。';

  @override
  String get smbMissingShareName =>
      '缺少共享名。格式为 smb://主机/共享名（例如 smb://nas/music）。';

  @override
  String get smbServerUnresponsive => '服务器无响应。请检查服务器后重试。';

  @override
  String get smbShareNotFound => '服务器有响应，但没有找到该共享。请检查地址里的共享名。';

  @override
  String get smbSharesCanBeAddedNow =>
      'SMB2/3 共享通过内置客户端连接。请输入共享地址（smb://host/share），如服务器要求请先登录。';

  @override
  String get smbTimedOut =>
      '连接超时。请改用服务器 IP（而非 NetBIOS/.local 名称），确认 445 端口可用，且手机与服务器在同一网络。';

  @override
  String get smooth => '平滑';

  @override
  String get smoothsPeaksAndRaisesBodyBefore => '平滑峰值并增强厚实感，再由限制器处理瞬态。';

  @override
  String get snappy => '敏捷';

  @override
  String get softDetailBalanced => '细节柔和，均衡';

  @override
  String get softHighlightBehindTheSelectedSong => '选中歌曲后方的柔和高光';

  @override
  String get softwareAppControlled => '软件（应用控制）';

  @override
  String get solid => '纯色';

  @override
  String get soloDeveloper => '独立开发者';

  @override
  String get someOnlineFeaturesMayNotWork => '  ·  部分在线功能可能无法使用';

  @override
  String get someWordsAreStillUntimedFinish => '部分词尚未定时，请在逐词同步模式下完成采集。';

  @override
  String get somethingWentWrong => '出错了';

  @override
  String song2(int count) {
    return '$count 首歌曲';
  }

  @override
  String song3(int count, Object server) {
    return '$count 首歌曲 · $server';
  }

  @override
  String get songActions => '歌曲操作';

  @override
  String get songArtist => '歌曲艺术家';

  @override
  String get songCount => '歌曲数量';

  @override
  String get songGestures => '歌曲手势';

  @override
  String get songHasNoFilePath => '歌曲没有文件路径。';

  @override
  String get songMetadata => '歌曲元数据';

  @override
  String get songTitle => '歌曲标题';

  @override
  String songUnit(int count) {
    return '首';
  }

  @override
  String get songViewList => '歌曲视图：列表';

  @override
  String get songViewOrbital => '歌曲视图：Orbital';

  @override
  String songs(Object arg1, Object arg2) {
    return '$arg1 • $arg2 首歌曲';
  }

  @override
  String songs12(Object arg1) {
    return '$arg1 首歌曲';
  }

  @override
  String songs13(Object count) {
    return '$count 首歌曲';
  }

  @override
  String get songs14 => '歌曲';

  @override
  String songs15(Object arg1) {
    return '$arg1 首歌曲';
  }

  @override
  String songs2(Object songCount) {
    return '$songCount 首歌曲';
  }

  @override
  String songs3(Object arg1) {
    return '$arg1 首歌曲';
  }

  @override
  String songs4(Object _totalSongs) {
    return '$_totalSongs 首歌曲';
  }

  @override
  String songs5(Object arg1) {
    return '$arg1 首歌曲';
  }

  @override
  String songs9(Object arg1) {
    return '$arg1 首歌曲';
  }

  @override
  String songsAlbums(Object arg1, Object uniqueAlbums) {
    return '$arg1 首歌曲 • $uniqueAlbums 张专辑';
  }

  @override
  String songsAlbums2(Object arg1, Object albumCount) {
    return '$arg1 首歌曲 · $albumCount 张专辑';
  }

  @override
  String get songsBeforeTheTappedTrackQueue => '点按曲目之前的歌曲排到队列末尾';

  @override
  String get songsCategories => '歌曲与分类';

  @override
  String songsCount(int count) {
    return '$count 首歌曲';
  }

  @override
  String songsFound(Object arg1) {
    return '找到 $arg1 首歌曲';
  }

  @override
  String songsIn(int songs, int folders) {
    return '$songs 首歌曲，分布在 $folders 个文件夹中';
  }

  @override
  String songsInRotation(int count) {
    return '$count 首歌曲在你的循环播放中';
  }

  @override
  String songsU2022Albums(Object arg1, Object uniqueAlbums) {
    return '$arg1 首歌曲 • $uniqueAlbums 张专辑';
  }

  @override
  String get songsYouPlayWillAppearHere => '你播放的歌曲会显示在这里';

  @override
  String get songsYouScanIntoYourLibrary => '扫描进音乐库的歌曲会显示在这里';

  @override
  String get sortBy => '排序方式';

  @override
  String get startupTab => '启动标签页';

  @override
  String get startupTabAutomaticDescription => 'Flick 启动时使用默认标签页';

  @override
  String get sortFilter => '排序与筛选';

  @override
  String get sortSongs => '排序歌曲';

  @override
  String get source => '来源';

  @override
  String get sourceRate => '源采样率';

  @override
  String get spaceBetweenTheTwoBars => '两条栏之间的间距';

  @override
  String get spaceOdyssey => '太空漫游';

  @override
  String get spanishDraftDescription => '拉丁美洲西班牙语，翻译草稿待母语使用者审核。';

  @override
  String get spatialTime => '空间与时间';

  @override
  String get speedUp => '加速';

  @override
  String get springPhysicsEnergeticAndReactive => '弹簧物理效果——活泼灵敏';

  @override
  String get squareRoot => '平方根';

  @override
  String get stampNext => '标记并下一句';

  @override
  String get stampNow => '立即标记';

  @override
  String get stampThisLineFirstToEdit => '请先标记这一行，再编辑其逐词时间轴。';

  @override
  String get standard => '标准';

  @override
  String get standard60hz => '标准（60Hz）';

  @override
  String get standardBluetoothRoutingViaAndroid => '经 Android 的标准 Bluetooth 路由';

  @override
  String get standardEngine => '标准（just_audio）';

  @override
  String get starlightSerenade => '星光小夜曲';

  @override
  String get start => '开始';

  @override
  String get startAtNow => '从当前开始';

  @override
  String get startBuildingYourHome => '开始打造你的主页';

  @override
  String get startPlayingToPopulateThisSpace => '开始播放以填充此区域';

  @override
  String get startStreaming => '开始串流';

  @override
  String get startedPresetDownload => '已开始下载预设。';

  @override
  String get state => '状态';

  @override
  String get status => '状态';

  @override
  String get stepByStepWalkthroughOfThe => '逐步了解应用各项功能';

  @override
  String get stereo => '立体声';

  @override
  String get stop => '停止';

  @override
  String get stopAtTheEndOfThe => '在当前列表播放完后停止';

  @override
  String get stopCasting => '停止投放';

  @override
  String get stopStreaming => '停止串流';

  @override
  String get stopUsbOnQuit => '退出时停止 USB';

  @override
  String get stopWhenTheQueueEnds => '队列结束时停止';

  @override
  String stoppingIn(Object arg1) {
    return '$arg1 后停止';
  }

  @override
  String get storage => '存储';

  @override
  String get storageAccessIsRequiredToScan =>
      '需要存储访问权限才能扫描和读取音乐文件、提取元数据、导入/导出 EQ 预设以及保存回顾图片。所有处理均在设备上完成。';

  @override
  String get storagePermissionRequiredForRecap => '在此 Android 版本上保存回顾图需要存储权限。';

  @override
  String get storagePermissions => '存储权限';

  @override
  String get storeOn => '存储位置';

  @override
  String get storedAsASaltedHashNever => '加盐哈希在此设备上加密存储';

  @override
  String get storedEncodedPlaybackUnavailableInThis => '在此设备上加密，用于 NTLM 登录';

  @override
  String get stormChasers => '追风者';

  @override
  String get strategy => '策略';

  @override
  String get stream => '流';

  @override
  String get streamConfigurationNotAvailable => '音频流配置不可用';

  @override
  String get streamStable => '流稳定';

  @override
  String get streaming => '传输中';

  @override
  String get streamingFromQueue => '从队列播放';

  @override
  String get stretchNonSquareArt => '拉伸非方形封面';

  @override
  String get strong => '强烈';

  @override
  String get studioGradeOutputForExternalDacs =>
      '面向外接 DAC 和耳机放大器的直接输出。在连接的设备支持时绕过 Android 音频处理。';

  @override
  String get sub => '超低音';

  @override
  String subfolderCount(int count) {
    return '$count 个子文件夹';
  }

  @override
  String get subsonic => 'Subsonic';

  @override
  String get subsonicServersSyncAndStreaming => 'Subsonic 服务器、同步与串流播放';

  @override
  String get subtle => '淡雅';

  @override
  String get support => '支持';

  @override
  String get supportDevelopmentOnBuyMeACoffee => '在 Buy Me a Coffee 上支持开发';

  @override
  String get supportDevelopmentOnKoFi => '在 Ko-fi 上支持开发';

  @override
  String get supportFlick => '支持 Flick';

  @override
  String get supportFlickOnKoFi => '在 Ko-fi 上支持 Flick';

  @override
  String get surfaceShading => '表面阴影';

  @override
  String get sweepAHighlightThroughWordsAs => '唱到每个词时扫过一道高亮';

  @override
  String get swipe => '滑动';

  @override
  String get swipeActions => '滑动操作';

  @override
  String get swipeHorizontallyToFineTuneEach => '横向滑动可微调每个中心频段。';

  @override
  String get swipeLeftRightToSkipTracks => '左右滑动切换曲目';

  @override
  String get swipeLeftToUnfavoriteASong => '左滑取消收藏';

  @override
  String get swipeSongsLeftToQueueOr => '左滑加入队列，右滑收藏';

  @override
  String get swipeToShowOrHideThe => '滑动以显示或隐藏可视化';

  @override
  String get switchSongs => '切换歌曲';

  @override
  String get switchToTheExclusiveUsbPath =>
      '连接 DAC 时自动切换到独占 USB 路径。被拒绝的 DAC 会被记住。';

  @override
  String get switchedBackToTheAutomaticLyrics => '已切回自动歌词来源。';

  @override
  String get syllablesTapALetterToSplit => '音节 —— 点按字母拆分或合并：';

  @override
  String get symmetricalBarsMirroredFromTheCenter => '从中心向两侧镜像的对称柱条';

  @override
  String get sync => '同步';

  @override
  String syncFailed(Object e) {
    return '同步失败：$e';
  }

  @override
  String get syncNow => '立即同步';

  @override
  String get syncServerPlaylists => '同步服务器播放列表';

  @override
  String get synced => '已同步';

  @override
  String synced2(Object arg1) {
    return '已同步 $arg1';
  }

  @override
  String get syncedLrc => '同步 LRC';

  @override
  String syncedPlaylistFromServers(int count) {
    return '已从服务器同步 $count 个播放列表';
  }

  @override
  String get syncing => '同步中…';

  @override
  String get synthwaveCity => '合成波之城';

  @override
  String get system => '系统';

  @override
  String get systemAndroidMixer => '系统（Android 混音器）';

  @override
  String get tagsWereWrittenButCouldNot =>
      '标签已写入，但未能通过重新读取文件确认。音乐库重新扫描会校正任何差异。';

  @override
  String tap(Object label) {
    return '点按：「$label」';
  }

  @override
  String get tapABandToExpandDrag => '点按频段可展开，拖动旋钮可调节，点按数值可直接输入。';

  @override
  String get tapAllOrEnableAChip => '点按“全部”或启用标签以查看结果';

  @override
  String get tapChipsToFilterCategories => '点按标签筛选分类';

  @override
  String get tapEditTextTopRight =>
      '1. 点右上角「编辑文本」，把歌词粘贴进来——一行一句。\n2. 播放这首歌。\n3. 在「歌词行」列表里选中当前这一行。\n4. 听到那一句时点「打点并下一句」。\n5. 完成后保存。';

  @override
  String get tapTheHeartIconOnAny => '点按任意歌曲上的爱心图标\n即可加入收藏';

  @override
  String get tapToInspect12602280Png => '点击查看 · 1260 × 2280 PNG';

  @override
  String get tapToPreview => '点按预览';

  @override
  String targetMs(Object arg1) {
    return '目标 $arg1 ms';
  }

  @override
  String get tempo => '速度';

  @override
  String tempoX(Object arg1) {
    return '速度 ${arg1}x';
  }

  @override
  String test(Object arg1) {
    return '测试：$arg1';
  }

  @override
  String get testConnection => '测试连接';

  @override
  String get textGestures => '文字与手势';

  @override
  String get textPlacement => '文字位置';

  @override
  String get textPlacement2 => '文字位置';

  @override
  String get textSize => '文字大小';

  @override
  String get textSize2 => '文字大小';

  @override
  String get theAppDoesNotKnowinglyCollect => '本应用不会在任何年龄段有意收集任何人的任何信息。';

  @override
  String get theAppQueriesPublicApisMusicbrainz =>
      '应用会查询公开 API（MusicBrainz/Cover Art Archive、iTunes/Apple Music、Deezer、LRCLib、lyrics.ovh 和 Better Lyrics）以查找专辑封面、元数据和歌词。搜索使用本地音乐元数据，下载的内容会缓存在本地。';

  @override
  String get theAudioEngineDeterminesHowYour =>
      '音频引擎决定音乐的播放方式。各选项在功能、兼容性和可靠性之间各有取舍。';

  @override
  String get theIsochronousUsbEngineWillBe => '应用退出时，Flick 位完美引擎将停止。';

  @override
  String get theIsochronousUsbEngineWillStay => '应用退出时，Flick 位完美引擎将保持运行。';

  @override
  String get theNamesShowingUpAgainAnd => '在你的近期队列中反复出现的名字。';

  @override
  String get thePosterIsNotReadyYet => '海报尚未准备好，请再次尝试保存。';

  @override
  String get theTracksDominatingYourWeeklyAnd => '主导你每周与每月回顾的曲目。';

  @override
  String get thisAppIsBuiltByA =>
      '这款应用由一位独立开发者零预算打造。如果你热爱高保真音频，欢迎在 Ko-fi 上支持它的开发。';

  @override
  String get thisClearsYourCurrentDayStreak =>
      '这会清除你当前的连续收听天数和已解锁的连续收听里程碑。此操作无法撤销。';

  @override
  String get thisDevice => '此设备';

  @override
  String get thisFolderAppearsToBeEmpty => '此文件夹似乎是空的';

  @override
  String get thisMonth => '本月';

  @override
  String get thisMonthSRecap => '本月回顾';

  @override
  String thisRemovesAllEntriesFromMemory(Object arg1) {
    return '这会从内存中移除全部 $arg1 条记录。';
  }

  @override
  String get thisSlowsPlaybackTo432440 =>
      '这会把播放放慢到 432/440（音高与速度约低 1.8%），并关闭位完美直通。音乐听上去会略低。只有你确实想要 A=432 调音时才开启。';

  @override
  String get thisSongHasNoFilePath => '这首歌曲没有文件路径，无法编辑。';

  @override
  String get thisSongIsMissingAlbumMetadata => '此歌曲缺少专辑元数据，在线匹配受限。';

  @override
  String get thisSongOnly => '仅这首歌曲';

  @override
  String get thisWeek => '本周';

  @override
  String get thisWeekSRecap => '本周回顾';

  @override
  String get thisYearSRecap => '今年回顾';

  @override
  String get threshold => '阈值';

  @override
  String get thunderRoad => '雷霆之路';

  @override
  String get time => '耗时';

  @override
  String get timeShift => '时间偏移';

  @override
  String get timestamp => '时间戳';

  @override
  String get tintedFromTodaySTopCover => '用今日播放最多专辑的封面取色';

  @override
  String get tips => '提示';

  @override
  String get title => '标题';

  @override
  String get toRemove => '待移除';

  @override
  String get today => '今天';

  @override
  String get todaySRecap => '今日回顾';

  @override
  String get toneControls => '音调控制';

  @override
  String get tools => '工具';

  @override
  String get top => '顶部';

  @override
  String get topAlbum => '最常播放的专辑';

  @override
  String get topArtist => '最常播放的艺人';

  @override
  String get topArtists => '最常播放的艺人';

  @override
  String get topSongs => '最常播放的歌曲';

  @override
  String get topSongs2 => '最常播放的歌曲';

  @override
  String get total => '总计';

  @override
  String get track => '曲目';

  @override
  String track2(Object arg1) {
    return '曲目 $arg1';
  }

  @override
  String get track3 => '曲目编号';

  @override
  String get trackBitDepth => '曲目位深';

  @override
  String get trackChannels => '曲目声道';

  @override
  String get trackConsecutiveListeningDaysAndShow => '记录连续收听天数并弹出提示';

  @override
  String get trackCount => '曲目数量';

  @override
  String get trackDsdRate => '曲目 DSD 速率';

  @override
  String get trackNumber => '曲目编号';

  @override
  String get trackSampleRate => '曲目采样率';

  @override
  String get trackThumbnails => '曲目缩略图';

  @override
  String get trackTime => '曲目时长';

  @override
  String get trackTimeSumsTheFullDuration => '曲目时长按已记录播放的完整时长累计。';

  @override
  String tracks(Object _totalTracks) {
    return '$_totalTracks 首曲目';
  }

  @override
  String tracks2(Object arg1) {
    return '$arg1 首曲目';
  }

  @override
  String tracks3(Object arg1) {
    return '$arg1 首曲目';
  }

  @override
  String tracks4(Object arg1) {
    return '$arg1 首曲目';
  }

  @override
  String tracks5(Object arg1, Object arg2) {
    return '$arg1 · $arg2 首曲目';
  }

  @override
  String tracks6(Object arg1) {
    return '$arg1 首曲目';
  }

  @override
  String tracks7(Object trackCount, Object arg1) {
    return '$trackCount 首曲目 • $arg1';
  }

  @override
  String tracks8(Object arg1) {
    return '$arg1 首曲目';
  }

  @override
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  ) {
    return '$songCount 首曲目，$favoriteCount 首喜欢的歌曲，$playlistCount 个播放列表';
  }

  @override
  String tracksReadyToRevisit(Object favoritesCount) {
    return '$favoritesCount 首歌曲等你重温';
  }

  @override
  String get tracksThatFitTheQuieterSide => '契合你安静一面的曲目。';

  @override
  String get transparent => '透明';

  @override
  String get treble => '高音';

  @override
  String get trueRandomMayRepeatBeforeList => '完全随机（列表结束前可能重复）';

  @override
  String get truncate => '截断';

  @override
  String get tryAdjustingYourSearchQuery => '试试调整搜索关键词';

  @override
  String get tryAgain => '重试';

  @override
  String get tryAnotherKeywordOrEnableMore => '换个关键词或启用更多分类';

  @override
  String get tryOriginalSearch => '尝试原始搜索';

  @override
  String get tryPickingALocalImageIf => '如果发行版元数据较为少见，可尝试选择本地图片。';

  @override
  String get turnOff432HzTuningTo => '关闭 432 Hz 调音才能使用淡入淡出';

  @override
  String get turnOff432HzTuningTo2 => '关闭 432 Hz 调音才能使用交叉馈送';

  @override
  String get u162ByteSubslotsLlRr => 'U16 — 2 字节子槽，LL|RR';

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
    return ' • $arg1-bit';
  }

  @override
  String get u324ByteSubslotsLlllRrrr => 'U32 — 4 字节子槽，LLLL|RRRR（旧版）';

  @override
  String get u8ByteInterleavedLrlr => 'U8 — 字节交错 LRLR';

  @override
  String get u8ByteInterleavedRecommendedDefault => 'U8 — 字节交错，推荐默认';

  @override
  String get uac2AndEqualizer => 'UAC2 与均衡器';

  @override
  String get uac2IsNotAvailableOnThis => '此平台不支持 UAC2';

  @override
  String get uac2NotAvailableOnThisPlatform => '此平台不支持 UAC2';

  @override
  String get uac2Preferences => 'UAC2 偏好设置';

  @override
  String get uac2PreferencesResetSuccessfully => 'UAC2 偏好设置已重置';

  @override
  String get uiCustomization => '界面自定义';

  @override
  String get ultra => '极致';

  @override
  String get unableToCheckForUpdatesRight => '暂时无法检查更新。';

  @override
  String get unableToLoadPatchNotesRight => '暂时无法加载更新日志';

  @override
  String get unableToOpenAllFilesAccess => '无法打开所有文件访问权限设置';

  @override
  String get unableToOpenBatteryOptimizationSettings => '无法打开电池优化设置';

  @override
  String unavailable(Object featureName) {
    return '$featureName 不可用';
  }

  @override
  String get unavailable2 => '不可用';

  @override
  String underruns(Object arg1) {
    return '$arg1 次欠载';
  }

  @override
  String get undo => '撤销';

  @override
  String get unfavorite => '取消收藏';

  @override
  String get unfavoriteSelected => '取消收藏所选';

  @override
  String get uniqueArtists => '不同艺术家';

  @override
  String get universalCompatibility => '通用兼容性';

  @override
  String get unknown => '未知';

  @override
  String get unknownAlbum => '未知专辑';

  @override
  String get unknownArtist => '未知艺术家';

  @override
  String get unknownBitrate => '码率未知';

  @override
  String get unknownFolder => '未知文件夹';

  @override
  String get unknownLastFmError => '未知的 Last.fm 错误';

  @override
  String get unknownTitle => '未知标题';

  @override
  String get unknownTrack => '未知曲目';

  @override
  String unlocked(Object unlocked, Object arg1) {
    return '已解锁 $unlocked / $arg1';
  }

  @override
  String unlocked3(Object _milestonesUnlocked, Object arg1) {
    return '已解锁 $_milestonesUnlocked / $arg1';
  }

  @override
  String get unmute => '取消静音';

  @override
  String get unreported => '未报告';

  @override
  String get unsavedChanges => '未保存的更改';

  @override
  String get upNext => '即将播放';

  @override
  String upcomingSong(int count) {
    return '$count 首待播歌曲';
  }

  @override
  String get update => '更新';

  @override
  String get updateAvailable => '有可用更新';

  @override
  String get updateAvailableOnThePlayStore => 'Play 商店有可用更新。';

  @override
  String get updateNoticeHidden => '已隐藏更新提示。';

  @override
  String get aNewerFlickBuildOnGithub => 'GitHub 上有更新的 Flick 版本。';

  @override
  String get betaUpdateAvailable => '有可用的 Beta 更新';

  @override
  String get betaUpdateSubtitle => '有可用于测试的预发布版本。';

  @override
  String get downloadBetaUpdate => '下载 Beta 版';

  @override
  String get getBetaUpdate => '从 GitHub 获取 Beta 版本。';

  @override
  String get updateAvailableOnGithub => 'GitHub 上有可用更新。';

  @override
  String get updateChannel => '更新渠道';

  @override
  String get updateChannelStable => '稳定版';

  @override
  String get updateChannelStableSubtitle => '仅提供正式发布的 Flick 版本。';

  @override
  String get updateChannelBeta => '预发布版';

  @override
  String get updateChannelBetaSubtitle => '仅提供用于测试的 Beta 版本。';

  @override
  String get updateChannelBoth => '稳定版和预发布版';

  @override
  String get updateChannelBothSubtitle => '显示两个渠道的更新通知。';

  @override
  String updated(Object arg1) {
    return '更新于 $arg1';
  }

  @override
  String updatedAlbumArtFor(Object arg1) {
    return '已更新“$arg1”的专辑封面。';
  }

  @override
  String updatedAlbumArtFor2(Object arg1) {
    return '已更新“$arg1”的专辑封面。';
  }

  @override
  String get updates => '更新';

  @override
  String get updatesAboutAndSupport => '更新、关于与支持';

  @override
  String get upload => '上传';

  @override
  String uploadFailed(Object arg1) {
    return '上传失败 ($arg1)。';
  }

  @override
  String uploadFailed2(Object e) {
    return '上传失败：$e';
  }

  @override
  String get uploadLogsAsALink => '把日志上传为链接？';

  @override
  String get upnpDlna => 'UPnP / DLNA';

  @override
  String get urbPacket => 'URB 数据包';

  @override
  String get urbTransfer => 'URB 传输';

  @override
  String get urbanEchoes => '城市回声';

  @override
  String get usbAudioClass20Devices =>
      'USB Audio Class 2.0 设备（外接 DAC/AMP）在本地访问，以实现位完美音频播放。不会向外部传输任何 USB 设备信息。';

  @override
  String get usbAudioDevice => 'USB 音频设备';

  @override
  String get usbAudioDevices => 'USB 音频设备';

  @override
  String get usbAudioError => 'USB 音频错误';

  @override
  String get usbAudioUac2 => 'USB 音频（UAC2）';

  @override
  String get usbBufferDelay => 'USB 缓冲区延迟';

  @override
  String usbBufferDelayEstimate(int ms) {
    return '≈ $ms ms';
  }

  @override
  String get usbBufferDelayNote =>
      'Flick USB 缓冲区中排队的估计音频。不包括 Android 处理、USB 传输和 DAC 延迟。';

  @override
  String get usbDacAutoBitPerfectOffers => 'USB DAC 自动位完美提示已重置。';

  @override
  String get usbDacsHeadphonesAndReferenceGear =>
      'USB DAC、耳机与参考级设备，用于测试并提升播放质量。';

  @override
  String get usbDeviceAccess => 'USB 设备访问';

  @override
  String get usbNotConnected => 'USB 未连接';

  @override
  String get usbRouteVolume => 'USB 路由音量';

  @override
  String get usbStorageNotConnected => 'USB 存储未连接';

  @override
  String get usbVolume => 'USB 音量';

  @override
  String get usbVolumeInSettings => '设置中的 USB 音量';

  @override
  String get usbVolumeOnHome => '主屏幕 USB 音量';

  @override
  String get useAFixed48khz16bitOutput => '使用固定的 48kHz/16bit 输出以获得更好的兼容性';

  @override
  String get useAaudioDirectlyLowestLatencyOn =>
      '直接使用 AAudio。在 Android 8.1 及更高版本上延迟最低。';

  @override
  String get useAlbumArtAsBackground => '使用专辑封面作为背景';

  @override
  String get useAutoSource => '使用自动来源';

  @override
  String get useCurrentTime => '使用当前时间';

  @override
  String get useExistingFile => '使用现有文件';

  @override
  String get useExistingFileInTheLyrics =>
      '- 歌词面板里的「使用现有文件」可关联 `.lrc`、`.txt` 或 `.xml` 文件。\n- 若有未打点的行，Flick 会自动补上时间。\n- 保存时优先写在歌曲旁边，否则 Flick 会存一份链接副本。';

  @override
  String get useFilesystemLevelScanningInsteadOf =>
      '改用文件系统级扫描而非 MediaStore，以获得完整的标签准确度';

  @override
  String get useMmSsCcEG => '使用 mm:ss.cc 格式，例如 01:23.45';

  @override
  String get useTheCurrentAudioFileS => '内部保存歌词时，使用当前音频文件的名称';

  @override
  String get useTheDefaultMonochromeTheme => '使用默认的单色主题。';

  @override
  String get useTheHighestFixedOutputRate => '使用可用的最高固定输出采样率和位深';

  @override
  String get useTheLegacyOpenslEsBackend =>
      '使用旧版 OpenSL ES 后端。适用于老旧或有问题设备的排查回退方案。';

  @override
  String get useTheListSongsBrowser => '使用列表歌曲浏览器';

  @override
  String get useTheOrbitalSongsBrowser => '使用 Orbital 歌曲浏览器';

  @override
  String get useTheVerifiedDirectUsbPath =>
      '绕过受支持的软件处理并请求 USB 直通路径，为外接 DAC 保留原始数字信号。';

  @override
  String get userToken => '用户令牌';

  @override
  String get username => '用户名';

  @override
  String using(Object arg1) {
    return '正在使用 $arg1';
  }

  @override
  String using2(Object arg1) {
    return '正在使用 $arg1';
  }

  @override
  String get variableBitrateLowLatency => '可变码率，低延迟';

  @override
  String get variousArtists2 => '多位艺术家';

  @override
  String get velvetNoir => '暗夜天鹅绒';

  @override
  String get vendorId => '厂商 ID';

  @override
  String get verboseDartRustAndCrashLogs => '详细的 Dart、Rust 与崩溃日志';

  @override
  String get verified => '检查结果';

  @override
  String version(Object kAppVersion) {
    return '版本 $kAppVersion';
  }

  @override
  String version2(Object arg1) {
    return '版本 $arg1';
  }

  @override
  String get verticalBarsClassicSpectrumAnalyzer => '垂直柱条——经典频谱分析仪';

  @override
  String get verticalBarsThatAnimateAcrossThe => '在屏幕上动画移动的垂直柱条。';

  @override
  String get verticalPosition => '垂直位置';

  @override
  String get vibrant => '鲜艳';

  @override
  String get viewAsGrid => '网格视图';

  @override
  String get viewAsList => '列表视图';

  @override
  String get viewMetadata => '查看元数据';

  @override
  String get viewOnboarding => '查看新手引导';

  @override
  String get viewQueue => '查看队列';

  @override
  String get visualizer => '可视化';

  @override
  String get visualizerAlbumColorsDescription => '跟随专辑封面颜色；无封面颜色时使用单色';

  @override
  String get visualizerAnimationsOffApp =>
      'Flick 中的动画已关闭。请在“设置 → 界面 → 动画”中开启，让可视化动起来。';

  @override
  String get visualizerAnimationsOffSystem =>
      'Android 辅助功能中已开启“移除动画”。在重新开启动画前，可视化将保持静止。';

  @override
  String get visualizerAnimationsOffTitle => '可视化已暂停';

  @override
  String get visualizerUnavailableBitPerfectTitle => '位完美模式下可视化不可用';

  @override
  String get visualizerUnavailableBitPerfectBody =>
      '位完美模式会在 USB 直通路径上绕过处理，因此没有可分析的处理后音频流。切换到 Flick 高品质引擎即可使用实时可视化。';

  @override
  String get visualizerSwitchToHighQuality => '切换到 Flick 高品质引擎';

  @override
  String get visualizerKeepBitPerfect => '保留位完美';

  @override
  String get visualizerSourceLiveFft => '来源：实时 FFT（Rust）';

  @override
  String get visualizerSourceRustBody => '根据 Flick 高品质引擎的 PCM 流计算，无需麦克风权限。';

  @override
  String get visualizerSourceLiveAndroid => '来源：实时（Android）';

  @override
  String get visualizerSourceUnavailable => '来源：不可用';

  @override
  String get visualizerSourceDsdUnavailable => '来源：DSD 不可用';

  @override
  String get visualizerStandardMicTitle => '需要麦克风权限';

  @override
  String get visualizerStandardMicBody =>
      'Android 可视化器读取标准（just_audio）的输出混音。Flick 不会录制或存储音频。Flick 高品质引擎使用自带的 FFT，不需要此权限。';

  @override
  String get visualizerUnavailableDsdTitle => 'DSD 无法使用可视化';

  @override
  String get visualizerUnavailableDsdBody =>
      '原生 DSD 和 DoP 会直接发送到 DAC，因此没有可分析的 PCM 流。播放 PCM 曲目时可视化会恢复。';

  @override
  String get visualizerPermissionDenied =>
      '麦克风权限被拒绝。没有该权限，Android 可视化无法读取标准（just_audio）输出。';

  @override
  String get visualizerPausedBitPerfect => '位完美模式下可视化已暂停。';

  @override
  String get visualizerPausedDsd => '播放 DSD 时可视化已暂停。';

  @override
  String get visualizerBlocks => '渐隐方块';

  @override
  String get visualizerBlocksDescription => '分段柱状条，带有柔和渐隐的轨迹';

  @override
  String get visualizerColors => '颜色';

  @override
  String get visualizerMonochrome => '单色';

  @override
  String get visualizerMonochromeDescription => '使用白色和灰色，不受专辑封面影响';

  @override
  String get visualizerRainbow => '彩虹';

  @override
  String get visualizerRainbowDescription => '在可视化效果中呈现连续的彩虹色彩';

  @override
  String get visuals => '视觉效果';

  @override
  String get volume => '音量';

  @override
  String get volumeControl => '音量控制';

  @override
  String get volumeDipsWhileNotificationSoundsPlay => '通知音播放时音量降低';

  @override
  String get volumeIsFixedWhileBitPerfect =>
      'Flick 当前无法使用 USB 硬件音量，因此位完美直通时音量固定。请使用设备上的音量键，或关闭位完美并以 PCM 播放来使用软件音量。';

  @override
  String get volumeIsFixedWhileBitPerfect2 =>
      'Flick 当前无法使用 USB 硬件音量，因此位完美直通时音量固定。请使用设备上的音量键，或关闭位完美并以 PCM 播放来使用软件音量。';

  @override
  String get directUsbFormatNotice =>
      '直连 USB DAC 已注册。直连 USB 绕过 Android 混音器和系统音量。此处显示的是请求的音频格式，并非实测的 DAC 输出采样率。';

  @override
  String get usbVolumeSafetyPaused =>
      '无法确认 DAC 音量。点击播放以较低音量重试。如果仍然失败，请重新连接 DAC。';

  @override
  String get usbHardwareVolumeUnavailable =>
      'Flick 当前无法使用 USB 硬件音量。位完美直通时，请使用设备上的音量键。如需软件音量，请关闭位完美并以 PCM 播放。';

  @override
  String usbHardwareVolumeError(String reason) {
    return 'USB 硬件音量：$reason';
  }

  @override
  String wAgo(Object arg1) {
    return '$arg1 周前';
  }

  @override
  String get waitingForBrowserAuthorization => '正在等待浏览器授权…';

  @override
  String get waitingForPlayback => '等待播放';

  @override
  String was(Object arg1) {
    return '原为：$arg1';
  }

  @override
  String get wave => '波形';

  @override
  String get waveform => '波形';

  @override
  String get waveformHeight => '波形高度';

  @override
  String get waveformHeightDescription => '调整波形柱的高度。';

  @override
  String get waveformSeekbar => '波形进度条';

  @override
  String weLlKeepTheBestQuality(int count) {
    return '每组保留质量最好的版本（优先有专辑封面，其次码率最高），并移除 $count 个。磁盘上的文件不会被删除。';
  }

  @override
  String weLlKeepYourCheckedVersion(int kept, int removed) {
    return '将保留你勾选的 $kept 个版本，并从音乐库中移除另外 $removed 个。磁盘上的音频文件不会被删除。';
  }

  @override
  String get webdav => 'WebDAV';

  @override
  String get weekly => '每周';

  @override
  String get welcomeBackLetSStartA => '欢迎回来，来开启连续收听吧。';

  @override
  String get welcomeToFlick => '欢迎使用 Flick！';

  @override
  String get whatItShows => '显示内容';

  @override
  String get whatSNew => '新功能';

  @override
  String get whenBitPerfectOutputIs => '启用位完美输出时，胶囊会显示当前发送给 DAC 的采样率与位深。';

  @override
  String get whenYouPlayOverBluetoothAndroid =>
      '通过 Bluetooth 播放时，Android 会与你的耳机或音箱协商编解码器。';

  @override
  String get whereShouldTheLrcFileBe => '.lrc 文件保存在哪里？';

  @override
  String get whereTheFocalSongSitsVertically => '焦点歌曲的垂直位置';

  @override
  String get whereYourMoneyGoes => '资金去向';

  @override
  String get whisperWorld => '耳语世界';

  @override
  String get whisperedSecrets => '低语的秘密';

  @override
  String get white => '白色';

  @override
  String get wholeAlbum => '整张专辑';

  @override
  String get whyDonate => '为何捐赠';

  @override
  String wide(Object amount) {
    return '$amount% 宽';
  }

  @override
  String get widgets => '小组件';

  @override
  String get width => '宽度';

  @override
  String get wildWeather => '狂野天气';

  @override
  String get willBeRemoved => '将被移除';

  @override
  String get willKeep => '将保留';

  @override
  String get wiredOutput => '有线输出';

  @override
  String word(Object arg1, Object arg2) {
    return '第 $arg1 个词 ·「$arg2」';
  }

  @override
  String word2(Object arg1, Object token) {
    return '第 $arg1 个词 ·「$token」';
  }

  @override
  String get wordSync => '逐词同步';

  @override
  String get wordSyncModeKaraoke => '逐词同步模式（卡拉 OK）';

  @override
  String wordTimelineLine(Object arg1) {
    return '逐词时间轴 · 第 $arg1 行';
  }

  @override
  String get wrapAroundAndQueueBehavior => '循环与队列行为';

  @override
  String get wrapAroundQueue => '队列循环';

  @override
  String get writeADescription => '写点描述';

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
    return '$arg1 年前';
  }

  @override
  String get year => '年份';

  @override
  String get releaseYear => '发行年份';

  @override
  String get yearly => '每年';

  @override
  String get yesterday => '昨天';

  @override
  String get youAlreadyHaveTheLatestFlick => '你已是最新的 Flick 版本';

  @override
  String get youAlreadyHaveTheLatestPlay => '你已是最新的 Play Store 版本';

  @override
  String get youCanAlsoChangeTheCodec =>
      '你也可以在 Android 开发者选项的「蓝牙音频编解码器」中更改编解码器。';

  @override
  String get youCustomizedWhichVersionsToKeep => '你已自定义要保留的版本。不错 — 由你掌控。';

  @override
  String get youHaveUnsavedChangesAreYou => '你有未保存的更改，确定要放弃吗？';

  @override
  String get youHaveUnsavedLyricEditsLeave => '歌词编辑尚未保存。要不保存就离开同步工作室吗？';

  @override
  String get youReOffline => '你已离线';

  @override
  String get youReOfflineSomeOnlineFeatures => '你处于离线状态。部分在线功能可能无法使用。';

  @override
  String get youVeHitTheThresholdKeep => '你已达到目标，继续保持！';

  @override
  String get yourCollectionAtAGlance => '你的收藏一览';

  @override
  String get yourCustomCollections => '你的自定义收藏集';

  @override
  String get yourHeaviestRotationRightNow => '你当下循环最多的曲目';

  @override
  String get yourLatestLibraryScans => '你最近一次的音乐库扫描';

  @override
  String get yourLibrary => '你的音乐库';

  @override
  String get yourLibraryAtAGlance => '你的音乐库一览';

  @override
  String get yourLibraryIsTidyWeLl => '你的音乐库很整洁。下次扫描后若出现新的重复项，我们会通知你。';

  @override
  String get yourListeningHistoryIsStillYours => '你的收听历史仍然属于你。请尝试重新载入。';

  @override
  String get yourListensWillRemainOnListenbrainz =>
      '你的收听记录会保留在 ListenBrainz，但 Flick 将停止提交。';

  @override
  String get yourLogsAreUploadedToDpaste =>
      '日志会上传到 dpaste.com，生成一个 30 天后失效的非公开链接。任何拿到链接的人都能阅读——日志可能包含文件路径与设备信息。';

  @override
  String get yourMonthlyRecapNeedsABit => '本月再多听一些，你的每月回顾才会生成。';

  @override
  String get yourMostReplayedTrack => '你播放最多的曲目';

  @override
  String get yourMusicIsBeingScrobbled => '正在记录你的收听';

  @override
  String get yourMusicIsBeingSubmitted => '正在提交你的收听';

  @override
  String get yourMusicOnRepeat => '你的音乐，循环不息。';

  @override
  String get yourNewAudioEngineIsReady => '新的音频引擎已就绪，重启 Flick 即可生效。';

  @override
  String get yourNextFavoriteIsWaiting => '你的下一首心头好正在等你。';

  @override
  String get yourNextFavoriteNisWaiting => '你的下一首心头好\n正在等你。';

  @override
  String get yourPlaylists => '你的播放列表';

  @override
  String get yourScrobblingHistoryWillRemainOn =>
      '你的收听记录会保留在 Last.fm，但 Flick 将不再发送记录。';

  @override
  String get yourSessionHistory => '你的收听记录';

  @override
  String get yourWeeklyRecapAppearsOnceYou => '本周开始收听，你的每周回顾就会出现。';

  @override
  String get eqPresetUnsupportedSettings => '此预设使用了不支持的数值、滤波器类型或频段数量。';

  @override
  String eqPresetInvalidFilter(String line) {
    return '无效的滤波器行：$line';
  }

  @override
  String eqPresetUnsupportedFilter(String type) {
    return '不支持的滤波器类型：$type';
  }

  @override
  String eqPresetDuplicateFilter(String number) {
    return '滤波器编号重复：$number';
  }

  @override
  String eqPresetMissingGain(String number) {
    return '滤波器 $number 缺少增益值。';
  }

  @override
  String eqPresetValueAdjusted(String field, String value, String adjusted) {
    return '$field：$value 已调整为 $adjusted';
  }

  @override
  String get yourYearlyRecapFillsInAs => '随着你全年持续收听，你的年度回顾会逐渐充实。';

  @override
  String get audioAnalysis => '音频分析';

  @override
  String get audioAnalysisSubtitle => '源文件的只读测量结果。';

  @override
  String get analyzeTrack => '分析曲目';

  @override
  String get analyzeTrackDescription => '从源文件测量电平、响度和频谱。不会更改播放和标签。';

  @override
  String get audioAnalysisAnalyzing => '正在分析…';

  @override
  String get audioAnalysisCancel => '取消';

  @override
  String get audioAnalysisCancelled => '分析已取消。';

  @override
  String get audioAnalysisBusy => '另一首曲目仍在分析中，请稍后再试。';

  @override
  String get audioAnalysisRetry => '重新分析';

  @override
  String get audioAnalysisFailed => '分析失败。文件可能无法读取。';

  @override
  String get audioAnalysisUnsupportedFormat => '源文件分析暂不支持此格式。';

  @override
  String get audioAnalysisUnsupportedMultichannel => '源文件分析仅支持单声道和立体声文件。';

  @override
  String get audioAnalysisUnavailable => '此曲目无法分析。';

  @override
  String get audioAnalysisNoAudioStream => '未找到可解码的音频流。';

  @override
  String get audioAnalysisUnreadable => '无法打开文件。';

  @override
  String get audioAnalysisNoSamples => '文件中没有音频采样。';

  @override
  String get audioAnalysisLocalOnly => '源文件分析仅适用于本地文件。';

  @override
  String get audioAnalysisCueUnsupported => '暂不支持 CUE 曲目。请改为分析源文件。';

  @override
  String get audioAnalysisDocumentProviderUnsupported => '无法分析通过文档提供程序打开的文件。';

  @override
  String get audioAnalysisFileSection => '文件';

  @override
  String get audioAnalysisLevelsSection => '电平';

  @override
  String get audioAnalysisLoudnessSection => '响度';

  @override
  String get audioAnalysisSilenceSection => '静音';

  @override
  String get audioAnalysisReplayGainSection => 'ReplayGain';

  @override
  String get audioAnalysisSpectrogramSection => '频谱图';

  @override
  String get audioAnalysisDuration => '解码时长';

  @override
  String get audioAnalysisFileSize => '文件大小';

  @override
  String get audioAnalysisPeak => '峰值';

  @override
  String get audioAnalysisRms => 'RMS';

  @override
  String get audioAnalysisCrest => '波峰因数';

  @override
  String get audioAnalysisBalance => '平衡';

  @override
  String get audioAnalysisSideMid => '侧 / 中';

  @override
  String get audioAnalysisIntegratedLoudness => '整体响度';

  @override
  String get audioAnalysisLoudnessRange => '响度范围';

  @override
  String get audioAnalysisTruePeak => '真峰值';

  @override
  String get audioAnalysisHeadroom => '真峰值余量';

  @override
  String get audioAnalysisDynamicRange => '动态范围（估计）';

  @override
  String get audioAnalysisSuggestedGain => '建议曲目增益';

  @override
  String audioAnalysisSuggestedGainTarget(String target) {
    return '以 $target LUFS 为目标；仅供参考，不会应用。';
  }

  @override
  String get audioAnalysisClipping => '采样削波检查';

  @override
  String get audioAnalysisClippingNone => '无';

  @override
  String audioAnalysisClippingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个采样达到或超过满量程',
      one: '1 个采样达到或超过满量程',
    );
    return '$_temp0';
  }

  @override
  String get audioAnalysisLeadingSilence => '开头静音';

  @override
  String get audioAnalysisTrailingSilence => '结尾静音';

  @override
  String get audioAnalysisAllSilent => '整首曲目低于静音阈值（−60 dBFS）。';

  @override
  String get audioAnalysisReplayGainTag => '标签增益';

  @override
  String get audioAnalysisReplayGainPeak => '标签峰值';

  @override
  String get audioAnalysisNoTag => '无 ReplayGain 标签';

  @override
  String get audioAnalysisNotApplied => '该标签未应用于这些测量结果。';

  @override
  String get audioAnalysisSpectrogramUnavailable => '音频不足，无法生成频谱图。';

  @override
  String get audioAnalysisSpectrogramCaption => '0 dBFS 至 −120 dBFS · 整首曲目';

  @override
  String get audioAnalysisSourceNote =>
      '测量基于对源文件的独立解码。某些格式包含解码器填充，可能影响时长和静音测量。播放、DSP 和标签均不变。';

  @override
  String get integrationsPrivacyNoteTitle => '这些服务会收到什么';

  @override
  String get integrationsPrivacyNoteSubtitle => '只发送你开启的内容。点按查看详情。';

  @override
  String get integrationsPrivacySheetTitle => '离开此设备的内容';

  @override
  String get integrationsPrivacyIntro => 'Flick 没有账户或云端。数据只会发送到你连接的服务。';

  @override
  String get integrationsLastFmHeading => 'Last.fm';

  @override
  String get integrationsLastFmBody =>
      '当你记录收听时，Flick 会将曲名、艺术家、专辑和播放时间发送到 Last.fm。你的登录密钥会加密保存在此手机上。';

  @override
  String get integrationsListenBrainzHeading => 'ListenBrainz';

  @override
  String get integrationsListenBrainzBody =>
      '当你收听时，Flick 会将相同的收听信息发送到 ListenBrainz。你的令牌会加密保存在此手机上。';

  @override
  String get integrationsAppleMusicHeading => 'Apple Music 目录';

  @override
  String get integrationsAppleMusicBody =>
      '当 Flick 查询封面或元数据时，会将专辑、艺术家和歌曲名称发送到 Apple。不会使用 Apple 账户或密码。';

  @override
  String get integrationsDisconnectHeading => '断开连接后';

  @override
  String get integrationsDisconnectBody =>
      'Flick 会停止发送新数据。过去的收听记录会保留在该服务上，直到你在那里删除。';

  @override
  String get networkPrivacyNoteTitle => '连接方式';

  @override
  String get networkPrivacyNoteSubtitle => '直接连接，登录信息加密保存。点按查看详情。';

  @override
  String get networkPrivacySheetTitle => '你的服务器，你的数据';

  @override
  String get networkPrivacyIntro => 'Flick 直接连接你添加的服务器。数据不会经过 Flick 的服务器。';

  @override
  String get networkCredentialsHeading => '登录';

  @override
  String get networkCredentialsBody => '用户名、密码和访问令牌会加密保存在此手机上，不会以明文保存。';

  @override
  String get networkLibraryHeading => '媒体库';

  @override
  String get networkLibraryBody => '同步会将歌曲信息和封面复制到此手机。音频保留在你的服务器上，并通过网络播放。';

  @override
  String get networkHttpHeading => '明文 HTTP';

  @override
  String get networkHttpBody =>
      '使用 HTTP 时，该网络上的其他人可能读取你的登录信息与收听数据。服务器支持时请使用 HTTPS。仅在你信任的网络上允许 HTTP。';

  @override
  String get networkRemovalHeading => '移除服务器';

  @override
  String get networkRemovalBody => '移除后，此手机上保存的登录信息和已同步歌曲会被删除。服务器上的内容不会改变。';

  @override
  String get networkBackupHeading => '备份与转移';

  @override
  String get networkBackupBody =>
      'Android 备份和手机间转移会跳过已保存的登录信息和 Flick 数据库。在新手机上重新添加服务器即可。音乐仍保留在服务器上。';

  @override
  String get castPrivacyNoteTitle => '接收设备能看到什么';

  @override
  String get castPrivacyNoteSubtitle => '临时的单曲链接，而不是你的密码。点按查看详情。';

  @override
  String get castPrivacySheetTitle => '投屏如何处理访问权限';

  @override
  String get castPrivacyIntro => '投屏会将播放内容从此手机发送到你选择的设备。';

  @override
  String get castLinkHeading => '需要登录的服务器';

  @override
  String get castLinkBody => '接收设备会收到此手机为当前曲目生成的临时链接。它不会收到服务器密码或令牌。';

  @override
  String get castOpenHeading => '开放来源';

  @override
  String get castOpenBody => 'UPnP 曲目会直接从对应来源加载。不会使用你的服务器登录信息。';

  @override
  String get castDownloadHeading => '开始播放前';

  @override
  String get castDownloadBody => '需要登录的服务器上的曲目可能会先完整下载再开始投屏，因为接收设备无法使用服务器登录信息。';

  @override
  String get castStopHeading => '停止';

  @override
  String get castStopBody => '切换曲目、停止投屏或断开连接都会关闭旧链接。';

  @override
  String get discordRichPresence => 'Discord 丰富状态';

  @override
  String get discordRichPresenceSubtitle =>
      '在 Discord 个人资料中显示你正在收听的内容。点按查看更多信息和设置步骤。';

  @override
  String get discordPresenceSheetIntro =>
      '在 Discord 个人资料中显示当前歌曲、艺人、专辑、封面和已播放时间。';

  @override
  String get discordPresenceSetupHeading => '设置';

  @override
  String get discordPresenceSetupBody =>
      '1. 在此设备上安装并登录 Discord Android 应用。\n2. 在 Flick 中播放歌曲。\n3. 开启 Discord Rich Presence。\n4. 打开你的 Discord 个人资料查看。暂停或停止播放后会清除。\n\n如果仍未显示，此版本可能未包含 Discord Social SDK。自定义版本需要 discord_partner_sdk.aar（Social SDK 1.10.18247 或更高版本；最新版本为 2026 年 11 月的 1.11.24259）和 Discord Application ID。';

  @override
  String get discordPresenceHowItWorksHeading => '工作原理';

  @override
  String get discordPresenceHowItWorksBody =>
      '在此设备上安装并登录 Discord Android 应用。播放歌曲后开启此功能。你的 Discord 个人资料会显示歌曲、艺人、专辑、专辑封面和已播放时间。暂停或停止播放后会清除。';

  @override
  String get discordPresencePrivacyHeading => '隐私';

  @override
  String get discordPresenceDocsHeading => 'Discord 官方文档';

  @override
  String get discordPresenceDocsMobileLabel => '移动端 Discord Social SDK';

  @override
  String get discordPresenceDocsPresenceLabel => '无需认证的 Rich Presence';

  @override
  String get discordPresenceDocsReleasesLabel => 'Social SDK 发行说明';

  @override
  String get integrationsDiscordHeading => 'Discord';

  @override
  String get integrationsDiscordBody =>
      '播放时，Flick 会将当前歌曲、艺人、专辑和专辑封面发送到 Discord，并显示实时计时。如果专辑封面只保存在你的设备上，Flick 会在公开的 Apple iTunes Search API 中查找该专辑。开启前不会发送任何内容。';

  @override
  String get showOutlineBorders => '显示轮廓边框';

  @override
  String get showOutlineBordersDescription => '为卡片、栏和控制项绘制边框';

  @override
  String get outlineBordersDisabledGlobally => '请先在界面设置中开启“显示轮廓边框”。';

  @override
  String get networkIntegrations => '网络集成';

  @override
  String get networkIntegrationsBody =>
      '可选集成会将数据直接发送到你启用的服务：Last.fm、ListenBrainz、你的 Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB 服务器、LRCLib 歌词、Discord Rich Presence 和投屏接收端。这些服务会收到功能所需的数据，以及 IP 地址和请求时间等标准技术数据。Flick 不运营接收你的音乐库或收听历史的服务器。';

  @override
  String get otherDevicePermissions => '其他设备权限';

  @override
  String get otherDevicePermissionsBody =>
      '通知和前台服务用于保持播放运行并显示控制项。蓝牙权限用于识别已连接的设备和编解码器。悬浮窗权限用于浮动迷你播放器。麦克风权限仅用于可视化器和可选的 App Router 播放捕获，绝不会用于录制麦克风声音。媒体投影仅用于可选的 App Router 捕获。你可以拒绝可选权限，但部分功能将无法使用。';

  @override
  String get privacyContact => '联系我们';

  @override
  String get privacyContactBody =>
      '如有问题或疑虑，请在 github.com/moss-apps/Flick 上为具体问题和改进建议提交 issue，或在 discussion 中讨论开放式话题。你也可以发送邮件至 moss_apps@proton.me。如需报告安全漏洞，请使用 SECURITY.md 中的私密报告流程。';

  @override
  String get hearingSafetyTitle => '已为保护听力降低音量';

  @override
  String hearingSafetyBodyPercent(int percent) {
    return '为保护你的听力，Flick 已将此设备的音量设为 $percent%。你可以随时调高。';
  }

  @override
  String hearingSafetyBodyPercentDb(int percent, String db) {
    return '为保护你的听力，Flick 已将音量设为 $percent%（$db dB）。你可以随时调高。';
  }

  @override
  String get hearingSafetyGotIt => '知道了';

  @override
  String get usbDacCompatibility => 'USB DAC 兼容性';

  @override
  String get usbDacCompatibilitySubtitle => '查看用户用 Flick 测试过的 DAC';

  @override
  String get usbDacCompatibilityScope =>
      '来自 Discord 和 GitHub 的用户报告。实际结果可能因设备、固件和播放模式而异。未列出的 DAC 也可能正常工作。';

  @override
  String get usbDacCompatibilityReportedWorking => '用户报告可用';

  @override
  String usbDacCompatibilityReportedOn(String devices) {
    return '报告设备：$devices';
  }

  @override
  String usbDacCompatibilityStereoReport(String mode, String device) {
    return '在 $device 上以 $mode 播放立体声';
  }

  @override
  String get usbDacCompatibilityReportDetails =>
      '提交报告时，请注明 DAC 型号、设备型号和 Android 版本、Flick 版本、播放模式（PCM、DoP 或原生 DSD）以及实际结果。';

  @override
  String get usbDacCompatibilityShareResult => '分享你的使用结果';

  @override
  String get usbDacCompatibilityMyDacWorks => '我的 DAC 可以正常工作';

  @override
  String get usbDacCompatibilityMyDacDoesNotWork => '我的 DAC 无法正常工作';

  @override
  String get usbDacCompatibilityGitHubDiscussions => 'GitHub 讨论区';

  @override
  String get usbDacCompatibilityGitHubIssues => 'GitHub 问题追踪';

  @override
  String experimentalDsdTitle(String rate) {
    return '实验性 $rate 播放';
  }

  @override
  String experimentalDsdBody(String rate) {
    return 'Flick 可以解码 $rate 音源，但此分辨率的播放尚未在兼容硬件上验证。';
  }

  @override
  String get experimentalDsdSymptoms => '您可能会听到断音、失真，或完全没有声音。继续前请从低音量开始。';

  @override
  String experimentalDsdOncePerResolution(String rate) {
    return '此警告对 $rate 只显示一次。如果取消，下次播放 $rate 曲目时 Flick 会再次询问。';
  }

  @override
  String get experimentalDsdCancel => '取消';

  @override
  String get experimentalDsdContinue => '仍然播放';

  @override
  String get experimentalDsdBadge => '实验性';

  @override
  String get experimentalDsdSignalPathHint => '此分辨率的播放尚未在硬件上验证。点按查看详情。';

  @override
  String experimentalDsdAutoPlayNotice(String rate) {
    return '$rate 属于实验性功能，尚未在硬件上验证。';
  }

  @override
  String get experimentalDsdDetails => '详情';

  @override
  String get tvListeningTitle => '电视收听';

  @override
  String get tvListeningSubtitle => '实验性 · 通过本地网络接收电视音频，并用有线耳机播放。';

  @override
  String get tvListeningReceiverSection => '接收器';

  @override
  String get tvListeningStatusSection => '状态';

  @override
  String get tvListeningSession => '会话';

  @override
  String get tvListeningHelpSection => '须知';

  @override
  String get tvListeningStart => '开始收听';

  @override
  String get tvListeningStop => '停止收听';

  @override
  String get tvListeningStarting => '正在启动接收器…';

  @override
  String get tvListeningWaiting => '正在等待电视中继';

  @override
  String get tvListeningReceiving => '正在接收电视音频';

  @override
  String get tvListeningStopping => '正在停止…';

  @override
  String get tvListeningStopped => '未在收听';

  @override
  String get tvListeningError => '电视收听因错误而停止';

  @override
  String get tvListeningWiredOutput => '有线输出';

  @override
  String get tvListeningWiredRequired => '开始前请连接有线耳机或 USB DAC。';

  @override
  String get tvListeningNoWiredOutput => '未检测到有线输出';

  @override
  String get tvListeningRelayAddress => '中继地址';

  @override
  String get tvListeningPairingCode => '配对码';

  @override
  String get tvListeningNoAddress => '请先连接 Wi‑Fi';

  @override
  String get tvListeningSecurityTitle => '本地且私密';

  @override
  String get tvListeningSecurityHint =>
      '只有本地网络中的设备可以配对。音频不会被录音，也不会发送到互联网。每次启动时代码都会变化。';

  @override
  String get tvListeningLatencyTitle => '口型同步与音质';

  @override
  String get tvListeningLatencyHint =>
      '为保证播放流畅，音频会经过缓冲，因此与视频的口型同步只是近似值。Android 可能会对输出重新采样；这不是位完美的音乐播放。';

  @override
  String get tvListeningHowItWorks => '如何连接';

  @override
  String get tvListeningHowItWorksBody =>
      '在与电视音频输出相连的电脑或小型 Linux 设备上运行电视中继。在中继中输入地址和配对码，然后即可在收听期间锁定屏幕或切换应用。';

  @override
  String tvListeningStats(int seconds, int buffer, int underruns) {
    return '$seconds 秒 · 缓冲：$buffer 毫秒 · 欠载：$underruns';
  }

  @override
  String tvListeningPeer(String peer) {
    return '中继：$peer';
  }

  @override
  String get tvListeningRefresh => '刷新';

  @override
  String get tvListeningCopy => '复制';

  @override
  String get tvListeningCopied => '已复制';

  @override
  String get tvListeningStartHint => '接收器启动时，Flick 播放会暂停。';

  @override
  String get tvListeningUnsupported => '电视收听需要较新的 Android 版 Flick。';

  @override
  String get tvListeningStartFailed => '无法启动电视收听。请检查有线输出后重试。';

  @override
  String get tvListeningStopAppRouter => '启动电视收听前，请先停止 App Router。';

  @override
  String get appRouterStopTvListening => '启动 App Router 前，请先停止电视收听。';

  @override
  String get audioAnalysisOpenInspector => '打开全屏频谱图';

  @override
  String get spectrogramInspectorTitle => '频谱图检查器';

  @override
  String get spectrogramInspectorSubtitle => '解码后的源文件 · 拖动以查看';

  @override
  String get spectrogramInspectorTime => '时间';

  @override
  String get spectrogramInspectorFrequency => '频率';

  @override
  String get spectrogramInspectorLevel => '电平';

  @override
  String get spectrogramInspectorCursorHint => '在图上拖动以读取时间、频率和电平。';

  @override
  String get spectrogramInspectorWhatShowsTitle => '此图显示的内容';

  @override
  String get spectrogramInspectorWhatShowsBody =>
      '从源文件的独立解码中测得的频率能量。越亮的区域表示该频率和时刻的音量越大。';

  @override
  String get spectrogramInspectorLimitsTitle => '此图无法证明的内容';

  @override
  String get spectrogramInspectorLimitsBody =>
      '高频衰减或截止只能作为线索，不能作为证据。有损编码、重采样、低通母带处理和原始录音本身都可能限制高频。源文件的历史未知，因此这不能证明无损质量，也不能判断文件是否经过升频。';

  @override
  String get spectrogramInspectorMethodTitle => '测量方式';

  @override
  String get spectrogramInspectorMethodBody =>
      'Hann 窗 2048 点 FFT，50% 重叠，划分为 20 Hz 到奈奎斯特频率的 192 个对数频带，最多 1024 个时间列。每个单元格保留该范围内的最强电平，映射为 0 到 −120 dBFS。左右声道分别测量。';

  @override
  String get artworkDoubleTapToggleCd => '切换 CD 播放器';

  @override
  String get artworkDoubleTapToggleCdDescription => '双击专辑封面任意位置。';

  @override
  String get artworkDoubleTapNavigate => '上一首 / 下一首';

  @override
  String get artworkDoubleTapNavigateDescription =>
      '双击左侧或右侧三分之一区域可切换曲目，双击中央可切换 CD 播放器。';

  @override
  String get artworkDoubleTapSeek5 => '快进或快退 5 秒';

  @override
  String get artworkDoubleTapSeek5Description =>
      '双击左侧或右侧三分之一区域，或专辑封面旁的留白处，可快退或快进 5 秒。双击中央可切换 CD 播放器。';

  @override
  String get artworkDoubleTapSeek10 => '快进或快退 10 秒';

  @override
  String get artworkDoubleTapSeek10Description =>
      '双击左侧或右侧三分之一区域，或专辑封面旁的留白处，可快退或快进 10 秒。双击中央可切换 CD 播放器。';

  @override
  String get progressiveSweep => '渐进扫过';

  @override
  String get progressiveSweepDescription => '柔和的高亮随着演唱平滑扫过每个词。';

  @override
  String get smoothWordByWord => '平滑逐词';

  @override
  String get smoothWordByWordDescription => '每个词在演唱时平滑亮起。';

  @override
  String get flickInsights => 'Flick 音频知识';

  @override
  String get flickInsightsSubtitle => '用通俗语言解释音频问题，离线可用。';

  @override
  String get insightsIntro =>
      '用简短、基于证据的说明解答常见音频疑问。所有内容均可离线查看，没有评分，也不会打扰你——只为你的耳朵提供一些参考。';

  @override
  String get insightShortAnswer => '简短回答';

  @override
  String get insightHowItWorks => '原理';

  @override
  String get insightInPractice => '实际使用';

  @override
  String get insightEvidence => '证据与来源';

  @override
  String get insightLosslessTitle => '无损与有损格式';

  @override
  String get insightLosslessShort =>
      '无损文件保留完整音频数据；有损文件会舍弃部分细节以节省空间。对大多数听众来说，制作良好的高质量有损文件很难与无损文件区分。';

  @override
  String get insightLosslessHow =>
      'FLAC 等无损编码能精确保存并还原采样数据。AAC、MP3 和 Opus 等有损编码使用感知编码，去掉被认为较不易察觉的成分；在低码率或某些素材上，它们通常需要更谨慎地设置。';

  @override
  String get insightLosslessPractice =>
      '码率、编码器质量和录音本身往往比格式标签更重要。需要长期归档或作为转码母版时可选无损；受空间或流媒体限制时可选有损。让耳朵来决定，不必预设某种格式总是更好。';

  @override
  String get insightLosslessEvidence =>
      '感知编码建立在心理声学之上，公开发表的盲听测试通常用 ABX 方法检验听众能否分辨两个版本。结果会随听众、样本、编码器和码率而变化，因此不支持给格式排一个绝对的高下。';

  @override
  String get insightHiResTitle => '高解析度音频';

  @override
  String get insightHiResShort =>
      '高解析度（Hi-Res）音频指采样率或位深高于 CD 格式的音频。它可以忠实保存高解析母版，但并不会自动比制作良好的 CD 品质版本更好听。';

  @override
  String get insightHiResHow =>
      '录音中可听见的细节受原始麦克风、混音和母带处理限制，也受传输格式限制。更高的采样率会提高奈奎斯特频率，更大的位深会降低理论噪声底；两者都无法找回最初没有录到或后来被移除的细节。';

  @override
  String get insightHiResPractice =>
      '当你拥有真正的高解析母版，而且输出路径能够传输它时，可以使用 Hi-Res 文件。如果同一作品的不同版本经过了不同的母带处理，比较母带比只凭数字更大就认定更好更可靠。制作精良的 CD 品质录音同样可以令人满意。';

  @override
  String get insightHiResEvidence =>
      '这些术语按采样率和位深定义（通常高于 44.1 kHz 或 16 位）。聆听研究尚未证明它们对所有听众和素材都带来一致的听感优势；听到的差异也可能同样来自不同的母带或音量匹配，而不只是频宽。';

  @override
  String get insightBitPerfectTitle => '位完美播放';

  @override
  String get insightBitPerfectShort =>
      '位完美模式要求音频路径原样传输解码后的源采样，不重采样、不混音、不改变音量。已通过的检查描述的是所配置的路径，并不能证明外部 DAC 实际收到了什么。';

  @override
  String get insightBitPerfectHow =>
      'Flick 的路径检查涵盖当前音频路由、格式与时钟锁定、数据负载健康状况以及传输连续性。Flick 不端到端测量从源文件到线缆输出的同一性，这些检查也不能确认外部 DAC 是否收到数据或模拟输出的情况。';

  @override
  String get insightBitPerfectPractice =>
      '如果你希望路径保持简单、不做处理，例如关闭均衡器并使用兼容的 USB DAC，可以开启位完美模式。如果检查尚未完成或出现回退提示，摘要会如实说明观察到的状态，而不会把每条非位完美路径都当成故障。需要时，DSP 和音量功能仍然有它们的用处。';

  @override
  String get insightBitPerfectEvidence =>
      'USB Audio Class 2.0 等标准定义了传输和时钟行为，诊断信息可以报告配置和音频流健康状况。要确认从文件到外部设备的每一个位，需要在设备端本身进行测量，这并不是 Flick 所声称能够做到的。';

  @override
  String get insightSampleRatesTitle => '采样率';

  @override
  String get insightSampleRatesShort =>
      '更高的采样率可以记录或还原更高的频率，但 44.1 kHz 已经覆盖了人耳通常能听到的范围。更高的数字并不自动意味着文件或设置听起来更好。';

  @override
  String get insightSampleRatesHow =>
      '奈奎斯特–香农采样定理指出，只要采样率高于信号最高频率的两倍，带限信号就可以从采样中还原。在实际设备中，转换器需要在频带顶端使用滤波器；提高到 96 kHz 或 192 kHz 主要是给这些滤波器更多余量，而不是本身增加了可听见的内容。';

  @override
  String get insightSampleRatesPractice =>
      '当播放路径支持时，可以保持源文件的采样率；为了方便，也可以让输出匹配设备支持的采样率。避免在采样率之间来回转换。比较不同采样率时，请先匹配音量，并确认对比的是否其实是不同的母带。';

  @override
  String get insightSampleRatesEvidence =>
      '采样理论已经非常成熟；人耳对高频的敏感度会随年龄下降，也因人而异。受控聆听研究尚未证实更高采样率对普通播放具有普遍可闻的益处；滤波器设计和母带处理往往能解释更多差异。';

  @override
  String get insightBitDepthTitle => '位深';

  @override
  String get insightBitDepthShort =>
      '位深决定每个采样的精度，也决定可用的动态范围。对大多数聆听来说 16 位已经足够，24 位则为录音、混音和安静段落提供更多余量。';

  @override
  String get insightBitDepthHow =>
      '每增加一位，理论动态范围约增加 6 dB。16 位信号的最响与最轻可表示电平之间大约有 96 dB；24 位约为 144 dB，但实际设备的噪声底通常会限制最终能达到的范围。';

  @override
  String get insightBitDepthPractice =>
      '如果你有 24 位源文件，可以保留它们，尤其是动态范围较宽或后续处理可能改变增益的录音。在安静环境下聆听时，房间、耳机和放大器带来的实际噪声通常比文件最后几位更重要；把音量调到舒适程度即可。';

  @override
  String get insightBitDepthEvidence =>
      '量化和抖动是数字音频设计中成熟且清楚的部分，标准格式也精确定义了 16 位和 24 位 PCM。理论数值是固定的；它们之间的听感差异取决于噪声底、增益分配和聆听音量，而不只取决于位深。';

  @override
  String get insightEqTitle => '均衡器与 DSP';

  @override
  String get insightEqShort =>
      '均衡器和其他 DSP 工具可以按你的耳机、房间或喜好调整声音。使用得当时，它们能改善聆听体验；它们是工具，并不代表播放被妥协了。';

  @override
  String get insightEqHow =>
      '参数均衡器按频段调整电平；动态处理随时间改变增益；卷积则加入测量得到的空间或校正响应。每种处理都会以可控的方式改变信号，这在开启处理时是预期之中的。';

  @override
  String get insightEqPractice =>
      '小步调整，先削减宽泛的峰值，再考虑窄带提升，并降低前级增益以防削波。想走未经处理的路径或排查问题时，可以绕过这些处理。最合适的设置，是听起来顺耳并且能保护听力的那个。';

  @override
  String get insightEqEvidence =>
      '滤波器设计、均衡和卷积都是有成熟理论基础、行为可预测的音频工程技术。盲听比较和入耳测量表明，偏好会因听众、换能器和录音而异，并不存在适合所有设备的通用目标曲线。';

  @override
  String get insightBluetoothTitle => '蓝牙编解码器';

  @override
  String get insightBluetoothShort =>
      '蓝牙音频会为了无线传输重新编码并压缩音乐。编码格式、手机与耳机的支持情况、信号环境和具体实现都会影响体验，往往比单一的编码器名称更重要。';

  @override
  String get insightBluetoothHow =>
      '蓝牙传输的是压缩码流，通常还会把链路同步到固定采样率。SBC、AAC、aptX 和 LDAC 等有损编码在码率和算法上有所不同；连接质量不佳时，可能会发生重新编码、断音，或退回到较低的模式。';

  @override
  String get insightBluetoothPractice =>
      '确认手机和耳机双方实际支持什么，让设备保持较近距离，并把编码器选择看作多个因素之一。稳定连接配合实现良好的编码器，往往比在弱信号下勉强使用高码率模式更可靠。蓝牙音频经过压缩，因此不具备有线意义上的位完美。';

  @override
  String get insightBluetoothEvidence =>
      '编码器规范描述的是码率和编码行为，并不等于完整的听感结果。盲听测试和实际测量表明，表现取决于具体实现和使用条件；蓝牙技术联盟和编码器文档定义了格式，但并没有确立普遍的音质排名。';

  @override
  String get insightDacsTitle => 'DAC 与放大器';

  @override
  String get insightDacsShort =>
      'DAC 把数字采样转换为模拟信号，放大器则为耳机提供所需的驱动功率。价格并不能可靠地反映可闻表现；让输出特性与耳机匹配更重要。';

  @override
  String get insightDacsHow =>
      'DAC 在噪声、失真、时钟和输出滤波上各有差异；放大器则在功率、输出阻抗、噪声和增益上不同。搭配高灵敏度耳机时，过高的噪声或输出阻抗可能影响频响或带来嘶声；搭配较难驱动的耳机时，功率不足可能限制动态和余量。';

  @override
  String get insightDacsPractice =>
      '为你的耳机选择足够且干净的功率，把增益和音量控制在合理范围，并在对比设备时仔细匹配音量。透明可靠的前端通常是很好的基础。看可靠的规格或测量结果，而不是只凭价格或外观判断。';

  @override
  String get insightDacsEvidence =>
      '输出阻抗、失真和电平的音频工程标准与测量方法都已很成熟。盲听测试经常发现，性能合格且音量匹配的设备之间很难区分；仍存在的差异取决于换能器、输出条件及它们的相互作用，而不是价格。';

  @override
  String get insightDsdTitle => 'DSD 与 PCM';

  @override
  String get insightDsdShort =>
      'DSD 和 PCM 是表示数字音频的两种方式。两者都不能保证听起来更好；录音、母带处理和播放链路比格式标签更重要。';

  @override
  String get insightDsdHow =>
      'PCM 以固定采样率和位深保存测量得到的采样值。DSD 使用极高采样率的 1 位 sigma-delta 调制，并把量化噪声推向超声波频段。DSD64 的基础采样率低于许多 PCM 发行格式，更高的 DSD 速率则增加带宽和数据量。';

  @override
  String get insightDsdPractice =>
      'Flick 可以把原生 DSD 直接传给受支持的 USB DAC，或在设备支持时使用 DoP（PCM 封装 DSD）；某些路径需要转换为 PCM。选择你的设备能够稳定处理的路径，也不要仅凭格式就认定同一母版的 DSD 版本会与 PCM 听起来不同。';

  @override
  String get insightDsdEvidence =>
      '这些格式及其噪声整形行为都有明确的数学描述。比较时必须考虑母带、转换和滤波器；并非所有 DAC 都原生支持 DSD，DSD 转 PCM 是常见的兼容步骤，而不是缺陷。';

  @override
  String get insightLoudnessTitle => '响度偏差';

  @override
  String get insightLoudnessShort =>
      '在两个录音其他方面相近时，更响的那个通常一开始会显得更好听。匹配响度是让比较更公平、同时保护听力的最简单方法。';

  @override
  String get insightLoudnessHow =>
      '人耳对不同频率和不同声压级的敏感度并不相同，而且耳朵的响应会随响度变化。很小的电平差异可能被感知为细节更清晰或低频更足，这就是为什么没有对齐音量的比较往往偏向更响的一方。';

  @override
  String get insightLoudnessPractice =>
      '比较格式、设备或均衡设置之前，先用耳朵或测量工具匹配响度，并快速切换对比。如果对日常聆听有帮助，可以使用回放增益或响度归一化，但要知道它改变的是增益，并不会改变音频路径的处理状态。整体音量保持舒适即可。';

  @override
  String get insightLoudnessEvidence =>
      '响度测量与归一化在 ITU-R BS.1770 和 EBU R128 中有标准定义，描述了如何测量感知响度和节目响度。聆听研究一再表明，电平差异会影响偏好，因此匹配音量的盲听比较是音频评估的标准做法。';

  @override
  String get listeningLab => '聆听实验室';

  @override
  String get labSubtitle => '用设备上的音乐做受控的聆听小实验，并阅读中立的说明。';

  @override
  String get labIntro =>
      '从曲库中选择一首歌，仔细听辨一处受控的差异。Flick 会以相同的输出采样率准备两个版本，在相同的采样位置切换，并让比较保持中立。';

  @override
  String get labFileA => '版本 A';

  @override
  String get labFileB => '版本 B';

  @override
  String get labStartSeconds => '开始时间（秒）';

  @override
  String get labLength => '片段长度';

  @override
  String labSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get labPrepare => '准备对比';

  @override
  String get labPreparing => '正在解码并匹配响度…';

  @override
  String get labStartTest => '开始 ABX 测试';

  @override
  String get labReadyTitle => '对比已准备好';

  @override
  String get labReadyDetail =>
      '两个版本以相同的采样率解码，并使用相同的播放路径。较响的版本会被降低音量以匹配较轻的版本，不会提升音量。';

  @override
  String get labChangeFiles => '更换文件';

  @override
  String labTrialLabel(int trial, int total) {
    return '第 $trial 轮，共 $total 轮';
  }

  @override
  String get labTestHint => '随时在 A、B 和 X 之间自由切换。每一轮 X 都会随机对应 A 或 B。';

  @override
  String get labListenHint => '回答前可以随意重播这段音频。';

  @override
  String get labButtonA => 'A';

  @override
  String get labButtonB => 'B';

  @override
  String get labButtonX => 'X';

  @override
  String get labReplay => '重播片段';

  @override
  String get labAnswerPrompt => 'X 是哪一个版本？';

  @override
  String get labXWasA => 'X 是 A';

  @override
  String get labXWasB => 'X 是 B';

  @override
  String get labNextTrial => '下一轮';

  @override
  String get labTrialAnswered => '答案已记录。全部十轮结束后会显示结果。';

  @override
  String labResultIdentified(int identified, int total) {
    return '你在 $total 个样本中识别出了 $identified 个。';
  }

  @override
  String get labResultStrong =>
      '在这组条件下，这是你能够听出差异的有力证据。它只描述这段音频和当前设置，并不代表你一般的听力水平。';

  @override
  String get labResultMixed => '这提示你有时可能注意到了差异，但十轮测试的证据有限。你可以重复测试或换一段音频。';

  @override
  String get labResultNoStrong => '这并不能有力地证明你在这组条件下能区分这两个版本。选择你更喜欢的那一个就好。';

  @override
  String get labResultNote => '这是一次教育性演示，不是听力测试。不会保存分数。';

  @override
  String get labTryAnother => '再试一组对比';

  @override
  String get labDone => '完成';

  @override
  String get labErrorAudioBusy => '开始聆听实验室前，请先停止投屏或其他音频共享。';

  @override
  String get labErrorUnsupported => '聆听实验室暂不支持此文件。请选择标准的无损或有损文件。';

  @override
  String get labErrorPrepare => '无法准备这组对比。请检查文件和片段长度后重试。';

  @override
  String get labErrorPlayback => '无法开始播放这组对比。';

  @override
  String get labErrorAnswer => '无法保存该答案，请重试。';

  @override
  String get labModeSong => '用一首歌做实验';

  @override
  String get labModeVersions => '比较两个版本';

  @override
  String get labSong => '歌曲';

  @override
  String get labChooseSong => '选择歌曲';

  @override
  String get labChangeSong => '更换歌曲';

  @override
  String get labPickSongTitle => '从曲库中选择';

  @override
  String get labSongSearchHint => '搜索歌曲、艺术家或专辑';

  @override
  String get labSongSearchEmpty => '没有匹配的歌曲';

  @override
  String get labLibraryEmpty => '曲库中还没有歌曲。';

  @override
  String get labSongUnavailableNetwork => '聆听实验室无法离线使用网络歌曲。';

  @override
  String get labSongUnavailableDsd => '聆听实验室暂不支持 DSD 文件。';

  @override
  String get labSongUnavailableWavPack => '聆听实验室暂不支持 WavPack 文件。';

  @override
  String get labSongUnavailableMissing => '这首歌没有可打开的本地文件。';

  @override
  String get labExperiment => '实验';

  @override
  String get labExperimentLossy => '有损压缩';

  @override
  String get labExperimentLossyDesc => '用 Opus 编码其中一个版本，再与原版比较。';

  @override
  String get labExperimentSampleRate => '采样率';

  @override
  String get labExperimentSampleRateDesc => '将其中一个版本重采样到较低的采样率，再转换回输出采样率。';

  @override
  String get labExperimentBitDepth => '位深';

  @override
  String get labExperimentBitDepthDesc => '用抖动将其中一个版本降到较少的位数。';

  @override
  String get labExperimentEq => '轻微低频提升';

  @override
  String get labExperimentEqDesc => '将原版与一个细微的低频提升版本进行比较。';

  @override
  String get labExperimentLoudness => '响度偏差';

  @override
  String get labExperimentLoudnessDesc => '让其中一个版本更轻，留意自己更喜欢哪一个。';

  @override
  String get labExperimentUnavailable => '此歌曲不可用';

  @override
  String get labUnavailableLossy => '此实验需要无损源文件。';

  @override
  String get labUnavailableSampleRate => '这首歌没有已知的更高采样率可供降低。';

  @override
  String get labUnavailableBitDepth => '这首歌没有已知的位深可供降低。';

  @override
  String get labBitrate => '比特率';

  @override
  String get labSampleRateSetting => '目标采样率';

  @override
  String get labBitDepthSetting => '目标位深';

  @override
  String get labEqSetting => '提升量';

  @override
  String get labLoudnessSetting => '电平差';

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
    return '$bits 位';
  }

  @override
  String labDb(int db) {
    return '$db dB';
  }

  @override
  String get labStartPosition => '开始位置';

  @override
  String get labPreview => '试听';

  @override
  String get labPreviewA => '播放 A';

  @override
  String get labPreviewB => '播放 B';

  @override
  String get labPreviewStop => '停止试听';

  @override
  String get labStartPreference => '开始偏好试听';

  @override
  String get labPreferenceHint => '按自己的意愿多次试听 A 和 B，然后选择更喜欢的一个。没有正确答案。';

  @override
  String get labPreferA => '更喜欢 A';

  @override
  String get labPreferB => '更喜欢 B';

  @override
  String labPreferenceResult(String choice) {
    return '你更喜欢 $choice。';
  }

  @override
  String labPreferenceReveal(int db) {
    return '保持中立地说：A 是原版，B 被降低了 $db dB。更响的声音一开始往往更好听，这就是为何匹配响度很重要。';
  }

  @override
  String get labWhatCompared => '比较了什么';

  @override
  String get labOriginal => 'A — 原版';

  @override
  String get labTransformed => 'B — 对比版本';

  @override
  String labLoudnessMatched(String lufs) {
    return '两个版本已匹配到相同的响度（约 $lufs LUFS）。';
  }

  @override
  String labLoudnessBiasInfo(int db) {
    return '此实验没有匹配响度；B 被故意降低了 $db dB。';
  }

  @override
  String get labOpenInsight => '阅读相关见解';

  @override
  String get labErrorParameter => '当前输出采样率下无法使用此设置。请换一个值后重试。';

  @override
  String get labErrorNetwork => '聆听实验室无法离线使用网络歌曲。';

  @override
  String get labErrorFile => '无法打开这首歌的本地文件。';

  @override
  String get labUseLibrary => '从曲库中选择';

  @override
  String get labPickFileFromDevice => '从设备中选择文件';

  @override
  String get labSuggestedVersions => '曲库中可能的其他版本';

  @override
  String get labExperimentWithSong => '在聆听实验室中做实验';

  @override
  String get automaticDiscovery => '自动发现';

  @override
  String get findMusicAutomatically => '自动查找音乐';

  @override
  String get chooseMusicFolders => '选择文件夹';

  @override
  String get automaticDiscoverySubtitle => '查找 Android 已索引的音频，无需选择文件夹';

  @override
  String get automaticDiscoveryEnabledSubtitle => '持续查找 Android 已索引的音频，无需选择文件夹';

  @override
  String get excludeSystemAudioFolders => '跳过系统音频文件夹';

  @override
  String get excludeSystemAudioFoldersSubtitle => '忽略铃声、通知、闹钟和语音录音';

  @override
  String get excludedFolders => '排除的文件夹';

  @override
  String get excludedFoldersSubtitle => '自动发现时跳过的文件夹';

  @override
  String get excludedFolderPathUnavailable => '无法解析文件夹路径。请尝试其他文件夹。';

  @override
  String get scanIssueAutomaticPermission =>
      'Flick 需要访问音频文件才能自动查找音乐。请允许音频访问后重试。';

  @override
  String get batterySaver => '省电模式';

  @override
  String get batterySaverDescription => '减少动态效果和视觉特效以节省电量。音频播放和输出质量保持不变。';

  @override
  String get batterySaverActiveStatus => '省电模式已开启';

  @override
  String get batterySaverInactiveStatus => '省电模式已关闭';

  @override
  String get batterySaverSystemOn => 'Android 省电模式已开启';

  @override
  String get batterySaverSystemOff => 'Android 省电模式已关闭';

  @override
  String get batterySaverFollowSystem => '跟随系统设置';

  @override
  String get batterySaverFollowSystemDescription => '当 Android 省电模式开启时自动开启';

  @override
  String get batterySaverAlwaysOn => '始终开启';

  @override
  String get batterySaverAlwaysOnDescription => 'Flick 打开时始终使用精简特效';

  @override
  String get batterySaverOff => '关闭';

  @override
  String get batterySaverOffDescription => '保留所有视觉特效和动画';

  @override
  String get visualizerDisabledByBatterySaver => '省电模式开启时，音频可视化已关闭。';

  @override
  String get japaneseDraftDescription => '日语。翻译草稿待母语使用者审核。';

  @override
  String get networkSyncQueued => '已排队';

  @override
  String get networkSyncRunning => '正在同步';

  @override
  String get networkSyncSuccess => '已同步';

  @override
  String get networkSyncPartial => '部分同步';

  @override
  String get networkSyncCancelled => '已取消';

  @override
  String get networkSyncFailed => '同步失败';

  @override
  String get networkSyncDetails => '同步详情';

  @override
  String get networkSyncSyncAll => '同步所有服务器';

  @override
  String get networkSyncFailureAuth => '登录失败，请检查凭据。';

  @override
  String get networkSyncFailurePermissionDenied => '服务器拒绝了访问。';

  @override
  String get networkSyncFailureUnreachable => '无法连接服务器。';

  @override
  String get networkSyncFailureTimeout => '服务器响应超时。';

  @override
  String get networkSyncFailureRateLimited => '服务器繁忙，请稍后重试。';

  @override
  String get networkSyncFailureServerError => '服务器报告错误。';

  @override
  String get networkSyncFailureInvalidResponse => '服务器返回了意外的响应。';

  @override
  String get networkSyncFailureIncomplete => '扫描不完整，已保留现有歌曲。';

  @override
  String get networkSyncFailureStorage => '无法保存同步数据。';

  @override
  String get networkSyncFailureConfigurationChanged => '同步期间服务器设置已更改，请重新运行。';

  @override
  String get networkSyncFailureInterrupted => '同步已中断，可以继续。';

  @override
  String get networkSyncFailureEmptyLibrary => '服务器未返回歌曲，请再次同步以确认。';

  @override
  String get networkSyncFailureUnknown => '同步失败。';

  @override
  String get networkSyncStageConnecting => '正在连接';

  @override
  String get networkSyncStageAuthenticating => '正在登录';

  @override
  String get networkSyncStageDiscovering => '正在发现';

  @override
  String get networkSyncStageFetchingTracks => '正在获取曲目';

  @override
  String get networkSyncStageFetchingPlaylists => '正在获取播放列表';

  @override
  String get networkSyncStageReconciling => '正在更新媒体库';

  @override
  String get networkSyncStageFinalizing => '正在完成';

  @override
  String networkSyncProgressCount(int done, int total) {
    return '已完成 $done / $total';
  }

  @override
  String networkSyncSongsCount(int count) {
    return '$count 首歌曲';
  }

  @override
  String networkSyncItemsProcessed(int count) {
    return '已处理 $count 项';
  }

  @override
  String get networkSyncModeAutomatic => '自动同步';

  @override
  String get networkSyncModeFull => '完全同步';

  @override
  String get networkSyncModeIncremental => '增量同步';

  @override
  String get networkSyncModePlaylistsOnly => '仅播放列表';

  @override
  String get networkSyncLastAttempt => '上次尝试';

  @override
  String get networkSyncServerLabel => '服务器';

  @override
  String get networkSyncMode => '模式';

  @override
  String get networkSyncStage => '阶段';

  @override
  String get networkServerOnline => '在线';

  @override
  String get networkServerUnreachable => '无法连接';

  @override
  String get networkServerNeedsAttention => '需要处理';

  @override
  String get networkConnectionDiagnostics => '连接诊断';

  @override
  String get networkDiagnosticsEndpoint => '服务器地址';

  @override
  String get networkDiagnosticsConnecting => '可访问服务器';

  @override
  String get networkDiagnosticsAuthenticating => '登录';

  @override
  String get networkDiagnosticsLibraryAccess => '媒体库访问';

  @override
  String get networkDiagnosticsLastChecked => '上次检查';

  @override
  String get networkDiagnosticsNote => '检查直接从本机执行。登录信息保存在安全存储中，绝不会在此显示。';

  @override
  String get networkCachedAudio => '已缓存音频';

  @override
  String get networkPermanentDownloads => '永久下载';

  @override
  String get networkNoOfflineDownloads => '未下载以供离线使用';

  @override
  String get networkSyncSettings => '同步设置';

  @override
  String get networkCheckConnections => '检查连接';

  @override
  String get networkChooseServerType => '选择服务器类型';

  @override
  String get networkChooseServerTypeSubtitle => '选择访问音乐服务器的方式。接下来会测试连接并设置同步。';

  @override
  String get networkScanLocalNetwork => '扫描本地网络';

  @override
  String get networkNoServersFound => '未发现服务器';

  @override
  String get networkNoServersFoundSubtitle => '请重试或手动设置服务器。';

  @override
  String get networkScanHint => '请确保手机和服务器连接到同一 Wi-Fi 网络。';

  @override
  String get networkManualSetup => '手动设置';

  @override
  String get networkSaveAndSync => '保存并同步';

  @override
  String get networkServerRemovalFailed => '无法删除服务器，请重试。';

  @override
  String get networkDiscoveryTapToContinue => '点按发现的服务器以进行设置。';

  @override
  String get networkSmbHost => '主机';

  @override
  String get networkSmbPort => '端口';

  @override
  String get networkSmbShare => '共享';

  @override
  String get networkSmbFolder => '文件夹（可选）';

  @override
  String get networkSmbHostHint => '192.168.1.20 或 nas.local';

  @override
  String get networkSmbShareHint => '音乐';

  @override
  String get networkSmbFolderHint => '音乐/专辑';

  @override
  String get networkCheckConnectionsSubtitle => '重新检查连通性、登录和音乐库访问权限。';

  @override
  String get networkBrowseLibrary => '浏览音乐库';

  @override
  String get networkBrowseEmpty => '尚未同步任何歌曲';

  @override
  String get networkSongsLabel => '歌曲';

  @override
  String get networkSmbBrowse => '浏览共享和文件夹';

  @override
  String get networkSmbBrowseSubtitle => '选择要同步的共享和文件夹';

  @override
  String get networkSmbChooserTitle => '选择文件夹';

  @override
  String get networkSmbChooseShare => '选择共享';

  @override
  String get networkSmbUseFolder => '使用此文件夹';

  @override
  String get networkSmbNoFolders => '此处没有子文件夹';

  @override
  String get networkSmbParentFolder => '向上一级';

  @override
  String get networkSmbBrowseFailed => '无法加载此文件夹。';

  @override
  String get networkSmbNoShares => '未找到共享';

  @override
  String get unknownGenre => '未知流派';

  @override
  String get librarySource => '来源';

  @override
  String get librarySourceAllMusic => '所有音乐';

  @override
  String get librarySourceOnDevice => '本设备上';

  @override
  String get librarySourceServers => '服务器';

  @override
  String get librarySourceBrowseServer => '浏览服务器';

  @override
  String get librarySourceManageSources => '管理网络来源';

  @override
  String get genreBrowserTitle => '流派';

  @override
  String get networkBrowseSyncedLibrary => '已同步曲库';

  @override
  String get networkBrowseOnServer => '服务器上';

  @override
  String get networkBrowseChooseSync => '选择要同步的内容';

  @override
  String get networkBrowseScopeTitle => '选择要同步的内容';

  @override
  String get networkBrowseScopeEntire => '整个服务器';

  @override
  String get networkBrowseScopeSelected => '选定的曲库和文件夹';

  @override
  String get networkBrowseScopeHint => '取消选择的音乐将在下次成功同步后隐藏。你的编辑和播放列表会保留。';

  @override
  String get networkBrowseSaveScope => '保存并同步';

  @override
  String get networkBrowseLoadMore => '加载更多';

  @override
  String get networkBrowseUnsupported => '此服务器不支持远程浏览。';

  @override
  String get networkBrowseOpenFailed => '无法从服务器加载此文件夹。';

  @override
  String get networkBrowseSyncNow => '立即同步';

  @override
  String networkBrowseSelectedRoots(Object count) {
    return '已选择 $count 项';
  }

  @override
  String get networkStorage => '网络存储';

  @override
  String get offlineDownloadsSection => '离线下载';

  @override
  String get downloadedMusic => '已下载音乐';

  @override
  String get downloadLocation => '下载位置';

  @override
  String get availableSpace => '可用空间';

  @override
  String get manageDownloads => '管理下载';

  @override
  String get streamingCache => '流媒体缓存';

  @override
  String get cacheUsage => '缓存占用';

  @override
  String get cacheLimit => '缓存上限';

  @override
  String get clearCache => '清除缓存';

  @override
  String get clearCacheConfirmTitle => '清除流媒体缓存？';

  @override
  String get clearCacheConfirmBody => '临时的缓存音频将被删除，永久离线下载会保留。';

  @override
  String get clearedCache => '流媒体缓存已清除';

  @override
  String get networkPreferences => '网络偏好设置';

  @override
  String get downloadWifiOnly => '仅通过 Wi-Fi 下载';

  @override
  String get downloadWifiOnlySubtitle => '仅在连接 Wi-Fi 或以太网时下载离线音乐。';

  @override
  String get prefetchWifiOnly => '仅通过 Wi-Fi 预取';

  @override
  String get prefetchWifiOnlySubtitle => '仅在连接 Wi-Fi 或以太网时准备接下来的曲目。';

  @override
  String get storageByServer => '按服务器统计存储';

  @override
  String get downloadForOffline => '下载以供离线使用';

  @override
  String get removeDownload => '移除下载';

  @override
  String get removeDownloadConfirmTitle => '移除已保存的副本？';

  @override
  String get removeDownloadConfirmBody => '已保存的原始文件将从此设备删除。';

  @override
  String get downloadQueued => '已加入离线下载队列';

  @override
  String get downloadRemoved => '已移除离线下载';

  @override
  String get downloadQueue => '下载队列';

  @override
  String get waitingForWifi => '等待 Wi-Fi';

  @override
  String get waitingForStorage => '等待存储空间';

  @override
  String get waitingForSdCard => '等待 SD 卡';

  @override
  String get failedDownloads => '失败的下载';

  @override
  String get clearQueue => '清除队列';

  @override
  String get offlineAvailable => '可离线使用';

  @override
  String get offlineUpdateAvailable => '有可用更新';

  @override
  String get offlineServerCopyMissing => '服务器副本已不存在';

  @override
  String get offlineStorageUnavailable => 'SD 卡不可用';

  @override
  String get downloadAlbumForOffline => '下载专辑以供离线使用';

  @override
  String get downloadPlaylistForOffline => '下载播放列表以供离线使用';

  @override
  String get removeAlbumDownloads => '移除专辑下载';

  @override
  String get removePlaylistDownloads => '移除播放列表下载';

  @override
  String get downloadInProgress => '正在下载离线副本';

  @override
  String get librarySourceDownloaded => '已下载';

  @override
  String get internalStorage => '内部存储';

  @override
  String get sdCardStorage => 'SD 卡';

  @override
  String get upnpResourceUnavailable => 'UPnP 资源不可用';

  @override
  String get saveLocalCopy => '保存本地副本';

  @override
  String get reloadFromServer => '从服务器重新加载';

  @override
  String get reloadedPlaylistFromServer => '已从服务器重新加载播放列表。';

  @override
  String get couldNotReloadPlaylist => '无法重新加载播放列表。';

  @override
  String get playlistSavedLocally => '已将本地副本保存到你的播放列表。';

  @override
  String get playlistChangedReorder => '服务器上的播放列表已更改。新的排序未保存。';

  @override
  String get playlistChangedRemove => '服务器上的播放列表已更改。歌曲未被移除。';

  @override
  String get couldNotReorderPlaylist => '无法重新排序播放列表。';

  @override
  String get couldNotRemoveSong => '无法移除歌曲。';

  @override
  String get couldNotDeletePlaylist => '无法删除播放列表。';

  @override
  String get downloadCompleteTitle => '下载完成';

  @override
  String downloadCompleteBody(String title) {
    return '$title 可离线使用';
  }

  @override
  String get downloadsCompleteTitle => '下载已完成';

  @override
  String downloadsCompleteBody(int count) {
    return '$count 首曲目可离线使用';
  }

  @override
  String get downloadsFinishedTitle => '下载已结束';

  @override
  String downloadsFinishedBody(int completed, int failed) {
    return '$completed 首已完成，$failed 首失败';
  }

  @override
  String get restoreFolderAccess => '恢复文件夹访问权限';

  @override
  String scanMetadataProgress(int processed, int total) {
    return '元数据 $processed/$total 个文件';
  }

  @override
  String scanCueTracksFound(int count) {
    return '$count 首 CUE 曲目';
  }

  @override
  String get networkAutoSync => '自动同步';

  @override
  String get networkAutoSyncSubtitle => '按计划在后台刷新此服务器的媒体库。';

  @override
  String get networkAutoSyncRequiresSync => '启用自动同步前，请先运行一次媒体库同步。';

  @override
  String get networkAutoSyncFrequency => '频率';

  @override
  String networkAutoSyncEveryHours(int hours) {
    return '每 $hours 小时';
  }

  @override
  String get networkAutoSyncWifiOnly => '仅限 Wi-Fi 或以太网';

  @override
  String get networkAutoSyncWifiOnlySubtitle => '跳过移动数据、VPN 和未知连接。';

  @override
  String get networkAutoSyncChargingOnly => '仅在充电时';

  @override
  String get networkAutoSyncChargingOnlySubtitle => '等待手机开始充电。';

  @override
  String get networkAutoSyncLastSuccess => '上次成功的媒体库同步';

  @override
  String get networkAutoSyncNextEligible => '下次符合条件的同步';

  @override
  String get networkAutoSyncWaiting => '等待中';

  @override
  String get networkAutoSyncWaitingOffline => '等待网络连接';

  @override
  String get networkAutoSyncWaitingWifi => '等待 Wi-Fi 或以太网';

  @override
  String get networkAutoSyncWaitingCharging => '等待充电';

  @override
  String get networkAutoSyncWaitingSuspended => '自动同步已暂停';

  @override
  String get networkAutoSyncWaitingPendingScope => '等待你检查已选的同步范围';

  @override
  String get networkAutoSyncWaitingNotDue => '等待下一个间隔';

  @override
  String get networkAutoSyncPausedAuth => '因登录失败而暂停。请更新凭据，然后恢复。';

  @override
  String get networkAutoSyncPausedEmpty => '因服务器返回空媒体库而暂停。请检查服务器，然后恢复。';

  @override
  String get networkAutoSyncResume => '恢复自动同步';

  @override
  String get networkAutoSyncAndroidNote =>
      '当手机处于 Doze 模式、电量低或 Flick 被强行停止时，Android 可能会延迟后台同步。成功的计划同步不会发出通知。';

  @override
  String get networkAutoSyncSaveFailed => '无法保存自动同步设置。';

  @override
  String get networkSyncTriggerManual => '手动';

  @override
  String get networkSyncTriggerScheduled => '计划';

  @override
  String get networkSyncTriggerRetry => '重试';

  @override
  String get networkSyncTriggerSyncAll => '全部同步';

  @override
  String get networkSyncTriggerScopeChange => '范围更改';

  @override
  String get networkSyncReconciliationAuthoritative => '完整清单';

  @override
  String get networkSyncReconciliationDelta => '已更改的项目';

  @override
  String get networkSyncReconciliationUnchanged => '没有曲目更改';

  @override
  String get networkSyncHistory => '同步历史';

  @override
  String get networkSyncHistorySubtitle => '最近的手动和计划运行';

  @override
  String get networkSyncHistoryEmpty => '尚未记录同步运行';

  @override
  String get networkSyncHistoryViewAll => '查看全部';

  @override
  String get networkSyncHistoryClear => '清除历史';

  @override
  String get networkSyncHistoryClearConfirm => '移除此服务器的所有同步历史？当前媒体库和下载会保留。';

  @override
  String get networkSyncHistoryCleared => '同步历史已清除';

  @override
  String get networkSyncHistoryCounters => '更改';

  @override
  String networkSyncHistoryChanges(int added, int updated, int removed) {
    return '新增 $added · 更新 $updated · 移除 $removed';
  }

  @override
  String networkSyncHistoryRetries(int count) {
    return '重试 $count 次';
  }

  @override
  String get networkSyncHistoryDuration => '时长';

  @override
  String networkSyncHistoryDurationValue(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get networkSyncHistoryCommitted => '媒体库已更新';

  @override
  String get networkSyncHistoryNotCommitted => '媒体库未更改';

  @override
  String networkSyncHistoryRunTitle(int generation) {
    return '同步运行 #$generation';
  }

  @override
  String get networkSyncHistoryRequestedMode => '请求的模式';

  @override
  String get networkSyncHistoryEffectiveMode => '实际应用的模式';

  @override
  String get networkSyncHistoryReconciliation => '核对';

  @override
  String get networkSyncHistoryProtocol => '协议';

  @override
  String get networkSyncHistoryTrigger => '触发方式';

  @override
  String get networkSyncHistoryFinishedAt => '完成时间';

  @override
  String get networkSyncActionUpdateCredentials => '更新凭据';

  @override
  String get networkSyncActionTestConnection => '测试连接';

  @override
  String get networkSyncActionCheckAccess => '检查服务器访问权限';

  @override
  String get networkSyncActionRunDiagnostics => '运行诊断';

  @override
  String get networkSyncActionManageStorage => '管理存储';

  @override
  String get networkSyncActionRetrySync => '重试同步';

  @override
  String get networkSyncActionReviewLibrary => '检查媒体库';

  @override
  String get networkSyncCredentialsUpdatedMessage =>
      '凭据已更新。立即重试同步，或在自动同步已暂停时恢复它。';

  @override
  String get networkStorageReserveNote =>
      'Flick 会在下载卷上保留 512 MiB 可用空间，以免播放和系统更新失败。';

  @override
  String get networkStorageCacheNote => '清除临时缓存可释放空间，并保留永久离线下载。';

  @override
  String networkStorageUnavailableFiles(int count) {
    return '有 $count 个已下载文件因存储卷离线而不可用。';
  }

  @override
  String get networkStorageSourceMissingHint => '服务器上已没有这些曲目。请检查并移除过期的下载。';

  @override
  String get networkStorageUpdateAvailableHint => '服务器上有较新的副本。刷新下载即可更新。';

  @override
  String get networkStorageRefreshDownloads => '刷新可用更新';

  @override
  String get networkStorageNoVolume => '下载存储不可用。请连接 SD 卡或选择其他位置。';

  @override
  String get networkStorageWaitingJobs => '部分下载正在等待存储或 Wi-Fi。';

  @override
  String get networkStorageChangeLocationNote => '更改位置仅影响新下载；现有下载会保留在原处。';

  @override
  String get networkStorageFlaggedDownloads => '需要处理的下载';

  @override
  String offlineDownloadedOfTotal(int downloaded, int total) {
    return '已下载 $downloaded/$total';
  }

  @override
  String get matchSource => '匹配源格式';

  @override
  String get matchSourceFormatDescription => '如果 DAC 支持，则保留歌曲自身的采样率和位深';

  @override
  String get usbDacChooseOutputTitle => '已连接 USB DAC';

  @override
  String usbDacChooseOutputMessage(String device) {
    return '要通过 $device 以何种方式播放？';
  }

  @override
  String get usbDacAndroidShared => 'Android 音频（共享混音器）';

  @override
  String get usbDacAndroidSharedSubtitle => '使用 Android 的 USB 音频路径和系统音量。';

  @override
  String get usbDacDirectDsp => '带 DSP 的直连 USB';

  @override
  String get usbDacDirectDspSubtitle =>
      'Flick 直接控制 DAC，提供 EQ、DSP 和软件音量。位完美已关闭。';

  @override
  String get usbDacDirectBitPerfect => '直连 USB 位完美';

  @override
  String get usbDacDirectBitPerfectSubtitle => '绕过 Android 混音和 DSP，获得最纯净的路径。';

  @override
  String get usbDacDirectVolumeOnly => '直连 USB — 仅音量';

  @override
  String get usbDacDirectVolumeOnlySubtitle =>
      '在支持时保持源采样率，绕过 Android 混音和音效，并启用音量调节。位完美已关闭。';

  @override
  String get disabledInVolumeOnlyUsbDac => '仅在音量模式下禁用（保持源采样率）';

  @override
  String get enableSoftwareVolume => '启用软件音量';

  @override
  String get enableSoftwareVolumeTitle => '使用软件音量？';

  @override
  String get enableSoftwareVolumeMessage =>
      '仅音量模式会关闭位完美并应用软件衰减，从而改变音频采样。当 DAC 支持时，Flick 会保持源采样率。';

  @override
  String get sourceFormat => '源格式';

  @override
  String get requestedOutputFormat => '请求格式';

  @override
  String get negotiatedUsbFormat => '协商后的 USB 格式';

  @override
  String get usbOutputFormatStrategy => '输出格式策略';

  @override
  String get resamplingActiveLabel => '正在重采样';

  @override
  String get resamplingInactiveLabel => '未重采样';

  @override
  String get dspProcessingActive => 'DSP 处理已启用';

  @override
  String get bitPerfectProcessingBypassed => '位完美路径 · 已绕过 DSP';

  @override
  String usbDacOutputModeApplied(String mode, String device) {
    return '已为 $device 启用 $mode。';
  }

  @override
  String usbDacOutputModeFailed(String mode, String device) {
    return '无法将 $device 切换为 $mode。请检查 USB 诊断。';
  }

  @override
  String get buildFlavorCanary => 'nightly — 测试版';

  @override
  String get canaryUpdateAvailable => 'nightly 更新可用';

  @override
  String get canaryUpdateSubtitle => '有新的 nightly 测试版本可供试用。';

  @override
  String get downloadCanaryUpdate => '下载 nightly 版本';

  @override
  String get getCanaryUpdate => '从 GitHub 获取最新 nightly 版本。';

  @override
  String get flickChecksCanaryChannelFor =>
      '在线时，Flick 会检查 GitHub 上的 nightly 版本';

  @override
  String get canaryUpdateDownloading => '正在下载 nightly 更新…';

  @override
  String canaryUpdateDownloadingPercent(int percent) {
    return '正在下载 nightly 更新… $percent%';
  }

  @override
  String get canaryUpdateVerifying => '正在验证 nightly 更新…';

  @override
  String get canaryUpdateVerificationFailed => '无法验证下载的更新。';

  @override
  String get canaryUpdatePermissionRequired =>
      '允许 Flick Nightly 安装应用，然后返回 Flick 继续。';

  @override
  String get canaryUpdateAllowInstalls => '允许安装';

  @override
  String get canaryUpdateInstalling => '请在系统安装程序中确认更新。';

  @override
  String get canaryUpdateFailed => '无法安装 nightly 更新。';

  @override
  String get canaryUpdateCanceled => 'nightly 更新已取消。';

  @override
  String get canaryUpdateInstalled => 'nightly 更新已安装。';

  @override
  String get reduceVolumeOnStartup => '启动时降低音量';

  @override
  String get reduceVolumeOnStartupSubtitle =>
      '当 Flick 在已连接耳机的情况下打开时，将播放音量降低到安全水平。新连接始终会降低音量。';

  @override
  String get scrobbleToLastFm => '记录到 Last.fm';

  @override
  String get scrobbleToLastFmSubtitle => '仅在已连接且此选项开启时发送播放记录。关闭后会丢弃未发送的记录。';

  @override
  String get scrobbleToListenBrainz => '记录到 ListenBrainz';

  @override
  String get scrobbleToListenBrainzSubtitle =>
      '仅在已连接且此选项开启时发送收听记录。关闭后会丢弃未发送的记录。';

  @override
  String get scrobblingPaused => '记录已暂停';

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
  String get couldNotEmbedArtwork => '无法将封面嵌入音频文件。';

  @override
  String couldNotEmbedArtworkWithReason(String error) {
    return '无法嵌入封面：$error';
  }

  @override
  String get couldNotRestoreOriginalAudioFile => '无法恢复原始音频文件。文件可能已损坏。';

  @override
  String get couldNotVerifyEmbeddedArtwork => '无法验证嵌入的封面；已恢复原始文件。';

  @override
  String get fileChangedWhileEmbeddingArtwork => '嵌入封面时音频文件发生了更改。请重试。';

  @override
  String get onlyLocalSongsCanEmbedArtwork => '只能为本地歌曲嵌入封面。';

  @override
  String get onlyFlacAndMp3SupportArtworkEmbedding =>
      '目前仅支持为 FLAC 和 MP3 文件嵌入封面。';

  @override
  String get embedInAudioFile => '嵌入音频文件';

  @override
  String get embedArtworkOnlySong => '嵌入仅影响这首歌曲。';

  @override
  String get embedArtworkOnlineUnavailable =>
      '无法嵌入在线封面。请选择你拥有或获准使用的本地 JPEG 或 PNG 图片。';

  @override
  String get embedArtworkConfirmTitle => '要在此文件中嵌入封面吗？';

  @override
  String get embedArtworkConfirmBody =>
      'Flick 将替换此音频文件中嵌入的正面封面。其他标签、图片和音频数据会保留。如果写入失败，将恢复原始文件。';

  @override
  String get embedArtworkRightsConfirmation => '我拥有此图片或已获准使用它。';

  @override
  String get embedArtworkConfirmButton => '嵌入';

  @override
  String embeddedArtworkFor(String title) {
    return '$title 已嵌入封面';
  }

  @override
  String get gridColumns => '网格列数';

  @override
  String get gridColumnsAutomaticHint => '适应屏幕宽度';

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
  String get songViewGrid => '歌曲视图：网格';

  @override
  String get useTheGridSongsBrowser => '使用网格歌曲浏览器';
}
