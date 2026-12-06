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
        versionCode = 1
        versionName = "1.0"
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
    implementation("androidx.media3:media3-exoplayer:1.5.1")
    implementation("androidx.media3:media3-session:1.5.1")
    implementation("androidx.media3:media3-common:1.5.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("com.google.code.gson:gson:2.11.0")
}
EOF

cat << 'EOF' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">AMOLED Player</string>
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
    val lastModified: Long
)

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
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/StorageHelper.kt
package com.amoled.musicplayer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.util.LruCache
import androidx.documentfile.provider.DocumentFile
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

object StorageHelper {
    private const val PREFS_NAME = "amoled_music_prefs"
    private const val KEY_FOLDER_URI = "selected_folder_uri"
    private const val KEY_FAVORITES = "favorite_uris"
    private const val KEY_PLAYLISTS = "user_playlists"

    private val gson = Gson()
    private val artCache = object : LruCache<String, Bitmap>(40) {}

    private val audioExtensions = setOf("mp3", "m4a", "aac", "flac", "wav", "ogg", "opus")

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

    // Reads ONLY direct audio files inside the chosen folder (ignores subfolders and rest of device)
    suspend fun loadSongsFromFolder(context: Context, folderUri: Uri): List<Song> = withContext(Dispatchers.IO) {
        val rootDoc = DocumentFile.fromTreeUri(context, folderUri) ?: return@withContext emptyList()
        val files = rootDoc.listFiles()
        val songs = mutableListOf<Song>()

        for (doc in files) {
            if (!doc.isFile) continue // Strictly skip subfolders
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
                    lastModified = doc.lastModified()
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
}
EOF

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/PlaybackService.kt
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
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .setUsage(C.USAGE_MEDIA)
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

cat << 'EOF' > app/src/main/java/com/amoled/musicplayer/MainActivity.kt
package com.amoled.musicplayer

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.graphics.Bitmap
import android.media.audiofx.AudioEffect
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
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
    val scope = rememberCoroutineScope()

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
    var isPlaying by remember { mutableStateOf(false) }
    var shuffleEnabled by remember { mutableStateOf(false) }
    var repeatMode by remember { mutableIntStateOf(Player.REPEAT_MODE_ALL) }
    var currentPosition by remember { mutableLongStateOf(0L) }
    var totalDuration by remember { mutableLongStateOf(0L) }

    var showFullPlayer by remember { mutableStateOf(false) }
    var showSleepDialog by remember { mutableStateOf(false) }
    var sleepRemainingSec by remember { mutableIntStateOf(0) }
    var sleepAfterSong by remember { mutableStateOf(false) }

    var songForPlaylistDialog by remember { mutableStateOf<Song?>(null) }
    var showCreatePlaylistDialog by remember { mutableStateOf(false) }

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
                currentMediaUri = mc.currentMediaItem?.mediaId
                isPlaying = mc.isPlaying
                shuffleEnabled = mc.shuffleModeEnabled

                mc.addListener(object : Player.Listener {
                    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                        currentMediaUri = mediaItem?.mediaId
                        if (sleepAfterSong && reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO) {
                            mc.pause()
                            sleepAfterSong = false
                        }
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

    // Progress + Sleep Timer ticker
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
                    Toast.makeText(context, "Sleep timer paused playback", Toast.LENGTH_SHORT).show()
                }
            } else {
                delay(400L)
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

    fun playQueue(queue: List<Song>, startIndex: Int) {
        val mc = controller ?: return
        if (queue.isEmpty()) return
        val items = queue.map { song ->
            MediaItem.Builder()
                .setMediaId(song.uriString)
                .setUri(Uri.parse(song.uriString))
                .setMediaMetadata(
                    MediaMetadata.Builder()
                        .setTitle(song.title)
                        .setArtist(song.artist)
                        .build()
                )
                .build()
        }
        mc.setMediaItems(items, startIndex, 0L)
        mc.prepare()
        mc.play()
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

    val currentSong = remember(allSongs, currentMediaUri) {
        allSongs.find { it.uriString == currentMediaUri }
    }

    if (folderUri == null) {
        // First-launch strict folder selection screen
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
        return
    }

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
                                    text = "${allSongs.size} tracks in folder",
                                    color = SpotifyGreen,
                                    fontSize = 12.sp
                                )
                            }
                        }
                    },
                    actions = {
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
                if (currentSong != null) {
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
                                AlbumArtBox(uriString = currentSong.uriString, sizeDp = 44)
                                Spacer(modifier = Modifier.width(12.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = currentSong.title,
                                        color = TextPrimary,
                                        fontWeight = FontWeight.SemiBold,
                                        fontSize = 14.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                    Text(
                                        text = currentSong.artist,
                                        color = TextSecondary,
                                        fontSize = 12.sp,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                }
                                IconButton(onClick = {
                                    favorites = StorageHelper.toggleFavorite(context, currentSong.uriString)
                                }) {
                                    val isFav = favorites.contains(currentSong.uriString)
                                    Icon(
                                        imageVector = if (isFav) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                                        contentDescription = "Favorite",
                                        tint = if (isFav) SpotifyGreen else TextSecondary
                                    )
                                }
                                IconButton(onClick = {
                                    controller?.let { if (it.isPlaying) it.pause() else it.play() }
                                }) {
                                    Icon(
                                        imageVector = if (isPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                                        contentDescription = "Play Pause",
                                        tint = TextPrimary,
                                        modifier = Modifier.size(30.dp)
                                    )
                                }
                            }
                            val progress = if (totalDuration > 0L) (currentPosition.toFloat() / totalDuration).coerceIn(0f, 1f) else 0f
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
                        currentUri = currentMediaUri,
                        favorites = favorites,
                        onSongClick = { index -> playQueue(sortedAndFilteredSongs, index) },
                        onShufflePlay = {
                            if (sortedAndFilteredSongs.isNotEmpty()) {
                                controller?.shuffleModeEnabled = true
                                playQueue(sortedAndFilteredSongs.shuffled(), 0)
                            }
                        },
                        onToggleFavorite = { uri -> favorites = StorageHelper.toggleFavorite(context, uri) },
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
                                    }) {
                                        Icon(Icons.Default.Delete, contentDescription = "Delete Playlist", tint = TextSecondary)
                                    }
                                }
                                SongListView(
                                    songs = playlistSongs,
                                    currentUri = currentMediaUri,
                                    favorites = favorites,
                                    onSongClick = { idx -> playQueue(playlistSongs, idx) },
                                    onShufflePlay = {
                                        if (playlistSongs.isNotEmpty()) playQueue(playlistSongs.shuffled(), 0)
                                    },
                                    onToggleFavorite = { uri -> favorites = StorageHelper.toggleFavorite(context, uri) },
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
                                currentUri = currentMediaUri,
                                favorites = favorites,
                                onSongClick = { idx -> playQueue(favSongs, idx) },
                                onShufflePlay = { playQueue(favSongs.shuffled(), 0) },
                                onToggleFavorite = { uri -> favorites = StorageHelper.toggleFavorite(context, uri) },
                                onAddToPlaylist = { song -> songForPlaylistDialog = song }
                            )
                        }
                    }
                }
            }
        }
    }

    // Full-Screen Now Playing Sheet
    if (showFullPlayer && currentSong != null) {
        ModalBottomSheet(
            onDismissRequest = { showFullPlayer = false },
            containerColor = SurfaceDark,
            dragHandle = { BottomSheetDefaults.DragHandle(color = TextSecondary) }
        ) {
            FullNowPlayingSheet(
                song = currentSong,
                isPlaying = isPlaying,
                shuffleEnabled = shuffleEnabled,
                repeatMode = repeatMode,
                currentPosition = currentPosition,
                totalDuration = totalDuration,
                isFavorite = favorites.contains(currentSong.uriString),
                sleepRemainingSec = sleepRemainingSec,
                sleepAfterSong = sleepAfterSong,
                onSeek = { pos -> controller?.seekTo(pos) },
                onPlayPause = { controller?.let { if (it.isPlaying) it.pause() else it.play() } },
                onNext = { controller?.seekToNextMediaItem() },
                onPrevious = { controller?.seekToPreviousMediaItem() },
                onToggleShuffle = { controller?.let { it.shuffleModeEnabled = !it.shuffleModeEnabled } },
                onCycleRepeat = {
                    controller?.let { mc ->
                        mc.repeatMode = when (mc.repeatMode) {
                            Player.REPEAT_MODE_OFF -> Player.REPEAT_MODE_ALL
                            Player.REPEAT_MODE_ALL -> Player.REPEAT_MODE_ONE
                            else -> Player.REPEAT_MODE_OFF
                        }
                    }
                },
                onToggleFavorite = { favorites = StorageHelper.toggleFavorite(context, currentSong.uriString) },
                onOpenSleepTimer = { showSleepDialog = true },
                onOpenEqualizer = {
                    try {
                        val eqIntent = Intent(AudioEffect.ACTION_DISPLAY_AUDIO_EFFECT_CONTROL_PANEL).apply {
                            putExtra(AudioEffect.EXTRA_PACKAGE_NAME, context.packageName)
                            putExtra(AudioEffect.EXTRA_CONTENT_TYPE, AudioEffect.CONTENT_TYPE_MUSIC)
                        }
                        context.startActivity(eqIntent)
                    } catch (_: Exception) {
                        Toast.makeText(context, "System Equalizer not available on this device", Toast.LENGTH_SHORT).show()
                    }
                }
            )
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
                                Toast.makeText(context, "Sleep timer set for $mins min", Toast.LENGTH_SHORT).show()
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
                            Toast.makeText(context, "Will pause after current song", Toast.LENGTH_SHORT).show()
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
                                    Toast.makeText(context, "Added to ${pl.name}", Toast.LENGTH_SHORT).show()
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
fun SongListView(
    songs: List<Song>,
    currentUri: String?,
    favorites: Set<String>,
    onSongClick: (Int) -> Unit,
    onShufflePlay: () -> Unit,
    onToggleFavorite: (String) -> Unit,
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
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable { onSongClick(index) }
                    .padding(horizontal = 16.dp, vertical = 10.dp),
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
                IconButton(onClick = { onAddToPlaylist(song) }) {
                    Icon(
                        imageVector = Icons.Default.PlaylistAdd,
                        contentDescription = "Add to Playlist",
                        tint = TextSecondary,
                        modifier = Modifier.size(22.dp)
                    )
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
fun FullNowPlayingSheet(
    song: Song,
    isPlaying: Boolean,
    shuffleEnabled: Boolean,
    repeatMode: Int,
    currentPosition: Long,
    totalDuration: Long,
    isFavorite: Boolean,
    sleepRemainingSec: Int,
    sleepAfterSong: Boolean,
    onSeek: (Long) -> Unit,
    onPlayPause: () -> Unit,
    onNext: () -> Unit,
    onPrevious: () -> Unit,
    onToggleShuffle: () -> Unit,
    onCycleRepeat: () -> Unit,
    onToggleFavorite: () -> Unit,
    onOpenSleepTimer: () -> Unit,
    onOpenEqualizer: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 24.dp, vertical = 12.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        AlbumArtBox(uriString = song.uriString, sizeDp = 260)
        Spacer(modifier = Modifier.height(24.dp))

        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = song.title,
                    color = TextPrimary,
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Text(
                    text = song.artist,
                    color = TextSecondary,
                    fontSize = 14.sp,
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

        Spacer(modifier = Modifier.height(16.dp))

        val maxVal = totalDuration.takeIf { it > 0L }?.toFloat() ?: 1f
        Slider(
            value = currentPosition.toFloat().coerceIn(0f, maxVal),
            onValueChange = { onSeek(it.toLong()) },
            valueRange = 0f..maxVal,
            colors = SliderDefaults.colors(
                thumbColor = TextPrimary,
                activeTrackColor = SpotifyGreen,
                inactiveTrackColor = CardElevated
            )
        )
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(formatDuration(currentPosition), color = TextSecondary, fontSize = 12.sp)
            Text(formatDuration(totalDuration), color = TextSecondary, fontSize = 12.sp)
        }

        Spacer(modifier = Modifier.height(16.dp))

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onToggleShuffle) {
                Icon(
                    Icons.Default.Shuffle,
                    contentDescription = "Shuffle",
                    tint = if (shuffleEnabled) SpotifyGreen else TextSecondary
                )
            }
            IconButton(onClick = onPrevious, modifier = Modifier.size(48.dp)) {
                Icon(Icons.Default.SkipPrevious, contentDescription = "Previous", tint = TextPrimary, modifier = Modifier.size(36.dp))
            }
            IconButton(
                onClick = onPlayPause,
                modifier = Modifier
                    .size(68.dp)
                    .clip(CircleShape)
                    .background(SpotifyGreen)
            ) {
                Icon(
                    imageVector = if (isPlaying) Icons.Default.Pause else Icons.Default.PlayArrow,
                    contentDescription = "Play Pause",
                    tint = AmoledBlack,
                    modifier = Modifier.size(38.dp)
                )
            }
            IconButton(onClick = onNext, modifier = Modifier.size(48.dp)) {
                Icon(Icons.Default.SkipNext, contentDescription = "Next", tint = TextPrimary, modifier = Modifier.size(36.dp))
            }
            IconButton(onClick = onCycleRepeat) {
                val icon = if (repeatMode == Player.REPEAT_MODE_ONE) Icons.Default.RepeatOne else Icons.Default.Repeat
                val tint = if (repeatMode == Player.REPEAT_MODE_OFF) TextSecondary else SpotifyGreen
                Icon(icon, contentDescription = "Repeat", tint = tint)
            }
        }

        Spacer(modifier = Modifier.height(20.dp))

        // Extras Row: Sleep Timer + System Equalizer
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly
        ) {
            TextButton(onClick = onOpenSleepTimer) {
                Icon(
                    Icons.Default.Bedtime,
                    contentDescription = "Sleep Timer",
                    tint = if (sleepRemainingSec > 0 || sleepAfterSong) SpotifyGreen else TextSecondary
                )
                Spacer(modifier = Modifier.width(6.dp))
                val label = when {
                    sleepAfterSong -> "End of Song"
                    sleepRemainingSec > 0 -> "${sleepRemainingSec / 60}m ${sleepRemainingSec % 60}s"
                    else -> "Sleep Timer"
                }
                Text(label, color = if (sleepRemainingSec > 0 || sleepAfterSong) SpotifyGreen else TextSecondary)
            }

            TextButton(onClick = onOpenEqualizer) {
                Icon(Icons.Default.GraphicEq, contentDescription = "Equalizer", tint = TextSecondary)
                Spacer(modifier = Modifier.width(6.dp))
                Text("Equalizer", color = TextSecondary)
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
        bitmap = StorageHelper.loadAlbumArt(context, uriString)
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
