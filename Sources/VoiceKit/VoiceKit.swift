//
//  VoiceKit.swift
//  VoiceKit
//
//  On-device voice-to-text transcription using WhisperKit.
//
//  VoiceKit provides a simple API for recording audio and transcribing
//  it to text using Apple Silicon optimized Whisper models.
//
//  Example:
//  ```swift
//  import VoiceKit
//
//  let transcriber = VoiceTranscriptionService()
//  try await transcriber.loadModel()
//
//  let recorder = AudioRecorderService()
//  try await recorder.startRecording()
//  // ... user speaks ...
//  let audioURL = recorder.stopRecording()
//
//  let result = try await transcriber.transcribe(audioURL: audioURL!)
//  print(result.text)
//  ```
//

/// VoiceKit version.
public let voiceKitVersion = "1.0.0"
