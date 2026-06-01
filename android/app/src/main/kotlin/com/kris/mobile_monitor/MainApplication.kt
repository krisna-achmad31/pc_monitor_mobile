package com.kris.mobile_monitor

import android.app.Application
import com.facebook.drawee.backends.pipeline.Fresco

class MainApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Inisialisasi wajib untuk UI Tuya
        Fresco.initialize(this)
    }
}