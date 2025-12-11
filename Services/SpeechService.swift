import Foundation
import Speech
import AVFoundation
import SwiftUI
import Combine

class SpeechService: NSObject, ObservableObject {
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    @Published var detectedText: String = ""
    @Published var isRecording = false
    @Published var errorMsg: String?
    
    // ✨ 新增：音量大小 (0.0 ~ 1.0 之間浮動)
    @Published var audioLevel: CGFloat = 0.0
    
    func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { authStatus in
            DispatchQueue.main.async {
                if authStatus != .authorized {
                    self.errorMsg = "請開啟語音權限"
                }
            }
        }
    }
    
    func startRecording() throws {
        if audioEngine.isRunning { stopRecording(); return }
        
        // 重置
        recognitionTask?.cancel()
        recognitionTask = nil
        detectedText = ""
        errorMsg = nil
        audioLevel = 0 // 重置波形
        
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { fatalError("無法創建請求") }
        recognitionRequest.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        
        // 識別任務
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            var isFinal = false
            if let result = result {
                DispatchQueue.main.async { self.detectedText = result.bestTranscription.formattedString }
                isFinal = result.isFinal
            }
            if error != nil || isFinal { self.stopAudioEngineOnly() }
        }
        
        // 監聽麥克風數據
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { (buffer, when) in
            recognitionRequest.append(buffer)
            
            // ✨ 新增：計算音量 (RMS 算法)
            let level = self.calculateLevel(buffer: buffer)
            DispatchQueue.main.async {
                // 為了讓波動更明顯，我們乘以一個係數 (例如 50)
                // 並添加一點隨機性，讓波形看起來更自然
                self.audioLevel = CGFloat(level) * 50.0
            }
        }
        
        audioEngine.prepare()
        try audioEngine.start()
        DispatchQueue.main.async { self.isRecording = true }
        print("🎙️ 開始錄音...")
    }
    
    func stopRecording() {
        stopAudioEngineOnly()
        recognitionRequest?.endAudio()
        DispatchQueue.main.async {
            self.isRecording = false
            self.audioLevel = 0 // 停止時波形歸零
        }
    }
    
    private func stopAudioEngineOnly() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
    }
    
    private func calculateLevel(buffer: AVAudioPCMBuffer) -> Float {
            guard let channelData = buffer.floatChannelData else { return 0 }
            
            let channelPointer = channelData[0]
            let frameLength = Int(buffer.frameLength)
            
            // 🔧 修复点：变量名从 stride 改为 step，避免和 Swift 系统函数重名
            let step = 4
            var sum: Float = 0
            var count = 0
            
            // 这里的 stride 是 Swift 的系统函数，by: step 传入我们的步长
            for i in stride(from: 0, to: frameLength, by: step) {
                let sample = channelPointer[i]
                sum += sample * sample
                count += 1
            }
            
            if count == 0 { return 0 }
            
            return sqrt(sum / Float(count))
        }
}
