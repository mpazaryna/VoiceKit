//
//  VoiceTranscriptionService.swift
//  VoiceKit
//
//  On-device voice transcription using WhisperKit.
//

import Foundation
import WhisperKit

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
        isLoading = true
        defer { isLoading = false }

        whisperKit = try await WhisperKit(WhisperKitConfig(model: model.rawValue))
        currentModel = model
        isModelLoaded = true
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
            throw VoiceTranscriptionError.modelNotLoaded
        }

        let startTime = Date()
        let results = try await whisperKit.transcribe(audioPath: audioURL.path)
        let duration = Date().timeIntervalSince(startTime)

        let text = results.map { $0.text }.joined(separator: " ").trimmingCharacters(in: .whitespaces)

        guard !text.isEmpty else {
            throw VoiceTranscriptionError.transcriptionFailed("No transcription result")
        }

        return TranscriptionResult(text: text, duration: duration, model: model)
    }
}
