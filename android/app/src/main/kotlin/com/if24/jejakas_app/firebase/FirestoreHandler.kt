package com.if24.jejakas_app.firebase

import android.app.Activity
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
}