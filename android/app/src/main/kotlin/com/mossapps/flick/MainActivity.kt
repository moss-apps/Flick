package com.mossapps.flick

// Audio capability mapping:
//   Kotlin "usbDac"      → Rust AudioCapability::UsbDac      / BackendType::UsbDirect
//   Kotlin "hiResInternal" → Rust AudioCapability::HiResInternal / BackendType::DapNative or MixerBitPerfect
//   Kotlin "standard"    → Rust AudioCapability::Standard     / BackendType::ResampledFallback
//
// Route type mapping:
//   Kotlin "usb"       → USB DAC/AMP (direct or Android-managed)
//   Kotlin "internal"  → Built-in audio (could be DAP internal DAC or phone)
//   Kotlin "wired"     → Wired headphones/line out
//   Kotlin "bluetooth" → Bluetooth audio
//   Kotlin "dock"      → Dock audio
//   Kotlin "unknown"   → Unidentified route
//
// DAP brand detection happens in Rust (audio/device.rs DAP_REGISTRY) and Dart
// (android_audio_device_service.dart isLikelyDap). Kotlin does NOT detect DAP brands.

import android.Manifest
import com.mossapps.flick.widgets.WidgetLaunchInbox
import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.app.KeyguardManager
import android.app.PendingIntent
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.BroadcastReceiver
import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.media.AudioDeviceInfo
import android.media.AudioDeviceCallback
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.media.projection.MediaProjectionManager
import android.database.ContentObserver
import android.database.Cursor
import android.os.Handler
import android.os.Looper
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import androidx.mediarouter.media.MediaRouter
import android.provider.OpenableColumns
import android.provider.Settings
import android.util.Log
import android.view.KeyEvent
import android.os.PowerManager
import android.os.SystemClock
import android.os.storage.StorageManager
import android.os.storage.StorageVolume
import androidx.documentfile.provider.DocumentFile
import com.mossapps.flick.audiofx.JustAudioProcessingController
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.InputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.roundToInt
import kotlin.math.min

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.mossapps.flick/storage"
    private val INTEGRATION_CHANNEL = "com.mossapps.flick/integration"
    private val UAC2_CHANNEL = "com.mossapps.flick/uac2"
    private val AUDIO_DEVICE_CHANNEL = "com.mossapps.flick/audio_device"
    private val EQUALIZER_CHANNEL = "com.mossapps.flick/equalizer"
    private val WIDGET_CHANNEL = "com.mossapps.flick/widget"
    private val DISCORD_PRESENCE_CHANNEL = "com.mossapps.flick/discord_presence"
    private val OVERLAY_CHANNEL = "com.mossapps.flick/overlay"
    private val BLUETOOTH_CHANNEL = "com.mossapps.flick/bluetooth"
    private val BLUETOOTH_EVENT_CHANNEL = "com.mossapps.flick/bluetooth_events"
    private val CAST_CHANNEL = "com.mossapps.flick/cast"
    private val CAST_EVENT_CHANNEL = "com.mossapps.flick/cast_events"
    private val DLNA_ROUTE_CHANNEL = "com.mossapps.flick/dlna_route"
    private val DIAGNOSTICS_CHANNEL = "com.mossapps.flick/diagnostics"
    private val LYRICS_ROMANIZATION_CHANNEL =
        "com.mossapps.flick/lyrics_romanization"
    private val LOCKER_PACKAGE = "com.mossapps.locker"
    private val LOCKER_RETURN_URI = "locker://return?source=flick"
    // private val CONVERTER_CHANNEL = "com.mossapps.flick/converter"
    private val REQUEST_OPEN_DOCUMENT_TREE = 1001
    private val REQUEST_OPEN_DOCUMENT = 1003
    private val REQUEST_CREATE_DOCUMENT = 1004
    private val REQUEST_OVERLAY_PERMISSION = 1005
    private val REQUEST_APP_ROUTER_CAPTURE = 1006
    private var pendingAppRouterResult: MethodChannel.Result? = null
    private var appRouterConsentPending = false
    private var pendingAppRouterUid = -1
    private var pendingAppRouterHardwareVolume = 0.40

    private var pendingDocumentTreeResult: MethodChannel.Result? = null
    private var pendingOpenDocumentResult: MethodChannel.Result? = null
    private var pendingCreateDocumentResult: MethodChannel.Result? = null
    private class Uac2PermissionRequest(val deviceName: String, val id: Int) {
        val results = mutableListOf<MethodChannel.Result>()
        val callbacks = mutableListOf<(Boolean) -> Unit>()
    }
    private var pendingUac2Permission: Uac2PermissionRequest? = null
    private var pendingOverlayPermissionResult: MethodChannel.Result? = null
    private var usbPermissionReceiver: BroadcastReceiver? = null
    private var usbHotplugReceiver: BroadcastReceiver? = null
    private val attemptedUsbPermissionDeviceNames = mutableSetOf<String>()
    private val usbAttachedAtElapsedMs = mutableMapOf<String, Long>()
    private val usbPermissionPromptHandler = Handler(Looper.getMainLooper())
    private var pendingUsbPermissionPromptRunnable: Runnable? = null
    private var uac2DeviceCache: List<Map<String, Any?>>? = null
    private var uac2Channel: MethodChannel? = null
    private var playerChannel: MethodChannel? = null
    private var audioDeviceChannel: MethodChannel? = null
    private val activeDirectUsbDeviceName: String?
        get() = if (directUsbReleasePending) null else directUsbConnection?.deviceName
    private var exclusiveDacModeEnabled = false
    private var directUsbPlaybackActive = false
    private var killIsochronousUsbOnQuit = true
    private var isActivityResumed = false
    private var isFlutterUiDisplayed = false
    private var directUsbFocusGain: Int? = null
    private var directUsbAudioFocusRequest: AudioFocusRequest? = null
    private val directUsbAudioFocusChangeListener =
        AudioManager.OnAudioFocusChangeListener { focusChange ->
            Log.i("UAC2", "Direct USB audio focus changed: $focusChange")
        }
    private var cachedMusicVolumeBeforeMute: Int? = null
    private val justAudioProcessingController = JustAudioProcessingController()
    private var integrationChannel: MethodChannel? = null
    private var pendingExternalPlaybackPayload: Map<String, Any?>? = null
    private var volumeContentObserver: ContentObserver? = null
    private var mediaStoreContentObserver: ContentObserver? = null
    private var mediaFilesContentObserver: ContentObserver? = null
    private var storageStateReceiver: BroadcastReceiver? = null
    private var mediaStoreEventSink: EventChannel.EventSink? = null
    private val volumeObserverHandler = Handler(Looper.getMainLooper())
    private var volumeObserverDebounceRunnable: Runnable? = null
    private var suppressVolumeObserver = false
    private var suppressVolumeObserverRunnable: Runnable? = null
    private var lastObservedVolume: Int = -1
    private var lastObservedMuted: Boolean? = null
    /** Direct USB + UAC2 hardware volume: last native snapshot (not STREAM_MUSIC). */
    private var lastObservedHardwareVolume: Double = Double.NaN
    /** Matches nativeGetRustDirectUsbHardwareMute: -1 unknown, 0/1; Int.MIN_VALUE = unset. */
    private var lastObservedHardwareMute: Int = Int.MIN_VALUE
    private val priorityAnchorService by lazy { PriorityAnchorService(applicationContext) }
    private var audioDeviceCallback: AudioDeviceCallback? = null
    // private var audioConverter: AudioConverter? = null
    // Coroutine scope for background tasks
    private val mainScope = CoroutineScope(Dispatchers.Main)
    private val metadataCancelFlags = ConcurrentHashMap<String, AtomicBoolean>()
    private val pagedAudioScanManager by lazy { PagedAudioScanManager(applicationContext) }
    private val japaneseTokenizerLock = Any()
    @Volatile
    private var japaneseTokenizer: com.atilika.kuromoji.ipadic.Tokenizer? = null
    private val chineseTransliteratorLock = Any()
    @Volatile
    private var chineseTransliterator: android.icu.text.Transliterator? = null
    private var widgetChannel: MethodChannel? = null
    private val widgetLaunchInbox = WidgetLaunchInbox()
    private val HOME_WIDGET_LAUNCH_ACTION = "com.mossapps.flick.WIDGET_LAUNCH"
    private var a2dpProxy: BluetoothA2dp? = null
    private var developerMode: Boolean = false
    private var bluetoothEventSink: EventChannel.EventSink? = null
    private var aclReceiver: BroadcastReceiver? = null
    private var castController: CastController? = null
    private var castEventSink: EventChannel.EventSink? = null
    private var dlnaRouteProvider: DlnaRouteProvider? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleExternalPlaybackIntent(intent)
        handleUsbAttachIntent(intent)
        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "activity create")
        registerBluetoothAclReceiver()
        registerAudioDeviceCallback()
    }

    override fun onResume() {
        super.onResume()
        isActivityResumed = true
        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "activity resumed")
    }

    override fun onPause() {
        isActivityResumed = false
        cancelPendingUsbPermissionPrompt()
        super.onPause()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            maybeRequestPermissionForConnectedUsbAudioDevices(reason = "window focused")
        } else {
            cancelPendingUsbPermissionPrompt()
        }
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        isFlutterUiDisplayed = true
        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "Flutter UI displayed")
    }

    override fun onFlutterUiNoLongerDisplayed() {
        isFlutterUiDisplayed = false
        cancelPendingUsbPermissionPrompt()
        super.onFlutterUiNoLongerDisplayed()
    }

    override fun onNewIntent(intent: Intent) {
        // Widget launches already go through dispatchWidgetIntent.
        val flutterIntent = if (intent.action == HOME_WIDGET_LAUNCH_ACTION) {
            Intent(intent).apply { data = null }
        } else intent
        super.onNewIntent(flutterIntent)
        setIntent(intent)
        dispatchWidgetIntent(intent)
        handleExternalPlaybackIntent(intent)
        handleUsbAttachIntent(intent)
        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "new intent")
    }

    override fun provideFlutterEngine(context: android.content.Context): FlutterEngine? {
        return FlickEngine.ensure(context)
    }

    private fun japaneseReadings(texts: List<String>): List<String> {
        // Atilika's Tokenizer is not documented as thread-safe, so keep both
        // lazy initialization and tokenization under the same lock.
        return synchronized(japaneseTokenizerLock) {
            val tokenizer = japaneseTokenizer
                ?: com.atilika.kuromoji.ipadic.Tokenizer().also {
                    japaneseTokenizer = it
                }
            texts.map { text ->
                tokenizer.tokenize(text).joinToString("") { token ->
                    val reading = token.reading
                    when {
                        reading.isNullOrBlank() || reading == "*" -> token.surface
                        token.surface == "は" && reading == "ハ" -> "ワ"
                        token.surface == "へ" && reading == "ヘ" -> "エ"
                        token.surface == "を" && reading == "ヲ" -> "オ"
                        else -> reading
                    }
                }
            }
        }
    }

    private fun chineseReadings(texts: List<String>): List<String> {
        // Android's ICU transliterator provides context-aware Mandarin Pinyin,
        // including common polyphonic readings, without a bundled dictionary.
        return synchronized(chineseTransliteratorLock) {
            val transliterator = chineseTransliterator
                ?: android.icu.text.Transliterator.getInstance("Han-Latin").also {
                    chineseTransliterator = it
                }
            texts.map { transliterator.transliterate(it) }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        NetworkSyncBackground.attachUi(this, flutterEngine)
        if (BuildConfig.FLAVOR == "canary") {
            CanaryUpdateBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        }
        DiscordPresenceBridge.attach(this)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DISCORD_PRESENCE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> DiscordPresenceBridge.initialize(
                    this,
                    BuildConfig.DISCORD_APPLICATION_ID,
                    result,
                )
                "update" -> {
                    val title = call.argument<String>("title") ?: ""
                    val subtitle = call.argument<String>("subtitle") ?: ""
                    val largeImageUrl = call.argument<String>("largeImageUrl")
                    val smallImageUrl = call.argument<String>("smallImageUrl")
                    val startMillis =
                        call.argument<Number>("startMillis")?.toLong() ?: 0L
                    result.success(
                        DiscordPresenceBridge.update(
                            title,
                            subtitle,
                            largeImageUrl,
                            smallImageUrl,
                            startMillis,
                        ),
                    )
                }
                "clear" -> result.success(DiscordPresenceBridge.clear())
                "shutdown" -> {
                    DiscordPresenceBridge.shutdown()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LYRICS_ROMANIZATION_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "romanizeJapanese", "romanizeChinese" -> {
                    val rawTexts = call.argument<List<*>>("texts")
                    val texts = rawTexts?.mapNotNull { it as? String }
                    if (texts == null || texts.size != rawTexts?.size) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "texts must be a list of strings",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    mainScope.launch {
                        try {
                            val readings = withContext(Dispatchers.Default) {
                                if (call.method == "romanizeJapanese") {
                                    japaneseReadings(texts)
                                } else {
                                    chineseReadings(texts)
                                }
                            }
                            result.success(readings)
                        } catch (error: CancellationException) {
                            throw error
                        } catch (error: Throwable) {
                            result.error(
                                "LYRICS_ROMANIZATION_FAILED",
                                error.message ?: "Lyrics romanization failed",
                                null,
                            )
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "openDocumentTree" -> {
                    pendingDocumentTreeResult = result
                    openDocumentTree()
                }
                "openDocument" -> {
                    @Suppress("UNCHECKED_CAST")
                    val mimeTypes = (call.argument<List<String>>("mimeTypes") ?: listOf(
                        "audio/x-mpegurl",
                        "application/vnd.apple.mpegurl",
                        "application/x-mpegurl",
                        "audio/mpegurl",
                        "text/plain"
                    )) as List<String>
                    if (pendingOpenDocumentResult != null) {
                        result.error(
                            "OPERATION_IN_PROGRESS",
                            "Another document picker request is already in progress",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    pendingOpenDocumentResult = result
                    openDocument(mimeTypes)
                }
                "createDocument" -> {
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "audio/x-mpegurl"
                    if (fileName != null && fileName.isNotBlank()) {
                        pendingCreateDocumentResult = result
                        createDocument(fileName, mimeType)
                    } else {
                        result.error("INVALID_ARGUMENT", "fileName is required", null)
                    }
                }
                "takePersistableUriPermission" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        val success = takePersistableUriPermission(uri)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "releasePersistableUriPermission" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        releasePersistableUriPermission(uri)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "getPersistedUriPermissions" -> {
                    val uris = getPersistedUriPermissions()
                    result.success(uris)
                }
                "saveImageToGallery" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "flick_recap.png"
                    val albumName = call.argument<String>("albumName") ?: "Flick"
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_ARGUMENT", "bytes are required", null)
                    } else {
                        val imageBytes = bytes
                        mainScope.launch {
                            try {
                                val savedUri = withContext(Dispatchers.IO) {
                                    saveImageToGallery(imageBytes, fileName, albumName)
                                }
                                result.success(savedUri)
                            } catch (e: SecurityException) {
                                result.error(
                                    "STORAGE_PERMISSION_REQUIRED",
                                    "Storage permission is required to save images on this Android version.",
                                    null
                                )
                            } catch (e: Exception) {
                                result.error("SAVE_IMAGE_ERROR", "Failed to save image: ${e.message}", null)
                            }
                        }
                    }
                }
                "listAudioFiles" -> {
                    val uri = call.argument<String>("uri")
                    val filterNonMusicFilesAndFolders =
                        call.argument<Boolean>("filterNonMusicFilesAndFolders") ?: true
                    if (uri != null) {
                        // Launch in background to avoid blocking UI
                        mainScope.launch {
                            try {
                                val files = withContext(Dispatchers.IO) {
                                    fastScanAudioFiles(uri, filterNonMusicFilesAndFolders)
                                }
                                result.success(files)
                            } catch (e: Exception) {
                                result.error("SCAN_ERROR", "Failed to scan folder: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "listPlaylistFiles" -> {
                    val uri = call.argument<String>("uri")
                    val filterNonMusicFilesAndFolders =
                        call.argument<Boolean>("filterNonMusicFilesAndFolders") ?: true
                    if (uri != null) {
                        mainScope.launch {
                            try {
                                val files = withContext(Dispatchers.IO) {
                                    scanPlaylistFiles(uri, filterNonMusicFilesAndFolders)
                                }
                                result.success(files)
                            } catch (e: Exception) {
                                result.error("SCAN_ERROR", "Failed to scan folder: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "fetchAudioMetadata" -> {
                    val uris = call.argument<List<String>>("uris")
                    val technicalOnly = call.argument<Boolean>("technicalOnly") ?: false
                    val maxWorkers = call.argument<Int>("maxWorkers") ?: 1
                    val requestId = call.argument<String>("requestId")
                    if (uris != null) {
                        mainScope.launch {
                            try {
                                val metadata = withContext(Dispatchers.IO) {
                                    extractMetadataForFiles(
                                        uris,
                                        technicalOnly,
                                        maxWorkers,
                                        requestId,
                                    )
                                }
                                result.success(metadata)
                            } catch (e: Exception) {
                                result.error("METADATA_ERROR", "Failed to fetch metadata: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URIs list is required", null)
                    }
                }
                "cancelAudioMetadata" -> {
                    val requestId = call.argument<String>("requestId")
                    if (requestId != null) {
                        metadataCancelFlags[requestId]?.set(true)
                    }
                    result.success(null)
                }
                "getScanDeviceProfile" -> {
                    val activityManager =
                        getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
                    result.success(
                        mapOf(
                            "lowRam" to (activityManager?.isLowRamDevice ?: false),
                            "memoryClassMb" to (activityManager?.memoryClass ?: 0),
                            "sdkInt" to Build.VERSION.SDK_INT,
                        )
                    )
                }
                "getContentUriFingerprint" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            try {
                                val fingerprint = withContext(Dispatchers.IO) {
                                    queryContentUriFingerprint(uri)
                                }
                                result.success(fingerprint)
                            } catch (e: Exception) {
                                result.success(null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "fetchEmbeddedArtwork" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            try {
                                val artwork = withContext(Dispatchers.IO) {
                                    extractEmbeddedArtwork(uri)
                                }
                                result.success(artwork)
                            } catch (e: Exception) {
                                result.error("ARTWORK_ERROR", "Failed to fetch embedded artwork: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "readSiblingArtwork" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            try {
                                val artwork = withContext(Dispatchers.IO) {
                                    readSiblingArtwork(uri)
                                }
                                result.success(artwork)
                            } catch (e: Exception) {
                                result.error("ARTWORK_ERROR", "Failed to read sibling artwork: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "readSiblingLyrics" -> {
                    val audioUri = call.argument<String>("audioUri")
                    if (audioUri != null) {
                        mainScope.launch {
                            try {
                                val lyrics = withContext(Dispatchers.IO) {
                                    readSiblingLyrics(audioUri)
                                }
                                result.success(lyrics)
                            } catch (e: Exception) {
                                result.error("LYRICS_READ_ERROR", "Failed to read lyrics: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "audioUri is required", null)
                    }
                }
                "readEmbeddedLyrics" -> {
                    val audioUri = call.argument<String>("audioUri")
                    if (audioUri != null) {
                        mainScope.launch {
                            try {
                                val lyrics = withContext(Dispatchers.IO) {
                                    readEmbeddedLyrics(audioUri)
                                }
                                result.success(lyrics)
                            } catch (e: Exception) {
                                result.error("LYRICS_EMBEDDED_ERROR", "Failed to read embedded lyrics: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "audioUri is required", null)
                    }
                }
                "getDocumentDisplayName" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        val displayName = getDocumentDisplayName(uri)
                        result.success(displayName)
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "resolveTreeUriToPath" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        result.success(resolveTreeUriToPath(uri))
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "resolveStorageInfo" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        result.success(resolveStorageInfo(uri))
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "probePlaybackSource" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            result.success(
                                withContext(Dispatchers.IO) { probePlaybackSource(uri) }
                            )
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "resolveMediaStoreAudioUri" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        mainScope.launch {
                            result.success(
                                withContext(Dispatchers.IO) { resolveMediaStoreAudioUri(path) }
                            )
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "Path is required", null)
                    }
                }
                "resolveSafDocumentUri" -> {
                    val folderUri = call.argument<String>("folderUri")
                    val relativeFolderPath = call.argument<String>("relativeFolderPath")
                    val fileName = call.argument<String>("fileName")
                    if (folderUri != null && relativeFolderPath != null && fileName != null) {
                        mainScope.launch {
                            result.success(
                                withContext(Dispatchers.IO) {
                                    resolveSafDocumentUri(
                                        folderUri,
                                        relativeFolderPath,
                                        fileName,
                                    )
                                }
                            )
                        }
                    } else {
                        result.error(
                            "INVALID_ARGUMENT",
                            "folderUri, relativeFolderPath and fileName are required",
                            null,
                        )
                    }
                }
                "getAndroidSdkInt" -> {
                    result.success(Build.VERSION.SDK_INT)
                }
                "hasAllFilesAccess" -> {
                    result.success(hasAllFilesAccess())
                }
                "isAllFilesAccessSupported" -> {
                    result.success(isAllFilesAccessSupported())
                }
                "requestAllFilesAccess" -> {
                    result.success(openAllFilesAccessSettings())
                }
                "isIgnoringBatteryOptimizations" -> {
                    result.success(isIgnoringBatteryOptimizations())
                }
                "requestIgnoreBatteryOptimizations" -> {
                    result.success(requestIgnoreBatteryOptimizations())
                }
                "readTextDocument" -> {
                    val uri = call.argument<String>("uri")
                    android.util.Log.d("MainActivity", "[MethodChannel] readTextDocument called with URI: $uri")
                    if (uri != null) {
                        mainScope.launch {
                            try {
                                val text = withContext(Dispatchers.IO) {
                                    readTextDocument(uri)
                                }
                                android.util.Log.d("MainActivity", "[MethodChannel] readTextDocument success, length: ${text.length}")
                                result.success(text)
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "[MethodChannel] readTextDocument error: ${e.message}", e)
                                result.error("READ_TEXT_ERROR", "Failed to read document: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "writeTextDocument" -> {
                    val uri = call.argument<String>("uri")
                    val content = call.argument<String>("content")
                    android.util.Log.d("MainActivity", "[MethodChannel] writeTextDocument called with URI: $uri, content length: ${content?.length}")
                    if (uri != null && content != null) {
                        mainScope.launch {
                            try {
                                val success = withContext(Dispatchers.IO) {
                                    writeTextDocument(uri, content)
                                }
                                android.util.Log.d("MainActivity", "[MethodChannel] writeTextDocument result: $success")
                                result.success(success)
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "[MethodChannel] writeTextDocument error: ${e.message}", e)
                                result.error("WRITE_TEXT_ERROR", "Failed to write document: ${e.message}", null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI and content are required", null)
                    }
                }
                "deleteDocument" -> {
                    val folderTreeUri = call.argument<String>("folderTreeUri")
                    val filePath = call.argument<String>("filePath")
                    if (folderTreeUri != null && filePath != null) {
                        mainScope.launch {
                            try {
                                val success = withContext(Dispatchers.IO) {
                                    deleteDocumentViaSaf(folderTreeUri, filePath)
                                }
                                result.success(success)
                            } catch (e: Exception) {
                                Log.w("MainActivity", "[MethodChannel] deleteDocument error: ${e.message}", e)
                                result.success(false)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "folderTreeUri and filePath are required", null)
                    }
                }
                "removeFromMediaStore" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath != null) {
                        mainScope.launch {
                            try {
                                val removed = withContext(Dispatchers.IO) {
                                    removeFromMediaStore(filePath)
                                }
                                result.success(removed)
                            } catch (e: Exception) {
                                Log.w("MainActivity", "[MethodChannel] removeFromMediaStore error: ${e.message}", e)
                                result.success(false)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "filePath is required", null)
                    }
                }
                "writeFileBytesViaSaf" -> {
                    val folderTreeUri = call.argument<String>("folderTreeUri")
                    val filePath = call.argument<String>("filePath")
                    val tempFilePath = call.argument<String>("tempFilePath")
                    if (folderTreeUri != null && filePath != null && tempFilePath != null) {
                        mainScope.launch {
                            try {
                                val success = withContext(Dispatchers.IO) {
                                    writeFileBytesViaSaf(folderTreeUri, filePath, tempFilePath)
                                }
                                result.success(success)
                            } catch (e: Exception) {
                                Log.w("MainActivity", "[MethodChannel] writeFileBytesViaSaf error: ${e.message}", e)
                                result.success(false)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "folderTreeUri, filePath, and tempFilePath are required", null)
                    }
                }
                "stageContentUriForEdit" -> {
                    val uri = call.argument<String>("uri")
                    val extensionHint = call.argument<String>("extensionHint")
                    if (uri != null) {
                        mainScope.launch {
                            val staged = withContext(Dispatchers.IO) {
                                stageContentUriForEdit(uri, extensionHint)
                            }
                            result.success(staged)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "uri is required", null)
                    }
                }
                "writeBytesToContentUri" -> {
                    val uri = call.argument<String>("uri")
                    val tempFilePath = call.argument<String>("tempFilePath")
                    if (uri != null && tempFilePath != null) {
                        mainScope.launch {
                            val written = withContext(Dispatchers.IO) {
                                writeBytesToContentUri(uri, tempFilePath)
                            }
                            result.success(written)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "uri and tempFilePath are required", null)
                    }
                }
                "queryMediaStoreAudio" -> {
                    val folderPaths = call.argument<List<String>>("folderPaths")
                    val volumeName = call.argument<String?>("volumeName")
                    mainScope.launch {
                        try {
                            val files = withContext(Dispatchers.IO) {
                                queryMediaStoreAudio(folderPaths ?: emptyList(), volumeName)
                            }
                            result.success(files)
                        } catch (e: Exception) {
                            result.error("MEDIASTORE_ERROR", "Failed to query MediaStore: ${e.message}", null)
                        }
                    }
                }
                "queryMediaStoreNonAudio" -> {
                    val folderPaths = call.argument<List<String>>("folderPaths")
                    val volumeName = call.argument<String?>("volumeName")
                    mainScope.launch {
                        try {
                            val files = withContext(Dispatchers.IO) {
                                queryMediaStoreNonAudio(folderPaths ?: emptyList(), volumeName)
                            }
                            result.success(files)
                        } catch (e: Exception) {
                            result.error("MEDIASTORE_ERROR", "Failed to query MediaStore non-audio: ${e.message}", null)
                        }
                    }
                }
                "queryMediaStoreDeletions" -> {
                    val filePaths = call.argument<List<String>>("filePaths")
                    val volumeName = call.argument<String?>("volumeName")
                    mainScope.launch {
                        try {
                            val deleted = withContext(Dispatchers.IO) {
                                queryMediaStoreDeletions(filePaths ?: emptyList(), volumeName)
                            }
                            result.success(deleted)
                        } catch (e: Exception) {
                            result.error("MEDIASTORE_ERROR", "Failed to check deletions: ${e.message}", null)
                        }
                    }
                }
                "startMediaStoreAudioScan" -> {
                    val folderPaths = call.argument<List<String>>("folderPaths")
                    val volumeName = call.argument<String?>("volumeName")
                    mainScope.launch {
                        try {
                            val sessionId = withContext(Dispatchers.IO) {
                                pagedAudioScanManager.startMediaStoreAudioScan(
                                    folderPaths ?: emptyList(),
                                    volumeName,
                                )
                            }
                            result.success(sessionId)
                        } catch (e: Exception) {
                            result.error("MEDIASTORE_ERROR", "Failed to start MediaStore scan: ${e.message}", null)
                        }
                    }
                }
                "nextMediaStoreAudioPage" -> {
                    val sessionId = call.argument<String>("sessionId")
                    val limit = call.argument<Int>("limit") ?: 500
                    mainScope.launch {
                        try {
                            val page = withContext(Dispatchers.IO) {
                                pagedAudioScanManager.nextMediaStoreAudioPage(
                                    sessionId ?: "",
                                    limit,
                                )
                            }
                            result.success(page)
                        } catch (e: Exception) {
                            result.error("MEDIASTORE_ERROR", "Failed to load MediaStore page: ${e.message}", null)
                        }
                    }
                }
                "closeMediaStoreAudioScan" -> {
                    val sessionId = call.argument<String>("sessionId") ?: ""
                    result.success(pagedAudioScanManager.closeMediaStoreAudioScan(sessionId))
                }
                "startSafAudioScan" -> {
                    val uri = call.argument<String>("uri")
                    val filterNonMusicFilesAndFolders =
                        call.argument<Boolean>("filterNonMusicFilesAndFolders") ?: false
                    mainScope.launch {
                        try {
                            val sessionId = withContext(Dispatchers.IO) {
                                pagedAudioScanManager.startSafAudioScan(
                                    uri ?: "",
                                    filterNonMusicFilesAndFolders,
                                )
                            }
                            result.success(sessionId)
                        } catch (e: Exception) {
                            result.error("SCAN_ERROR", "Failed to start SAF scan: ${e.message}", null)
                        }
                    }
                }
                "nextSafAudioPage" -> {
                    val sessionId = call.argument<String>("sessionId")
                    val limit = call.argument<Int>("limit") ?: 500
                    mainScope.launch {
                        try {
                            val page = withContext(Dispatchers.IO) {
                                pagedAudioScanManager.nextSafAudioPage(sessionId ?: "", limit)
                            }
                            result.success(page)
                        } catch (e: Exception) {
                            result.error("SCAN_ERROR", "Failed to load SAF page: ${e.message}", null)
                        }
                    }
                }
                "closeSafAudioScan" -> {
                    val sessionId = call.argument<String>("sessionId") ?: ""
                    result.success(pagedAudioScanManager.closeSafAudioScan(sessionId))
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mossapps.flick/mediastore_events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    mediaStoreEventSink = events
                    registerMediaStoreObserver()
                }
                override fun onCancel(arguments: Any?) {
                    mediaStoreEventSink = null
                    unregisterMediaStoreObserver()
                }
            }
        )

        playerChannel = FlickEngine.playerChannel(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OVERLAY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canDrawOverlays" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "requestOverlayPermission" -> {
                    pendingOverlayPermissionResult = result
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            android.net.Uri.parse("package:$packageName"),
                        )
                        startActivityForResult(intent, REQUEST_OVERLAY_PERMISSION)
                    } catch (e: Exception) {
                        pendingOverlayPermissionResult = null
                        result.success(false)
                    }
                }
                "showFloatingPlayer" -> {
                    val intent = Intent(this, MusicNotificationService::class.java).apply {
                        putExtra("floating", "show")
                        call.argument<String>("title")?.let { putExtra("title", it) }
                        call.argument<String>("artist")?.let { putExtra("artist", it) }
                        call.argument<String>("albumArtPath")?.let { putExtra("albumArtPath", it) }
                        call.argument<Boolean>("isPlaying")?.let { putExtra("isPlaying", it) }
                    }
                    startService(intent)
                    result.success(null)
                }
                "hideFloatingPlayer" -> {
                    startService(
                        Intent(this, MusicNotificationService::class.java)
                            .putExtra("floating", "hide")
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        integrationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INTEGRATION_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumePendingExternalPlayback" -> {
                        result.success(pendingExternalPlaybackPayload)
                        pendingExternalPlaybackPayload = null
                    }
                    "returnToLocker" -> {
                        result.success(returnToLocker())
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // UAC 2.0 USB Host API (Android): list devices and request permission
        uac2Channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UAC2_CHANNEL)
        uac2Channel?.setMethodCallHandler { call, result ->
            if (AppRouterRuntime.ownsUsb && call.method in setOf(
                    "activateDirectUsb", "deactivateDirectUsb", "setExclusiveDacMode",
                    "setDirectUsbPlaybackFormat", "clearDirectUsbPlaybackFormat",
                    "setDirectUsbPlaybackActive", "markDirectUsbFallback",
                    "setDirectUsbReconnectTarget",
                )) {
                result.error("APP_ROUTER_BUSY", "Stop App Router before changing local playback.", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "listAppRouterApps" -> result.success(listAppRouterApps())
                "getAppRouterState" -> result.success(AppRouterRuntime.snapshot())
                "startAppRouter" -> beginAppRouter(
                    call.argument<String>("packageName"),
                    call.argument<String>("deviceName"),
                    call.argument<Double>("restoreVolume"),
                    result,
                )
                "stopAppRouter" -> {
                    stopAppRouter()
                    result.success(AppRouterRuntime.snapshot())
                }
                "listDevices" -> {
                    val refresh = call.argument<Boolean>("refresh") ?: false
                    val devices = listUac2Devices(refresh)
                    result.success(devices)
                }
                "requestPermission" -> {
                    val deviceName = call.argument<String>("deviceName")
                    if (deviceName != null) {
                        requestUac2Permission(deviceName, result)
                    } else {
                        result.error("INVALID_ARGUMENT", "deviceName is required", null)
                    }
                }
                "hasPermission" -> {
                    val deviceName = call.argument<String>("deviceName")
                    if (deviceName != null) {
                        val has = hasUac2Permission(deviceName)
                        result.success(has)
                    } else {
                        result.error("INVALID_ARGUMENT", "deviceName is required", null)
                    }
                }
                "getRouteStatus" -> {
                    result.success(
                        getRouteStatus(
                            preferredDeviceName = call.argument<String>("deviceName"),
                            preferredProductName = call.argument<String>("productName"),
                            preferredVendorId = call.argument<Number>("vendorId")?.toInt(),
                            preferredProductId = call.argument<Number>("productId")?.toInt(),
                            preferredSerial = call.argument<String>("serial"),
                        )
                    )
                }
                "getAudioCapabilities" -> {
                    result.success(
                        getAudioCapabilities(
                            preferredDeviceName = call.argument<String>("deviceName"),
                            preferredProductName = call.argument<String>("productName"),
                            preferredVendorId = call.argument<Number>("vendorId")?.toInt(),
                            preferredProductId = call.argument<Number>("productId")?.toInt(),
                            preferredSerial = call.argument<String>("serial"),
                        )
                    )
                }
                "getDirectUsbDiagnostics" -> {
                    result.success(getDirectUsbDiagnostics())
                }
                "setDirectUsbReconnectTarget" -> {
                    val name = call.argument<String>("deviceName")
                    val cancel = call.argument<Boolean>("cancel") == true
                    val allowed = name == null || name == activeDirectUsbDeviceName
                    result.success(allowed && nativeSetRustDirectUsbReconnectTarget(name, cancel))
                }
                "setRouteVolume" -> {
                    val volume = call.argument<Double>("volume")
                    if (volume != null) {
                        replyToRouteVolumeOperation(result) {
                            setRouteVolume(
                                volume,
                                hardwareOnly = call.argument<Boolean>("hardwareOnly") == true,
                                expectedDeviceName = call.argument<String>("deviceName"),
                                expectedGeneration = call.argument<Number>("hardwareVolumeGeneration")?.toLong(),
                                sliderCurve = call.argument<Boolean>("hardwareSliderCurve") == true,
                            )
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "volume is required", null)
                    }
                }
                "getRouteVolume" -> {
                    result.success(getRouteVolume(
                        hardwareOnly = call.argument<Boolean>("hardwareOnly") == true,
                        expectedDeviceName = call.argument<String>("deviceName"),
                        expectedGeneration = call.argument<Number>("hardwareVolumeGeneration")?.toLong(),
                    ))
                }
                "setRouteMuted" -> {
                    val muted = call.argument<Boolean>("muted")
                    if (muted != null) {
                        replyToRouteVolumeOperation(result) {
                            setRouteMuted(
                                muted,
                                hardwareOnly = call.argument<Boolean>("hardwareOnly") == true,
                                expectedDeviceName = call.argument<String>("deviceName"),
                                expectedGeneration = call.argument<Number>("hardwareVolumeGeneration")?.toLong(),
                            )
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "muted is required", null)
                    }
                }
                "getRouteMuted" -> {
                    result.success(getRouteMuted(
                        hardwareOnly = call.argument<Boolean>("hardwareOnly") == true,
                        expectedDeviceName = call.argument<String>("deviceName"),
                        expectedGeneration = call.argument<Number>("hardwareVolumeGeneration")?.toLong(),
                    ))
                }
                "verifyHardwareVolumeHealth" -> {
                    replyToRouteVolumeOperation(result) { verifyHardwareVolumeHealth() }
                }
                "activateDirectUsb" -> {
                    val deviceName = call.argument<String>("deviceName")
                    val restoreVolume = call.argument<Double>("restoreVolume")
                    if (deviceName != null) {
                        mainScope.launch(Dispatchers.Main.immediate) {
                            try {
                                result.success(activateDirectUsb(
                                    deviceName,
                                    restoreVolume,
                                    expectedSerial = call.argument<String>("expectedSerial"),
                                    expectedVendorId = call.argument<Int>("expectedVendorId"),
                                    expectedProductId = call.argument<Int>("expectedProductId"),
                                ))
                            } catch (e: DirectUsbClaimException) {
                                result.error("DIRECT_USB_CLAIM_FAILED", e.message, null)
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "deviceName is required", null)
                    }
                }
                "queueDirectUsbHardwareVolumeRestore" -> {
                    val deviceName = call.argument<String>("deviceName")
                    val restoreVolume = call.argument<Double>("restoreVolume")
                    if (deviceName != null && restoreVolume != null) {
                        replyToRouteVolumeOperation(result) {
                            restoreDirectUsbHardwareVolume(deviceName, restoreVolume)
                        }
                    } else {
                        result.error(
                            "INVALID_ARGUMENT",
                            "deviceName and restoreVolume are required",
                            null,
                        )
                    }
                }
                "setExclusiveDacMode" -> {
                    val enabled = call.argument<Boolean>("enabled")
                    if (enabled != null) {
                        result.success(setExclusiveDacMode(enabled))
                    } else {
                        result.error("INVALID_ARGUMENT", "enabled is required", null)
                    }
                }
                "setDirectUsbPlaybackActive" -> {
                    val active = call.argument<Boolean>("active")
                    if (active != null) {
                        result.success(setDirectUsbPlaybackActive(active))
                    } else {
                        result.error("INVALID_ARGUMENT", "active is required", null)
                    }
                }
                "setDirectUsbPlaybackFormat" -> {
                    val sampleRate = call.argument<Int>("sampleRate")
                    val bitDepth = call.argument<Int>("bitDepth")
                    val channels = call.argument<Int>("channels")
                    val isDop = call.argument<Boolean>("isDop") ?: false
                    val isNativeDsd = call.argument<Boolean>("isNativeDsd") ?: false
                    val fixedSampleRate = call.argument<Boolean>("fixedSampleRate") ?: false
                    if (sampleRate != null && bitDepth != null && channels != null) {
                        result.success(
                            nativeSetRustDirectUsbPlaybackFormat(
                                sampleRate,
                                bitDepth,
                                channels,
                                isDop,
                                isNativeDsd,
                                fixedSampleRate,
                            )
                        )
                    } else {
                        result.error(
                            "INVALID_ARGUMENT",
                            "sampleRate, bitDepth, and channels are required",
                            null,
                        )
                    }
                }
                "clearDirectUsbPlaybackFormat" -> {
                    result.success(nativeSetRustDirectUsbPlaybackFormat(0, 0, 0, false, false, false))
                }
                "deactivateDirectUsb" -> {
                    val stopped = deactivateDirectUsb()
                    if (directUsbReleasePending) {
                        // Don't start a managed fallback while Flick still owns the DAC.
                        directUsbReleaseWaiters += result
                    } else {
                        result.success(stopped)
                    }
                }
                "setKillIsochronousUsbOnQuit" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    killIsochronousUsbOnQuit = enabled
                    result.success(true)
                }
                "setDeveloperMode" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    developerMode = enabled
                    nativeSetRustDeveloperMode(enabled)
                    result.success(true)
                }
                "markDirectUsbFallback" -> {
                    val reason = call.argument<String>("reason")
                    result.success(nativeMarkRustDirectUsbFallback(reason))
                }
                "startPriorityAnchor" -> {
                    priorityAnchorService.start()
                    result.success(true)
                }
                "stopPriorityAnchor" -> {
                    priorityAnchorService.stop()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        audioDeviceChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AUDIO_DEVICE_CHANNEL,
        )
        audioDeviceChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPlaybackDeviceInfo" -> result.success(getPlaybackDeviceInfo())
                else -> result.notImplemented()
            }
        }

        ensureA2dpProxy()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLUETOOTH_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getConnectedDevices" -> result.success(getBluetoothDevices(includeBonded = false))
                "getBondedDevices" -> result.success(getBluetoothDevices(includeBonded = true))
                "getCodecStatus" -> {
                    val address = call.argument<String>("address")
                    result.success(if (address != null) getBluetoothCodecStatus(address) else null)
                }
                "setCodecConfig" -> {
                    val address = call.argument<String>("address") ?: ""
                    val codecType = call.argument<Int>("codecType") ?: 0
                    val sampleRate = call.argument<Int>("sampleRate") ?: 0
                    val bitsPerSample = call.argument<Int>("bitsPerSample") ?: 0
                    val channelMode = call.argument<Int>("channelMode") ?: 0
                    val ldacBitrate = call.argument<Int>("ldacBitrate") ?: 0
                    result.success(setBluetoothCodecConfigNative(address, codecType, sampleRate, bitsPerSample, channelMode, ldacBitrate))
                }
                "getBatteryLevel" -> {
                    val address = call.argument<String>("address") ?: ""
                    readBluetoothBatteryLevel(address, result)
                }
                "setAbsoluteVolumeEnabled" -> {
                    val address = call.argument<String>("address") ?: ""
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    result.success(setBluetoothAbsoluteVolume(address, enabled))
                }
                "openBluetoothCodecSettings" -> result.success(openDeveloperOptions())
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, BLUETOOTH_EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    bluetoothEventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    bluetoothEventSink = null
                }
            }
        )

        // Chromecast: discovery via MediaRouter, control via RemoteMediaClient.
        if (castController == null) {
            castController = CastController(this)
            castController!!.start()
        }
        castController?.onEvent = { event -> emitCastEvent(event) }

        // DLNA renderers as system MediaRouter routes.
        if (dlnaRouteProvider == null) {
            dlnaRouteProvider = DlnaRouteProvider(applicationContext)
            MediaRouter.getInstance(this).addProvider(dlnaRouteProvider!!)
        }
        DlnaRouteRegistry.onRouteSelected = { id ->
            val name = DlnaRouteRegistry.routes.firstOrNull { it.id == id }?.name ?: ""
            emitCastEvent(mapOf("event" to "dlnaRouteSelected", "id" to id, "name" to name))
        }
        DlnaRouteRegistry.onRouteUnselected = { id ->
            emitCastEvent(mapOf("event" to "dlnaRouteUnselected", "id" to id))
        }
        DlnaRouteRegistry.onVolumeSet = { _, volume ->
            emitCastEvent(mapOf("event" to "dlnaVolume", "volume" to volume / 100.0))
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CAST_CHANNEL).setMethodCallHandler { call, result ->
            val cc = castController
            when (call.method) {
                "discover" -> result.success(cc?.discover())
                "connect" -> {
                    cc?.connect(call.argument<String>("id") ?: "")
                    result.success(null)
                }
                "disconnect" -> { cc?.disconnect(); result.success(null) }
                "load" -> {
                    cc?.load(
                        call.argument<String>("url") ?: "",
                        call.argument<String>("title"),
                        call.argument<String>("artist"),
                    )
                    result.success(null)
                }
                "play" -> { cc?.play(); result.success(null) }
                "pause" -> { cc?.pause(); result.success(null) }
                "stop" -> { cc?.stop(); result.success(null) }
                "seek" -> { cc?.seek((call.argument<Int>("position") ?: 0).toLong()); result.success(null) }
                "setVolume" -> { cc?.setVolume((call.argument<Double>("volume") ?: 1.0)); result.success(null) }
                "getVolume" -> { cc?.getVolume().let { result.success(it) } }
                "getOutputRoutes" -> result.success(cc?.getOutputRoutes())
                "selectOutputRoute" -> result.success(cc?.selectOutputRoute(call.argument<String>("id") ?: ""))
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DLNA_ROUTE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "publishRoutes" -> {
                    val routes = (call.argument<List<Map<String, Any>>>("routes") ?: emptyList())
                        .mapNotNull { m ->
                            val id = m["id"] as? String ?: return@mapNotNull null
                            DlnaRouteRegistry.Route(id, (m["name"] as? String) ?: id)
                        }
                    DlnaRouteRegistry.publish(routes)
                    result.success(null)
                }
                "selectRoute" -> {
                    val id = call.argument<String>("id") ?: ""
                    trySelectDlnaRoute(id, attempts = 4, result)
                }
                "unselectRoute" -> {
                    if (DlnaRouteRegistry.selectedId != null) {
                        MediaRouter.getInstance(this).selectRoute(MediaRouter.getInstance(this).defaultRoute)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CAST_EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    castEventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    castEventSink = null
                }
            }
        )

        // Audio processing channel for Android native AudioEffect counterparts.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EQUALIZER_CHANNEL).setMethodCallHandler { call, result ->
            if (!justAudioProcessingController.handle(call, result)) {
                result.notImplemented()
            }
        }

        // Audio converter channel
        // NOTE: FLAC to ALAC and M4A to MP3 conversion features are disabled for now
        /*
        audioConverter = AudioConverterFactory.create()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONVERTER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "convertToFlac" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            val conversionResult = audioConverter?.convertToFlac(Uri.parse(uri), context) as? ConversionResult
                            handleConversionResult(conversionResult, result)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "convertToMp3" -> {
                    val uri = call.argument<String>("uri")
                    if (uri != null) {
                        mainScope.launch {
                            val conversionResult = audioConverter?.convertToMp3(Uri.parse(uri), context) as? ConversionResult
                            handleConversionResult(conversionResult, result)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "URI is required", null)
                    }
                }
                "isSupported" -> {
                    val extension = call.argument<String>("extension")
                    if (extension != null) {
                        result.success(audioConverter?.isSupported(extension) ?: false)
                    } else {
                        result.error("INVALID_ARGUMENT", "extension is required", null)
                    }
                }
                "cancel" -> {
                    audioConverter?.cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        */
        
        // Register USB hot-plug receiver
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIAGNOSTICS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getProcessExitInfo" -> result.success(getProcessExitInfo())
                "getBuildFlavor" -> result.success(BuildConfig.FLAVOR)
                "getVersionName" -> result.success(BuildConfig.VERSION_NAME)
                "getVersionCode" -> result.success(BuildConfig.VERSION_CODE)
                "getSupportedAbis" -> result.success(android.os.Build.SUPPORTED_ABIS.toList())
                else -> result.notImplemented()
            }
        }
        registerUsbHotplugReceiver()
        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "flutter engine configured")
        // Register volume change observer
        registerVolumeContentObserver()

        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
        widgetLaunchInbox.detach()
        dispatchWidgetIntent(intent)
        widgetChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "widgetHandlerReady" -> result.success(widgetLaunchInbox.attach())
                "widgetHandlerDetached" -> {
                    widgetLaunchInbox.detach()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        // A cached engine may already have a Dart handler from the old Activity.
        // A fresh engine drains the queued URI when its handler attaches later.
        widgetChannel?.invokeMethod("channelReady", null)
    }

    // private fun handleConversionResult(conversionResult: ConversionResult?, result: MethodChannel.Result) {
//         when (conversionResult) {
//             is ConversionResult.Success -> result.success(mapOf(
//                 "success" to true,
//                 "outputUri" to conversionResult.outputUri,
//                 "outputPath" to conversionResult.outputPath
//             ))
//             is ConversionResult.Error -> result.error("CONVERSION_ERROR", conversionResult.message, null)
//             else -> result.error("CONVERSION_ERROR", "Unknown error", null)
//         }
//     }

    private fun openDocumentTree() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }
        startActivityForResult(intent, REQUEST_OPEN_DOCUMENT_TREE)
    }

    private fun openDocument(mimeTypes: List<String>) {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivityForResult(intent, REQUEST_OPEN_DOCUMENT)
    }

    private fun createDocument(fileName: String, mimeType: String) {
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mimeType
            putExtra(Intent.EXTRA_TITLE, fileName)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        startActivityForResult(intent, REQUEST_CREATE_DOCUMENT)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQUEST_APP_ROUTER_CAPTURE) {
            finishAppRouterConsent(resultCode, data)
        } else if (requestCode == REQUEST_OPEN_DOCUMENT_TREE) {
            if (resultCode == RESULT_OK && data?.data != null) {
                val uri = data.data!!
                pendingDocumentTreeResult?.success(uri.toString())
            } else {
                pendingDocumentTreeResult?.success(null)
            }
            pendingDocumentTreeResult = null
        } else if (requestCode == REQUEST_OPEN_DOCUMENT) {
            if (resultCode == RESULT_OK && data?.data != null) {
                val uri = data.data!!
                pendingOpenDocumentResult?.success(uri.toString())
            } else {
                pendingOpenDocumentResult?.success(null)
            }
            pendingOpenDocumentResult = null
        } else if (requestCode == REQUEST_CREATE_DOCUMENT) {
            if (resultCode == RESULT_OK && data?.data != null) {
                val uri = data.data!!
                pendingCreateDocumentResult?.success(uri.toString())
            } else {
                pendingCreateDocumentResult?.success(null)
            }
            pendingCreateDocumentResult = null
        } else if (requestCode == REQUEST_OVERLAY_PERMISSION) {
            pendingOverlayPermissionResult?.success(Settings.canDrawOverlays(this))
            pendingOverlayPermissionResult = null
        }
    }

    private fun listAppRouterApps(): List<Map<String, Any>> {
        if (Build.VERSION.SDK_INT < 29) return emptyList()
        val query = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        @Suppress("DEPRECATION")
        return packageManager.queryIntentActivities(query, 0)
            .filter { it.activityInfo.applicationInfo.uid != applicationInfo.uid }
            .distinctBy { it.activityInfo.packageName }
            .map {
                mapOf(
                    "packageName" to it.activityInfo.packageName,
                    "label" to it.loadLabel(packageManager).toString(),
                )
            }
            .sortedBy { (it["label"] as String).lowercase() }
    }

    private fun appRouterEnabled(): Boolean =
        getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .getBoolean("flutter.app_router_enabled", false)

    private fun cancelPendingUsbPermissionPrompt() {
        pendingUsbPermissionPromptRunnable?.let {
            usbPermissionPromptHandler.removeCallbacks(it)
        }
        pendingUsbPermissionPromptRunnable = null
    }

    private fun canShowUsbPermissionPrompt(): Boolean {
        if (isFinishing || isDestroyed) return false
        // A resumed activity can still be behind the launcher animation, keyguard,
        // or another window. Wait for Flick's own visible window before asking Android.
        return UsbPermissionPolicy.canPromptInForeground(
            activityResumed = isActivityResumed,
            flutterUiDisplayed = isFlutterUiDisplayed,
            windowFocused = hasWindowFocus(),
        ) {
            getSystemService(PowerManager::class.java)?.isInteractive == true &&
                getSystemService(KeyguardManager::class.java)?.isKeyguardLocked == false
        }
    }

    private fun beginAppRouter(
        packageName: String?,
        deviceName: String?,
        restoreVolume: Double?,
        result: MethodChannel.Result,
    ) {
        if (TvListeningRuntime.active) {
            result.error("TV_LISTENING_BUSY", "Stop TV Listening before starting App Router.", null)
            return
        }
        if (Build.VERSION.SDK_INT < 29) {
            result.error("UNSUPPORTED", "App Router requires Android 10 or newer.", null)
            return
        }
        if (!appRouterEnabled() ||
            checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            result.error("PERMISSION_REQUIRED", "Enable App Router and grant audio-capture permission first.", null)
            return
        }
        if (AppRouterRuntime.ownsUsb || pendingAppRouterResult != null || appRouterConsentPending) {
            result.error("APP_ROUTER_BUSY", "A router session is already starting or running.", null)
            return
        }
        if (packageName == null || deviceName == null ||
            listAppRouterApps().none { it["packageName"] == packageName } ||
            (restoreVolume != null && (!restoreVolume.isFinite() || restoreVolume !in 0.0..1.0))) {
            result.error("INVALID_ARGUMENT", "Choose a source app and a connected USB DAC.", null)
            return
        }
        try {
            @Suppress("DEPRECATION")
            val app = packageManager.getApplicationInfo(packageName, 0)
            check(app.uid != applicationInfo.uid)
            AppRouterRuntime.ownsUsb = true
            AppRouterRuntime.phase = "awaitingConsent"
            AppRouterRuntime.sourcePackage = packageName
            AppRouterRuntime.sourceLabel = packageManager.getApplicationLabel(app).toString()
            AppRouterRuntime.deviceName = deviceName
            AppRouterRuntime.error = null
            AppRouterRuntime.nonSilentSamples = 0
            AppRouterRuntime.capturedSamples = 0
            AppRouterRuntime.stopRequested = false
            AppRouterRuntime.serviceStarted = false
            AppRouterRuntime.phoneOutputSilenced = false
            AppRouterRuntime.beginDiagnostics(this)
            pendingAppRouterUid = app.uid
            pendingAppRouterHardwareVolume = restoreVolume ?: 0.40
            pendingAppRouterResult = result
            abandonDirectUsbAudioFocus()
            val manager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            appRouterConsentPending = true
            startActivityForResult(manager.createScreenCaptureIntent(), REQUEST_APP_ROUTER_CAPTURE)
        } catch (error: Exception) {
            appRouterConsentPending = false
            pendingAppRouterResult = null
            AppRouterRuntime.ownsUsb = false
            AppRouterRuntime.phase = "error"
            AppRouterRuntime.error = error.message
            AppRouterRuntime.finishDiagnostics("startup_failed")
            result.error("CAPTURE_FAILED", error.message, null)
        }
    }

    private fun finishAppRouterConsent(resultCode: Int, data: Intent?) {
        // A cancelled prompt may still return later. Do not let a second start
        // consume its consent or capture a different source with that token.
        appRouterConsentPending = false
        val result = pendingAppRouterResult ?: return
        pendingAppRouterResult = null
        if (Build.VERSION.SDK_INT < 29 || resultCode != RESULT_OK || data == null || !appRouterEnabled()) {
            AppRouterRuntime.ownsUsb = false
            AppRouterRuntime.phase = "stopped"
            AppRouterRuntime.finishDiagnostics(if (appRouterEnabled()) "consent_denied" else "disabled")
            result.success(AppRouterRuntime.snapshot())
            return
        }
        AppRouterRuntime.phase = "starting"
        val uid = pendingAppRouterUid
        mainScope.launch {
            try {
                check(AppRouterRuntime.ownsUsb && !AppRouterRuntime.stopRequested) { "App Router start was cancelled." }
                check(activateDirectUsb(
                    checkNotNull(AppRouterRuntime.deviceName),
                    restoreVolume = pendingAppRouterHardwareVolume,
                )) { "Could not claim the USB DAC. Grant USB access and stop local playback first." }
                check(AppRouterRuntime.ownsUsb && !AppRouterRuntime.stopRequested && appRouterEnabled()) {
                    "App Router start was cancelled."
                }
                val start = Intent(this@MainActivity, AppRouterService::class.java)
                    .setAction(AppRouterService.ACTION_START)
                    .putExtra(AppRouterService.EXTRA_RESULT, resultCode)
                    .putExtra(AppRouterService.EXTRA_CONSENT, data)
                    .putExtra(AppRouterService.EXTRA_UID, uid)
                AppRouterRuntime.serviceStarted = true
                startForegroundService(start)
                result.success(AppRouterRuntime.snapshot())
            } catch (error: Exception) {
                AppRouterRuntime.error = error.message
                AppRouterRuntime.phase = "error"
                // No service started: normal release still waits for native drain.
                deactivateDirectUsb()
                AppRouterRuntime.ownsUsb = false
                AppRouterRuntime.serviceStarted = false
                AppRouterRuntime.finishDiagnostics("startup_failed")
                result.error("CAPTURE_FAILED", error.message, null)
            }
        }
    }

    private fun stopAppRouter(reason: String? = null) {
        if (Build.VERSION.SDK_INT < 29 || !AppRouterRuntime.ownsUsb) return
        AppRouterRuntime.stopRequested = true
        AppRouterRuntime.diagnostics.requestStop(
            reason ?: if (appRouterEnabled()) "user_stop" else "disabled",
        )
        if (AppRouterRuntime.phase == "awaitingConsent") {
            AppRouterRuntime.ownsUsb = false
            AppRouterRuntime.phase = "stopped"
            AppRouterRuntime.finishDiagnostics()
            pendingAppRouterResult?.success(AppRouterRuntime.snapshot())
            pendingAppRouterResult = null
        } else if (AppRouterRuntime.serviceStarted) {
            startService(Intent(this, AppRouterService::class.java).setAction(AppRouterService.ACTION_STOP))
        }
    }

    private fun takePersistableUriPermission(uriString: String): Boolean {
        val uri = Uri.parse(uriString)
        // Persist read + write so metadata edits survive restarts. WRITE may not
        // be granted for older (read-only) grants, so fall back to READ only.
        return try {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
            true
        } catch (e: Exception) {
            try {
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
                true
            } catch (e2: Exception) {
                false
            }
        }
    }

    private fun releasePersistableUriPermission(uriString: String) {
        val uri = Uri.parse(uriString)
        // Release each flag independently; releasing them together fails if one
        // isn't held.
        for (flag in listOf(
            Intent.FLAG_GRANT_READ_URI_PERMISSION,
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        )) {
            try {
                contentResolver.releasePersistableUriPermission(uri, flag)
            } catch (e: Exception) {
                // Ignore if this flag wasn't held
            }
        }
    }

    private fun getPersistedUriPermissions(): List<String> {
        return contentResolver.persistedUriPermissions.map { it.uri.toString() }
    }

    private fun saveImageToGallery(bytes: ByteArray, fileName: String, albumName: String): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
        ) {
            throw SecurityException("WRITE_EXTERNAL_STORAGE permission is required on Android 9 and below.")
        }

        val resolver = contentResolver
        val safeFileName = if (fileName.lowercase().endsWith(".png")) {
            fileName
        } else {
            "$fileName.png"
        }
        val safeAlbumName = albumName.ifBlank { "Flick" }
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }

        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, safeFileName)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/$safeAlbumName")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }

        val itemUri = resolver.insert(collection, values)
            ?: throw IllegalStateException("Unable to create a gallery entry.")

        try {
            resolver.openOutputStream(itemUri)?.use { output ->
                output.write(bytes)
                output.flush()
            } ?: throw IllegalStateException("Unable to open an output stream.")

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val publishValues = ContentValues().apply {
                    put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                resolver.update(itemUri, publishValues, null, null)
            }

            return itemUri.toString()
        } catch (e: Exception) {
            resolver.delete(itemUri, null, null)
            throw e
        }
    }

    private fun dispatchWidgetIntent(intent: Intent?) {
        if (intent?.action != HOME_WIDGET_LAUNCH_ACTION) return
        val uri = intent.data?.toString() ?: return
        val dispatch = widgetLaunchInbox.offer(uri) ?: return
        widgetChannel?.invokeMethod("dispatch", dispatch)
    }

    private fun emitCastEvent(event: Map<String, Any?>) {
        runOnUiThread { castEventSink?.success(event) }
    }

    // ponytail: after publish(), MediaRouter assigns provider routes a mangled
    // unique id ("<provider>_<descriptorId>"); routes may not be visible the
    // instant Dart asks us to select, so retry briefly.
    private fun trySelectDlnaRoute(udn: String, attempts: Int, result: MethodChannel.Result) {
        val router = MediaRouter.getInstance(this)
        val route = router.routes.firstOrNull {
            it.playbackType == MediaRouter.RouteInfo.PLAYBACK_TYPE_REMOTE &&
                (it.id.endsWith("_$udn") || it.id == udn)
        }
        if (route != null) {
            router.selectRoute(route)
            result.success(true)
        } else if (attempts > 1) {
            Handler(mainLooper).postDelayed({ trySelectDlnaRoute(udn, attempts - 1, result) }, 250)
        } else {
            result.success(false)
        }
    }

    private fun handleExternalPlaybackIntent(intent: Intent?) {
        val payload = buildExternalPlaybackPayload(intent) ?: return
        pendingExternalPlaybackPayload = payload
        integrationChannel?.invokeMethod("externalPlaybackIntent", payload)
    }

    private fun buildExternalPlaybackPayload(intent: Intent?): Map<String, Any?>? {
        if (intent?.action != Intent.ACTION_VIEW) {
            return null
        }

        val dataUri = intent.data ?: return null
        if (dataUri.scheme != ContentResolver.SCHEME_CONTENT) {
            return null
        }

        if (!isReadableContentUri(dataUri)) {
            Log.w("Flick", "Ignoring unreadable external playback URI: $dataUri")
            return null
        }

        val sourcePackage = resolveSourcePackage(intent)
        return mapOf(
            "uri" to dataUri.toString(),
            "mimeType" to (intent.type ?: contentResolver.getType(dataUri)),
            "displayName" to getDocumentDisplayName(dataUri.toString()),
            "sourcePackage" to sourcePackage,
            "fromLocker" to (sourcePackage == LOCKER_PACKAGE),
        )
    }

    private fun isReadableContentUri(uri: Uri): Boolean {
        return try {
            contentResolver.openAssetFileDescriptor(uri, "r")?.use { true } ?: false
        } catch (e: Exception) {
            Log.w("Flick", "Failed to open external playback URI: $uri", e)
            false
        }
    }

    private fun resolveSourcePackage(intent: Intent): String? {
        val referrerUri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_REFERRER, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_REFERRER)
        }

        packageNameFromReferrer(referrerUri)?.let { return it }

        val referrerName = intent.getStringExtra(Intent.EXTRA_REFERRER_NAME)
        packageNameFromReferrer(referrerName?.let(Uri::parse))?.let { return it }

        packageNameFromReferrer(referrer)?.let { return it }

        return null
    }

    private fun packageNameFromReferrer(uri: Uri?): String? {
        if (uri == null) return null
        if (uri.scheme == "android-app") {
            return uri.host?.takeIf { it.isNotBlank() }
        }
        return uri.host?.takeIf { it.isNotBlank() }
    }

    private fun returnToLocker(): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(LOCKER_RETURN_URI)).apply {
                `package` = LOCKER_PACKAGE
                addCategory(Intent.CATEGORY_BROWSABLE)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("Flick", "Failed to return to Locker", e)
            false
        }
    }

    private fun getDocumentDisplayName(uriString: String): String? {
        android.util.Log.d("MainActivity", "[getDocumentDisplayName] Input URI: $uriString")
        return try {
            val uri = Uri.parse(uriString)
            android.util.Log.d("MainActivity", "[getDocumentDisplayName] Parsed URI: $uri")
            val fromSingle = DocumentFile.fromSingleUri(this, uri)?.name
            if (!fromSingle.isNullOrBlank()) {
                android.util.Log.d("MainActivity", "[getDocumentDisplayName] From single: $fromSingle")
                return fromSingle
            }

            val fromTree = DocumentFile.fromTreeUri(this, uri)?.name
            if (!fromTree.isNullOrBlank()) {
                android.util.Log.d("MainActivity", "[getDocumentDisplayName] From tree: $fromTree")
                return fromTree
            }

            contentResolver.query(uri, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val index = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                    if (index >= 0) {
                        val name = cursor.getString(index)
                        android.util.Log.d("MainActivity", "[getDocumentDisplayName] From query: $name")
                        return name
                    }
                }
            }
            android.util.Log.d("MainActivity", "[getDocumentDisplayName] No name found")
            null
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "[getDocumentDisplayName] Error: ${e.message}", e)
            null
        }
    }

    private fun resolveTreeUriToPath(uriString: String): String? {
        return resolveStorageInfo(uriString)["fsPath"] as? String
    }

    // Actually opens the source so callers learn whether playback can read it,
    // rather than trusting File.exists()/canRead() or a stale content grant.
    private fun probePlaybackSource(source: String): String {
        return try {
            // Raw paths may contain '#' or '?'; parsing them as URIs would
            // truncate the filename. Only treat explicit schemes as URIs.
            val uri = if (source.startsWith("content://") ||
                source.startsWith("file://")
            ) {
                Uri.parse(source)
            } else {
                null
            }
            when (uri?.scheme) {
                "content" -> {
                    val descriptor = contentResolver.openAssetFileDescriptor(uri, "r")
                    if (descriptor == null) {
                        "notFound"
                    } else {
                        descriptor.close()
                        "readable"
                    }
                }
                "file" -> probePlaybackFile(File(uri.path ?: return "notFound"))
                null -> probePlaybackFile(File(source))
                else -> "unavailable"
            }
        } catch (e: Exception) {
            when {
                isPlaybackAccessDenied(e) -> "permissionDenied"
                e is java.io.FileNotFoundException -> "notFound"
                else -> {
                    Log.w("MainActivity", "[PlaybackSource] probe failed for '$source': ${e.message}")
                    "unavailable"
                }
            }
        }
    }

    private fun probePlaybackFile(file: File): String {
        return try {
            if (!file.exists()) return "notFound"
            FileInputStream(file).use { it.read() }
            "readable"
        } catch (e: Exception) {
            when {
                isPlaybackAccessDenied(e) -> "permissionDenied"
                e is java.io.FileNotFoundException -> "notFound"
                else -> "unavailable"
            }
        }
    }

    private fun isPlaybackAccessDenied(error: Throwable): Boolean {
        if (error is SecurityException) return true
        val message = error.message ?: return false
        return message.contains("EACCES", ignoreCase = true) ||
            message.contains("Permission denied", ignoreCase = true) ||
            message.contains("Operation not permitted", ignoreCase = true)
    }

    // MediaStore keeps its content URI valid even when the raw FUSE path is
    // temporarily denied. Match the exact DATA path so another volume's copy is
    // never substituted.
    private fun resolveMediaStoreAudioUri(rawPath: String): String? {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }
        return try {
            val projection = arrayOf(MediaStore.Audio.Media._ID)
            val selection = "${MediaStore.Audio.Media.DATA} = ?"
            contentResolver.query(
                collection,
                projection,
                selection,
                arrayOf(rawPath),
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val id = cursor.getLong(0)
                    return ContentUris.withAppendedId(collection, id).toString()
                }
            }
            null
        } catch (e: Exception) {
            Log.w("MainActivity", "[PlaybackSource] MediaStore lookup failed: ${e.message}")
            null
        }
    }

    // Resolve the file through the persisted SAF folder grant. Relative path
    // segments are walked one directory at a time; invalid/traversal segments
    // fail closed without querying outside the granted tree.
    private fun resolveSafDocumentUri(
        folderUri: String,
        relativeFolderPath: String,
        fileName: String,
    ): String? {
        if (fileName.isEmpty() || fileName.contains('/') || fileName.contains('\\') ||
            fileName == "." || fileName == ".."
        ) {
            return null
        }
        val normalizedPath = relativeFolderPath.replace('\\', '/')
        val segments = normalizedPath.split('/')
            .filter { it.isNotEmpty() && it != "." }
        if (segments.any { it == ".." }) return null
        return try {
            val treeUri = Uri.parse(folderUri)
            if (treeUri.scheme != "content") return null
            val rootId = DocumentsContract.getTreeDocumentId(treeUri)
            var parentId = rootId
            for (segment in segments) {
                parentId = findSafChildDocumentId(
                    treeUri,
                    parentId,
                    segment,
                    directoriesOnly = true,
                ) ?: return null
            }
            val fileId = findSafChildDocumentId(
                treeUri,
                parentId,
                fileName,
                directoriesOnly = false,
            ) ?: return null
            DocumentsContract.buildDocumentUriUsingTree(treeUri, fileId).toString()
        } catch (e: Exception) {
            Log.w("MainActivity", "[PlaybackSource] SAF lookup failed: ${e.message}")
            null
        }
    }

    private fun findSafChildDocumentId(
        treeUri: Uri,
        parentDocumentId: String,
        displayName: String,
        directoriesOnly: Boolean,
    ): String? {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            parentDocumentId,
        )
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID
            )
            val nameIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DISPLAY_NAME
            )
            val mimeIdx = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_MIME_TYPE
            )
            while (cursor.moveToNext()) {
                if (cursor.getString(nameIdx) != displayName) continue
                val isDirectory = cursor.getString(mimeIdx) ==
                    DocumentsContract.Document.MIME_TYPE_DIR
                if (isDirectory == directoriesOnly) {
                    return cursor.getString(idIdx)
                }
            }
        }
        return null
    }

    // Single source of truth for filesystem path + MediaStore-volume routing, including
    // removable (USB/SD) volumes which queryMediaStoreAudio must target by their own name.
    private fun resolveStorageInfo(uriString: String): Map<String, Any?> {
        val allFiles = mapOf(
            "allFilesAccess" to hasAllFilesAccess(),
            // Dart uses this to decide whether the SAF tree is the only
            // accessible view of the folder (scoped storage, API 30+).
            "sdkInt" to Build.VERSION.SDK_INT,
        )
        val unknown = mapOf<String, Any?>(
            "fsPath" to null,
            "mediaStoreVolume" to null,
            "isRemovable" to false,
            "isPrimary" to false,
            "state" to "unknown",
        ) + allFiles
        return try {
            val uri = Uri.parse(uriString)
            if (uri.scheme == "file") {
                return mapOf(
                    "fsPath" to uri.path,
                    "mediaStoreVolume" to null,
                    "isRemovable" to false,
                    "isPrimary" to true,
                    "state" to "mounted",
                    "volumeId" to "primary",
                    "permissionGrant" to null,
                ) + allFiles
            }
            if (uri.scheme != "content" ||
                uri.authority != "com.android.externalstorage.documents"
            ) {
                return unknown
            }

            // getTreeDocumentId already decodes the URI segment. Decoding
            // again would turn literal names like "Mix%20" into another path.
            val documentId = DocumentsContract.getTreeDocumentId(uri)
            val parts = documentId.split(":", limit = 2)
            if (parts.isEmpty()) return unknown
            val volumeId = parts[0]
            val relativePath = parts.getOrNull(1)?.trim('/') ?: ""
            val isHomeDoc = volumeId.equals("home", ignoreCase = true)
            val isPrimaryDoc = volumeId.equals("primary", ignoreCase = true) || isHomeDoc

            val sm = getSystemService(Context.STORAGE_SERVICE) as? StorageManager
            val matched = sm?.storageVolumes?.firstOrNull { vol ->
                if (isPrimaryDoc) vol.isPrimary
                else vol.uuid?.equals(volumeId, ignoreCase = true) == true
            }
            val permissionGrant = try {
                contentResolver.persistedUriPermissions
                    .firstOrNull { it.uri == uri }
                    ?.let { permission ->
                        "read=${permission.isReadPermission};write=${permission.isWritePermission};t=${permission.persistedTime}"
                    }
            } catch (_: Exception) {
                null
            }
            val resolvedVolumeId = matched?.uuid ?: when (volumeId.lowercase()) {
                "primary", "home" -> "primary"
                else -> volumeId
            }

            if (matched != null) {
                val basePath = storageVolumePath(matched)?.let {
                    if (isHomeDoc) "$it/${Environment.DIRECTORY_DOCUMENTS}" else it
                }
                val candidate = if (basePath == null) null
                    else if (relativePath.isEmpty()) basePath else "$basePath/$relativePath"
                val readable = candidate != null &&
                    File(candidate).let { it.exists() && it.canRead() }
                return mapOf(
                    "fsPath" to if (readable) candidate else null,
                    "mediaStoreVolume" to mediaStoreVolumeNameFor(volumeId, matched.isPrimary),
                    "isRemovable" to matched.isRemovable,
                    "isPrimary" to matched.isPrimary,
                    "state" to matched.state,
                    "volumeId" to resolvedVolumeId,
                    "permissionGrant" to permissionGrant,
                ) + allFiles
            }

            // Legacy fallback when StorageManager didn't enumerate the volume.
            val basePath = when (volumeId.lowercase()) {
                "primary" -> Environment.getExternalStorageDirectory().absolutePath
                "home" -> Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_DOCUMENTS
                ).absolutePath
                else -> "/storage/$volumeId"
            }
            val candidate = if (relativePath.isEmpty()) basePath else "$basePath/$relativePath"
            val candidateFile = File(candidate)
            if (!candidateFile.exists() || !candidateFile.canRead()) return unknown

            mapOf(
                "fsPath" to candidateFile.absolutePath,
                "mediaStoreVolume" to mediaStoreVolumeNameFor(volumeId, isPrimaryDoc),
                "isRemovable" to !isPrimaryDoc,
                "isPrimary" to isPrimaryDoc,
                "state" to "mounted",
                "volumeId" to resolvedVolumeId,
                "permissionGrant" to permissionGrant,
            ) + allFiles
        } catch (e: Exception) {
            Log.w("MainActivity", "resolveStorageInfo failed: ${e.message}", e)
            unknown
        }
    }

    private fun storageVolumePath(volume: StorageVolume): String? {
        // getDirectory() is API 30+; getPath() is hidden until then.
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            volume.directory?.absolutePath
        } else {
            try {
                val m = volume.javaClass.getMethod("getPath")
                m.invoke(volume) as? String
            } catch (e: Exception) {
                Log.w("MainActivity", "StorageVolume.getPath() reflection failed: ${e.message}")
                null
            }
        }
    }

    private fun mediaStoreVolumeNameFor(volumeId: String, isPrimary: Boolean): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        // Primary uses VOLUME_EXTERNAL_PRIMARY. For removable storage the
        // MediaStore volume name is the volume's FAT UUID (== volumeId here).
        // If MediaStore hasn't indexed that volume, the query yields 0 rows
        // and the caller falls back to SAF — safe degradation.
        return if (isPrimary) MediaStore.VOLUME_EXTERNAL_PRIMARY else volumeId
    }

    private fun deleteDocumentViaSaf(folderTreeUri: String, filePath: String): Boolean {
        return try {
            val fileUri = Uri.parse(filePath)

            if (fileUri.scheme == "content") {
                return try {
                    DocumentsContract.deleteDocument(contentResolver, fileUri)
                } catch (e: Exception) {
                    Log.w("MainActivity", "content URI deletion failed: ${e.message}")
                    false
                }
            }

            // Delete the physical file first. Removing only the MediaStore row
            // leaves the bytes on disk, so the track reappears on the next scan.
            try {
                val treeUri = Uri.parse(folderTreeUri)
                val treeDocId = DocumentsContract.getTreeDocumentId(treeUri)
                val decodedId = Uri.decode(treeDocId)
                val parts = decodedId.split(":", limit = 2)
                if (parts.isNotEmpty()) {
                    val volumeId = parts[0]
                    val relativeFolderPath = parts.getOrNull(1)?.trim('/') ?: ""
                    val basePath = when (volumeId.lowercase()) {
                        "primary" -> Environment.getExternalStorageDirectory().absolutePath
                        "home" -> Environment.getExternalStoragePublicDirectory(
                            Environment.DIRECTORY_DOCUMENTS
                        ).absolutePath
                        else -> "/storage/$volumeId"
                    }

                    val folderBase = if (relativeFolderPath.isEmpty()) {
                        File(basePath)
                    } else {
                        File("$basePath/$relativeFolderPath")
                    }
                    val canonicalBase = folderBase.canonicalPath.trimEnd('/')
                    val canonicalFile = File(filePath).canonicalPath.trimEnd('/')

                    // Only delete descendants of the tree root, never the root.
                    if (canonicalFile != canonicalBase &&
                        canonicalFile.startsWith("$canonicalBase/")) {
                        val relativePath = canonicalFile.removePrefix("$canonicalBase/")
                        val childDocId = "$treeDocId/$relativePath"
                        val childUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childDocId)
                        if (DocumentsContract.deleteDocument(contentResolver, childUri)) {
                            removeFromMediaStore(filePath)
                            return true
                        }
                    }
                }
            } catch (safEx: Exception) {
                Log.w("MainActivity", "SAF deletion failed, trying File.delete: ${safEx.message}")
            }

            try {
                val file = File(filePath)
                if (!file.exists()) {
                    removeFromMediaStore(filePath)
                    return true
                }
                if (file.delete()) {
                    removeFromMediaStore(filePath)
                    return true
                }
            } catch (fileEx: Exception) {
                Log.w("MainActivity", "File.delete failed: ${fileEx.message}")
            }

            // Last resort: dropping the MediaStore row removes the track from
            // the library even if the file itself could not be deleted.
            if (removeFromMediaStore(filePath)) {
                Log.w("MainActivity", "File not removed, dropped MediaStore entry only: $filePath")
                return true
            }

            false
        } catch (e: Exception) {
            Log.w("MainActivity", "deleteDocumentViaSaf failed: ${e.message}", e)
            false
        }
    }

    private fun removeFromMediaStore(filePath: String): Boolean {
        return try {
            val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            val rowsDeleted = contentResolver.delete(
                uri,
                "${MediaStore.Audio.Media.DATA} = ?",
                arrayOf(filePath)
            )
            rowsDeleted > 0
        } catch (e: Exception) {
            Log.w("MainActivity", "removeFromMediaStore failed: ${e.message}", e)
            false
        }
    }

    private fun queryContentUriFingerprint(uriString: String): String? {
        val uri = Uri.parse(uriString)
        val resolver = contentResolver
        val projections = listOf(
            arrayOf(
                DocumentsContract.Document.COLUMN_LAST_MODIFIED,
                OpenableColumns.SIZE,
            ),
            arrayOf(
                MediaStore.MediaColumns.DATE_MODIFIED,
                OpenableColumns.SIZE,
            ),
            arrayOf(OpenableColumns.SIZE),
        )
        for (projection in projections) {
            try {
                resolver.query(uri, projection, null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val size = cursor.getColumnIndex(OpenableColumns.SIZE)
                            .takeIf { it >= 0 && !cursor.isNull(it) }
                            ?.let { cursor.getLong(it) } ?: -1L
                        val modifiedIndex = projection.indexOfFirst {
                            it == DocumentsContract.Document.COLUMN_LAST_MODIFIED ||
                                it == MediaStore.MediaColumns.DATE_MODIFIED
                        }.takeIf { it >= 0 }
                        val modified = modifiedIndex
                            ?.let { cursor.getColumnIndex(projection[it]) }
                            ?.takeIf { it >= 0 && !cursor.isNull(it) }
                            ?.let { cursor.getLong(it) } ?: -1L
                        if (size >= 0 || modified >= 0) {
                            return "$size:$modified"
                        }
                    }
                }
            } catch (_: Exception) {
                // Try the next projection; some providers reject unsupported columns.
            }
        }
        return null
    }

    private fun writeFileBytesViaSaf(folderTreeUri: String, filePath: String, tempFilePath: String): Boolean {
        return try {
            val treeUri = Uri.parse(folderTreeUri)
            val treeDocId = DocumentsContract.getTreeDocumentId(treeUri)
            val decodedId = Uri.decode(treeDocId)
            val parts = decodedId.split(":", limit = 2)
            if (parts.isEmpty()) return false

            val volumeId = parts[0]
            val relativeFolderPath = parts.getOrNull(1)?.trim('/') ?: ""
            val basePath = when (volumeId.lowercase()) {
                "primary" -> Environment.getExternalStorageDirectory().absolutePath
                "home" -> Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_DOCUMENTS
                ).absolutePath
                else -> "/storage/$volumeId"
            }

            val folderBase = if (relativeFolderPath.isEmpty()) {
                File(basePath)
            } else {
                File("$basePath/$relativeFolderPath")
            }
            val canonicalBase = folderBase.canonicalPath.trimEnd('/')
            val canonicalFile = File(filePath).canonicalPath.trimEnd('/')

            if (!canonicalFile.startsWith("$canonicalBase/") && canonicalFile != canonicalBase) {
                Log.w("MainActivity", "writeFileBytesViaSaf: file $filePath is not under tree $folderTreeUri")
                return false
            }

            val relativePath = if (canonicalFile == canonicalBase) {
                ""
            } else {
                canonicalFile.removePrefix("$canonicalBase/")
            }

            val childDocId = if (relativePath.isEmpty()) treeDocId else "$treeDocId/$relativePath"
            val childUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childDocId)

            val tempFile = File(tempFilePath)
            if (!tempFile.exists()) {
                Log.w("MainActivity", "writeFileBytesViaSaf: temp file not found: $tempFilePath")
                return false
            }

            // Stream in fixed-size chunks: hi-res/DSD files can be hundreds of
            // MB, and readBytes() would need the whole file as one contiguous
            // heap array (OutOfMemoryError kills the process — it is an Error,
            // not an Exception, so the catch below must also cover Throwable).
            contentResolver.openOutputStream(childUri, "wt")?.use { output ->
                tempFile.inputStream().use { input ->
                    val buffer = ByteArray(1024 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        output.write(buffer, 0, read)
                    }
                    output.flush()
                }
            } ?: run {
                Log.w("MainActivity", "writeFileBytesViaSaf: failed to open output stream for $childUri")
                return false
            }

            tempFile.delete()
            true
        } catch (e: Throwable) {
            Log.w("MainActivity", "writeFileBytesViaSaf failed: ${e.message}", e)
            false
        }
    }

    /**
     * Copies a content:// document into a private, uniquely named cache file so
     * the Rust tagger can open it by path. The shared playback staging cache is
     * deliberately not reused: editing mutates this copy, and a cached playback
     * file must never be modified in place.
     */
    private fun stageContentUriForEdit(uriString: String, extensionHint: String?): Map<String, Any?> {
        val uri = Uri.parse(uriString)
        val stagingDir = File(cacheDir, "metadata_edits")
        val stagedFile = try {
            stagingDir.mkdirs()
            pruneMetadataEditStaging(stagingDir)
            val extension = resolveStagedExtension(contentResolver, uri, extensionHint)
            File(stagingDir, "${stagedUriHash(uriString)}-${UUID.randomUUID()}.$extension")
        } catch (e: Exception) {
            Log.w("MainActivity", "stageContentUriForEdit: could not prepare staging: ${e.message}", e)
            return mapOf("path" to null, "reason" to "failed")
        }

        return try {
            val input = contentResolver.openInputStream(uri)
            if (input == null) {
                mapOf("path" to null, "reason" to "not_found")
            } else {
                input.use { source ->
                    stagedFile.outputStream().use { target ->
                        copyStream(source, target)
                    }
                }
                if (stagedFile.length() <= 0L) {
                    stagedFile.delete()
                    mapOf("path" to null, "reason" to "failed")
                } else {
                    mapOf("path" to stagedFile.absolutePath, "reason" to null)
                }
            }
        } catch (e: java.io.FileNotFoundException) {
            stagedFile.delete()
            Log.w("MainActivity", "stageContentUriForEdit: not found: $uriString (${e.message})")
            mapOf("path" to null, "reason" to "not_found")
        } catch (e: SecurityException) {
            stagedFile.delete()
            Log.w("MainActivity", "stageContentUriForEdit: no access: $uriString (${e.message})")
            mapOf("path" to null, "reason" to "no_access")
        } catch (e: Exception) {
            stagedFile.delete()
            Log.w("MainActivity", "stageContentUriForEdit failed: ${e.message}", e)
            mapOf("path" to null, "reason" to "failed")
        }
    }

    /** Streams an edited cache copy back over the original document URI. */
    private fun writeBytesToContentUri(uriString: String, tempFilePath: String): Map<String, Any?> {
        val tempFile = File(tempFilePath)
        if (!tempFile.exists()) {
            return mapOf("success" to false, "reason" to "failed")
        }
        val uri = Uri.parse(uriString)

        return try {
            val output = openContentUriOutputStream(uri)
            if (output == null) {
                mapOf("success" to false, "reason" to "failed")
            } else {
                output.use { target ->
                    tempFile.inputStream().use { source ->
                        copyStream(source, target)
                    }
                }
                mapOf("success" to true, "reason" to "ok")
            }
        } catch (e: java.io.FileNotFoundException) {
            Log.w("MainActivity", "writeBytesToContentUri: not found: $uriString (${e.message})")
            mapOf("success" to false, "reason" to "not_found")
        } catch (e: SecurityException) {
            Log.w("MainActivity", "writeBytesToContentUri: no access: $uriString (${e.message})")
            mapOf("success" to false, "reason" to "no_access")
        } catch (e: Exception) {
            Log.w("MainActivity", "writeBytesToContentUri failed: ${e.message}", e)
            mapOf("success" to false, "reason" to "failed")
        }
    }

    /**
     * "wt" truncates before writing, but a few document providers only accept
     * "w". A genuinely missing document fails again on the retry and is
     * reported as not_found by the caller.
     */
    private fun openContentUriOutputStream(uri: Uri): OutputStream? {
        return try {
            contentResolver.openOutputStream(uri, "wt")
        } catch (e: IllegalArgumentException) {
            contentResolver.openOutputStream(uri, "w")
        } catch (e: java.io.FileNotFoundException) {
            contentResolver.openOutputStream(uri, "w")
        }
    }

    private fun copyStream(source: InputStream, target: OutputStream) {
        val buffer = ByteArray(1024 * 1024)
        while (true) {
            val read = source.read(buffer)
            if (read < 0) break
            target.write(buffer, 0, read)
        }
        target.flush()
    }

    /** Clear edit copies left behind by crashes; 24h is far beyond one save. */
    private fun pruneMetadataEditStaging(stagingDir: File) {
        val cutoff = System.currentTimeMillis() - 24 * 60 * 60 * 1000L
        stagingDir.listFiles()?.forEach { file ->
            if (file.isFile && file.lastModified() < cutoff) {
                file.delete()
            }
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }

        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        return powerManager?.isIgnoringBatteryOptimizations(packageName) ?: false
    }

    private fun requestIgnoreBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }

        try {
            val settingsIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(settingsIntent)
            return true
        } catch (e: Exception) {
            Log.w("MainActivity", "Failed to open battery optimization settings", e)
            return false
        }
    }

    // Whether this build declares MANAGE_EXTERNAL_STORAGE at all (the `full`
    // flavor does; the `play` flavor ships without it). UI for granting the
    // permission must be hidden when it can never be granted.
    private fun isAllFilesAccessSupported(): Boolean {
        return try {
            val flags = PackageManager.GET_PERMISSIONS
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(flags.toLong()))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, flags)
            }
            info.requestedPermissions?.contains(Manifest.permission.MANAGE_EXTERNAL_STORAGE) == true
        } catch (e: Exception) {
            Log.w("MainActivity", "isAllFilesAccessSupported() failed: ${e.message}")
            false
        }
    }

    // All Files Access (MANAGE_EXTERNAL_STORAGE): raw filesystem reads on every volume,
    // i.e. the UAPP/Neutron-style scanning precondition. Below Android 11 the legacy
    // storage permissions already give equivalent broad read access.
    private fun hasAllFilesAccess(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                Environment.isExternalStorageManager()
            } catch (e: Exception) {
                Log.w("MainActivity", "isExternalStorageManager() failed: ${e.message}")
                false
            }
        } else {
            checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    private fun openAllFilesAccessSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return false
        }
        return try {
            var intent = Intent(
                Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:$packageName"),
            )
            try {
                startActivity(intent)
                return true
            } catch (e: Exception) {
                Log.w("MainActivity", "App-specific all-files settings screen unavailable, trying global")
            }
            intent = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Failed to open all-files-access settings", e)
            false
        }
    }

    private fun readTextDocument(uriString: String): String {
        android.util.Log.d("MainActivity", "[readTextDocument] Input URI: $uriString")
        val uri = Uri.parse(uriString)
        android.util.Log.d("MainActivity", "[readTextDocument] Parsed URI: $uri")
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            ?: throw IllegalStateException("Unable to open input stream")

        android.util.Log.d("MainActivity", "[readTextDocument] Read ${bytes.size} bytes")
        if (bytes.size >= 3 &&
            bytes[0] == 0xEF.toByte() &&
            bytes[1] == 0xBB.toByte() &&
            bytes[2] == 0xBF.toByte()
        ) {
            android.util.Log.d("MainActivity", "[readTextDocument] Detected UTF-8 BOM")
            return String(bytes.copyOfRange(3, bytes.size), Charsets.UTF_8)
        }
        return String(bytes, Charsets.UTF_8)
    }

    private fun writeTextDocument(uriString: String, content: String): Boolean {
        android.util.Log.d("MainActivity", "[writeTextDocument] Input URI: $uriString")
        android.util.Log.d("MainActivity", "[writeTextDocument] Content length: ${content.length}")
        val uri = Uri.parse(uriString)
        android.util.Log.d("MainActivity", "[writeTextDocument] Parsed URI: $uri")
        contentResolver.openOutputStream(uri, "wt")?.use { output ->
            output.write(content.toByteArray(Charsets.UTF_8))
            output.flush()
            android.util.Log.d("MainActivity", "[writeTextDocument] Write successful")
            return true
        }
        android.util.Log.e("MainActivity", "[writeTextDocument] Failed to open output stream")
        return false
    }

    // Phase 1: Fast Scan (Filesystem only)
    private data class TreeDocEntry(
        val documentId: String,
        val name: String,
        val mimeType: String?,
        val size: Long,
        val lastModified: Long,
        val relativePath: String,
    )

    private data class TreeWalkResult(
        val entries: List<TreeDocEntry>,
        // False when the tree root itself could not be queried (permission
        // revoked, volume unplugged, provider gone). Callers must keep the
        // existing library rows instead of treating this as an empty folder.
        val rootAccessible: Boolean,
        // False when at least one subdirectory could not be listed. The walk is
        // still useful, but absence from the result does not prove deletion.
        val complete: Boolean,
    )

    // Walks a granted SAF tree with one contentResolver.query() per directory
    // (single IPC returning all columns) instead of per-attribute DocumentFile
    // calls. .nomedia short-circuits a subtree when [respectNomedia] is true.
    private fun listTreeDocuments(
        uriString: String,
        respectNomedia: Boolean,
    ): TreeWalkResult {
        val treeUri = Uri.parse(uriString)
        val rootDocId = try {
            DocumentsContract.getTreeDocumentId(treeUri)
        } catch (e: Exception) {
            Log.w("MainActivity", "SAF tree id unavailable for '$uriString': ${e.message}", e)
            return TreeWalkResult(emptyList(), rootAccessible = false, complete = false)
        }
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        val result = mutableListOf<TreeDocEntry>()
        val visited = HashSet<String>()
        var dirCount = 0
        var rootAccessible = true
        var complete = true

        fun scanDir(docId: String, relativePath: String, isRoot: Boolean) {
            if (!visited.add(docId)) return
            dirCount++
            val childrenUri = try {
                DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, docId)
            } catch (e: Exception) {
                Log.w("MainActivity", "SAF child URI failed for $docId: ${e.message}", e)
                if (isRoot) rootAccessible = false
                complete = false
                return
            }
            val entries = mutableListOf<TreeDocEntry>()
            var hasNomedia = false
            var dirListed = false
            try {
                val cursor = contentResolver.query(childrenUri, projection, null, null, null)
                if (cursor == null) {
                    Log.w("MainActivity", "SAF query null cursor: $childrenUri")
                } else {
                    cursor.use { c ->
                        // Providers can return an empty or partial cursor without
                        // throwing. It must not be used as evidence of deletion.
                        val extras = c.extras
                        if (extras.getBoolean(DocumentsContract.EXTRA_LOADING) ||
                            extras.containsKey(DocumentsContract.EXTRA_ERROR)
                        ) {
                            complete = false
                        }
                        val idIdx = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                        val nameIdx = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                        val mimeIdx = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
                        val sizeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
                        val modIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
                        while (c.moveToNext()) {
                            val name = c.getString(nameIdx)
                            val childDocId = c.getString(idIdx)
                            val mimeType = c.getString(mimeIdx)
                            if (name.isNullOrEmpty() || childDocId.isNullOrEmpty() || mimeType.isNullOrEmpty()) {
                                complete = false
                                continue
                            }
                            if (respectNomedia && name == ".nomedia") hasNomedia = true
                            entries.add(
                                TreeDocEntry(
                                    documentId = childDocId,
                                    name = name,
                                    mimeType = mimeType,
                                    size = if (sizeIdx >= 0 && !c.isNull(sizeIdx)) c.getLong(sizeIdx) else 0L,
                                    lastModified = if (modIdx >= 0 && !c.isNull(modIdx)) c.getLong(modIdx) else 0L,
                                    relativePath = relativePath,
                                ),
                            )
                        }
                    }
                    dirListed = true
                }
            } catch (e: Exception) {
                Log.w("MainActivity", "listTreeDocuments query failed: ${e.message}", e)
            }
            if (!dirListed) {
                if (isRoot) rootAccessible = false
                complete = false
                return
            }
            if (isRoot && complete && entries.isEmpty()) {
                // Some providers return an empty children cursor for a stale
                // tree URI. Confirm the root still exists before pruning rows.
                rootAccessible = try {
                    val rootUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                    val rootProjection = arrayOf(DocumentsContract.Document.COLUMN_MIME_TYPE)
                    contentResolver.query(rootUri, rootProjection, null, null, null)?.use { c ->
                        val extras = c.extras
                        !extras.getBoolean(DocumentsContract.EXTRA_LOADING) &&
                            !extras.containsKey(DocumentsContract.EXTRA_ERROR) &&
                            c.moveToFirst() &&
                            c.getString(c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)) ==
                            DocumentsContract.Document.MIME_TYPE_DIR
                    } == true
                } catch (e: Exception) {
                    Log.w("MainActivity", "SAF empty-root confirmation failed: ${e.message}", e)
                    false
                }
                if (!rootAccessible) complete = false
                return
            }
            if (hasNomedia) return
            for (e in entries) {
                if (e.mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                    val childPath =
                        if (relativePath.isEmpty()) e.name else "$relativePath/${e.name}"
                    scanDir(e.documentId, childPath, isRoot = false)
                } else {
                    result.add(e)
                }
            }
        }

        scanDir(rootDocId, "", isRoot = true)
        Log.d(
            "MainActivity",
            "SAF tree walk '$uriString' rootDocId=$rootDocId dirs=$dirCount files=${result.size} " +
                "rootAccessible=$rootAccessible complete=$complete",
        )
        return TreeWalkResult(result, rootAccessible, complete)
    }

    private fun fastScanAudioFiles(
        uriString: String,
        filterNonMusicFilesAndFolders: Boolean
    ): Map<String, Any?> {
        val audioExtensions =
            setOf("mp3", "flac", "wav", "aac", "m4a", "ogg", "oga", "ogx", "opus", "wma", "alac", "aif", "aiff", "cue", "wv", "dsf", "dff")
        val treeUri = Uri.parse(uriString)
        val walk = listTreeDocuments(uriString, filterNonMusicFilesAndFolders)

        val files = walk.entries
            .filter { entry ->
                !filterNonMusicFilesAndFolders ||
                    entry.name.substringAfterLast('.', "").lowercase() in audioExtensions
            }
            .map { entry ->
                val extension = entry.name.substringAfterLast('.', "").lowercase()
                mapOf(
                    "uri" to DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.documentId).toString(),
                    "name" to entry.name,
                    "size" to entry.size,
                    "lastModified" to entry.lastModified,
                    "mimeType" to entry.mimeType,
                    "extension" to extension,
                    "relativeFolderPath" to entry.relativePath,
                )
            }

        return mapOf(
            "files" to files,
            "rootAccessible" to walk.rootAccessible,
            "complete" to walk.complete,
        )
    }

    private fun scanPlaylistFiles(
        uriString: String,
        filterNonMusicFilesAndFolders: Boolean
    ): List<Map<String, Any?>> {
        val playlistExtensions = setOf("m3u", "m3u8")
        val treeUri = Uri.parse(uriString)

        return listTreeDocuments(uriString, filterNonMusicFilesAndFolders).entries
            .filter { entry ->
                entry.name.substringAfterLast('.', "").lowercase() in playlistExtensions
            }
            .map { entry ->
                val extension = entry.name.substringAfterLast('.', "").lowercase()
                mapOf(
                    "uri" to DocumentsContract.buildDocumentUriUsingTree(treeUri, entry.documentId).toString(),
                    "name" to entry.name,
                    "size" to entry.size,
                    "lastModified" to entry.lastModified,
                    "extension" to extension,
                )
            }
    }

    // Phase 4: Metadata extraction is admitted by the shared Dart scheduler.
    // Each call runs at most `maxWorkers` retrievers (bounded 1..8); production
    // normally sends slices with maxWorkers=1 so scheduler permits equal native
    // concurrency, even across multiple scanner instances.
    private suspend fun extractMetadataForFiles(
        uris: List<String>,
        technicalOnly: Boolean = false,
        maxWorkers: Int = 1,
        requestId: String? = null,
    ): List<Map<String, Any?>> {
        if (uris.isEmpty()) return emptyList()
        val cancelFlag = requestId?.let { id ->
            metadataCancelFlags.putIfAbsent(id, AtomicBoolean(false))
        }
        try {
            if (cancelFlag?.get() == true) return emptyList()
            val workers = maxWorkers.coerceIn(1, 8)
            if (uris.size == 1 || workers == 1) {
                return extractMetadataChunk(uris, technicalOnly, cancelFlag)
            }

            val chunkCount = min(workers, uris.size).coerceAtLeast(1)
            val chunkSize = (uris.size + chunkCount - 1) / chunkCount
            val chunks = uris.chunked(chunkSize)
            Log.d(
                "MainActivity",
                "SAF metadata: files=${uris.size} parallelism=$chunkCount (scheduled)",
            )
            return coroutineScope {
                chunks.map { chunk ->
                    async(Dispatchers.IO) {
                        extractMetadataChunk(chunk, technicalOnly, cancelFlag)
                    }
                }.awaitAll().flatten()
            }
        } finally {
            if (requestId != null) metadataCancelFlags.remove(requestId)
        }
    }

    private fun extractSingleMetadata(
        uriString: String,
        technicalOnly: Boolean = false,
        cancelFlag: AtomicBoolean? = null,
    ): Map<String, Any?> {
        if (cancelFlag?.get() == true) return mapOf("uri" to uriString)
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, Uri.parse(uriString))
            readMetadataFields(retriever, uriString, technicalOnly)
        } catch (e: Exception) {
            mapOf("uri" to uriString)
        } finally {
            try { retriever.release() } catch (_: Exception) {}
        }
    }

    private fun extractMetadataChunk(
        uriStrings: List<String>,
        technicalOnly: Boolean = false,
        cancelFlag: AtomicBoolean? = null,
    ): List<Map<String, Any?>> {
        val retriever = MediaMetadataRetriever()
        val results = mutableListOf<Map<String, Any?>>()
        var perFileMs = 0L
        try {
            for (uriString in uriStrings) {
                if (cancelFlag?.get() == true) break
                val t0 = System.currentTimeMillis()
                try {
                    retriever.setDataSource(context, Uri.parse(uriString))
                    results.add(readMetadataFields(retriever, uriString, technicalOnly))
                } catch (e: Exception) {
                    results.add(mapOf("uri" to uriString))
                }
                perFileMs += System.currentTimeMillis() - t0
            }
        } finally {
            try { retriever.release() } catch (_: Exception) {}
        }
        if (uriStrings.isNotEmpty()) {
            Log.d("MainActivity", "SAF metadata chunk: files=${uriStrings.size} perFileAvg=${perFileMs / uriStrings.size}ms")
        }
        return results
    }

    private fun readMetadataFields(
        retriever: MediaMetadataRetriever,
        uriString: String,
        technicalOnly: Boolean = false,
    ): Map<String, Any?> {
        val metadata = mutableMapOf<String, Any?>("uri" to uriString)

        if (!technicalOnly) {
            metadata["title"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)
            metadata["artist"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
            metadata["album"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM)
            metadata["albumArtist"] = extractMetadataByKeyName(retriever, "METADATA_KEY_ALBUMARTIST")
            val (trackNumber, trackTotal) = parseMetadataNumberPair(
                extractMetadataByKeyName(retriever, "METADATA_KEY_CD_TRACK_NUMBER")
            )
            metadata["trackNumber"] = trackNumber
            metadata["trackTotal"] = trackTotal
            val (discNumber, discTotal) = parseMetadataNumberPair(
                extractMetadataByKeyName(retriever, "METADATA_KEY_DISC_NUMBER")
            )
            metadata["discNumber"] = discNumber
            metadata["discTotal"] = discTotal
            metadata["genre"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE)
                ?.takeIf { it.isNotBlank() }
            metadata["year"] = parseMetadataNumber(
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)
            )
        }
        metadata["bitrate"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)
        metadata["mimeType"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val sampleRateStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_SAMPLERATE)
            if (sampleRateStr != null) {
                metadata["sampleRate"] = sampleRateStr.toIntOrNull()
            }

            val bitDepthStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITS_PER_SAMPLE)
            if (bitDepthStr != null) {
                metadata["bitDepth"] = bitDepthStr.toIntOrNull()
            }
        }

        val durationStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
        if (durationStr != null) {
            metadata["duration"] = durationStr.toLongOrNull()
        }

        metadata["metadataRead"] = true
        return metadata
    }

    private fun extractEmbeddedArtwork(uriString: String): ByteArray? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, Uri.parse(uriString))
            retriever.embeddedPicture
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
                // Ignore
            }
        }
    }

    private fun extractMetadataByKeyName(
        retriever: MediaMetadataRetriever,
        keyName: String
    ): String? {
        return try {
            val key = MediaMetadataRetriever::class.java.getField(keyName).getInt(null)
            retriever.extractMetadata(key)
        } catch (_: Exception) {
            null
        }
    }

    private fun parseMetadataNumber(rawValue: String?): Int? {
        if (rawValue.isNullOrBlank()) return null
        val match = Regex("""\d+""").find(rawValue) ?: return null
        val value = match.value.toIntOrNull() ?: return null
        return if (value > 0) value else null
    }

    private fun queryMediaStoreCursor(
        collection: Uri,
        projection: Array<String>,
        selection: String?,
        selectionArgs: Array<String>?,
    ): Cursor {
        val cursor = checkNotNull(
            contentResolver.query(collection, projection, selection, selectionArgs, null)
        ) { "MediaStore returned no cursor for $collection" }
        try {
            val extras = cursor.extras
            check(!extras.getBoolean(DocumentsContract.EXTRA_LOADING) &&
                !extras.containsKey(DocumentsContract.EXTRA_ERROR)) {
                "MediaStore returned an incomplete cursor for $collection"
            }
            return cursor
        } catch (e: Exception) {
            cursor.close()
            throw e
        }
    }

    private fun queryMediaStoreAudio(folderPaths: List<String>, volumeName: String? = null): List<Map<String, Any?>> {
        val startedAt = System.nanoTime()
        val result = mutableListOf<Map<String, Any?>>()
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(volumeName ?: MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.ALBUM_ARTIST,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.COMPOSER,
        )

        val folderScope = MediaStoreFolderScope(folderPaths)
        val selection = folderScope.selection(MediaStore.Audio.Media.DATA)
        val selectionArgs = selection?.let { folderScope.args.toTypedArray() }

        val seenPaths = HashSet<String>()
        try {
            val extendedProjection = projection + arrayOf("samplerate", "bits_per_sample")
            val audioCursor = try {
                queryMediaStoreCursor(collection, extendedProjection, selection, selectionArgs)
            } catch (e: Exception) {
                // Some OEM providers reject unknown MediaStore audio columns.
                Log.w("MainActivity", "Extended audio projection unsupported; using fallback", e)
                queryMediaStoreCursor(collection, projection, selection, selectionArgs)
            }
            audioCursor.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
                val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
                val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
                val albumArtistCol = cursor.getColumnIndex(MediaStore.Audio.Media.ALBUM_ARTIST)
                val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
                val trackCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
                val yearCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
                val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
                val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
                val dateModCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
                val dateAddedCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
                val sampleRateCol = cursor.getColumnIndex("samplerate")
                val bitDepthCol = cursor.getColumnIndex("bits_per_sample")

                while (cursor.moveToNext()) {
                    val data = cursor.getString(dataCol) ?: continue
                    if (!folderScope.contains(data)) continue
                    seenPaths.add(data)
                    val extension = data.substringAfterLast('.', "").lowercase()

                    val id = cursor.getLong(idCol)
                    val contentUri = ContentUris.withAppendedId(collection, id).toString()

                    val duration = cursor.getLong(durationCol)
                    val size = cursor.getLong(sizeCol)

                    val rawTrack = cursor.getInt(trackCol)
                    val trackNumber = rawTrack % 1000
                    val discNumber = rawTrack / 1000
                    val sampleRate = if (sampleRateCol >= 0) {
                        cursor.getInt(sampleRateCol).takeIf { it > 0 }
                    } else {
                        null
                    }
                    val bitDepth = if (bitDepthCol >= 0) {
                        cursor.getInt(bitDepthCol).takeIf { it > 0 }
                    } else {
                        null
                    }

                    result.add(mapOf(
                        "uri" to contentUri,
                        "filePath" to data,
                        "name" to (data.substringAfterLast('/', "")),
                        "title" to (cursor.getString(titleCol) ?: ""),
                        "artist" to (cursor.getString(artistCol) ?: ""),
                        "album" to (cursor.getString(albumCol) ?: ""),
                        "albumArtist" to (if (albumArtistCol >= 0) cursor.getString(albumArtistCol) else null),
                        "duration" to duration,
                        "trackNumber" to (if (trackNumber > 0) trackNumber else null),
                        "discNumber" to (if (discNumber > 0) discNumber else null),
                        "year" to (cursor.getInt(yearCol).takeIf { it > 0 }),
                        "mimeType" to (cursor.getString(mimeCol)),
                        "extension" to extension,
                        "size" to size,
                        "lastModified" to (cursor.getLong(dateModCol) * 1000L),
                        "dateAdded" to (cursor.getLong(dateAddedCol) * 1000L),
                        "bitrate" to (if (duration > 0 && size > 0)
                            (size * 8_000.0 / duration).toLong().toString() else null),
                        "sampleRate" to sampleRate,
                        "bitDepth" to bitDepth,
                    ))
                }
            }

            // DSD (.dsf/.dff/.wv) is not classified as audio by some OEM
            // MediaScanners (ColorOS/Oppo/Realme, HiOS/Tecno/Infinix), so it
            // never reaches MediaStore.Audio.Media and the default scan drops
            // it. Pull these from the Files collection and merge, deduping by
            // filesystem path against the audio rows already collected.
            val dsdExtPatterns = listOf("%.dsf", "%.dff", "%.wv")
            val dsdExtSelection = dsdExtPatterns.joinToString(" OR ") {
                "${MediaStore.Files.FileColumns.DATA} LIKE ?"
            }
            val dsdSelection = folderScope.selection(MediaStore.Files.FileColumns.DATA)
                ?.let { "($it) AND ($dsdExtSelection)" } ?: dsdExtSelection
            val dsdSelectionArgs = (folderScope.args + dsdExtPatterns).toTypedArray()
            val dsdCollection =
                MediaStore.Files.getContentUri(volumeName ?: MediaStore.VOLUME_EXTERNAL)
            val dsdProjection = arrayOf(
                MediaStore.Files.FileColumns._ID,
                MediaStore.Files.FileColumns.DATA,
                MediaStore.Files.FileColumns.MIME_TYPE,
                MediaStore.Files.FileColumns.SIZE,
                MediaStore.Files.FileColumns.DATE_MODIFIED,
                MediaStore.Files.FileColumns.DATE_ADDED,
            )
            queryMediaStoreCursor(dsdCollection, dsdProjection, dsdSelection, dsdSelectionArgs).use { c ->
                val dIdCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
                val dDataCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATA)
                val dMimeCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
                val dSizeCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
                val dModCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
                val dAddedCol = c.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_ADDED)
                while (c.moveToNext()) {
                    val data = c.getString(dDataCol) ?: continue
                    if (!folderScope.contains(data)) continue
                    if (!seenPaths.add(data)) continue
                    val contentUri = ContentUris.withAppendedId(
                        dsdCollection, c.getLong(dIdCol)
                    ).toString()
                    result.add(mapOf(
                        "uri" to contentUri,
                        "filePath" to data,
                        "name" to (data.substringAfterLast('/', "")),
                        "title" to "",
                        "artist" to "",
                        "album" to "",
                        "albumArtist" to null,
                        "duration" to 0L,
                        "trackNumber" to null,
                        "discNumber" to null,
                        "year" to null,
                        "mimeType" to (if (!c.isNull(dMimeCol)) c.getString(dMimeCol) else null),
                        "extension" to data.substringAfterLast('.', "").lowercase(),
                        "size" to c.getLong(dSizeCol),
                        "lastModified" to (c.getLong(dModCol) * 1000L),
                        "dateAdded" to (c.getLong(dAddedCol) * 1000L),
                        "bitrate" to null,
                    ))
                }
            }
        } catch (e: Exception) {
            Log.w("MainActivity", "MediaStore audio query failed: ${e.message}", e)
            // Do not return a partial result or let reconciliation mask a
            // provider failure. The channel forwards this to the SAF fallback.
            throw e
        }

        // Reconciliation walk: some OEM MediaScanners (MIUI/HyperOS, Vivo/
        // Funtouch, Honor) never index DSD into Audio.Media OR the Files
        // collection, so both queries above come back empty for .dsf/.dff/.wv
        // while FLAC scans fine. Stat-only raw walk recovers exactly those
        // files (readable paths only; primary always, removable under All
        // Files Access or a legacy grant) and a fire-and-forget scanFile lets
        // the indexer catch up for future scans.
        try {
            val missing = DsdReconciliation.findUnindexedDsdFiles(folderPaths, seenPaths)
            for (f in missing) {
                val data = f.absolutePath
                if (!seenPaths.add(data)) continue
                result.add(mapOf(
                    "uri" to "file://$data",
                    "filePath" to data,
                    "name" to f.name,
                    "title" to "",
                    "artist" to "",
                    "album" to "",
                    "albumArtist" to null,
                    "duration" to 0L,
                    "trackNumber" to null,
                    "discNumber" to null,
                    "year" to null,
                    "mimeType" to null,
                    "extension" to f.extension.lowercase(),
                    "size" to f.length(),
                    "lastModified" to f.lastModified(),
                    "dateAdded" to f.lastModified(),
                    "bitrate" to null,
                ))
            }
            if (missing.isNotEmpty()) {
                Log.d("MainActivity", "DSD reconciliation walk found ${missing.size} unindexed file(s)")
                healMediaStoreIndex(missing.map { it.absolutePath })
            }
        } catch (e: Exception) {
            Log.w("MainActivity", "DSD reconciliation walk failed: ${e.message}", e)
        }

        val elapsedMs = (System.nanoTime() - startedAt) / 1_000_000
        Log.d("MainActivity", "MediaStore audio query + DSD reconciliation returned ${result.size} rows in ${elapsedMs}ms")
        return result
    }

    /**
     * Best-effort index heal: ask MediaScanner to pick up files it missed.
     * OEMs that hard-skip DSD at the MIME layer will keep skipping — this is
     * a bonus, the reconciliation walk already covers correctness.
     */
    private fun healMediaStoreIndex(paths: List<String>) {
        if (paths.isEmpty()) return
        try {
            MediaScannerConnection.scanFile(
                applicationContext,
                paths.toTypedArray(),
                null,
                null,
            )
        } catch (e: Exception) {
            Log.w("MainActivity", "MediaScanner heal failed: ${e.message}")
        }
    }

    private fun queryMediaStoreNonAudio(folderPaths: List<String>, volumeName: String? = null): List<Map<String, Any?>> {
        val result = mutableListOf<Map<String, Any?>>()

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return result
        }

        val collection = MediaStore.Files.getContentUri(volumeName ?: MediaStore.VOLUME_EXTERNAL)

        val projection = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.DATA,
            MediaStore.Files.FileColumns.MIME_TYPE,
            MediaStore.Files.FileColumns.SIZE,
            MediaStore.Files.FileColumns.DATE_MODIFIED,
            MediaStore.Files.FileColumns.DISPLAY_NAME,
        )

        val nonAudioExtensions = setOf("cue", "log", "txt", "m3u", "m3u8")

        val folderScope = MediaStoreFolderScope(folderPaths)
        val extSelection = nonAudioExtensions.joinToString(" OR ") {
            "${MediaStore.Files.FileColumns.DATA} LIKE ?"
        }
        val selection = folderScope.selection(MediaStore.Files.FileColumns.DATA)
            ?.let { "($it) AND ($extSelection)" } ?: extSelection
        val selectionArgs = (folderScope.args + nonAudioExtensions.map { "%.$it" }).toTypedArray()

        try {
            queryMediaStoreCursor(collection, projection, selection, selectionArgs).use { cursor ->
                val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATA)
                val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
                val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
                val dateModCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
                val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)

                while (cursor.moveToNext()) {
                    val data = cursor.getString(dataCol) ?: continue
                    if (!folderScope.contains(data)) continue
                    val extension = data.substringAfterLast('.', "").lowercase()
                    if (extension !in nonAudioExtensions) continue

                    result.add(mapOf(
                        "filePath" to data,
                        "name" to (cursor.getString(nameCol) ?: ""),
                        "extension" to extension,
                        "size" to cursor.getLong(sizeCol),
                        "lastModified" to (cursor.getLong(dateModCol) * 1000L),
                        "mimeType" to cursor.getString(mimeCol),
                    ))
                }
            }
        } catch (e: Exception) {
            Log.w("MainActivity", "MediaStore non-audio query failed: ${e.message}", e)
            throw e
        }

        return result
    }

    private fun queryMediaStoreDeletions(filePaths: List<String>, volumeName: String? = null): List<String> {
        if (filePaths.isEmpty()) return emptyList()

        val existingPaths = mutableSetOf<String>()
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(volumeName ?: MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

        val projection = arrayOf(MediaStore.Audio.Media.DATA)

        try {
            contentResolver.query(collection, projection, null, null, null)?.use { cursor ->
                val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
                while (cursor.moveToNext()) {
                    cursor.getString(dataCol)?.let { existingPaths.add(it) }
                }
            }
        } catch (e: Exception) {
            Log.w("MainActivity", "MediaStore deletion check failed: ${e.message}", e)
            return emptyList()
        }

        val deleted = filePaths.filter { !existingPaths.contains(it) }
        // DSD isn't indexed in Audio.Media on some OEMs, so it is always absent
        // here. Confirm via the filesystem before declaring a DSD file deleted.
        val dsdExtensions = setOf("dsf", "dff", "wv")
        return deleted.filterNot { path ->
            path.substringAfterLast('.', "").lowercase() in dsdExtensions &&
                java.io.File(path).exists()
        }
    }

    private fun registerMediaStoreObserver() {
        val notify = {
            try {
                mediaStoreEventSink?.success(mapOf("type" to "changed"))
            } catch (_: Exception) {}
        }
        if (mediaStoreContentObserver == null) {
            mediaStoreContentObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
                override fun onChange(selfChange: Boolean) {
                    super.onChange(selfChange)
                    notify()
                }
            }
            try {
                contentResolver.registerContentObserver(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    true,
                    mediaStoreContentObserver!!
                )
            } catch (e: Exception) {
                Log.w("MainActivity", "Audio observer registration failed: ${e.message}")
                mediaStoreContentObserver = null
            }
        }
        // Some DSD lands in the Files collection (never in Audio.Media on these
        // OEMs), so watch it too for live-change nudges.
        if (mediaFilesContentObserver == null) {
            val filesUri =
                MediaStore.Files.getContentUri(
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        MediaStore.VOLUME_EXTERNAL
                    } else {
                        "external"
                    }
                )
            mediaFilesContentObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
                override fun onChange(selfChange: Boolean) {
                    super.onChange(selfChange)
                    notify()
                }
            }
            try {
                contentResolver.registerContentObserver(filesUri, true, mediaFilesContentObserver!!)
            } catch (e: Exception) {
                Log.w("MainActivity", "Files observer registration failed: ${e.message}")
                mediaFilesContentObserver = null
            }
        }
        if (storageStateReceiver == null) {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    try {
                        mediaStoreEventSink?.success(
                            mapOf(
                                "type" to "storage",
                                "action" to intent?.action,
                            )
                        )
                    } catch (_: Exception) {}
                }
            }
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_MEDIA_MOUNTED)
                addAction(Intent.ACTION_MEDIA_UNMOUNTED)
                addAction(Intent.ACTION_MEDIA_EJECT)
                addAction(Intent.ACTION_MEDIA_REMOVED)
                addAction(Intent.ACTION_MEDIA_BAD_REMOVAL)
                addDataScheme("file")
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                } else {
                    registerReceiver(receiver, filter)
                }
                storageStateReceiver = receiver
            } catch (e: Exception) {
                Log.w("MainActivity", "Storage state receiver registration failed: ${e.message}")
            }
        }
    }

    private fun unregisterMediaStoreObserver() {
        mediaStoreContentObserver?.let {
            contentResolver.unregisterContentObserver(it)
        }
        mediaStoreContentObserver = null
        mediaFilesContentObserver?.let {
            contentResolver.unregisterContentObserver(it)
        }
        mediaFilesContentObserver = null
        storageStateReceiver?.let {
            unregisterReceiverSafely(it)
        }
        storageStateReceiver = null
    }

    private fun readSiblingLyrics(audioUriString: String): Map<String, String>? {
        return try {
            val audioUri = Uri.parse(audioUriString)
            when (audioUri.scheme) {
                "content" -> readSiblingLyricsFromContentUri(audioUri)
                "file" -> readSiblingLyricsFromFilePath(audioUri.path)
                null, "" -> readSiblingLyricsFromFilePath(audioUriString)
                else -> null
            }
        } catch (e: Exception) {
            android.util.Log.w("FlickLyrics", "readSiblingLyrics failed for $audioUriString: ${e.message}")
            null
        }
    }

    private val siblingArtworkStems = listOf("cover", "folder", "album", "albumart", "front")
    private val siblingArtworkExtensions = setOf("jpg", "jpeg", "png", "webp", "gif", "bmp")

    private fun readSiblingArtwork(sourceUriString: String): ByteArray? {
        return try {
            val sourceUri = Uri.parse(sourceUriString)
            when (sourceUri.scheme) {
                "content" -> readSiblingArtworkFromContentUri(sourceUri)
                "file" -> readSiblingArtworkFromFilePath(sourceUri.path)
                null, "" -> readSiblingArtworkFromFilePath(sourceUriString)
                else -> null
            }
        } catch (e: Exception) {
            android.util.Log.w("FlickArtwork", "readSiblingArtwork failed for $sourceUriString: ${e.message}")
            null
        }
    }

    private fun readSiblingArtworkFromContentUri(audioUri: Uri): ByteArray? {
        val authority = audioUri.authority ?: return null
        val documentId = try {
            DocumentsContract.getDocumentId(audioUri)
        } catch (e: Exception) {
            return null
        }
        val slashIndex = documentId.lastIndexOf('/')
        if (slashIndex <= 0) return null
        val parentDocumentId = documentId.substring(0, slashIndex)

        val childrenUri = try {
            DocumentsContract.buildChildDocumentsUri(authority, parentDocumentId)
        } catch (e: Exception) {
            return null
        }

        contentResolver.query(
            childrenUri,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            ),
            null,
            null,
            null,
        )?.use { cursor ->
            val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            if (idIndex == -1 || nameIndex == -1) return null

            val matches = mutableListOf<Pair<String, String>>()
            while (cursor.moveToNext()) {
                val displayName = cursor.getString(nameIndex) ?: continue
                if (!isSiblingArtworkName(displayName)) continue
                val childDocumentId = cursor.getString(idIndex) ?: continue
                matches.add(displayName to childDocumentId)
            }
            matches.sortBy { it.first.lowercase() }

            for ((_, childDocumentId) in matches) {
                val childUri = DocumentsContract.buildDocumentUri(authority, childDocumentId)
                val bytes = readBytesFromUri(childUri)
                if (bytes != null && bytes.isNotEmpty()) return bytes
            }
        }

        return null
    }

    private fun readSiblingArtworkFromFilePath(audioPath: String?): ByteArray? {
        if (audioPath.isNullOrBlank()) return null
        val parent = java.io.File(audioPath).parentFile ?: return null
        val covers = parent.listFiles()
            ?.filter { it.isFile && isSiblingArtworkName(it.name) }
            ?.sortedBy { it.name.lowercase() }
            ?: return null

        for (cover in covers) {
            try {
                return cover.readBytes()
            } catch (_: Exception) {
                // try the next candidate
            }
        }
        return null
    }

    private fun isSiblingArtworkName(name: String): Boolean {
        val dot = name.lastIndexOf('.')
        if (dot <= 0) return false
        val stem = name.substring(0, dot).lowercase()
        if (!siblingArtworkExtensions.contains(name.substring(dot + 1).lowercase())) {
            return false
        }
        return siblingArtworkStems.any { stem == it || stem.startsWith("$it.") }
    }

    private fun readBytesFromUri(uri: Uri): ByteArray? {
        return try {
            contentResolver.openInputStream(uri)?.use { it.readBytes() }
        } catch (_: Exception) {
            null
        }
    }

    private fun readEmbeddedLyrics(audioUriString: String): Map<String, String>? {
        val retriever = MediaMetadataRetriever()
        return try {
            val uri = Uri.parse(audioUriString)

            val handledByUri = when (uri.scheme) {
                "content", "file" -> {
                    retriever.setDataSource(this, uri)
                    true
                }
                else -> false
            }

            if (!handledByUri) {
                retriever.setDataSource(audioUriString)
            }

            val lyricKey = try {
                MediaMetadataRetriever::class.java.getField("METADATA_KEY_LYRIC").getInt(null)
            } catch (_: Exception) {
                null
            }

            val lyricText = lyricKey?.let { retriever.extractMetadata(it) }
            if (lyricText.isNullOrBlank()) {
                val id3Lyrics = parseId3EmbeddedLyrics(audioUriString)
                if (!id3Lyrics.isNullOrBlank()) {
                    mapOf(
                        "content" to id3Lyrics,
                        "source" to "embedded:id3",
                    )
                    } else {
                        val flacVorbisLyrics = parseFlacVorbisLyrics(audioUriString)
                        if (!flacVorbisLyrics.isNullOrBlank()) {
                            mapOf(
                                "content" to flacVorbisLyrics,
                                "source" to "embedded:vorbis",
                            )
                        } else {
                            val mp4Lyrics = parseMp4Lyrics(audioUriString)
                            if (!mp4Lyrics.isNullOrBlank()) {
                                mapOf(
                                    "content" to mp4Lyrics,
                                    "source" to "embedded:mp4",
                                )
                            } else {
                                // ponytail: covers ID3/FLAC/MP4/Ogg; WMA and APE tags not parsed
                                val oggLyrics = parseOggLyrics(audioUriString)
                                if (!oggLyrics.isNullOrBlank()) {
                                    mapOf(
                                        "content" to oggLyrics,
                                        "source" to "embedded:ogg",
                                    )
                                } else {
                                    null
                                }
                            }
                        }
                    }
            } else {
                mapOf(
                    "content" to lyricText,
                    "source" to "embedded",
                )
            }
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun parseId3EmbeddedLyrics(audioUriString: String): String? {
        return openAudioInputStream(audioUriString)?.use { input ->
            val header = ByteArray(10)
            if (!readExact(input, header)) return@use null
            if (header[0] != 'I'.code.toByte() ||
                header[1] != 'D'.code.toByte() ||
                header[2] != '3'.code.toByte()
            ) {
                return@use null
            }

            val version = header[3].toInt() and 0xFF
            val flags = header[5].toInt() and 0xFF
            val tagSize = readSynchsafeInt(header, 6)
            if (tagSize <= 0) return@use null

            val tagBody = ByteArray(tagSize)
            if (!readExact(input, tagBody)) return@use null

            val unsyncFlagSet = (flags and 0x80) != 0
            val data = if (unsyncFlagSet) deUnsynchronize(tagBody) else tagBody

            when (version) {
                2 -> parseId3v22Lyrics(data)
                3, 4 -> parseId3v23Or24Lyrics(data, version, flags)
                else -> null
            }
        }
    }

    private fun parseId3v22Lyrics(data: ByteArray): String? {
        var pos = 0
        var bestSync: String? = null
        var bestUnsync: String? = null

        while (pos + 6 <= data.size) {
            val id = String(data, pos, 3, Charsets.ISO_8859_1)
            if (id.all { it == '\u0000' }) break

            val frameSize =
                ((data[pos + 3].toInt() and 0xFF) shl 16) or
                ((data[pos + 4].toInt() and 0xFF) shl 8) or
                (data[pos + 5].toInt() and 0xFF)
            pos += 6
            if (frameSize <= 0 || pos + frameSize > data.size) break

            val frameData = data.copyOfRange(pos, pos + frameSize)
            when (id) {
                "SLT" -> {
                    val parsed = parseSyltFrame(frameData)
                    if (!parsed.isNullOrBlank()) bestSync = parsed
                }
                "ULT" -> {
                    val parsed = parseUsltFrame(frameData)
                    if (!parsed.isNullOrBlank() && bestUnsync == null) {
                        bestUnsync = parsed
                    }
                }
            }
            pos += frameSize
        }

        return bestSync ?: bestUnsync
    }

    private fun parseId3v23Or24Lyrics(data: ByteArray, version: Int, flags: Int): String? {
        var pos = 0
        val extendedHeaderFlagSet = (flags and 0x40) != 0
        if (extendedHeaderFlagSet && data.size >= 4) {
            val extSize = if (version == 4) {
                readSynchsafeInt(data, 0)
            } else {
                readBigEndianInt(data, 0)
            }
            if (extSize > 0 && extSize < data.size) {
                pos = if (version == 3) 4 + extSize else extSize
            }
        }

        var bestSync: String? = null
        var bestUnsync: String? = null

        while (pos + 10 <= data.size) {
            val id = String(data, pos, 4, Charsets.ISO_8859_1)
            if (id.all { it == '\u0000' }) break

            val frameSize = if (version == 4) {
                readSynchsafeInt(data, pos + 4)
            } else {
                readBigEndianInt(data, pos + 4)
            }
            pos += 10
            if (frameSize <= 0 || pos + frameSize > data.size) break

            val frameData = data.copyOfRange(pos, pos + frameSize)
            when (id) {
                "SYLT" -> {
                    val parsed = parseSyltFrame(frameData)
                    if (!parsed.isNullOrBlank()) bestSync = parsed
                }
                "USLT" -> {
                    val parsed = parseUsltFrame(frameData)
                    if (!parsed.isNullOrBlank() && bestUnsync == null) {
                        bestUnsync = parsed
                    }
                }
            }
            pos += frameSize
        }

        return bestSync ?: bestUnsync
    }

    private fun parseUsltFrame(frameData: ByteArray): String? {
        if (frameData.size < 4) return null

        val encoding = frameData[0].toInt() and 0xFF
        val descriptorStart = 4 // 1-byte encoding + 3-byte language
        val termLen = nullTerminatorLength(encoding)
        val descriptorEnd = findTerminator(frameData, descriptorStart, encoding)
        val textStart = when {
            descriptorEnd >= 0 -> descriptorEnd + termLen
            else -> descriptorStart
        }
        if (textStart >= frameData.size) return null

        val raw = frameData.copyOfRange(textStart, frameData.size)
        val text = decodeId3Text(raw, encoding).trim()
        return text.ifBlank { null }
    }

    private fun parseSyltFrame(frameData: ByteArray): String? {
        if (frameData.size < 7) return null

        val encoding = frameData[0].toInt() and 0xFF
        val timestampFormat = frameData[4].toInt() and 0xFF
        val descriptorStart = 6 // + content type byte
        val termLen = nullTerminatorLength(encoding)
        val descriptorEnd = findTerminator(frameData, descriptorStart, encoding)
        var pos = if (descriptorEnd >= 0) descriptorEnd + termLen else descriptorStart
        if (pos >= frameData.size) return null

        val lines = mutableListOf<String>()
        while (pos < frameData.size) {
            val textEnd = findTerminator(frameData, pos, encoding)
            if (textEnd < 0) break

            val textBytes = frameData.copyOfRange(pos, textEnd)
            val text = decodeId3Text(textBytes, encoding).trim()
            pos = textEnd + termLen
            if (pos + 4 > frameData.size) break

            val timestamp = readBigEndianInt(frameData, pos)
            pos += 4
            if (text.isBlank()) continue

            val timeMs = when (timestampFormat) {
                1 -> timestamp // milliseconds
                else -> timestamp // fallback for MPEG frames or unknown
            }.coerceAtLeast(0)
            lines.add("${formatLrcTime(timeMs)}$text")
        }

        if (lines.isEmpty()) return null
        return lines.joinToString(separator = "\n")
    }

    private fun parseFlacVorbisLyrics(audioUriString: String): String? {
        return openAudioInputStream(audioUriString)?.use { input ->
            val signature = ByteArray(4)
            if (!readExact(input, signature)) return@use null
            if (!signature.contentEquals(byteArrayOf('f'.code.toByte(), 'L'.code.toByte(), 'a'.code.toByte(), 'C'.code.toByte()))) {
                return@use null
            }

            var isLastBlock = false
            while (!isLastBlock) {
                val header = input.read()
                if (header < 0) break

                isLastBlock = (header and 0x80) != 0
                val blockType = header and 0x7F
                val lengthBytes = ByteArray(3)
                if (!readExact(input, lengthBytes)) break
                val blockLength =
                    ((lengthBytes[0].toInt() and 0xFF) shl 16) or
                    ((lengthBytes[1].toInt() and 0xFF) shl 8) or
                    (lengthBytes[2].toInt() and 0xFF)

                if (blockLength < 0) break

                if (blockType == 4) {
                    val commentData = ByteArray(blockLength)
                    if (!readExact(input, commentData)) break
                    return@use parseVorbisCommentLyrics(commentData)
                } else {
                    if (!skipFully(input, blockLength.toLong())) break
                }
            }
            null
        }
    }

    private fun parseOggLyrics(audioUriString: String): String? {
        return openAudioInputStream(audioUriString)?.use { input ->
            val magic = ByteArray(4)
            if (!readExact(input, magic) || String(magic, Charsets.ISO_8859_1) != "OggS") {
                return@use null
            }

            var packetIndex = 0
            val packet = ByteArrayOutputStream()
            val pageHeader = ByteArray(23)
            while (true) {
                if (!readExact(input, pageHeader)) return@use null
                val segmentCount = pageHeader[22].toInt() and 0xFF
                if (segmentCount > 0) {
                    val segmentTable = ByteArray(segmentCount)
                    if (!readExact(input, segmentTable)) return@use null

                    for (i in 0 until segmentCount) {
                        val segmentLength = segmentTable[i].toInt() and 0xFF
                        val chunk = ByteArray(segmentLength)
                        if (!readExact(input, chunk)) return@use null
                        packet.write(chunk)

                        if (segmentLength < 255) {
                            // Packet 1 is the Vorbis/Opus comment header
                            if (packetIndex == 1) {
                                return@use parseVorbisCommentLyrics(packet.toByteArray())
                            }
                            packetIndex++
                            packet.reset()
                        }
                    }
                }
            }
            null
        }
    }

    private fun parseMp4Lyrics(audioUriString: String): String? {
        return openAudioInputStream(audioUriString)?.use { input ->
            val knownTopLevel = setOf("ftyp", "moov", "mdat", "free", "skip", "wide", "pnot")
            while (true) {
                val atom = readMp4AtomHeader(input) ?: return@use null
                if (!knownTopLevel.contains(atom.type)) return@use null
                if (atom.type == "moov") {
                    return@use walkMp4Container(input, atom.contentSize, setOf("udta", "meta"))
                }
                if (!skipFully(input, atom.contentSize)) return@use null
            }
            null
        }
    }

    private class Mp4Atom(val type: String, val contentSize: Long)

    private fun readMp4AtomHeader(input: InputStream): Mp4Atom? {
        val header = ByteArray(8)
        if (!readExact(input, header)) return null
        var size = readBigEndianInt(header, 0).toLong() and 0xFFFFFFFFL
        val type = String(header, 4, 4, Charsets.ISO_8859_1)

        if (size == 1L) {
            val ext = ByteArray(8)
            if (!readExact(input, ext)) return null
            var bigSize = 0L
            for (b in ext) bigSize = (bigSize shl 8) or (b.toLong() and 0xFF)
            if (bigSize < 16) return null
            size = bigSize - 16
        } else if (size == 0L) {
            // Atom extends to end of file; treat as huge
            size = Long.MAX_VALUE / 4
        } else {
            size -= 8
        }

        if (size < 0) return null
        return Mp4Atom(type, size)
    }

    // Walks an atom's children, consuming exactly containerSize bytes.
    // Returns lyrics text from a ©lyr item, or null after consuming the container.
    private fun walkMp4Container(input: InputStream, containerSize: Long, childTypes: Set<String>): String? {
        var remaining = containerSize
        while (remaining >= 8) {
            val atom = readMp4AtomHeader(input) ?: return null
            remaining -= 8
            if (atom.contentSize > remaining) return null
            remaining -= atom.contentSize

            if (atom.type == "\u00A9lyr") {
                return readMp4LyricsData(input, atom.contentSize)
            }

            if (childTypes.contains(atom.type)) {
                var payload = atom.contentSize
                if (atom.type == "meta") {
                    // meta is a FullBox: 4 version/flags bytes precede children
                    if (payload < 4) return null
                    val versionFlags = ByteArray(4)
                    if (!readExact(input, versionFlags)) return null
                    payload -= 4
                }
                val next = when (atom.type) {
                    "moov" -> setOf("udta", "meta")
                    "udta" -> setOf("meta")
                    "meta" -> setOf("ilst")
                    else -> emptySet()
                }
                val found = walkMp4Container(input, payload, next)
                if (found != null) return found
            } else {
                if (!skipFully(input, atom.contentSize)) return null
            }
        }
        if (remaining > 0) skipFully(input, remaining)
        return null
    }

    private fun readMp4LyricsData(input: InputStream, itemSize: Long): String? {
        var remaining = itemSize
        while (remaining >= 8) {
            val atom = readMp4AtomHeader(input) ?: return null
            remaining -= 8
            if (atom.contentSize > remaining) return null
            remaining -= atom.contentSize

            if (atom.type == "data" && atom.contentSize >= 8) {
                val header = ByteArray(8)
                if (!readExact(input, header)) return null
                val payloadLength = (atom.contentSize - 8).toInt()
                if (payloadLength <= 0) return null
                val payload = ByteArray(payloadLength)
                if (!readExact(input, payload)) return null

                val typeIndicator =
                    ((header[1].toInt() and 0xFF) shl 16) or
                        ((header[2].toInt() and 0xFF) shl 8) or
                        (header[3].toInt() and 0xFF)
                // ponytail: type 2 is UTF-16; UTF_16 charset honors a BOM when present
                val text = when (typeIndicator) {
                    2 -> payload.toString(Charsets.UTF_16)
                    else -> payload.toString(Charsets.UTF_8)
                }.replace("\u0000", "").trim()
                return text.ifBlank { null }
            }

            if (!skipFully(input, atom.contentSize)) return null
        }
        return null
    }

    private fun parseVorbisCommentLyrics(data: ByteArray): String? {
        if (data.size < 8) return null
        val buffer = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN)

        val vendorLength = readLeIntSafe(buffer) ?: return null
        if (vendorLength < 0 || vendorLength > buffer.remaining()) return null
        buffer.position(buffer.position() + vendorLength)

        val commentCount = readLeIntSafe(buffer) ?: return null
        if (commentCount < 0) return null

        val wantedKeys = listOf(
            "LYRICS",
            "UNSYNCEDLYRICS",
            "UNSYNCED_LYRICS",
        )

        repeat(commentCount) {
            val len = readLeIntSafe(buffer) ?: return null
            if (len < 0 || len > buffer.remaining()) return null

            val bytes = ByteArray(len)
            buffer.get(bytes)
            val entry = bytes.toString(Charsets.UTF_8)
            val sep = entry.indexOf('=')
            if (sep <= 0) return@repeat

            val key = entry.substring(0, sep).uppercase()
            val value = entry.substring(sep + 1).trim()
            if (value.isBlank()) return@repeat
            if (wantedKeys.contains(key)) {
                return value
            }
        }

        return null
    }

    private fun openAudioInputStream(audioUriString: String): InputStream? {
        return try {
            val uri = Uri.parse(audioUriString)
            when (uri.scheme) {
                "content" -> contentResolver.openInputStream(uri)
                "file" -> {
                    val path = uri.path
                    if (path.isNullOrBlank()) null else FileInputStream(path)
                }
                null, "" -> FileInputStream(File(audioUriString))
                else -> null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun readExact(input: InputStream, out: ByteArray): Boolean {
        var offset = 0
        while (offset < out.size) {
            val read = input.read(out, offset, out.size - offset)
            if (read <= 0) return false
            offset += read
        }
        return true
    }

    private fun skipFully(input: InputStream, bytesToSkip: Long): Boolean {
        var remaining = bytesToSkip
        while (remaining > 0) {
            val skipped = input.skip(remaining)
            if (skipped <= 0) {
                if (input.read() == -1) return false
                remaining -= 1
            } else {
                remaining -= skipped
            }
        }
        return true
    }

    private fun readSynchsafeInt(data: ByteArray, offset: Int): Int {
        if (offset + 3 >= data.size) return 0
        return ((data[offset].toInt() and 0x7F) shl 21) or
            ((data[offset + 1].toInt() and 0x7F) shl 14) or
            ((data[offset + 2].toInt() and 0x7F) shl 7) or
            (data[offset + 3].toInt() and 0x7F)
    }

    private fun readBigEndianInt(data: ByteArray, offset: Int): Int {
        if (offset + 3 >= data.size) return 0
        return ((data[offset].toInt() and 0xFF) shl 24) or
            ((data[offset + 1].toInt() and 0xFF) shl 16) or
            ((data[offset + 2].toInt() and 0xFF) shl 8) or
            (data[offset + 3].toInt() and 0xFF)
    }

    private fun readLeIntSafe(buffer: ByteBuffer): Int? {
        if (buffer.remaining() < 4) return null
        return buffer.int
    }

    private fun deUnsynchronize(data: ByteArray): ByteArray {
        val out = ByteArrayOutputStream(data.size)
        var i = 0
        while (i < data.size) {
            val current = data[i]
            if (current == 0xFF.toByte() &&
                i + 1 < data.size &&
                data[i + 1] == 0x00.toByte()
            ) {
                out.write(0xFF)
                i += 2
            } else {
                out.write(current.toInt())
                i += 1
            }
        }
        return out.toByteArray()
    }

    private fun decodeId3Text(bytes: ByteArray, encoding: Int): String {
        if (bytes.isEmpty()) return ""
        val charset = when (encoding) {
            0 -> Charsets.ISO_8859_1
            1 -> Charsets.UTF_16
            2 -> Charsets.UTF_16BE
            3 -> Charsets.UTF_8
            else -> Charsets.UTF_8
        }
        return bytes.toString(charset).replace("\u0000", "")
    }

    private fun findTerminator(data: ByteArray, start: Int, encoding: Int): Int {
        val termLen = nullTerminatorLength(encoding)
        if (termLen == 1) {
            for (i in start until data.size) {
                if (data[i] == 0.toByte()) return i
            }
            return -1
        }

        var i = start
        while (i + 1 < data.size) {
            if (data[i] == 0.toByte() && data[i + 1] == 0.toByte()) return i
            i++
        }
        return -1
    }

    private fun nullTerminatorLength(encoding: Int): Int {
        return when (encoding) {
            1, 2 -> 2
            else -> 1
        }
    }

    private fun formatLrcTime(milliseconds: Int): String {
        val clampedMs = milliseconds.coerceAtLeast(0)
        val minutes = clampedMs / 60000
        val seconds = (clampedMs % 60000) / 1000
        val hundredths = (clampedMs % 1000) / 10
        return "[${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}.${hundredths.toString().padStart(2, '0')}]"
    }

    private fun readSiblingLyricsFromContentUri(audioUri: Uri): Map<String, String>? {
        val audioName = DocumentFile.fromSingleUri(this, audioUri)?.name ?: return null
        val stem = audioName.substringBeforeLast('.', audioName)
        val candidateNames = listOf("$stem.lrc", "$stem.txt", "$stem.xml")
        val candidateSet = candidateNames.map { it.lowercase() }.toSet()

        val authority = audioUri.authority ?: return null
        val documentId = try {
            DocumentsContract.getDocumentId(audioUri)
        } catch (e: Exception) {
            return null
        }
        val slashIndex = documentId.lastIndexOf('/')
        if (slashIndex <= 0) return null
        val parentDocumentId = documentId.substring(0, slashIndex)

        // Fast path: build candidate URIs directly using parent document id.
        for (candidateName in candidateNames) {
            val candidateDocumentId = "$parentDocumentId/$candidateName"
            val directUri = DocumentsContract.buildDocumentUri(authority, candidateDocumentId)
            val directContent = readTextFromUri(directUri)
            if (!directContent.isNullOrBlank()) {
                return mapOf(
                    "content" to directContent,
                    "uri" to directUri.toString(),
                    "name" to candidateName,
                )
            }

            val treeUri = try {
                DocumentsContract.buildDocumentUriUsingTree(audioUri, candidateDocumentId)
            } catch (_: Exception) {
                null
            }
            if (treeUri != null) {
                val treeContent = readTextFromUri(treeUri)
                if (!treeContent.isNullOrBlank()) {
                    return mapOf(
                        "content" to treeContent,
                        "uri" to treeUri.toString(),
                        "name" to candidateName,
                    )
                }
            }
        }

        // Fallback: list siblings from parent and match candidate names case-insensitively.
        val childrenUri = try {
            DocumentsContract.buildChildDocumentsUri(authority, parentDocumentId)
        } catch (e: Exception) {
            return null
        }

        contentResolver.query(
            childrenUri,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            ),
            null,
            null,
            null,
        )?.use { cursor ->
            val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            if (idIndex == -1 || nameIndex == -1) {
                return null
            }

            while (cursor.moveToNext()) {
                val displayName = cursor.getString(nameIndex) ?: continue
                if (!candidateSet.contains(displayName.lowercase())) continue

                val childDocumentId = cursor.getString(idIndex) ?: continue
                val childUri = DocumentsContract.buildDocumentUri(authority, childDocumentId)
                val content = readTextFromUri(childUri)
                if (!content.isNullOrBlank()) {
                    return mapOf(
                        "content" to content,
                        "uri" to childUri.toString(),
                        "name" to displayName,
                    )
                }
            }
        }

        return null
    }

    private fun readSiblingLyricsFromFilePath(audioPath: String?): Map<String, String>? {
        if (audioPath.isNullOrBlank()) return null

        val audioFile = java.io.File(audioPath)
        val parent = audioFile.parentFile ?: return null
        val stem = audioFile.name.substringBeforeLast('.', audioFile.name)
        val candidateNames = listOf("$stem.lrc", "$stem.txt", "$stem.xml", "$stem.LRC", "$stem.TXT", "$stem.XML")

        for (candidateName in candidateNames) {
            val candidateFile = java.io.File(parent, candidateName)
            if (!candidateFile.exists() || !candidateFile.isFile) continue

            val text = try {
                candidateFile.readText(Charsets.UTF_8)
            } catch (_: Exception) {
                try {
                    candidateFile.readText(Charsets.ISO_8859_1)
                } catch (_: Exception) {
                    null
                }
            }

            if (!text.isNullOrBlank()) {
                return mapOf(
                    "content" to text,
                    "uri" to candidateFile.absolutePath,
                    "name" to candidateFile.name,
                )
            }
        }

        return null
    }

    private fun readTextFromUri(uri: Uri): String? {
        return try {
            val inputStream = contentResolver.openInputStream(uri) ?: return null
            inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } catch (_: Exception) {
            null
        }
    }

    // ========== UAC 2.0 USB Host (Android) ==========

    private fun listUac2Devices(refresh: Boolean = false): List<Map<String, Any?>> {
        if (!refresh && uac2DeviceCache != null) {
            return uac2DeviceCache!!
        }
        
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager
        if (usbManager == null) {
            android.util.Log.e("UAC2", "USB service unavailable")
            return emptyList()
        }
        
        val routeLabelHint = currentRouteLabelHint()
        val deviceList = usbManager.deviceList ?: return emptyList()
        val result = mutableListOf<Map<String, Any?>>()
        
        for (device in deviceList.values) {
            try {
                if (!isLikelyUsbAudioDevice(device, routeLabelHint)) continue

                // Extract strings (available without opening device on API 21+)
                val productName = device.productName ?: "USB Audio Device"
                val manufacturer = device.manufacturerName ?: ""
                val serial = safeUsbSerial(device) ?: device.deviceName
                
                result.add(mapOf(
                    "deviceName" to device.deviceName,
                    "vendorId" to device.vendorId,
                    "productId" to device.productId,
                    "productName" to productName,
                    "manufacturer" to manufacturer,
                    "serial" to serial,
                    "hasPermission" to usbManager.hasPermission(device),
                ))
            } catch (e: Exception) {
                android.util.Log.w("UAC2", "Failed to process device ${device.deviceName}: ${e.message}")
                // Continue with other devices
            }
        }

        if (result.isEmpty() && !routeLabelHint.isNullOrBlank()) {
            Log.i(
                "UAC2",
                "No UsbManager DAC candidates matched route \"$routeLabelHint\". Inventory: " +
                    deviceList.values.joinToString { device -> usbDeviceDebugSummary(device) },
            )
        }
        if (result.isNotEmpty()) {
            Log.i(
                "UAC2",
                "UsbManager DAC candidates: " +
                    result.joinToString { item ->
                        "${item["productName"] ?: item["deviceName"]}@${item["deviceName"]} permission=${item["hasPermission"]}"
                    },
            )
        }
        
        uac2DeviceCache = result
        return result
    }

    private fun isUac2Device(device: UsbDevice): Boolean {
        return try {
            if (device.deviceClass == UsbConstants.USB_CLASS_AUDIO) {
                return true
            }

            for (i in 0 until device.interfaceCount) {
                val iface = device.getInterface(i)
                if (iface.interfaceClass == UsbConstants.USB_CLASS_AUDIO &&
                    (iface.interfaceSubclass == 0x01 ||
                        iface.interfaceSubclass == 0x02 ||
                        iface.interfaceSubclass == 0x03)
                ) {
                    return true
                }
            }
            false
        } catch (e: Exception) {
            android.util.Log.w("UAC2", "Error checking device: ${e.message}")
            false
        }
    }

    private fun deviceHasIsochronousEndpoint(device: UsbDevice): Boolean {
        return try {
            for (i in 0 until device.interfaceCount) {
                val iface = device.getInterface(i)
                for (endpointIndex in 0 until iface.endpointCount) {
                    val endpoint = iface.getEndpoint(endpointIndex)
                    if (endpoint.type == UsbConstants.USB_ENDPOINT_XFER_ISOC) {
                        return true
                    }
                }
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun normalizeUsbText(value: String?): String {
        if (value.isNullOrBlank()) return ""
        return value
            .lowercase()
            .replace(Regex("[^a-z0-9]+"), " ")
            .trim()
    }

    private fun normalizedUsbTokens(value: String?): Set<String> {
        return normalizeUsbText(value)
            .split(' ')
            .filter { it.length >= 3 }
            .toSet()
    }

    private fun routeLabelMatchesUsbDevice(routeLabelHint: String?, device: UsbDevice): Boolean {
        if (routeLabelHint.isNullOrBlank()) {
            return false
        }

        val normalizedRoute = normalizeUsbText(routeLabelHint)
        val routeTokens = normalizedUsbTokens(routeLabelHint)
        if (normalizedRoute.isBlank() || routeTokens.isEmpty()) {
            return false
        }

        val candidateTexts = listOfNotNull(
            device.productName,
            device.manufacturerName,
            "${device.manufacturerName ?: ""} ${device.productName ?: ""}",
            device.deviceName,
        )

        return candidateTexts.any { candidate ->
            val normalizedCandidate = normalizeUsbText(candidate)
            val candidateTokens = normalizedUsbTokens(candidate)
            candidateTokens.isNotEmpty() &&
                (
                    routeTokens.intersect(candidateTokens).size >= 2 ||
                        normalizedRoute.contains(normalizedCandidate) ||
                        normalizedCandidate.contains(normalizedRoute)
                )
        }
    }

    private fun looksLikeUsbAudioName(device: UsbDevice): Boolean {
        val haystack = normalizeUsbText(
            listOfNotNull(
                device.productName,
                device.manufacturerName,
            ).joinToString(" "),
        )
        if (haystack.isBlank()) {
            return false
        }

        val keywords = listOf(
            "audio",
            "usb audio",
            "dac",
            "headset",
            "headphone",
            "dongle",
            "amp",
            "hi-fi",
            "hifi",
            "sound",
            "speaker",
            "c-media",
            "realtek",
            "conexant",
            "pnp",
            "output",
            "cx",
            "cm108",
            "hs",
        )
        return keywords.any { keyword -> haystack.contains(keyword) }
    }

    private fun isLikelyUsbAudioDevice(
        device: UsbDevice,
        routeLabelHint: String? = currentRouteLabelHint(),
    ): Boolean {
        if (isUac2Device(device)) {
            return true
        }

        if (routeLabelMatchesUsbDevice(routeLabelHint, device)) {
            return true
        }

        if (deviceHasIsochronousEndpoint(device) && looksLikeUsbAudioName(device)) {
            return true
        }

        if (deviceHasIsochronousEndpoint(device) && hasUsbAudioOutputViaDeviceInfo()) {
            return true
        }

        return false
    }

    private fun hasUsbAudioOutputViaDeviceInfo(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        return audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
            it.type == AudioDeviceInfo.TYPE_USB_DEVICE ||
                it.type == AudioDeviceInfo.TYPE_USB_HEADSET
        }
    }

    private fun usbDeviceDebugSummary(device: UsbDevice): String {
        val label = listOfNotNull(device.manufacturerName, device.productName)
            .filter { it.isNotBlank() }
            .joinToString(" ")
            .ifBlank { "unknown" }
        return "$label@${device.deviceName}[${device.vendorId}:${device.productId}] " +
            "audioClass=${isUac2Device(device)} iso=${deviceHasIsochronousEndpoint(device)}"
    }

    private fun currentRouteLabelHint(): String? {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        return describeCurrentOutputRoute(audioManager)["routeLabel"] as? String
    }

    private fun hasUac2Permission(deviceName: String): Boolean {
        return try {
            val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return false
            val device = usbManager.deviceList?.get(deviceName) ?: return false
            usbManager.hasPermission(device)
        } catch (e: Exception) {
            android.util.Log.e("UAC2", "Error checking permission: ${e.message}")
            false
        }
    }

    private fun requestUac2Permission(deviceName: String, result: MethodChannel.Result) {
        // Explicit activation may re-ask after a canceled prompt, but never
        // stacks a second dialog over an in-flight Android request.
        cancelPendingUsbPermissionPrompt()
        requestUac2PermissionInternal(
            deviceName,
            reason = "explicit request",
            force = true,
            result = result,
        )
    }

    private fun requestUac2PermissionInternal(
        deviceName: String,
        reason: String,
        force: Boolean = false,
        result: MethodChannel.Result? = null,
        callback: ((Boolean) -> Unit)? = null,
    ) {
        try {
            val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager
            if (usbManager == null) {
                attemptedUsbPermissionDeviceNames.remove(deviceName)
                result?.error("UAC2_ERROR", "USB service unavailable", null)
                callback?.invoke(false)
                return
            }

            val device = usbManager.deviceList?.get(deviceName)
            if (device == null) {
                attemptedUsbPermissionDeviceNames.remove(deviceName)
                result?.error("NOT_FOUND", "USB device not found: $deviceName", null)
                callback?.invoke(false)
                return
            }

            if (usbManager.hasPermission(device)) {
                result?.success(true)
                callback?.invoke(true)
                return
            }

            pendingUac2Permission?.let { pending ->
                if (pending.deviceName == deviceName) {
                    result?.let { pending.results.add(it) }
                    callback?.let { pending.callbacks.add(it) }
                } else {
                    result?.error("USB_PERMISSION_PENDING", "Another USB permission request is pending", null)
                    callback?.invoke(false)
                }
                return
            }
            if (!canShowUsbPermissionPrompt()) {
                Log.i("UAC2", "Deferring USB permission for $deviceName ($reason) until Flick is open")
                result?.error(
                    "PERMISSION_DEFERRED",
                    "USB permission will be requested when Flick is open",
                    null,
                )
                callback?.invoke(false)
                return
            }
            if (!UsbPermissionPolicy.canRequest(
                    force = force,
                    alreadyAttempted = deviceName in attemptedUsbPermissionDeviceNames,
                    foreground = true,
                )) {
                // An automatic scan must not reshuffle a prompt the user canceled.
                result?.error(
                    "PERMISSION_DENIED",
                    "USB permission was already requested for this connection",
                    null,
                )
                callback?.invoke(false)
                return
            }
            val request = Uac2PermissionRequest(deviceName, nextUsbPermissionRequestId++)
            result?.let { request.results.add(it) }
            callback?.let { request.callbacks.add(it) }
            pendingUac2Permission = request
            val permissionIntent = PendingIntent.getBroadcast(
                this,
                request.id,
                Intent(ACTION_USB_PERMISSION).setPackage(packageName)
                    .putExtra("requestId", request.id),
                PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_ONE_SHOT,
            )
            usbPermissionReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (intent?.action == ACTION_USB_PERMISSION &&
                        intent.getIntExtra("requestId", -1) == request.id &&
                        pendingUac2Permission === request
                    ) {
                        val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                        val device: UsbDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra<UsbDevice>(UsbManager.EXTRA_DEVICE)
                        }
                        val allowed = granted && device?.deviceName == request.deviceName &&
                            usbManager.deviceList[request.deviceName]?.let { usbManager.hasPermission(it) } == true
                        finishUac2Permission(request, allowed)
                    }
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(usbPermissionReceiver, IntentFilter(ACTION_USB_PERMISSION), Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(usbPermissionReceiver, IntentFilter(ACTION_USB_PERMISSION))
            }
            // One automatic attempt per connection. Explicit activation uses
            // force=true, while a reconnect clears this state on detach.
            attemptedUsbPermissionDeviceNames.add(deviceName)
            Log.i("UAC2", "Requesting USB permission for ${device.productName ?: deviceName} ($reason)")
            usbManager.requestPermission(device, permissionIntent)
        } catch (e: Exception) {
            attemptedUsbPermissionDeviceNames.remove(deviceName)
            android.util.Log.e("UAC2", "Error requesting permission: ${e.message}")
            val pending = pendingUac2Permission
            if (pending?.deviceName == deviceName) {
                finishUac2Permission(pending, false, "UAC2_ERROR")
            } else {
                result?.error("UAC2_ERROR", "Failed to request permission: ${e.message}", null)
                callback?.invoke(false)
            }
        }
    }

    private fun finishUac2Permission(
        request: Uac2PermissionRequest,
        granted: Boolean,
        errorCode: String = "PERMISSION_DENIED",
    ) {
        if (pendingUac2Permission !== request) return
        pendingUac2Permission = null
        unregisterReceiverSafely(usbPermissionReceiver)
        usbPermissionReceiver = null
        if (granted) uac2DeviceCache = null
        request.results.forEach {
            if (granted) it.success(true)
            else it.error(errorCode, "USB permission unavailable for ${request.deviceName}", null)
        }
        request.callbacks.forEach { it(granted) }
    }

    private suspend fun activateDirectUsb(
        deviceName: String,
        restoreVolume: Double? = null,
        expectedSerial: String? = null,
        expectedVendorId: Int? = null,
        expectedProductId: Int? = null,
    ): Boolean {
        return try {
            val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return false
            val device = usbManager.deviceList?.get(deviceName) ?: return false
            if (!usbManager.hasPermission(device)) {
                Log.e("UAC2", "Cannot activate direct USB without permission for $deviceName")
                return false
            }
            if (expectedSerial != null &&
                (device.vendorId != expectedVendorId ||
                    device.productId != expectedProductId ||
                    safeUsbSerial(device) != expectedSerial)
            ) {
                throw DirectUsbClaimException("The previously playing USB DAC could not be verified.")
            }

            if (activeDirectUsbDeviceName == deviceName) {
                // Auto-engage can enable bit-perfect after DSP registered the DAC.
                // Do not skip its restore just because the connection is reusable.
                return restoreDirectUsbHardwareVolume(deviceName, restoreVolume)
            }
            if (directUsbConnection != null && !deactivateDirectUsb()) {
                throw DirectUsbClaimException("The previous USB DAC is still being released. Retry in a moment.")
            }
            val connection = usbManager.openDevice(device) ?: run {
                Log.e("UAC2", "Failed to open USB device for direct playback: $deviceName")
                return false
            }
            val fileDescriptor = connection.fileDescriptor
            if (fileDescriptor < 0) {
                connection.close()
                Log.e("UAC2", "USB device returned invalid file descriptor: $deviceName")
                return false
            }
            val registration = DirectUsbConnection(device, connection)
            val registered = registration.claims.register(
                selectInterfaces = { directUsbPlaybackInterfaces(connection, device) },
                registerNative = { interfaces ->
                    val ids = interfaces.map { it.id }.toIntArray()
                    nativeRegisterRustDirectUsbDevice(
                        fileDescriptor,
                        device.vendorId,
                        device.productId,
                        registration.productName,
                        deviceName,
                        ids,
                    ).also { accepted ->
                        if (accepted) {
                            Log.i("UAC2", "[USB] Force-claimed interfaces ${ids.toList()} for $deviceName")
                        }
                    }
                },
            )
            if (!registered) {
                Log.e("UAC2", "Rust rejected direct USB registration for $deviceName")
                return false
            }
            directUsbConnection = registration

            if (!restoreDirectUsbHardwareVolume(deviceName, restoreVolume, justRegistered = true)) {
                deactivateDirectUsb()
                return false
            }
            if (!nativeSetRustDirectUsbLockEnabled(true)) {
                Log.e("UAC2", "Rust direct USB idle lock failed for $deviceName")
                deactivateDirectUsb()
                return false
            }
            updateDirectUsbAudioFocus()
            Log.i("UAC2", "Direct USB DAC activated for $deviceName")
            true
        } catch (e: DirectUsbClaimException) {
            Log.w("UAC2", e.message ?: "USB audio interface claim failed")
            throw e
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.e("UAC2", "Failed to activate direct USB DAC: ${e.message}", e)
            if (activeDirectUsbDeviceName == deviceName) deactivateDirectUsb()
            false
        }
    }

    private suspend fun restoreDirectUsbHardwareVolume(
        deviceName: String,
        volume: Double?,
        justRegistered: Boolean = false,
    ): Boolean {
        if (volume == null) return true
        if (activeDirectUsbDeviceName != deviceName) return false
        if (!volume.isFinite() || volume !in 0.0..1.0) {
            Log.e("UAC2", "Invalid hardware volume restore value: $volume")
            return false
        }
        val restored = if (justRegistered) {
            // Stage the level before making the registration available to Flutter.
            // This path is not allowed to perform a live USB write.
            val generation = nativeGetRustDirectUsbHardwareVolumeGeneration(false)
            generation >= 0 && nativeQueueRustDirectUsbHardwareVolumeRestore(volume, generation, true)
        } else {
            runDirectUsbVolumeOperation(false, requireHardwareControl = false) { generation ->
                nativeQueueRustDirectUsbHardwareVolumeRestore(volume, generation, false)
            }
        }
        if (!restored) {
            Log.e("UAC2", "Rust could not restore hardware volume for $deviceName")
        }
        return restored
    }

    private class DirectUsbClaimException(message: String) : Exception(message)

    private class DirectUsbConnection(
        device: UsbDevice,
        connection: UsbDeviceConnection,
    ) {
        val deviceName = device.deviceName
        val productName = device.productName?.takeIf { it.isNotBlank() } ?: "USB DAC"
        val claims = DirectUsbInterfaceClaims<UsbInterface>(
            forceClaim = { usbInterface ->
                if (!connection.claimInterface(usbInterface, true)) {
                    throw DirectUsbClaimException(
                        "Could not claim USB audio interface ${usbInterface.id} on $productName. " +
                            "Try enabling Disable USB audio routing in Android Developer options, then reconnect the DAC.",
                    )
                }
            },
            releaseInterface = { usbInterface ->
                try {
                    if (usbInterface.interfaceSubclass == 0x02 && usbInterface.alternateSetting == 0 &&
                        !connection.setInterface(usbInterface)
                    ) {
                        Log.w("UAC2", "[USB] Failed to reset interface ${usbInterface.id} on $deviceName")
                    }
                } catch (e: Exception) {
                    Log.w("UAC2", "[USB] Failed to reset interface ${usbInterface.id} on $deviceName", e)
                }
                try {
                    // Unlike close(), releaseInterface also asks Android to rebind the driver.
                    if (!connection.releaseInterface(usbInterface)) {
                        Log.w("UAC2", "[USB] Failed to release interface ${usbInterface.id} on $deviceName")
                    }
                } catch (e: Exception) {
                    Log.w("UAC2", "[USB] Failed to release interface ${usbInterface.id} on $deviceName", e)
                }
            },
            closeConnection = connection::close,
        )
    }

    private fun directUsbPlaybackInterfaces(
        connection: UsbDeviceConnection,
        device: UsbDevice,
    ): List<UsbInterface> {
        val configurations = (0 until device.configurationCount).map(device::getConfiguration)
        val configuration = configurations.singleOrNull() ?: run {
            val value = ByteArray(1)
            // GET_CONFIGURATION (standard device request): interface IDs are
            // only meaningful within the currently selected configuration.
            val read = connection.controlTransfer(UsbConstants.USB_DIR_IN, 0x08, 0, 0, value, 1, 500)
            configurations.firstOrNull { read == 1 && it.id == (value[0].toInt() and 0xff) }
                ?: throw DirectUsbClaimException("Could not read the active USB configuration for ${device.deviceName}.")
        }

        val audioInterfaces = (0 until configuration.interfaceCount)
            .map(configuration::getInterface)
            .filter { it.interfaceClass == UsbConstants.USB_CLASS_AUDIO }
        val control = audioInterfaces.filter { it.interfaceSubclass == 0x01 }
        val streaming = audioInterfaces.filter { it.interfaceSubclass == 0x02 }.groupBy { it.id }
            .values.mapNotNull { alternates ->
                val output = alternates.firstOrNull { intf ->
                    (0 until intf.endpointCount).any { index ->
                        val endpoint = intf.getEndpoint(index)
                        endpoint.direction == UsbConstants.USB_DIR_OUT &&
                            endpoint.type == UsbConstants.USB_ENDPOINT_XFER_ISOC
                    }
                } ?: return@mapNotNull null
                alternates.firstOrNull { it.alternateSetting == 0 } ?: output
            }
        if (control.isEmpty() || streaming.isEmpty()) {
            throw DirectUsbClaimException("No USB audio control and playback interfaces found for ${device.deviceName}.")
        }
        return (control + streaming).distinctBy { it.id }
    }

    private fun handleUsbAttachIntent(intent: Intent?) {
        if (intent?.action != UsbManager.ACTION_USB_DEVICE_ATTACHED) return
        val attachedDevice = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra<UsbDevice>(UsbManager.EXTRA_DEVICE)
        }) ?: return
        if (!isLikelyUsbAudioDevice(attachedDevice)) return
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager
        if (usbManager?.hasPermission(attachedDevice) == true) {
            uac2DeviceCache = null
            return
        }
        usbAttachedAtElapsedMs[attachedDevice.deviceName] = SystemClock.elapsedRealtime()
        maybeRequestPermissionForConnectedUsbAudioDevices(
            reason = "USB attach",
            restartPendingDelay = true,
        )
    }

    private fun automaticUsbPermissionCallback(): (Boolean) -> Unit = { granted ->
        if (granted) {
            uac2DeviceCache = null
            uac2Channel?.invokeMethod("onDeviceAttached", null)
            audioDeviceChannel?.invokeMethod("onPlaybackDevicesChanged", null)
        }
    }

    private fun findPendingUsbAudioDevice(usbManager: UsbManager): UsbDevice? {
        val candidates = usbManager.deviceList.values.filter { device ->
            device.deviceName !in attemptedUsbPermissionDeviceNames &&
                !usbManager.hasPermission(device)
        }
        if (candidates.isEmpty()) return null
        val routeLabelHint = currentRouteLabelHint()
        return candidates.firstOrNull { device ->
            isLikelyUsbAudioDevice(device, routeLabelHint)
        }
    }

    private fun maybeRequestPermissionForConnectedUsbAudioDevices(
        reason: String,
        restartPendingDelay: Boolean = false,
    ) {
        if (pendingUac2Permission != null || !canShowUsbPermissionPrompt()) return
        if (pendingUsbPermissionPromptRunnable != null) {
            if (!restartPendingDelay) return
            cancelPendingUsbPermissionPrompt()
        }
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return
        val candidate = findPendingUsbAudioDevice(usbManager) ?: return
        val elapsedSinceAttach = usbAttachedAtElapsedMs[candidate.deviceName]?.let {
            (SystemClock.elapsedRealtime() - it).coerceAtLeast(0)
        }
        val delayMs = UsbPermissionPolicy.promptDelayMs(elapsedSinceAttach)
        lateinit var runnable: Runnable
        runnable = Runnable {
            if (pendingUsbPermissionPromptRunnable === runnable) {
                pendingUsbPermissionPromptRunnable = null
            }
            if (!canShowUsbPermissionPrompt() || pendingUac2Permission != null) return@Runnable
            val manager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return@Runnable
            val current = findPendingUsbAudioDevice(manager) ?: return@Runnable
            requestUac2PermissionInternal(
                current.deviceName,
                reason = reason,
                callback = automaticUsbPermissionCallback(),
            )
        }
        pendingUsbPermissionPromptRunnable = runnable
        usbPermissionPromptHandler.postDelayed(runnable, delayMs)
    }

    private fun setExclusiveDacMode(enabled: Boolean): Boolean {
        exclusiveDacModeEnabled = enabled
        val rustUpdated = if (activeDirectUsbDeviceName != null) {
            nativeSetRustDirectUsbLockEnabled(enabled)
        } else {
            true
        }
        updateDirectUsbAudioFocus()
        return rustUpdated
    }

    private fun setDirectUsbPlaybackActive(active: Boolean): Boolean {
        if (!active && !directUsbPlaybackActive) {
            return true
        }
        directUsbPlaybackActive = active
        updateDirectUsbAudioFocus()
        return true
    }

    private fun deactivateDirectUsb(): Boolean {
        return try {
            if (directUsbReleasePending) return false
            DacVolumeKeys.state = null
            directUsbPlaybackActive = false
            nativeSetRustDirectUsbLockEnabled(false)
            nativeClearRustDirectUsbPlayback()
            val registration = directUsbConnection
            val stopped = nativeWaitRustDirectUsbSessionStopped(0)
            val released = if (registration == null) {
                stopped
            } else if (stopped) {
                finishDirectUsbRelease(registration)
            } else {
                directUsbReleasePending = true
                Log.i("UAC2", "[USB] Waiting for transfer shutdown before releasing ${registration.deviceName}")
                finishDeferredDirectUsbRelease(registration)
                false
            }
            updateDirectUsbAudioFocus()
            released
        } catch (e: Exception) {
            Log.e("UAC2", "Failed to deactivate direct USB DAC: ${e.message}", e)
            false
        }
    }

    private fun updateDirectUsbAudioFocus() {
        if (shouldHoldDirectUsbAudioFocus()) {
            if (directUsbFocusGain == null) {
                Log.i("UAC2", "[USB] Requesting audio focus for direct USB playback")
                requestDirectUsbAudioFocus(AudioManager.AUDIOFOCUS_GAIN)
            }
        } else {
            if (directUsbFocusGain != null || directUsbAudioFocusRequest != null) {
                Log.i("UAC2", "[USB] Releasing direct USB audio focus")
            }
            abandonDirectUsbAudioFocus()
        }
    }

    private fun shouldHoldDirectUsbAudioFocus(): Boolean {
        return !AppRouterRuntime.ownsUsb && activeDirectUsbDeviceName != null &&
            (directUsbPlaybackActive || nativeIsRustDirectUsbSessionActive())
    }

    private fun requestDirectUsbAudioFocus(focusGain: Int) {
        if (directUsbFocusGain == focusGain) {
            return
        }

        abandonDirectUsbAudioFocus()
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(focusGain)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .setOnAudioFocusChangeListener(directUsbAudioFocusChangeListener)
                .setAcceptsDelayedFocusGain(false)
                .build()
            directUsbAudioFocusRequest = request
            audioManager.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                directUsbAudioFocusChangeListener,
                AudioManager.STREAM_MUSIC,
                focusGain,
            )
        }

        if (granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED) {
            directUsbFocusGain = focusGain
        } else {
            directUsbAudioFocusRequest = null
            directUsbFocusGain = null
            Log.w("UAC2", "Direct USB audio focus request denied (gain=$focusGain)")
        }
    }

    private fun abandonDirectUsbAudioFocus() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            directUsbAudioFocusRequest?.let { request ->
                audioManager.abandonAudioFocusRequest(request)
            }
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(directUsbAudioFocusChangeListener)
        }

        directUsbAudioFocusRequest = null
        directUsbFocusGain = null
    }

    private fun finishDirectUsbRelease(registration: DirectUsbConnection): Boolean {
        val released = try {
            registration.claims.release()
            true
        } catch (e: Exception) {
            Log.e("UAC2", "Failed to close direct USB DAC: ${e.message}", e)
            false
        } finally {
            directUsbConnection = null
            directUsbReleasePending = false
        }
        val waiters = directUsbReleaseWaiters.toList()
        directUsbReleaseWaiters.clear()
        waiters.forEach { it.success(released) }
        return released
    }

    private fun finishDeferredDirectUsbRelease(registration: DirectUsbConnection) {
        directUsbReleaseHandler.postDelayed({
            if (nativeWaitRustDirectUsbSessionStopped(0)) {
                finishDirectUsbRelease(registration)
            } else {
                finishDeferredDirectUsbRelease(registration)
            }
        }, 25)
    }

    private fun getRouteStatus(
        preferredDeviceName: String? = null,
        preferredProductName: String? = null,
        preferredVendorId: Int? = null,
        preferredProductId: Int? = null,
        preferredSerial: String? = null,
    ): Map<String, Any?> {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val directUsbRegistered = activeDirectUsbDeviceName != null
        val baseRoute = if (directUsbRegistered) {
            cachedDirectUsbCapabilityRoute()
        } else {
            describeCurrentOutputRoute(audioManager).toMutableMap()
        }
        val preferredUsbDevice = findPreferredUsbAudioDevice(
            preferredDeviceName = preferredDeviceName,
            preferredProductName = preferredProductName,
            preferredVendorId = preferredVendorId,
            preferredProductId = preferredProductId,
            preferredSerial = preferredSerial,
        )

        val hasSystemVolumeControl = audioManager != null && !audioManager.isVolumeFixed
        val generation = if (directUsbRegistered) {
            nativeGetRustDirectUsbHardwareVolumeGeneration(true).takeIf { it >= 0 }
        } else null
        val hasDirectUsbHardwareVolume = generation != null
        val hasVolumeControl = if (directUsbRegistered) {
            hasDirectUsbHardwareVolume
        } else {
            hasDirectUsbHardwareVolume || hasSystemVolumeControl
        }
        val volumeControlWritable = when {
            hasDirectUsbHardwareVolume -> true
            hasVolumeControl -> true
            else -> false
        }
        baseRoute["hasVolumeControl"] = hasVolumeControl
        baseRoute["volumeControlWritable"] = volumeControlWritable
        baseRoute["volumeMode"] = when {
            hasDirectUsbHardwareVolume -> "hardware"
            hasVolumeControl -> "system"
            else -> "unavailable"
        }
        baseRoute["hardwareVolumeGeneration"] = generation
        baseRoute["hardwareVolumeSliderFloor"] = generation?.let {
            nativeGetRustDirectUsbHardwareVolumeSliderFloor(it).takeIf { floor -> floor.isFinite() }
        }
        baseRoute["volume"] = if (hasVolumeControl) getRouteVolume(expectedGeneration = generation) else null
        baseRoute["muted"] = if (hasVolumeControl) getRouteMuted(expectedGeneration = generation) else null
        baseRoute["preferredUsbDeviceDetected"] = preferredUsbDevice != null
        baseRoute["preferredUsbDeviceName"] = preferredUsbDevice?.deviceName
        baseRoute["preferredUsbProductName"] = preferredUsbDevice?.productName
        baseRoute["directUsbRegistered"] = directUsbRegistered
        baseRoute["directUsbDeviceName"] = activeDirectUsbDeviceName

        return baseRoute
    }

    private fun hasDirectUsbHardwareVolume(): Boolean {
        return activeDirectUsbDeviceName != null && nativeHasRustDirectUsbHardwareVolume()
    }

    private fun isDirectUsbSessionFrozen(): Boolean {
        return activeDirectUsbDeviceName != null && shouldHoldDirectUsbAudioFocus()
    }

    private fun currentActiveDirectUsbDevice(): UsbDevice? {
        val deviceName = activeDirectUsbDeviceName ?: return null
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return null
        return usbManager.deviceList?.get(deviceName)
    }

    private fun cachedDirectUsbCapabilityRoute(): MutableMap<String, Any?> {
        val activeDevice = currentActiveDirectUsbDevice()
        val productName = directUsbConnection?.productName ?: "USB DAC"
        return activeDevice?.let { buildUsbRouteMap(it).toMutableMap() } ?: mutableMapOf(
            "routeType" to "usb",
            "routeLabel" to productName,
            "isExternal" to true,
            "productName" to productName,
            "manufacturer" to "USB Audio",
            "deviceName" to activeDirectUsbDeviceName,
        )
    }

    private fun findPreferredUsbAudioDevice(
        preferredDeviceName: String? = null,
        preferredProductName: String? = null,
        preferredVendorId: Int? = null,
        preferredProductId: Int? = null,
        preferredSerial: String? = null,
    ): UsbDevice? {
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager ?: return null
        val routeLabelHint = preferredProductName ?: currentRouteLabelHint()
        val candidates = usbManager.deviceList.values.filter { device ->
            isLikelyUsbAudioDevice(device, routeLabelHint)
        }
        if (candidates.isEmpty()) return null

        return candidates.firstOrNull { device ->
            preferredDeviceName != null && device.deviceName == preferredDeviceName
        } ?: candidates.firstOrNull { device ->
            preferredSerial != null &&
                (safeUsbSerial(device) == preferredSerial || device.deviceName == preferredSerial)
        } ?: candidates.firstOrNull { device ->
            preferredVendorId != null &&
                preferredProductId != null &&
                device.vendorId == preferredVendorId &&
                device.productId == preferredProductId
        } ?: candidates.firstOrNull { device ->
            preferredProductName != null &&
                !device.productName.isNullOrBlank() &&
                device.productName == preferredProductName
        } ?: candidates.firstOrNull()
    }

    private fun currentBestOutputDevice(audioManager: AudioManager?): AudioDeviceInfo? {
        if (audioManager == null) return null
        return AudioOutputRouting.bestOutputDevice(audioManager)
    }

    private fun describeCurrentOutputRoute(audioManager: AudioManager?): Map<String, Any?> {
        val bestOutput = currentBestOutputDevice(audioManager)
        if (bestOutput != null) {
            val routeType = AudioOutputRouting.routeType(bestOutput.type)
            val label = bestOutput.productName
                ?.toString()
                ?.takeIf { it.isNotBlank() }
                ?: defaultRouteLabel(routeType)
            return mutableMapOf(
                "routeType" to routeType,
                "routeLabel" to label,
                "isExternal" to isExternalRouteType(routeType),
                "productName" to defaultProductName(routeType, label),
                "manufacturer" to Build.MANUFACTURER,
            )
        }

        return mutableMapOf(
            "routeType" to "internal",
            "routeLabel" to "Built-in output",
            "isExternal" to false,
            "productName" to "Device DAC",
            "manufacturer" to Build.MANUFACTURER,
        )
    }

    private fun isPhysicalAudioOutput(device: AudioDeviceInfo): Boolean {
        return when (device.type) {
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_LINE_DIGITAL,
            AudioDeviceInfo.TYPE_AUX_LINE,
            AudioDeviceInfo.TYPE_HDMI,
            AudioDeviceInfo.TYPE_HDMI_ARC,
            AudioDeviceInfo.TYPE_HDMI_EARC,
            AudioDeviceInfo.TYPE_DOCK -> true
            else -> false
        }
    }

    private fun getPlaybackDeviceInfo(): Map<String, Any?> {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val outputs = if (audioManager != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).toList()
        } else {
            emptyList()
        }
        val hasUsbAudioRoute = outputs.any { device ->
            device.type == AudioDeviceInfo.TYPE_USB_DEVICE ||
                device.type == AudioDeviceInfo.TYPE_USB_HEADSET
        }
        val physicalOutputs = outputs.filter { device -> isPhysicalAudioOutput(device) }
        val preferredPhysicalOutput = physicalOutputs.minByOrNull { device ->
            AudioOutputRouting.routePriority(device.type)
        }
        val hasWiredAudioRoute = physicalOutputs.any { device ->
            AudioOutputRouting.routeType(device.type) == "wired"
        }
        // Force-claim can remove the DAC from AudioManager while it stays attached.
        val directUsbDevice = currentActiveDirectUsbDevice()
        val route = directUsbDevice?.let(::buildUsbRouteMap) ?: describeCurrentOutputRoute(audioManager)
        val usbManager = getSystemService(Context.USB_SERVICE) as? UsbManager
        val attachedUac2Device = directUsbDevice ?: usbManager
            ?.deviceList
            ?.values
            ?.firstOrNull { device -> isLikelyUsbAudioDevice(device, route["routeLabel"] as? String) }
        val hasAttachedUac2Device = attachedUac2Device != null
        val physicalOutputType = if (directUsbDevice != null) "usb" else preferredPhysicalOutput
            ?.let { device -> AudioOutputRouting.routeType(device.type) }
            ?: if (hasAttachedUac2Device) "usb" else null
        val physicalOutputId = directUsbDevice?.deviceName
            ?: preferredPhysicalOutput?.id?.toString()
            ?: attachedUac2Device?.deviceName
        // Android can expose (or remove) its managed audio route after the USB
        // broadcast. Keep the physical connection identity independent of that
        // route's AudioDeviceInfo.id, including when Flick owns the device.
        val physicalOutputConnectionId = attachedUac2Device?.deviceName
            ?: preferredPhysicalOutput?.id?.toString()
        val physicalOutputLabel = directUsbDevice?.productName?.takeIf { it.isNotBlank() }
            ?: preferredPhysicalOutput?.productName?.toString()?.takeIf { it.isNotBlank() }
            ?: attachedUac2Device?.productName
                ?.takeIf { it.isNotBlank() }
            ?: (route["routeLabel"] as? String)

        return mapOf(
            "hasUsbDac" to (hasUsbAudioRoute || hasAttachedUac2Device),
            "hasUsbAudioRoute" to hasUsbAudioRoute,
            "hasAttachedUac2Device" to hasAttachedUac2Device,
            "hasWiredAudioRoute" to hasWiredAudioRoute,
            "hasPhysicalOutput" to (physicalOutputs.isNotEmpty() || hasAttachedUac2Device),
            "physicalOutputType" to physicalOutputType,
            "physicalOutputId" to physicalOutputId,
            "physicalOutputConnectionId" to physicalOutputConnectionId,
            "physicalOutputLabel" to physicalOutputLabel,
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "routeType" to route["routeType"],
            "routeLabel" to route["routeLabel"],
        )
    }

    private fun buildUsbRouteMap(device: UsbDevice): Map<String, Any?> {
        val productName = device.productName?.takeIf { it.isNotBlank() } ?: "USB DAC"
        val manufacturer = device.manufacturerName?.takeIf { it.isNotBlank() } ?: "USB Audio"
        return mutableMapOf(
            "routeType" to "usb",
            "routeLabel" to productName,
            "isExternal" to true,
            "productName" to productName,
            "manufacturer" to manufacturer,
            "deviceName" to device.deviceName,
            "vendorId" to device.vendorId,
            "productId" to device.productId,
            "serial" to (safeUsbSerial(device) ?: device.deviceName),
        )
    }

    private fun getDirectUsbDiagnostics(): Map<String, Any?> {
        return mapOf(
            "activeDirectUsbDeviceName" to activeDirectUsbDeviceName,
            "directUsbRegistered" to (activeDirectUsbDeviceName != null),
            "exclusiveDacModeEnabled" to exclusiveDacModeEnabled,
            "directUsbPlaybackActive" to directUsbPlaybackActive,
            "audioFocusHeld" to (directUsbFocusGain != null),
            "audioFocusGain" to directUsbFocusGain,
            "rustAudioStateJson" to nativeGetRustAudioDebugStateJson(),
        )
    }

    private fun getProcessExitInfo(): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return emptyList()
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return emptyList()
        return try {
            activityManager.getHistoricalProcessExitReasons(null, 0, 0).map { info ->
                mapOf(
                    "reason" to info.reason,
                    "timestamp" to info.timestamp,
                    "description" to info.description,
                    "importance" to info.importance,
                    "processName" to info.processName,
                    "pid" to info.pid,
                    "pss" to info.pss,
                    "rss" to info.rss,
                    "status" to info.status,
                    "trace" to readExitTrace(info),
                )
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun readExitTrace(info: ApplicationExitInfo): String? {
        return try {
            val stream = info.traceInputStream ?: return null
            val text = stream.bufferedReader().use { reader ->
                val buffer = CharArray(16 * 1024)
                val read = reader.read(buffer)
                if (read <= 0) null else String(buffer, 0, read)
            }
            text?.trim()?.takeIf { it.isNotEmpty() }
        } catch (_: Exception) {
            null
        }
    }

    private fun getAudioCapabilities(
        preferredDeviceName: String? = null,
        preferredProductName: String? = null,
        preferredVendorId: Int? = null,
        preferredProductId: Int? = null,
        preferredSerial: String? = null,
    ): Map<String, Any?> {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val freezeDirectUsbSession = isDirectUsbSessionFrozen()
        val routeStatus = if (freezeDirectUsbSession) {
            cachedDirectUsbCapabilityRoute().apply {
                put("directUsbRegistered", true)
                put("preferredUsbDeviceDetected", true)
            }
        } else {
            getRouteStatus(
                preferredDeviceName = preferredDeviceName,
                preferredProductName = preferredProductName,
                preferredVendorId = preferredVendorId,
                preferredProductId = preferredProductId,
                preferredSerial = preferredSerial,
            )
        }
        val routeType = if (freezeDirectUsbSession) {
            "usb"
        } else {
            routeStatus["routeType"] as? String ?: "unknown"
        }
        val preferredUsbDevice = if (freezeDirectUsbSession) {
            null
        } else {
            findPreferredUsbAudioDevice(
                preferredDeviceName = preferredDeviceName,
                preferredProductName = preferredProductName,
                preferredVendorId = preferredVendorId,
                preferredProductId = preferredProductId,
                preferredSerial = preferredSerial,
            )
        }
        val bestOutput = currentBestOutputDevice(audioManager)
        val supportedSampleRates = bestOutput
            ?.sampleRates
            ?.filter { it > 0 }
            ?.distinct()
            ?.sorted()
            ?: emptyList()
        val nativeSampleRate = audioManager
            ?.getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE)
            ?.toIntOrNull()
        val maxSupportedSampleRate = listOfNotNull(
            supportedSampleRates.maxOrNull(),
            nativeSampleRate,
        ).maxOrNull()
        val hasProAudio = packageManager.hasSystemFeature(PackageManager.FEATURE_AUDIO_PRO)
        val hasLowLatency = packageManager.hasSystemFeature(PackageManager.FEATURE_AUDIO_LOW_LATENCY)
        val hiResInternal = (routeType == "internal" || routeType == "wired") &&
            ((maxSupportedSampleRate ?: 0) > 48_000 || (hasProAudio && (nativeSampleRate ?: 0) > 48_000))

        val capabilities = mutableListOf<String>()
        if (routeType == "usb" || preferredUsbDevice != null) {
            capabilities += "usbDac"
        }
        if (hiResInternal) {
            capabilities += "hiResInternal"
        }
        if (capabilities.isEmpty()) {
            capabilities += "standard"
        }

        return mutableMapOf(
            "capabilities" to capabilities,
            "routeType" to routeType,
            "routeLabel" to routeStatus["routeLabel"],
            "maxSupportedSampleRate" to maxSupportedSampleRate,
            "nativeSampleRate" to nativeSampleRate,
            "supportedSampleRates" to supportedSampleRates,
            "hasProAudio" to hasProAudio,
            "hasLowLatency" to hasLowLatency,
        )
    }

    private fun isExternalRouteType(routeType: String): Boolean {
        return routeType == "usb" || routeType == "dock"
    }

    private fun defaultProductName(routeType: String, label: String): String {
        return when (routeType) {
            "internal" -> "Device DAC"
            "usb" -> label.ifBlank { "USB DAC" }
            "dock" -> label.ifBlank { "Dock Audio" }
            "wired" -> label.ifBlank { "Headphone Output" }
            "bluetooth" -> label.ifBlank { "Bluetooth Output" }
            else -> label.ifBlank { "Audio Output" }
        }
    }

    private fun defaultRouteLabel(routeType: String): String {
        return when (routeType) {
            "internal" -> "Built-in output"
            "usb" -> "USB DAC"
            "dock" -> "Dock audio"
            "wired" -> "Headphone output"
            "bluetooth" -> "Bluetooth output"
            else -> "Audio output"
        }
    }

    private fun safeUsbSerial(device: UsbDevice): String? {
        return try {
            device.serialNumber
        } catch (_: SecurityException) {
            null
        } catch (_: Exception) {
            null
        }
    }

    private fun hasExpectedHardwareVolumeGeneration(generation: Long?): Boolean =
        generation == null || nativeGetRustDirectUsbHardwareVolumeGeneration(true) == generation

    private fun getRouteVolume(
        hardwareOnly: Boolean = false,
        expectedDeviceName: String? = null,
        expectedGeneration: Long? = null,
    ): Double? {
        if (expectedDeviceName != null && expectedDeviceName != activeDirectUsbDeviceName) return null
        if (!hasExpectedHardwareVolumeGeneration(expectedGeneration)) return null
        if (hasDirectUsbHardwareVolume()) {
            val hardwareVolume = nativeGetRustDirectUsbHardwareVolume()
            return hardwareVolume.takeIf {
                it.isFinite() && hasExpectedHardwareVolumeGeneration(expectedGeneration)
            }?.coerceIn(0.0, 1.0)
        }
        // STREAM_MUSIC does not control a libusb stream. Never substitute it
        // for a missing or disconnected DAC Feature Unit.
        if (hardwareOnly || expectedGeneration != null || directUsbConnection != null) return null

        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return null
        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        if (maxVolume <= 0) return 1.0

        val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        return (currentVolume.toDouble() / maxVolume.toDouble()).coerceIn(0.0, 1.0)
    }

    private fun replyToRouteVolumeOperation(
        result: MethodChannel.Result,
        operation: suspend () -> Any?,
    ) {
        mainScope.launch(Dispatchers.Main.immediate) {
            val value = try {
                operation()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e("UAC2", "Route volume operation failed", e)
                result.error("ROUTE_VOLUME_FAILED", e.message, null)
                return@launch
            }
            result.success(value)
        }
    }

    private suspend fun <T> runDirectUsbVolumeOperation(
        unavailable: T,
        requireHardwareControl: Boolean = true,
        operation: (Long) -> T,
    ): T {
        if (directUsbReleasePending) return unavailable
        val registration = directUsbConnection ?: return unavailable
        val generation = nativeGetRustDirectUsbHardwareVolumeGeneration(requireHardwareControl)
        if (generation < 0 || !directUsbVolumePermits.tryAcquire()) return unavailable
        try {
            // Requests share a worker across Activity recreation. An admitted
            // write reports the native result, even if USB responds slowly.
            val result = withContext(directUsbVolumeDispatcher) { operation(generation) }
            val sameRegistration = !directUsbReleasePending && directUsbConnection === registration
            val sameControl = !requireHardwareControl ||
                nativeGetRustDirectUsbHardwareVolumeGeneration(true) == generation
            return if (sameRegistration && sameControl) result else unavailable
        } finally {
            directUsbVolumePermits.release()
        }
    }

    /// Returns: 1 = readable hardware level, 0 = control failure, -1 = unavailable.
    private suspend fun verifyHardwareVolumeHealth(): Int {
        // Do not queue a periodic query ahead of other volume adjustments.
        if (directUsbVolumePermits.availablePermits != MAX_DIRECT_USB_VOLUME_OPERATIONS) return -1
        return runDirectUsbVolumeOperation(-1) { nativeVerifyRustDirectUsbHardwareVolumeHealth(it) }
    }

    private suspend fun setRouteVolume(
        volume: Double,
        hardwareOnly: Boolean,
        expectedDeviceName: String?,
        expectedGeneration: Long?,
        sliderCurve: Boolean,
    ): Boolean {
        if (!volume.isFinite()) return false
        if (expectedDeviceName != null && expectedDeviceName != activeDirectUsbDeviceName) return false
        if (sliderCurve && expectedGeneration == null) return false
        if (directUsbConnection != null) {
            val clamped = volume.coerceIn(0.0, 1.0)
            return runDirectUsbVolumeOperation(false) {
                (expectedGeneration == null || expectedGeneration == it) &&
                    nativeSetRustDirectUsbHardwareVolume(clamped, it, sliderCurve)
            }
        }
        if (hardwareOnly || expectedGeneration != null) return false

        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        if (audioManager.isVolumeFixed) return false

        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        if (maxVolume <= 0) return false

        val clamped = volume.coerceIn(0.0, 1.0)
        val targetVolume = (clamped * maxVolume.toDouble()).roundToInt().coerceIn(0, maxVolume)
        if (targetVolume > 0) {
            cachedMusicVolumeBeforeMute = targetVolume
        }
        suppressVolumeObserverBriefly()
        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, targetVolume, 0)
        return true
    }

    private fun getRouteMuted(
        hardwareOnly: Boolean = false,
        expectedDeviceName: String? = null,
        expectedGeneration: Long? = null,
    ): Boolean? {
        if (expectedDeviceName != null && expectedDeviceName != activeDirectUsbDeviceName) return null
        if (!hasExpectedHardwareVolumeGeneration(expectedGeneration)) return null
        if (hasDirectUsbHardwareVolume()) {
            val muted = nativeGetRustDirectUsbHardwareMute()
            if (!hasExpectedHardwareVolumeGeneration(expectedGeneration)) return null
            return when (muted) {
                0 -> false
                1 -> true
                else -> null
            }
        }
        if (hardwareOnly || expectedGeneration != null || directUsbConnection != null) return null

        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            audioManager.isStreamMute(AudioManager.STREAM_MUSIC) || currentVolume == 0
        } else {
            currentVolume == 0
        }
    }

    private suspend fun setRouteMuted(
        muted: Boolean,
        hardwareOnly: Boolean,
        expectedDeviceName: String?,
        expectedGeneration: Long?,
    ): Boolean {
        if (expectedDeviceName != null && expectedDeviceName != activeDirectUsbDeviceName) return false
        if (directUsbConnection != null) {
            return runDirectUsbVolumeOperation(false) {
                (expectedGeneration == null || expectedGeneration == it) &&
                    nativeSetRustDirectUsbHardwareMute(muted, it)
            }
        }
        if (hardwareOnly || expectedGeneration != null) return false

        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        if (audioManager.isVolumeFixed) return false

        val streamType = AudioManager.STREAM_MUSIC
        suppressVolumeObserverBriefly()
        if (muted) {
            val currentVolume = audioManager.getStreamVolume(streamType)
            if (currentVolume > 0) {
                cachedMusicVolumeBeforeMute = currentVolume
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                audioManager.adjustStreamVolume(streamType, AudioManager.ADJUST_MUTE, 0)
            }
            audioManager.setStreamVolume(streamType, 0, 0)
            return true
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            audioManager.adjustStreamVolume(streamType, AudioManager.ADJUST_UNMUTE, 0)
        }
        // Read actual OS volume — it may have been changed via hardware buttons while muted
        val currentAfterUnmute = audioManager.getStreamVolume(streamType)
        if (currentAfterUnmute == 0) {
            val maxVolume = audioManager.getStreamMaxVolume(streamType).coerceAtLeast(1)
            val restoreVolume = (cachedMusicVolumeBeforeMute ?: (maxVolume / 2).coerceAtLeast(1))
                .coerceIn(1, maxVolume)
            audioManager.setStreamVolume(streamType, restoreVolume, 0)
        }
        return true
    }

    private fun unregisterReceiverSafely(receiver: BroadcastReceiver?) {
        if (receiver == null) return
        try {
            unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
        } catch (_: Exception) {
        }
    }

    private fun suppressVolumeObserverBriefly() {
        suppressVolumeObserverRunnable?.let { volumeObserverHandler.removeCallbacks(it) }
        suppressVolumeObserver = true
        suppressVolumeObserverRunnable = Runnable { suppressVolumeObserver = false }
        volumeObserverHandler.postDelayed(suppressVolumeObserverRunnable!!, 200)
    }

    private fun registerVolumeContentObserver() {
        // Seed cached values so the first real change is detected
        val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        if (hasDirectUsbHardwareVolume()) {
            lastObservedHardwareVolume = nativeGetRustDirectUsbHardwareVolume()
            lastObservedHardwareMute = nativeGetRustDirectUsbHardwareMute()
        } else {
            val seedVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
            lastObservedVolume = seedVolume
            lastObservedMuted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                seedVolume == 0 || audioManager.isStreamMute(AudioManager.STREAM_MUSIC)
            } else {
                seedVolume == 0
            }
        }

        volumeContentObserver = object : ContentObserver(volumeObserverHandler) {
            override fun onChange(selfChange: Boolean) {
                if (suppressVolumeObserver) return
                // Debounce: cancel pending, schedule new
                volumeObserverDebounceRunnable?.let { volumeObserverHandler.removeCallbacks(it) }
                volumeObserverDebounceRunnable = Runnable {
                    val generation = if (activeDirectUsbDeviceName != null) {
                        nativeGetRustDirectUsbHardwareVolumeGeneration(true).takeIf { it >= 0 }
                    } else null
                    if (generation != null) {
                        val hwVol = nativeGetRustDirectUsbHardwareVolume()
                        val hwMute = nativeGetRustDirectUsbHardwareMute()
                        if (!hasExpectedHardwareVolumeGeneration(generation)) return@Runnable
                        val hwVolChanged = when {
                            hwVol.isNaN() && lastObservedHardwareVolume.isNaN() -> false
                            hwVol.isNaN() != lastObservedHardwareVolume.isNaN() -> true
                            hwVol.isNaN() -> false
                            lastObservedHardwareVolume.isNaN() -> true
                            else -> kotlin.math.abs(hwVol - lastObservedHardwareVolume) > 1e-6
                        }
                        val hwMuteChanged = hwMute != lastObservedHardwareMute
                        if (hwVolChanged || hwMuteChanged) {
                            lastObservedHardwareVolume = hwVol
                            lastObservedHardwareMute = hwMute
                            uac2Channel?.invokeMethod("onVolumeChanged", mapOf(
                                "volume" to hwVol.takeIf { it.isFinite() },
                                "muted" to if (hwMute in 0..1) hwMute == 1 else null,
                                "hardwareVolumeGeneration" to generation,
                            ))
                        }
                    } else {
                        val volume = getRouteVolume()
                        val muted = getRouteMuted()
                        val volRaw = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                        // Only notify Flutter if volume or mute actually changed
                        if (volRaw != lastObservedVolume || muted != lastObservedMuted) {
                            lastObservedVolume = volRaw
                            lastObservedMuted = muted
                            uac2Channel?.invokeMethod("onVolumeChanged", mapOf(
                                "volume" to volume,
                                "muted" to muted,
                            ))
                        }
                    }
                }
                volumeObserverHandler.postDelayed(volumeObserverDebounceRunnable!!, 150)
            }
        }
        contentResolver.registerContentObserver(
            android.provider.Settings.System.CONTENT_URI,
            true,
            volumeContentObserver!!,
        )
    }

    private fun unregisterVolumeContentObserver() {
        volumeContentObserver?.let { contentResolver.unregisterContentObserver(it) }
        volumeObserverDebounceRunnable?.let { volumeObserverHandler.removeCallbacks(it) }
        suppressVolumeObserverRunnable?.let { volumeObserverHandler.removeCallbacks(it) }
        volumeContentObserver = null
    }

    private fun registerUsbHotplugReceiver() {
        usbHotplugReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    UsbManager.ACTION_USB_DEVICE_ATTACHED -> {
                        // Invalidate cache on device attach
                        uac2DeviceCache = null
                        val attachedDevice: UsbDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra<UsbDevice>(UsbManager.EXTRA_DEVICE)
                        }
                        val isAudioCandidate = attachedDevice != null &&
                            isLikelyUsbAudioDevice(attachedDevice, currentRouteLabelHint())
                        if (isAudioCandidate) {
                            attachedDevice?.let {
                                usbAttachedAtElapsedMs[it.deviceName] = SystemClock.elapsedRealtime()
                            }
                            maybeRequestPermissionForConnectedUsbAudioDevices(
                                reason = "DAC connected",
                                restartPendingDelay = true,
                            )
                        }
                        // Notify Flutter if channel is available
                        if (isAudioCandidate) {
                            uac2Channel?.invokeMethod("onDeviceAttached", null)
                        }
                        audioDeviceChannel?.invokeMethod("onPlaybackDevicesChanged", null)
                    }
                    UsbManager.ACTION_USB_DEVICE_DETACHED -> {
                        // Invalidate cache on device detach
                        uac2DeviceCache = null
                        val detachedDevice: UsbDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra<UsbDevice>(UsbManager.EXTRA_DEVICE)
                        }
                        val detachedName = detachedDevice?.deviceName
                        val wasDirect = detachedName != null && detachedName == activeDirectUsbDeviceName
                        if (wasDirect) {
                            if (AppRouterRuntime.ownsUsb) stopAppRouter("usb_disconnected") else deactivateDirectUsb()
                        }
                        detachedName?.let {
                            attemptedUsbPermissionDeviceNames.remove(it)
                            usbAttachedAtElapsedMs.remove(it)
                        }
                        cancelPendingUsbPermissionPrompt()
                        pendingUac2Permission?.takeIf { it.deviceName == detachedName }?.let {
                            finishUac2Permission(it, false, "NOT_FOUND")
                        }
                        if (wasDirect || (detachedDevice != null && isLikelyUsbAudioDevice(detachedDevice))) {
                            uac2Channel?.invokeMethod("onDeviceDetached", detachedName)
                        }
                        audioDeviceChannel?.invokeMethod("onPlaybackDevicesChanged", null)
                        maybeRequestPermissionForConnectedUsbAudioDevices(reason = "device detached")
                    }
                }
            }
        }
        
        val filter = IntentFilter().apply {
            addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED)
            addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(usbHotplugReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(usbHotplugReceiver, filter)
        }
    }
    
    private val btBatteryServiceUuid = UUID.fromString("0000180f-0000-1000-8000-00805f9b34fb")
    private val btBatteryCharUuid = UUID.fromString("00002a19-0000-1000-8000-00805f9b34fb")

    private fun bluetoothAdapter(): BluetoothAdapter? =
        (getSystemService(BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    private fun ensureA2dpProxy() {
        if (a2dpProxy != null) return
        val adapter = bluetoothAdapter() ?: return
        try {
            adapter.getProfileProxy(this, object : BluetoothProfile.ServiceListener {
                override fun onServiceConnected(profile: Int, proxy: BluetoothProfile?) {
                    if (profile == BluetoothProfile.A2DP) {
                        a2dpProxy = proxy as? BluetoothA2dp
                    }
                }
                override fun onServiceDisconnected(profile: Int) {
                    if (profile == BluetoothProfile.A2DP) a2dpProxy = null
                }
            }, BluetoothProfile.A2DP)
        } catch (e: SecurityException) {
            Log.w("Bluetooth", "getProfileProxy blocked (BLUETOOTH_CONNECT not granted?): ${e.message}")
        }
    }

    private fun getBluetoothDevices(includeBonded: Boolean): List<Map<String, Any?>> {
        val a2dp = a2dpProxy
        val connectedAddresses = try {
            a2dp?.connectedDevices?.map { it.address }?.toSet() ?: emptySet()
        } catch (e: SecurityException) {
            Log.w("Bluetooth", "connectedDevices blocked: ${e.message}")
            emptySet()
        }
        val connectedDevices = a2dp?.connectedDevices ?: emptyList()
        fun deviceMap(address: String, name: String): Map<String, Any?> = mapOf(
            "address" to address,
            "name" to name.ifBlank { "Unknown" },
            "isA2dp" to true,
            "isConnected" to (address in connectedAddresses)
        )
        val result = connectedDevices.map { deviceMap(it.address, it.name ?: "Unknown") }.toMutableList()
        if (includeBonded) {
            val adapter = bluetoothAdapter()
            val bonded = try {
                adapter?.bondedDevices ?: emptySet()
            } catch (e: SecurityException) {
                Log.w("Bluetooth", "bondedDevices blocked: ${e.message}")
                emptySet()
            }
            val seen = result.map { it["address"] as String }.toMutableSet()
            for (device in bonded) {
                val address = try { device.address } catch (e: SecurityException) { continue }
                if (address in seen) {
                    // upgrade existing entry's connected flag
                    val idx = result.indexOfFirst { it["address"] == address }
                    if (idx >= 0) result[idx] = deviceMap(address, device.name ?: "Unknown")
                    continue
                }
                val name = try { device.name ?: "Unknown" } catch (e: SecurityException) { "Unknown" }
                result.add(deviceMap(address, name))
                seen.add(address)
            }
        }
        // connected first
        return result.sortedByDescending { (it["isConnected"] as Boolean) }
    }

    private fun btCodecTypeLabel(t: Int): String = when (t) {
        0 -> "SBC"; 1 -> "AAC"; 2 -> "aptX"; 3 -> "aptX HD"; 4 -> "LDAC"; else -> "Codec $t"
    }

    private fun devLogD(msg: String) {
        if (developerMode) Log.d("FlickBT", msg)
    }
    private fun btDecodeSampleRate(bits: Int): Int? = when {
        bits and 0x1 != 0 -> 44100
        bits and 0x2 != 0 -> 88200
        bits and 0x4 != 0 -> 48000
        bits and 0x8 != 0 -> 96000
        bits and 0x10 != 0 -> 176400
        bits and 0x20 != 0 -> 192000
        else -> null
    }
    private fun btDecodeBitsPerSample(bits: Int): Int? = when {
        bits and 0x1 != 0 -> 16
        bits and 0x2 != 0 -> 24
        bits and 0x4 != 0 -> 32
        else -> null
    }
    private fun btDecodeChannelMode(bits: Int): String? = when {
        bits and 0x1 != 0 -> "Mono"
        bits and 0x2 != 0 -> "Stereo"
        bits and 0x4 != 0 -> "Dual"
        else -> null
    }

    // Requires API 33+ (BluetoothA2dp.getCodecStatus is @SystemApi → reflection).
    private fun getBluetoothCodecStatus(address: String): Map<String, Any?>? {
        relaxHiddenApiPolicy()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            devLogD("getCodecStatus: skipped (API ${Build.VERSION.SDK_INT} < 33)")
            return null
        }
        val a2dp = a2dpProxy ?: run {
            devLogD("getCodecStatus: no a2dpProxy")
            return null
        }
        val device = a2dp.connectedDevices.firstOrNull { it.address == address } ?: run {
            devLogD("getCodecStatus: device $address not among ${a2dp.connectedDevices.size} connected")
            return null
        }
        return try {
            val status = a2dp.javaClass
                .getMethod("getCodecStatus", BluetoothDevice::class.java)
                .invoke(a2dp, device) ?: return null
            val config = status.javaClass.getMethod("getCodecConfig").invoke(status) ?: return null
            val codecType = config.javaClass.getMethod("getCodecType").invoke(config) as Int
            val sampleRate = config.javaClass.getMethod("getSampleRate").invoke(config) as Int
            val bitsPerSample = config.javaClass.getMethod("getBitsPerSample").invoke(config) as Int
            val channelMode = config.javaClass.getMethod("getChannelMode").invoke(config) as Int
            val statusMap = mapOf(
                "codecName" to btCodecTypeLabel(codecType),
                "sampleRate" to btDecodeSampleRate(sampleRate),
                "bitsPerSample" to btDecodeBitsPerSample(bitsPerSample),
                "channelMode" to btDecodeChannelMode(channelMode)
            )
            devLogD("getCodecStatus: $address -> ${statusMap["codecName"]} ${statusMap["sampleRate"]}Hz ${statusMap["bitsPerSample"]}-bit")
            statusMap
        } catch (e: Exception) {
            devLogD("getCodecStatus: reflection failed: ${e.message}")
            Log.w("Bluetooth", "getCodecStatus failed: ${e.message}")
            null
        }
    }

    private var hiddenApiRelaxed = false

    /// Best-effort lift of the non-SDK API blocklist for this process so the
    /// hidden Bluetooth codec methods (setCodecConfigPreference, getCodecStatus)
    /// are reachable via reflection — same technique apps like UAPP use to
    /// switch A2DP codecs on Android 8+. Device-dependent; no-op if blocked.
    /// ponytail: process-global + idempotent; this is the known one-shot exemption.
    private fun relaxHiddenApiPolicy() {
        if (hiddenApiRelaxed) return
        hiddenApiRelaxed = true
        try {
            val vmRuntimeClass = Class.forName("dalvik.system.VMRuntime")
            // Meta-reflect through Class's own public getDeclaredMethod so the
            // blocklist check on VMRuntime is bypassed.
            val getDeclaredMethod = Class::class.java.getDeclaredMethod(
                "getDeclaredMethod", String::class.java, arrayOf<Class<*>>()::class.java
            )
            val setExemptions = getDeclaredMethod.invoke(
                vmRuntimeClass,
                "setHiddenApiExemptions",
                Array<String>::class.java,
            ) as java.lang.reflect.Method
            setExemptions.invoke(null, arrayOf<Any>(arrayOf("L")))
            devLogD("relaxHiddenApiPolicy: hidden-API exemption applied")
        } catch (e: Exception) {
            devLogD("relaxHiddenApiPolicy: unavailable (${e.javaClass.simpleName}: ${e.message})")
        }
    }

    private fun setBluetoothCodecConfigNative(
        address: String, codecType: Int, sampleRate: Int, bitsPerSample: Int, channelMode: Int, ldacBitrate: Int
    ): Map<String, Any?> {
        relaxHiddenApiPolicy()
        if (codecType < 0) {
            devLogD("setCodecConfig: codecType<0 (Automatic) — letting system decide")
            return mapOf("ok" to true, "reason" to "automatic")
        }
        val a2dp = a2dpProxy ?: run {
            devLogD("setCodecConfig: no a2dpProxy")
            return mapOf("ok" to false, "reason" to "no a2dpProxy (BLUETOOTH_CONNECT not granted or profile proxy not ready)")
        }
        val device = a2dp.connectedDevices.firstOrNull { it.address == address } ?: run {
            devLogD("setCodecConfig: device $address not among ${a2dp.connectedDevices.size} connected")
            val connected = a2dp.connectedDevices.joinToString(",") { it.address }
            return mapOf("ok" to false, "reason" to "device not in A2DP connected list (count=${a2dp.connectedDevices.size}; connected=[$connected])")
        }
        devLogD("setCodecConfig: requesting ${btCodecTypeLabel(codecType)} for $address (sr=$sampleRate bps=$bitsPerSample ch=$channelMode ldac=$ldacBitrate)")
        return try {
            val codecConfigClass = Class.forName("android.bluetooth.BluetoothCodecConfig")
            val constructor = codecConfigClass.getConstructor(
                Int::class.javaPrimitiveType, Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType, Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType,
                Long::class.javaPrimitiveType, Long::class.javaPrimitiveType,
                Long::class.javaPrimitiveType, Long::class.javaPrimitiveType
            )
            val codecPriorityHighest = 1_000_000
            val cs1 = if (codecType == 4) ldacBitrate.toLong() else 0L
            val config = constructor.newInstance(
                codecType, codecPriorityHighest,
                sampleRate, bitsPerSample, channelMode,
                cs1, 0L, 0L, 0L
            )
            // ponytail: successor to the removed setCodecConfig(device, config[])
            val setMethod = a2dp.javaClass.getMethod(
                "setCodecConfigPreference",
                BluetoothDevice::class.java, codecConfigClass
            )
            val ret = setMethod.invoke(a2dp, device, config)
            // Returns void on newer mainline modules, Boolean on older ones.
            // void + no exception = applied; Dart side verifies via getCodecStatus.
            val ok = if (setMethod.returnType == Boolean::class.javaPrimitiveType) {
                (ret as? Boolean) ?: false
            } else {
                true
            }
            devLogD("setCodecConfigPreference: ${btCodecTypeLabel(codecType)} returnType=${setMethod.returnType.simpleName} -> ok=$ok")
            mapOf("ok" to ok, "reason" to if (ok) "invoke succeeded (setCodecConfigPreference)" else "setCodecConfigPreference.invoke returned false")
        } catch (e: Exception) {
            val verdict = if (e is NoSuchMethodException) {
                val codecMethods = a2dp.javaClass.methods
                    .filter { it.name.contains("Codec", ignoreCase = true) }
                    .joinToString(", ") { m ->
                        "${m.name}(${m.parameterTypes.joinToString(",") { p -> p.simpleName }})"
                    }
                "setCodecConfigPreference(BluetoothDevice, BluetoothCodecConfig) not present on this " +
                    "device's BluetoothA2dp. Available codec methods: [$codecMethods]. " +
                    "App cannot switch A2DP codec here — use Android Developer Options → Bluetooth Audio Codec."
            } else {
                "reflection failed: ${e.message}"
            }
            devLogD("setCodecConfigPreference: $verdict")
            Log.w("Bluetooth", "setCodecConfigPreference failed: $verdict")
            mapOf("ok" to false, "reason" to verdict)
        }
    }

    private fun readBluetoothBatteryLevel(address: String, result: MethodChannel.Result) {
        val adapter = bluetoothAdapter()
        if (adapter == null) { result.success(null); return }
        val device = try { adapter.getRemoteDevice(address) } catch (e: Exception) { null }
        if (device == null) { result.success(null); return }
        val handler = Handler(Looper.getMainLooper())
        var finished = false
        fun finish(value: Int?) {
            if (!finished) { finished = true; result.success(value) }
        }
        val gattCallback = object : BluetoothGattCallback() {
            private fun report(value: ByteArray?) {
                finish(if (value != null && value.isNotEmpty()) value[0].toInt() and 0xFF else null)
            }
            override fun onConnectionStateChange(g: BluetoothGatt, status: Int, newState: Int) {
                when (newState) {
                    BluetoothProfile.STATE_CONNECTED -> g.discoverServices()
                    BluetoothProfile.STATE_DISCONNECTED -> { try { g.close() } catch (_: Exception) {}; finish(null) }
                }
            }
            override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
                val svc = g.getService(btBatteryServiceUuid)
                val ch = svc?.getCharacteristic(btBatteryCharUuid)
                if (ch != null) g.readCharacteristic(ch) else { try { g.close() } catch (_: Exception) {}; finish(null) }
            }
            override fun onCharacteristicRead(g: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray, status: Int) {
                report(value); try { g.close() } catch (_: Exception) {}
            }
        }
        val gatt = try {
            device.connectGatt(this, false, gattCallback, BluetoothDevice.TRANSPORT_LE)
        } catch (e: Exception) {
            finish(null); return
        }
        if (gatt == null) { finish(null); return }
        handler.postDelayed({
            if (!finished) {
                finished = true
                try { gatt.close() } catch (_: Exception) {}
                result.success(null)
            }
        }, 4000)
    }

    private fun setBluetoothAbsoluteVolume(address: String, enabled: Boolean): Boolean {
        return try {
            Settings.Global.putInt(contentResolver, "absolute_volume_enabled", if (enabled) 1 else 0)
        } catch (e: SecurityException) {
            Log.w("Bluetooth", "absolute volume blocked (needs WRITE_SECURE_SETTINGS): ${e.message}")
            false
        } catch (e: Exception) {
            Log.w("Bluetooth", "absolute volume failed: ${e.message}")
            false
        }
    }

    /// Opens Developer Options, where "Bluetooth Audio Codec" lives (the only
    /// reliable in-system way to switch the A2DP codec on stock Android).
    /// Returns false if Developer Options is disabled/unavailable.
    private fun openDeveloperOptions(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("Bluetooth", "openDeveloperOptions failed: ${e.message}")
            false
        }
    }

    private fun registerBluetoothAclReceiver() {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = intent?.action ?: return
                val device = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra<BluetoothDevice>(BluetoothDevice.EXTRA_DEVICE)
                }
                val event = when (action) {
                    BluetoothDevice.ACTION_ACL_CONNECTED -> "connected"
                    BluetoothDevice.ACTION_ACL_DISCONNECTED -> "disconnected"
                    else -> return
                }
                val address = try { device?.address ?: "" } catch (e: SecurityException) { "" }
                val name = try { device?.name ?: "Unknown" } catch (e: SecurityException) { "Unknown" }
                bluetoothEventSink?.success(mapOf("event" to event, "address" to address, "name" to name))
            }
        }
        val filter = IntentFilter().apply {
            addAction(BluetoothDevice.ACTION_ACL_CONNECTED)
            addAction(BluetoothDevice.ACTION_ACL_DISCONNECTED)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(receiver, filter)
            }
            aclReceiver = receiver
        } catch (e: Exception) {
            Log.w("Bluetooth", "ACL receiver registration failed: ${e.message}")
        }
    }

    private fun registerAudioDeviceCallback() {
        if (audioDeviceCallback != null) {
            return
        }
        val callback = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
                // Keep the priority anchor pinned to the current music route
                // (e.g. re-pin from speaker to the 3.5mm jack when headphones
                // are plugged in mid-playback).
                priorityAnchorService.updateRouteDevice()
                audioDeviceChannel?.invokeMethod("onPlaybackDevicesChanged", null)
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
                priorityAnchorService.updateRouteDevice()
                audioDeviceChannel?.invokeMethod("onPlaybackDevicesChanged", null)
            }
        }
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audioManager.registerAudioDeviceCallback(callback, Handler(Looper.getMainLooper()))
            audioDeviceCallback = callback
        } catch (e: Exception) {
            Log.w("AudioDevice", "AudioDeviceCallback registration failed: ${e.message}")
        }
    }

    private val foregroundVolumeKeys = ForegroundVolumeKeys()

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val direction = volumeKeyDirection(event.keyCode)
        if (direction == 0) return super.dispatchKeyEvent(event)
        when (event.action) {
            KeyEvent.ACTION_DOWN -> {
                val channel = playerChannel
                val current = DacVolumeKeys.state?.generation?.takeIf {
                    channel != null && hasExpectedHardwareVolumeGeneration(it)
                }
                val captured = foregroundVolumeKeys.down(
                    event.deviceId, direction, event.downTime, event.repeatCount, current,
                )
                if (captured != null) {
                    if (captured == current) {
                        channel?.invokeMethod(
                            "adjustDacVolume",
                            mapOf("direction" to direction, "generation" to captured, "showFeedback" to true),
                        )
                    }
                    return true
                }
            }
            KeyEvent.ACTION_UP -> if (foregroundVolumeKeys.up(event.deviceId, direction, event.downTime)) {
                return true
            }
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onDestroy() {
        super.onDestroy()
        audioDeviceCallback?.let {
            try {
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.unregisterAudioDeviceCallback(it)
            } catch (e: Exception) {
                Log.w("AudioDevice", "AudioDeviceCallback unregistration failed: ${e.message}")
            }
        }
        audioDeviceCallback = null
        cancelPendingUsbPermissionPrompt()
        unregisterReceiverSafely(usbHotplugReceiver)
        pendingUac2Permission?.let { finishUac2Permission(it, false) }
        unregisterReceiverSafely(aclReceiver)
        aclReceiver = null
        unregisterVolumeContentObserver()
        justAudioProcessingController.release()
        usbHotplugReceiver = null
        usbPermissionReceiver = null
        try {
            bluetoothAdapter()?.closeProfileProxy(BluetoothProfile.A2DP, a2dpProxy)
        } catch (e: Exception) {
            Log.w("Bluetooth", "closeProfileProxy failed: ${e.message}")
        }
        a2dpProxy = null
        if (pendingAppRouterResult != null) {
            pendingAppRouterResult?.error("CANCELLED", "Activity closed before capture consent.", null)
            pendingAppRouterResult = null
            AppRouterRuntime.ownsUsb = false
            AppRouterRuntime.phase = "stopped"
            AppRouterRuntime.finishDiagnostics("activity_destroyed")
        }
        if (killIsochronousUsbOnQuit && !AppRouterRuntime.ownsUsb) {
            deactivateDirectUsb()
        }
        // A configuration change keeps the cached engine and its presence
        // client alive; only a real exit should tear the SDK down.
        if (isFinishing) {
            DiscordPresenceBridge.shutdown()
        }
    }

    companion object {
        private const val ACTION_USB_PERMISSION = "com.mossapps.flick.USB_PERMISSION"
        private var nextUsbPermissionRequestId = 1002
        // The native route and its USB interface ownership outlive Activity recreation.
        private var directUsbConnection: DirectUsbConnection? = null
        private var directUsbReleasePending = false
        private val directUsbReleaseHandler = Handler(Looper.getMainLooper())
        private val directUsbReleaseWaiters = mutableListOf<MethodChannel.Result>()
        private const val MAX_DIRECT_USB_VOLUME_OPERATIONS = 4
        private val directUsbVolumeDispatcher = Dispatchers.IO.limitedParallelism(1)
        private val directUsbVolumePermits = Semaphore(MAX_DIRECT_USB_VOLUME_OPERATIONS)

        /** Called on the main thread, only after the router native session stopped. */
        internal fun releaseAppRouterDirectUsb() {
            directUsbConnection?.claims?.release()
            directUsbConnection = null
            directUsbReleasePending = false
            DacVolumeKeys.state = null
            directUsbReleaseWaiters.toList().also {
                directUsbReleaseWaiters.clear()
            }.forEach { it.success(true) }
        }

        internal fun updateDacVolume(generation: Long?, percent: Int?) {
            if (generation == null) {
                DacVolumeKeys.state = null
            } else if (percent != null && !directUsbReleasePending && directUsbConnection != null &&
                nativeGetRustDirectUsbHardwareVolumeGeneration(true) == generation
            ) {
                DacVolumeKeys.state = DacVolumeState(generation, percent.coerceIn(0, 100))
            } else if (DacVolumeKeys.state?.generation == generation) {
                DacVolumeKeys.state = null
            }
        }

        @JvmStatic
        private external fun nativeGetRustDirectUsbHardwareVolumeGeneration(requireHardwareControl: Boolean): Long
    }

    private external fun nativeRegisterRustDirectUsbDevice(
        fd: Int,
        vendorId: Int,
        productId: Int,
        productName: String,
        deviceName: String?,
        claimedInterfaces: IntArray,
    ): Boolean
    private external fun nativeSetRustDirectUsbPlaybackFormat(
        sampleRate: Int,
        bitDepth: Int,
        channels: Int,
        isDop: Boolean,
        isNativeDsd: Boolean,
        fixedSampleRate: Boolean,
    ): Boolean
    private external fun nativeSetRustDirectUsbLockEnabled(enabled: Boolean): Boolean
    private external fun nativeHasRustDirectUsbHardwareVolume(): Boolean
    private external fun nativeGetRustDirectUsbHardwareVolume(): Double
    private external fun nativeGetRustDirectUsbHardwareVolumeSliderFloor(generation: Long): Double
    private external fun nativeSetRustDirectUsbHardwareVolume(volume: Double, generation: Long, sliderCurve: Boolean): Boolean
    private external fun nativeQueueRustDirectUsbHardwareVolumeRestore(
        volume: Double,
        generation: Long,
        stageOnly: Boolean,
    ): Boolean
    private external fun nativeGetRustDirectUsbHardwareMute(): Int
    private external fun nativeSetRustDirectUsbHardwareMute(muted: Boolean, generation: Long): Boolean
    private external fun nativeVerifyRustDirectUsbHardwareVolumeHealth(generation: Long): Int
    private external fun nativeGetRustAudioDebugStateJson(): String?
    private external fun nativeClearRustDirectUsbPlayback(): Boolean
    private external fun nativeWaitRustDirectUsbSessionStopped(timeoutMs: Int): Boolean
    private external fun nativeSetRustDirectUsbReconnectTarget(
        deviceName: String?,
        cancel: Boolean
    ): Boolean
    private external fun nativeIsRustDirectUsbSessionActive(): Boolean
    private external fun nativeMarkRustDirectUsbFallback(reason: String?): Boolean
    private external fun nativeSetRustDeveloperMode(enabled: Boolean)
}
