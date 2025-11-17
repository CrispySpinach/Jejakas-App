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
import com.if24.jejakas_app.OcrHandler
import com.if24.jejakas_app.firebase.FirebaseAuthHandler
import com.if24.jejakas_app.firebase.FirestoreHandler

class MainActivity : FlutterActivity() {
    companion object {
        private const val AUTH_CHANNEL = "com.if24.jejakas_app/auth"
        private const val DB_CHANNEL = "com.if24.jejakas_app/db"
        private const val OCR_CHANNEL = "com.if24.jejakas_app/ocr"
    }
    private val authHandler: FirebaseAuthHandler by lazy {
        FirebaseAuthHandler(this)
    }

    private val firestoreHandler: FirestoreHandler by lazy {
        FirestoreHandler()
    }

    private val ocrHandler: OcrHandler by lazy {
        OcrHandler(this)
    }
    private val credentialManager: CredentialManager by lazy {
        CredentialManager.create(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OCR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scanReceipt" -> {
                        val imagePath = call.argument<String>("imagePath")
                        if (imagePath != null) {
                            ocrHandler.recognizeTextFromImage(imagePath, result)
                        } else {
                            result.error("INVALID_ARGS", "imagePath tidak boleh null.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DB_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getUserData" -> firestoreHandler.fetchUserData(result)
                    "updateUserData" -> {
                        val data = call.argument<Map<String, Any>>("data")
                        if (data != null) {
                            firestoreHandler.updateUserData(data, result)
                        } else {
                            result.error("INVALID_ARGS", "Data tidak boleh null", null)
                        }
                    }
                    "saveTransaction" -> {
                        val data = call.argument<Map<String, Any>>("data")
                        if (data != null) {
                            firestoreHandler.saveTransaction(data, result)
                        } else {
                            result.error("INVALID_ARGS", "Data transaksi tidak boleh null", null)
                        }
                    }
                    "getTransactions" -> {
                        val year = call.argument<Int>("year")
                        val month = call.argument<Int>("month")
                        if (year != null && month != null) {
                            firestoreHandler.getTransactionsForMonth(year, month, result)
                        } else {
                            result.error("INVALID_ARGS", "Tahun atau bulan tidak boleh null", null)
                        }
                    }
                    "updateTransaction" -> {
                        val data = call.argument<Map<String, Any>>("data")
                        if (data != null) {
                            firestoreHandler.updateTransaction(data, result)
                        } else {
                            result.error("INVALID_ARGUMENT", "Data tidak boleh null", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTH_CHANNEL)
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
                    "updateCredentials" -> {
                        val currentPass = call.argument<String>("currentPassword")
                        val newEmail = call.argument<String>("newEmail")
                        val newPass = call.argument<String>("newPassword")

                        if (currentPass == null) {
                            result.error("INVALID_ARGS", "Password saat ini tidak boleh null.", null)
                        } else {
                            authHandler.handleUpdateCredential(currentPass, newEmail, newPass, result)
                        }
                    }
                    "signOut" -> authHandler.handleSignOut(result)
                    else -> result.notImplemented()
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

