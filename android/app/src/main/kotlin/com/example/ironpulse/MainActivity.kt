package com.example.ironpulse

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "ironpulse/device_settings"
    private val upiChannelName = "com.ironpulse/upi_payment"
    private val backupChannelName = "com.ironpulse/backup_files"
    private val upiRequestCode = 7401
    private val createBackupRequestCode = 7402
    private val openBackupRequestCode = 7403
    private var pendingUpiResult: MethodChannel.Result? = null
    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupContent: String = ""

    // Flutter engine ready aakumpol device settings-um native UPI intent channels-um register cheyyan.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "openLockSettings") {
                    try {
                        startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                        result.success(true)
                    } catch (e: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_SETTINGS))
                            result.success(true)
                        } catch (fallbackError: Exception) {
                            result.error(
                                "UNAVAILABLE",
                                "Unable to open device settings",
                                fallbackError.message
                            )
                        }
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, upiChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "launchUpiPayment") {
                    handleLaunchUpiPayment(
                        upiId = call.argument<String>("upiId")?.trim().orEmpty(),
                        payeeName = call.argument<String>("payeeName")?.trim().orEmpty(),
                        amount = call.argument<String>("amount")?.trim().orEmpty(),
                        note = call.argument<String>("note")?.trim().orEmpty(),
                        result = result
                    )
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backupChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveTextFile" -> handleSaveTextFile(
                        fileName = call.argument<String>("fileName")?.trim().orEmpty(),
                        mimeType = call.argument<String>("mimeType")?.trim().orEmpty(),
                        content = call.argument<String>("content") ?: "",
                        result = result
                    )
                    "pickTextFile" -> handlePickTextFile(
                        mimeType = call.argument<String>("mimeType")?.trim().orEmpty(),
                        result = result
                    )
                    else -> result.notImplemented()
                }
            }
    }

    // Android Storage Access Framework vazhi backup / CSV report file user choose cheytha folder-il save cheyyan.
    private fun handleSaveTextFile(
        fileName: String,
        mimeType: String,
        content: String,
        result: MethodChannel.Result
    ) {
        if (pendingBackupResult != null) {
            result.error("BACKUP_IN_PROGRESS", "A file operation is already in progress.", null)
            return
        }

        val resolvedName = if (fileName.isNotEmpty()) fileName else "ironpulse_backup.json"
        val resolvedMime = if (mimeType.isNotEmpty()) mimeType else "application/json"

        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = resolvedMime
            putExtra(Intent.EXTRA_TITLE, resolvedName)
        }

        pendingBackupResult = result
        pendingBackupContent = content
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, createBackupRequestCode)
        } catch (e: Exception) {
            pendingBackupResult = null
            pendingBackupContent = ""
            result.error("SAF_UNAVAILABLE", e.message ?: "Unable to open file saver.", null)
        }
    }

    // Android Storage Access Framework vazhi user select cheytha backup JSON file read cheyyan.
    private fun handlePickTextFile(
        mimeType: String,
        result: MethodChannel.Result
    ) {
        if (pendingBackupResult != null) {
            result.error("BACKUP_IN_PROGRESS", "A file operation is already in progress.", null)
            return
        }

        val resolvedMime = if (mimeType.isNotEmpty()) mimeType else "application/json"
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            if (resolvedMime == "application/json") {
                // File managers tag .json inconsistently across Android devices, so allow common JSON/text types safely.
                type = "*/*"
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("application/json", "text/json", "text/plain", "application/octet-stream")
                )
            } else {
                type = resolvedMime
            }
        }

        pendingBackupResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, openBackupRequestCode)
        } catch (e: Exception) {
            pendingBackupResult = null
            result.error("SAF_UNAVAILABLE", e.message ?: "Unable to open file picker.", null)
        }
    }

    // Payee name-um note-um P2P UPI apps block cheyyathirikkan safe ASCII letters/digits/spaces aakkan.
    private fun sanitizeUpiText(raw: String, fallback: String, maxLength: Int = 50): String {
        val cleaned = raw
            .replace(Regex("[^A-Za-z0-9 ]"), " ")
            .replace(Regex("\\s+"), " ")
            .trim()
        if (cleaned.isEmpty()) return fallback
        if (cleaned.length <= maxLength) return cleaned
        val clamped = cleaned.substring(0, maxLength).trimEnd()
        return if (clamped.isEmpty()) fallback else clamped
    }

    // UPI deep link URI (unsigned P2P: pa, pn, am, cu, tn mathram — no tr/mc/sign) build cheythu launch cheyyan.
    private fun handleLaunchUpiPayment(
        upiId: String,
        payeeName: String,
        amount: String,
        note: String,
        result: MethodChannel.Result
    ) {
        if (pendingUpiResult != null) {
            result.error("PAYMENT_IN_PROGRESS", "A UPI payment request is already active.", null)
            return
        }
        if (upiId.isEmpty() || amount.isEmpty()) {
            result.error("INVALID_ARGS", "UPI ID and amount are required.", null)
            return
        }

        val safePayeeName = sanitizeUpiText(payeeName, fallback = "Trainer", maxLength = 40)
        val safeNote = sanitizeUpiText(note, fallback = "Monthly Salary", maxLength = 50)

        val uriBuilder = Uri.Builder()
            .scheme("upi")
            .authority("pay")
            .appendQueryParameter("pa", upiId)
            .appendQueryParameter("pn", safePayeeName)
            .appendQueryParameter("am", amount)
            .appendQueryParameter("cu", "INR")
            .appendQueryParameter("tn", safeNote)

        val upiIntent = Intent(Intent.ACTION_VIEW, uriBuilder.build())
        if (upiIntent.resolveActivity(packageManager) == null) {
            result.success(
                mapOf(
                    "status" to "no_upi_app",
                    "rawResponse" to "",
                    "txnId" to "",
                    "approvalRefNo" to ""
                )
            )
            return
        }

        val chooser = Intent.createChooser(upiIntent, "Pay Salary via UPI")
        pendingUpiResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(chooser, upiRequestCode)
        } catch (e: Exception) {
            pendingUpiResult = null
            result.error("LAUNCH_FAILED", e.message ?: "Unable to launch UPI app.", null)
        }
    }

    // External UPI app allengil SAF document picker-il ninnu thirichu varumpol result parse cheythu return cheyyan.
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == createBackupRequestCode) {
            handleCreateDocumentResult(resultCode, data)
            return
        }
        if (requestCode == openBackupRequestCode) {
            handleOpenDocumentResult(resultCode, data)
            return
        }
        if (requestCode != upiRequestCode) return

        val result = pendingUpiResult ?: return
        pendingUpiResult = null

        val rawResponse = data?.getStringExtra("response")?.trim().orEmpty()
        if (resultCode == Activity.RESULT_CANCELED && rawResponse.isEmpty()) {
            result.success(
                mapOf(
                    "status" to "cancelled",
                    "rawResponse" to "",
                    "txnId" to "",
                    "approvalRefNo" to ""
                )
            )
            return
        }

        val parsed = parseUpiResponse(rawResponse)
        val rawStatus = (parsed["status"] ?: "").uppercase()
        val mappedStatus = when {
            rawStatus == "SUCCESS" -> "success"
            rawStatus == "SUBMITTED" || rawStatus == "PENDING" -> "submitted"
            rawStatus == "FAILURE" || rawStatus == "FAILED" -> "failure"
            resultCode == Activity.RESULT_CANCELED -> "cancelled"
            else -> "unknown"
        }

        result.success(
            mapOf(
                "status" to mappedStatus,
                "rawResponse" to rawResponse,
                "txnId" to (parsed["txnid"] ?: parsed["txnref"] ?: ""),
                "approvalRefNo" to (parsed["approvalrefno"] ?: "")
            )
        )
    }

    // SAF create-document return cheyyumpol selected URI-yil UTF-8 content write cheyyan.
    private fun handleCreateDocumentResult(resultCode: Int, data: Intent?) {
        val result = pendingBackupResult ?: return
        val contentToWrite = pendingBackupContent
        pendingBackupResult = null
        pendingBackupContent = ""

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(
                mapOf(
                    "status" to "cancelled",
                    "message" to "Export cancelled."
                )
            )
            return
        }

        try {
            val stream = contentResolver.openOutputStream(uri, "wt")
                ?: contentResolver.openOutputStream(uri)
            if (stream == null) {
                result.success(
                    mapOf(
                        "status" to "error",
                        "message" to "Unable to open destination file for writing."
                    )
                )
                return
            }
            stream.use { output ->
                output.write(contentToWrite.toByteArray(Charsets.UTF_8))
                output.flush()
            }
            result.success(
                mapOf(
                    "status" to "saved",
                    "message" to "File exported successfully."
                )
            )
        } catch (e: Exception) {
            result.success(
                mapOf(
                    "status" to "error",
                    "message" to (e.message ?: "Failed to write file.")
                )
            )
        }
    }

    // SAF open-document return cheyyumpol selected file UTF-8 text aayi read cheyyan.
    private fun handleOpenDocumentResult(resultCode: Int, data: Intent?) {
        val result = pendingBackupResult ?: return
        pendingBackupResult = null

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(
                mapOf(
                    "status" to "cancelled",
                    "content" to "",
                    "fileName" to "",
                    "message" to "Backup restore cancelled."
                )
            )
            return
        }

        try {
            val input = contentResolver.openInputStream(uri)
            if (input == null) {
                result.success(
                    mapOf(
                        "status" to "error",
                        "content" to "",
                        "fileName" to "",
                        "message" to "Unable to open the selected file."
                    )
                )
                return
            }
            val text = input.bufferedReader(Charsets.UTF_8).use { it.readText() }
            val fileName = resolveDisplayName(uri)
            result.success(
                mapOf(
                    "status" to "picked",
                    "content" to text,
                    "fileName" to fileName,
                    "message" to "Backup file loaded."
                )
            )
        } catch (e: Exception) {
            result.success(
                mapOf(
                    "status" to "error",
                    "content" to "",
                    "fileName" to "",
                    "message" to (e.message ?: "Failed to read selected file.")
                )
            )
        }
    }

    // ContentResolver query vazhi selected SAF file-inte display name edukkan.
    private fun resolveDisplayName(uri: Uri): String {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) cursor.getString(idx).orEmpty() else ""
                } else {
                    ""
                }
            }.orEmpty()
        } catch (_: Exception) {
            ""
        }
    }

    // Activity destroy aakumpol pending MethodChannel results leak ozhivakkan.
    override fun onDestroy() {
        pendingUpiResult = null
        pendingBackupResult = null
        pendingBackupContent = ""
        super.onDestroy()
    }

    // Key=value query string format-il varunna UPI response safe aayi map aakkan.
    private fun parseUpiResponse(response: String): Map<String, String> {
        if (response.isBlank()) return emptyMap()
        val result = mutableMapOf<String, String>()
        response.split("&").forEach { pair ->
            val parts = pair.split("=", limit = 2)
            if (parts.size == 2) {
                val key = Uri.decode(parts[0]).trim().lowercase()
                val value = Uri.decode(parts[1]).trim()
                if (key.isNotEmpty()) {
                    result[key] = value
                }
            }
        }
        return result
    }
}
