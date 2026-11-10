package com.example.shift_logger;

import android.content.ContentResolver;
import android.content.ContentUris;
import android.content.ContentValues;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.provider.MediaStore;
import android.util.Log;

import androidx.annotation.NonNull;

import java.io.OutputStream;
import java.nio.charset.StandardCharsets;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {

    private static final String CHANNEL = "shiftlog/backup";
    private static final String TAG = "ShiftLog";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if ("saveToDocuments".equals(call.method)) {
                        String fileName = call.argument("fileName");
                        String content = call.argument("content");
                        if (fileName == null || content == null) {
                            result.error("BAD_ARGS", "fileName and content are required", null);
                        } else {
                            result.success(saveToDocuments(fileName, content));
                        }
                    } else {
                        result.notImplemented();
                    }
                });
    }

    /**
     * Writes content to Documents/ShiftLog/fileName through MediaStore.
     * No storage permission is needed on Android 10+ (API 29).
     * If this install already created the file, it is overwritten.
     */
    private boolean saveToDocuments(String fileName, String content) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            Log.e(TAG, "Backup skipped: Android too old (SDK " + Build.VERSION.SDK_INT + ")");
            return false;
        }
        try {
            ContentResolver resolver = getApplicationContext().getContentResolver();
            Uri collection = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY);
            String relativePath = "Documents/ShiftLog/";

            Uri uri = null;
            try (Cursor cursor = resolver.query(
                    collection,
                    new String[]{MediaStore.MediaColumns._ID},
                    MediaStore.MediaColumns.DISPLAY_NAME + "=? AND "
                            + MediaStore.MediaColumns.RELATIVE_PATH + "=?",
                    new String[]{fileName, relativePath},
                    null)) {
                if (cursor != null && cursor.moveToFirst()) {
                    uri = ContentUris.withAppendedId(collection, cursor.getLong(0));
                }
            }

            if (uri == null) {
                ContentValues values = new ContentValues();
                values.put(MediaStore.MediaColumns.DISPLAY_NAME, fileName);
                values.put(MediaStore.MediaColumns.MIME_TYPE, "application/json");
                values.put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath);
                uri = resolver.insert(collection, values);
            }
            if (uri == null) {
                Log.e(TAG, "Backup failed: MediaStore insert returned null");
                return false;
            }

            // "wt" = write + truncate, so a shorter file never leaves old bytes behind
            try (OutputStream out = resolver.openOutputStream(uri, "wt")) {
                if (out == null) {
                    Log.e(TAG, "Backup failed: could not open output stream");
                    return false;
                }
                out.write(content.getBytes(StandardCharsets.UTF_8));
            }
            return true;
        } catch (Exception e) {
            Log.e(TAG, "saveToDocuments failed", e);
            return false;
        }
    }
}