//
//  VoiceKitTests.swift
//  VoiceKit
//

import Testing
@testable import VoiceKit

@Suite("VoiceKit")
struct VoiceKitTests {

    @Test("Version is defined")
    func versionIsDefined() {
        #expect(voiceKitVersion == "1.0.0")
    }
}

@Suite("VoiceTranscriptionService")
struct VoiceTranscriptionServiceTests {

    @Test("Initial state is not loaded")
    @MainActor
    func initialStateNotLoaded() {
        let service = VoiceTranscriptionService()
        #expect(service.isModelLoaded == false)
        #expect(service.isLoading == false)
        #expect(service.currentModel == nil)
    }

    @Test("Transcribe throws when model not loaded")
    @MainActor
    func transcribeThrowsWhenNotLoaded() async {
        let service = VoiceTranscriptionService()
        let url = URL(fileURLWithPath: "/tmp/test.m4a")

        await #expect(throws: VoiceTranscriptionError.modelNotLoaded) {
            try await service.transcribe(audioURL: url)
        }
    }
}

@Suite("AudioRecorderService")
struct AudioRecorderServiceTests {

    @Test("Initial state is not recording")
    @MainActor
    func initialStateNotRecording() {
        let recorder = AudioRecorderService()
        #expect(recorder.isRecording == false)
        #expect(recorder.recordingURL == nil)
    }
}

@Suite("WhisperModel")
struct WhisperModelTests {

    @Test("Recommended model is base")
    func recommendedIsBase() {
        #expect(WhisperModel.recommended == .base)
    }

    @Test("Model sizes are correct")
    func modelSizes() {
        #expect(WhisperModel.tiny.sizeInMB == 40)
        #expect(WhisperModel.base.sizeInMB == 140)
        #expect(WhisperModel.small.sizeInMB == 460)
        #expect(WhisperModel.medium.sizeInMB == 1500)
    }

    @Test("All models have raw values")
    func modelRawValues() {
        for model in WhisperModel.allCases {
            #expect(model.rawValue.contains("openai_whisper"))
        }
    }
}
