package com.nbhub.nb_hub_mobile

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Actividad principal. El canal `com.nbhub/suite` solo consulta y abre los
 * paquetes de la suite declarados en `<queries>` del manifiesto.
 */
class MainActivity : FlutterActivity() {
    private val suite = setOf(
        "com.nbbooks.nb_books_mobile",
        "com.nb.selfcare",
        "com.nbsound.nb_sound_mobile",
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nbhub/suite")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "instaladas" -> {
                        val pedidos = (call.arguments as? List<*>)?.filterIsInstance<String>().orEmpty()
                        result.success(pedidos.filter { it in suite && instalada(it) })
                    }
                    "abrir" -> {
                        val paquete = call.arguments as? String
                        val intent = paquete?.takeIf { it in suite }
                            ?.let { packageManager.getLaunchIntentForPackage(it) }
                        result.success(iniciar(intent))
                    }
                    "enlace" -> {
                        val url = (call.arguments as? String)?.takeIf { it.startsWith("https://") }
                        result.success(iniciar(url?.let { Intent(Intent.ACTION_VIEW, Uri.parse(it)) }))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun instalada(paquete: String): Boolean = try {
        packageManager.getPackageInfo(paquete, 0)
        true
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    private fun iniciar(intent: Intent?): Boolean {
        if (intent == null) return false
        return try {
            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
