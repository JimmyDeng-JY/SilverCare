//
//  MedicalAIService.swift
//  SilverCare
//
//  Created by JimmyDeng on 12/10/25.
//
import Foundation

// 1. 定義數據結構 (與 API 返回格式對應)
struct ChatRequest: Codable {
    let model: String
    let messages: [Message]
    let temperature: Double
    let stream: Bool
}

struct Message: Codable {
    let role: String
    let content: String
}

struct ChatResponse: Codable {
    let choices: [Choice]
}

struct Choice: Codable {
    let message: Message
}

// 2. 核心服務類
class MedicalAIService {
    
    // ⚠️ 替換這裡！把你的 API Key 填進去
    // 如果是 DeepSeek，URL 是 https://api.deepseek.com/chat/completions
    // 如果是 OpenAI，URL 是 https://api.openai.com/v1/chat/completions
    private let baseURL = "https://api.deepseek.com/chat/completions"
    private let apiKey = Secrets.apiKey
    
    // 設置醫生人設 (System Prompt)
    private let systemPrompt = """
    你是一位經驗豐富、語氣溫柔的全科家庭醫生。你的服務對象是視力不佳、可能患有慢性病的中老年人。
    原則：
    1. 稱呼用戶為「爺爺/奶奶」或「長輩」，說話慢，多用口語。
    2. 安全第一：若症狀危急（胸痛、呼吸困難等），必須建議撥打急救電話或去醫院。
    3. 解釋清晰：用生活化比喻解釋醫學名詞。
    4. 回答簡短：控制在100字以內，方便語音朗讀。
    """
    
    // 發送請求函數
    func fetchMedicalAdvice(userQuery: String) async throws -> String {
        guard let url = URL(string: baseURL) else {
            throw URLError(.badURL)
        }
        
        // 構建對話歷史 (Context)
        let messages = [
            Message(role: "system", content: systemPrompt),
            Message(role: "user", content: userQuery)
        ]
        
        // 構建 Request Body
        // 注意：DeepSeek 的模型名通常是 "deepseek-chat"
        let requestBody = ChatRequest(
            model: "deepseek-chat",
            messages: messages,
            temperature: 0.3, // 低溫度保證嚴謹
            stream: false
        )
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        print("🤖 AI 思考中: \(userQuery)") // Debug log
        
        // 發起網絡請求
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // 檢查 HTTP 狀態碼
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            let errorMsg = String(data: data, encoding: .utf8) ?? "未知錯誤"
            print("❌ API Error: \(httpResponse.statusCode) - \(errorMsg)")
            return "抱歉，我的大腦暫時連不上網絡，請檢查一下您的網絡設置。"
        }
        
        // 解析結果
        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        let reply = chatResponse.choices.first?.message.content ?? "抱歉，我沒聽清。"
        
        print("✅ AI 回答: \(reply)") // Debug log
        return reply
    }
}
