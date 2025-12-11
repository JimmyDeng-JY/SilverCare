import SwiftUI

// 定義 App 的運行狀態
enum AppState {
    case idle       // 空閒
    case listening  // 正在聽
    case thinking   // AI 思考中
    case speaking   // AI 說話中
}

struct HomeView: View {
    @State private var currentState: AppState = .idle
    @State private var conversationText: String = "你好，我是你的AI健康助手。\n按住下面的按鈕告訴我哪裡不舒服。"
    
    // 1. 這裡就是你缺失的變量！👇
    @StateObject private var speechService = SpeechService()
    
    // 2. 這是大腦服務
    private let aiService = MedicalAIService()
    
    // 3. 這是嘴巴服務
    private let speaker = SpeakerService()
    
    var body: some View {
        ZStack {
            // 背景色
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                
                Text("健康助手")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.gray)
                    .padding(.top, 20)
                
                // 對話顯示區域
                ScrollView {
                    // 4. 這裡做了邏輯判斷：如果正在聽，顯示實時識別的字；否則顯示 AI 的回答
                    Text(currentState == .listening ? (speechService.detectedText.isEmpty ? "正在聽..." : speechService.detectedText) : conversationText)
                        .font(.system(size: 28, weight: .medium))
                        .lineSpacing(10)
                        .foregroundColor(Color.black.opacity(0.8))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color.white)
                .cornerRadius(20)
                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                .padding(.horizontal)
                
                Spacer()
                
                // 按鈕區域
                ZStack {
                    if currentState == .listening {
                                            WaveformView(level: speechService.audioLevel)
                                                .offset(y: -150) // 把它放在按鈕上方一點的位置，不要擋住按鈕
                                                .transition(.opacity) // 淡入淡出效果
                                        }
                    
                    Button(action: { }) {
                        VStack {
                            Image(systemName: iconForState)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 60, height: 60)
                            
                            Text(textForState)
                                .font(.headline)
                                .padding(.top, 5)
                        }
                        .frame(width: 220, height: 220)
                        .background(colorForState)
                        .foregroundColor(.white)
                        .clipShape(Circle())
                        .shadow(radius: 10)
                    }
                    // 5. 綁定長按手勢
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if currentState == .idle || currentState == .speaking {
                                    startListening()
                                }
                            }
                            .onEnded { _ in
                                if currentState == .listening {
                                    stopListeningAndThink()
                                }
                            }
                    )
                }
                .padding(.bottom, 50)
            }
        }
        // 6. 頁面出現時請求權限
        .onAppear {
            speechService.requestAuthorization()
        }
    }
    
    // MARK: - 核心邏輯
    
    func startListening() {
        // 如果正在說話，先打斷它
        speaker.stop()
        
        currentState = .listening
        conversationText = "正在聽您說..."
        
        do {
            try speechService.startRecording()
        } catch {
            conversationText = "無法啟動錄音：\(error.localizedDescription)"
            currentState = .idle
        }
    }
    
    func stopListeningAndThink() {
        // 1. 停止錄音
        speechService.stopRecording()
        let userSpokenText = speechService.detectedText
        
        // 處理沒說話的情況
        if userSpokenText.isEmpty {
            conversationText = "我沒聽清，請再按住說一次。"
            speaker.speak("我沒聽清，請再說一次。")
            currentState = .idle
            return
        }
        
        currentState = .thinking
        conversationText = "讓我想一想..."
        
        Task {
            do {
                // 2. 調用 API
                let advice = try await aiService.fetchMedicalAdvice(userQuery: userSpokenText)
                
                await MainActor.run {
                    self.conversationText = advice
                    self.currentState = .speaking
                    // 3. 朗讀結果
                    self.speaker.speak(advice)
                }
                
                // 簡單估算朗讀時間，或者讓用戶手動打斷
                let estimatedTime = Double(advice.count) * 0.3 + 2.0
                try await Task.sleep(nanoseconds: UInt64(estimatedTime * 1_000_000_000))
                
                // 讀完回到空閒
                await MainActor.run {
                    if self.currentState == .speaking {
                        self.currentState = .idle
                    }
                }
                
            } catch {
                await MainActor.run {
                    self.conversationText = "網絡有點問題，請再試一次。"
                    self.speaker.speak("網絡有點問題，請再試一次。")
                    self.currentState = .idle
                }
            }
        }
    }
    
    // MARK: - UI 狀態適配
    
    var colorForState: Color {
        switch currentState {
        case .idle: return Color.blue
        case .listening: return Color.red
        case .thinking: return Color.orange
        case .speaking: return Color.green
        }
    }
    
    var iconForState: String {
        switch currentState {
        case .idle: return "mic.fill"
        case .listening: return "waveform"
        case .thinking: return "brain.head.profile"
        case .speaking: return "speaker.wave.2.fill"
        }
    }
    
    var textForState: String {
        switch currentState {
        case .idle: return "按住說話"
        case .listening: return "鬆開結束"
        case .thinking: return "思考中..."
        case .speaking: return "正在回答"
        }
    }
}

#Preview {
    HomeView()
}
