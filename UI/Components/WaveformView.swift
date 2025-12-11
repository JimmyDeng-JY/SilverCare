//
//  WaveformView.swift
//  SilverCare
//
//  Created by JimmyDeng on 12/11/25.
//
import SwiftUI

struct WaveformView: View {
    // 接收來自 Service 的音量數據
    var level: CGFloat
    
    var body: some View {
        HStack(spacing: 8) {
            // 生成 5 條跳動的音頻條
            ForEach(0..<5) { index in
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.red)
                    // 核心算法：
                    // 基礎高度 20 + 音量增益 + 隨機擾動(讓每條不一樣)
                    .frame(width: 8, height: 20 + (level * CGFloat(20 + index * 5)))
                    .animation(.easeInOut(duration: 0.1), value: level)
            }
        }
        // 限制最大高度，防止爆出屏幕
        .frame(height: 100)
    }
}

#Preview {
    WaveformView(level: 0.5) // 預覽效果
}
