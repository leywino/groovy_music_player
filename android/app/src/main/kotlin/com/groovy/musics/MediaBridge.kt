package com.leywin.groovy

import android.content.ContentUris
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/** Android MediaStore access and artwork extraction. */
class MediaBridge(private val activity: MainActivity) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "groovy/media"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "queryAudio" -> {
                val since = (call.argument<Number>("since") ?: 0).toLong()
                Thread {
                    try {
                        val rows = queryAudio(since)
                        activity.runOnUiThread { result.success(rows) }
                    } catch (e: Exception) {
                        activity.runOnUiThread { result.error("query_failed", e.message, null) }
                    }
                }.start()
            }
            "loadArtwork" -> {
                val uri = call.argument<String>("uri")
                val size = (call.argument<Number>("size") ?: 1024).toInt()
                Thread {
                    val bytes = if (uri == null) null else loadArtwork(uri, size)
                    activity.runOnUiThread { result.success(bytes) }
                }.start()
            }
            "loadFolderArtwork" -> {
                val folder = call.argument<String>("folder")
                val size = (call.argument<Number>("size") ?: 1024).toInt()
                Thread {
                    val bytes = if (folder.isNullOrBlank()) {
                        null
                    } else {
                        loadFolderArtwork(folder, size)
                    }
                    activity.runOnUiThread { result.success(bytes) }
                }.start()
            }
            "grantArtworkRead" -> {
                // SystemUI loads media-session artwork itself. FileProvider does
                // not grant private-cache access implicitly, so hand it a
                // read-only grant for the current notification artwork.
                val uri = call.argument<String>("uri")
                val granted = try {
                    if (uri != null) {
                        activity.grantUriPermission(
                            "com.android.systemui",
                            android.net.Uri.parse(uri),
                            Intent.FLAG_GRANT_READ_URI_PERMISSION,
                        )
                    }
                    uri != null
                } catch (_: Exception) {
                    false
                }
                result.success(granted)
            }
            "deleteMedia" -> {
                val uri = call.argument<String>("uri")
                try {
                    val deleted = if (uri != null) {
                        activity.contentResolver.delete(android.net.Uri.parse(uri), null, null) > 0
                    } else false
                    result.success(deleted)
                } catch (e: Exception) {
                    result.error("delete_failed", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun queryAudio(since: Long): List<Map<String, Any?>> {
        val projection = mutableListOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.GENRE,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.ALBUM_ID,
        )
        // Bitrate and sample rate are only guaranteed as MediaStore columns
        // from Android 11 and 12 respectively.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            projection.add(MediaStore.Audio.Media.BITRATE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            projection.add(MediaStore.Audio.Media.SAMPLERATE)
        }
        // Android 10 added scoped-storage relative paths.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            projection.add(MediaStore.Audio.Media.RELATIVE_PATH)
        }
        val selection = if (since > 0) {
            "IS_MUSIC != 0 AND DATE_MODIFIED > ?"
        } else {
            "IS_MUSIC != 0"
        }
        val args = if (since > 0) arrayOf(since.toString()) else null

        val out = ArrayList<Map<String, Any?>>()
        activity.contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection.toTypedArray(),
            selection,
            args,
            "${MediaStore.Audio.Media.DATE_ADDED} ASC",
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumArtistCol = cursor.getColumnIndex(MediaStore.Audio.Media.ALBUM_ARTIST)
            val genreCol = cursor.getColumnIndex(MediaStore.Audio.Media.GENRE)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val trackCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
            val yearCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
            val addedCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val modifiedCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val bitrateCol = cursor.getColumnIndex(MediaStore.Audio.Media.BITRATE)
            val sampleRateCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                cursor.getColumnIndex(MediaStore.Audio.Media.SAMPLERATE)
            } else -1
            val relativeCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                cursor.getColumnIndex(MediaStore.Audio.Media.RELATIVE_PATH)
            } else -1

            fun stringAt(index: Int): String? =
                if (index >= 0 && !cursor.isNull(index)) cursor.getString(index) else null

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val contentUri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id
                ).toString()
                val mime = cursor.getString(mimeCol)
                val relative = if (relativeCol >= 0) cursor.getString(relativeCol) else null
                val data = cursor.getString(dataCol)
                val folder = when {
                    !relative.isNullOrBlank() -> relative.trimEnd('/')
                    data != null -> data.substringBeforeLast('/', "")
                    else -> ""
                }
                out.add(
                    mapOf(
                        "uri" to contentUri,
                        "mediaStoreId" to id,
                        "filePath" to data,
                        "title" to cursor.getString(titleCol),
                        "artist" to cursor.getString(artistCol),
                        "album" to cursor.getString(albumCol),
                        "albumArtist" to stringAt(albumArtistCol),
                        "genre" to stringAt(genreCol),
                        "durationMs" to cursor.getLong(durationCol),
                        "trackNumber" to cursor.getInt(trackCol),
                        "year" to cursor.getInt(yearCol),
                        "dateAdded" to cursor.getLong(addedCol) * 1000L,
                        "dateModified" to cursor.getLong(modifiedCol) * 1000L,
                        "sizeBytes" to cursor.getLong(sizeCol),
                        "displayName" to cursor.getString(nameCol),
                        "mimeType" to mime,
                        "format" to (mime?.substringAfterLast('/') ?: ""),
                        "folderPath" to folder,
                        "albumId" to cursor.getLong(albumIdCol),
                        "bitrate" to if (bitrateCol >= 0 && !cursor.isNull(bitrateCol)) {
                            cursor.getInt(bitrateCol)
                        } else 0,
                        "sampleRate" to if (sampleRateCol >= 0 && !cursor.isNull(sampleRateCol)) {
                            cursor.getInt(sampleRateCol)
                        } else 0,
                    )
                )
            }
        }
        return out
    }

    /**
     * Looks for conventional folder artwork (`cover.jpg`, `folder.jpg`, ...)
     * next to the audio file. MediaStore only exposes this through the images
     * collection on scoped storage, so match the directory instead of guessing
     * a filesystem path.
     */
    private fun loadFolderArtwork(folder: String, requestedSize: Int): ByteArray? {
        val normalized = folder.trimEnd('/')
        if (normalized.isEmpty()) return null
        val preferred = listOf("cover", "folder", "albumart", "front", "album", "artwork")
        val projection = mutableListOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
        )
        val relativeColumn: String? =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                MediaStore.Images.Media.RELATIVE_PATH
            } else {
                null
            }
        if (relativeColumn != null) projection.add(relativeColumn)
        val selection: String
        val args: Array<String>
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            selection = "${MediaStore.Images.Media.RELATIVE_PATH} LIKE ?"
            args = arrayOf("$normalized/%")
        } else {
            @Suppress("DEPRECATION")
            selection = "${MediaStore.Images.Media.DATA} LIKE ?"
            args = arrayOf("$normalized/%")
        }
        var bestId: Long? = null
        var bestScore = Int.MAX_VALUE
        try {
            activity.contentResolver.query(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                projection.toTypedArray(),
                selection,
                args,
                null,
            )?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
                val nameCol = cursor.getColumnIndexOrThrow(
                    MediaStore.Images.Media.DISPLAY_NAME
                )
                while (cursor.moveToNext()) {
                    val name = cursor.getString(nameCol) ?: continue
                    val stem = name.substringBeforeLast('.').trim().lowercase()
                    val score = preferred.indexOf(stem)
                    if (score >= 0 && score < bestScore) {
                        bestScore = score
                        bestId = cursor.getLong(idCol)
                    }
                }
            }
        } catch (_: Exception) {
            return null
        }
        val id = bestId ?: return null
        val uri = ContentUris.withAppendedId(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            id,
        )
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                activity.contentResolver.loadThumbnail(
                    uri,
                    Size(requestedSize, requestedSize),
                    null,
                ).toJpeg()
            } else {
                activity.contentResolver.openInputStream(uri)?.use { stream ->
                    BitmapFactory.decodeStream(stream)?.toJpeg()
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun loadArtwork(uriString: String, requestedSize: Int): ByteArray? {
        val uri = android.net.Uri.parse(uriString)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val bitmap = activity.contentResolver.loadThumbnail(
                    uri, Size(requestedSize, requestedSize), null
                )
                return bitmap.toJpeg()
            }
        } catch (_: Exception) {
            // fall through to MediaMetadataRetriever
        }
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(activity, uri)
            val embedded = retriever.embeddedPicture ?: return null
            embedded
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun Bitmap.toJpeg(): ByteArray {
        val stream = ByteArrayOutputStream()
        val scaled = if (width > 1024 || height > 1024) {
            val ratio = 1024f / maxOf(width, height)
            Bitmap.createScaledBitmap(this, (width * ratio).toInt(), (height * ratio).toInt(), true)
        } else this
        scaled.compress(Bitmap.CompressFormat.JPEG, 88, stream)
        return stream.toByteArray()
    }
}
