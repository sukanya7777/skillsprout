package `in`.skillsprout.app
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.MediaPlayer
import java.io.File

class MainActivity : FlutterActivity() {
  private var player: MediaPlayer? = null
  private val clip get() = File(cacheDir,"lesson.wav")
  private fun stop(){ player?.release(); player=null; clip.delete() }
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"sprout/voice").setMethodCallHandler { call, result ->
      try {
        stop()
        if (call.method=="listen") {
          clip.writeBytes(call.arguments as ByteArray)
          player=MediaPlayer()
          player!!.apply {
            setDataSource(clip.path)
            prepare()
            setOnCompletionListener { this@MainActivity.stop() }
            start()
          }
        }
        result.success(null)
      }catch(e:Exception){stop();result.error("voice","Playback unavailable",null)}
    }
  }
  override fun onStop(){ stop(); super.onStop() }
}
