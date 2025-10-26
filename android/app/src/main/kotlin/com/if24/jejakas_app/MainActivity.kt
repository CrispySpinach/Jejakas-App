package com.if24.jejakas_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.if24.jejakas_app.firebase.FirebaseAuthHandler
import com.if24.jejakas_app.firebase.FirestoreHandler

class MainActivity : FlutterActivity() {
    private val channel = "com.if24.jejakas_app/auth"
    private lateinit var authHandler: FirebaseAuthHandler
    private lateinit var firestoreHandler: FirestoreHandler

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        authHandler = FirebaseAuthHandler(this)
        firestoreHandler = FirestoreHandler()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                }
            }
    }
}

