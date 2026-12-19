// 面板底部的设置菜单（齿轮图标）：顶部是"关于 CC Pilot"（ticket 27），然后是"登录时启动"、
// "菜单栏只显示图标"、菜单栏分别显示 Claude Code / ChatGPT / Antigravity（chatgpt-profiles ticket 11、ADR 0009；
// 有 ChatGPT 默认档案、添加过 Antigravity 账号时才有它们的开关，只有 Claude Code 可显示时一个开关都没有；
// 不能把可显示的都关掉：只剩一个显示时它的开关不可用）、zsh 接入（ticket 08）、"实时额度"开关（token-usage ticket 04）、
// "清空全部账号的累计…"（token-usage ticket 07：在面板里显示确认条，不弹系统对话框）、"自动检查更新"、"检查更新…"。
// 定时检查发现新版本时，图标换成下载箭头，菜单项变成"有可用更新…"。
// Updater 和 LaunchAtLoginModel 在 App 启动时创建（CCPilotApp），通过 environmentObject 传进来。

import SwiftUI

struct SettingsMenu: View {
    @EnvironmentObject private var updater: Updater
    @EnvironmentObject private var launchAtLogin: LaunchAtLoginModel
    @EnvironmentObject private var shellIntegration: ShellIntegrationModel
    @EnvironmentObject private var tokenStats: TokenStatsModel
    @EnvironmentObject private var chatgpt: ChatGPTProfileListModel
    @EnvironmentObject private var antigravity: AntigravityModel
    @AppStorage(MenuBarPreferences.iconOnlyKey) private var menuBarIconOnly = false
    @AppStorage(MenuBarPreferences.hidesClaudeCodeKey) private var menuBarHidesClaudeCode = false
    @AppStorage(MenuBarPreferences.hidesChatGPTKey) private var menuBarHidesChatGPT = false
    @AppStorage(MenuBarPreferences.hidesAntigravityKey) private var menuBarHidesAntigravity = false
    /// 状态栏转发开关：存在 ~/.claude-profiles/.live-quota/disabled 里（包装函数读它），菜单打开时重读
    @State private var liveQuotaOn = LiveQuotaFiles().isForwardingEnabled

    var body: some View {
        Menu {
            Button("About CC Pilot") { AboutPanel.show() }
            Divider()
            Toggle("Launch at Login", isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { launchAtLogin.setEnabled($0) }
            ))
            Toggle("Show only an icon in the menu bar", isOn: $menuBarIconOnly)
            if chatgpt.isVisible || antigravity.isVisible {
                sourceToggle("Show Claude Code in the menu bar", hidden: $menuBarHidesClaudeCode)
                if chatgpt.isVisible {
                    sourceToggle("Show ChatGPT in the menu bar", hidden: $menuBarHidesChatGPT)
                }
                if antigravity.isVisible {
                    sourceToggle("Show Antigravity in the menu bar", hidden: $menuBarHidesAntigravity)
                }
            }
            if shellIntegration.isAvailable {
                if shellIntegration.isConnected {
                    Button("Remove zsh Integration…") { shellIntegration.disconnectWithConfirmation() }
                } else {
                    Button("Set Up zsh Integration…") { shellIntegration.connectWithConsent() }
                }
                Toggle("Live Quota from Claude Code Status Line", isOn: Binding(
                    get: { liveQuotaOn },
                    set: { on in
                        do {
                            try LiveQuotaFiles().setForwardingEnabled(on)
                        } catch {
                            NSLog("CC Pilot: 无法更改实时额度开关：%@", String(describing: error))
                        }
                        liveQuotaOn = LiveQuotaFiles().isForwardingEnabled
                    }
                ))
            }
            Divider()
            Button("Clear Cumulative Usage for All Accounts…") { tokenStats.confirmingClearAll = true }
            Divider()
            Toggle("Automatically Check for Updates", isOn: Binding(
                get: { updater.automaticallyChecksForUpdates },
                set: { updater.setAutomaticallyChecksForUpdates($0) }
            ))
            Divider()
            Button(updater.hasPendingUpdate
                   ? String(localized: "Update Available…")
                   : String(localized: "Check for Updates…")) {
                updater.checkForUpdates()
            }
            .disabled(!updater.canCheckForUpdates)
        } label: {
            Image(systemName: updater.hasPendingUpdate ? "arrow.down.circle.fill" : "gearshape")
                .font(.system(size: 12, weight: .medium))
                .accessibilityLabel(Text("Settings"))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .onAppear {
            launchAtLogin.refresh()
            shellIntegration.refresh()
            liveQuotaOn = LiveQuotaFiles().isForwardingEnabled
        }
    }

    /// 菜单栏显示的、可显示的来源个数（Claude Code 总是可显示）
    private var shownSourceCount: Int {
        let sources = [(available: true, hidden: menuBarHidesClaudeCode),
                       (available: chatgpt.isVisible, hidden: menuBarHidesChatGPT),
                       (available: antigravity.isVisible, hidden: menuBarHidesAntigravity)]
        return sources.filter { $0.available && !$0.hidden }.count
    }

    /// 菜单栏显示某个来源的开关：只剩它一个显示时不可用
    private func sourceToggle(_ title: LocalizedStringKey, hidden: Binding<Bool>) -> some View {
        Toggle(title, isOn: Binding(get: { !hidden.wrappedValue }, set: { hidden.wrappedValue = !$0 }))
            .disabled(!hidden.wrappedValue && shownSourceCount <= 1)
    }
}
