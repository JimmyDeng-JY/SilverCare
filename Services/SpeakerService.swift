//
//  SpeakerService.swift
//  SilverCare
//
//  Created by JimmyDeng on 12/11/25.
//
import Foundation
import AVFoundation

class SpeakerService: NSObject {
    // 合成器實例
    private let synthesizer = AVSpeechSynthesizer()
    
    // 開始朗讀
    func speak(_ text: String) {
        // 1. 如果正在讀，先停下來
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        // 2. 創建語音內容
        let utterance = AVSpeechUtterance(string: text)
        
        // 3. 設置聲音參數（針對老人優化）
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN") // 設置中文
        utterance.rate = 0.45 // 語速稍慢（標準是0.5），適合老人
        utterance.pitchMultiplier = 1.1 // 語調稍微高一點點，更清晰
        utterance.volume = 1.0 // 最大音量
        
        // 4. 開始播放
        synthesizer.speak(utterance)
        print("🔊 正在朗讀: \(text)")
    }
    
    // 停止朗讀
    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
