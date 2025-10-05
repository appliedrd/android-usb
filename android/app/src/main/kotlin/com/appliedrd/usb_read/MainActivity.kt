package com.appliedrd.usb_read

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "usb_storage_channel"
    private val REQUEST_CODE_OPEN_DIRECTORY = 1001
    private var pendingResult: MethodChannel.Result? = null
    private var treeUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickDirectory" -> {
                    pendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                    startActivityForResult(intent, REQUEST_CODE_OPEN_DIRECTORY)
                }
                "listFiles" -> {
                    if (treeUri != null) {
                        val files = listFilesRecursively(treeUri!!)
                        result.success(files)
                    } else {
                        result.error("NO_URI", "No directory selected", null)
                    }
                }
                "getTreeUri" -> {
                    result.success(treeUri?.toString())
                }
                "writeFile" -> {
                    val relativePath = call.argument<String>("path")
                    val content = call.argument<String>("content")

                    if (relativePath != null && content != null) {
                        try {
                            writeFileToInternal(relativePath, content)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WRITE_ERROR", "Failed to write file: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "Path and content are required", null)
                    }
                }
                "readFile" -> {
                    val relativePath = call.argument<String>("path")

                    if (relativePath != null) {
                        try {
                            val content = readFileFromInternal(relativePath)
                            result.success(content)
                        } catch (e: Exception) {
                            result.error("READ_ERROR", "Failed to read file: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "Path is required", null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQUEST_CODE_OPEN_DIRECTORY && resultCode == Activity.RESULT_OK) {
            data?.data?.let { uri ->
                // Take persistable URI permission
                val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION
                contentResolver.takePersistableUriPermission(uri, takeFlags)

                treeUri = uri
                pendingResult?.success(uri.toString())
                pendingResult = null
            } ?: run {
                pendingResult?.error("CANCELLED", "User cancelled", null)
                pendingResult = null
            }
        } else if (requestCode == REQUEST_CODE_OPEN_DIRECTORY) {
            pendingResult?.error("CANCELLED", "User cancelled", null)
            pendingResult = null
        }
    }

    private fun listFilesRecursively(treeUri: Uri): List<String> {
        val fileUris = mutableListOf<String>()
        val documentFile = DocumentFile.fromTreeUri(this, treeUri)

        if (documentFile != null && documentFile.isDirectory) {
            traverseDirectory(documentFile, fileUris)
        }

        return fileUris
    }

    private fun traverseDirectory(dir: DocumentFile, fileUris: MutableList<String>) {
        dir.listFiles().forEach { file ->
            if (file.isDirectory) {
                traverseDirectory(file, fileUris)
            } else if (file.isFile) {
                val fileName = file.name ?: ""
                // Filter: only include .csv and .txt files, exclude macOS metadata files
                if (!fileName.startsWith("._") && fileName != ".DS_Store") {
                    val lowerCaseName = fileName.lowercase()
                    if (lowerCaseName.endsWith(".csv") || lowerCaseName.endsWith(".txt")) {
                        fileUris.add(file.uri.toString())
                    }
                }
            }
        }
    }

    private fun writeFileToInternal(relativePath: String, content: String) {
        val file = java.io.File(filesDir, relativePath)
        // Create parent directories if they don't exist
        file.parentFile?.mkdirs()
        // Write content to file
        file.writeText(content)
    }

    private fun readFileFromInternal(relativePath: String): String {
        val file = java.io.File(filesDir, relativePath)
        if (!file.exists()) {
            throw java.io.FileNotFoundException("File not found: $relativePath")
        }
        return file.readText()
    }
}
