package com.airgap.airgap

import android.util.Log
import com.google.firebase.Firebase
import com.google.firebase.ai.GenerativeModel
import com.google.firebase.ai.InferenceMode
import com.google.firebase.ai.OnDeviceConfig
import com.google.firebase.ai.OnDeviceModelOption
import com.google.firebase.ai.ai
import com.google.firebase.ai.annotations.Generable
import com.google.firebase.ai.annotations.Guide
import com.google.firebase.ai.ondevice.FirebaseAIOnDevice
import com.google.firebase.ai.ondevice.OnDeviceModelStatus
import com.google.firebase.ai.type.GenerativeBackend
import com.google.firebase.ai.type.ThinkingLevel
import com.google.firebase.ai.type.generationConfig
import com.google.firebase.ai.type.thinkingConfig
import com.google.firebase.ai.type.PublicPreviewAPI
import com.google.firebase.ai.type.Tool
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull

private const val TAG = "AIRGAP"
private val lenientJson = Json { ignoreUnknownKeys = true }

/**
 * Native side of the typed bridge. AI calls run on Dispatchers.IO; replies are
 * delivered on the main thread.
 *
 * PRIVACY INVARIANT: local-context items are only ever appended to a prompt that
 * is executed with ONLY_ON_DEVICE. Any request that can reach the cloud uses a
 * context-free prompt. This makes the "not included in any cloud prompt" claim
 * true by construction rather than by convention.
 */
@OptIn(PublicPreviewAPI::class)
class HybridAiHandler : MethodChannel.MethodCallHandler {
    private val job = SupervisorJob()
    private val scope = CoroutineScope(Dispatchers.IO + job)

    /** Called from the activity lifecycle so in-flight work does not outlive it. */
    fun dispose() {
        job.cancel()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkStatus" -> scope.launch {
                runCatching { statusMap() }.reply(result)
            }

            "downloadModel" -> scope.launch {
                runCatching {
                    withTimeout(DOWNLOAD_TIMEOUT_MS) {
                        FirebaseAIOnDevice.download().collect { Log.d(TAG, "download: $it") }
                    }
                    statusMap()
                }.reply(result)
            }

            "warmUp" -> scope.launch {
                runCatching {
                    val model = buildModel(
                        mode = InferenceMode.ONLY_ON_DEVICE,
                        modelName = call.argument<String>("cloudModelName") ?: DEFAULT_MODEL,
                        category = modelCategory(call.argument<String>("onDeviceCategory")),
                        useGrounding = false,
                    )
                    model.onDeviceExtension?.warmUp()
                    mapOf<String, Any>("ok" to true)
                }.reply(result)
            }

            "generate" -> {
                val text = call.argument<String>("text").orEmpty()
                if (text.isBlank()) {
                    result.error("INVALID_INPUT", "Text is empty", null)
                    return
                }
                val args = GenerateArgs(
                    text = text,
                    modeName = call.argument<String>("mode").orEmpty(),
                    userMode = call.argument<String>("userMode")
                        ?: call.argument<String>("mode").orEmpty(),
                    deepCheck = call.argument<Boolean>("deepCheck") == true,
                    consentGranted = call.argument<Boolean>("consentGranted") == true,
                    localContext = call.argument<List<String>>("localContext") ?: emptyList(),
                    cloudModelName = call.argument<String>("cloudModelName") ?: DEFAULT_MODEL,
                    onDeviceCategory = call.argument<String>("onDeviceCategory") ?: "STABLE",
                    promptVersion = call.argument<String>("promptVersion") ?: "v1",
                )
                // Metadata only. Message text and local context values are never logged.
                Log.d(
                    TAG,
                    "generate req mode=${args.modeName} userMode=${args.userMode} " +
                        "deep=${args.deepCheck} consent=${args.consentGranted} " +
                        "contextCount=${args.localContext.size} textLen=${args.text.length} " +
                        "model=${args.cloudModelName} category=${args.onDeviceCategory} " +
                        "prompt=${args.promptVersion}",
                )
                scope.launch {
                    // Reply before the Dart-side timeout so no call is left hanging.
                    runCatching {
                        withTimeout(GENERATE_TIMEOUT_MS) { generateMap(args) }
                    }.reply(result)
                }
            }

            else -> result.notImplemented()
        }
    }

    private suspend fun <T> Result<T>.reply(result: MethodChannel.Result) {
        // NonCancellable is required: a withTimeout cancellation would otherwise
        // cancel this withContext too, leaving Dart waiting for its own timeout.
        onSuccess {
            Log.d(TAG, "reply success")
            withContext(NonCancellable + Dispatchers.Main) { result.success(it) }
        }
        onFailure {
            val message = it.message ?: "Unknown native error"
            val code = errorCode(message)
            // Never log the raw message: SDK errors can embed prompt text.
            Log.e(
                TAG,
                "reply error code=$code detailLen=${message.length} " +
                    "type=${it::class.simpleName} at=${it.stackTrace.firstOrNull()}",
            )
            withContext(NonCancellable + Dispatchers.Main) {
                result.error(code, message, null)
            }
        }
    }

    private fun errorCode(message: String): String = when {
        message.contains("CONSENT_REQUIRED", ignoreCase = true) -> "CONSENT_REQUIRED"
        message.contains("PRIVATE_MODE_DEEP_CHECK", ignoreCase = true) ->
            "PRIVATE_MODE_DEEP_CHECK"
        message.contains("Timed out", ignoreCase = true) -> "TIMEOUT"
        message.contains("BUSY", ignoreCase = true) -> "BUSY"
        message.contains("APP CHECK", ignoreCase = true) ||
            message.contains("appcheck", ignoreCase = true) ||
            message.contains("attestation failed", ignoreCase = true) -> "APP_CHECK"

        message.contains("NO_VERDICT", ignoreCase = true) -> "NO_VERDICT"
        message.contains("QUOTA", ignoreCase = true) || message.contains("403") -> "QUOTA"
        // Only the explicit private-mode refusal is an UNSUPPORTED result. A
        // generic UNAVAILABLE from a cloud call must not claim nothing was sent.
        message.contains("Private mode blocked", ignoreCase = true) -> "UNSUPPORTED"
        message.contains("UNAVAILABLE", ignoreCase = true) -> "SERVICE_UNAVAILABLE"

        message.contains("AICore", ignoreCase = true) ||
            message.contains("601") || message.contains("606") -> "AICORE"

        else -> "AI_ERROR"
    }

    /** OnDeviceModelStatus has no useful toString; map the known instances. */
    private fun statusName(status: OnDeviceModelStatus) = when {
        status === OnDeviceModelStatus.AVAILABLE -> "AVAILABLE"
        status === OnDeviceModelStatus.DOWNLOADABLE -> "DOWNLOADABLE"
        status === OnDeviceModelStatus.DOWNLOADING -> "DOWNLOADING"
        else -> "UNAVAILABLE"
    }

    private suspend fun statusMap(): Map<String, Any> {
        val status = statusName(FirebaseAIOnDevice.checkStatus())
        return mapOf(
            "status" to status,
            "message" to "checkStatus returned $status",
            "available" to (status == "AVAILABLE"),
        )
    }

    private fun modelCategory(value: String?): OnDeviceModelOption = when (value) {
        "PREVIEW" -> OnDeviceModelOption.PREVIEW
        "PREVIEW_FAST" -> OnDeviceModelOption.PREVIEW_FAST
        "STABLE" -> OnDeviceModelOption.STABLE
        else -> OnDeviceModelOption.STABLE
    }

    private fun modeFromWire(value: String): InferenceMode = when (value) {
        "ONLY_ON_DEVICE" -> InferenceMode.ONLY_ON_DEVICE
        "PREFER_IN_CLOUD" -> InferenceMode.PREFER_IN_CLOUD
        "ONLY_IN_CLOUD" -> InferenceMode.ONLY_IN_CLOUD
        else -> InferenceMode.PREFER_ON_DEVICE
    }

    private fun modeToWire(mode: InferenceMode): String = when (mode) {
        InferenceMode.ONLY_ON_DEVICE -> "ONLY_ON_DEVICE"
        InferenceMode.PREFER_IN_CLOUD -> "PREFER_IN_CLOUD"
        InferenceMode.ONLY_IN_CLOUD -> "ONLY_IN_CLOUD"
        else -> "PREFER_ON_DEVICE"
    }

    private fun buildModel(
        mode: InferenceMode,
        modelName: String,
        category: OnDeviceModelOption,
        useGrounding: Boolean,
    ): GenerativeModel = Firebase.ai(
        backend = GenerativeBackend.googleAI(),
        // Short-lived, single-use App Check tokens. Required if replay protection is
        // enabled for Firebase AI Logic, and safe with baseline enforcement too.
        useLimitedUseAppCheckTokens = true,
    ).generativeModel(
        modelName = modelName,
        generationConfig = cloudGenerationConfig(mode, modelName),
        tools = if (useGrounding) listOf(Tool.googleSearch()) else null,
        onDeviceConfig = OnDeviceConfig(mode = mode, modelOption = category),
    )

    /**
     * Gemini models default to thinking mode when available. Setting LOW thinking
     * leaves room for the actual JSON answer and avoids token limit exhaustion.
     */
    private fun cloudGenerationConfig(mode: InferenceMode, modelName: String) =
        if (mode == InferenceMode.ONLY_ON_DEVICE) {
            null
        } else {
            generationConfig {
                thinkingConfig { thinkingLevel = ThinkingLevel.LOW }
                maxOutputTokens = 2048
            }
        }

    private fun basePrompt(text: String, promptVersion: String) = buildString {
        append("Prompt policy $promptVersion. ")
        append("You are a careful message triage assistant. ")
        append("Return a verdict with risk, reason, nextAction and confidence. ")
        append("Risk must be one of LIKELY_SCAM, SUSPICIOUS, LIKELY_LEGITIMATE, UNKNOWN. ")
        append("Message: ")
        append(text)
    }

    private fun privatePrompt(base: String, localContext: List<String>) = buildString {
        append(base)
        if (localContext.isNotEmpty()) {
            append(" Additional private local context: ")
            append(localContext.joinToString("; "))
            append(". Do not quote this context in the answer.")
        }
    }

    private suspend fun generateMap(args: GenerateArgs): Map<String, Any> {
        val statusValue = FirebaseAIOnDevice.checkStatus()
        val status = statusName(statusValue)
        val localAvailable = statusValue === OnDeviceModelStatus.AVAILABLE
        val requested = modeFromWire(args.modeName)
        val category = modelCategory(args.onDeviceCategory)
        val base = basePrompt(args.text, args.promptVersion)
        // Built only when a local path is actually taken.
        val privateText = lazy { privatePrompt(base, args.localContext) }
        Log.d(
            TAG,
            "generate status=$status localAvailable=$localAvailable " +
                "requested=$requested deep=${args.deepCheck} category=$category",
        )

        // Deep check is explicitly cloud-only and grounded. It never sees local context.
        if (args.deepCheck) {
            if (args.modeName == "ONLY_ON_DEVICE" || args.userMode == "ONLY_ON_DEVICE") {
                Log.w(TAG, "path=deep_check_blocked reason=private_mode")
                throw IllegalStateException(
                    "PRIVATE_MODE_DEEP_CHECK: Deep check cannot run in a private-only mode. Nothing was transmitted.",
                )
            }
            if (!args.consentGranted) {
                Log.w(TAG, "path=deep_check_blocked reason=consent")
                throw IllegalStateException("CONSENT_REQUIRED: deep check needs consent. Nothing was sent.")
            }
            Log.d(TAG, "path=deep_check grounded=true transmitted=FULL TEXT")
            return execute(
                mode = InferenceMode.ONLY_IN_CLOUD,
                prompt = base,
                args = args,
                category = category,
                useGrounding = true,
                reason = "Deep check needs fresh web grounding; the on-device model has no tools.",
                transmitted = "FULL TEXT",
                requestedMode = args.userMode,
            deviceStatus = status,
            )
        }

        when (requested) {
            InferenceMode.ONLY_ON_DEVICE -> {
                if (!localAvailable) {
                    Log.w(TAG, "path=private_blocked status=$status transmitted=NOTHING")
                    throw IllegalStateException(
                        "Private mode blocked: on-device model is $status. Nothing was transmitted.",
                    )
                }
                Log.d(TAG, "path=private_local transmitted=NOTHING")
                return execute(
                    mode = InferenceMode.ONLY_ON_DEVICE,
                    prompt = privateText.value,
                    args = args,
                    category = category,
                    reason = "Private mode: local model available, no fallback permitted.",
                    transmitted = "NOTHING",
                    requestedMode = args.userMode,
            deviceStatus = status,
                )
            }

            InferenceMode.PREFER_ON_DEVICE -> {
                // Explicit local execution when possible: guarantees the private
                // context cannot fall back to cloud inside a single SDK call.
                if (localAvailable) {
                    Log.d(TAG, "path=local_available transmitted=NOTHING")
                    return execute(
                        mode = InferenceMode.ONLY_ON_DEVICE,
                        prompt = privateText.value,
                        args = args,
                        category = category,
                        reason = "On-device model available; local context used privately.",
                        transmitted = "NOTHING",
                        requestedMode = args.userMode,
            deviceStatus = status,
                    )
                }
                Log.d(TAG, "path=local_unavailable_cloud status=$status transmitted=FULL TEXT")
                return execute(
                    mode = InferenceMode.ONLY_IN_CLOUD,
                    prompt = base,
                    args = args,
                    category = category,
                    reason = "On-device model is $status; cloud fallback used without local context.",
                    transmitted = "FULL TEXT",
                    requestedMode = args.userMode,
            deviceStatus = status,
                )
            }

            InferenceMode.PREFER_IN_CLOUD -> {
                return try {
                    execute(
                        mode = InferenceMode.ONLY_IN_CLOUD,
                        prompt = base,
                        args = args,
                        category = category,
                        reason = "Cloud model available and online.",
                        transmitted = "FULL TEXT",
                        requestedMode = args.userMode,
            deviceStatus = status,
                    )
                } catch (cloudError: Exception) {
                    // Log the code only. The throwable can embed request or response
                    // bodies containing the user's message text.
                    Log.w(
                        TAG,
                        "path=cloud_failed code=${errorCode(cloudError.message ?: "")} " +
                            "localAvailable=$localAvailable",
                    )
                    if (!localAvailable) throw cloudError
                    Log.d(TAG, "path=cloud_to_local_fallback transmitted=CLOUD ATTEMPTED")
                    execute(
                        mode = InferenceMode.ONLY_ON_DEVICE,
                        prompt = privateText.value,
                        args = args,
                        category = category,
                        reason = "Cloud unreachable; on-device fallback used.",
                        transmitted = "CLOUD ATTEMPTED",
                        requestedMode = args.userMode,
            deviceStatus = status,
                    )
                }
            }

            InferenceMode.ONLY_IN_CLOUD -> {
                Log.d(TAG, "path=cloud_only transmitted=FULL TEXT")
                return execute(
                    mode = InferenceMode.ONLY_IN_CLOUD,
                    prompt = base,
                    args = args,
                    category = category,
                    reason = "Cloud-only policy selected by the user.",
                    transmitted = "FULL TEXT",
                    requestedMode = args.userMode,
            deviceStatus = status,
                )
            }

            else -> throw IllegalArgumentException("Unsupported inference mode: $requested")
        }
    }

    /** Build the verdict JSON without relying on a generated serializer at runtime. */
    private fun verdictToJson(v: Verdict): String = buildJsonObject {
        put("risk", v.risk)
        put("reason", v.reason)
        put("nextAction", v.nextAction)
        put("confidence", v.confidence)
    }.toString()

    /** Last resort when the SDK cannot map a reply to the generated schema. */
    private fun parseVerdictFromText(text: String): Verdict? {
        if (text.isBlank()) return null

        val jsonCandidates = mutableListOf<String>()

        // 1. Match code fences ```json ... ``` or ``` ... ```
        val fenceRegex = Regex("```(?:json)?\\s*(\\{[\\s\\S]*?\\})\\s*```", RegexOption.IGNORE_CASE)
        fenceRegex.findAll(text).forEach { match ->
            jsonCandidates.add(match.groupValues[1])
        }

        // 2. Direct bracket search for {...}
        var depth = 0
        var start = -1
        for (i in text.indices) {
            if (text[i] == '{') {
                if (depth == 0) start = i
                depth++
            } else if (text[i] == '}' && depth > 0) {
                depth--
                if (depth == 0 && start != -1) {
                    jsonCandidates.add(text.substring(start..i))
                }
            }
        }

        for (candidate in jsonCandidates) {
            val parsed = parseVerdictFromJsonObject(candidate)
            if (parsed != null) return parsed
        }

        // 3. Fallback: If model returned unstructured text, extract a safe Verdict
        val trimmed = text.trim()
        if (trimmed.isNotEmpty() && !trimmed.startsWith("NO_VERDICT")) {
            return Verdict(
                risk = inferRiskFromText(trimmed),
                reason = trimmed.take(250),
                nextAction = "Use caution and verify sender identity.",
                confidence = 0.7,
            )
        }

        return null
    }

    private fun parseVerdictFromJsonObject(jsonStr: String): Verdict? {
        return try {
            val element = lenientJson.parseToJsonElement(jsonStr)
            val obj = element as? JsonObject ?: return null

            fun getStr(key: String): String? {
                val prim = obj[key] as? JsonPrimitive ?: return null
                return prim.content
            }

            val riskRaw = getStr("risk")
                ?: getStr("risk_level")
                ?: getStr("severity")
                ?: "UNKNOWN"

            val risk = normalizeRisk(riskRaw)

            val reason = getStr("reason")
                ?: getStr("explanation")
                ?: getStr("description")
                ?: "No reason supplied."

            val nextAction = getStr("nextAction")
                ?: getStr("next_action")
                ?: getStr("action")
                ?: getStr("next_step")
                ?: "Use caution."

            val confPrim = obj["confidence"] as? JsonPrimitive
            val confidence = (
                confPrim?.doubleOrNull
                    ?: confPrim?.intOrNull?.toDouble()
                    ?: confPrim?.content?.toDoubleOrNull()
                    ?: 0.7
            ).coerceIn(0.0, 1.0)

            Verdict(
                risk = risk,
                reason = reason,
                nextAction = nextAction,
                confidence = confidence,
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun normalizeRisk(raw: String): String {
        val upper = raw.trim().uppercase()
        val valid = setOf("LIKELY_SCAM", "SUSPICIOUS", "LIKELY_LEGITIMATE", "UNKNOWN")
        if (upper in valid) return upper

        return when {
            upper.contains("SCAM") || upper.contains("HIGH") || upper.contains("DANGER") || upper.contains("PHISHING") -> "LIKELY_SCAM"
            upper.contains("SUSPICIOUS") || upper.contains("MEDIUM") || upper.contains("WARN") || upper.contains("RISK") -> "SUSPICIOUS"
            upper.contains("LEGIT") || upper.contains("SAFE") || upper.contains("LOW") || upper.contains("CLEAN") -> "LIKELY_LEGITIMATE"
            else -> "UNKNOWN"
        }
    }

    private fun inferRiskFromText(text: String): String {
        val upper = text.uppercase()
        return when {
            upper.contains("SCAM") || upper.contains("PHISHING") || upper.contains("URGENT") || upper.contains("SUSPICIOUS") -> "SUSPICIOUS"
            upper.contains("LEGITIMATE") || upper.contains("SAFE") -> "LIKELY_LEGITIMATE"
            else -> "UNKNOWN"
        }
    }

    private suspend fun execute(
        mode: InferenceMode,
        prompt: String,
        args: GenerateArgs,
        category: OnDeviceModelOption,
        useGrounding: Boolean = false,
        reason: String,
        transmitted: String,
        requestedMode: String,
        deviceStatus: String,
    ): Map<String, Any> {
        val model = buildModel(mode, args.cloudModelName, category, useGrounding)
        val started = System.currentTimeMillis()
        Log.d(
            TAG,
            "execute mode=$mode model=${args.cloudModelName} " +
                "grounding=$useGrounding promptLen=${prompt.length}",
        )
        val schema = Verdict.firebaseAISchema()
        val response = model.generateObject(schema, prompt)
        val raw = response.response
        val rawText = raw.text.orEmpty()
        val blockReason = raw.promptFeedback?.blockReason?.toString()
        val finishReason = raw.candidates?.firstOrNull()?.finishReason?.toString()
        Log.d(
            TAG,
            "execute response textLen=${rawText.length} candidates=${raw.candidates?.size ?: 0} " +
                "thoughts=${raw.usageMetadata?.thoughtsTokenCount} " +
                "block=$blockReason finish=$finishReason",
        )
        val verdict = response.getObject() ?: run {
            val recovered = parseVerdictFromText(rawText)
            if (recovered != null) {
                Log.w(TAG, "execute verdict recovered from response text")
                recovered
            } else {
                Log.w(
                    TAG,
                    "execute no_verdict latency=${System.currentTimeMillis() - started}ms " +
                        "block=$blockReason finish=$finishReason",
                )
                throw IllegalStateException(
                    "NO_VERDICT: The model returned no structured verdict. " +
                        "block=$blockReason finish=$finishReason",
                )
            }
        }
        // Reply payload construction must never throw after a successful inference.
        val sourceName = runCatching { raw.inferenceSource.toString() }
            .getOrDefault("UNKNOWN")
        val sources = runCatching {
            raw.candidates
                ?.firstOrNull()
                ?.groundingMetadata
                ?.groundingChunks
                ?.mapNotNull { it.web?.uri }
                ?: emptyList()
        }.getOrDefault(emptyList())
        Log.d(
            TAG,
            "execute ok mode=$mode source=$sourceName " +
                "latency=${System.currentTimeMillis() - started}ms " +
                "transmitted=$transmitted groundingSources=${sources.size}",
        )

        return mapOf(
            "verdictJson" to verdictToJson(verdict),
            "source" to sourceName,
            "requestedMode" to requestedMode,
            "effectiveMode" to modeToWire(mode),
            "fallbackReason" to reason,
            // The SDK does not expose an exact on-device model name. Report the
            // requested category so the receipt never claims a cloud model ran locally.
            "modelName" to if (mode == InferenceMode.ONLY_ON_DEVICE) {
                "on-device / ${args.onDeviceCategory}"
            } else {
                args.cloudModelName
            },
            "latencyMs" to System.currentTimeMillis() - started,
            "deviceStatus" to deviceStatus,
            "transmitted" to transmitted,
            "groundingSources" to sources,
        )
    }

    private data class GenerateArgs(
        val text: String,
        val modeName: String,
        val userMode: String,
        val deepCheck: Boolean,
        val consentGranted: Boolean,
        val localContext: List<String>,
        val cloudModelName: String,
        val onDeviceCategory: String,
        val promptVersion: String,
    )

    companion object {
        private const val DEFAULT_MODEL = "gemini-3.8-flash"
        private const val GENERATE_TIMEOUT_MS = 24_000L
        private const val DOWNLOAD_TIMEOUT_MS = 600_000L
    }
}

@Serializable
@Generable(description = "Triage verdict for a suspicious message")
data class Verdict(
    val risk: String,
    @Guide(description = "Short plain-language reason, maximum 40 words")
    val reason: String,
    @Guide(description = "Concrete next action, maximum 20 words")
    val nextAction: String,
    @Guide(description = "Confidence between 0 and 1")
    val confidence: Double,
) {
    companion object
}
