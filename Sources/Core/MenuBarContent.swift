// 菜单栏显示什么（ADR 0009）：显示的每个来源一块，从左到右 Claude Code、ChatGPT、Antigravity 横排；
// 每块都是"套餐 / 5 小时剩余"两行（MenuBarSummary），左侧是这个来源的图标（界面 MenuBarImage 画）。
// 显示几块都是同一种画法（取代 chatgpt-profiles ticket 11 两个工具时"每行一个工具"的上下两行）。
//
// 一个来源显示 ⇔ 设置里没有隐藏它，且：
// - Claude Code：总是有（面板也总是显示它）；
// - ChatGPT：有默认档案（没有 ~/.codex 时档案列表为空，ChatGPTProfileStore.listProfiles）；
// - Antigravity：添加过账号（看板里有卡片；它不是工具，见 ADR 0008、0009）。
// 一个都不显示（都被隐藏，或没隐藏的都不存在）时显示 Claude Code，不让菜单栏变空；设置菜单也不允许把可显示的都关掉。
// "只显示图标"模式不经过这里（MenuBarLabel 直接画图标）。
//
// Claude Code / ChatGPT 的额度取自额度看板里当前档案所在账号的 5 小时窗口（AccountUsage.fiveHour：刷新与实时额度合并后
// 的数字）；ChatGPT 账号的键见 ChatGPTAccountKey.usageAccount。
// Antigravity 取最后读到的邮箱的卡片（它已添加时；否则没有当前账号，显示"—"），按主池优先级
// Gemini -> Argon -> Carbon -> Claude & GPT（AntigravityBoard.poolRank）第一个有数据的 5 小时窗口；
// 显示规则（剩余、"已重置"、颜色、超过 30 分钟变灰）同卡片，都来自 UsageReading。

import Foundation

/// 菜单栏一块说的是哪一方。Antigravity 不是工具（不在 Tool 里），只在菜单栏与工具并列
enum MenuBarSource: Hashable, Sendable {
    case claudeCode
    case chatgpt
    case antigravity

    /// 对应的工具；Antigravity 为 nil
    var tool: Tool? {
        switch self {
        case .claudeCode: return .claudeCode
        case .chatgpt: return .chatgpt
        case .antigravity: return nil
        }
    }
}

/// 设置里"菜单栏显示哪些来源"（UserDefaults，界面在 SettingsMenu）。默认都显示。
struct MenuBarToolPreferences: Equatable {
    var hidesClaudeCode = false
    var hidesChatGPT = false
    var hidesAntigravity = false
}

/// 菜单栏的内容：从左到右的各块，至少一块
struct MenuBarContent: Equatable {
    let blocks: [MenuBarSummary]
}

extension UsageBoard {
    /// 菜单栏的内容（见文件头）。
    /// - claudeCode / profiles：Claude Code 当前档案名与档案列表
    /// - chatgpt / chatgptProfiles：ChatGPT 当前档案名与档案列表（没有默认档案时为空）
    /// - reportedPlans：最近一次刷新响应里的套餐（按账号，UsageModel.reportedPlans），比 auth.json 里的新
    /// - antigravity：Antigravity 看板（没有卡片时不显示这一块）
    func menuBarContent(claudeCode claudeName: String, profiles: [Profile],
                        chatgpt chatgptName: String, chatgptProfiles: [ChatGPTProfile],
                        reportedPlans: [UsageAccount: String],
                        antigravity: AntigravityBoard,
                        preferences: MenuBarToolPreferences, now: Date) -> MenuBarContent {
        let claude = menuBarSummary(currentProfile: claudeName, profiles: profiles, now: now)
        var blocks: [MenuBarSummary] = []
        if !preferences.hidesClaudeCode { blocks.append(claude) }
        if !preferences.hidesChatGPT, !chatgptProfiles.isEmpty {
            let profile = chatgptProfiles.first { $0.name == chatgptName }
            let reading = profile.flatMap { usage(for: $0) }?.fiveHour(now: now) ?? .unavailable
            let plan = profile.flatMap { $0.usageAccount.flatMap { reportedPlans[$0] } ?? $0.account?.planType }
            blocks.append(MenuBarSummary(profileName: chatgptName, fiveHour: reading, source: .chatgpt,
                                         chatgptPlan: plan))
        }
        if !preferences.hidesAntigravity, let summary = antigravity.menuBarSummary(now: now) {
            blocks.append(summary)
        }
        return MenuBarContent(blocks: blocks.isEmpty ? [claude] : blocks)
    }
}

extension AntigravityBoard {
    /// 菜单栏的 Antigravity 一块（见文件头）；没有卡片时为 nil
    func menuBarSummary(now: Date) -> MenuBarSummary? {
        guard !emails.isEmpty else { return nil }
        guard let card = cards(now: now).first(where: { !$0.isOldSnapshot }) else {
            return MenuBarSummary(profileName: "", source: .antigravity)
        }
        // 按主池名次排（不在主池里的组排最后），同名次保持接口顺序
        let ranked = card.groups.enumerated().sorted {
            let a = Self.poolRank($0.element.kind, displayName: $0.element.displayName) ?? Int.max
            let b = Self.poolRank($1.element.kind, displayName: $1.element.displayName) ?? Int.max
            return (a, $0.offset) < (b, $1.offset)
        }.map(\.element)
        let reading = ranked.lazy.flatMap(\.buckets)
            .first { $0.window == .fiveHour && $0.reading != .unavailable }?.reading ?? .unavailable
        return MenuBarSummary(profileName: card.email, fiveHour: reading, source: .antigravity,
                              antigravityTier: card.tierName)
    }
}
