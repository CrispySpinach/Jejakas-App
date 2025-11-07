package com.if24.jejakas_app

import android.content.Context
import android.graphics.BitmapFactory
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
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
                result.error(
                    "BITMAP_DECODE_FAILED",
                    "Gagal men-decode gambar dari path: $imagePath",
                    null
                )
                return
            }
            image = InputImage.fromBitmap(bitmap, 0)
        } catch (e: Exception) {
            result.error(
                "IMAGE_LOAD_FAILED",
                "Gagal memuat gambar dari path: $imagePath",
                e.localizedMessage
            )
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

    private fun parseTextForResult(fullText: String): Map<String, Any?> {
        var totalAmount: Double? = null
        var transactionDate: String? = null
        val lines = fullText.split("\n")

        val datePatterns = mapOf(
            Regex("\\b(\\d{1,2}\\s+\\w+\\s+\\d{4})\\b") to
                    SimpleDateFormat("dd MMMM yyyy", Locale("id", "ID")),
            Regex("\\b(\\d{2}/\\d{2}/\\d{4})\\b") to
                    SimpleDateFormat("dd/MM/yyyy", Locale.getDefault()),
            Regex("\\b(\\d{2}-\\d{2}-\\d{4})\\b") to
                    SimpleDateFormat("dd-MM-yyyy", Locale.getDefault()),
            Regex("\\b(\\d{2}[.]\\d{2}[.]\\d{2,4})\\b") to
                    SimpleDateFormat("dd.MM.yy", Locale.getDefault())
        )
        val finalDateFormat = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())

        loop@ for (line in lines) {
            for ((pattern, format) in datePatterns) {
                val match = pattern.find(line)
                if (match != null) {
                    try {
                        val dateString = match.groupValues[1]
                        val parsedDate = format.parse(dateString)
                        if (parsedDate != null) {
                            transactionDate = finalDateFormat.format(parsedDate)
                            break@loop
                        }
                    } catch (_: Exception) { /* ignore parse errors */
                    }
                }
            }
        }

        val numberRegex = Regex("""\(?\d{1,3}(?:[.,]\d{3})*(?:[.,]\d+)?\)?|\(?\d{4,}\)?""")

        data class NumCandidate(val index: Int, val value: Double)

        val candidates = mutableListOf<NumCandidate>()

        for ((idx, line) in lines.withIndex()) {
            for (m in numberRegex.findAll(line)) {
                val raw = m.value.trim()
                if (raw.startsWith("(") && raw.endsWith(")")) continue

                val digitsOnly = raw.replace("[^0-9]".toRegex(), "")
                if (digitsOnly.isEmpty()) continue

                if (digitsOnly.length > 12) continue

                // Parse to double
                val value = try {
                    digitsOnly.toDouble()
                } catch (_: Exception) {
                    continue
                }

                if (value >= 1000.0) {
                    candidates.add(NumCandidate(idx, value))
                }
            }
        }

        // If no candidates, return null total
        if (candidates.isEmpty()) {
            return mapOf(
                "total" to null,
                "date" to transactionDate,
                "full_text" to fullText
            )
        }

        // Find last index where a discount/voucher keyword appears (we want totals AFTER this)
        val paymentKeywords =
            listOf("tunai", "kembali", "bayar", "cash", "change", "debit", "kredit", "kembalian")

        val validCandidates = candidates.filterNot { c ->
            val line = lines[c.index].lowercase()
            val prevLine = if (c.index > 0) lines[c.index - 1].lowercase() else ""

            paymentKeywords.any { kw -> line.contains(kw) } ||
                    paymentKeywords.any { kw -> prevLine.contains(kw) }
        }
        if (validCandidates.isEmpty()) {
            return mapOf(
                "total" to null, // Tidak ada total valid yang ditemukan
                "date" to transactionDate,
                "full_text" to fullText
            )
        }

        val totalKeywords = listOf("total", "harga jual", "tagihan")
        val ignoreKeywords = listOf("diskon", "voucher", "potongan")

        val lastIgnoreIndex = lines.indices
            .filter { i -> ignoreKeywords.any { kw -> lines[i].lowercase().contains(kw) } }
            .maxOrNull() ?: -1

        val postDiscountCandidates = validCandidates.filter { it.index >= lastIgnoreIndex }

        val keywordCandidates = validCandidates.filter { c ->
            val line = lines[c.index].lowercase()
            val prevLine = if (c.index > 0) lines[c.index - 1].lowercase() else ""
            val nextLine = if (c.index < lines.size - 1) lines[c.index + 1].lowercase() else ""

            totalKeywords.any { kw -> line.contains(kw) } ||
                    ((c.index > 0) && totalKeywords.any { kw -> prevLine.contains(kw) }) ||
                    ((c.index < lines.size - 1) && totalKeywords.any { kw -> nextLine.contains(kw) })
        }

            // Choose winner:
        val winner = when {
            keywordCandidates.isNotEmpty() -> keywordCandidates.last()
            postDiscountCandidates.isNotEmpty() -> postDiscountCandidates.maxByOrNull { it.index }!!
            else -> validCandidates.maxByOrNull { it.index }!!
        }

        totalAmount = winner.value

        return mapOf(
            "total" to totalAmount,
            "date" to transactionDate,
            "full_text" to fullText
        )
    }
}