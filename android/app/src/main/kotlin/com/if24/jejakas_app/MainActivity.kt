package com.if24.jejakas_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.launch
import androidx.credentials.CredentialManager
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.if24.jejakas_app.firebase.FirebaseAuthHandler

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.if24.jejakas_app/auth"
    private val authHandler: FirebaseAuthHandler by lazy {
        FirebaseAuthHandler(this)
    }
    private val credentialManager: CredentialManager by lazy {
        CredentialManager.create(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "signInWithGoogle" -> {
                        launchCredentialManager(result)
                    }
                    "signInWithEmail" -> {
                        val email = call.argument<String>("email")
                        val password = call.argument<String>("password")

                        if (email == null || password == null) {
                            result.error("INVALID_ARGS", "Email or Password cannot be null.", null)
                        } else {
                            authHandler.handleEmailSignIn(email, password, result)
                        }
                    }
                    "signUpWithEmail" -> {
                        val name = call.argument<String>("name")
                        val age = call.argument<Int>("age")
                        val email = call.argument<String>("email")
                        val phone = call.argument<String>("phone")
                        val password = call.argument<String>("password")

                        if (name == null || age == null || email == null || phone == null || password == null) {
                            result.error("INVALID_ARGS", "One or more argument are null.", null)
                        } else {
                            authHandler.handleEmailSignUp(name, age, email, phone, password, result)
                        }
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
    }
    private fun launchCredentialManager(channelResult: MethodChannel.Result) {
        lifecycleScope.launch {
            try {
                val googleIdOption = GetGoogleIdOption.Builder()
                    .setServerClientId(getString(R.string.default_web_client_id))
                    .setFilterByAuthorizedAccounts(false)
                    .build()

                val request = GetCredentialRequest.Builder()
                    .addCredentialOption(googleIdOption)
                    .build()

                val response = credentialManager.getCredential(this@MainActivity, request)
                authHandler.handleSignIn(response.credential, channelResult)
            } catch (e: GetCredentialException) {
                if (e is GetCredentialCancellationException) {
                    channelResult.error("USER_CANCELED", "Sign-in was canceled by the user.", null)
                } else {
                    channelResult.error("GET_CREDENTIAL_FAILED", e.localizedMessage, e.type)
                }
            } catch (e: Exception) {
                channelResult.error("UNKNOWN_ERROR", e.localizedMessage, null)
            }
        }
    }
}

