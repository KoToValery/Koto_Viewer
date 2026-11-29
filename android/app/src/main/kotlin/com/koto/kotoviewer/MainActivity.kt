package com.koto.kotoviewer

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.provider.DocumentsContract
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors


class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.koto.kotoviewer/intent"
    private val SHARE_CHANNEL = "com.koto.kotoviewer/share"
    private val SAF_CHANNEL = "koto/saf"
    private val DWG_CONVERTER_CHANNEL = "com.koto.kotoviewer/dwg_converter"
    private val DIRECTORY_PICKER_REQUEST = 2001
    private var initialFilePath: String? = null
    private var methodChannel: MethodChannel? = null
    private var shareMethodChannel: MethodChannel? = null
    private var safMethodChannel: MethodChannel? = null
    private var dwgConverterChannel: MethodChannel? = null
    /** Holds the pending Dart result for a native directory-picker request. */
    private var directoryPickerResult: MethodChannel.Result? = null
    /** Background thread pool for SAF operations to prevent blocking the UI thread. */
    private val safBackgroundExecutor = Executors.newFixedThreadPool(2)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent, isInitial = true)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent, isInitial = false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Original intent channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialFilePath" || call.method == "getInitialPdfPath") {
                result.success(initialFilePath)
                initialFilePath = null
            } else {
                result.notImplemented()
            }
        }

        // Isolated DWG converter channel
        dwgConverterChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DWG_CONVERTER_CHANNEL)
        dwgConverterChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "writeDwg" -> {
                    val input = call.argument<ByteArray>("dxfBytes")
                    val jobId = call.argument<String>("jobId")
                    if (input == null || input.isEmpty() || input.size > 256 * 1024 * 1024 || jobId == null) {
                        result.error("INVALID_ARGUMENT", "Valid dxfBytes and jobId required", null)
                    } else try { AndroidDwgReaderClient(this).write(input, jobId, result) }
                    catch (error: Exception) { result.error("DWG_WRITE_FAILED", error.message, null) }
                }
                "cancelDwgExport" -> {
                    call.argument<String>("jobId")?.let { AndroidDwgReaderClient.cancelExport(it) }
                    result.success(null)
                }
                "readDwg" -> {
                    val input = call.argument<String>("inputPath")
                    if (input == null) result.error("INVALID_ARGUMENT", "inputPath required", null)
                    else try { AndroidDwgReaderClient(this).read(input, result) }
                    catch (error: Exception) { result.error("DWG_READ_FAILED", error.message, null) }
                }
                "convertDwg" -> {
                    val inputPath = call.argument<String>("inputPath")
                    val outputPath = call.argument<String>("outputPath")
                    val backend = call.argument<String>("backend") ?: "acadrust"
                    if (inputPath != null && outputPath != null && backend == "acadrust") {
                        convertDwgInIsolatedService(inputPath, outputPath, backend, result)
                    } else {
                        result.error("INVALID_ARGUMENT", "inputPath and outputPath required", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        
        // Share channel
        shareMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHARE_CHANNEL)
        shareMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "shareViaEmail" -> {
                    val filePath = call.argument<String>("filePath")
                    val subject = call.argument<String>("subject")
                    if (filePath != null) {
                        val success = shareViaEmail(filePath, subject)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "File path is required", null)
                    }
                }
                "shareViaMessaging" -> {
                    val filePath = call.argument<String>("filePath")
                    val text = call.argument<String>("text")
                    if (filePath != null) {
                        val success = shareViaMessaging(filePath, text)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "File path is required", null)
                    }
                }
                "shareViaCloud" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath != null) {
                        val success = shareViaCloud(filePath)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "File path is required", null)
                    }
                }
                "isAppInstalled" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName != null) {
                        try {
                            val installed = isAppInstalled(packageName)
                            result.success(installed)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // SAF channel — lists files in an Android folder without extra permissions
        safMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SAF_CHANNEL)
        safMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "listFilesInFolder" -> {
                    val uriString = call.argument<String>("uri")
                    if (uriString == null) {
                        result.error("INVALID_ARGUMENT", "uri is required", null)
                        return@setMethodCallHandler
                    }
                    val recursive = call.argument<Boolean>("recursive") ?: false
                    safBackgroundExecutor.execute {
                        try {
                            val files = listFilesInSafFolder(uriString, recursive = recursive)
                            runOnUiThread {
                                result.success(files)
                            }
                        } catch (e: Exception) {
                            android.util.Log.e("SAFChannel", "listFilesInFolder error", e)
                            runOnUiThread {
                                result.error("SAF_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "resolveContentUri" -> {
                    val uriString = call.argument<String>("uri")
                    if (uriString == null) {
                        result.error("INVALID_ARGUMENT", "uri is required", null)
                        return@setMethodCallHandler
                    }
                    safBackgroundExecutor.execute {
                        try {
                            val resolved = resolveUriToFilePath(Uri.parse(uriString))
                            runOnUiThread {
                                result.success(resolved)
                            }
                        } catch (e: Exception) {
                            android.util.Log.e("SAFChannel", "resolveContentUri error", e)
                            runOnUiThread {
                                result.error("SAF_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "getFolderDisplayName" -> {
                    val uriString = call.argument<String>("uri")
                    if (uriString == null) {
                        result.error("INVALID_ARGUMENT", "uri is required", null)
                        return@setMethodCallHandler
                    }
                    safBackgroundExecutor.execute {
                        val displayName = resolveFolderDisplayName(uriString)
                        runOnUiThread {
                            result.success(displayName)
                        }
                    }
                }
                "getFolderDisplayNames" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    safBackgroundExecutor.execute {
                        val resultMap = mutableMapOf<String, String>()
                        for (uriStr in uris) {
                            val displayName = resolveFolderDisplayName(uriStr)
                            if (displayName != null && displayName.isNotBlank()) {
                                resultMap[uriStr] = displayName
                            }
                        }
                        runOnUiThread {
                            result.success(resultMap)
                        }
                    }
                }
                "pickDirectory" -> {
                    // Launch ACTION_OPEN_DOCUMENT_TREE directly so we always get
                    // the raw SAF tree URI — bypassing file_picker's internal
                    // getFullPathFromTreeUri() which returns "/" for cloud providers.
                    if (directoryPickerResult != null) {
                        result.error("ALREADY_ACTIVE", "A directory picker is already open", null)
                        return@setMethodCallHandler
                    }
                    directoryPickerResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, DIRECTORY_PICKER_REQUEST)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == DIRECTORY_PICKER_REQUEST) {
            val pending = directoryPickerResult
            directoryPickerResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri = data.data!!
                // Take persistable permission so the access survives app restarts
                try {
                    contentResolver.takePersistableUriPermission(
                        uri, Intent.FLAG_GRANT_READ_URI_PERMISSION
                    )
                } catch (e: SecurityException) {
                    android.util.Log.w("SAFChannel", "Could not persist permission: ${e.message}")
                }
                pending?.success(uri.toString())
            } else {
                // User cancelled or no data
                pending?.success(null)
            }
        }
    }

    private fun convertDwgInIsolatedService(
        inputPath: String,
        outputPath: String,
        backend: String,
        result: MethodChannel.Result
    ) {
        val intent = Intent(this, DwgConverterService::class.java)
        var isUnbound = false
        var hasResponded = false
        var workerMessenger: Messenger? = null
        val requestId = android.os.SystemClock.elapsedRealtimeNanos()
        val mainHandler = Handler(Looper.getMainLooper())

        lateinit var serviceConnection: ServiceConnection
        lateinit var timeout: Runnable

        fun unbind() {
            if (!isUnbound) {
                isUnbound = true
                try { unbindService(serviceConnection) } catch (_: Exception) {}
            }
        }

        fun fail(code: String, message: String?) {
            if (hasResponded) return
            hasResponded = true
            mainHandler.removeCallbacks(timeout)
            result.error(code, message, null)
            unbind()
        }

        timeout = Runnable {
            if (!hasResponded) {
                // Cancellation terminates a hung native worker, never Flutter.
                try {
                    workerMessenger?.send(Message.obtain(null, DwgConverterService.MSG_CANCEL).apply {
                        data = Bundle().apply { putLong(DwgConverterService.KEY_REQUEST_ID, requestId) }
                    })
                } catch (_: Exception) {}
                fail("CONVERSION_TIMEOUT", "DWG conversion exceeded the service deadline")
            }
        }

        val responseHandler = object : Handler(Looper.getMainLooper()) {
            override fun handleMessage(msg: Message) {
                if (msg.what == DwgConverterService.MSG_RESULT) {
                    val resultCode = msg.data.getInt(DwgConverterService.KEY_RESULT_CODE, -1)
                    if (!hasResponded) {
                        hasResponded = true
                        mainHandler.removeCallbacks(timeout)
                        result.success(resultCode)
                    }
                    unbind()
                }
            }
        }
        val clientMessenger = Messenger(responseHandler)

        serviceConnection = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
                if (hasResponded) { unbind(); return }
                try {
                    val serviceMessenger = Messenger(service)
                    workerMessenger = serviceMessenger
                    val msg = Message.obtain(null, DwgConverterService.MSG_CONVERT)
                    val data = Bundle().apply {
                        putString(DwgConverterService.KEY_INPUT_PATH, inputPath)
                        putString(DwgConverterService.KEY_OUTPUT_PATH, outputPath)
                        putString(DwgConverterService.KEY_BACKEND, backend)
                        putLong(DwgConverterService.KEY_REQUEST_ID, requestId)
                    }
                    msg.data = data
                    msg.replyTo = clientMessenger
                    serviceMessenger.send(msg)
                } catch (e: Exception) {
                    fail("CONVERT_SEND_FAILED", e.message)
                }
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                android.util.Log.e("MainActivity", "DwgConverterService process was killed unexpectedly by OS (OOM / SIGKILL)")
                fail("OOM_KILLED", "DWG worker process terminated unexpectedly")
            }

            override fun onBindingDied(name: ComponentName?) {
                android.util.Log.e("MainActivity", "DwgConverterService binding died")
                fail("OOM_KILLED", "DWG worker binding died")
            }

            override fun onNullBinding(name: ComponentName?) {
                fail("BIND_FAILED", "DWG worker returned no binder")
            }
        }

        try {
            val bound = bindService(intent, serviceConnection, Context.BIND_AUTO_CREATE)
            if (!bound) {
                fail("BIND_FAILED", "Failed to bind to DwgConverterService")
            } else mainHandler.postDelayed(timeout, 120_000L)
        } catch (e: Exception) {
            fail("BIND_EXCEPTION", e.message)
        }
    }

    companion object {
        private val SAF_PROJECTION = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED
        )
        private const val MAX_SAF_RECURSION_DEPTH = 10
    }

    /**
     * Resolves the human-readable display name of a SAF folder (tree URI).
     *
     * Tries DocumentFile first, falls back to direct DocumentsContract query,
     * and handles primary/root storage labels.
     */
    private fun resolveFolderDisplayName(uriString: String): String? {
        try {
            val treeUri = Uri.parse(uriString)
            try {
                contentResolver.takePersistableUriPermission(
                    treeUri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            } catch (_: SecurityException) {}

            var displayName: String? = null

            // 1. Try DocumentFile.fromTreeUri
            try {
                val docFolder = DocumentFile.fromTreeUri(this@MainActivity, treeUri)
                displayName = docFolder?.name
            } catch (e: Exception) {
                android.util.Log.w("SAFChannel", "DocumentFile.fromTreeUri failed for $uriString: ${e.message}")
            }

            // 2. Fallback: direct DocumentsContract query using tree docId
            if (displayName.isNullOrBlank()) {
                try {
                    val docId = if (DocumentsContract.isDocumentUri(this@MainActivity, treeUri)) {
                        DocumentsContract.getDocumentId(treeUri)
                    } else {
                        DocumentsContract.getTreeDocumentId(treeUri)
                    }
                    if (docId != null) {
                        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                        contentResolver.query(
                            docUri,
                            arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                            null,
                            null,
                            null
                        )?.use { cursor ->
                            if (cursor.moveToFirst()) {
                                val colIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                                if (colIdx != -1 && !cursor.isNull(colIdx)) {
                                    displayName = cursor.getString(colIdx)
                                }
                            }
                        }
                    }
                } catch (e: Exception) {
                    android.util.Log.w("SAFChannel", "Direct query for display name failed: ${e.message}")
                }
            }

            // 3. Fallback: direct query on treeUri itself
            if (displayName.isNullOrBlank()) {
                try {
                    contentResolver.query(
                        treeUri,
                        arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                        null,
                        null,
                        null
                    )?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val colIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                            if (colIdx != -1 && !cursor.isNull(colIdx)) {
                                displayName = cursor.getString(colIdx)
                            }
                        }
                    }
                } catch (_: Exception) {}
            }

            // 4. Special root volume case
            if (displayName.isNullOrBlank()) {
                val docId = try {
                    if (DocumentsContract.isDocumentUri(this@MainActivity, treeUri)) {
                        DocumentsContract.getDocumentId(treeUri)
                    } else {
                        DocumentsContract.getTreeDocumentId(treeUri)
                    }
                } catch (e: Exception) { null }
                if (docId == "primary:" || docId == "primary") {
                    displayName = "Internal Storage"
                }
            }

            return displayName
        } catch (e: Exception) {
            return null
        }
    }

    /**
     * Lists files inside a SAF tree URI folder.
     *
     * Uses direct [DocumentsContract] batch cursor queries with [SAF_PROJECTION] to avoid
     * the N*4 IPC query bottleneck of [DocumentFile.listFiles].
     *
     * Falls back to [DocumentFile] traversal if direct querying is not supported by the provider.
     */
    private fun listFilesInSafFolder(
        uriString: String,
        recursive: Boolean = false
    ): List<Map<String, Any>> {
        val treeUri = Uri.parse(uriString)

        // Persist permission across app restarts
        try {
            contentResolver.takePersistableUriPermission(
                treeUri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION
            )
        } catch (e: SecurityException) {
            android.util.Log.w("SAFChannel", "Could not take persistable permission: ${e.message}")
        }

        val result = mutableListOf<Map<String, Any>>()

        // 1. Try high-performance direct batch query via DocumentsContract
        try {
            val rootDocId = if (DocumentsContract.isDocumentUri(this, treeUri)) {
                DocumentsContract.getDocumentId(treeUri)
            } else {
                DocumentsContract.getTreeDocumentId(treeUri)
            }
            if (rootDocId != null) {
                collectFilesDirect(treeUri, rootDocId, result, recursive, currentDepth = 0)
                return result
            }
        } catch (e: Exception) {
            android.util.Log.w("SAFChannel", "Direct query failed, trying DocumentFile fallback: ${e.message}")
        }

        // 2. Fallback to DocumentFile traversal (running safely off the UI thread)
        try {
            val docFolder = DocumentFile.fromTreeUri(this, treeUri)
            if (docFolder != null) {
                collectFilesFallback(docFolder, result, recursive, currentDepth = 0)
            }
        } catch (e: Exception) {
            android.util.Log.e("SAFChannel", "DocumentFile fallback also failed: ${e.message}")
        }

        return result
    }

    /**
     * Fast batch collection using direct DocumentsContract cursor queries.
     * Fetches all metadata (ID, display name, mime type, size, lastModified) in a single IPC call per directory.
     */
    private fun collectFilesDirect(
        treeUri: Uri,
        parentDocId: String,
        result: MutableList<Map<String, Any>>,
        recursive: Boolean,
        currentDepth: Int
    ) {
        if (currentDepth > MAX_SAF_RECURSION_DEPTH) return

        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val subDirs = mutableListOf<String>()

        try {
            contentResolver.query(
                childrenUri,
                SAF_PROJECTION,
                null,
                null,
                null
            )?.use { cursor ->
                val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                val mimeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
                val sizeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
                val modIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

                while (cursor.moveToNext()) {
                    val docId = if (idIndex != -1) cursor.getString(idIndex) else null ?: continue
                    val name = if (nameIndex != -1) cursor.getString(nameIndex) else null ?: continue
                    val mimeType = if (mimeIndex != -1) cursor.getString(mimeIndex) else ""

                    if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                        if (recursive) {
                            subDirs.add(docId)
                        }
                    } else {
                        val childUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                        val size = if (sizeIndex != -1 && !cursor.isNull(sizeIndex)) cursor.getLong(sizeIndex) else 0L
                        val lastModified = if (modIndex != -1 && !cursor.isNull(modIndex)) cursor.getLong(modIndex) else 0L

                        result.add(
                            mapOf(
                                "uri"          to childUri.toString(),
                                "name"         to name,
                                "size"         to size,
                                "lastModified" to lastModified
                            )
                        )
                    }
                }
            }
        } catch (e: Exception) {
            android.util.Log.w("SAFChannel", "Error querying children for docId $parentDocId: ${e.message}")
        }

        // Recurse into subdirectories
        if (recursive && subDirs.isNotEmpty()) {
            for (subDirDocId in subDirs) {
                collectFilesDirect(treeUri, subDirDocId, result, recursive = true, currentDepth = currentDepth + 1)
            }
        }
    }

    /** Safe fallback using DocumentFile. Fixes the bug where a null name would abort the entire traversal. */
    private fun collectFilesFallback(
        folder: DocumentFile,
        result: MutableList<Map<String, Any>>,
        recursive: Boolean,
        currentDepth: Int
    ) {
        if (currentDepth > MAX_SAF_RECURSION_DEPTH) return
        val children = folder.listFiles()
        for (child in children) {
            try {
                if (child.isDirectory) {
                    if (recursive) {
                        collectFilesFallback(child, result, recursive = true, currentDepth = currentDepth + 1)
                    }
                } else {
                    val name = child.name ?: continue
                    result.add(
                        mapOf(
                            "uri"          to child.uri.toString(),
                            "name"         to name,
                            "size"         to child.length(),
                            "lastModified" to child.lastModified()
                        )
                    )
                }
            } catch (e: Exception) {
                android.util.Log.w("SAFChannel", "Error reading child file in fallback: ${e.message}")
            }
        }
    }

    private fun handleIntent(intent: Intent?, isInitial: Boolean) {
        if (intent == null) return
        val action = intent.action

        var uri: Uri? = null

        if (Intent.ACTION_VIEW == action) {
            uri = intent.data ?: intent.clipData?.getItemAt(0)?.uri
        } else if (Intent.ACTION_SEND == action) {
            uri = (intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri)
                ?: intent.clipData?.getItemAt(0)?.uri
                ?: intent.data
        } else if (Intent.ACTION_SEND_MULTIPLE == action) {
            val list = intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
            uri = list?.firstOrNull() ?: intent.clipData?.getItemAt(0)?.uri
        } else if (intent.data != null) {
            uri = intent.data
        } else if (intent.clipData != null && intent.clipData!!.itemCount > 0) {
            uri = intent.clipData!!.getItemAt(0).uri
        }

        if (uri != null) {
            val localPath = resolveUriToFilePath(uri)
            if (localPath != null) {
                initialFilePath = localPath
                methodChannel?.invokeMethod("onFileOpened", localPath)
                methodChannel?.invokeMethod("onPdfOpened", localPath)
            }
        }
    }

    private fun resolveUriToFilePath(uri: Uri): String? {
        return try {
            val scheme = uri.scheme?.lowercase()
            if (scheme == "file") {
                uri.path
            } else if (scheme == "content") {
                val fileName = getFileName(uri) ?: "shared_document"
                val sanitizedFileName = if (fileName.contains(".")) {
                    fileName
                } else {
                    val mime = contentResolver.getType(uri)?.lowercase() ?: ""
                    when {
                        mime.contains("pdf") -> "$fileName.pdf"
                        mime.contains("dxf") || mime.contains("autocad") -> "$fileName.dxf"
                        mime.contains("dwg") -> "$fileName.dwg"
                        mime.contains("svg") -> "$fileName.svg"
                        mime.contains("stl") -> "$fileName.stl"
                        mime.contains("obj") -> "$fileName.obj"
                        mime.contains("step") || mime.contains("stp") -> "$fileName.step"
                        mime.contains("iges") || mime.contains("igs") -> "$fileName.iges"
                        mime.contains("spreadsheet") || mime.contains("excel") || mime.contains("sheet") -> "$fileName.xlsx"
                        mime.contains("word") || mime.contains("document") -> "$fileName.docx"
                        mime.contains("text") || mime.contains("plain") -> "$fileName.txt"
                        mime.contains("markdown") -> "$fileName.md"
                        else -> fileName
                    }
                }
                val safImportsDir = File(cacheDir, "saf_imports")
                if (!safImportsDir.exists()) {
                    safImportsDir.mkdirs()
                }
                val tempFile = File(safImportsDir, sanitizedFileName)
                val inputStream = contentResolver.openInputStream(uri)
                    ?: throw java.io.FileNotFoundException("Could not open input stream for URI: $uri")
                inputStream.use { input ->
                    FileOutputStream(tempFile).use { output ->
                        input.copyTo(output)
                    }
                }
                tempFile.absolutePath
            } else {
                uri.path
            }
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "Failed to resolve URI to file path: $uri", e)
            null
        }
    }

    private fun getFileName(uri: Uri): String? {
        var result: String? = null
        if (uri.scheme == "content") {
            try {
                val cursor = contentResolver.query(uri, null, null, null, null)
                cursor?.use {
                    if (it.moveToFirst()) {
                        val index = it.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
                        if (index != -1) {
                            result = it.getString(index)
                        }
                    }
                }
            } catch (e: Exception) {
                android.util.Log.w("MainActivity", "Could not query display name for URI: $uri", e)
            }
        }
        if (result == null) {
            result = uri.path
            val cut = result?.lastIndexOf('/')
            if (cut != null && cut != -1) {
                result = result.substring(cut + 1)
            }
        }
        return result
    }
    
    private fun getMimeTypeForFile(file: File): String {
        val extension = file.extension.lowercase()
        return when (extension) {
            "pdf" -> "application/pdf"
            "dxf" -> "application/dxf"
            "dwg" -> "application/acad"
            "svg" -> "image/svg+xml"
            "stl" -> "model/stl"
            "obj" -> "model/obj"
            "gltf" -> "model/gltf+json"
            "glb" -> "model/gltf-binary"
            "xlsx" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
            "docx" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
            "pptx" -> "application/vnd.openxmlformats-officedocument.presentationml.presentation"
            "txt" -> "text/plain"
            "md" -> "text/markdown"
            "epub" -> "application/epub+zip"
            else -> "*/*"
        }
    }
    
    // Share to EMAIL APPS ONLY
    private fun shareViaEmail(filePath: String, subject: String?): Boolean {
        return try {
            val file = File(filePath)
            if (!file.exists()) return false

            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file
            )

            val mimeType = getMimeTypeForFile(file)
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, subject ?: "KoToViewer Document")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            // Filter only email apps by package name
            val emailApps = listOf(
                "com.google.android.gm",
                "com.google.android.gm.lite",
                "com.microsoft.office.outlook",
                "com.microsoft.outlooklite",
                "com.samsung.android.email.provider",
                "com.yahoo.mobile.client.android.mail",
                "com.aol.mobile.aolapp",
                "com.fsck.k9",
                "com.google.android.apps.inbox",
                "me.bluemail.mail",
                "ch.protonmail.android",
                "com.tutanota",
                "com.myriad.mobile.email.android",
                "com.sonyericsson.email",
                "com.lge.email",
                "com.htc.android.mail",
                "com.asus.email",
                "com.motorola.email"
            )

            val targetedIntents = mutableListOf<Intent>()
            val resInfo = packageManager.queryIntentActivities(sendIntent, 0)
            
            for (info in resInfo) {
                val packageName = info.activityInfo.packageName
                val activityName = info.activityInfo.name.lowercase()
                if (emailApps.any { packageName.contains(it, ignoreCase = true) } || 
                    activityName.contains("email") || 
                    activityName.contains("mail")) {
                    val targetIntent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_SUBJECT, subject ?: "KoToViewer Document")
                        setPackage(packageName)
                        setClassName(packageName, info.activityInfo.name)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    targetedIntents.add(targetIntent)
                }
            }

            // Fallback: also try ACTION_SENDTO with mailto: to catch more email apps
            val fallbackIntent = Intent(Intent.ACTION_SEND).apply {
                type = "message/rfc822"
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, subject ?: "KoToViewer Document")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            val emailSelector = Intent(Intent.ACTION_SENDTO).apply {
                data = Uri.parse("mailto:")
            }
            fallbackIntent.selector = emailSelector

            val fallbackResInfo = packageManager.queryIntentActivities(fallbackIntent, 0)
            for (info in fallbackResInfo) {
                val packageName = info.activityInfo.packageName
                if (targetedIntents.none { it.component?.packageName == packageName }) {
                    val targetIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "message/rfc822"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_SUBJECT, subject ?: "KoToViewer Document")
                        setPackage(packageName)
                        setClassName(packageName, info.activityInfo.name)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    targetedIntents.add(targetIntent)
                }
            }

            val chooserIntent: Intent
            if (targetedIntents.isNotEmpty()) {
                chooserIntent = Intent.createChooser(targetedIntents.removeAt(0), "Choose email app")
                if (targetedIntents.isNotEmpty()) {
                    chooserIntent.putExtra(Intent.EXTRA_INITIAL_INTENTS, targetedIntents.toTypedArray())
                }
            } else {
                chooserIntent = Intent.createChooser(sendIntent, "Send via Email")
            }
            
            chooserIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(chooserIntent)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    // Share to MESSAGING APPS ONLY (Viber, WhatsApp, Messenger, Telegram, etc.)
    private fun shareViaMessaging(filePath: String, text: String?): Boolean {
        return try {
            val file = File(filePath)
            if (!file.exists()) return false

            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file
            )

            val mimeType = getMimeTypeForFile(file)
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_TEXT, text ?: "")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            // Filter only messaging apps - expanded list
            val messagingApps = listOf(
                "com.viber.voip",
                "com.viber.voip.lite",
                "com.whatsapp",
                "com.whatsapp.w4b",
                "com.whatsapp.lite",
                "com.facebook.orca",
                "com.facebook.mlite",
                "com.facebook.lite",
                "org.telegram.messenger",
                "org.telegram.messenger.web",
                "org.telegram.plus",
                "tw.com.funtv.telegram",
                "com.snapchat.android",
                "com.skype.raider",
                "com.skype.m2",
                "com.microsoft.teams",
                "com.microsoft.teams.lite",
                "com.discord",
                "com.discord.lite",
                "com.slack",
                "com.Slack",
                "com.wechat",
                "com.tencent.mm",
                "com.tencent.wework",
                "jp.naver.line.android",
                "jp.naver.line.lite.android",
                "com.kakao.talk",
                "com.vkontakte.android",
                "ru.mail.mailapp",
                "ru.ok.android",
                "com.zangi",
                "com.imo.android.imois",
                "com.imo.android.imoim",
                "com.bbm",
                "com.wickrinc.me",
                "th.co.truecorp.truefriend",
                "com.bsb.hike",
                "com.sendbird.android.shadow",
                "com.wire",
                "com.surespot",
                "com.messenger.sms"
            )

            val targetedIntents = mutableListOf<Intent>()
            val resInfo = packageManager.queryIntentActivities(sendIntent, 0)
            
            for (info in resInfo) {
                val packageName = info.activityInfo.packageName
                val activityName = info.activityInfo.name.lowercase()
                if (messagingApps.any { packageName.contains(it, ignoreCase = true) } ||
                    activityName.contains("whatsapp") ||
                    activityName.contains("viber") ||
                    activityName.contains("telegram") ||
                    activityName.contains("messenger") ||
                    activityName.contains("sms") ||
                    activityName.contains("mms")) {
                    val targetIntent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_TEXT, text)
                        setPackage(packageName)
                        setClassName(packageName, info.activityInfo.name)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    targetedIntents.add(targetIntent)
                }
            }

            val chooserIntent: Intent
            if (targetedIntents.isNotEmpty()) {
                chooserIntent = Intent.createChooser(targetedIntents.removeAt(0), "Choose messaging app")
                if (targetedIntents.isNotEmpty()) {
                    chooserIntent.putExtra(Intent.EXTRA_INITIAL_INTENTS, targetedIntents.toTypedArray())
                }
            } else {
                chooserIntent = Intent.createChooser(sendIntent, "Share via message")
            }

            chooserIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(chooserIntent)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    // Share to CLOUD STORAGE ONLY (Google Drive, Dropbox, OneDrive, etc.)
    private fun shareViaCloud(filePath: String): Boolean {
        return try {
            val file = File(filePath)
            if (!file.exists()) return false

            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file
            )

            val mimeType = getMimeTypeForFile(file)
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            // Filter only cloud storage apps - expanded list
            val cloudApps = listOf(
                "com.google.android.apps.docs",
                "com.google.android.apps.docs.editors.docs",
                "com.google.android.apps.docs.editors.sheets",
                "com.google.android.apps.docs.editors.slides",
                "com.dropbox.android",
                "com.dropbox.android.lite",
                "com.microsoft.skydrive",
                "com.microsoft.office.onenote",
                "com.microsoft.office.word",
                "com.microsoft.office.excel",
                "com.microsoft.office.powerpoint",
                "com.microsoft.office.officehub",
                "com.microsoft.office.officelens",
                "com.box.android",
                "com.box.androidlite",
                "com.amazon.drive",
                "com.amazon.clouddrive",
                "com.evernote",
                "com.evernote.skitch",
                "com.ideashower.readitlater.pro",
                "com.getpocket",
                "com.microsoft.todos",
                "com.todoist",
                "com.notion.id",
                "pl.solidexplorer2",
                "com.alphainventor.filemanager",
                "com.estrongs.android.pop",
                "com.mi.android.globalFileexplorer",
                "com.samsung.android.myfiles",
                "com.sec.android.app.myfiles",
                "com.lenovo.FileBrowser",
                "com.asus.filemanager",
                "com.lge.filemanager",
                "com.huawei.hidisk",
                "com.huawei.files",
                "com.xiaomi.midrop",
                "com.opera.browser",
                "com.android.chrome",
                "org.mozilla.firefox",
                "com.microsoft.emmx"
            )

            val targetedIntents = mutableListOf<Intent>()
            val resInfo = packageManager.queryIntentActivities(sendIntent, 0)
            
            for (info in resInfo) {
                val packageName = info.activityInfo.packageName
                val activityName = info.activityInfo.name.lowercase()
                if (cloudApps.any { packageName.contains(it, ignoreCase = true) } ||
                    activityName.contains("drive") ||
                    activityName.contains("dropbox") ||
                    activityName.contains("onedrive") ||
                    activityName.contains("skydrive") ||
                    activityName.contains("cloud") ||
                    activityName.contains("storage") ||
                    activityName.contains("upload") ||
                    activityName.contains("backup") ||
                    activityName.contains("save")) {
                    val targetIntent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        setPackage(packageName)
                        setClassName(packageName, info.activityInfo.name)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    targetedIntents.add(targetIntent)
                }
            }

            val chooserIntent: Intent
            if (targetedIntents.isNotEmpty()) {
                chooserIntent = Intent.createChooser(targetedIntents.removeAt(0), "Choose cloud storage")
                if (targetedIntents.isNotEmpty()) {
                    chooserIntent.putExtra(Intent.EXTRA_INITIAL_INTENTS, targetedIntents.toTypedArray())
                }
            } else {
                chooserIntent = Intent.createChooser(sendIntent, "Upload to cloud")
            }

            chooserIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(chooserIntent)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    // Check if app is installed
    private fun isAppInstalled(packageName: String): Boolean {
        return try {
            val packageManager = applicationContext.packageManager
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (e: Exception) {
            false
        }
    }

    override fun onDestroy() {
        safBackgroundExecutor.shutdown()
        super.onDestroy()
    }
}
