#!/usr/bin/env bash
set -e

echo "Creating project structure..."
mkdir -p app/src/main/java/com/amoled/musicplayer
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/drawable

cat << 'EOF' > settings.gradle.kts
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "AmoledMusicPlayer"
include(":app")
EOF

cat << 'EOF' > build.gradle.kts
plugins {
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false
}
EOF

cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF

cat << 'EOF' > app/build.gradle.kts
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.amoled.musicplayer"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.amoled.musicplayer"
        minSdk = 26
        targetSdk = 35
        versionCode = 4
        versionName = "1.3"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation(platform("androidx.compose:compose-bom:2024.12.01"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.documentfile:documentfile:1.0.1")
    implementation("androidx.palette:palette-ktx:1.0.0")
    implementation("androidx.media3:media3-exoplayer:1.5.1")
    implementation("androidx.media3:media3-session:1.5.1")
    implementation("androidx.media3:media3-common:1.5.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("com.google.code.gson:gson:2.11.0")
}
EOF

cat << 'EOF' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">Music Player</string>
</resources>
EOF

cat << 'EOF' > app/src/main/res/values/themes.xml
<resources>
    <style name="Theme.AmoledMusicPlayer" parent="android:Theme.Material.NoActionBar">
        <item name="android:windowBackground">#000000</item>
        <item name="android:statusBarColor">#000000</item>
        <item name="android:navigationBarColor">#000000</item>
    </style>
</resources>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_launcher_foreground.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#1DB954"
        android:pathData="M54,18C34.12,18 18,34.12 18,54s16.12,36 36,36 36,-16.12 36,-36S73.88,18 54,18zM66,43h-9v21.5c0,4.14 -3.36,7.5 -7.5,7.5S42,68.64 42,64.5s3.36,-7.5 7.5,-7.5c1.28,0 2.48,0.32 3.5,0.89V37h13V43z"/>
</vector>
EOF

cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_launcher_foreground"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:theme="@style/Theme.AmoledMusicPlayer">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".PlaybackService"
            android:exported="true"
            android:foregroundServiceType="mediaPlayback">
            <intent-filter>
                <action android:name="androidx.media3.session.MediaSessionService" />
            </intent-filter>
        </service>
    </application>
</manifest>
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/Models.kt
package com.amoled.musicplayer

data class Song(
    val uriString: String,
    val title: String,
    val artist: String,
    val durationMs: Long,
    val lastModified: Long,
    val fileName: String = ""
) {
    fun normalizedKey(): String {
        val cleanTitle = title.trim().lowercase()
        val cleanArtist = artist.trim().lowercase()
        return if (cleanArtist.isNotBlank() && cleanArtist != "unknown artist") {
            "$cleanTitle|$cleanArtist"
        } else {
            cleanTitle
        }
    }
}

data class UserPlaylist(
    val id: String,
    val name: String,
    val songUris: List<String>
)

enum class SortOption(val label: String) {
    TITLE_ASC("Title (A - Z)"),
    TITLE_DESC("Title (Z - A)"),
    DURATION_DESC("Longest First"),
    RECENT("Recently Added")
}

data class LanDevice(
    val deviceId: String,
    val deviceName: String,
    val platform: String,
    val host: String,
    val port: Int
)

data class RemotePlaybackState(
    val title: String = "",
    val artist: String = "",
    val fileName: String = "",
    val isPlaying: Boolean = false,
    val positionMs: Long = 0L,
    val durationMs: Long = 0L,
    val shuffleEnabled: Boolean = false,
    val repeatMode: Int = 2
)

data class PortablePlaylist(
    val id: String,
    val name: String,
    val trackKeys: List<String>
)

data class LanPacket(
    val type: String,
    val senderId: String = "",
    val senderName: String = "",
    val senderPlatform: String = "android",
    val title: String = "",
    val artist: String = "",
    val fileName: String = "",
    val isPlaying: Boolean = false,
    val positionMs: Long = 0L,
    val durationMs: Long = 0L,
    val shuffleEnabled: Boolean = false,
    val repeatMode: Int = 2,
    val favoriteKeys: List<String> = emptyList(),
    val playlists: List<PortablePlaylist> = emptyList()
)
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/AudioEffectsManager.kt
package com.amoled.musicplayer

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

object AudioEffectsManager {
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var currentSessionId: Int = 0

    var isEnabled by mutableStateOf(false)
        private set
    var minBandLevel by mutableIntStateOf(-1500)
        private set
    var maxBandLevel by mutableIntStateOf(1500)
        private set
    val bandLevels = mutableStateListOf<Int>()
    val bandLabels = mutableStateListOf<String>()
    val presetNames = mutableStateListOf<String>()
    var selectedPresetIndex by mutableIntStateOf(-1)
        private set
    var bassStrength by mutableIntStateOf(0)
        private set
    var isAvailable by mutableStateOf(false)
        private set

    fun bindToSession(sessionId: Int) {
        if (sessionId == 0) return
        if (sessionId == currentSessionId && equalizer != null) return
        release()
        currentSessionId = sessionId
        try {
            val eq = Equalizer(0, sessionId)
            val range = eq.bandLevelRange
            minBandLevel = range[0].toInt()
            maxBandLevel = range[1].toInt()

            val numBands = eq.numberOfBands.toInt()
            val savedLevels = bandLevels.toList()
            bandLevels.clear()
            bandLabels.clear()

            for (i in 0 until numBands) {
                val freqHz = eq.getCenterFreq(i.toShort()) / 1000
                val label = if (freqHz >= 1000) "${freqHz / 1000}kHz" else "${freqHz}Hz"
                bandLabels.add(label)
                val level = if (i < savedLevels.size) {
                    savedLevels[i].coerceIn(minBandLevel, maxBandLevel)
                } else {
                    eq.getBandLevel(i.toShort()).toInt()
                }
                bandLevels.add(level)
                eq.setBandLevel(i.toShort(), level.toShort())
            }

            presetNames.clear()
            val numPresets = eq.numberOfPresets.toInt()
            for (p in 0 until numPresets) {
                presetNames.add(eq.getPresetName(p.toShort()))
            }

            eq.enabled = isEnabled
            equalizer = eq

            val bb = BassBoost(0, sessionId)
            if (bb.strengthSupported) {
                bb.setStrength(bassStrength.toShort())
                bb.enabled = isEnabled
            }
            bassBoost = bb
            isAvailable = true
        } catch (_: Exception) {
            isAvailable = false
        }
    }

    fun setEqualizerEnabled(enabled: Boolean) {
        isEnabled = enabled
        try {
            equalizer?.enabled = enabled
            bassBoost?.enabled = enabled
        } catch (_: Exception) {
        }
    }

    fun setBandLevel(bandIndex: Int, level: Int) {
        if (bandIndex !in bandLevels.indices) return
        val clamped = level.coerceIn(minBandLevel, maxBandLevel)
        bandLevels[bandIndex] = clamped
        selectedPresetIndex = -1
        try {
            equalizer?.setBandLevel(bandIndex.toShort(), clamped.toShort())
        } catch (_: Exception) {
        }
    }

    fun applyPreset(presetIndex: Int) {
        val eq = equalizer ?: return
        try {
            eq.usePreset(presetIndex.toShort())
            selectedPresetIndex = presetIndex
            for (i in bandLevels.indices) {
                bandLevels[i] = eq.getBandLevel(i.toShort()).toInt()
            }
        } catch (_: Exception) {
        }
    }

    fun setBassBoostStrength(strength: Int) {
        val clamped = strength.coerceIn(0, 1000)
        bassStrength = clamped
        try {
            bassBoost?.setStrength(clamped.toShort())
        } catch (_: Exception) {
        }
    }

    fun release() {
        try {
            equalizer?.release()
        } catch (_: Exception) {
        }
        try {
            bassBoost?.release()
        } catch (_: Exception) {
        }
        equalizer = null
        bassBoost = null
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/StorageHelper.kt
package com.amoled.musicplayer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.util.LruCache
import androidx.compose.ui.graphics.Color
import androidx.documentfile.provider.DocumentFile
import androidx.palette.graphics.Palette
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.util.UUID

object StorageHelper {
    private const val PREFS_NAME = "amoled_music_prefs"
    private const val KEY_FOLDER_URI = "selected_folder_uri"
    private const val KEY_FAVORITES = "favorite_uris"
    private const val KEY_PLAYLISTS = "user_playlists"
    private const val KEY_DEVICE_ID = "lan_device_id"

    private val gson = Gson()
    private val artCache = object : LruCache<String, Bitmap>(50) {}
    private val colorPairCache = object : LruCache<String, Pair<Color, Color>>(80) {}

    private val audioExtensions = setOf("mp3", "m4a", "aac", "flac", "wav", "ogg", "opus")

    fun getOrCreateDeviceId(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existing = prefs.getString(KEY_DEVICE_ID, null)
        if (!existing.isNullOrBlank()) return existing
        val generated = "android-${UUID.randomUUID().toString().take(8)}"
        prefs.edit().putString(KEY_DEVICE_ID, generated).apply()
        return generated
    }

    fun saveFolderUri(context: Context, uri: Uri) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_FOLDER_URI, uri.toString())
            .apply()
    }

    fun getSavedFolderUri(context: Context): Uri? {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_FOLDER_URI, null) ?: return null
        return Uri.parse(raw)
    }

    fun getFolderDisplayName(context: Context, uri: Uri): String {
        return DocumentFile.fromTreeUri(context, uri)?.name ?: "Selected Folder"
    }

    suspend fun loadSongsFromFolder(context: Context, folderUri: Uri): List<Song> = withContext(Dispatchers.IO) {
        val rootDoc = DocumentFile.fromTreeUri(context, folderUri) ?: return@withContext emptyList()
        val files = rootDoc.listFiles()
        val songs = mutableListOf<Song>()

        for (doc in files) {
            if (!doc.isFile) continue
            val fileName = doc.name ?: continue
            val ext = fileName.substringAfterLast('.', "").lowercase()
            val mime = doc.type ?: ""
            if (!mime.startsWith("audio/") && ext !in audioExtensions) continue

            var title = fileName.substringBeforeLast('.')
            var artist = "Unknown Artist"
            var duration = 0L

            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(context, doc.uri)
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)?.takeIf { it.isNotBlank() }?.let {
                    title = it
                }
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)?.takeIf { it.isNotBlank() }?.let {
                    artist = it
                }
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()?.let {
                    duration = it
                }
            } catch (_: Exception) {
            } finally {
                try {
                    retriever.release()
                } catch (_: Exception) {
                }
            }

            songs.add(
                Song(
                    uriString = doc.uri.toString(),
                    title = title,
                    artist = artist,
                    durationMs = duration,
                    lastModified = doc.lastModified(),
                    fileName = fileName
                )
            )
        }
        songs.sortedBy { it.title.lowercase() }
    }

    suspend fun loadAlbumArt(context: Context, uriString: String): Bitmap? = withContext(Dispatchers.IO) {
        artCache.get(uriString)?.let { return@withContext it }
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, Uri.parse(uriString))
            val bytes = retriever.embeddedPicture ?: return@withContext null
            val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
            if (bmp != null) artCache.put(uriString, bmp)
            bmp
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun darkenSwatchColor(rawInt: Int, factor: Float): Color {
        val r = ((android.graphics.Color.red(rawInt) * factor).toInt()).coerceIn(12, 225)
        val g = ((android.graphics.Color.green(rawInt) * factor).toInt()).coerceIn(12, 225)
        val b = ((android.graphics.Color.blue(rawInt) * factor).toInt()).coerceIn(12, 225)
        return Color(r, g, b)
    }

    suspend fun extractCoverAccentColors(context: Context, uriString: String): Pair<Color, Color> = withContext(Dispatchers.IO) {
        colorPairCache.get(uriString)?.let { return@withContext it }
        val defaultPair = Pair(Color(0xFF144B27), Color(0xFF0A2E17))
        val bmp = loadAlbumArt(context, uriString) ?: return@withContext defaultPair
        val palette = Palette.from(bmp).generate()

        val primaryRaw = palette.vibrantSwatch?.rgb
            ?: palette.darkVibrantSwatch?.rgb
            ?: palette.dominantSwatch?.rgb
            ?: palette.darkMutedSwatch?.rgb
            ?: return@withContext defaultPair

        val secondaryRaw = palette.darkVibrantSwatch?.rgb
            ?: palette.mutedSwatch?.rgb
            ?: palette.darkMutedSwatch?.rgb
            ?: primaryRaw

        val primaryColor = darkenSwatchColor(primaryRaw, 0.72f)
        val secondaryColor = if (secondaryRaw == primaryRaw) {
            darkenSwatchColor(primaryRaw, 0.42f)
        } else {
            darkenSwatchColor(secondaryRaw, 0.55f)
        }

        val pair = Pair(primaryColor, secondaryColor)
        colorPairCache.put(uriString, pair)
        pair
    }

    fun getFavorites(context: Context): Set<String> {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getStringSet(KEY_FAVORITES, emptySet()) ?: emptySet()
    }

    fun toggleFavorite(context: Context, uriString: String): Set<String> {
        val current = getFavorites(context).toMutableSet()
        if (current.contains(uriString)) current.remove(uriString) else current.add(uriString)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putStringSet(KEY_FAVORITES, current)
            .apply()
        return current
    }

    fun getPlaylists(context: Context): List<UserPlaylist> {
        val json = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_PLAYLISTS, null) ?: return emptyList()
        val type = object : TypeToken<List<UserPlaylist>>() {}.type
        return try {
            gson.fromJson(json, type) ?: emptyList()
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun savePlaylists(context: Context, playlists: List<UserPlaylist>) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_PLAYLISTS, gson.toJson(playlists))
            .apply()
    }

    fun findMatchingSong(songs: List<Song>, title: String, artist: String, fileName: String): Song? {
        val cleanTitle = title.trim().lowercase()
        val cleanArtist = artist.trim().lowercase()
        val cleanFile = fileName.trim().lowercase()

        if (cleanTitle.isNotBlank() && cleanArtist.isNotBlank() && cleanArtist != "unknown artist") {
            songs.find {
                it.title.trim().equals(cleanTitle, ignoreCase = true) &&
                    it.artist.trim().equals(cleanArtist, ignoreCase = true)
            }?.let { return it }
        }
        if (cleanFile.isNotBlank()) {
            songs.find { it.fileName.trim().equals(cleanFile, ignoreCase = true) }?.let { return it }
        }
        if (cleanTitle.isNotBlank()) {
            songs.find { it.title.trim().equals(cleanTitle, ignoreCase = true) }?.let { return it }
        }
        return null
    }

    fun findSongByTrackKey(songs: List<Song>, key: String): Song? {
        val parts = key.split("|", limit = 2)
        val t = parts.getOrElse(0) { "" }
        val a = parts.getOrElse(1) { "" }
        return findMatchingSong(songs, t, a, "")
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/LanSyncManager.kt
package com.amoled.musicplayer

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Build
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.google.gson.Gson
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.io.PrintWriter
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket

class LanSyncManager(
    private val context: Context,
    private val onRemoteCommand: (LanPacket) -> LanPacket
) {
    companion object {
        const val SERVICE_TYPE = "_amoledmusic._tcp."
    }

    private val gson = Gson()
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val nsdManager = context.getSystemService(Context.NSD_SERVICE) as NsdManager

    val localDeviceId: String = StorageHelper.getOrCreateDeviceId(context)
    val localDeviceName: String = Build.MODEL?.takeIf { it.isNotBlank() } ?: "Android Phone"

    val discoveredDevices = mutableStateListOf<LanDevice>()
    var activeTargetDevice by mutableStateOf<LanDevice?>(null)
    var remotePlaybackState by mutableStateOf<RemotePlaybackState?>(null)

    private var serverSocket: ServerSocket? = null
    private var serverJob: Job? = null
    private var registrationListener: NsdManager.RegistrationListener? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var isStarted = false

    fun start() {
        if (isStarted) return
        isStarted = true
        try {
            val socket = ServerSocket(0)
            serverSocket = socket
            val localPort = socket.localPort

            serverJob = scope.launch {
                while (isActive && !socket.isClosed) {
                    try {
                        val client = socket.accept()
                        launch { handleClient(client) }
                    } catch (_: Exception) {
                    }
                }
            }

            registerNsdService(localPort)
            startNsdDiscovery()
        } catch (_: Exception) {
            isStarted = false
        }
    }

    private fun handleClient(client: Socket) {
        try {
            client.soTimeout = 4000
            val reader = BufferedReader(InputStreamReader(client.getInputStream(), Charsets.UTF_8))
            val writer = PrintWriter(OutputStreamWriter(client.getOutputStream(), Charsets.UTF_8), true)
            val line = reader.readLine()
            if (!line.isNullOrBlank()) {
                val incoming = gson.fromJson(line, LanPacket::class.java)
                val response = onRemoteCommand(incoming)
                writer.println(gson.toJson(response))
            }
        } catch (_: Exception) {
        } finally {
            try {
                client.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun registerNsdService(port: Int) {
        val serviceInfo = NsdServiceInfo().apply {
            serviceName = "AmoledMusic-$localDeviceId"
            serviceType = SERVICE_TYPE
            setPort(port)
            setAttribute("id", localDeviceId)
            setAttribute("name", localDeviceName)
            setAttribute("platform", "android")
        }

        val listener = object : NsdManager.RegistrationListener {
            override fun onServiceRegistered(info: NsdServiceInfo) {}
            override fun onRegistrationFailed(info: NsdServiceInfo, errorCode: Int) {}
            override fun onServiceUnregistered(info: NsdServiceInfo) {}
            override fun onUnregistrationFailed(info: NsdServiceInfo, errorCode: Int) {}
        }
        registrationListener = listener
        try {
            nsdManager.registerService(serviceInfo, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
        }
    }

    private fun startNsdDiscovery() {
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) {}
            override fun onDiscoveryStopped(serviceType: String) {}
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {}
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                if (!serviceInfo.serviceType.contains("_amoledmusic")) return
                if (serviceInfo.serviceName.contains(localDeviceId)) return
                resolvePeer(serviceInfo)
            }

            override fun onServiceLost(serviceInfo: NsdServiceInfo) {
                val lostName = serviceInfo.serviceName
                scope.launch(Dispatchers.Main) {
                    discoveredDevices.removeAll { lostName.contains(it.deviceId) }
                    if (activeTargetDevice != null && lostName.contains(activeTargetDevice!!.deviceId)) {
                        activeTargetDevice = null
                        remotePlaybackState = null
                    }
                }
            }
        }
        discoveryListener = listener
        try {
            nsdManager.discoverServices(SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
        }
    }

    @Suppress("DEPRECATION")
    private fun resolvePeer(serviceInfo: NsdServiceInfo) {
        try {
            nsdManager.resolveService(serviceInfo, object : NsdManager.ResolveListener {
                override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) {}
                override fun onServiceResolved(resolved: NsdServiceInfo) {
                    val hostAddress = resolved.host?.hostAddress ?: return
                    val port = resolved.port
                    val attrs = resolved.attributes
                    val id = attrs["id"]?.toString(Charsets.UTF_8)
                        ?: resolved.serviceName.removePrefix("AmoledMusic-")
                    if (id == localDeviceId) return

                    val name = attrs["name"]?.toString(Charsets.UTF_8) ?: "Windows PC"
                    val platform = attrs["platform"]?.toString(Charsets.UTF_8) ?: "windows"

                    val peer = LanDevice(
                        deviceId = id,
                        deviceName = name,
                        platform = platform,
                        host = hostAddress,
                        port = port
                    )
                    scope.launch(Dispatchers.Main) {
                        val existingIndex = discoveredDevices.indexOfFirst { it.deviceId == id }
                        if (existingIndex >= 0) {
                            discoveredDevices[existingIndex] = peer
                        } else {
                            discoveredDevices.add(peer)
                        }
                    }
                }
            })
        } catch (_: Exception) {
        }
    }

    suspend fun sendPacket(device: LanDevice, packet: LanPacket): LanPacket? = withContext(Dispatchers.IO) {
        val enriched = packet.copy(
            senderId = localDeviceId,
            senderName = localDeviceName,
            senderPlatform = "android"
        )
        var socket: Socket? = null
        try {
            socket = Socket()
            socket.connect(InetSocketAddress(device.host, device.port), 2500)
            socket.soTimeout = 3000
            val writer = PrintWriter(OutputStreamWriter(socket.getOutputStream(), Charsets.UTF_8), true)
            val reader = BufferedReader(InputStreamReader(socket.getInputStream(), Charsets.UTF_8))
            writer.println(gson.toJson(enriched))
            val replyLine = reader.readLine()
            if (!replyLine.isNullOrBlank()) {
                gson.fromJson(replyLine, LanPacket::class.java)
            } else null
        } catch (_: Exception) {
            null
        } finally {
            try {
                socket?.close()
            } catch (_: Exception) {
            }
        }
    }

    fun stop() {
        isStarted = false
        try {
            registrationListener?.let { nsdManager.unregisterService(it) }
        } catch (_: Exception) {
        }
        try {
            discoveryListener?.let { nsdManager.stopServiceDiscovery(it) }
        } catch (_: Exception) {
        }
        try {
            serverJob?.cancel()
            serverSocket?.close()
        } catch (_: Exception) {
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/PlaybackService.kt
package com.amoled.musicplayer

import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

class PlaybackService : MediaSessionService() {
    private var mediaSession: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        val audioAttributes = AudioAttributes.Builder()
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .setUsage(C.USAGE_MEDIA)
            .build()

        val player = ExoPlayer.Builder(this)
            .setAudioAttributes(audioAttributes, true)
            .setHandleAudioBecomingNoisy(true)
            .build()

        AudioEffectsManager.bindToSession(player.audioSessionId)
        player.addListener(object : Player.Listener {
            override fun onAudioSessionIdChanged(audioSessionId: Int) {
                AudioEffectsManager.bindToSession(audioSessionId)
            }
        })

        mediaSession = MediaSession.Builder(this, player).build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? {
        return mediaSession
    }

    override fun onDestroy() {
        AudioEffectsManager.release()
        mediaSession?.run {
            player.release()
            release()
            mediaSession = null
        }
        super.onDestroy()
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/MainActivity.kt
package com.amoled.musicplayer

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.QueueMusic
import androidx.compose.material.icons.automirrored.filled.Sort
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.MoreExecutors
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.util.UUID
import java.util.concurrent.TimeUnit

private val AmoledBlack = Color(0xFF000000)
private val SurfaceDark = Color(0xFF121212)
private val CardElevated = Color(0xFF1E1E1E)
private val SpotifyGreen = Color(0xFF1DB954)
private val TextPrimary = Color(0xFFFFFFFF)
private val TextSecondary = Color(0xFFB3B3B3)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            val darkColors = darkColorScheme(
                primary = SpotifyGreen,
                onPrimary = AmoledBlack,
                background = AmoledBlack,
                surface = SurfaceDark,
                surfaceVariant = CardElevated,
                onBackground = TextPrimary,
                onSurface = TextPrimary,
                onSurfaceVariant = TextSecondary
            )
            MaterialTheme(colorScheme = darkColors) {
                Surface(modifier = Modifier.fillMaxSize(), color = AmoledBlack) {
                    MusicPlayerApp()
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MusicPlayerApp() {
    val context = LocalContext.current
    val uiScope = rememberCoroutineScope()

    var folderUri by remember { mutableStateOf(StorageHelper.getSavedFolderUri(context)) }
    var folderName by remember { mutableStateOf(folderUri?.let { StorageHelper.getFolderDisplayName(context, it) } ?: "") }
    var allSongs by remember { mutableStateOf<List<Song>>(emptyList()) }
    var isLoadingSongs by remember { mutableStateOf(false) }

    var favorites by remember { mutableStateOf(StorageHelper.getFavorites(context)) }
    var playlists by remember { mutableStateOf(StorageHelper.getPlaylists(context)) }
    var selectedPlaylistId by remember { mutableStateOf<String?>(null) }

    var selectedTab by remember { mutableIntStateOf(0) }
    var searchQuery by remember { mutableStateOf("") }
    var isSearchActive by remember { mutableStateOf(false) }
    var sortOption by remember { mutableStateOf(SortOption.TITLE_ASC) }
    var showSortMenu by remember { mutableStateOf(false) }

    var controller by remember { mutableStateOf<MediaController?>(null) }
    var currentMediaUri by remember { mutableStateOf<String?>(null) }
    var currentQueueIndex by remember { mutableIntStateOf(0) }
    var queueItems by remember { mutableStateOf<List<Song>>(emptyList()) }
    var isPlaying by remember { mutableStateOf(false) }
    var shuffleEnabled by remember { mutableStateOf(false) }
    var repeatMode by remember { mutableIntStateOf(Player.REPEAT_MODE_ALL) }
    var currentPosition by remember { mutableLongStateOf(0L) }
    var totalDuration by remember { mutableLongStateOf(0L) }

    var showFullPlayer by remember { mutableStateOf(false) }
    var showQueueSheet by remember { mutableStateOf(false) }
    var showEqualizerSheet by remember { mutableStateOf(false) }
    var showDevicesSheet by remember { mutableStateOf(false) }
    var showSleepDialog by remember { mutableStateOf(false) }
    var sleepRemainingSec by remember { mutableIntStateOf(0) }
    var sleepAfterSong by remember { mutableStateOf(false) }

    var songForPlaylistDialog by remember { mutableStateOf<Song?>(null) }
    var showCreatePlaylistDialog by remember { mutableStateOf(false) }

    // Floating pop-up feedback pill
    var popupMessage by remember { mutableStateOf<String?>(null) }
    var popupTriggerId by remember { mutableIntStateOf(0) }

    fun showActionPopup(message: String) {
        popupMessage = message
        popupTriggerId += 1
    }

    LaunchedEffect(popupTriggerId) {
        if (popupTriggerId > 0) {
            delay(1800L)
            popupMessage = null
        }
    }

    fun Song.toMediaItem(): MediaItem {
        return MediaItem.Builder()
            .setMediaId(uriString)
            .setUri(Uri.parse(uriString))
            .setMediaMetadata(
                MediaMetadata.Builder()
                    .setTitle(title)
                    .setArtist(artist)
                    .build()
            )
            .build()
    }

    fun syncQueueFromController(mc: MediaController, songCatalog: List<Song>) {
        val count = mc.mediaItemCount
        val list = mutableListOf<Song>()
        for (i in 0 until count) {
            val item = mc.getMediaItemAt(i)
            val id = item.mediaId
            val found = songCatalog.find { it.uriString == id }
            if (found != null) {
                list.add(found)
            } else {
                list.add(
                    Song(
                        uriString = id,
                        title = item.mediaMetadata.title?.toString() ?: "Track ${i + 1}",
                        artist = item.mediaMetadata.artist?.toString() ?: "Unknown Artist",
                        durationMs = 0L,
                        lastModified = 0L
                    )
                )
            }
        }
        queueItems = list
        currentQueueIndex = mc.currentMediaItemIndex.coerceAtLeast(0)
        currentMediaUri = mc.currentMediaItem?.mediaId
    }

    fun playLocalQueue(queue: List<Song>, startIndex: Int, startPositionMs: Long = 0L) {
        val mc = controller ?: return
        if (queue.isEmpty()) return
        val items = queue.map { it.toMediaItem() }
        mc.setMediaItems(items, startIndex, startPositionMs)
        mc.prepare()
        mc.play()
        syncQueueFromController(mc, allSongs)
    }

    // Export local favorites & playlists as portable track keys for Wi-Fi sync
    fun buildPortableLibraryPacket(type: String): LanPacket {
        val catalog = allSongs
        val favKeys = favorites.mapNotNull { uri ->
            catalog.find { it.uriString == uri }?.normalizedKey()
        }.distinct()

        val portablePlaylists = playlists.map { pl ->
            PortablePlaylist(
                id = pl.id,
                name = pl.name,
                trackKeys = pl.songUris.mapNotNull { uri ->
                    catalog.find { it.uriString == uri }?.normalizedKey()
                }.distinct()
            )
        }

        val activeSong = queueItems.getOrNull(currentQueueIndex)
            ?: catalog.find { it.uriString == currentMediaUri }

        return LanPacket(
            type = type,
            title = activeSong?.title ?: "",
            artist = activeSong?.artist ?: "",
            fileName = activeSong?.fileName ?: "",
            isPlaying = isPlaying,
            positionMs = currentPosition,
            durationMs = totalDuration,
            shuffleEnabled = shuffleEnabled,
            repeatMode = repeatMode,
            favoriteKeys = favKeys,
            playlists = portablePlaylists
        )
    }

    // Merge incoming favorites & playlists from connected Windows PC
    fun mergeIncomingLibrary(packet: LanPacket) {
        val catalog = allSongs
        if (catalog.isEmpty()) return

        if (packet.favoriteKeys.isNotEmpty()) {
            val updatedFavs = favorites.toMutableSet()
            var changed = false
            for (key in packet.favoriteKeys) {
                val match = StorageHelper.findSongByTrackKey(catalog, key)
                if (match != null && updatedFavs.add(match.uriString)) {
                    changed = true
                }
            }
            if (changed) {
                favorites = updatedFavs
                context.getSharedPreferences("amoled_music_prefs", android.content.Context.MODE_PRIVATE)
                    .edit()
                    .putStringSet("favorite_uris", updatedFavs)
                    .apply()
            }
        }

        if (packet.playlists.isNotEmpty()) {
            val currentPlaylists = playlists.toMutableList()
            var playlistChanged = false
            for (remotePl in packet.playlists) {
                val matchedUris = remotePl.trackKeys.mapNotNull { key ->
                    StorageHelper.findSongByTrackKey(catalog, key)?.uriString
                }.distinct()
                if (matchedUris.isEmpty()) continue

                val existingIdx = currentPlaylists.indexOfFirst {
                    it.id == remotePl.id || it.name.equals(remotePl.name, ignoreCase = true)
                }
                if (existingIdx >= 0) {
                    val existing = currentPlaylists[existingIdx]
                    val mergedUris = (existing.songUris + matchedUris).distinct()
                    if (mergedUris.size != existing.songUris.size) {
                        currentPlaylists[existingIdx] = existing.copy(songUris = mergedUris)
                        playlistChanged = true
                    }
                } else {
                    currentPlaylists.add(
                        UserPlaylist(
                            id = remotePl.id.ifBlank { UUID.randomUUID().toString() },
                            name = remotePl.name,
                            songUris = matchedUris
                        )
                    )
                    playlistChanged = true
                }
            }
            if (playlistChanged) {
                playlists = currentPlaylists
                StorageHelper.savePlaylists(context, currentPlaylists)
            }
        }
    }

    // Local Wi-Fi Link Manager (NSD + Lightweight JSON TCP Server)
    val lanSyncManager = remember {
        LanSyncManager(context) { incoming ->
            uiScope.launch {
                val mc = controller
                when (incoming.type) {
                    "CMD_PLAY_PAUSE" -> mc?.let { if (it.isPlaying) it.pause() else it.play() }
                    "CMD_PLAY" -> mc?.play()
                    "CMD_PAUSE" -> mc?.pause()
                    "CMD_NEXT" -> mc?.seekToNextMediaItem()
                    "CMD_PREV" -> mc?.seekToPreviousMediaItem()
                    "CMD_SEEK" -> mc?.seekTo(incoming.positionMs.coerceAtLeast(0L))
                    "CMD_PLAY_TRACK" -> {
                        val match = StorageHelper.findMatchingSong(
                            allSongs,
                            incoming.title,
                            incoming.artist,
                            incoming.fileName
                        )
                        if (match != null) {
                            val idx = allSongs.indexOfFirst { it.uriString == match.uriString }.coerceAtLeast(0)
                            playLocalQueue(allSongs, idx, incoming.positionMs)
                        }
                    }
                    "SYNC_LIBRARY" -> mergeIncomingLibrary(incoming)
                }
            }
            buildPortableLibraryPacket("STATE_REPLY")
        }
    }

    DisposableEffect(Unit) {
        lanSyncManager.start()
        onDispose { lanSyncManager.stop() }
    }

    val activeRemoteDevice = lanSyncManager.activeTargetDevice
    val remotePlaybackState = lanSyncManager.remotePlaybackState

    // Poll remote device state when controlling Windows PC + periodic background library sync
    LaunchedEffect(activeRemoteDevice, lanSyncManager.discoveredDevices.size, allSongs) {
        var tick = 0
        while (true) {
            val target = lanSyncManager.activeTargetDevice
            if (target != null) {
                val reply = lanSyncManager.sendPacket(target, LanPacket(type = "GET_STATE"))
                if (reply != null) {
                    lanSyncManager.remotePlaybackState = RemotePlaybackState(
                        title = reply.title,
                        artist = reply.artist,
                        fileName = reply.fileName,
                        isPlaying = reply.isPlaying,
                        positionMs = reply.positionMs,
                        durationMs = reply.durationMs,
                        shuffleEnabled = reply.shuffleEnabled,
                        repeatMode = reply.repeatMode
                    )
                    if (tick % 8 == 0) {
                        mergeIncomingLibrary(reply)
                    }
                }
            } else if (lanSyncManager.discoveredDevices.isNotEmpty() && tick % 10 == 0 && allSongs.isNotEmpty()) {
                val syncPacket = buildPortableLibraryPacket("SYNC_LIBRARY")
                for (peer in lanSyncManager.discoveredDevices.toList()) {
                    val reply = lanSyncManager.sendPacket(peer, syncPacket)
                    if (reply != null) mergeIncomingLibrary(reply)
                }
            }
            tick++
            delay(1000L)
        }
    }

    // Notification permission on Android 13+
    val notifLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) {}
    LaunchedEffect(Unit) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            notifLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
    }

    // Folder picker (Strict SAF folder access)
    val folderPicker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocumentTree()) { uri ->
        if (uri != null) {
            val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION
            try {
                context.contentResolver.takePersistableUriPermission(uri, flags)
            } catch (_: Exception) {
            }
            StorageHelper.saveFolderUri(context, uri)
            folderUri = uri
            folderName = StorageHelper.getFolderDisplayName(context, uri)
        }
    }

    // Connect Media3 controller
    DisposableEffect(Unit) {
        val token = SessionToken(context, ComponentName(context, PlaybackService::class.java))
        val future = MediaController.Builder(context, token).buildAsync()
        future.addListener({
            try {
                val mc = future.get()
                mc.repeatMode = repeatMode
                controller = mc
                isPlaying = mc.isPlaying
                shuffleEnabled = mc.shuffleModeEnabled
                syncQueueFromController(mc, allSongs)

                mc.addListener(object : Player.Listener {
                    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                        currentMediaUri = mediaItem?.mediaId
                        currentQueueIndex = mc.currentMediaItemIndex.coerceAtLeast(0)
                        if (sleepAfterSong && reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO) {
                            mc.pause()
                            sleepAfterSong = false
                        }
                    }

                    override fun onTimelineChanged(timeline: Timeline, reason: Int) {
                        syncQueueFromController(mc, allSongs)
                    }

                    override fun onIsPlayingChanged(playing: Boolean) {
                        isPlaying = playing
                    }

                    override fun onShuffleModeEnabledChanged(enabled: Boolean) {
                        shuffleEnabled = enabled
                    }

                    override fun onRepeatModeChanged(mode: Int) {
                        repeatMode = mode
                    }
                })
            } catch (_: Exception) {
            }
        }, MoreExecutors.directExecutor())

        onDispose {
            MediaController.releaseFuture(future)
        }
    }

    LaunchedEffect(allSongs, controller) {
        val mc = controller ?: return@LaunchedEffect
        if (mc.mediaItemCount > 0) {
            syncQueueFromController(mc, allSongs)
        }
    }

    // Local Progress + Sleep Timer ticker
    LaunchedEffect(controller, isPlaying, sleepRemainingSec) {
        while (true) {
            controller?.let { mc ->
                currentPosition = mc.currentPosition.coerceAtLeast(0L)
                totalDuration = mc.duration.takeIf { it > 0 } ?: 0L
            }
            if (sleepRemainingSec > 0) {
                delay(1000L)
                sleepRemainingSec -= 1
                if (sleepRemainingSec == 0) {
                    controller?.pause()
                    showActionPopup("Sleep timer paused playback")
                }
            } else {
                delay(300L)
            }
        }
    }

    // Load tracks when folder changes
    LaunchedEffect(folderUri) {
        val uri = folderUri ?: return@LaunchedEffect
        isLoadingSongs = true
        allSongs = StorageHelper.loadSongsFromFolder(context, uri)
        isLoadingSongs = false
    }

    // Unified Play Helper (plays on Phone or on connected Windows PC)
    fun playQueue(queue: List<Song>, startIndex: Int) {
        val target = lanSyncManager.activeTargetDevice
        if (target != null) {
            val chosen = queue.getOrNull(startIndex) ?: return
            uiScope.launch {
                val reply = lanSyncManager.sendPacket(
                    target,
                    LanPacket(
                        type = "CMD_PLAY_TRACK",
                        title = chosen.title,
                        artist = chosen.artist,
                        fileName = chosen.fileName,
                        positionMs = 0L
                    )
                )
                if (reply != null) {
                    lanSyncManager.remotePlaybackState = RemotePlaybackState(
                        title = reply.title,
                        artist = reply.artist,
                        fileName = reply.fileName,
                        isPlaying = reply.isPlaying,
                        positionMs = reply.positionMs,
                        durationMs = reply.durationMs
                    )
                }
                showActionPopup("Playing on ${target.deviceName}")
            }
        } else {
            playLocalQueue(queue, startIndex, 0L)
        }
    }

    fun playNextInQueue(song: Song) {
        val mc = controller ?: return
        if (mc.mediaItemCount == 0) {
            playLocalQueue(listOf(song), 0)
        } else {
            val insertIndex = (mc.currentMediaItemIndex + 1).coerceAtMost(mc.mediaItemCount)
            mc.addMediaItem(insertIndex, song.toMediaItem())
            syncQueueFromController(mc, allSongs)
        }
        showActionPopup("Playing Next: ${song.title}")
    }

    fun addToEndOfQueue(song: Song) {
        val mc = controller ?: return
        if (mc.mediaItemCount == 0) {
            playLocalQueue(listOf(song), 0)
        } else {
            mc.addMediaItem(song.toMediaItem())
            syncQueueFromController(mc, allSongs)
        }
        showActionPopup("Added to Queue: ${song.title}")
    }

    // Seamless Handoff between Phone and Windows PC
    fun switchPlaybackDevice(newTarget: LanDevice?) {
        val previousTarget = lanSyncManager.activeTargetDevice
        if (previousTarget?.deviceId == newTarget?.deviceId) {
            showDevicesSheet = false
            return
        }

        uiScope.launch {
            if (newTarget != null) {
                // Hand off FROM Phone TO Windows PC
                val localSong = queueItems.getOrNull(currentQueueIndex)
                    ?: allSongs.find { it.uriString == currentMediaUri }
                val pos = currentPosition
                controller?.pause()
                lanSyncManager.activeTargetDevice = newTarget

                if (localSong != null) {
                    val reply = lanSyncManager.sendPacket(
                        newTarget,
                        LanPacket(
                            type = "CMD_PLAY_TRACK",
                            title = localSong.title,
                            artist = localSong.artist,
                            fileName = localSong.fileName,
                            positionMs = pos
                        )
                    )
                    if (reply != null) {
                        lanSyncManager.remotePlaybackState = RemotePlaybackState(
                            title = reply.title,
                            artist = reply.artist,
                            fileName = reply.fileName,
                            isPlaying = reply.isPlaying,
                            positionMs = reply.positionMs,
                            durationMs = reply.durationMs
                        )
                    }
                }
                showActionPopup("Connected to ${newTarget.deviceName}")
            } else if (previousTarget != null) {
                // Hand off FROM Windows PC TO This Phone
                val state = lanSyncManager.remotePlaybackState
                lanSyncManager.sendPacket(previousTarget, LanPacket(type = "CMD_PAUSE"))
                lanSyncManager.activeTargetDevice = null
                lanSyncManager.remotePlaybackState = null

                if (state != null && state.title.isNotBlank()) {
                    val match = StorageHelper.findMatchingSong(
                        allSongs,
                        state.title,
                        state.artist,
                        state.fileName
                    )
                    if (match != null) {
                        val idx = allSongs.indexOfFirst { it.uriString == match.uriString }.coerceAtLeast(0)
                        playLocalQueue(allSongs, idx, state.positionMs)
                    }
                }
                showActionPopup("Playing on This Phone")
            }
            showDevicesSheet = false
        }
    }

    val sortedAndFilteredSongs = remember(allSongs, searchQuery, sortOption) {
        val filtered = if (searchQuery.isBlank()) allSongs else {
            allSongs.filter {
                it.title.contains(searchQuery, ignoreCase = true) ||
                    it.artist.contains(searchQuery, ignoreCase = true)
            }
        }
        when (sortOption) {
            SortOption.TITLE_ASC -> filtered.sortedBy { it.title.lowercase() }
            SortOption.TITLE_DESC -> filtered.sortedByDescending { it.title.lowercase() }
            SortOption.DURATION_DESC -> filtered.sortedByDescending { it.durationMs }
            SortOption.RECENT -> filtered.sortedByDescending { it.lastModified }
        }
    }

    val localCurrentSong = remember(allSongs, queueItems, currentMediaUri, currentQueueIndex) {
        queueItems.getOrNull(currentQueueIndex)
            ?: allSongs.find { it.uriString == currentMediaUri }
    }

    // Active song shown in Mini-Player & Now Playing (Local or Remote Windows PC)
    val displaySong = remember(activeRemoteDevice, remotePlaybackState, localCurrentSong, allSongs) {
        if (activeRemoteDevice != null && remotePlaybackState != null && remotePlaybackState.title.isNotBlank()) {
            StorageHelper.findMatchingSong(
                allSongs,
                remotePlaybackState.title,
                remotePlaybackState.artist,
                remotePlaybackState.fileName
            ) ?: Song(
                uriString = "remote://${remotePlaybackState.title}",
                title = remotePlaybackState.title,
                artist = remotePlaybackState.artist.ifBlank { activeRemoteDevice.deviceName },
                durationMs = remotePlaybackState.durationMs,
                lastModified = 0L,
                fileName = remotePlaybackState.fileName
            )
        } else {
            localCurrentSong
        }
    }

    val displayIsPlaying = if (activeRemoteDevice != null) {
        remotePlaybackState?.isPlaying ?: false
    } else {
        isPlaying
    }

    val displayPosition = if (activeRemoteDevice != null) {
        remotePlaybackState?.positionMs ?: 0L
    } else {
        currentPosition
    }

    val displayDuration = if (activeRemoteDevice != null) {
        remotePlaybackState?.durationMs ?: 0L
    } else {
        totalDuration
    }

    Box(modifier = Modifier.fillMaxSize().background(AmoledBlack)) {
        if (folderUri == null) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .background(AmoledBlack)
                    .padding(32.dp),
                verticalArrangement = Arrangement.Center,
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Box(
                    modifier = Modifier
                        .size(88.dp)
                        .clip(CircleShape)
                        .background(CardElevated),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = Icons.Default.FolderOpen,
                        contentDescription = null,
                        tint = SpotifyGreen,
                        modifier = Modifier.size(44.dp)
                    )
                }
                Spacer(modifier = Modifier.height(24.dp))
                Text(
                    text = "Your Music, One Folder",
                    color = TextPrimary,
                    fontSize = 24.sp,
                    fontWeight = FontWeight.Bold
                )
                Spacer(modifier = Modifier.height(10.dp))
                Text(
                    text = "Pick the exact folder where your music lives. Other folders, voice notes, and system sounds stay completely hidden.",
                    color = TextSecondary,
                    fontSize = 14.sp,
                    lineHeight = 20.sp
                )
                Spacer(modifier = Modifier.height(32.dp))
                Button(
                    onClick = { folderPicker.launch(null) },
                    colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                    shape = RoundedCornerShape(50),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                ) {
                    Icon(Icons.Default.CreateNewFolder, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Select Music Folder", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                }
            }
        } else {
            Scaffold(
                containerColor = AmoledBlack,
                topBar = {
                    Column(modifier = Modifier.background(AmoledBlack)) {
                        TopAppBar(
                            colors = TopAppBarDefaults.topAppBarColors(containerColor = AmoledBlack),
                            title = {
                                if (isSearchActive) {
                                    OutlinedTextField(
                                        value = searchQuery,
                                        onValueChange = { searchQuery = it },
                                        placeholder = { Text("Search songs...", color = TextSecondary) },
                                        singleLine = true,
                                        modifier = Modifier.fillMaxWidth(),
                                        colors = OutlinedTextFieldDefaults.colors(
                                            focusedBorderColor = SpotifyGreen,
                                            unfocusedBorderColor = CardElevated,
                                            focusedTextColor = TextPrimary,
                                            unfocusedTextColor = TextPrimary
                                        )
                                    )
                                } else {
                                    Column {
                                        Text(
                                            text = folderName,
                                            color = TextPrimary,
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 20.sp,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis
                                        )
                                        Text(
                                            text = if (activeRemoteDevice != null) {
                                                "Connected to ${activeRemoteDevice.deviceName}"
                                            } else {
                                                "${allSongs.size} tracks in folder"
                                            },
                                            color = SpotifyGreen,
                                            fontSize = 12.sp
                                        )
                                    }
                                }
                            },
                            actions = {
                                IconButton(onClick = { showDevicesSheet = true }) {
                                    Icon(
                                        imageVector = Icons.Default.Devices,
                                        contentDescription = "Connect to a Device",
                                        tint = if (activeRemoteDevice != null || lanSyncManager.discoveredDevices.isNotEmpty()) {
                                            SpotifyGreen
                                        } else {
                                            TextPrimary
                                        }
                                    )
                                }
                                IconButton(onClick = {
                                    isSearchActive = !isSearchActive
                                    if (!isSearchActive) searchQuery = ""
                                }) {
                                    Icon(
                                        imageVector = if (isSearchActive) Icons.Default.Close else Icons.Default.Search,
                                        contentDescription = "Search",
                                        tint = TextPrimary
                                    )
                                }
                                if (queueItems.isNotEmpty()) {
                                    IconButton(onClick = { showQueueSheet = true }) {
                                        Icon(
                                            imageVector = Icons.AutoMirrored.Filled.QueueMusic,
                                            contentDescription = "Playing Queue",
                                            tint = TextPrimary
                                        )
                                    }
                                }
                                Box {
                                    IconButton(onClick = { showSortMenu = true }) {
                                        Icon(Icons.AutoMirrored.Filled.Sort, contentDescription = "Sort", tint = TextPrimary)
                                    }
                                    DropdownMenu(
                                        expanded = showSortMenu,
                                        onDismissRequest = { showSortMenu = false },
                                        modifier = Modifier.background(CardElevated)
                                    ) {
                                        SortOption.entries.forEach { option ->
                                            DropdownMenuItem(
                                                text = {
                                                    Text(
                                                        option.label,
                                                        color = if (sortOption == option) SpotifyGreen else TextPrimary
                                                    )
                                                },
                                                onClick = {
                                                    sortOption = option
                                                    showSortMenu = false
                                                }
                                            )
                                        }
                                    }
                                }
                                IconButton(onClick = { folderPicker.launch(null) }) {
                                    Icon(Icons.Default.FolderOpen, contentDescription = "Change Folder", tint = SpotifyGreen)
                                }
                            }
                        )
                    }
                },
                bottomBar = {
                    Column(modifier = Modifier.background(AmoledBlack)) {
                        // Persistent Mini-Player
                        if (displaySong != null) {
                            Surface(
                                color = CardElevated,
                                shape = RoundedCornerShape(12.dp),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(horizontal = 8.dp, vertical = 4.dp)
                                    .clickable { showFullPlayer = true }
                            ) {
                                Column {
                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .padding(horizontal = 12.dp, vertical = 8.dp),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        AlbumArtBox(uriString = displaySong.uriString, sizeDp = 44)
                                        Spacer(modifier = Modifier.width(12.dp))
                                        Column(modifier = Modifier.weight(1f)) {
                                            Text(
                                                text = displaySong.title,
                                                color = TextPrimary,
                                                fontWeight = FontWeight.SemiBold,
                                                fontSize = 14.sp,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                            Text(
                                                text = if (activeRemoteDevice != null) {
                                                    "${activeRemoteDevice.deviceName} • ${displaySong.artist}"
                                                } else {
                                                    displaySong.artist
                                                },
                                                color = if (activeRemoteDevice != null) SpotifyGreen else TextSecondary,
                                                fontSize = 12.sp,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis
                                            )
                                        }
                                        IconButton(onClick = {
                                            if (!displaySong.uriString.startsWith("remote://")) {
                                                val wasFav = favorites.contains(displaySong.uriString)
                                                favorites = StorageHelper.toggleFavorite(context, displaySong.uriString)
                                                showActionPopup(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                                            }
                                        }) {
                                            val isFav = favorites.contains(displaySong.uriString)
                                            Icon(
                                                imageVector = if (isFav) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                                                contentDescription = "Favorite",
                                                tint = if (isFav) SpotifyGreen else TextSecondary
                                            )
                                        }
                                        IconButton(onClick = {
                                            val target = lanSyncManager.activeTargetDevice
                                            if (target != null) {
                                                uiScope.launch {
                                                    lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PLAY_PAUSE"))
                                                }
                                            } else {
                                                controller?.let { if (it.isPlaying) it.pause() else it.play() }
                                            }
                                        }) {
                                            Icon(
                                                imageVector = if (displayIsPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                                                contentDescription = "Play Pause",
                                                tint = TextPrimary,
                                                modifier = Modifier.size(30.dp)
                                            )
                                        }
                                    }
                                    val progress = if (displayDuration > 0L) {
                                        (displayPosition.toFloat() / displayDuration).coerceIn(0f, 1f)
                                    } else 0f
                                    LinearProgressIndicator(
                                        progress = { progress },
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .height(2.dp),
                                        color = SpotifyGreen,
                                        trackColor = Color.DarkGray
                                    )
                                }
                            }
                        }

                        // Bottom Navigation Tabs
                        NavigationBar(containerColor = AmoledBlack, tonalElevation = 0.dp) {
                            NavigationBarItem(
                                selected = selectedTab == 0,
                                onClick = { selectedTab = 0; selectedPlaylistId = null },
                                icon = { Icon(Icons.Default.MusicNote, contentDescription = "Songs") },
                                label = { Text("Songs") },
                                colors = NavigationBarItemDefaults.colors(
                                    selectedIconColor = SpotifyGreen,
                                    selectedTextColor = SpotifyGreen,
                                    indicatorColor = CardElevated,
                                    unselectedIconColor = TextSecondary,
                                    unselectedTextColor = TextSecondary
                                )
                            )
                            NavigationBarItem(
                                selected = selectedTab == 1,
                                onClick = { selectedTab = 1 },
                                icon = { Icon(Icons.AutoMirrored.Filled.QueueMusic, contentDescription = "Playlists") },
                                label = { Text("Playlists") },
                                colors = NavigationBarItemDefaults.colors(
                                    selectedIconColor = SpotifyGreen,
                                    selectedTextColor = SpotifyGreen,
                                    indicatorColor = CardElevated,
                                    unselectedIconColor = TextSecondary,
                                    unselectedTextColor = TextSecondary
                                )
                            )
                            NavigationBarItem(
                                selected = selectedTab == 2,
                                onClick = { selectedTab = 2; selectedPlaylistId = null },
                                icon = { Icon(Icons.Default.Favorite, contentDescription = "Favorites") },
                                label = { Text("Favorites") },
                                colors = NavigationBarItemDefaults.colors(
                                    selectedIconColor = SpotifyGreen,
                                    selectedTextColor = SpotifyGreen,
                                    indicatorColor = CardElevated,
                                    unselectedIconColor = TextSecondary,
                                    unselectedTextColor = TextSecondary
                                )
                            )
                        }
                    }
                }
            ) { innerPadding ->
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .background(AmoledBlack)
                ) {
                    if (isLoadingSongs) {
                        CircularProgressIndicator(
                            color = SpotifyGreen,
                            modifier = Modifier.align(Alignment.Center)
                        )
                    } else {
                        when (selectedTab) {
                            0 -> SongListView(
                                songs = sortedAndFilteredSongs,
                                currentUri = displaySong?.uriString,
                                favorites = favorites,
                                onSongClick = { index -> playQueue(sortedAndFilteredSongs, index) },
                                onShufflePlay = {
                                    if (sortedAndFilteredSongs.isNotEmpty()) {
                                        controller?.shuffleModeEnabled = true
                                        playQueue(sortedAndFilteredSongs.shuffled(), 0)
                                        showActionPopup("Shuffle: On")
                                    }
                                },
                                onToggleFavorite = { uri ->
                                    val wasFav = favorites.contains(uri)
                                    favorites = StorageHelper.toggleFavorite(context, uri)
                                    showActionPopup(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                                },
                                onPlayNext = { song -> playNextInQueue(song) },
                                onAddToQueue = { song -> addToEndOfQueue(song) },
                                onAddToPlaylist = { song -> songForPlaylistDialog = song }
                            )

                            1 -> {
                                val activePlaylist = playlists.find { it.id == selectedPlaylistId }
                                if (activePlaylist != null) {
                                    val playlistSongs = activePlaylist.songUris.mapNotNull { uri ->
                                        allSongs.find { it.uriString == uri }
                                    }
                                    Column(modifier = Modifier.fillMaxSize()) {
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .padding(horizontal = 12.dp, vertical = 8.dp),
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            IconButton(onClick = { selectedPlaylistId = null }) {
                                                Icon(Icons.Default.ArrowBack, contentDescription = "Back", tint = TextPrimary)
                                            }
                                            Text(
                                                text = activePlaylist.name,
                                                color = TextPrimary,
                                                fontWeight = FontWeight.Bold,
                                                fontSize = 18.sp,
                                                modifier = Modifier.weight(1f)
                                            )
                                            IconButton(onClick = {
                                                val updated = playlists.filterNot { it.id == activePlaylist.id }
                                                playlists = updated
                                                StorageHelper.savePlaylists(context, updated)
                                                selectedPlaylistId = null
                                                showActionPopup("Playlist deleted")
                                            }) {
                                                Icon(Icons.Default.Delete, contentDescription = "Delete Playlist", tint = TextSecondary)
                                            }
                                        }
                                        SongListView(
                                            songs = playlistSongs,
                                            currentUri = displaySong?.uriString,
                                            favorites = favorites,
                                            onSongClick = { idx -> playQueue(playlistSongs, idx) },
                                            onShufflePlay = {
                                                if (playlistSongs.isNotEmpty()) {
                                                    playQueue(playlistSongs.shuffled(), 0)
                                                    showActionPopup("Shuffle: On")
                                                }
                                            },
                                            onToggleFavorite = { uri ->
                                                val wasFav = favorites.contains(uri)
                                                favorites = StorageHelper.toggleFavorite(context, uri)
                                                showActionPopup(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                                            },
                                            onPlayNext = { song -> playNextInQueue(song) },
                                            onAddToQueue = { song -> addToEndOfQueue(song) },
                                            onAddToPlaylist = { song -> songForPlaylistDialog = song }
                                        )
                                    }
                                } else {
                                    PlaylistsTabView(
                                        playlists = playlists,
                                        onCreateClick = { showCreatePlaylistDialog = true },
                                        onOpenPlaylist = { selectedPlaylistId = it.id }
                                    )
                                }
                            }

                            2 -> {
                                val favSongs = sortedAndFilteredSongs.filter { favorites.contains(it.uriString) }
                                if (favSongs.isEmpty()) {
                                    Text(
                                        text = "No favorites yet. Tap the heart icon on any song.",
                                        color = TextSecondary,
                                        modifier = Modifier
                                            .align(Alignment.Center)
                                            .padding(24.dp)
                                    )
                                } else {
                                    SongListView(
                                        songs = favSongs,
                                        currentUri = displaySong?.uriString,
                                        favorites = favorites,
                                        onSongClick = { idx -> playQueue(favSongs, idx) },
                                        onShufflePlay = {
                                            playQueue(favSongs.shuffled(), 0)
                                            showActionPopup("Shuffle: On")
                                        },
                                        onToggleFavorite = { uri ->
                                            val wasFav = favorites.contains(uri)
                                            favorites = StorageHelper.toggleFavorite(context, uri)
                                            showActionPopup(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                                        },
                                        onPlayNext = { song -> playNextInQueue(song) },
                                        onAddToQueue = { song -> addToEndOfQueue(song) },
                                        onAddToPlaylist = { song -> songForPlaylistDialog = song }
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        // Solid Edge-to-Edge Full-Screen Now Playing Overlay
        AnimatedVisibility(
            visible = showFullPlayer && displaySong != null,
            enter = slideInVertically(initialOffsetY = { it }, animationSpec = tween(260)),
            exit = slideOutVertically(targetOffsetY = { it }, animationSpec = tween(240))
        ) {
            BackHandler(enabled = showFullPlayer) {
                showFullPlayer = false
            }
            if (displaySong != null) {
                FullNowPlayingScreen(
                    song = displaySong,
                    isPlaying = displayIsPlaying,
                    shuffleEnabled = shuffleEnabled,
                    repeatMode = repeatMode,
                    currentPosition = displayPosition,
                    totalDuration = displayDuration,
                    isFavorite = favorites.contains(displaySong.uriString),
                    sleepRemainingSec = sleepRemainingSec,
                    sleepAfterSong = sleepAfterSong,
                    queueCount = queueItems.size,
                    activeDeviceName = activeRemoteDevice?.deviceName,
                    hasDiscoveredPeers = lanSyncManager.discoveredDevices.isNotEmpty(),
                    onCollapse = { showFullPlayer = false },
                    onSeek = { pos ->
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch {
                                lanSyncManager.sendPacket(target, LanPacket(type = "CMD_SEEK", positionMs = pos))
                            }
                        } else {
                            controller?.seekTo(pos)
                        }
                    },
                    onPlayPause = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch {
                                lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PLAY_PAUSE"))
                            }
                        } else {
                            controller?.let { if (it.isPlaying) it.pause() else it.play() }
                        }
                    },
                    onNext = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch {
                                lanSyncManager.sendPacket(target, LanPacket(type = "CMD_NEXT"))
                            }
                        } else {
                            controller?.seekToNextMediaItem()
                        }
                    },
                    onPrevious = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch {
                                lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PREV"))
                            }
                        } else {
                            controller?.seekToPreviousMediaItem()
                        }
                    },
                    onToggleShuffle = {
                        controller?.let {
                            val nextState = !it.shuffleModeEnabled
                            it.shuffleModeEnabled = nextState
                            showActionPopup(if (nextState) "Shuffle: On" else "Shuffle: Off")
                        }
                    },
                    onCycleRepeat = {
                        controller?.let { mc ->
                            val nextMode = when (mc.repeatMode) {
                                Player.REPEAT_MODE_OFF -> Player.REPEAT_MODE_ALL
                                Player.REPEAT_MODE_ALL -> Player.REPEAT_MODE_ONE
                                else -> Player.REPEAT_MODE_OFF
                            }
                            mc.repeatMode = nextMode
                            val label = when (nextMode) {
                                Player.REPEAT_MODE_ONE -> "Repeat: Current Song"
                                Player.REPEAT_MODE_ALL -> "Repeat: All Songs"
                                else -> "Repeat: Off"
                            }
                            showActionPopup(label)
                        }
                    },
                    onToggleFavorite = {
                        if (!displaySong.uriString.startsWith("remote://")) {
                            val wasFav = favorites.contains(displaySong.uriString)
                            favorites = StorageHelper.toggleFavorite(context, displaySong.uriString)
                            showActionPopup(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                        }
                    },
                    onOpenDevices = { showDevicesSheet = true },
                    onOpenQueue = { showQueueSheet = true },
                    onOpenSleepTimer = { showSleepDialog = true },
                    onOpenEqualizer = { showEqualizerSheet = true }
                )
            }
        }

        // Connect to a Device Sheet (Spotify Connect Style)
        if (showDevicesSheet) {
            ModalBottomSheet(
                onDismissRequest = { showDevicesSheet = false },
                containerColor = SurfaceDark,
                dragHandle = { BottomSheetDefaults.DragHandle(color = TextSecondary) }
            ) {
                ConnectDevicesSheet(
                    localDeviceName = lanSyncManager.localDeviceName,
                    discoveredDevices = lanSyncManager.discoveredDevices,
                    activeDeviceId = activeRemoteDevice?.deviceId,
                    onSelectThisPhone = { switchPlaybackDevice(null) },
                    onSelectRemoteDevice = { peer -> switchPlaybackDevice(peer) },
                    onSyncNow = {
                        uiScope.launch {
                            val syncPacket = buildPortableLibraryPacket("SYNC_LIBRARY")
                            var syncedCount = 0
                            for (peer in lanSyncManager.discoveredDevices.toList()) {
                                val reply = lanSyncManager.sendPacket(peer, syncPacket)
                                if (reply != null) {
                                    mergeIncomingLibrary(reply)
                                    syncedCount++
                                }
                            }
                            showDevicesSheet = false
                            showActionPopup(
                                if (syncedCount > 0) "Playlists & Favorites synced" else "No active devices found"
                            )
                        }
                    }
                )
            }
        }

        // Queue Sheet
        if (showQueueSheet) {
            ModalBottomSheet(
                onDismissRequest = { showQueueSheet = false },
                containerColor = SurfaceDark,
                dragHandle = { BottomSheetDefaults.DragHandle(color = TextSecondary) }
            ) {
                QueueSheetContent(
                    queue = queueItems,
                    currentIndex = currentQueueIndex,
                    onSelectTrack = { idx ->
                        controller?.seekToDefaultPosition(idx)
                        controller?.play()
                    },
                    onMoveUp = { idx ->
                        if (idx > 0) {
                            controller?.moveMediaItem(idx, idx - 1)
                            controller?.let { syncQueueFromController(it, allSongs) }
                        }
                    },
                    onMoveDown = { idx ->
                        if (idx < queueItems.lastIndex) {
                            controller?.moveMediaItem(idx, idx + 1)
                            controller?.let { syncQueueFromController(it, allSongs) }
                        }
                    },
                    onRemoveTrack = { idx ->
                        if (queueItems.size > 1) {
                            controller?.removeMediaItem(idx)
                            controller?.let { syncQueueFromController(it, allSongs) }
                            showActionPopup("Removed from queue")
                        }
                    }
                )
            }
        }

        // Built-in 5-Band Equalizer Sheet
        if (showEqualizerSheet) {
            ModalBottomSheet(
                onDismissRequest = { showEqualizerSheet = false },
                containerColor = SurfaceDark,
                dragHandle = { BottomSheetDefaults.DragHandle(color = TextSecondary) }
            ) {
                BuiltInEqualizerSheet()
            }
        }

        // Floating Action Confirmation Pill
        AnimatedVisibility(
            visible = popupMessage != null,
            enter = fadeIn(tween(150)) + slideInVertically(initialOffsetY = { it / 2 }),
            exit = fadeOut(tween(200)),
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(bottom = 148.dp)
        ) {
            popupMessage?.let { msg ->
                Surface(
                    color = Color(0xFF282828),
                    shape = RoundedCornerShape(50),
                    shadowElevation = 8.dp
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(
                            modifier = Modifier
                                .size(8.dp)
                                .clip(CircleShape)
                                .background(SpotifyGreen)
                        )
                        Spacer(modifier = Modifier.width(10.dp))
                        Text(
                            text = msg,
                            color = TextPrimary,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }

    // Sleep Timer Dialog
    if (showSleepDialog) {
        AlertDialog(
            onDismissRequest = { showSleepDialog = false },
            containerColor = CardElevated,
            title = { Text("Sleep Timer", color = TextPrimary) },
            text = {
                Column {
                    val options = listOf(15, 30, 45, 60)
                    options.forEach { mins ->
                        TextButton(
                            onClick = {
                                sleepAfterSong = false
                                sleepRemainingSec = mins * 60
                                showSleepDialog = false
                                showActionPopup("Sleep Timer: $mins min")
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("$mins minutes", color = TextPrimary)
                        }
                    }
                    TextButton(
                        onClick = {
                            sleepRemainingSec = 0
                            sleepAfterSong = true
                            showSleepDialog = false
                            showActionPopup("Sleep Timer: End of track")
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text("End of current track", color = SpotifyGreen)
                    }
                    if (sleepRemainingSec > 0 || sleepAfterSong) {
                        TextButton(
                            onClick = {
                                sleepRemainingSec = 0
                                sleepAfterSong = false
                                showSleepDialog = false
                                showActionPopup("Sleep Timer: Off")
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("Turn off timer", color = Color.Red)
                        }
                    }
                }
            },
            confirmButton = {}
        )
    }

    // Create Playlist Dialog
    if (showCreatePlaylistDialog) {
        var newName by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showCreatePlaylistDialog = false },
            containerColor = CardElevated,
            title = { Text("New Playlist", color = TextPrimary) },
            text = {
                OutlinedTextField(
                    value = newName,
                    onValueChange = { newName = it },
                    placeholder = { Text("Playlist name", color = TextSecondary) },
                    singleLine = true
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    if (newName.isNotBlank()) {
                        val updated = playlists + UserPlaylist(UUID.randomUUID().toString(), newName.trim(), emptyList())
                        playlists = updated
                        StorageHelper.savePlaylists(context, updated)
                        showCreatePlaylistDialog = false
                        showActionPopup("Created '${newName.trim()}'")
                    }
                }) {
                    Text("Create", color = SpotifyGreen, fontWeight = FontWeight.Bold)
                }
            }
        )
    }

    // Add Song to Playlist Dialog
    songForPlaylistDialog?.let { targetSong ->
        AlertDialog(
            onDismissRequest = { songForPlaylistDialog = null },
            containerColor = CardElevated,
            title = { Text("Add to Playlist", color = TextPrimary) },
            text = {
                if (playlists.isEmpty()) {
                    Text("Create a playlist in the Playlists tab first.", color = TextSecondary)
                } else {
                    Column {
                        playlists.forEach { pl ->
                            TextButton(
                                onClick = {
                                    val updated = playlists.map {
                                        if (it.id == pl.id && !it.songUris.contains(targetSong.uriString)) {
                                            it.copy(songUris = it.songUris + targetSong.uriString)
                                        } else it
                                    }
                                    playlists = updated
                                    StorageHelper.savePlaylists(context, updated)
                                    songForPlaylistDialog = null
                                    showActionPopup("Added to ${pl.name}")
                                },
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text(pl.name, color = TextPrimary)
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { songForPlaylistDialog = null }) {
                    Text("Close", color = SpotifyGreen)
                }
            }
        )
    }
}

@Composable
fun ConnectDevicesSheet(
    localDeviceName: String,
    discoveredDevices: List<LanDevice>,
    activeDeviceId: String?,
    onSelectThisPhone: () -> Unit,
    onSelectRemoteDevice: (LanDevice) -> Unit,
    onSyncNow: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp, vertical = 8.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column {
                Text("Connect to a Device", color = TextPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Text("Control playback or hand off over Wi-Fi", color = TextSecondary, fontSize = 12.sp)
            }
            if (discoveredDevices.isNotEmpty()) {
                TextButton(onClick = onSyncNow) {
                    Icon(Icons.Default.Sync, contentDescription = null, tint = SpotifyGreen, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(4.dp))
                    Text("Sync Lists", color = SpotifyGreen, fontWeight = FontWeight.SemiBold)
                }
            }
        }

        Spacer(modifier = Modifier.height(16.dp))

        // This Phone option
        val isPhoneActive = activeDeviceId == null
        Surface(
            color = if (isPhoneActive) CardElevated else Color.Transparent,
            shape = RoundedCornerShape(12.dp),
            modifier = Modifier
                .fillMaxWidth()
                .clickable { onSelectThisPhone() }
        ) {
            Row(
                modifier = Modifier.padding(14.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = Icons.Default.Smartphone,
                    contentDescription = null,
                    tint = if (isPhoneActive) SpotifyGreen else TextPrimary,
                    modifier = Modifier.size(28.dp)
                )
                Spacer(modifier = Modifier.width(14.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = "This Phone ($localDeviceName)",
                        color = if (isPhoneActive) SpotifyGreen else TextPrimary,
                        fontWeight = FontWeight.Bold,
                        fontSize = 15.sp
                    )
                    Text(
                        text = if (isPhoneActive) "Active playback device" else "Tap to switch playback here",
                        color = TextSecondary,
                        fontSize = 12.sp
                    )
                }
                if (isPhoneActive) {
                    Icon(Icons.Default.VolumeUp, contentDescription = null, tint = SpotifyGreen)
                }
            }
        }

        Spacer(modifier = Modifier.height(10.dp))

        if (discoveredDevices.isEmpty()) {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 24.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = "Open the Windows Music Player app on the same Wi-Fi to connect automatically.",
                    color = TextSecondary,
                    fontSize = 13.sp
                )
            }
        } else {
            discoveredDevices.forEach { peer ->
                val isSelected = activeDeviceId == peer.deviceId
                Surface(
                    color = if (isSelected) CardElevated else Color.Transparent,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 4.dp)
                        .clickable { onSelectRemoteDevice(peer) }
                ) {
                    Row(
                        modifier = Modifier.padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = Icons.Default.Computer,
                            contentDescription = null,
                            tint = if (isSelected) SpotifyGreen else TextPrimary,
                            modifier = Modifier.size(28.dp)
                        )
                        Spacer(modifier = Modifier.width(14.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = peer.deviceName,
                                color = if (isSelected) SpotifyGreen else TextPrimary,
                                fontWeight = FontWeight.Bold,
                                fontSize = 15.sp
                            )
                            Text(
                                text = if (isSelected) "Playing on Windows PC" else "Tap to hand off playback",
                                color = TextSecondary,
                                fontSize = 12.sp
                            )
                        }
                        if (isSelected) {
                            Icon(Icons.Default.VolumeUp, contentDescription = null, tint = SpotifyGreen)
                        }
                    }
                }
            }
        }
        Spacer(modifier = Modifier.height(24.dp))
    }
}

@Composable
fun SongListView(
    songs: List<Song>,
    currentUri: String?,
    favorites: Set<String>,
    onSongClick: (Int) -> Unit,
    onShufflePlay: () -> Unit,
    onToggleFavorite: (String) -> Unit,
    onPlayNext: (Song) -> Unit,
    onAddToQueue: (Song) -> Unit,
    onAddToPlaylist: (Song) -> Unit
) {
    if (songs.isEmpty()) {
        Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Text("No audio files found directly in this folder.", color = TextSecondary)
        }
        return
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 16.dp)
    ) {
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.End
            ) {
                Button(
                    onClick = onShufflePlay,
                    colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                    shape = RoundedCornerShape(50)
                ) {
                    Icon(Icons.Default.Shuffle, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text("Shuffle Play", fontWeight = FontWeight.Bold)
                }
            }
        }

        itemsIndexed(songs, key = { _, song -> song.uriString }) { index, song ->
            val isActive = song.uriString == currentUri
            var menuExpanded by remember { mutableStateOf(false) }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable { onSongClick(index) }
                    .padding(start = 16.dp, end = 6.dp, top = 10.dp, bottom = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                AlbumArtBox(uriString = song.uriString, sizeDp = 50)
                Spacer(modifier = Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = song.title,
                        color = if (isActive) SpotifyGreen else TextPrimary,
                        fontWeight = if (isActive) FontWeight.Bold else FontWeight.Medium,
                        fontSize = 15.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Spacer(modifier = Modifier.height(2.dp))
                    Text(
                        text = "${song.artist} • ${formatDuration(song.durationMs)}",
                        color = TextSecondary,
                        fontSize = 12.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
                IconButton(onClick = { onToggleFavorite(song.uriString) }) {
                    val isFav = favorites.contains(song.uriString)
                    Icon(
                        imageVector = if (isFav) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                        contentDescription = "Favorite",
                        tint = if (isFav) SpotifyGreen else TextSecondary,
                        modifier = Modifier.size(20.dp)
                    )
                }
                Box {
                    IconButton(onClick = { menuExpanded = true }) {
                        Icon(
                            imageVector = Icons.Default.MoreVert,
                            contentDescription = "More Options",
                            tint = TextSecondary,
                            modifier = Modifier.size(22.dp)
                        )
                    }
                    DropdownMenu(
                        expanded = menuExpanded,
                        onDismissRequest = { menuExpanded = false },
                        modifier = Modifier.background(CardElevated)
                    ) {
                        DropdownMenuItem(
                            leadingIcon = {
                                Icon(Icons.Default.QueuePlayNext, contentDescription = null, tint = SpotifyGreen)
                            },
                            text = { Text("Play Next", color = TextPrimary) },
                            onClick = {
                                menuExpanded = false
                                onPlayNext(song)
                            }
                        )
                        DropdownMenuItem(
                            leadingIcon = {
                                Icon(Icons.Default.AddToQueue, contentDescription = null, tint = TextPrimary)
                            },
                            text = { Text("Add to Queue", color = TextPrimary) },
                            onClick = {
                                menuExpanded = false
                                onAddToQueue(song)
                            }
                        )
                        DropdownMenuItem(
                            leadingIcon = {
                                Icon(Icons.Default.PlaylistAdd, contentDescription = null, tint = TextPrimary)
                            },
                            text = { Text("Add to Playlist", color = TextPrimary) },
                            onClick = {
                                menuExpanded = false
                                onAddToPlaylist(song)
                            }
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun PlaylistsTabView(
    playlists: List<UserPlaylist>,
    onCreateClick: () -> Unit,
    onOpenPlaylist: (UserPlaylist) -> Unit
) {
    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp)
    ) {
        item {
            Button(
                onClick = onCreateClick,
                colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                shape = RoundedCornerShape(50),
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Default.Add, contentDescription = null)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Create New Playlist", fontWeight = FontWeight.Bold)
            }
            Spacer(modifier = Modifier.height(16.dp))
        }

        items(playlists, key = { it.id }) { pl ->
            Surface(
                color = CardElevated,
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 6.dp)
                    .clickable { onOpenPlaylist(pl) }
            ) {
                Row(
                    modifier = Modifier.padding(16.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        Icons.AutoMirrored.Filled.QueueMusic,
                        contentDescription = null,
                        tint = SpotifyGreen,
                        modifier = Modifier.size(32.dp)
                    )
                    Spacer(modifier = Modifier.width(14.dp))
                    Column {
                        Text(pl.name, color = TextPrimary, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("${pl.songUris.size} songs", color = TextSecondary, fontSize = 12.sp)
                    }
                }
            }
        }
    }
}

@Composable
fun FullNowPlayingScreen(
    song: Song,
    isPlaying: Boolean,
    shuffleEnabled: Boolean,
    repeatMode: Int,
    currentPosition: Long,
    totalDuration: Long,
    isFavorite: Boolean,
    sleepRemainingSec: Int,
    sleepAfterSong: Boolean,
    queueCount: Int,
    activeDeviceName: String?,
    hasDiscoveredPeers: Boolean,
    onCollapse: () -> Unit,
    onSeek: (Long) -> Unit,
    onPlayPause: () -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onToggleShuffle: () -> Unit,
    onCycleRepeat: () -> Unit,
    onToggleFavorite: () -> Unit,
    onOpenDevices: () -> Unit,
    onOpenQueue: () -> Unit,
    onOpenSleepTimer: () -> Unit,
    onOpenEqualizer: () -> Unit
) {
    val context = LocalContext.current
    var targetColorPair by remember { mutableStateOf(Pair(Color(0xFF144B27), Color(0xFF0A2E17))) }

    LaunchedEffect(song.uriString) {
        if (!song.uriString.startsWith("remote://")) {
            targetColorPair = StorageHelper.extractCoverAccentColors(context, song.uriString)
        }
    }

    val animatedPrimaryColor by animateColorAsState(
        targetValue = targetColorPair.first,
        animationSpec = tween(durationMillis = 650),
        label = "coverPrimaryColor"
    )
    val animatedSecondaryColor by animateColorAsState(
        targetValue = targetColorPair.second,
        animationSpec = tween(durationMillis = 650),
        label = "coverSecondaryColor"
    )

    val infiniteTransition = rememberInfiniteTransition(label = "liveBackdrop")
    val driftPhase by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 7000, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "driftPhase"
    )
    val playMotionScale by animateFloatAsState(
        targetValue = if (isPlaying) 1f else 0f,
        animationSpec = tween(durationMillis = 600),
        label = "playMotionScale"
    )

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(AmoledBlack)
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                onClick = {}
            )
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height
            val activePhase = driftPhase * playMotionScale

            drawRect(
                brush = Brush.verticalGradient(
                    0.0f to animatedSecondaryColor,
                    0.55f to Color(0xFF070707),
                    0.82f to AmoledBlack,
                    1.0f to AmoledBlack
                )
            )

            val primaryCenter = Offset(
                x = w * (0.35f + 0.30f * activePhase),
                y = h * (0.24f + 0.06f * (1f - activePhase))
            )
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(
                        animatedPrimaryColor.copy(alpha = 0.72f),
                        animatedPrimaryColor.copy(alpha = 0.22f),
                        Color.Transparent
                    ),
                    center = primaryCenter,
                    radius = w * (0.85f + 0.12f * activePhase)
                ),
                center = primaryCenter,
                radius = w * 0.98f
            )

            val secondaryCenter = Offset(
                x = w * (0.72f - 0.34f * activePhase),
                y = h * (0.36f - 0.05f * activePhase)
            )
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(
                        animatedSecondaryColor.copy(alpha = 0.65f),
                        Color.Transparent
                    ),
                    center = secondaryCenter,
                    radius = w * 0.75f
                ),
                center = secondaryCenter,
                radius = w * 0.75f
            )

            drawRect(
                brush = Brush.verticalGradient(
                    0.0f to Color.Transparent,
                    0.52f to Color.Transparent,
                    0.78f to AmoledBlack,
                    1.0f to AmoledBlack
                )
            )
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(horizontal = 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // Top Header Bar
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                IconButton(onClick = onCollapse) {
                    Icon(
                        imageVector = Icons.Default.KeyboardArrowDown,
                        contentDescription = "Minimize",
                        tint = TextPrimary,
                        modifier = Modifier.size(32.dp)
                    )
                }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = if (activeDeviceName != null) "PLAYING ON ${activeDeviceName.uppercase()}" else "NOW PLAYING",
                        color = if (activeDeviceName != null) SpotifyGreen else TextPrimary.copy(alpha = 0.85f),
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        letterSpacing = 1.5.sp
                    )
                }
                IconButton(onClick = onOpenQueue) {
                    BadgedBox(
                        badge = {
                            if (queueCount > 0) {
                                Badge(containerColor = SpotifyGreen, contentColor = AmoledBlack) {
                                    Text(queueCount.toString(), fontSize = 10.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.QueueMusic,
                            contentDescription = "Queue",
                            tint = TextPrimary,
                            modifier = Modifier.size(26.dp)
                        )
                    }
                }
            }

            // Large Album Artwork
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(1f)
                    .padding(vertical = 8.dp),
                contentAlignment = Alignment.Center
            ) {
                AlbumArtBox(uriString = song.uriString, sizeDp = 310)
            }

            // Title, Artist & Favorite
            Column(modifier = Modifier.fillMaxWidth()) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = song.title,
                            color = TextPrimary,
                            fontSize = 22.sp,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = song.artist,
                            color = TextSecondary,
                            fontSize = 15.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                    IconButton(onClick = onToggleFavorite) {
                        Icon(
                            imageVector = if (isFavorite) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                            contentDescription = "Favorite",
                            tint = if (isFavorite) SpotifyGreen else TextPrimary,
                            modifier = Modifier.size(28.dp)
                        )
                    }
                }

                Spacer(modifier = Modifier.height(18.dp))

                val progressFraction = if (totalDuration > 0L) {
                    (currentPosition.toFloat() / totalDuration.toFloat()).coerceIn(0f, 1f)
                } else 0f

                SpotifySeekBar(
                    progress = progressFraction,
                    onSeekFraction = { frac ->
                        if (totalDuration > 0L) {
                            onSeek((frac * totalDuration).toLong())
                        }
                    }
                )

                Spacer(modifier = Modifier.height(4.dp))

                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(formatDuration(currentPosition), color = TextSecondary, fontSize = 12.sp)
                    Text(formatDuration(totalDuration), color = TextSecondary, fontSize = 12.sp)
                }

                Spacer(modifier = Modifier.height(14.dp))

                // Transport Controls
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(onClick = onToggleShuffle) {
                        Icon(
                            Icons.Default.Shuffle,
                            contentDescription = "Shuffle",
                            tint = if (shuffleEnabled) SpotifyGreen else TextSecondary,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                    IconButton(onClick = onPrevious, modifier = Modifier.size(52.dp)) {
                        Icon(Icons.Default.SkipPrevious, contentDescription = "Previous", tint = TextPrimary, modifier = Modifier.size(40.dp))
                    }
                    IconButton(
                        onClick = onPlayPause,
                        modifier = Modifier
                            .size(70.dp)
                            .clip(CircleShape)
                            .background(TextPrimary)
                    ) {
                        Icon(
                            imageVector = if (isPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                            contentDescription = "Play Pause",
                            tint = AmoledBlack,
                            modifier = Modifier.size(38.dp)
                        )
                    }
                    IconButton(onClick = onNext, modifier = Modifier.size(52.dp)) {
                        Icon(Icons.Default.SkipNext, contentDescription = "Next", tint = TextPrimary, modifier = Modifier.size(40.dp))
                    }
                    IconButton(onClick = onCycleRepeat) {
                        val icon = if (repeatMode == Player.REPEAT_MODE_ONE) Icons.Default.RepeatOne else Icons.Default.Repeat
                        val tint = if (repeatMode == Player.REPEAT_MODE_OFF) TextSecondary else SpotifyGreen
                        Icon(icon, contentDescription = "Repeat", tint = tint, modifier = Modifier.size(24.dp))
                    }
                }

                Spacer(modifier = Modifier.height(14.dp))

                // Bottom Extras Row: Devices (Connect), Sleep Timer, Equalizer
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 12.dp),
                    horizontalArrangement = Arrangement.SpaceEvenly,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    TextButton(onClick = onOpenDevices) {
                        val deviceTint = if (activeDeviceName != null || hasDiscoveredPeers) SpotifyGreen else TextSecondary
                        Icon(
                            Icons.Default.Devices,
                            contentDescription = "Devices",
                            tint = deviceTint,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        Text(
                            text = activeDeviceName ?: "Devices",
                            color = deviceTint,
                            fontSize = 13.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }

                    TextButton(onClick = onOpenSleepTimer) {
                        Icon(
                            Icons.Default.Bedtime,
                            contentDescription = "Sleep Timer",
                            tint = if (sleepRemainingSec > 0 || sleepAfterSong) SpotifyGreen else TextSecondary,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        val label = when {
                            sleepAfterSong -> "End of Song"
                            sleepRemainingSec > 0 -> "${sleepRemainingSec / 60}m ${sleepRemainingSec % 60}s"
                            else -> "Timer"
                        }
                        Text(label, color = if (sleepRemainingSec > 0 || sleepAfterSong) SpotifyGreen else TextSecondary, fontSize = 13.sp)
                    }

                    TextButton(onClick = onOpenEqualizer) {
                        Icon(
                            Icons.Default.GraphicEq,
                            contentDescription = "Equalizer",
                            tint = if (AudioEffectsManager.isEnabled) SpotifyGreen else TextSecondary,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        Text(
                            "Equalizer",
                            color = if (AudioEffectsManager.isEnabled) SpotifyGreen else TextSecondary,
                            fontSize = 13.sp
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun SpotifySeekBar(
    progress: Float,
    onSeekFraction: (Float) -> Unit
) {
    var isDragging by remember { mutableStateOf(false) }
    var dragFraction by remember { mutableFloatStateOf(progress) }

    val displayFraction = if (isDragging) dragFraction else progress
    val trackHeight = if (isDragging) 5.dp else 3.dp
    val thumbSize = if (isDragging) 15.dp else 11.dp

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxWidth()
            .height(28.dp)
            .pointerInput(Unit) {
                detectTapGestures { offset ->
                    val widthPx = size.width.toFloat().coerceAtLeast(1f)
                    val newFrac = (offset.x / widthPx).coerceIn(0f, 1f)
                    onSeekFraction(newFrac)
                }
            }
            .pointerInput(Unit) {
                detectHorizontalDragGestures(
                    onDragStart = { offset ->
                        isDragging = true
                        val widthPx = size.width.toFloat().coerceAtLeast(1f)
                        dragFraction = (offset.x / widthPx).coerceIn(0f, 1f)
                    },
                    onDragEnd = {
                        onSeekFraction(dragFraction)
                        isDragging = false
                    },
                    onDragCancel = {
                        isDragging = false
                    },
                    onHorizontalDrag = { change, _ ->
                        change.consume()
                        val widthPx = size.width.toFloat().coerceAtLeast(1f)
                        dragFraction = (change.position.x / widthPx).coerceIn(0f, 1f)
                    }
                )
            },
        contentAlignment = Alignment.CenterStart
    ) {
        val totalWidth = maxWidth
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(trackHeight)
                .clip(RoundedCornerShape(50))
                .background(Color.White.copy(alpha = 0.25f))
        )
        Box(
            modifier = Modifier
                .width(totalWidth * displayFraction)
                .height(trackHeight)
                .clip(RoundedCornerShape(50))
                .background(if (isDragging) SpotifyGreen else TextPrimary)
        )
        val thumbOffset = (totalWidth * displayFraction - thumbSize / 2).coerceIn(0.dp, (totalWidth - thumbSize).coerceAtLeast(0.dp))
        Box(
            modifier = Modifier
                .offset(x = thumbOffset)
                .size(thumbSize)
                .clip(CircleShape)
                .background(TextPrimary)
        )
    }
}

@Composable
fun QueueSheetContent(
    queue: List<Song>,
    currentIndex: Int,
    onSelectTrack: (Int) -> Unit,
    onMoveUp: (Int) -> Unit,
    onMoveDown: (Int) -> Unit,
    onRemoveTrack: (Int) -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .fillMaxHeight(0.75f)
            .padding(horizontal = 16.dp)
    ) {
        Text(
            text = "Playing Queue (${queue.size})",
            color = TextPrimary,
            fontSize = 18.sp,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.padding(bottom = 12.dp)
        )

        if (queue.isEmpty()) {
            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Queue is empty.", color = TextSecondary)
            }
        } else {
            LazyColumn(
                modifier = Modifier.fillMaxSize(),
                contentPadding = PaddingValues(bottom = 24.dp)
            ) {
                itemsIndexed(queue) { index, song ->
                    val isCurrent = index == currentIndex
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(8.dp))
                            .background(if (isCurrent) CardElevated else Color.Transparent)
                            .clickable { onSelectTrack(index) }
                            .padding(horizontal = 10.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        AlbumArtBox(uriString = song.uriString, sizeDp = 42)
                        Spacer(modifier = Modifier.width(10.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = song.title,
                                color = if (isCurrent) SpotifyGreen else TextPrimary,
                                fontWeight = if (isCurrent) FontWeight.Bold else FontWeight.Medium,
                                fontSize = 14.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            Text(
                                text = if (isCurrent) "Now Playing • ${song.artist}" else song.artist,
                                color = if (isCurrent) SpotifyGreen.copy(alpha = 0.85f) else TextSecondary,
                                fontSize = 12.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                        if (index > 0) {
                            IconButton(onClick = { onMoveUp(index) }, modifier = Modifier.size(34.dp)) {
                                Icon(Icons.Default.KeyboardArrowUp, contentDescription = "Move Up", tint = TextSecondary)
                            }
                        }
                        if (index < queue.lastIndex) {
                            IconButton(onClick = { onMoveDown(index) }, modifier = Modifier.size(34.dp)) {
                                Icon(Icons.Default.KeyboardArrowDown, contentDescription = "Move Down", tint = TextSecondary)
                            }
                        }
                        if (queue.size > 1 && !isCurrent) {
                            IconButton(onClick = { onRemoveTrack(index) }, modifier = Modifier.size(34.dp)) {
                                Icon(Icons.Default.Close, contentDescription = "Remove", tint = TextSecondary, modifier = Modifier.size(18.dp))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun BuiltInEqualizerSheet() {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp, vertical = 8.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column {
                Text("Equalizer", color = TextPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Text(
                    text = if (AudioEffectsManager.isEnabled) "Active on current audio" else "Tap switch to enable",
                    color = TextSecondary,
                    fontSize = 12.sp
                )
            }
            Switch(
                checked = AudioEffectsManager.isEnabled,
                onCheckedChange = { AudioEffectsManager.setEqualizerEnabled(it) },
                colors = SwitchDefaults.colors(
                    checkedThumbColor = AmoledBlack,
                    checkedTrackColor = SpotifyGreen
                )
            )
        }

        Spacer(modifier = Modifier.height(14.dp))

        if (!AudioEffectsManager.isAvailable || AudioEffectsManager.bandLevels.isEmpty()) {
            Text(
                text = "Start playing any song first to activate the 5-band Equalizer and Bass Boost.",
                color = TextSecondary,
                fontSize = 14.sp,
                modifier = Modifier.padding(vertical = 24.dp)
            )
        } else {
            if (AudioEffectsManager.presetNames.isNotEmpty()) {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    itemsIndexed(AudioEffectsManager.presetNames) { idx, name ->
                        val selected = AudioEffectsManager.selectedPresetIndex == idx
                        FilterChip(
                            selected = selected,
                            onClick = {
                                if (!AudioEffectsManager.isEnabled) AudioEffectsManager.setEqualizerEnabled(true)
                                AudioEffectsManager.applyPreset(idx)
                            },
                            label = { Text(name, fontSize = 12.sp) },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = SpotifyGreen,
                                selectedLabelColor = AmoledBlack,
                                containerColor = CardElevated,
                                labelColor = TextPrimary
                            )
                        )
                    }
                }
                Spacer(modifier = Modifier.height(16.dp))
            }

            val minDb = AudioEffectsManager.minBandLevel.toFloat()
            val maxDb = AudioEffectsManager.maxBandLevel.toFloat()

            AudioEffectsManager.bandLevels.forEachIndexed { index, level ->
                val label = AudioEffectsManager.bandLabels.getOrElse(index) { "Band ${index + 1}" }
                val dbFormatted = String.format("%+.1f dB", level / 100f)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = label,
                        color = TextPrimary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.width(54.dp)
                    )
                    Slider(
                        value = level.toFloat(),
                        onValueChange = {
                            if (!AudioEffectsManager.isEnabled) AudioEffectsManager.setEqualizerEnabled(true)
                            AudioEffectsManager.setBandLevel(index, it.toInt())
                        },
                        valueRange = minDb..maxDb,
                        modifier = Modifier.weight(1f),
                        colors = SliderDefaults.colors(
                            thumbColor = SpotifyGreen,
                            activeTrackColor = SpotifyGreen,
                            inactiveTrackColor = CardElevated
                        )
                    )
                    Text(
                        text = dbFormatted,
                        color = TextSecondary,
                        fontSize = 11.sp,
                        modifier = Modifier.width(56.dp)
                    )
                }
            }

            Spacer(modifier = Modifier.height(10.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "Bass",
                    color = SpotifyGreen,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.width(54.dp)
                )
                Slider(
                    value = AudioEffectsManager.bassStrength.toFloat(),
                    onValueChange = {
                        if (!AudioEffectsManager.isEnabled) AudioEffectsManager.setEqualizerEnabled(true)
                        AudioEffectsManager.setBassBoostStrength(it.toInt())
                    },
                    valueRange = 0f..1000f,
                    modifier = Modifier.weight(1f),
                    colors = SliderDefaults.colors(
                        thumbColor = SpotifyGreen,
                        activeTrackColor = SpotifyGreen,
                        inactiveTrackColor = CardElevated
                    )
                )
                Text(
                    text = "${(AudioEffectsManager.bassStrength / 10)}%",
                    color = TextSecondary,
                    fontSize = 11.sp,
                    modifier = Modifier.width(56.dp)
                )
            }
        }
        Spacer(modifier = Modifier.height(24.dp))
    }
}

@Composable
fun AlbumArtBox(uriString: String, sizeDp: Int) {
    val context = LocalContext.current
    var bitmap by remember(uriString) { mutableStateOf<Bitmap?>(null) }

    LaunchedEffect(uriString) {
        if (!uriString.startsWith("remote://")) {
            bitmap = StorageHelper.loadAlbumArt(context, uriString)
        }
    }

    Box(
        modifier = Modifier
            .size(sizeDp.dp)
            .clip(RoundedCornerShape(if (sizeDp > 100) 16.dp else 8.dp))
            .background(CardElevated),
        contentAlignment = Alignment.Center
    ) {
        if (bitmap != null) {
            Image(
                bitmap = bitmap!!.asImageBitmap(),
                contentDescription = null,
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else {
            Icon(
                imageVector = Icons.Default.MusicNote,
                contentDescription = null,
                tint = SpotifyGreen,
                modifier = Modifier.size((sizeDp * 0.45).dp)
            )
        }
    }
}

fun formatDuration(ms: Long): String {
    if (ms <= 0L) return "0:00"
    val minutes = TimeUnit.MILLISECONDS.toMinutes(ms)
    val seconds = TimeUnit.MILLISECONDS.toSeconds(ms) % 60
    return String.format("%d:%02d", minutes, seconds)
}
EOF

echo "Generating Gradle Wrapper..."
gradle wrapper --gradle-version 8.9
chmod +x gradlew
echo "Project ready!"
