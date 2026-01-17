//
//  AudioRecorderService.swift
//  VoiceKit
//
//  Audio recording service for voice capture.
//

import AVFoundation
import Foundation
import SwiftUI

// MARK: - Errors

/// Errors that can occur during audio recording.
public enum AudioRecorderError: Error, LocalizedError {
    case recordingFailed(String)
    case permissionDenied

    public var errorDescription: String? {
        switch self {
        case .recordingFailed(let message):
            return "Recording failed: \(message)"
        case .permissionDenied:
            return "Microphone permission denied. Enable in System Settings."
        }
    }
}

// MARK: - AudioRecorderService

/// Service for recording audio from the microphone.
///
/// Example usage:
/// ```swift
/// let recorder = AudioRecorderService()
/// try await recorder.startRecording()
/// // ... user speaks ...
/// let audioURL = recorder.stopRecording()
/// ```
@MainActor
public class AudioRecorderService: NSObject, ObservableObject {

    // MARK: - Published State

    /// Whether recording is currently in progress.
    @Published public private(set) var isRecording = false

    /// URL of the most recent recording.
    @Published public private(set) var recordingURL: URL?

    // MARK: - Private

    private var audioRecorder: AVAudioRecorder?

    // MARK: - Initialization

    public override init() {
        super.init()
    }

    // MARK: - Recording

    /// Starts recording audio from the microphone.
    ///
    /// - Throws: `AudioRecorderError` if permission is denied or recording fails.
    public func startRecording() async throws {
        let permission = await requestPermission()
        guard permission else {
            throw AudioRecorderError.permissionDenied
        }

        let url = generateRecordingURL()

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default)
        try session.setActive(true)
        #endif

        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.record()

        isRecording = true
        recordingURL = url
    }

    /// Stops the current recording.
    ///
    /// - Returns: URL of the recorded audio file, or nil if not recording.
    @discardableResult
    public func stopRecording() -> URL? {
        audioRecorder?.stop()
        isRecording = false

        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false)
        #endif

        return recordingURL
    }

    // MARK: - Permissions

    /// Checks if microphone permission has been granted.
    public var hasPermission: Bool {
        get async {
            await requestPermission()
        }
    }

    private func requestPermission() async -> Bool {
        #if os(macOS)
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        default:
            return false
        }
        #else
        return await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        #endif
    }

    // MARK: - Helpers

    private func generateRecordingURL() -> URL {
        let filename = "voicekit_\(Date().timeIntervalSince1970).m4a"
        return FileManager.default.temporaryDirectory.appendingPathComponent(filename)
    }
}
