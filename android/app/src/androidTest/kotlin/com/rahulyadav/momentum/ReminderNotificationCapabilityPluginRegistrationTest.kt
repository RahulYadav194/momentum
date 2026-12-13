package com.rahulyadav.momentum

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.rahulyadav.momentum_notification_capability.ReminderNotificationCapabilityPlugin
import io.flutter.embedding.engine.FlutterEngine
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ReminderNotificationCapabilityPluginRegistrationTest {
    @Test
    fun foregroundAndHeadlessEnginesRegisterCapabilityPlugin() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            val foregroundEngine = FlutterEngine(context.applicationContext)
            val headlessEngine = FlutterEngine(context.applicationContext)

            try {
                assertTrue(
                    foregroundEngine.plugins.has(
                        ReminderNotificationCapabilityPlugin::class.java,
                    ),
                )
                assertTrue(
                    headlessEngine.plugins.has(
                        ReminderNotificationCapabilityPlugin::class.java,
                    ),
                )
            } finally {
                foregroundEngine.destroy()
                headlessEngine.destroy()
            }
        }
    }
}
