package co.edu.umb.savorsync

import io.flutter.embedding.android.FlutterActivity

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val alias = "savorsync.session.v1"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("savorsync_avisos", "Avisos de SavorSync", NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "Me gusta, comentarios, seguidores, publicaciones y reservas"
                })
        }
    }

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(alias, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256).build())
            generateKey()
        }
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val prefs = getSharedPreferences("session_vault", MODE_PRIVATE)
        MethodChannel(engine.dartExecutor.binaryMessenger, "savorsync/session").setMethodCallHandler { call, reply ->
            try {
                when (call.method) {
                    "read" -> {
                        val encoded = prefs.getString("v1", null)
                        if (encoded == null) reply.success(null)
                        else {
                            val data = Base64.decode(encoded, Base64.NO_WRAP)
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
                            reply.success(String(cipher.doFinal(data, 12, data.size - 12), Charsets.UTF_8))
                        }
                    }
                    "write" -> {
                        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                        cipher.init(Cipher.ENCRYPT_MODE, key())
                        val data = cipher.iv + cipher.doFinal((call.arguments as String).toByteArray(Charsets.UTF_8))
                        check(prefs.edit().putString("v1", Base64.encodeToString(data, Base64.NO_WRAP)).commit())
                        reply.success(null)
                    }
                    "clear" -> {
                        check(prefs.edit().remove("v1").commit())
                        reply.success(null)
                    }
                    else -> reply.notImplemented()
                }
            } catch (_: Exception) {
                reply.error("SESSION_STORAGE", "No se pudo acceder a la sesión local", null)
            }
        }
    }
}
