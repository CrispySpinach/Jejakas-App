package com.if24.jejakas_app.firebase

import android.app.Activity
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.GoogleAuthProvider
import androidx.credentials.Credential
import androidx.credentials.CustomCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.plugin.common.MethodChannel

class FirebaseAuthHandler (private val activity: Activity) {
    private val auth: FirebaseAuth = FirebaseAuth.getInstance()
    private val firestoreHandler = FirestoreHandler()

    private fun packageUserData(user: FirebaseUser): Map<String, Any?> {
        return mapOf(
            "uid" to user.uid,
            "displayName" to user.displayName,
            "email" to user.email,
            "PhotoURL" to user.photoUrl?.toString()
        )
    }

    fun handleEmailSignIn(email: String, pass: String, result: MethodChannel.Result) {
        auth.signInWithEmailAndPassword(email, pass)
            .addOnCompleteListener(activity) { task ->
                if (task.isSuccessful) {
                    val user = auth.currentUser!!
                    result.success(packageUserData(user))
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

    private fun firebaseAuthWithGoogle(idToken: String, result: MethodChannel.Result) {
        val credential = GoogleAuthProvider.getCredential(idToken, null)
        auth.signInWithCredential(credential)
            .addOnCompleteListener(activity) { task ->
                if (task.isSuccessful) {
                    val user = auth.currentUser!!
                    result.success(packageUserData(user))
                } else {
                    result.error("FIREBASE_AUTH_FAILED", task.exception?.message ?: "Unknown error", null)
                }
            }
    }
}