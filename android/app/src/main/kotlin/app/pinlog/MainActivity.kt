package app.pinlog
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.pinlog/system").setMethodCallHandler { call, result ->
            if (call.method == "measurementSystem") {
                val l=resources.configuration.locales.get(0) ?: Locale.getDefault()
                result.success(if (l.country?.uppercase(Locale.ROOT) in setOf("US","LR","MM")) "imperial" else "metric")
            } else result.notImplemented()
        }
    }
}
