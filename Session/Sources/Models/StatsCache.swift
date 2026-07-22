import Foundation

/// Pre-computed analytics cache produced by Claude Code at `~/.claude/stats-cache.json`.
struct StatsCache: Codable, Sendable, Equatable {
    let version: Int
    let lastComputedDate: String
    let dailyActivity: [DailyActivity]
    let dailyModelTokens: [DailyModelTokens]
    let modelUsage: [String: ModelUsage]
    let totalSessions: Int
    let totalMessages: Int
    let longestSession: LongestSession
    let firstSessionDate: String
    let hourCounts: [String: Int]
    let totalSpeculationTimeSavedMs: Int

    // MARK: - Nested Types

    struct DailyActivity: Codable, Sendable, Equatable, Identifiable {
        var id: String { date }
        let date: String
        let messageCount: Int
        let sessionCount: Int
        let toolCallCount: Int
    }

    struct DailyModelTokens: Codable, Sendable, Equatable, Identifiable {
        var id: String { date }
        let date: String
        let tokensByModel: [String: Int]
    }

    struct ModelUsage: Codable, Sendable, Equatable {
        let inputTokens: Int
        let outputTokens: Int
        let cacheReadInputTokens: Int
        let cacheCreationInputTokens: Int
        let webSearchRequests: Int
        let costUSD: Double
        let contextWindow: Int
        let maxOutputTokens: Int
    }

    struct LongestSession: Codable, Sendable, Equatable {
        let sessionId: String
        let duration: Int
        let messageCount: Int
        let timestamp: String
    }
}

// MARK: - Computed Helpers

extension StatsCache {
    /// First session date parsed as a `Date`.
    nonisolated var firstSessionParsedDate: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: firstSessionDate)
    }

    /// Longest session duration formatted as a human-readable string.
    nonisolated var longestSessionFormatted: String {
        let totalSeconds = longestSession.duration / 1000
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    /// Total output tokens across all models.
    nonisolated var totalOutputTokens: Int {
        modelUsage.values.reduce(0) { $0 + $1.outputTokens }
    }

    /// Total input tokens across all models (including cache reads and creation).
    nonisolated var totalInputTokens: Int {
        modelUsage.values.reduce(0) { $0 + $1.inputTokens + $1.cacheReadInputTokens + $1.cacheCreationInputTokens }
    }

    /// Total cost across all models.
    nonisolated var totalCostUSD: Double {
        modelUsage.values.reduce(0) { $0 + $1.costUSD }
    }

    /// Total tool calls across all daily activity.
    nonisolated var totalToolCalls: Int {
        dailyActivity.reduce(0) { $0 + $1.toolCallCount }
    }

    /// Hour counts sorted by hour (0-23).
    nonisolated var sortedHourCounts: [(hour: Int, count: Int)] {
        hourCounts
            .compactMap { key, value in
                guard let hour = Int(key) else { return nil }
                return (hour: hour, count: value)
            }
            .sorted { $0.hour < $1.hour }
    }

    /// Friendly model name from raw model ID.
    nonisolated static func friendlyModelName(_ modelId: String) -> String {
        if modelId.contains("opus-4-6") { return "Opus 4.6" }
        if modelId.contains("opus-4-5") { return "Opus 4.5" }
        if modelId.contains("sonnet-4-5") { return "Sonnet 4.5" }
        if modelId.contains("sonnet-4") { return "Sonnet 4" }
        if modelId.contains("haiku") { return "Haiku" }
        return modelId
    }

    /// Aggregate a lightweight stats cache from loaded projects (Cursor path).
    nonisolated static func fromProjects(_ projects: [Project]) -> StatsCache {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"

        var daily: [String: (messages: Int, sessions: Int, tools: Int)] = [:]
        var dailyTokens: [String: [String: Int]] = [:]
        var tokenByModel: [String: Int] = [:]
        var hourCounts: [String: Int] = [:]
        var totalMessages = 0
        var totalSessions = 0
        var firstDate = Date.distantFuture
        var longest: (id: String, duration: Int, messages: Int, timestamp: String)?

        for project in projects {
            for session in project.sessions {
                totalSessions += 1
                let messages = session.cachedTurnCount ?? session.turnCount
                totalMessages += messages
                let day = formatter.string(from: session.startedAt)
                var bucket = daily[day] ?? (0, 0, 0)
                bucket.messages += messages
                bucket.sessions += 1
                daily[day] = bucket

                let modelKey: String = {
                    if let model = session.model?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !model.isEmpty {
                        return model
                    }
                    return "cursor"
                }()
                let tokens = max(0, session.totalTokens)
                if tokens > 0 {
                    tokenByModel[modelKey, default: 0] += tokens
                    dailyTokens[day, default: [:]][modelKey, default: 0] += tokens
                }

                let hour = Calendar.current.component(.hour, from: session.startedAt)
                hourCounts["\(hour)", default: 0] += 1

                if session.startedAt < firstDate {
                    firstDate = session.startedAt
                }

                let duration = Int((session.duration ?? 0) * 1000)
                let ts = ISO8601DateFormatter().string(from: session.startedAt)
                if longest == nil || duration > (longest?.duration ?? 0) {
                    longest = (session.id, max(duration, messages * 1000), messages, ts)
                }
            }
        }

        if firstDate == .distantFuture { firstDate = .now }

        let dailyActivity = daily.keys.sorted().map { key in
            let v = daily[key]!
            return DailyActivity(
                date: key,
                messageCount: v.messages,
                sessionCount: v.sessions,
                toolCallCount: v.tools
            )
        }

        let dailyModelTokens = dailyTokens.keys.sorted().map { day in
            DailyModelTokens(date: day, tokensByModel: dailyTokens[day] ?? [:])
        }

        // Cursor transcripts expose an estimated total; store as inputTokens so
        // `totalInputTokens + totalOutputTokens` matches the menu bar / dashboard.
        let modelUsage: [String: ModelUsage] = tokenByModel.mapValues { tokens in
            ModelUsage(
                inputTokens: tokens,
                outputTokens: 0,
                cacheReadInputTokens: 0,
                cacheCreationInputTokens: 0,
                webSearchRequests: 0,
                costUSD: 0,
                contextWindow: 0,
                maxOutputTokens: 0
            )
        }

        let longestSession = LongestSession(
            sessionId: longest?.id ?? "",
            duration: longest?.duration ?? 0,
            messageCount: longest?.messages ?? 0,
            timestamp: longest?.timestamp ?? ISO8601DateFormatter().string(from: .now)
        )

        return StatsCache(
            version: 1,
            lastComputedDate: ISO8601DateFormatter().string(from: .now),
            dailyActivity: dailyActivity,
            dailyModelTokens: dailyModelTokens,
            modelUsage: modelUsage,
            totalSessions: totalSessions,
            totalMessages: totalMessages,
            longestSession: longestSession,
            firstSessionDate: ISO8601DateFormatter().string(from: firstDate),
            hourCounts: hourCounts,
            totalSpeculationTimeSavedMs: 0
        )
    }
}
