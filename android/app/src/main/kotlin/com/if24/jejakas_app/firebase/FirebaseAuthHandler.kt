package com.if24.jejakas_app.firebase

import android.app.Activity
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.auth.EmailAuthProvider
import androidx.credentials.Credential
import androidx.credentials.CustomCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.gms.tasks.Tasks
import io.flutter.plugin.common.MethodChannel

class FirebaseAuthHandler (private val activity: Activity) {
    private val auth: FirebaseAuth = FirebaseAuth.getInstance()
    private val firestoreHandler = FirestoreHandler()

    fun handleEmailSignIn(email: String, pass: String, result: MethodChannel.Result) {
        auth.signInWithEmailAndPassword(email, pass)
            .addOnCompleteListener(activity) { task ->
                if (task.isSuccessful) {
                    firestoreHandler.fetchUserData(result)
                } else {
                    val exception = task.exception
                    result.error("SIGN_IN_FAILED", exception?.message ?: "An unknown error occurred.", null)
                }
            }
    }

    fun handleSignIn(credential: Credential, result: MethodChannel.Result) {
        if (credential is CustomCredential && credential.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL) {
            try {
                val googleIdTokenCredential = GoogleIdTokenCredential.createFrom(credential.data)
                val idToken = googleIdTokenCredential.idToken
                firebaseAuthWithGoogle(idToken, result)
            } catch (e: Exception) {
                result.error("CREDENTIAL_PARSING_FAILED", "Failed to parse Google ID Token: ${e.localizedMessage}", null)
            }
        } else {
            result.error("CREDENTIAL_TYPE_MISMATCH", "Credential is not of type Google ID.", null)
        }
    }

    fun handleEmailSignUp(
        name: String,
        age: Int,
        email: String,
        phone: String,
        pass: String,
        result: MethodChannel.Result
    ) {
        auth.createUserWithEmailAndPassword(email, pass)
            .addOnCompleteListener(activity) { task ->
                if (task.isSuccessful) {
                    val user = auth.currentUser
                    if (user != null) {
                        firestoreHandler.saveUserData(
                            uid = user.uid,
                            name = name,
                            age = age,
                            email = email,
                            phone = phone,
                            result = result
                        )
                    } else {
                        result.error("USER_NULL", "User is null after creation.", null)
                    }
                } else {
                    val  exception = task.exception
                    result.error(
                        "SIGN_UP_FAILED",
                        exception?.message ?: "An unknown error occurred.",
                        null
                    )
                }
            }
    }

    fun handleUpdateCredential(
        currentPass: String,
        newEmail: String?,
        newPass: String?,
        result: MethodChannel.Result
    ) {
        val user = auth.currentUser
        if (user == null || user.email == null) {
            result.error("USER_NOT_FOUND", "Pengguna tidak ditemukan atau tidak memiliki email.", null)
            return
        }
        val credential = EmailAuthProvider.getCredential(user.email!!, currentPass)
        user.reauthenticate(credential)
            .addOnCompleteListener { reauthTask ->
                if (!reauthTask.isSuccessful) {
                    result.error("REAUTH_FAILED", "Password saat ini salah.", reauthTask.exception?.message)
                    return@addOnCompleteListener
                }
                val emailTask = if (newEmail != null && newEmail.isNotEmpty()) {
                    user.verifyBeforeUpdateEmail(newEmail)
                } else {
                    Tasks.forResult(null)
                }
                emailTask.addOnCompleteListener { emailTaskResult ->
                    if (!emailTaskResult.isSuccessful) {
                        result.error("EMAIL_UPDATE_FAILED", "Gagal memperbarui email.", emailTaskResult.exception?.message)
                        return@addOnCompleteListener
                    }
                    val passTask = if (newPass != null && newPass.isNotEmpty()) {
                        user.updatePassword(newPass)
                    } else {
                        Tasks.forResult(null)
                    }
                    passTask.addOnCompleteListener { passTaskResult ->
                        if (!passTaskResult.isSuccessful) {
                            result.error("PASSWORD_UPDATE_FAILED", "Gagal memperbarui password.", passTaskResult.exception?.message)
                            return@addOnCompleteListener
                        }
                        result.success(true)
                    }
                }
            }
    }

    fun handleSignOut(result: MethodChannel.Result) {
        try {
            auth.signOut()
            result.success(true)
        } catch (e: Exception) {
            result.error("SIGN_OUT_FAILED", e.message, null)
        }
    }

    private fun firebaseAuthWithGoogle(idToken: String, result: MethodChannel.Result) {
        val credential = GoogleAuthProvider.getCredential(idToken, null)
        auth.signInWithCredential(credential)
            .addOnCompleteListener(activity) { task ->
                if (task.isSuccessful) {
                    val user = auth.currentUser!!
                    firestoreHandler.checkAndCreateUserProfile(user, result)
                } else {
                    result.error("FIREBASE_AUTH_FAILED", task.exception?.message ?: "Unknown error", null)
                }
            }
    }
}