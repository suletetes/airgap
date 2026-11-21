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
import com.google.firebase.ai.type.GenerativeBackend
import com.google.firebase.ai.type.PublicPreviewAPI
import com.google.firebase.ai.type.Tool
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

private const val TAG = "AIRGAP"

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
                    FirebaseAIOnDevice.download().collect { Log.d(TAG, "download: $it") }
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
        onSuccess { withContext(Dispatchers.Main) { result.success(it) } }
        onFailure {
            Log.e(TAG, "Native AI error code: ${errorCode(it.message ?: "Unknown native error")}")
            val message = it.message ?: "Unknown native error"
            withContext(Dispatchers.Main) { result.error(errorCode(message), message, null) }
        }
    }

    private fun errorCode(message: String): String = when {
        message.contains("CONSENT_REQUIRED", ignoreCase = true) -> "CONSENT_REQUIRED"
        message.contains("Timed out", ignoreCase = true) -> "TIMEOUT"
        message.contains("BUSY", ignoreCase = true) -> "BUSY"
        message.contains("APP CHECK", ignoreCase = true) ||
            message.contains("appcheck", ignoreCase = true) -> "APP_CHECK"

        message.contains("QUOTA", ignoreCase = true) || message.contains("403") -> "QUOTA"
        // Only the explicit private-mode refusal is an UNSUPPORTED result. A
        // generic UNAVAILABLE from a cloud call must not claim nothing was sent.
        message.contains("Private mode blocked", ignoreCase = true) -> "UNSUPPORTED"
        message.contains("UNAVAILABLE", ignoreCase = true) -> "SERVICE_UNAVAILABLE"

        message.contains("AICore", ignoreCase = true) ||
            message.contains("601") || message.contains("606") -> "AICORE"

        else -> "AI_ERROR"
    }

    private suspend fun statusMap(): Map<String, Any> {
        val status = FirebaseAIOnDevice.checkStatus().toString()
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
        tools = if (useGrounding) listOf(Tool.googleSearch()) else null,
        onDeviceConfig = OnDeviceConfig(mode = mode, modelOption = category),
    )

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
        val status = FirebaseAIOnDevice.checkStatus().toString()
        val localAvailable = status == "AVAILABLE"
        val requested = modeFromWire(args.modeName)
        val category = modelCategory(args.onDeviceCategory)
        val base = basePrompt(args.text, args.promptVersion)
        // Built only when a local path is actually taken.
        val privateText = lazy { privatePrompt(base, args.localContext) }

        // Deep check is explicitly cloud-only and grounded. It never sees local context.
        if (args.deepCheck) {
            if (!args.consentGranted) {
                throw IllegalStateException("CONSENT_REQUIRED: deep check needs consent. Nothing was sent.")
            }
            return execute(
                mode = InferenceMode.ONLY_IN_CLOUD,
                prompt = base,
                args = args,
                category = category,
                useGrounding = true,
                reason = "Deep check needs fresh web grounding; the on-device model has no tools.",
                transmitted = "FULL TEXT",
                requestedMode = args.userMode,
            )
        }

        when (requested) {
            InferenceMode.ONLY_ON_DEVICE -> {
                if (!localAvailable) {
                    throw IllegalStateException(
                        "Private mode blocked: on-device model is $status. Nothing was transmitted.",
                    )
                }
                return execute(
                    mode = InferenceMode.ONLY_ON_DEVICE,
                    prompt = privateText.value,
                    args = args,
                    category = category,
                    reason = "Private mode: local model available, no fallback permitted.",
                    transmitted = "NOTHING",
                    requestedMode = args.userMode,
                )
            }

            InferenceMode.PREFER_ON_DEVICE -> {
                // Explicit local execution when possible: guarantees the private
                // context cannot fall back to cloud inside a single SDK call.
                if (localAvailable) {
                    return execute(
                        mode = InferenceMode.ONLY_ON_DEVICE,
                        prompt = privateText.value,
                        args = args,
                        category = category,
                        reason = "On-device model available; local context used privately.",
                        transmitted = "NOTHING",
                        requestedMode = args.userMode,
                    )
                }
                return execute(
                    mode = InferenceMode.ONLY_IN_CLOUD,
                    prompt = base,
                    args = args,
                    category = category,
                    reason = "On-device model is $status; cloud fallback used without local context.",
                    transmitted = "FULL TEXT",
                    requestedMode = args.userMode,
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
                    )
                } catch (cloudError: Exception) {
                    // Details go to logcat, never into the user-facing receipt.
                    Log.w(TAG, "Cloud attempt failed; trying on-device fallback", cloudError)
                    if (!localAvailable) throw cloudError
                    execute(
                        mode = InferenceMode.ONLY_ON_DEVICE,
                        prompt = privateText.value,
                        args = args,
                        category = category,
                        reason = "Cloud unreachable; on-device fallback used.",
                        transmitted = "NOTHING",
                        requestedMode = args.userMode,
                    )
                }
            }

            InferenceMode.ONLY_IN_CLOUD -> {
                return execute(
                    mode = InferenceMode.ONLY_IN_CLOUD,
                    prompt = base,
                    args = args,
                    category = category,
                    reason = "Cloud-only policy selected by the user.",
                    transmitted = "FULL TEXT",
                    requestedMode = args.userMode,
                )
            }

            else -> throw IllegalArgumentException("Unsupported inference mode: $requested")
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
    ): Map<String, Any> {
        val model = buildModel(mode, args.cloudModelName, category, useGrounding)
        val started = System.currentTimeMillis()
        val schema = Verdict.firebaseAISchema()
        val response = model.generateObject(schema, prompt)
        val verdict = response.getObject()
            ?: error("Model returned no structured verdict")
        val sourceName = response.response.inferenceSource.toString()
        val sources = response.response.candidates
            ?.firstOrNull()
            ?.groundingMetadata
            ?.groundingChunks
            ?.mapNotNull { it.web?.uri }
            ?: emptyList()

        return mapOf(
            "verdictJson" to Json.encodeToString(verdict),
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
            "deviceStatus" to FirebaseAIOnDevice.checkStatus().toString(),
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
        private const val DEFAULT_MODEL = "gemini-4-hydrogen"
        private const val GENERATE_TIMEOUT_MS = 24_000L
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
