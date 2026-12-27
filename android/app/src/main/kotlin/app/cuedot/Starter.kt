package app.cuedot

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Starts the counting again after the phone was restarted, and after a new version of Cuedot was installed. */
class Starter : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            Watcher.start(context)
        }
    }
}
