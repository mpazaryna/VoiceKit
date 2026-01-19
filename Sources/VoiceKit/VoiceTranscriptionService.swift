//
//  VoiceTranscriptionService.swift
//  VoiceKit
//
//  On-device voice transcription using WhisperKit.
//

import Foundation
import os.log
import WhisperKit

private let logger = Logger(subsystem: "com.voicekit", category: "transcription")

// MARK: - Errors

/// Errors that can occur during voice transcription.
public enum VoiceTranscriptionError: Error, Equatable, LocalizedError {
    case modelNotLoaded
    case transcriptionFailed(String)

    public var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "WhisperKit model not loaded. Call loadModel() first."
        case .transcriptionFailed(let message):
            return "Transcription failed: \(message)"
        }
    }
}

// MARK: - Model Configuration

/// Available WhisperKit model sizes.
public enum WhisperModel: String, CaseIterable, Sendable {
    case tiny = "openai_whisper-tiny.en"
    case base = "openai_whisper-base.en"
    case small = "openai_whisper-small.en"
    case medium = "openai_whisper-medium.en"

    /// Approximate model size in MB.
    public var sizeInMB: Int {
        switch self {
        case .tiny: return 40
        case .base: return 140
        case .small: return 460
        case .medium: return 1500
        }
    }

    /// Recommended model for medical terminology.
    public static var recommended: WhisperModel { .base }
}

// MARK: - Transcription Result

/// Result of a transcription operation.
public struct TranscriptionResult: Sendable {
    /// The transcribed text.
    public let text: String

    /// Time taken to transcribe in seconds.
    public let duration: TimeInterval

    /// The model used for transcription.
    public let model: WhisperModel

    public init(text: String, duration: TimeInterval, model: WhisperModel) {
        self.text = text
        self.duration = duration
        self.model = model
    }
}

// MARK: - VoiceTranscriptionService

/// Service for on-device voice transcription using WhisperKit.
///
/// Example usage:
/// ```swift
/// let service = VoiceTranscriptionService()
/// try await service.loadModel()
/// let result = try await service.transcribe(audioURL: url)
/// print(result.text)
/// ```
@MainActor
public class VoiceTranscriptionService: ObservableObject {

    // MARK: - Published State

    /// Whether the model is currently loading.
    @Published public private(set) var isLoading = false

    /// Whether the model has been loaded and is ready for transcription.
    @Published public private(set) var isModelLoaded = false

    /// The currently loaded model.
    @Published public private(set) var currentModel: WhisperModel?

    // MARK: - Private

    private var whisperKit: WhisperKit?

    // MARK: - Initialization

    public init() {}

    // MARK: - Model Loading

    /// Loads a WhisperKit model for transcription.
    ///
    /// - Parameter model: The model to load. Defaults to `.base` (recommended for medical terminology).
    /// - Throws: Error if model loading fails.
    public func loadModel(_ model: WhisperModel = .recommended) async throws {
        logger.info("🔄 Loading model: \(model.rawValue)")
        print("[VoiceKit] 🔄 Loading model: \(model.rawValue)")

        // Check if model might be cached
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        print("[VoiceKit] 📂 Cache directory: \(cacheDir?.path ?? "unknown")")

        let loadStart = Date()

        isLoading = true
        defer { isLoading = false }

        // WhisperKit handles download/caching internally
        whisperKit = try await WhisperKit(WhisperKitConfig(model: model.rawValue))
        currentModel = model
        isModelLoaded = true

        let loadDuration = Date().timeIntervalSince(loadStart)

        // Categorize the load time
        let loadType: String
        if loadDuration < 5 {
            loadType = "from cache"
        } else if loadDuration < 15 {
            loadType = "CoreML compilation"
        } else {
            loadType = "download + compilation"
        }

        logger.info("✅ Model loaded in \(String(format: "%.2f", loadDuration))s (\(loadType))")
        print("[VoiceKit] ✅ Model loaded in \(String(format: "%.2f", loadDuration))s (\(loadType))")
    }

    /// Unloads the current model to free memory.
    public func unloadModel() {
        whisperKit = nil
        currentModel = nil
        isModelLoaded = false
    }

    // MARK: - Transcription

    /// Transcribes audio from the given URL.
    ///
    /// - Parameter audioURL: URL to the audio file (wav, mp3, m4a, flac).
    /// - Returns: Transcription result containing text and metadata.
    /// - Throws: `VoiceTranscriptionError` if transcription fails.
    public func transcribe(audioURL: URL) async throws -> TranscriptionResult {
        guard let whisperKit, let model = currentModel else {
            logger.error("❌ Transcription failed: model not loaded")
            print("[VoiceKit] ❌ Transcription failed: model not loaded")
            throw VoiceTranscriptionError.modelNotLoaded
        }

        logger.info("🎤 Starting transcription for: \(audioURL.lastPathComponent)")
        print("[VoiceKit] 🎤 Starting transcription for: \(audioURL.lastPathComponent)")

        // Check file exists and get size
        let fileManager = FileManager.default
        if let attrs = try? fileManager.attributesOfItem(atPath: audioURL.path),
           let fileSize = attrs[.size] as? Int64 {
            logger.info("📁 Audio file size: \(fileSize) bytes")
            print("[VoiceKit] 📁 Audio file size: \(fileSize) bytes")
        }

        let startTime = Date()
        logger.info("⏱️ WhisperKit transcribe() starting...")
        print("[VoiceKit] ⏱️ WhisperKit transcribe() starting...")

        let results = try await whisperKit.transcribe(audioPath: audioURL.path)

        let transcribeDuration = Date().timeIntervalSince(startTime)
        logger.info("⏱️ WhisperKit transcribe() completed in \(String(format: "%.2f", transcribeDuration))s")
        print("[VoiceKit] ⏱️ WhisperKit transcribe() completed in \(String(format: "%.2f", transcribeDuration))s")

        let text = results.map { $0.text }.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        logger.info("📝 Transcription result: \(text.prefix(100))...")
        logger.info("📊 Result segments: \(results.count)")
        print("[VoiceKit] 📝 Result: \(text.prefix(50))... (\(results.count) segments)")

        guard !text.isEmpty else {
            logger.error("❌ Transcription returned empty text")
            print("[VoiceKit] ❌ Transcription returned empty text")
            throw VoiceTranscriptionError.transcriptionFailed("No transcription result")
        }

        logger.info("✅ Transcription complete: \(text.count) characters in \(String(format: "%.2f", transcribeDuration))s")
        print("[VoiceKit] ✅ Transcription complete: \(text.count) chars in \(String(format: "%.2f", transcribeDuration))s")

        return TranscriptionResult(text: text, duration: transcribeDuration, model: model)
    }
}
