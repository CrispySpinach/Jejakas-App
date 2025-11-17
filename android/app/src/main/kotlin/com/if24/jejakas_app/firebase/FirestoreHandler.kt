package com.if24.jejakas_app.firebase

import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.firestore.Query
import com.google.firebase.firestore.FirebaseFirestore
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

class FirestoreHandler {
    private val db = FirebaseFirestore.getInstance()
    private val defaultCategories = listOf(
        mapOf("icon" to "🍜", "name" to "Makanan"),
        mapOf("icon" to "🧑‍🤝‍🧑", "name" to "Kehidupan sosial"),
        mapOf("icon" to "🚕", "name" to "Transportasi"),
        mapOf("icon" to "🖼️", "name" to "Kultur"),
        mapOf("icon" to "🏠", "name" to "Kebutuhan harian"),
        mapOf("icon" to "👕", "name" to "Pakaian"),
        mapOf("icon" to "💄", "name" to "Kecantikan"),
        mapOf("icon" to "🧘", "name" to "Kesehatan"),
        mapOf("icon" to "🎓", "name" to "Pendidikan"),
        mapOf("icon" to "🎁", "name" to "Hadiah"),
        mapOf("icon" to "📎", "name" to "Lainnya")
    )
    private val defaultAssets = listOf("Tunai", "Bank", "Kartu")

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
            "created_at" to System.currentTimeMillis(),
            "user_categories" to defaultCategories,
            "user_assets" to defaultAssets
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
                        "created_at" to System.currentTimeMillis(),
                        "user_categories" to defaultCategories,
                        "user_assets" to defaultAssets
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
                            result.error(
                                "FIRESTORE_SAVE_FAILED",
                                "Gagal membuat profil dasar: ${e.message}",
                                null
                            )
                        }
                }
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_CHECK_FAILED", "Gagal memeriksa profil: ${e.message}", null)
            }
    }

    fun saveTransaction(transactionData: Map<String, Any>, result: MethodChannel.Result) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            result.error("USER_NOT_LOGGED_IN", "Tidak ada pengguna yang login.", null)
            return
        }
        db.collection("users").document(uid).collection("transactions")
            .add(transactionData)
            .addOnSuccessListener {
                result.success(true)
            }
            .addOnFailureListener { e ->
                result.error("TRANSACTION_SAVE_FAILED", e.message, null)
            }
    }

    fun getTransactionsForMonth(year: Int, month: Int, result: MethodChannel.Result) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            result.error("USER_NOT_LOGGED_IN", "Tidak ada pengguna yang login.", null)
            return
        }

        val calendar = Calendar.getInstance()
        calendar.set(year, month - 1, 1, 0, 0, 0)
        calendar.set(Calendar.MILLISECOND, 0)
        val startTime = calendar.timeInMillis

        calendar.add(Calendar.MONTH, 1)
        val endTime = calendar.timeInMillis

        db.collection("users").document(uid).collection("transactions")
            .whereGreaterThanOrEqualTo("createdAt", startTime)
            .whereLessThan("createdAt", endTime)
            .orderBy("createdAt", Query.Direction.DESCENDING)
            .get()
            .addOnSuccessListener { querySnapshot ->
                val transactionsList = querySnapshot.documents.map { document ->
                    val data = document.data
                    data?.put("id", document.id)
                    data
                }
                result.success(transactionsList)
            }
            .addOnFailureListener { e ->
                result.error("FIRESTORE_FETCH_FAILED", e.message, null)
            }
    }

    fun updateTransaction(transactionData: Map<String, Any>, result: MethodChannel.Result) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            result.error("USER_NOT_LOGGED_IN", "Tidak ada pengguna yang login.", null)
            return
        }

        val transactionId = transactionData["id"] as? String
        if (transactionId == null) {
            result.error(
                "MISSING_TRANSACTION_ID",
                "ID Transaksi tidak ditemukan untuk update.",
                null
            )
            return
        }

        val dataToUpdate = transactionData.toMutableMap()
        dataToUpdate.remove("id")

        db.collection("users").document(uid).collection("transactions")
            .document(transactionId)
            .update(dataToUpdate)
            .addOnSuccessListener {
                result.success(true)
            }
            .addOnFailureListener { e ->
                result.error("TRANSACTION_UPDATE_FAILED", e.message, null)
            }
    }
}