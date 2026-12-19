// 菜单栏显示的各来源横排（ADR 0009；ChatGPT 部分来自 chatgpt-profiles ticket 11）。
// 接口：UsageBoard.menuBarContent(claudeCode:profiles:chatgpt:chatgptProfiles:reportedPlans:antigravity:preferences:now:)
// → MenuBarContent（显示的每个来源一块，从左到右 Claude Code、ChatGPT、Antigravity，每块"套餐 / 5 小时剩余"两行）。
// 期望值来自 ADR 0009 与现有菜单栏规则（MenuBarSummaryChecks），数字手写。
// 额度看板直接用 record 喂刷新结果（不经网络层）；ChatGPT 档案直接构造（解析 auth.json 由 ChatGPTProfileChecks 覆盖）；
// Antigravity 看板用 add 与 record 喂（AntigravityBoardChecks 的夹具）。

import Foundation

final class MenuBarSourcesChecks: CheckSuite {
    override class var checks: [Check] {
        [
            Check("Claude Code 与 ChatGPT：两块横排，各自套餐与当前档案的 5 小时剩余", twoTools),
            Check("各块各自按阈值着色、变灰；没有数据是—，过了重置时间是已重置", tintsAndPlaceholders),
            Check("隐藏 ChatGPT 或没有 ChatGPT 默认档案时只有 Claude 一块", claudeOnly),
            Check("隐藏 Claude Code 时只有 ChatGPT 一块", chatgptOnly),
            Check("ChatGPT 的套餐取最近一次刷新响应里的，没有时取 auth.json，都没有时是档案名", chatgptTitle),
            Check("都被隐藏时仍显示 Claude Code（保守默认）", allHidden),
            Check("当前档案不存在或未登录时那一块是—", missingCurrentProfile),
            Check("添加过 Antigravity 账号时排在最右：套餐去掉 Google AI，取 Gemini 组的 5 小时剩余", antigravityBlock),
            Check("Antigravity 没有卡片或被隐藏时不显示；只剩它时单独一块", antigravityVisibility),
            Check("Antigravity 按 Gemini、Argon、Carbon、Claude 和 GPT 的顺序取第一个有数据的 5 小时窗口", antigravityPool),
            Check("Antigravity 没有当前账号（最后读到的没添加或还没读过）：标题 Antigravity，额度—", antigravityNoCurrent),
            Check("Antigravity 超过 30 分钟变灰、过了重置时间是已重置；没有套餐时标题是 Antigravity", antigravityStaleAndTitle),
            Check("Antigravity 套餐的缩写：只去掉开头的 Google AI（不分大小写）", shortTier),
        ]
    }

    // MARK: - 夹具

    static let claudeAccount = UsageAccount(id: "account:u-claude")

    static func chatgptProfile(_ name: String, plan: String? = "plus", userID: String? = "user-me",
                               workspaceID: String? = "ws-1") -> ChatGPTProfile {
        let account = userID == nil
            ? nil
            : ChatGPTAccount(email: "me@example.com", planType: plan, userID: userID, workspaceID: workspaceID)
        return ChatGPTProfile(name: name, codexHome: nil, directory: "/nonexistent/.codex", account: account,
                              status: account == nil ? .notLoggedIn : .canRequestUsage)
    }

    static let chatgptAccount = UsageAccount(id: "chatgpt:user-me:ws-1")

    /// 剩余 remaining%、resetsIn 秒后重置、fetchedAgo 秒前获取的刷新结果
    static func record(_ board: inout UsageBoard, _ account: UsageAccount, remaining: Double,
                       resetsIn: TimeInterval = 3600, fetchedAgo: TimeInterval = 60) {
        let window = UsageWindow(utilization: 100 - remaining, resetsAt: fixedNow.addingTimeInterval(resetsIn))
        let snapshot = UsageSnapshot(fiveHour: window, sevenDay: nil, fetchedAt: fixedNow.addingTimeInterval(-fetchedAgo))
        board.record(UsageRefreshOutcome(account: account, result: .success(snapshot)))
    }

    /// 一个已登录 Claude 档案 "work"（Max 20x，账号 u-claude）
    static func claudeProfiles(_ home: TempHome) throws -> [Profile] {
        try home.makeLoggedInProfile("work", uuid: "u-claude", orgType: "claude_max",
                                     rateLimitTier: "default_claude_max_20x")
        return Array(home.profilesWithLogin().values)
    }

    static func content(_ board: UsageBoard, claude: [Profile], claudeCurrent: String = "work",
                        chatgpt: [ChatGPTProfile], chatgptCurrent: String = "default",
                        reportedPlans: [UsageAccount: String] = [:],
                        antigravity: AntigravityBoard = AntigravityBoard(),
                        hides: MenuBarToolPreferences = MenuBarToolPreferences(),
                        now: Date = fixedNow) -> MenuBarContent {
        board.menuBarContent(claudeCode: claudeCurrent, profiles: claude,
                             chatgpt: chatgptCurrent, chatgptProfiles: chatgpt, reportedPlans: reportedPlans,
                             antigravity: antigravity, preferences: hides, now: now)
    }

    static func lines(_ content: MenuBarContent) throws -> [MenuBarSummary] {
        guard content.blocks.count == 2 else {
            throw CheckFailure(description: "期望两块，得到 \(content)")
        }
        return content.blocks
    }

    static func single(_ content: MenuBarContent) throws -> MenuBarSummary {
        guard content.blocks.count == 1, let summary = content.blocks.first else {
            throw CheckFailure(description: "期望一块，得到 \(content)")
        }
        return summary
    }

    /// 添加了 emails、并读到 quota 的 Antigravity 看板
    static func antigravityBoard(adding emails: [String] = [AntigravityBoardChecks.ultra],
                                 reading quota: AntigravityAccountQuota? = AntigravityBoardChecks.ultraQuota())
        -> AntigravityBoard {
        var board = AntigravityBoard()
        for email in emails { board.add(email) }
        if let quota { _ = board.record(.success(quota), clicked: nil) }
        return board
    }

    static func titles(_ content: MenuBarContent) -> [String] {
        content.blocks.map { $0.titleLine(tierName: tierName, planName: planName) }
    }

    static func quotas(_ content: MenuBarContent) -> [String] {
        content.blocks.map { $0.quotaLine(resetText: "Reset") }
    }

    static let tierName: (SubscriptionTier) -> String = { $0 == .max(multiplier: 20) ? "Max 20x" : "?" }
    static let planName: (String) -> String = { $0 == "pro" ? "Pro" : $0 == "plus" ? "Plus" : "?" + $0 }

    // MARK: - 检查

    static func twoTools() throws {
        let home = try TempHome()
        defer { home.remove() }
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        record(&board, chatgptAccount, remaining: 87)

        let rows = try lines(content(board, claude: try claudeProfiles(home), chatgpt: [chatgptProfile("default")]))
        try expectEqual(rows.map(\.source), [.claudeCode, .chatgpt], "Claude Code 在左、ChatGPT 在右")
        try expectEqual(rows.map { $0.titleLine(tierName: tierName, planName: planName) }, ["Max 20x", "Plus"])
        try expectEqual(rows.map { $0.quotaLine(resetText: "Reset") }, ["42%", "87%"])
        try expectEqual(rows.map(\.profileName), ["work", "default"])
    }

    static func tintsAndPlaceholders() throws {
        let home = try TempHome()
        defer { home.remove() }
        let claude = try claudeProfiles(home)
        let chatgpt = [chatgptProfile("default")]

        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 15)
        record(&board, chatgptAccount, remaining: 60, fetchedAgo: 31 * 60)
        var rows = try lines(content(board, claude: claude, chatgpt: chatgpt))
        try expectEqual(rows.map(\.quotaTint), [.red, .stale], "≤20 红；超过 30 分钟变灰")
        try expectEqual(rows.map { $0.quotaLine(resetText: "Reset") }, ["15%", "60%"])

        board = UsageBoard()
        record(&board, chatgptAccount, remaining: 40, resetsIn: -60)
        rows = try lines(content(board, claude: claude, chatgpt: chatgpt))
        try expectEqual(rows.map { $0.quotaLine(resetText: "已重置") }, ["—", "已重置"])
        try expectEqual(rows.map(\.quotaTint), [.plain, .plain], "没有数字时不着色")
    }

    static func claudeOnly() throws {
        let home = try TempHome()
        defer { home.remove() }
        let claude = try claudeProfiles(home)
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        record(&board, chatgptAccount, remaining: 87)

        let expected = MenuBarSummary(profileName: "work", fiveHour: .remaining(42, tint: .yellow),
                                      tier: .max(multiplier: 20))
        let hidden = try single(content(board, claude: claude, chatgpt: [chatgptProfile("default")],
                                        hides: MenuBarToolPreferences(hidesChatGPT: true)))
        try expectEqual(hidden, expected, "隐藏 ChatGPT")
        try expectEqual(hidden.titleLine(tierName: tierName), "Max 20x")
        try expectEqual(hidden.quotaLine(resetText: "Reset"), "42%")

        // 没有 ~/.codex 时 ChatGPT 档案列表为空（ChatGPTProfileStore.listProfiles）
        try expectEqual(try single(content(board, claude: claude, chatgpt: [])), expected, "没有 ChatGPT 默认档案")
        try expectEqual(try single(content(board, claude: claude, chatgpt: [],
                                           hides: MenuBarToolPreferences(hidesChatGPT: true))), expected)
    }

    static func chatgptOnly() throws {
        let home = try TempHome()
        defer { home.remove() }
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        record(&board, chatgptAccount, remaining: 87)

        let summary = try single(content(board, claude: try claudeProfiles(home),
                                         chatgpt: [chatgptProfile("default"), chatgptProfile("team", plan: "team",
                                                                                              userID: "user-2")],
                                         hides: MenuBarToolPreferences(hidesClaudeCode: true)))
        try expectEqual(summary.source, .chatgpt)
        try expectEqual(summary.profileName, "default")
        try expectEqual(summary.titleLine(tierName: tierName, planName: planName), "Plus")
        try expectEqual(summary.quotaLine(resetText: "Reset"), "87%")
        try expectEqual(summary.quotaTint, .green)
    }

    static func chatgptTitle() throws {
        let home = try TempHome()
        defer { home.remove() }
        let claude = try claudeProfiles(home)
        let board = UsageBoard()
        let hides = MenuBarToolPreferences(hidesClaudeCode: true)
        func title(_ profile: ChatGPTProfile, reported: [UsageAccount: String] = [:]) throws -> String {
            try single(content(board, claude: claude, chatgpt: [profile], chatgptCurrent: profile.name,
                               reportedPlans: reported, hides: hides))
                .titleLine(tierName: tierName, planName: planName)
        }
        try expectEqual(try title(chatgptProfile("default", plan: "plus"), reported: [chatgptAccount: "pro"]), "Pro",
                        "响应里的套餐比 auth.json 新")
        try expectEqual(try title(chatgptProfile("default", plan: "plus")), "Plus")
        try expectEqual(try title(chatgptProfile("default", plan: nil)), "default", "不知道套餐")
        try expectEqual(try title(chatgptProfile("default", userID: nil)), "default", "未登录")
    }

    static func allHidden() throws {
        let home = try TempHome()
        defer { home.remove() }
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        let summary = try single(content(board, claude: try claudeProfiles(home), chatgpt: [chatgptProfile("default")],
                                         antigravity: antigravityBoard(),
                                         hides: MenuBarToolPreferences(hidesClaudeCode: true, hidesChatGPT: true,
                                                                       hidesAntigravity: true)))
        try expectEqual(summary, MenuBarSummary(profileName: "work", fiveHour: .remaining(42, tint: .yellow),
                                                tier: .max(multiplier: 20)))
        // 隐藏了 Claude Code、又没有 ChatGPT 默认档案：也显示 Claude Code
        try expectEqual(try single(content(board, claude: try claudeProfiles(home), chatgpt: [],
                                           hides: MenuBarToolPreferences(hidesClaudeCode: true))).source, .claudeCode)
    }

    static func missingCurrentProfile() throws {
        let home = try TempHome()
        defer { home.remove() }
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        record(&board, chatgptAccount, remaining: 87)
        let rows = try lines(content(board, claude: try claudeProfiles(home), claudeCurrent: "gone",
                                     chatgpt: [chatgptProfile("default"), chatgptProfile("fresh", userID: nil)],
                                     chatgptCurrent: "fresh"))
        try expectEqual(rows.map { $0.quotaLine(resetText: "Reset") }, ["—", "—"])
        try expectEqual(rows.map(\.profileName), ["gone", "fresh"])
    }

    // MARK: - Antigravity

    static func antigravityBlock() throws {
        let home = try TempHome()
        defer { home.remove() }
        var board = UsageBoard()
        record(&board, claudeAccount, remaining: 42)
        record(&board, chatgptAccount, remaining: 87)

        let result = content(board, claude: try claudeProfiles(home), chatgpt: [chatgptProfile("default")],
                             antigravity: antigravityBoard())
        try expectEqual(result.blocks.map(\.source), [.claudeCode, .chatgpt, .antigravity], "从左到右")
        try expectEqual(titles(result), ["Max 20x", "Plus", "Ultra"])
        // Gemini 组 5 小时剩余 71.12 → 71（向下取整）；Claude 和 GPT 组的 15 不取
        try expectEqual(quotas(result), ["42%", "87%", "71%"])
        try expectEqual(result.blocks[2].quotaTint, .green)
        try expectEqual(result.blocks[2].profileName, AntigravityBoardChecks.ultra, "悬停提示用的邮箱")
    }

    static func antigravityVisibility() throws {
        let home = try TempHome()
        defer { home.remove() }
        let claude = try claudeProfiles(home)
        let board = UsageBoard()

        // 没有卡片：读到过额度也不显示（读到没添加的邮箱不建卡片）
        let unadded = antigravityBoard(adding: [])
        try expectEqual(content(board, claude: claude, chatgpt: [], antigravity: unadded).blocks.map(\.source),
                        [.claudeCode])
        try expectEqual(content(board, claude: claude, chatgpt: [], antigravity: antigravityBoard(),
                                hides: MenuBarToolPreferences(hidesAntigravity: true)).blocks.map(\.source),
                        [.claudeCode], "隐藏 Antigravity")
        try expectEqual(content(board, claude: claude, chatgpt: [], antigravity: antigravityBoard()).blocks.map(\.source),
                        [.claudeCode, .antigravity], "没有 ChatGPT 默认档案")
        let alone = try single(content(board, claude: claude, chatgpt: [chatgptProfile("default")],
                                       antigravity: antigravityBoard(),
                                       hides: MenuBarToolPreferences(hidesClaudeCode: true, hidesChatGPT: true)))
        try expectEqual(alone.source, .antigravity)
        try expectEqual(alone.quotaLine(resetText: "Reset"), "71%")
    }

    static func antigravityPool() throws {
        typealias A = AntigravityBoardChecks
        func reading(_ groups: [AntigravityQuotaGroup]) -> String {
            let quota = AntigravityAccountQuota(email: A.ultra, tierName: "Google AI Pro", tierId: nil, groups: groups,
                                                fetchedAt: fixedNow)
            return antigravityBoard(reading: quota).menuBarSummary(now: fixedNow)?.quotaLine(resetText: "Reset") ?? "nil"
        }
        func group(_ kind: AntigravityQuotaGroup.Kind, _ name: String, fiveHour: Double?) -> AntigravityQuotaGroup {
            AntigravityQuotaGroup(kind: kind, displayName: name, models: [],
                                  buckets: [A.bucket(name + "-weekly", .weekly, remaining: 99),
                                            A.bucket(name + "-5h", .fiveHour, remaining: fiveHour)])
        }
        let thirdParty = group(.thirdParty, "Claude and GPT models", fiveHour: 15)
        let carbon = group(.other, "Gemini 4 Carbon", fiveHour: 30)
        let argon = group(.other, "Gemini 4 Argon", fiveHour: 50)
        let other = group(.other, "Something New", fiveHour: 5)

        try expectEqual(reading([thirdParty, carbon, argon, group(.gemini, "Gemini Models", fiveHour: 80)]), "80%",
                        "Gemini 优先，不按接口顺序")
        try expectEqual(reading([thirdParty, carbon, argon, group(.gemini, "Gemini Models", fiveHour: nil)]), "50%",
                        "Gemini 的 5 小时窗口没有数字时取 Argon")
        try expectEqual(reading([thirdParty, carbon]), "30%")
        try expectEqual(reading([other, thirdParty]), "15%", "不在主池里的组排最后")
        try expectEqual(reading([other]), "5%", "只有不在主池里的组时也取")
        // 只有周窗口（Pro 形态）
        try expectEqual(antigravityBoard(adding: [A.pro], reading: A.proQuota()).menuBarSummary(now: fixedNow)?
                            .quotaLine(resetText: "Reset"), "—")
    }

    static func antigravityNoCurrent() throws {
        typealias A = AntigravityBoardChecks
        let notReadYet = antigravityBoard(reading: nil).menuBarSummary(now: fixedNow)
        try expectEqual(notReadYet, MenuBarSummary(profileName: "", source: .antigravity), "添加后还没读到过")
        // 最后读到的是没添加的邮箱：已添加的卡片都是旧快照
        var board = antigravityBoard()
        _ = board.record(.success(A.ultraQuota(email: "other@example.com")), clicked: nil)
        let summary = try unwrap(board.menuBarSummary(now: fixedNow))
        try expectEqual(summary.titleLine(tierName: tierName), "Antigravity")
        try expectEqual(summary.quotaLine(resetText: "Reset"), "—")
        try expectEqual(summary.quotaTint, .plain)
    }

    static func antigravityStaleAndTitle() throws {
        typealias A = AntigravityBoardChecks
        let board = antigravityBoard()
        let stale = try unwrap(board.menuBarSummary(now: A.at(minutes: 31)))
        try expectEqual(stale.quotaLine(resetText: "Reset"), "71%")
        try expectEqual(stale.quotaTint, .stale)
        // Gemini 5 小时窗口 133 分钟后重置
        try expectEqual(board.menuBarSummary(now: A.at(minutes: 134))?.quotaLine(resetText: "已重置"), "已重置")

        let noTier = AntigravityAccountQuota(email: A.ultra, tierName: nil, tierId: nil,
                                             groups: A.ultraQuota().groups, fetchedAt: fixedNow)
        try expectEqual(antigravityBoard(reading: noTier).menuBarSummary(now: fixedNow)?
                            .titleLine(tierName: tierName), "Antigravity")
    }

    static func shortTier() throws {
        try expectEqual(MenuBarSummary.shortAntigravityTier("Google AI Ultra"), "Ultra")
        try expectEqual(MenuBarSummary.shortAntigravityTier("google ai Pro"), "Pro")
        try expectEqual(MenuBarSummary.shortAntigravityTier("Google AI "), "Google AI ", "去掉后为空时保持原样")
        try expectEqual(MenuBarSummary.shortAntigravityTier("Free"), "Free")
        try expectEqual(MenuBarSummary.shortAntigravityTier("Pro (Google AI Ultra)"), "Pro (Google AI Ultra)")
    }
}
