# VoiceKit

Swift Package for on-device voice-to-text transcription using [WhisperKit](https://github.com/argmaxinc/WhisperKit).

## Features

- **On-Device Transcription** - 100% local, no cloud dependencies
- **Medical Terminology** - Optimized for clinical/anatomical terms
- **HIPAA Compliant** - Audio never leaves the device
- **Simple API** - Record and transcribe in a few lines

## Requirements

- macOS 14.0+ / iOS 17.0+
- Xcode 15.0+
- Apple Silicon (M1/M2/M3)

## Installation

Add VoiceKit to your project via Swift Package Manager:

```swift
dependencies: [
    .package(url: "https://github.com/mpazaryna/VoiceKit", from: "1.0.0")
]
```

## Quick Start

```swift
import VoiceKit

// Initialize services
let transcriber = VoiceTranscriptionService()
let recorder = AudioRecorderService()

// Load the model (do this once at app startup)
try await transcriber.loadModel()

// Record audio
try await recorder.startRecording()
// ... user speaks ...
let audioURL = recorder.stopRecording()

// Transcribe
let result = try await transcriber.transcribe(audioURL: audioURL!)
print(result.text)
```

## Model Selection

| Model | Size | Use Case |
|-------|------|----------|
| `.tiny` | ~40MB | Fast, lower accuracy |
| `.base` | ~140MB | **Recommended** - good balance |
| `.small` | ~460MB | Better accuracy |
| `.medium` | ~1.5GB | Highest accuracy |

```swift
// Use a specific model
try await transcriber.loadModel(.small)
```

## API Reference

### VoiceTranscriptionService

```swift
// Load model
func loadModel(_ model: WhisperModel = .recommended) async throws

// Transcribe audio file
func transcribe(audioURL: URL) async throws -> TranscriptionResult

// Unload model to free memory
func unloadModel()

// Published properties
@Published var isLoading: Bool
@Published var isModelLoaded: Bool
@Published var currentModel: WhisperModel?
```

### AudioRecorderService

```swift
// Start recording
func startRecording() async throws

// Stop recording and get audio URL
func stopRecording() -> URL?

// Published properties
@Published var isRecording: Bool
@Published var recordingURL: URL?
```

### TranscriptionResult

```swift
struct TranscriptionResult {
    let text: String           // Transcribed text
    let duration: TimeInterval // Transcription time in seconds
    let model: WhisperModel    // Model used
}
```

## Accuracy

Validated against medical/chiropractic terminology:

| Category | Accuracy |
|----------|----------|
| Vertebral Levels (C1-S1) | 100% |
| Basic Medical Terms | 85-90% |
| Complex Terms | 70-80% |

## License

MIT

## Credits

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) by Argmax
- [OpenAI Whisper](https://github.com/openai/whisper) models
