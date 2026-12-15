package kz.solevault.solevault

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "solevault/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "derive" -> {
                        val password = call.argument<String>("password")!!.toCharArray()
                        val salt = Base64.decode(call.argument<String>("salt"), Base64.NO_WRAP)
                        worker.execute {
                            val spec = PBEKeySpec(password, salt, 600000, 256)
                            try {
                                val bytes = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                                    .generateSecret(spec).encoded
                                main.post { result.success(Base64.encodeToString(bytes, Base64.NO_WRAP)) }
                            } catch (e: Exception) {
                                main.post { result.error("derive", "Unavailable", null) }
                            } finally {
                                spec.clearPassword()
                                password.fill('\u0000')
                            }
                        }
                    }
                    "photo" -> {
                        if (pending != null) {
                            result.error("busy", "Busy", null)
                        } else {
                            pending = result
                            try {
                                val camera = call.arguments == true
                                val intent = if (camera) Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                                else Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = "image/*"
                                }
                                startActivityForResult(intent, if (camera) 4501 else 4502)
                            } catch (e: Exception) {
                                pending = null
                                result.error("photo", "No handler", null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Android result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != 4501 && requestCode != 4502) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val reply = pending ?: return
        pending = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            reply.success(null)
            return
        }
        worker.execute {
            try {
                val bitmap = if (requestCode == 4501) {
                    if (android.os.Build.VERSION.SDK_INT >= 33) {
                        data.getParcelableExtra("data", Bitmap::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        data.getParcelableExtra<Bitmap>("data")
                    }
                }
                else {
                    val uri = requireNotNull(data.data)
                    val opt = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, opt) }
                    while (maxOf(opt.outWidth, opt.outHeight) / opt.inSampleSize > 768) opt.inSampleSize *= 2
                    opt.inJustDecodeBounds = false
                    contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, opt) }
                }
                val image = requireNotNull(bitmap)
                val stream = ByteArrayOutputStream()
                image.compress(Bitmap.CompressFormat.JPEG, 85, stream)
                main.post { reply.success(stream.toByteArray()) }
            } catch (e: Exception) {
                main.post { reply.error("photo", "Decode error", null) }
            }
        }
    }
    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
