#!/usr/bin/env bash
set -e

echo "Setting up upgraded AMOLED Android Music Player..."

PKG_DIR="app/src/main/java/com/amoled/musicplayer"
RES_DIR="app/src/main/res"
rm -rf app/src
mkdir -p "$PKG_DIR" "$RES_DIR/values" "$RES_DIR/drawable" "$RES_DIR/mipmap-anydpi-v26"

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
    id("com.android.application") version "8.6.1" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false
}
EOF

cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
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
        versionCode = 2
        versionName = "2.0.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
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
    val composeBom = platform("androidx.compose:compose-bom:2024.09.03")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.activity:activity-compose:1.9.2")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.6")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.6")
    implementation("androidx.documentfile:documentfile:1.0.1")

    // Media3 ExoPlayer + Background MediaSession
    implementation("androidx.media3:media3-exoplayer:1.4.1")
    implementation("androidx.media3:media3-session:1.4.1")
    implementation("androidx.media3:media3-common:1.4.1")

    // JSON & Coroutines
    implementation("com.google.code.gson:gson:2.11.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
EOF

cat << 'EOF' > app/proguard-rules.pro
-keep class com.amoled.musicplayer.** { *; }
EOF

cat << 'EOF' > "$RES_DIR/values/strings.xml"
<resources>
    <string name="app_name">Music Player</string>
</resources>
EOF

cat << 'EOF' > "$RES_DIR/values/themes.xml"
<resources>
    <style name="Theme.AmoledMusicPlayer" parent="android:Theme.Material.NoActionBar">
        <item name="android:windowBackground">#000000</item>
        <item name="android:statusBarColor">#000000</item>
        <item name="android:navigationBarColor">#000000</item>
    </style>
</resources>
EOF

cat << 'EOF' > "$RES_DIR/drawable/ic_launcher_foreground.xml"
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#1DB954"
        android:pathData="M54,28C39.64,28 28,39.64 28,54s11.64,26 26,26 26,-11.64 26,-26S68.36,28 54,28zM48,65.5v-23L67,54L48,65.5z" />
</vector>
EOF

cat << 'EOF' > "$RES_DIR/mipmap-anydpi-v26/ic_launcher.xml"
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@android:color/black" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
EOF

cp "$RES_DIR/mipmap-anydpi-v26/ic_launcher.xml" "$RES_DIR/mipmap-anydpi-v26/ic_launcher_round.xml"

printf '%s\n' \
  '<?xml version="1.0" encoding="utf-8"?>' \
  '<manifest xmlns:android="http://schemas.android.com/apk/res/android">' \
  '    <uses-permission android:name="android.permission.INTERNET" />' \
  '    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />' \
  '    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />' \
  '    <uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE" />' \
  '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />' \
  '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />' \
  '    <uses-permission android:name="android.permission.WAKE_LOCK" />' \
  '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />' \
  '    <application' \
  '        android:allowBackup="true"' \
  '        android:icon="@mipmap/ic_launcher"' \
  '        android:roundIcon="@mipmap/ic_launcher_round"' \
  '        android:label="@string/app_name"' \
  '        android:supportsRtl="true"' \
  '        android:theme="@style/Theme.AmoledMusicPlayer">' \
  '        <activity' \
  '            android:name=".MainActivity"' \
  '            android:exported="true"' \
  '            android:launchMode="singleTop"' \
  '            android:theme="@style/Theme.AmoledMusicPlayer">' \
  '            <intent-filter>' \
  '                <action android:name="android.intent.action.MAIN" />' \
  '                <category android:name="android.intent.category.LAUNCHER" />' \
  '            </intent-filter>' \
  '        </activity>' \
  '        <service' \
  '            android:name=".PlaybackService"' \
  '            android:exported="true"' \
  '            android:foregroundServiceType="mediaPlayback">' \
  '            <intent-filter>' \
  '                <action android:name="androidx.media3.session.MediaSessionService" />' \
  '            </intent-filter>' \
  '        </service>' \
  '    </application>' \
  '</manifest>' > app/src/main/AndroidManifest.xml

cat << 'EOF' > "$PKG_DIR/Models.kt"
package com.amoled.musicplayer

data class Song(
    val uriString: String,
    val title: String,
    val artist: String,
    val album: String = "Unknown Album",
    val composer: String = "",
    val genre: String = "",
    val year: String = "",
    val bitrateKbps: Int = 0,
    val durationMs: Long = 0L,
    val dateModified: Long = 0L,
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

object PlaybackRepeatMode {
    const val OFF = 0
    const val ONE = 1
    const val ALL = 2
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
    val repeatMode: Int = PlaybackRepeatMode.ALL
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
    val repeatMode: Int = PlaybackRepeatMode.ALL,
    val favoriteKeys: List<String> = emptyList(),
    val playlists: List<PortablePlaylist> = emptyList()
)
EOF

cat << 'EOF' > "$PKG_DIR/StorageHelper.kt"
package com.amoled.musicplayer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import android.util.LruCache
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

object StorageHelper {
    private const val PREFS_NAME = "amoled_music_prefs"
    private const val KEY_DEVICE_ID = "device_id"
    private const val KEY_FOLDER_URI = "folder_uri"
    private const val KEY_FAVORITES = "favorites_json"
    private const val KEY_PLAYLISTS = "playlists_json"
    private const val KEY_LAST_SONG_URI = "last_song_uri"
    private const val KEY_LAST_POSITION_MS = "last_position_ms"

    private val gson = Gson()
    private val audioExtensions = setOf("mp3", "m4a", "aac", "wav", "flac", "ogg", "opus")

    // Large RAM cache + disk cache + Binder semaphore so scrolling is completely lag-free
    private val artMemoryCache = object : LruCache<String, ImageBitmap>(200) {}
    private val missingArtSet = ConcurrentHashMap<String, Boolean>()
    private val vibrantColorCache = ConcurrentHashMap<String, Pair<Color, Color>>()
    private val metadataSemaphore = Semaphore(2)

    fun getDeviceId(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existing = prefs.getString(KEY_DEVICE_ID, null)
        if (!existing.isNullOrBlank()) return existing
        val created = "android-${UUID.randomUUID().toString().take(8)}"
        prefs.edit().putString(KEY_DEVICE_ID, created).apply()
        return created
    }

    fun getSavedFolderUri(context: Context): String? {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_FOLDER_URI, null)
    }

    fun saveFolderUri(context: Context, uriString: String) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_FOLDER_URI, uriString)
            .apply()
    }

    fun saveLastPlayedState(context: Context, songUri: String, positionMs: Long) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_LAST_SONG_URI, songUri)
            .putLong(KEY_LAST_POSITION_MS, positionMs)
            .apply()
    }

    fun getLastPlayedSongUri(context: Context): String? {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_LAST_SONG_URI, null)
    }

    fun getLastPlayedPositionMs(context: Context): Long {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getLong(KEY_LAST_POSITION_MS, 0L)
    }

    fun getFavorites(context: Context): Set<String> {
        val json = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_FAVORITES, null) ?: return emptySet()
        return try {
            val type = object : TypeToken<Set<String>>() {}.type
            gson.fromJson<Set<String>>(json, type) ?: emptySet()
        } catch (_: Exception) {
            emptySet()
        }
    }

    fun saveFavorites(context: Context, favorites: Set<String>) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_FAVORITES, gson.toJson(favorites))
            .apply()
    }

    fun toggleFavorite(context: Context, uriString: String): Set<String> {
        val updated = getFavorites(context).toMutableSet()
        if (updated.contains(uriString)) updated.remove(uriString) else updated.add(uriString)
        saveFavorites(context, updated)
        return updated
    }

    fun getPlaylists(context: Context): List<UserPlaylist> {
        val json = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_PLAYLISTS, null) ?: return emptyList()
        return try {
            val type = object : TypeToken<List<UserPlaylist>>() {}.type
            gson.fromJson<List<UserPlaylist>>(json, type) ?: emptyList()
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

    private fun getCacheFile(context: Context): File = File(context.filesDir, "songs_cache_v2.json")

    fun loadCachedSongsInstant(context: Context, folderUriString: String): List<Song> {
        return try {
            val file = getCacheFile(context)
            if (!file.exists()) return emptyList()
            val wrapper = gson.fromJson(file.readText(Charsets.UTF_8), CachedLibraryWrapper::class.java)
            if (wrapper != null && wrapper.folderUri == folderUriString) {
                wrapper.songs
            } else {
                emptyList()
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun saveCachedSongs(context: Context, folderUriString: String, songs: List<Song>) {
        try {
            val wrapper = CachedLibraryWrapper(folderUriString, songs)
            getCacheFile(context).writeText(gson.toJson(wrapper), Charsets.UTF_8)
        } catch (_: Exception) {
        }
    }

    private data class CachedLibraryWrapper(
        val folderUri: String,
        val songs: List<Song>
    )

    suspend fun syncSongsFromFolder(context: Context, folderUriString: String): List<Song> = withContext(Dispatchers.IO) {
        val treeUri = Uri.parse(folderUriString)
        val existingByUri = loadCachedSongsInstant(context, folderUriString).associateBy { it.uriString }
        val result = mutableListOf<Song>()

        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            DocumentsContract.getTreeDocumentId(treeUri)
        )

        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED
        )

        try {
            context.contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val nameCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                val mimeCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
                val modCol = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

                while (cursor.moveToNext()) {
                    val docId = cursor.getString(idCol) ?: continue
                    val displayName = cursor.getString(nameCol) ?: continue
                    val mimeType = cursor.getString(mimeCol) ?: ""
                    val lastMod = if (cursor.isNull(modCol)) 0L else cursor.getLong(modCol)

                    if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) continue
                    val ext = displayName.substringAfterLast('.', "").lowercase()
                    if (!mimeType.startsWith("audio/") && ext !in audioExtensions) continue

                    val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                    val uriStr = docUri.toString()

                    val cached = existingByUri[uriStr]
                    if (cached != null && cached.dateModified == lastMod && cached.title.isNotBlank()) {
                        result.add(cached)
                    } else {
                        result.add(extractFullSongMetadata(context, docUri, displayName, lastMod))
                    }
                }
            }
        } catch (_: Exception) {
        }

        val sorted = result.sortedBy { it.title.lowercase() }
        saveCachedSongs(context, folderUriString, sorted)
        sorted
    }

    private fun extractFullSongMetadata(
        context: Context,
        uri: Uri,
        fileName: String,
        lastModified: Long
    ): Song {
        val fallbackTitle = fileName.substringBeforeLast('.')
        var title = fallbackTitle
        var artist = "Unknown Artist"
        var album = "Unknown Album"
        var composer = ""
        var genre = ""
        var year = ""
        var bitrateKbps = 0
        var durationMs = 0L

        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, uri)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)
                ?.takeIf { it.isNotBlank() }?.let { title = it.trim() }

            val mainArtist = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)?.trim().orEmpty()
            val albumArtist = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUMARTIST)?.trim().orEmpty()
            artist = when {
                mainArtist.isNotBlank() -> mainArtist
                albumArtist.isNotBlank() -> albumArtist
                else -> "Unknown Artist"
            }

            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM)
                ?.takeIf { it.isNotBlank() }?.let { album = it.trim() }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_COMPOSER)
                ?.takeIf { it.isNotBlank() }?.let { composer = it.trim() }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE)
                ?.takeIf { it.isNotBlank() }?.let { genre = it.trim() }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)
                ?.takeIf { it.isNotBlank() }?.let { year = it.trim() }

            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull()?.let { durationMs = it }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)
                ?.toIntOrNull()?.let { bitrateKbps = it / 1000 }
        } catch (_: Exception) {
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }

        return Song(
            uriString = uri.toString(),
            title = title,
            artist = artist,
            album = album,
            composer = composer,
            genre = genre,
            year = year,
            bitrateKbps = bitrateKbps,
            durationMs = durationMs,
            dateModified = lastModified,
            fileName = fileName
        )
    }

    private fun getThumbCacheFile(context: Context, uriString: String): File {
        val dir = File(context.cacheDir, "art_thumbs")
        if (!dir.exists()) dir.mkdirs()
        val hash = uriString.hashCode().toUInt().toString(16)
        return File(dir, "$hash.jpg")
    }

    private fun decodeEmbeddedBitmap(context: Context, uriString: String, maxSize: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, Uri.parse(uriString))
            val bytes = retriever.embeddedPicture ?: return null
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
            var sample = 1
            while (opts.outWidth / sample > maxSize || opts.outHeight / sample > maxSize) {
                sample *= 2
            }
            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sample }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, decodeOpts)
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    fun peekCachedAlbumArt(uriString: String, large: Boolean = false): ImageBitmap? {
        val cacheKey = "${if (large) "L" else "S"}:$uriString"
        return artMemoryCache.get(cacheKey)
    }

    suspend fun loadAlbumArt(context: Context, uriString: String, large: Boolean = false): ImageBitmap? =
        withContext(Dispatchers.IO) {
            val cacheKey = "${if (large) "L" else "S"}:$uriString"
            artMemoryCache.get(cacheKey)?.let { return@withContext it }
            if (missingArtSet.containsKey(uriString)) return@withContext null

            // Fast disk thumbnail lookup for list rows (avoids SAF MediaMetadataRetriever overhead)
            if (!large) {
                val thumbFile = getThumbCacheFile(context, uriString)
                if (thumbFile.exists()) {
                    val diskBmp = BitmapFactory.decodeFile(thumbFile.absolutePath)
                    if (diskBmp != null) {
                        val img = diskBmp.asImageBitmap()
                        artMemoryCache.put(cacheKey, img)
                        return@withContext img
                    }
                }
            }

            metadataSemaphore.withPermit {
                artMemoryCache.get(cacheKey)?.let { return@withPermit it }
                if (missingArtSet.containsKey(uriString)) return@withPermit null

                val bmp = decodeEmbeddedBitmap(context, uriString, if (large) 640 else 144)
                if (bmp != null) {
                    if (!large) {
                        try {
                            val thumbFile = getThumbCacheFile(context, uriString)
                            FileOutputStream(thumbFile).use { out ->
                                bmp.compress(Bitmap.CompressFormat.JPEG, 82, out)
                            }
                        } catch (_: Exception) {
                        }
                    }
                    val img = bmp.asImageBitmap()
                    artMemoryCache.put(cacheKey, img)
                    img
                } else {
                    missingArtSet[uriString] = true
                    null
                }
            }
        }

    suspend fun extractVibrantAlbumColors(context: Context, uriString: String): Pair<Color, Color> =
        withContext(Dispatchers.IO) {
            vibrantColorCache[uriString]?.let { return@withContext it }
            val fallback = Pair(Color(0xFF1ED760), Color(0xFF145C2E))
            val bmp = metadataSemaphore.withPermit {
                decodeEmbeddedBitmap(context, uriString, 96)
            } ?: return@withContext fallback

            var sumR = 0L
            var sumG = 0L
            var sumB = 0L
            var bestR = 0
            var bestG = 0
            var bestB = 0
            var bestScore = -1f
            var count = 0

            val stepX = (bmp.width / 20).coerceAtLeast(1)
            val stepY = (bmp.height / 20).coerceAtLeast(1)

            for (x in 0 until bmp.width step stepX) {
                for (y in 0 until bmp.height step stepY) {
                    val pixel = bmp.getPixel(x, y)
                    val r = android.graphics.Color.red(pixel)
                    val g = android.graphics.Color.green(pixel)
                    val b = android.graphics.Color.blue(pixel)
                    sumR += r
                    sumG += g
                    sumB += b
                    count++

                    val hsv = FloatArray(3)
                    android.graphics.Color.RGBToHSV(r, g, b, hsv)
                    val sat = hsv[1]
                    val value = hsv[2]
                    if (value in 0.25f..0.95f) {
                        val score = sat * 1.4f + value * 0.6f
                        if (score > bestScore) {
                            bestScore = score
                            bestR = r
                            bestG = g
                            bestB = b
                        }
                    }
                }
            }

            if (count == 0) return@withContext fallback

            val avgR = (sumR / count).toInt()
            val avgG = (sumG / count).toInt()
            val avgB = (sumB / count).toInt()

            val baseR = if (bestScore > 0.35f) bestR else avgR
            val baseG = if (bestScore > 0.35f) bestG else avgG
            val baseB = if (bestScore > 0.35f) bestB else avgB

            val hsvPrimary = FloatArray(3)
            android.graphics.Color.RGBToHSV(baseR, baseG, baseB, hsvPrimary)
            hsvPrimary[1] = (hsvPrimary[1] * 1.18f).coerceIn(0.35f, 0.92f)
            hsvPrimary[2] = (hsvPrimary[2] * 1.15f).coerceIn(0.42f, 0.84f)
            val brightInt = android.graphics.Color.HSVToColor(hsvPrimary)

            val hsvSecondary = FloatArray(3)
            android.graphics.Color.RGBToHSV(baseR, baseG, baseB, hsvSecondary)
            hsvSecondary[1] = (hsvSecondary[1] * 1.10f).coerceIn(0.30f, 0.88f)
            hsvSecondary[2] = (hsvSecondary[2] * 0.72f).coerceIn(0.24f, 0.56f)
            val midInt = android.graphics.Color.HSVToColor(hsvSecondary)

            val pair = Pair(Color(brightInt), Color(midInt))
            vibrantColorCache[uriString] = pair
            pair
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

cat << 'EOF' > "$PKG_DIR/PlaybackService.kt"
package com.amoled.musicplayer

import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

class PlaybackService : MediaSessionService() {
    private var mediaSession: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .build()

        val player = ExoPlayer.Builder(this)
            .setAudioAttributes(audioAttributes, true)
            .setHandleAudioBecomingNoisy(true)
            .build()

        mediaSession = MediaSession.Builder(this, player).build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? {
        return mediaSession
    }

    override fun onDestroy() {
        mediaSession?.run {
            player.release()
            release()
            mediaSession = null
        }
        super.onDestroy()
    }
}
EOF

cat << 'EOF' > "$PKG_DIR/LanSyncManager.kt"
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

    val localDeviceId: String = StorageHelper.getDeviceId(context)
    val localDeviceName: String = Build.MODEL?.takeIf { it.isNotBlank() } ?: "Android Phone"

    val discoveredDevices = mutableStateListOf<LanDevice>()
    var activeTargetDevice by mutableStateOf<LanDevice?>(null)
    var remotePlaybackState by mutableStateOf<RemotePlaybackState?>(null)

    private var serverSocket: ServerSocket? = null
    private var serverJob: Job? = null
    private var nsdManager: NsdManager? = null
    private var registrationListener: NsdManager.RegistrationListener? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var isStarted = false

    fun start() {
        if (isStarted) return
        isStarted = true
        scope.launch {
            try {
                val socket = ServerSocket(0)
                serverSocket = socket
                val localPort = socket.localPort

                serverJob = launch {
                    while (isActive && !socket.isClosed) {
                        try {
                            val client = socket.accept()
                            launch { handleClient(client) }
                        } catch (_: Exception) {
                        }
                    }
                }

                val manager = context.getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return@launch
                nsdManager = manager

                val serviceInfo = NsdServiceInfo().apply {
                    serviceName = "AmoledMusic-$localDeviceId"
                    serviceType = SERVICE_TYPE
                    port = localPort
                    setAttribute("id", localDeviceId)
                    setAttribute("name", localDeviceName)
                    setAttribute("platform", "android")
                }

                val regListener = object : NsdManager.RegistrationListener {
                    override fun onServiceRegistered(info: NsdServiceInfo) {}
                    override fun onRegistrationFailed(info: NsdServiceInfo, errorCode: Int) {}
                    override fun onServiceUnregistered(info: NsdServiceInfo) {}
                    override fun onUnregistrationFailed(info: NsdServiceInfo, errorCode: Int) {}
                }
                registrationListener = regListener
                manager.registerService(serviceInfo, NsdManager.PROTOCOL_DNS_SD, regListener)

                val discListener = object : NsdManager.DiscoveryListener {
                    override fun onDiscoveryStarted(regType: String) {}
                    override fun onDiscoveryStopped(serviceType: String) {}
                    override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {}
                    override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}

                    override fun onServiceFound(service: NsdServiceInfo) {
                        if (!service.serviceType.contains("_amoledmusic")) return
                        if (service.serviceName.contains(localDeviceId)) return

                        @Suppress("DEPRECATION")
                        manager.resolveService(service, object : NsdManager.ResolveListener {
                            override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) {}

                            override fun onServiceResolved(resolved: NsdServiceInfo) {
                                val attrs = resolved.attributes
                                val id = attrs["id"]?.toString(Charsets.UTF_8)
                                    ?: resolved.serviceName.removePrefix("AmoledMusic-")
                                if (id == localDeviceId) return

                                @Suppress("DEPRECATION")
                                val hostAddress = resolved.host?.hostAddress ?: return
                                val name = attrs["name"]?.toString(Charsets.UTF_8) ?: "Windows PC"
                                val platform = attrs["platform"]?.toString(Charsets.UTF_8) ?: "windows"

                                val peer = LanDevice(
                                    deviceId = id,
                                    deviceName = name,
                                    platform = platform,
                                    host = hostAddress,
                                    port = resolved.port
                                )

                                scope.launch(Dispatchers.Main) {
                                    val idx = discoveredDevices.indexOfFirst { it.deviceId == id }
                                    if (idx >= 0) {
                                        discoveredDevices[idx] = peer
                                    } else {
                                        discoveredDevices.add(peer)
                                    }
                                }
                            }
                        })
                    }

                    override fun onServiceLost(service: NsdServiceInfo) {
                        val lostName = service.serviceName
                        scope.launch(Dispatchers.Main) {
                            discoveredDevices.removeAll { lostName.contains(it.deviceId) }
                            if (activeTargetDevice != null && lostName.contains(activeTargetDevice!!.deviceId)) {
                                activeTargetDevice = null
                                remotePlaybackState = null
                            }
                        }
                    }
                }
                discoveryListener = discListener
                manager.discoverServices(SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, discListener)
            } catch (_: Exception) {
                isStarted = false
            }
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
            discoveryListener?.let { nsdManager?.stopServiceDiscovery(it) }
        } catch (_: Exception) {
        }
        try {
            registrationListener?.let { nsdManager?.unregisterService(it) }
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

cat << 'EOF' > "$PKG_DIR/MainActivity.kt"
package com.amoled.musicplayer

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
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
import androidx.compose.foundation.basicMarquee
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.QueueMusic
import androidx.compose.material.icons.automirrored.filled.Sort
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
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
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.MoreExecutors
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.util.UUID
import java.util.concurrent.TimeUnit

private val AmoledBlack = Color(0xFF000000)
private val SurfaceDark = Color(0xFF121212)
private val CardElevated = Color(0xFF1C1C1C)
private val SearchPillBg = Color(0xFF181818)
private val SpotifyGreen = Color(0xFF1DB954)
private val TextPrimary = Color(0xFFFFFFFF)
private val TextSecondary = Color(0xFFB8B8B8)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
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
                    AmoledMusicPlayerApp()
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AmoledMusicPlayerApp() {
    val context = LocalContext.current
    val uiScope = rememberCoroutineScope()

    var folderUri by remember { mutableStateOf(StorageHelper.getSavedFolderUri(context)) }
    var allSongs by remember {
        mutableStateOf(
            folderUri?.let { StorageHelper.loadCachedSongsInstant(context, it) } ?: emptyList()
        )
    }
    var isSyncingFolder by remember { mutableStateOf(false) }

    var favorites by remember { mutableStateOf(StorageHelper.getFavorites(context)) }
    var playlists by remember { mutableStateOf(StorageHelper.getPlaylists(context)) }

    var selectedTab by remember { mutableIntStateOf(0) } // 0 = Songs, 1 = Favorites, 2 = Playlists
    var openedPlaylistId by remember { mutableStateOf<String?>(null) }

    var searchQuery by remember { mutableStateOf("") }
    var isSearchVisible by remember { mutableStateOf(false) }
    var sortOption by remember { mutableStateOf(SortOption.TITLE_ASC) }
    var showSortMenu by remember { mutableStateOf(false) }

    var mediaController by remember { mutableStateOf<MediaController?>(null) }
    val playbackQueue = remember { mutableStateListOf<Song>() }
    var currentQueueIndex by remember { mutableIntStateOf(-1) }
    var isPlaying by remember { mutableStateOf(false) }
    var currentPositionMs by remember { mutableLongStateOf(0L) }
    var totalDurationMs by remember { mutableLongStateOf(0L) }
    var shuffleEnabled by remember { mutableStateOf(false) }
    var repeatMode by remember { mutableIntStateOf(PlaybackRepeatMode.ALL) }

    var isPlayerExpanded by remember { mutableStateOf(false) }
    var showQueueSheet by remember { mutableStateOf(false) }
    var showDevicesSheet by remember { mutableStateOf(false) }
    var showSleepDialog by remember { mutableStateOf(false) }
    var showCreatePlaylistDialog by remember { mutableStateOf(false) }
    var songForPlaylistDialog by remember { mutableStateOf<Song?>(null) }
    var songForActionSheet by remember { mutableStateOf<Song?>(null) }

    var sleepRemainingSec by remember { mutableIntStateOf(0) }
    var sleepAfterSong by remember { mutableStateOf(false) }

    var toastMessage by remember { mutableStateOf<String?>(null) }
    var toastTriggerId by remember { mutableIntStateOf(0) }

    fun showToast(msg: String) {
        toastMessage = msg
        toastTriggerId += 1
    }

    LaunchedEffect(toastTriggerId) {
        if (toastTriggerId > 0) {
            delay(2000L)
            toastMessage = null
        }
    }

    val folderPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocumentTree()
    ) { uri: Uri? ->
        if (uri != null) {
            try {
                context.contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            } catch (_: Exception) {
            }
            val uriStr = uri.toString()
            StorageHelper.saveFolderUri(context, uriStr)
            folderUri = uriStr
        }
    }

    // Rebuilds playbackQueue from the active MediaController session so closing/reopening the app never loses the current song
    fun syncQueueFromController(ctrl: MediaController, catalog: List<Song>) {
        val count = ctrl.mediaItemCount
        if (count > 0) {
            val catalogByUri = catalog.associateBy { it.uriString }
            val rebuilt = mutableListOf<Song>()
            for (i in 0 until count) {
                val item = ctrl.getMediaItemAt(i)
                val uriStr = item.mediaId.ifBlank { item.localConfiguration?.uri?.toString().orEmpty() }
                val matched = catalogByUri[uriStr]
                if (matched != null) {
                    rebuilt.add(matched)
                } else {
                    rebuilt.add(
                        Song(
                            uriString = uriStr,
                            title = item.mediaMetadata.title?.toString()?.takeIf { it.isNotBlank() } ?: "Unknown Track",
                            artist = item.mediaMetadata.artist?.toString()?.takeIf { it.isNotBlank() } ?: "Unknown Artist",
                            album = item.mediaMetadata.albumTitle?.toString()?.takeIf { it.isNotBlank() } ?: "Unknown Album"
                        )
                    )
                }
            }
            playbackQueue.clear()
            playbackQueue.addAll(rebuilt)
            currentQueueIndex = ctrl.currentMediaItemIndex.coerceIn(0, rebuilt.lastIndex)
            isPlaying = ctrl.isPlaying
            currentPositionMs = ctrl.currentPosition.coerceAtLeast(0L)
            if (ctrl.duration > 0L) totalDurationMs = ctrl.duration
            shuffleEnabled = ctrl.shuffleModeEnabled
        } else if (playbackQueue.isEmpty() && catalog.isNotEmpty()) {
            // Restore last played track if OS killed background service completely
            val lastUri = StorageHelper.getLastPlayedSongUri(context)
            if (!lastUri.isNullOrBlank()) {
                val idx = catalog.indexOfFirst { it.uriString == lastUri }
                if (idx >= 0) {
                    val savedPos = StorageHelper.getLastPlayedPositionMs(context)
                    playbackQueue.clear()
                    playbackQueue.addAll(catalog)
                    currentQueueIndex = idx
                    totalDurationMs = catalog[idx].durationMs
                    currentPositionMs = savedPos
                    val items = catalog.map { song ->
                        MediaItem.Builder()
                            .setUri(Uri.parse(song.uriString))
                            .setMediaId(song.uriString)
                            .setMediaMetadata(
                                MediaMetadata.Builder()
                                    .setTitle(song.title)
                                    .setArtist(song.artist)
                                    .setAlbumTitle(song.album)
                                    .build()
                            )
                            .build()
                    }
                    ctrl.setMediaItems(items, idx, savedPos)
                    ctrl.prepare()
                }
            }
        }
    }

    DisposableEffect(Unit) {
        val sessionToken = SessionToken(context, ComponentName(context, PlaybackService::class.java))
        val controllerFuture = MediaController.Builder(context, sessionToken).buildAsync()
        controllerFuture.addListener({
            try {
                val ctrl = controllerFuture.get()
                mediaController = ctrl
                syncQueueFromController(ctrl, allSongs)

                ctrl.addListener(object : Player.Listener {
                    override fun onIsPlayingChanged(playing: Boolean) {
                        isPlaying = playing
                        val active = playbackQueue.getOrNull(ctrl.currentMediaItemIndex)
                        if (active != null) {
                            StorageHelper.saveLastPlayedState(context, active.uriString, ctrl.currentPosition.coerceAtLeast(0L))
                        }
                    }

                    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                        if (sleepAfterSong && reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO) {
                            sleepAfterSong = false
                            ctrl.pause()
                            showToast("Sleep timer paused playback")
                        }
                        if (playbackQueue.isEmpty() && ctrl.mediaItemCount > 0) {
                            syncQueueFromController(ctrl, allSongs)
                        } else {
                            currentQueueIndex = ctrl.currentMediaItemIndex
                        }
                        totalDurationMs = ctrl.duration.coerceAtLeast(0L)
                        val active = playbackQueue.getOrNull(currentQueueIndex)
                        if (active != null) {
                            StorageHelper.saveLastPlayedState(context, active.uriString, 0L)
                        }
                    }

                    override fun onPlaybackStateChanged(playbackState: Int) {
                        if (playbackState == Player.STATE_READY) {
                            totalDurationMs = ctrl.duration.coerceAtLeast(0L)
                        }
                    }
                })
            } catch (_: Exception) {
            }
        }, MoreExecutors.directExecutor())

        onDispose {
            MediaController.releaseFuture(controllerFuture)
        }
    }

    // Re-enrich queue items with full metadata once allSongs finishes loading
    LaunchedEffect(mediaController, allSongs) {
        val ctrl = mediaController ?: return@LaunchedEffect
        if (allSongs.isNotEmpty()) {
            syncQueueFromController(ctrl, allSongs)
        }
    }

    fun Song.toMediaItem(): MediaItem {
        val meta = MediaMetadata.Builder()
            .setTitle(title)
            .setArtist(artist)
            .setAlbumTitle(album)
            .build()
        return MediaItem.Builder()
            .setUri(Uri.parse(uriString))
            .setMediaId(uriString)
            .setMediaMetadata(meta)
            .build()
    }

    fun playSongListLocal(songs: List<Song>, startIndex: Int, startPosMs: Long = 0L) {
        val ctrl = mediaController ?: return
        if (songs.isEmpty()) return
        playbackQueue.clear()
        playbackQueue.addAll(songs)
        val safeIdx = startIndex.coerceIn(0, songs.lastIndex)
        currentQueueIndex = safeIdx
        StorageHelper.saveLastPlayedState(context, songs[safeIdx].uriString, startPosMs)
        ctrl.setMediaItems(songs.map { it.toMediaItem() }, safeIdx, startPosMs)
        ctrl.prepare()
        ctrl.play()
    }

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

        val activeSong = playbackQueue.getOrNull(currentQueueIndex)
        return LanPacket(
            type = type,
            title = activeSong?.title ?: "",
            artist = activeSong?.artist ?: "",
            fileName = activeSong?.fileName ?: "",
            isPlaying = isPlaying,
            positionMs = currentPositionMs,
            durationMs = totalDurationMs,
            shuffleEnabled = shuffleEnabled,
            repeatMode = repeatMode,
            favoriteKeys = favKeys,
            playlists = portablePlaylists
        )
    }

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
                StorageHelper.saveFavorites(context, updatedFavs)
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

    val lanSyncManager = remember {
        LanSyncManager(context) { incoming ->
            uiScope.launch {
                val ctrl = mediaController
                when (incoming.type) {
                    "CMD_PLAY_PAUSE" -> if (ctrl != null) {
                        if (ctrl.isPlaying) ctrl.pause() else ctrl.play()
                    }
                    "CMD_PLAY" -> ctrl?.play()
                    "CMD_PAUSE" -> ctrl?.pause()
                    "CMD_NEXT" -> ctrl?.seekToNext()
                    "CMD_PREV" -> ctrl?.seekToPrevious()
                    "CMD_SEEK" -> ctrl?.seekTo(incoming.positionMs.coerceAtLeast(0L))
                    "CMD_PLAY_TRACK" -> {
                        val match = StorageHelper.findMatchingSong(
                            allSongs,
                            incoming.title,
                            incoming.artist,
                            incoming.fileName
                        )
                        if (match != null) {
                            val idx = allSongs.indexOfFirst { it.uriString == match.uriString }.coerceAtLeast(0)
                            playSongListLocal(allSongs, idx, incoming.positionMs)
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

    LaunchedEffect(folderUri) {
        val uri = folderUri ?: return@LaunchedEffect
        val cached = StorageHelper.loadCachedSongsInstant(context, uri)
        if (cached.isNotEmpty()) {
            allSongs = cached
        }
        isSyncingFolder = true
        val refreshed = StorageHelper.syncSongsFromFolder(context, uri)
        allSongs = refreshed
        isSyncingFolder = false
    }

    LaunchedEffect(mediaController, sleepRemainingSec) {
        var saveCounter = 0
        while (true) {
            mediaController?.let { ctrl ->
                val pos = ctrl.currentPosition.coerceAtLeast(0L)
                currentPositionMs = pos
                val dur = ctrl.duration
                if (dur > 0L) totalDurationMs = dur
                saveCounter++
                if (saveCounter % 15 == 0 && ctrl.isPlaying) {
                    playbackQueue.getOrNull(currentQueueIndex)?.let { active ->
                        StorageHelper.saveLastPlayedState(context, active.uriString, pos)
                    }
                }
            }
            if (sleepRemainingSec > 0) {
                delay(1000L)
                sleepRemainingSec -= 1
                if (sleepRemainingSec == 0) {
                    mediaController?.pause()
                    showToast("Sleep timer paused playback")
                }
            } else {
                delay(300L)
            }
        }
    }

    val activeRemoteDevice = lanSyncManager.activeTargetDevice
    val remotePlaybackState = lanSyncManager.remotePlaybackState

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
                    if (tick % 8 == 0) mergeIncomingLibrary(reply)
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

    fun playSongList(songs: List<Song>, startIndex: Int) {
        val target = lanSyncManager.activeTargetDevice
        if (target != null) {
            val chosen = songs.getOrNull(startIndex) ?: return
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
                showToast("Playing on ${target.deviceName}")
            }
        } else {
            playSongListLocal(songs, startIndex, 0L)
        }
    }

    fun switchPlaybackDevice(newTarget: LanDevice?) {
        val previousTarget = lanSyncManager.activeTargetDevice
        if (previousTarget?.deviceId == newTarget?.deviceId) return

        uiScope.launch {
            if (newTarget != null) {
                val localSong = playbackQueue.getOrNull(currentQueueIndex)
                val pos = currentPositionMs
                mediaController?.pause()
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
                showToast("Connected to ${newTarget.deviceName}")
            } else if (previousTarget != null) {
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
                        playSongListLocal(allSongs, idx, state.positionMs)
                    }
                }
                showToast("Playing on This Phone")
            }
        }
    }

    val currentLocalSong = playbackQueue.getOrNull(currentQueueIndex)
    val displaySong = remember(activeRemoteDevice, remotePlaybackState, currentLocalSong, allSongs) {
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
                album = "Playing on ${activeRemoteDevice.deviceName}",
                durationMs = remotePlaybackState.durationMs,
                fileName = remotePlaybackState.fileName
            )
        } else {
            currentLocalSong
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
        currentPositionMs
    }

    val displayDuration = if (activeRemoteDevice != null) {
        remotePlaybackState?.durationMs ?: 0L
    } else {
        totalDurationMs
    }

    var targetAlbumColors by remember { mutableStateOf(Pair(Color(0xFF1ED760), Color(0xFF134E29))) }
    LaunchedEffect(displaySong?.uriString) {
        val uri = displaySong?.uriString
        if (uri != null && !uri.startsWith("remote://")) {
            targetAlbumColors = StorageHelper.extractVibrantAlbumColors(context, uri)
        } else {
            targetAlbumColors = Pair(Color(0xFF1ED760), Color(0xFF134E29))
        }
    }
    val animatedVibrantPrimary by animateColorAsState(targetAlbumColors.first, tween(550))
    val animatedVibrantSecondary by animateColorAsState(targetAlbumColors.second, tween(550))

    Box(modifier = Modifier.fillMaxSize().background(AmoledBlack)) {
        if (folderUri == null) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .statusBarsPadding()
                    .navigationBarsPadding()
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
                    fontSize = 26.sp,
                    fontWeight = FontWeight.Bold
                )
                Spacer(modifier = Modifier.height(10.dp))
                Text(
                    text = "Pick the exact folder where your music is stored. Works 100% offline with instant startup and automatic home Wi-Fi sync.",
                    color = TextSecondary,
                    fontSize = 14.sp
                )
                Spacer(modifier = Modifier.height(28.dp))
                Button(
                    onClick = { folderPickerLauncher.launch(null) },
                    colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                    shape = RoundedCornerShape(50),
                    modifier = Modifier.fillMaxWidth().height(52.dp)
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
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(AmoledBlack)
                            .statusBarsPadding()
                            .padding(horizontal = 16.dp, vertical = 10.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(
                                    text = "Music",
                                    color = TextPrimary,
                                    fontSize = 26.sp,
                                    fontWeight = FontWeight.Bold
                                )
                                if (isSyncingFolder && allSongs.isNotEmpty()) {
                                    Spacer(modifier = Modifier.width(10.dp))
                                    CircularProgressIndicator(
                                        modifier = Modifier.size(14.dp),
                                        strokeWidth = 2.dp,
                                        color = SpotifyGreen
                                    )
                                }
                            }

                            Row(verticalAlignment = Alignment.CenterVertically) {
                                IconButton(onClick = {
                                    if (isSearchVisible) {
                                        searchQuery = ""
                                        isSearchVisible = false
                                    } else {
                                        isSearchVisible = true
                                    }
                                }) {
                                    Icon(
                                        imageVector = if (isSearchVisible) Icons.Default.Close else Icons.Default.Search,
                                        contentDescription = "Search",
                                        tint = if (isSearchVisible || searchQuery.isNotEmpty()) SpotifyGreen else TextPrimary
                                    )
                                }
                                IconButton(onClick = { showDevicesSheet = true }) {
                                    val hasPeers = lanSyncManager.discoveredDevices.isNotEmpty() || activeRemoteDevice != null
                                    Icon(
                                        imageVector = Icons.Default.Devices,
                                        contentDescription = "Connect to a Device",
                                        tint = if (hasPeers) SpotifyGreen else TextPrimary
                                    )
                                }
                                IconButton(onClick = { folderPickerLauncher.launch(null) }) {
                                    Icon(
                                        imageVector = Icons.Default.FolderOpen,
                                        contentDescription = "Change Folder",
                                        tint = TextSecondary
                                    )
                                }
                            }
                        }

                        AnimatedVisibility(visible = isSearchVisible) {
                            Column {
                                Spacer(modifier = Modifier.height(8.dp))
                                RoundedPillSearchBar(
                                    query = searchQuery,
                                    onQueryChange = { searchQuery = it },
                                    onCloseSearch = {
                                        searchQuery = ""
                                        isSearchVisible = false
                                    }
                                )
                            }
                        }
                    }
                },
                bottomBar = {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(AmoledBlack)
                            .navigationBarsPadding()
                    ) {
                        if (displaySong != null) {
                            ColorfulMiniPlayerBar(
                                song = displaySong,
                                isPlaying = displayIsPlaying,
                                positionMs = displayPosition,
                                durationMs = displayDuration,
                                primaryColor = animatedVibrantPrimary,
                                secondaryColor = animatedVibrantSecondary,
                                remoteDeviceName = activeRemoteDevice?.deviceName,
                                onExpand = { isPlayerExpanded = true },
                                onTogglePlayPause = {
                                    val target = lanSyncManager.activeTargetDevice
                                    if (target != null) {
                                        uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PLAY_PAUSE")) }
                                    } else {
                                        mediaController?.let { if (it.isPlaying) it.pause() else it.play() }
                                    }
                                },
                                onSkipNext = {
                                    val target = lanSyncManager.activeTargetDevice
                                    if (target != null) {
                                        uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_NEXT")) }
                                    } else {
                                        mediaController?.seekToNext()
                                    }
                                }
                            )
                        }

                        NavigationBar(
                            containerColor = AmoledBlack,
                            tonalElevation = 0.dp
                        ) {
                            NavigationBarItem(
                                selected = selectedTab == 0,
                                onClick = {
                                    selectedTab = 0
                                    openedPlaylistId = null
                                },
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
                                onClick = {
                                    selectedTab = 1
                                    openedPlaylistId = null
                                },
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
                            NavigationBarItem(
                                selected = selectedTab == 2,
                                onClick = { selectedTab = 2 },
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
                    if (selectedTab == 2 && openedPlaylistId == null) {
                        Column(modifier = Modifier.fillMaxSize().padding(horizontal = 16.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text("Your Playlists", color = TextPrimary, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                                Button(
                                    onClick = { showCreatePlaylistDialog = true },
                                    colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                                    shape = RoundedCornerShape(50)
                                ) {
                                    Icon(Icons.Default.Add, contentDescription = null, modifier = Modifier.size(18.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("New Playlist", fontWeight = FontWeight.Bold)
                                }
                            }

                            if (playlists.isEmpty()) {
                                Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                    Text("No playlists yet. Tap 'New Playlist' to create one.", color = TextSecondary)
                                }
                            } else {
                                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    items(playlists, key = { it.id }) { pl ->
                                        Surface(
                                            color = CardElevated,
                                            shape = RoundedCornerShape(12.dp),
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .clickable { openedPlaylistId = pl.id }
                                        ) {
                                            Row(
                                                modifier = Modifier.padding(14.dp),
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                Box(
                                                    modifier = Modifier
                                                        .size(46.dp)
                                                        .clip(RoundedCornerShape(8.dp))
                                                        .background(AmoledBlack),
                                                    contentAlignment = Alignment.Center
                                                ) {
                                                    Icon(Icons.AutoMirrored.Filled.QueueMusic, contentDescription = null, tint = SpotifyGreen)
                                                }
                                                Spacer(modifier = Modifier.width(12.dp))
                                                Column(modifier = Modifier.weight(1f)) {
                                                    Text(pl.name, color = TextPrimary, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                                    Text("${pl.songUris.size} songs", color = TextSecondary, fontSize = 12.sp)
                                                }
                                                IconButton(onClick = {
                                                    val updated = playlists.filterNot { it.id == pl.id }
                                                    playlists = updated
                                                    StorageHelper.savePlaylists(context, updated)
                                                    showToast("Playlist deleted")
                                                }) {
                                                    Icon(Icons.Default.Delete, contentDescription = "Delete", tint = TextSecondary)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } else {
                        val activePlaylist = playlists.find { it.id == openedPlaylistId }
                        val baseSongs = when {
                            selectedTab == 1 -> allSongs.filter { favorites.contains(it.uriString) }
                            selectedTab == 2 && activePlaylist != null ->
                                activePlaylist.songUris.mapNotNull { u -> allSongs.find { it.uriString == u } }
                            else -> allSongs
                        }

                        val displayedSongs = remember(baseSongs, searchQuery, sortOption) {
                            val filtered = if (searchQuery.isBlank()) baseSongs else {
                                baseSongs.filter {
                                    it.title.contains(searchQuery, ignoreCase = true) ||
                                        it.artist.contains(searchQuery, ignoreCase = true) ||
                                        it.album.contains(searchQuery, ignoreCase = true)
                                }
                            }
                            when (sortOption) {
                                SortOption.TITLE_ASC -> filtered.sortedBy { it.title.lowercase() }
                                SortOption.TITLE_DESC -> filtered.sortedByDescending { it.title.lowercase() }
                                SortOption.DURATION_DESC -> filtered.sortedByDescending { it.durationMs }
                                SortOption.RECENT -> filtered.sortedByDescending { it.dateModified }
                            }
                        }

                        Column(modifier = Modifier.fillMaxSize().padding(horizontal = 16.dp)) {
                            if (selectedTab == 2 && activePlaylist != null) {
                                Row(
                                    modifier = Modifier.fillMaxWidth().padding(bottom = 6.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    IconButton(onClick = { openedPlaylistId = null }) {
                                        Icon(Icons.Default.ArrowBack, contentDescription = "Back", tint = TextPrimary)
                                    }
                                    Text(activePlaylist.name, color = TextPrimary, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                                }
                            }

                            Row(
                                modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Button(
                                    onClick = {
                                        if (displayedSongs.isNotEmpty()) {
                                            shuffleEnabled = true
                                            playSongList(displayedSongs.shuffled(), 0)
                                            showToast("Shuffle Play: On")
                                        }
                                    },
                                    colors = ButtonDefaults.buttonColors(containerColor = SpotifyGreen, contentColor = AmoledBlack),
                                    shape = RoundedCornerShape(50)
                                ) {
                                    Icon(Icons.Default.Shuffle, contentDescription = null, modifier = Modifier.size(18.dp))
                                    Spacer(modifier = Modifier.width(6.dp))
                                    Text("Shuffle Play (${displayedSongs.size})", fontWeight = FontWeight.Bold)
                                }

                                Box {
                                    OutlinedButton(
                                        onClick = { showSortMenu = true },
                                        shape = RoundedCornerShape(50),
                                        colors = ButtonDefaults.outlinedButtonColors(contentColor = TextPrimary)
                                    ) {
                                        Icon(Icons.AutoMirrored.Filled.Sort, contentDescription = null, modifier = Modifier.size(18.dp))
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text(sortOption.label, fontSize = 12.sp)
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
                            }

                            if (isSyncingFolder && displayedSongs.isEmpty()) {
                                Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        CircularProgressIndicator(color = SpotifyGreen)
                                        Spacer(modifier = Modifier.height(12.dp))
                                        Text("Indexing your music folder...", color = TextSecondary, fontSize = 13.sp)
                                    }
                                }
                            } else if (displayedSongs.isEmpty()) {
                                Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                    Text("No songs found.", color = TextSecondary)
                                }
                            } else {
                                val currentSongUri = displaySong?.uriString
                                LazyColumn(
                                    modifier = Modifier.fillMaxSize(),
                                    contentPadding = PaddingValues(bottom = 16.dp)
                                ) {
                                    itemsIndexed(
                                        items = displayedSongs,
                                        key = { _, s -> s.uriString },
                                        contentType = { _, _ -> "song_row" }
                                    ) { idx, song ->
                                        val isCurrent = song.uriString == currentSongUri
                                        val isFav = favorites.contains(song.uriString)

                                        SongRowItem(
                                            song = song,
                                            isCurrent = isCurrent,
                                            isFavorite = isFav,
                                            onPlay = { playSongList(displayedSongs, idx) },
                                            onToggleFavorite = {
                                                val wasFav = favorites.contains(song.uriString)
                                                favorites = StorageHelper.toggleFavorite(context, song.uriString)
                                                showToast(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                                            },
                                            onOpenMenu = { songForActionSheet = song }
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        AnimatedVisibility(
            visible = isPlayerExpanded && displaySong != null,
            enter = slideInVertically(initialOffsetY = { it }, animationSpec = tween(320)) + fadeIn(tween(220)),
            exit = slideOutVertically(targetOffsetY = { it }, animationSpec = tween(280)) + fadeOut(tween(180))
        ) {
            displaySong?.let { activeSong ->
                ExpandedSpotifyPlayerScreen(
                    song = activeSong,
                    isPlaying = displayIsPlaying,
                    positionMs = displayPosition,
                    durationMs = displayDuration,
                    shuffleEnabled = shuffleEnabled,
                    repeatMode = repeatMode,
                    isFavorite = favorites.contains(activeSong.uriString),
                    primaryColor = animatedVibrantPrimary,
                    secondaryColor = animatedVibrantSecondary,
                    activeDeviceName = activeRemoteDevice?.deviceName,
                    hasSleepTimer = sleepRemainingSec > 0 || sleepAfterSong,
                    onCollapse = { isPlayerExpanded = false },
                    onToggleFavorite = {
                        if (!activeSong.uriString.startsWith("remote://")) {
                            val wasFav = favorites.contains(activeSong.uriString)
                            favorites = StorageHelper.toggleFavorite(context, activeSong.uriString)
                            showToast(if (wasFav) "Removed from Favorites" else "Added to Favorites")
                        }
                    },
                    onToggleShuffle = {
                        shuffleEnabled = !shuffleEnabled
                        mediaController?.shuffleModeEnabled = shuffleEnabled
                        showToast(if (shuffleEnabled) "Shuffle: On" else "Shuffle: Off")
                    },
                    onSkipPrevious = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PREV")) }
                        } else {
                            mediaController?.seekToPrevious()
                        }
                    },
                    onTogglePlayPause = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_PLAY_PAUSE")) }
                        } else {
                            mediaController?.let { if (it.isPlaying) it.pause() else it.play() }
                        }
                    },
                    onSkipNext = {
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_NEXT")) }
                        } else {
                            mediaController?.seekToNext()
                        }
                    },
                    onCycleRepeat = {
                        val nextMode = when (repeatMode) {
                            PlaybackRepeatMode.OFF -> PlaybackRepeatMode.ALL
                            PlaybackRepeatMode.ALL -> PlaybackRepeatMode.ONE
                            else -> PlaybackRepeatMode.OFF
                        }
                        repeatMode = nextMode
                        mediaController?.repeatMode = when (nextMode) {
                            PlaybackRepeatMode.ONE -> Player.REPEAT_MODE_ONE
                            PlaybackRepeatMode.ALL -> Player.REPEAT_MODE_ALL
                            else -> Player.REPEAT_MODE_OFF
                        }
                        val msg = when (nextMode) {
                            PlaybackRepeatMode.ONE -> "Repeat: Current Song"
                            PlaybackRepeatMode.ALL -> "Repeat: All Songs"
                            else -> "Repeat: Off"
                        }
                        showToast(msg)
                    },
                    onSeekTo = { newPos ->
                        val target = lanSyncManager.activeTargetDevice
                        if (target != null) {
                            uiScope.launch { lanSyncManager.sendPacket(target, LanPacket(type = "CMD_SEEK", positionMs = newPos)) }
                        } else {
                            mediaController?.seekTo(newPos)
                        }
                    },
                    onOpenDevices = { showDevicesSheet = true },
                    onOpenSleepTimer = { showSleepDialog = true },
                    onOpenQueue = { showQueueSheet = true }
                )
            }
        }

        AnimatedVisibility(
            visible = toastMessage != null,
            enter = fadeIn(tween(150)),
            exit = fadeOut(tween(200)),
            modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 148.dp)
        ) {
            toastMessage?.let { msg ->
                Surface(color = Color(0xFF282828), shape = RoundedCornerShape(50), shadowElevation = 8.dp) {
                    Row(
                        modifier = Modifier.padding(horizontal = 18.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(modifier = Modifier.size(8.dp).clip(CircleShape).background(SpotifyGreen))
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(msg, color = TextPrimary, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
        }
    }

    // Single shared Track Options Bottom Sheet (keeps LazyColumn rows ultra-lightweight for smooth scrolling)
    songForActionSheet?.let { targetSong ->
        ModalBottomSheet(
            onDismissRequest = { songForActionSheet = null },
            containerColor = SurfaceDark
        ) {
            Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 8.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    AndroidAlbumArt(uriString = targetSong.uriString, sizeDp = 48)
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(targetSong.title, color = TextPrimary, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Text(targetSong.artist, color = TextSecondary, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }
                Spacer(modifier = Modifier.height(16.dp))
                TextButton(
                    onClick = {
                        songForActionSheet = null
                        val ctrl = mediaController
                        if (ctrl == null || playbackQueue.isEmpty()) {
                            playSongListLocal(listOf(targetSong), 0)
                        } else {
                            val insertIdx = (currentQueueIndex + 1).coerceAtMost(playbackQueue.size)
                            playbackQueue.add(insertIdx, targetSong)
                            ctrl.addMediaItem(insertIdx, targetSong.toMediaItem())
                        }
                        showToast("Playing Next: ${targetSong.title}")
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.QueuePlayNext, contentDescription = null, tint = SpotifyGreen)
                        Spacer(modifier = Modifier.width(14.dp))
                        Text("Play Next", color = TextPrimary, fontSize = 15.sp)
                    }
                }
                TextButton(
                    onClick = {
                        songForActionSheet = null
                        val ctrl = mediaController
                        if (ctrl == null || playbackQueue.isEmpty()) {
                            playSongListLocal(listOf(targetSong), 0)
                        } else {
                            playbackQueue.add(targetSong)
                            ctrl.addMediaItem(targetSong.toMediaItem())
                        }
                        showToast("Added to Queue")
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.AddToQueue, contentDescription = null, tint = TextPrimary)
                        Spacer(modifier = Modifier.width(14.dp))
                        Text("Add to Queue", color = TextPrimary, fontSize = 15.sp)
                    }
                }
                TextButton(
                    onClick = {
                        songForActionSheet = null
                        songForPlaylistDialog = targetSong
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.PlaylistAdd, contentDescription = null, tint = TextPrimary)
                        Spacer(modifier = Modifier.width(14.dp))
                        Text("Add to Playlist", color = TextPrimary, fontSize = 15.sp)
                    }
                }
                Spacer(modifier = Modifier.height(24.dp))
            }
        }
    }

    if (showQueueSheet) {
        ModalBottomSheet(
            onDismissRequest = { showQueueSheet = false },
            containerColor = SurfaceDark
        ) {
            Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)) {
                Text("Playing Queue (${playbackQueue.size})", color = TextPrimary, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                Spacer(modifier = Modifier.height(12.dp))
                LazyColumn(modifier = Modifier.heightIn(max = 420.dp)) {
                    itemsIndexed(playbackQueue) { idx, song ->
                        val isCurrent = idx == currentQueueIndex
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(8.dp))
                                .background(if (isCurrent) CardElevated else Color.Transparent)
                                .clickable {
                                    mediaController?.seekTo(idx, 0L)
                                    mediaController?.play()
                                }
                                .padding(8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            AndroidAlbumArt(uriString = song.uriString, sizeDp = 42)
                            Spacer(modifier = Modifier.width(10.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = song.title,
                                    color = if (isCurrent) SpotifyGreen else TextPrimary,
                                    fontWeight = if (isCurrent) FontWeight.Bold else FontWeight.Normal,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Text(song.artist, color = TextSecondary, fontSize = 12.sp, maxLines = 1)
                            }
                            if (idx > 0) {
                                IconButton(onClick = {
                                    val item = playbackQueue.removeAt(idx)
                                    playbackQueue.add(idx - 1, item)
                                    mediaController?.moveMediaItem(idx, idx - 1)
                                    currentQueueIndex = mediaController?.currentMediaItemIndex ?: currentQueueIndex
                                }) {
                                    Icon(Icons.Default.KeyboardArrowUp, contentDescription = "Up", tint = TextSecondary)
                                }
                            }
                            if (idx < playbackQueue.lastIndex) {
                                IconButton(onClick = {
                                    val item = playbackQueue.removeAt(idx)
                                    playbackQueue.add(idx + 1, item)
                                    mediaController?.moveMediaItem(idx, idx + 1)
                                    currentQueueIndex = mediaController?.currentMediaItemIndex ?: currentQueueIndex
                                }) {
                                    Icon(Icons.Default.KeyboardArrowDown, contentDescription = "Down", tint = TextSecondary)
                                }
                            }
                        }
                    }
                }
                Spacer(modifier = Modifier.height(24.dp))
            }
        }
    }

    if (showDevicesSheet) {
        ModalBottomSheet(
            onDismissRequest = { showDevicesSheet = false },
            containerColor = SurfaceDark
        ) {
            Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp)) {
                Text("Connect to a Device", color = TextPrimary, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                Text("Switch playback or sync playlists with Windows PC on Wi-Fi", color = TextSecondary, fontSize = 13.sp)
                Spacer(modifier = Modifier.height(16.dp))

                val isLocal = activeRemoteDevice == null
                Surface(
                    color = if (isLocal) CardElevated else Color.Transparent,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth().clickable {
                        switchPlaybackDevice(null)
                        showDevicesSheet = false
                    }
                ) {
                    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Smartphone, contentDescription = null, tint = if (isLocal) SpotifyGreen else TextPrimary)
                        Spacer(modifier = Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text("This Phone", color = if (isLocal) SpotifyGreen else TextPrimary, fontWeight = FontWeight.Bold)
                            Text(if (isLocal) "Active playback" else "Tap to switch here", color = TextSecondary, fontSize = 12.sp)
                        }
                        if (isLocal) Icon(Icons.AutoMirrored.Filled.VolumeUp, contentDescription = null, tint = SpotifyGreen)
                    }
                }

                Spacer(modifier = Modifier.height(8.dp))

                if (lanSyncManager.discoveredDevices.isEmpty()) {
                    Text(
                        text = "Open Music Player on your Windows PC on the same home Wi-Fi to connect automatically.",
                        color = TextSecondary,
                        fontSize = 13.sp,
                        modifier = Modifier.padding(vertical = 14.dp)
                    )
                } else {
                    lanSyncManager.discoveredDevices.forEach { peer ->
                        val isSelected = activeRemoteDevice?.deviceId == peer.deviceId
                        Surface(
                            color = if (isSelected) CardElevated else Color.Transparent,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 4.dp)
                                .clickable {
                                    switchPlaybackDevice(peer)
                                    showDevicesSheet = false
                                }
                        ) {
                            Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                                Icon(Icons.Default.Computer, contentDescription = null, tint = if (isSelected) SpotifyGreen else TextPrimary)
                                Spacer(modifier = Modifier.width(12.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(peer.deviceName, color = if (isSelected) SpotifyGreen else TextPrimary, fontWeight = FontWeight.Bold)
                                    Text(if (isSelected) "Playing on PC" else "Tap to hand off playback", color = TextSecondary, fontSize = 12.sp)
                                }
                                if (isSelected) Icon(Icons.AutoMirrored.Filled.VolumeUp, contentDescription = null, tint = SpotifyGreen)
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(12.dp))
                    OutlinedButton(
                        onClick = {
                            uiScope.launch {
                                val packet = buildPortableLibraryPacket("SYNC_LIBRARY")
                                for (peer in lanSyncManager.discoveredDevices.toList()) {
                                    val reply = lanSyncManager.sendPacket(peer, packet)
                                    if (reply != null) mergeIncomingLibrary(reply)
                                }
                                showToast("Playlists & Favorites synced")
                            }
                        },
                        shape = RoundedCornerShape(50),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.Sync, contentDescription = null, tint = SpotifyGreen)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Sync Playlists & Favorites Now", color = SpotifyGreen)
                    }
                }
                Spacer(modifier = Modifier.height(28.dp))
            }
        }
    }

    if (showSleepDialog) {
        AlertDialog(
            onDismissRequest = { showSleepDialog = false },
            containerColor = CardElevated,
            title = { Text("Sleep Timer", color = TextPrimary) },
            text = {
                Column {
                    listOf(15, 30, 45, 60).forEach { mins ->
                        TextButton(onClick = {
                            sleepAfterSong = false
                            sleepRemainingSec = mins * 60
                            showSleepDialog = false
                            showToast("Sleep Timer: $mins min")
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("$mins minutes", color = TextPrimary)
                        }
                    }
                    TextButton(onClick = {
                        sleepRemainingSec = 0
                        sleepAfterSong = true
                        showSleepDialog = false
                        showToast("Sleep Timer: End of track")
                    }, modifier = Modifier.fillMaxWidth()) {
                        Text("End of current track", color = SpotifyGreen)
                    }
                    if (sleepRemainingSec > 0 || sleepAfterSong) {
                        TextButton(onClick = {
                            sleepRemainingSec = 0
                            sleepAfterSong = false
                            showSleepDialog = false
                            showToast("Sleep Timer: Off")
                        }, modifier = Modifier.fillMaxWidth()) {
                            Text("Turn off timer", color = Color.Red)
                        }
                    }
                }
            },
            confirmButton = {}
        )
    }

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
                    singleLine = true,
                    shape = RoundedCornerShape(50)
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    if (newName.isNotBlank()) {
                        val updated = playlists + UserPlaylist(UUID.randomUUID().toString(), newName.trim(), emptyList())
                        playlists = updated
                        StorageHelper.savePlaylists(context, updated)
                        showCreatePlaylistDialog = false
                        showToast("Created '${newName.trim()}'")
                    }
                }) {
                    Text("Create", color = SpotifyGreen, fontWeight = FontWeight.Bold)
                }
            }
        )
    }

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
                            TextButton(onClick = {
                                val updated = playlists.map {
                                    if (it.id == pl.id && !it.songUris.contains(targetSong.uriString)) {
                                        it.copy(songUris = it.songUris + targetSong.uriString)
                                    } else it
                                }
                                playlists = updated
                                StorageHelper.savePlaylists(context, updated)
                                songForPlaylistDialog = null
                                showToast("Added to ${pl.name}")
                            }, modifier = Modifier.fillMaxWidth()) {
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
fun SongRowItem(
    song: Song,
    isCurrent: Boolean,
    isFavorite: Boolean,
    onPlay: () -> Unit,
    onToggleFavorite: () -> Unit,
    onOpenMenu: () -> Unit
) {
    val subtitleText = remember(song.artist, song.durationMs) {
        "${song.artist} • ${formatDuration(song.durationMs)}"
    }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(10.dp))
            .background(if (isCurrent) CardElevated else Color.Transparent)
            .clickable(onClick = onPlay)
            .padding(horizontal = 8.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        AndroidAlbumArt(uriString = song.uriString, sizeDp = 48)
        Spacer(modifier = Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = song.title,
                color = if (isCurrent) SpotifyGreen else TextPrimary,
                fontWeight = if (isCurrent) FontWeight.Bold else FontWeight.Medium,
                fontSize = 15.sp,
                maxLines = 1,
                modifier = if (isCurrent) Modifier.basicMarquee() else Modifier,
                overflow = TextOverflow.Ellipsis
            )
            Text(
                text = subtitleText,
                color = TextSecondary,
                fontSize = 12.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
        IconButton(onClick = onToggleFavorite) {
            Icon(
                imageVector = if (isFavorite) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                contentDescription = "Favorite",
                tint = if (isFavorite) SpotifyGreen else TextSecondary,
                modifier = Modifier.size(20.dp)
            )
        }
        IconButton(onClick = onOpenMenu) {
            Icon(Icons.Default.MoreVert, contentDescription = "More", tint = TextSecondary)
        }
    }
}

@Composable
fun RoundedPillSearchBar(
    query: String,
    onQueryChange: (String) -> Unit,
    onCloseSearch: () -> Unit
) {
    val focusRequester = remember { FocusRequester() }
    var isFocused by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        focusRequester.requestFocus()
    }

    OutlinedTextField(
        value = query,
        onValueChange = onQueryChange,
        placeholder = {
            Text(
                text = "Search songs, artists, or albums...",
                color = TextSecondary,
                fontSize = 14.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        },
        singleLine = true,
        shape = RoundedCornerShape(50),
        leadingIcon = {
            Icon(
                imageVector = Icons.Default.Search,
                contentDescription = "Search",
                tint = if (isFocused) SpotifyGreen else TextSecondary
            )
        },
        trailingIcon = {
            IconButton(onClick = {
                if (query.isNotEmpty()) onQueryChange("") else onCloseSearch()
            }) {
                Icon(Icons.Default.Close, contentDescription = "Close Search", tint = TextSecondary)
            }
        },
        modifier = Modifier
            .fillMaxWidth()
            .focusRequester(focusRequester)
            .onFocusChanged { isFocused = it.isFocused },
        colors = OutlinedTextFieldDefaults.colors(
            focusedContainerColor = SearchPillBg,
            unfocusedContainerColor = SearchPillBg,
            focusedBorderColor = SpotifyGreen,
            unfocusedBorderColor = Color(0xFF2A2A2A),
            focusedTextColor = TextPrimary,
            unfocusedTextColor = TextPrimary,
            cursorColor = SpotifyGreen
        )
    )
}

@Composable
fun ColorfulMiniPlayerBar(
    song: Song,
    isPlaying: Boolean,
    positionMs: Long,
    durationMs: Long,
    primaryColor: Color,
    secondaryColor: Color,
    remoteDeviceName: String?,
    onExpand: () -> Unit,
    onTogglePlayPause: () -> Unit,
    onSkipNext: () -> Unit
) {
    val progressFraction = if (durationMs > 0L) {
        (positionMs.toFloat() / durationMs.toFloat()).coerceIn(0f, 1f)
    } else 0f

    Surface(
        shape = RoundedCornerShape(14.dp),
        color = Color.Transparent,
        shadowElevation = 6.dp,
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 10.dp, vertical = 4.dp)
            .clickable { onExpand() }
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(
                    brush = Brush.horizontalGradient(
                        colors = listOf(
                            primaryColor.copy(alpha = 0.88f),
                            secondaryColor.copy(alpha = 0.94f)
                        )
                    )
                )
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 10.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                AndroidAlbumArt(uriString = song.uriString, sizeDp = 44)
                Spacer(modifier = Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = song.title,
                        color = TextPrimary,
                        fontWeight = FontWeight.Bold,
                        fontSize = 14.sp,
                        maxLines = 1,
                        modifier = Modifier.basicMarquee()
                    )
                    Text(
                        text = if (remoteDeviceName != null) "$remoteDeviceName • ${song.artist}" else "${song.artist} • ${song.album}",
                        color = TextPrimary.copy(alpha = 0.85f),
                        fontSize = 12.sp,
                        maxLines = 1,
                        modifier = Modifier.basicMarquee()
                    )
                }
                IconButton(onClick = onTogglePlayPause) {
                    Icon(
                        imageVector = if (isPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                        contentDescription = "Play Pause",
                        tint = TextPrimary,
                        modifier = Modifier.size(30.dp)
                    )
                }
                IconButton(onClick = onSkipNext) {
                    Icon(
                        imageVector = Icons.Default.SkipNext,
                        contentDescription = "Next",
                        tint = TextPrimary,
                        modifier = Modifier.size(28.dp)
                    )
                }
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(2.5.dp)
                    .background(Color.White.copy(alpha = 0.25f))
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth(progressFraction)
                        .fillMaxHeight()
                        .background(TextPrimary)
                )
            }
        }
    }
}

@Composable
fun ExpandedSpotifyPlayerScreen(
    song: Song,
    isPlaying: Boolean,
    positionMs: Long,
    durationMs: Long,
    shuffleEnabled: Boolean,
    repeatMode: Int,
    isFavorite: Boolean,
    primaryColor: Color,
    secondaryColor: Color,
    activeDeviceName: String?,
    hasSleepTimer: Boolean,
    onCollapse: () -> Unit,
    onToggleFavorite: () -> Unit,
    onToggleShuffle: () -> Unit,
    onSkipPrevious: () -> Unit,
    onTogglePlayPause: () -> Unit,
    onSkipNext: () -> Unit,
    onCycleRepeat: () -> Unit,
    onSeekTo: (Long) -> Unit,
    onOpenDevices: () -> Unit,
    onOpenSleepTimer: () -> Unit,
    onOpenQueue: () -> Unit
) {
    val scrollState = rememberScrollState()

    val infiniteTransition = rememberInfiniteTransition(label = "bgGlow")
    val drift by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(6500, easing = FastOutSlowInEasing), RepeatMode.Reverse),
        label = "drift"
    )
    val motionAlpha by animateFloatAsState(if (isPlaying) 1f else 0.45f, tween(500), label = "motionAlpha")

    Box(modifier = Modifier.fillMaxSize().background(AmoledBlack)) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height

            drawRect(
                brush = Brush.verticalGradient(
                    0.0f to primaryColor.copy(alpha = 0.92f),
                    0.38f to secondaryColor.copy(alpha = 0.85f),
                    0.75f to Color(0xFF0A0A0A),
                    1.0f to AmoledBlack
                )
            )

            val glowCenter = Offset(
                x = w * (0.35f + 0.30f * drift),
                y = h * (0.24f + 0.08f * (1f - drift))
            )
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(
                        primaryColor.copy(alpha = 0.65f * motionAlpha),
                        secondaryColor.copy(alpha = 0.25f * motionAlpha),
                        Color.Transparent
                    ),
                    center = glowCenter,
                    radius = w * 0.72f
                ),
                center = glowCenter,
                radius = w * 0.72f
            )
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .navigationBarsPadding()
                .verticalScroll(scrollState)
                .padding(horizontal = 24.dp, vertical = 12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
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

                Column(
                    modifier = Modifier.weight(1f).padding(horizontal = 8.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(
                        text = if (activeDeviceName != null) "PLAYING ON ${activeDeviceName.uppercase()}" else "PLAYING FROM FOLDER",
                        color = TextPrimary.copy(alpha = 0.85f),
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        letterSpacing = 1.3.sp
                    )
                    Text(
                        text = song.album,
                        color = TextPrimary,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        modifier = Modifier.basicMarquee()
                    )
                }

                IconButton(onClick = onOpenQueue) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.QueueMusic,
                        contentDescription = "Queue",
                        tint = TextPrimary
                    )
                }
            }

            Spacer(modifier = Modifier.height(22.dp))

            Box(
                modifier = Modifier.fillMaxWidth(),
                contentAlignment = Alignment.Center
            ) {
                AndroidAlbumArt(uriString = song.uriString, sizeDp = 310, large = true)
            }

            Spacer(modifier = Modifier.height(28.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = song.title,
                        color = TextPrimary,
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Bold,
                        maxLines = 1,
                        modifier = Modifier.basicMarquee()
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = song.artist,
                        color = TextPrimary.copy(alpha = 0.85f),
                        fontSize = 16.sp,
                        maxLines = 1,
                        modifier = Modifier.basicMarquee()
                    )
                }
                Spacer(modifier = Modifier.width(12.dp))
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

            val fraction = if (durationMs > 0L) (positionMs.toFloat() / durationMs).coerceIn(0f, 1f) else 0f
            AndroidSeekBar(progress = fraction) { newFrac ->
                if (durationMs > 0L) {
                    onSeekTo((newFrac * durationMs).toLong())
                }
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(formatDuration(positionMs), color = TextPrimary.copy(alpha = 0.8f), fontSize = 12.sp)
                Text(formatDuration(durationMs), color = TextPrimary.copy(alpha = 0.8f), fontSize = 12.sp)
            }

            Spacer(modifier = Modifier.height(14.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                IconButton(onClick = onToggleShuffle) {
                    Icon(
                        imageVector = Icons.Default.Shuffle,
                        contentDescription = "Shuffle",
                        tint = if (shuffleEnabled) SpotifyGreen else TextPrimary.copy(alpha = 0.85f),
                        modifier = Modifier.size(24.dp)
                    )
                }
                IconButton(onClick = onSkipPrevious, modifier = Modifier.size(48.dp)) {
                    Icon(
                        imageVector = Icons.Default.SkipPrevious,
                        contentDescription = "Previous",
                        tint = TextPrimary,
                        modifier = Modifier.size(38.dp)
                    )
                }
                IconButton(
                    onClick = onTogglePlayPause,
                    modifier = Modifier
                        .size(68.dp)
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
                IconButton(onClick = onSkipNext, modifier = Modifier.size(48.dp)) {
                    Icon(
                        imageVector = Icons.Default.SkipNext,
                        contentDescription = "Next",
                        tint = TextPrimary,
                        modifier = Modifier.size(38.dp)
                    )
                }
                IconButton(onClick = onCycleRepeat) {
                    val icon = if (repeatMode == PlaybackRepeatMode.ONE) Icons.Default.RepeatOne else Icons.Default.Repeat
                    val tint = if (repeatMode == PlaybackRepeatMode.OFF) TextPrimary.copy(alpha = 0.85f) else SpotifyGreen
                    Icon(
                        imageVector = icon,
                        contentDescription = "Repeat",
                        tint = tint,
                        modifier = Modifier.size(24.dp)
                    )
                }
            }

            Spacer(modifier = Modifier.height(14.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                TextButton(onClick = onOpenDevices) {
                    Icon(
                        imageVector = Icons.Default.Devices,
                        contentDescription = "Devices",
                        tint = if (activeDeviceName != null) SpotifyGreen else TextPrimary,
                        modifier = Modifier.size(20.dp)
                    )
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        text = activeDeviceName ?: "This Phone",
                        color = if (activeDeviceName != null) SpotifyGreen else TextPrimary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }

                IconButton(onClick = onOpenSleepTimer) {
                    Icon(
                        imageVector = Icons.Default.Bedtime,
                        contentDescription = "Sleep Timer",
                        tint = if (hasSleepTimer) SpotifyGreen else TextPrimary
                    )
                }
            }

            Spacer(modifier = Modifier.height(22.dp))

            Surface(
                color = Color(0xFF161616),
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Column(modifier = Modifier.padding(18.dp)) {
                    Text(
                        text = "Credits & Track Details",
                        color = TextPrimary,
                        fontSize = 17.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(modifier = Modifier.height(14.dp))

                    CreditDetailRow(
                        icon = Icons.Default.Mic,
                        role = "Artist / Singer",
                        value = song.artist
                    )
                    CreditDetailRow(
                        icon = Icons.Default.Album,
                        role = "Album",
                        value = song.album
                    )
                    if (song.composer.isNotBlank()) {
                        CreditDetailRow(
                            icon = Icons.Default.MusicNote,
                            role = "Composer",
                            value = song.composer
                        )
                    }
                    if (song.genre.isNotBlank()) {
                        CreditDetailRow(
                            icon = Icons.Default.Category,
                            role = "Genre",
                            value = song.genre
                        )
                    }
                    if (song.year.isNotBlank()) {
                        CreditDetailRow(
                            icon = Icons.Default.CalendarToday,
                            role = "Release Year",
                            value = song.year
                        )
                    }
                    CreditDetailRow(
                        icon = Icons.Default.AudioFile,
                        role = "Audio Info",
                        value = buildString {
                            append(formatDuration(song.durationMs))
                            if (song.bitrateKbps > 0) append(" • ${song.bitrateKbps} kbps")
                            if (song.fileName.isNotBlank()) append(" • ${song.fileName.substringAfterLast('.').uppercase()}")
                        }
                    )
                }
            }

            Spacer(modifier = Modifier.height(32.dp))
        }
    }
}

@Composable
fun CreditDetailRow(
    icon: ImageVector,
    role: String,
    value: String
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            modifier = Modifier
                .size(36.dp)
                .clip(CircleShape)
                .background(Color(0xFF242424)),
            contentAlignment = Alignment.Center
        ) {
            Icon(icon, contentDescription = null, tint = SpotifyGreen, modifier = Modifier.size(18.dp))
        }
        Spacer(modifier = Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = value,
                color = TextPrimary,
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
                modifier = Modifier.basicMarquee()
            )
            Text(
                text = role,
                color = TextSecondary,
                fontSize = 12.sp
            )
        }
    }
}

@Composable
fun AndroidSeekBar(
    progress: Float,
    onSeekFraction: (Float) -> Unit
) {
    var isDragging by remember { mutableStateOf(false) }
    var dragFraction by remember { mutableFloatStateOf(progress) }

    val displayFraction = if (isDragging) dragFraction else progress
    val trackHeight = if (isDragging) 5.dp else 3.dp
    val thumbSize = if (isDragging) 14.dp else 10.dp

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxWidth()
            .height(26.dp)
            .pointerInput(Unit) {
                detectTapGestures { offset ->
                    val widthPx = size.width.toFloat().coerceAtLeast(1f)
                    onSeekFraction((offset.x / widthPx).coerceIn(0f, 1f))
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
                    onDragCancel = { isDragging = false },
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
                .background(Color.White.copy(alpha = 0.28f))
        )
        Box(
            modifier = Modifier
                .width(totalWidth * displayFraction)
                .height(trackHeight)
                .clip(RoundedCornerShape(50))
                .background(if (isDragging) SpotifyGreen else TextPrimary)
        )
        val thumbOffset = (totalWidth * displayFraction - thumbSize / 2)
            .coerceIn(0.dp, (totalWidth - thumbSize).coerceAtLeast(0.dp))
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
fun AndroidAlbumArt(uriString: String, sizeDp: Int, large: Boolean = false) {
    val context = LocalContext.current
    var bitmap by remember(uriString, large) {
        mutableStateOf(StorageHelper.peekCachedAlbumArt(uriString, large))
    }

    LaunchedEffect(uriString, large) {
        if (bitmap == null && !uriString.startsWith("remote://")) {
            if (!large) delay(65L) // Skip disk/SAF work for items flung past at high speed
            bitmap = StorageHelper.loadAlbumArt(context, uriString, large = large)
        }
    }

    Box(
        modifier = Modifier
            .size(sizeDp.dp)
            .clip(RoundedCornerShape(if (large) 16.dp else 8.dp))
            .background(CardElevated),
        contentAlignment = Alignment.Center
    ) {
        if (bitmap != null) {
            Image(
                bitmap = bitmap!!,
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

echo "Upgraded Android Music Player ready!"
