package com.if24.jejakas_app.firebase

import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.firestore.FirebaseFirestore
import io.flutter.plugin.common.MethodChannel

class FirestoreHandler {
    private val db = FirebaseFirestore.getInstance()

    fun saveUserData(
        uid: String,
        name: String,
        age: Int,
        email: String,
        phone: String,
        result: MethodChannel.Result
    ) {
        val user = hashMapOf(
            "uid" to uid,
            "name" to name,
            "age" to age,
            "email" to email,
            "phone" to phone,
            "created_at" to System.currentTimeMillis()
        )

        db.collection("users").document(uid)
            .set(user)
            .addOnSuccessListener {
                result.success(true)
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_SAVE_FAILED", e.message, null)
            }
    }

    fun fetchUserData(result: MethodChannel.Result) {
        val user = FirebaseAuth.getInstance().currentUser
        if (user == null) {
            result.error("USER_NOT_LOGGED_IN", "No user login at the moment", null)
            return
        }
        db.collection("users").document(user.uid)
            .get()
            .addOnSuccessListener { document ->
                if (document != null && document.exists()) {
                    val isEmailUser = user.providerData.any { it.providerId == "password" }
                    val response = mapOf(
                        "isNewUser" to false,
                        "userData" to document.data,
                        "isEmailUser" to isEmailUser
                    )
                    result.success(response)
                } else {
                    result.error("USER_DATA_NOT_FOUND", "User data didn't exist", null)
                }
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_FETCH_FAILED", e.message, null)
            }
    }
    
    fun updateUserData(dataToUpdate: Map<String, Any>, result: MethodChannel.Result) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            result.error("USER_NOT_LOGGED_IN", "Tidak ada user yang login.", null)
            return
        }
        db.collection("users").document(uid)
            .update(dataToUpdate)
            .addOnSuccessListener {
                result.success(true)
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_UPDATE_FAILED", e.message, null)
            }
    }

    fun checkAndCreateUserProfile(user: FirebaseUser, result: MethodChannel.Result) {
        val userDocRef = db.collection("users").document(user.uid)
        val isEmailUser = user.providerData.any { it.providerId == "password" }
        userDocRef.get()
            .addOnSuccessListener { document ->
                if (document.exists()) {
                    val response = mapOf(
                        "isNewUser" to false,
                        "userData" to document.data,
                        "isEmailUser" to isEmailUser
                    )
                    result.success(response)
                } else {
                    val newUser = hashMapOf(
                        "uid" to user.uid,
                        "name" to user.displayName,
                        "email" to user.email,
                        "age" to null,
                        "phone" to null,
                        "profile_picture_base64" to null,
                        "created_at" to System.currentTimeMillis()
                    )

                    userDocRef.set(newUser)
                        .addOnSuccessListener {
                            val response = mapOf(
                                "isNewUser" to true,
                                "userData" to newUser,
                                "isEmailUser" to isEmailUser
                            )
                            result.success(response)
                        }
                        .addOnFailureListener { e ->
                            result.error("FIRESTORE_SAVE_FAILED", "Gagal membuat profil dasar: ${e.message}", null)
                        }
                }
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_CHECK_FAILED", "Gagal memeriksa profil: ${e.message}", null)
            }
    }
}