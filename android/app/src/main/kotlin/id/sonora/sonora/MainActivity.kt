package id.sonora.sonora

import android.content.Intent
import android.content.pm.PackageInfo
import android.net.Uri
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// AudioServiceActivity diperlukan agar pemutaran berlanjut saat aplikasi berada
// di background dan notifikasi media tetap aktif.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "id.sonora.sonora/updates",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "version" -> result.success(versionInfo())
                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("invalid_path", "APK path is empty", null)
                    } else {
                        result.success(installApk(path))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun versionInfo(): Map<String, Any> {
        val info: PackageInfo = packageManager.getPackageInfo(packageName, 0)
        return mapOf(
            "versionName" to (info.versionName ?: "0.0.0"),
            "versionCode" to PackageInfoCompat.getLongVersionCode(info),
            "abi" to (android.os.Build.SUPPORTED_ABIS.firstOrNull() ?: ""),
        )
    }

    private fun installApk(path: String): Boolean {
        val file = File(path)
        require(file.exists()) { "APK file does not exist" }
        val uri: Uri = FileProvider.getUriForFile(
            this,
            "$packageName.updates",
            file,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return true
    }
}
