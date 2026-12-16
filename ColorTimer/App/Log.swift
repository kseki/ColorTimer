import os

/// アプリ共通のロガー。Console.app で subsystem「com.kseki.ColorTimer」で絞り込める。
enum Log {
    static let app = Logger(subsystem: "com.kseki.ColorTimer", category: "App")
    static let timer = Logger(subsystem: "com.kseki.ColorTimer", category: "Timer")
}
