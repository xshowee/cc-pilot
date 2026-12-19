// App 入口。只负责把各部分组装起来；界面只调用 App 核心（Sources/Core），不自己读文件。
//
// 本目录（Sources/App）的约定：
// - 界面文字一律写英文原文，用 SwiftUI 的 Text("…") / Button("…") 或 String(localized: "…")，
//   中文翻译放在 Resources/zh-Hans.lproj/Localizable.strings（键就是英文原文，插值写成 %@ / %lld）。
// - 状态用 ObservableObject（目标系统 macOS 13，不能用 Observation）。
// - 一个视图一个文件，后续 ticket 新增功能时新增文件，尽量不改同一个文件。

import SwiftUI

@main
struct CCPilotApp: App {
    @StateObject private var profiles: ProfileListModel
    @StateObject private var current: CurrentProfileModel
    @StateObject private var usage: UsageModel
    @StateObject private var actions = ProfileActionsModel()
    @StateObject private var chatgpt: ChatGPTProfileListModel
    @StateObject private var kimi: KimiModel
    @StateObject private var antigravity: AntigravityModel
    @AppStorage(MenuBarPreferences.iconOnlyKey) private var menuBarIconOnly = false
    @AppStorage(MenuBarPreferences.hidesClaudeCodeKey) private var menuBarHidesClaudeCode = false
    @AppStorage(MenuBarPreferences.hidesChatGPTKey) private var menuBarHidesChatGPT = false
    @AppStorage(MenuBarPreferences.hidesAntigravityKey) private var menuBarHidesAntigravity = false
    // Sparkle、"登录时启动"与 ccp 的安装（见 AppDelegate.swift）
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        // 档案列表、当前档案和实时额度共用一个文件监听
        let changes = ProfileChangeFeed()
        let profiles = ProfileListModel(changes: changes)
        let usage = UsageModel(changes: changes)
        usage.follow(profiles: profiles.$profiles)
        _profiles = StateObject(wrappedValue: profiles)
        _current = StateObject(wrappedValue: CurrentProfileModel(changes: changes))
        _usage = StateObject(wrappedValue: usage)
        // Kimi Code 只显示额度（ADR 0007）：换 key 时要让 usage 忘掉旧数字
        _kimi = StateObject(wrappedValue: KimiModel(usage: usage))
        // Antigravity 只显示额度：启动时读回存下的快照；刷新与 Kimi Code 等同一队列
        _antigravity = StateObject(wrappedValue: AntigravityModel(usage: usage))
        // ChatGPT 的档案另用一个文件监听（~/.codex-profiles 与各档案 auth.json），与 Claude 一侧互不触发
        _chatgpt = StateObject(wrappedValue: ChatGPTProfileListModel(changes: ProfileChangeFeed(watching: .chatgptAuth)))
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(profiles: profiles, current: current, usage: usage, actions: actions, chatgpt: chatgpt)
                .environmentObject(appDelegate.updater)
                .environmentObject(appDelegate.launchAtLogin)
                .environmentObject(appDelegate.shellIntegration)
                .environmentObject(appDelegate.tokenStats)
                .environmentObject(chatgpt)
                .environmentObject(kimi)
                .environmentObject(antigravity)
        } label: {
            MenuBarLabel(content: usage.board.menuBarContent(
                            claudeCode: current.name, profiles: profiles.profiles,
                            chatgpt: chatgpt.currentName, chatgptProfiles: chatgpt.profiles,
                            reportedPlans: usage.reportedPlans,
                            antigravity: antigravity.board,
                            preferences: MenuBarToolPreferences(hidesClaudeCode: menuBarHidesClaudeCode,
                                                                hidesChatGPT: menuBarHidesChatGPT,
                                                                hidesAntigravity: menuBarHidesAntigravity),
                            now: usage.now),
                         iconOnly: menuBarIconOnly)
        }
        .menuBarExtraStyle(.window)
    }
}
