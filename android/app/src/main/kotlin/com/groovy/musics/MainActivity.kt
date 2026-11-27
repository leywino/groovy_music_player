package com.groovy.musics

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var mediaBridge: MediaBridge? = null
    private val equalizerBridge = EqualizerBridge()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        mediaBridge = MediaBridge(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MediaBridge.CHANNEL)
            .setMethodCallHandler(mediaBridge)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EqualizerBridge.CHANNEL)
            .setMethodCallHandler(equalizerBridge)
    }

    override fun onDestroy() {
        equalizerBridge.release()
        super.onDestroy()
    }
}
