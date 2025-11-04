package com.if24.jejakas_app

import android.content.Context
import android.graphics.BitmapFactory
import androidx.core.net.toUri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.regex.Pattern

class OcrHandler(private val context: Context) {

    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    fun recognizeTextFromImage(imagePath: String, result: MethodChannel.Result) {
        val image: InputImage
        try {
            val file = File(imagePath)
            if (!file.exists()) {
                result.error("FILE_NOT_FOUND", "File tidak ada di path: $imagePath", null)
                return
            }
            val bitmap = BitmapFactory.decodeFile(file.absolutePath)
            if (bitmap == null) {
                result.error("BITMAP_DECODE_FAILED", "Gagal men-decode gambar dari path: $imagePath", null)
                return
            }
            image = InputImage.fromBitmap(bitmap, 0)
        } catch (e: IOException) {
            result.error("IMAGE_LOAD_FAILED", "Gagal memuat gambar dari path: $imagePath", e.localizedMessage)
            return
        }

        recognizer.process(image)
            .addOnSuccessListener { visionText ->
                val extractedData = parseTextForResult(visionText.text)
                result.success(extractedData)
            }
            .addOnFailureListener { e ->
                result.error("OCR_FAILED", "ML Kit gagal memproses gambar.", e.localizedMessage)
            }
    }

    private fun getLargestNumberFromLine(line: String): Double? {
        val numberRegex = Pattern.compile("([\\d.,]+)").matcher(line)
        var largestNumber = 0.0
        var found = false
        while (numberRegex.find()) {
            found = true
            val numberStr = numberRegex.group(1)?.replace(".", "")?.replace(",", "")
            val currentNumber = numberStr?.toDoubleOrNull() ?: 0.0
            if (currentNumber > largestNumber) {
                largestNumber = currentNumber
            }
        }
        return if (found) largestNumber else null
    }

    private fun parseTextForResult(fullText: String): Map<String, Any?> {
        var totalAmount: Double? = null
        var transactionDate: String? = null
        val lines = fullText.split("\n")
        val dateFormats = listOf(
            SimpleDateFormat("dd MMMM yyyy", Locale.Builder().setLanguage("id").setRegion("ID").build()),
            SimpleDateFormat("dd/MM/yyyy", Locale.getDefault()),
            SimpleDateFormat("dd-MM-yyyy", Locale.getDefault())
        )
        for (line in lines) {
            if (transactionDate != null) break
            for (format in dateFormats) {
                try {
                    val cleanLine = line.replace(Regex("(?i)^\\w+,\\s*"), "")
                    val date = format.parse(cleanLine)
                    if (date != null) {
                        transactionDate = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault()).format(date)
                        break
                    }
                } catch (e: Exception) { }
            }
        }

        var totalBelanja: Double? = null
        var totalBiasa: Double? = null
        var totalTunai: Double? = null

        for (line in lines) {
            val lowerLine = line.lowercase()
            // Abaikan baris yang pasti salah
            if (lowerLine.contains("kembali")) continue

            val largestInLine = getLargestNumberFromLine(line)
            if (largestInLine == null || largestInLine <= 0.0) continue

            if (lowerLine.contains("total belanja")) {
                totalBelanja = largestInLine
            } else if (lowerLine.contains("total") && !lowerLine.contains("item")) {
                totalBiasa = largestInLine
            } else if (lowerLine.contains("tunai")) {
                totalTunai = largestInLine
            }
        }

        totalAmount = totalBelanja ?: totalBiasa ?: totalTunai

        if (totalAmount == null) {
            for (line in lines) {
                if (line.trim().startsWith("Rp.")) {
                    val number = getLargestNumberFromLine(line)
                    if (number != null && number > (totalAmount ?: 0.0)) {
                        totalAmount = number
                    }
                }
            }
        }

        return mapOf(
            "total" to totalAmount,
            "date" to transactionDate,
            "full_text" to fullText
        )
    }
}