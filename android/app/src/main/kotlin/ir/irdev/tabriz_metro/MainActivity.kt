package ir.irdev.tabriz_metro

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import com.farsitel.bazaar.updater.AutoUpdateResult
import com.farsitel.bazaar.updater.BazaarAutoUpdater
import com.farsitel.bazaar.updater.BazaarUpdater
import com.farsitel.bazaar.updater.InstallDownloadedUpdateResult
import com.farsitel.bazaar.updater.NewVersionStateResult
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the Flutter UI and bridges Cafe Bazaar features:
 * in-app update (BazaarUpdater SDK) and the Bazaar intents for rating.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "ir.irdev.tabriz_metro/bazaar"
    private val bazaarPackage = "com.farsitel.bazaar"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "newVersionState" -> getNewVersionState(result)
                    "updateApplication" -> updateApplication(result)
                    "installDownloadedUpdate" -> installDownloadedUpdate(result)
                    "autoUpdateState" -> getAutoUpdateState(result)
                    "enableAutoUpdate" -> enableAutoUpdate(result)
                    "openRating" -> openRating(result, review = false)
                    "openReview" -> openRating(result, review = true)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.irdev.tabriz_metro/live")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supported" -> result.success(LiveTripNotification.isSupported())
                    "show" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        LiveTripNotification.show(
                            context = this,
                            channelName = args["channelName"] as? String ?: "",
                            channelDescription = args["channelDescription"] as? String ?: "",
                            title = args["title"] as? String ?: "",
                            text = args["text"] as? String ?: "",
                            shortText = args["shortText"] as? String ?: "",
                            progress = (args["progress"] as? Number)?.toInt() ?: 0,
                            progressMax = (args["progressMax"] as? Number)?.toInt() ?: 100,
                            color = (args["color"] as? Number)?.toInt() ?: 0,
                            segments = intPairs(args["segments"]),
                            points = intPairs(args["points"]),
                        )
                        result.success(true)
                    }
                    "cancel" -> {
                        LiveTripNotification.cancel(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Reads a list of [length, color] or [position, color] pairs from the channel. */
    private fun intPairs(value: Any?): List<IntArray> {
        val list = value as? List<*> ?: return emptyList()
        return list.mapNotNull { item ->
            val pair = item as? List<*> ?: return@mapNotNull null
            val a = (pair.getOrNull(0) as? Number)?.toInt() ?: return@mapNotNull null
            val b = (pair.getOrNull(1) as? Number)?.toInt() ?: return@mapNotNull null
            intArrayOf(a, b)
        }
    }

    private fun getNewVersionState(result: MethodChannel.Result) {
        BazaarUpdater.getNewVersionState(this) { answer: NewVersionStateResult ->
            result.success(answer.getState().name)
        }
    }

    private fun updateApplication(result: MethodChannel.Result) {
        try {
            BazaarUpdater.updateApplication(this)
            result.success(true)
        } catch (e: ActivityNotFoundException) {
            result.success(false)
        }
    }

    private fun installDownloadedUpdate(result: MethodChannel.Result) {
        BazaarUpdater.installDownloadedUpdate(this) { answer: InstallDownloadedUpdateResult ->
            if (answer.isSuccess()) {
                result.success(true)
            } else {
                result.success(false)
            }
        }
    }

    private fun getAutoUpdateState(result: MethodChannel.Result) {
        BazaarAutoUpdater.getLastAutoUpdateState(this) { answer: AutoUpdateResult ->
            result.success(answer.getState().name)
        }
    }

    private fun enableAutoUpdate(result: MethodChannel.Result) {
        BazaarAutoUpdater.enableAutoUpdate(this)
        result.success(true)
    }

    /**
     * Opens the app page in Bazaar (ACTION_VIEW) or its review page (ACTION_EDIT),
     * as Bazaar's intent documentation describes. Returns false when Bazaar is absent.
     */
    private fun openRating(result: MethodChannel.Result, review: Boolean) {
        val action = if (review) Intent.ACTION_EDIT else Intent.ACTION_VIEW
        val intent = Intent(action, Uri.parse("bazaar://details?id=$packageName")).apply {
            setPackage(bazaarPackage)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            startActivity(intent)
            result.success(true)
        } catch (e: ActivityNotFoundException) {
            result.success(false)
        }
    }
}
