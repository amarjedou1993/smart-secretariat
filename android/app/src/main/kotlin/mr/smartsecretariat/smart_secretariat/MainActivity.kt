package mr.smartsecretariat.smart_secretariat

import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        askForFullSpeed()
    }

    override fun onResume() {
        super.onResume()
        askForFullSpeed()
    }

    /**
     * Many phones keep an app at 60 images a second while their screen, and
     * their browser, run at 90 or 120. Asks for the fastest mode at the size
     * the screen has now; the system still slows down to save the battery.
     */
    private fun askForFullSpeed() {
        val screen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay
        } ?: return
        val now = screen.mode
        val best = screen.supportedModes
            .filter {
                it.physicalWidth == now.physicalWidth &&
                    it.physicalHeight == now.physicalHeight
            }
            .maxByOrNull { it.refreshRate } ?: return
        if (window.attributes.preferredDisplayModeId == best.modeId) return
        window.attributes = window.attributes.apply {
            preferredDisplayModeId = best.modeId
        }
    }
}
