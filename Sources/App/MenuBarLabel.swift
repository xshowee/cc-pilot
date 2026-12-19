// 菜单栏上显示的内容（显示哪些来源由 Core 的 MenuBarContent 决定，ADR 0009）：
// 每个来源一块、从左到右横排，每块左侧是图标，右侧两行（第一行见 MenuBarSummary.titleLine：套餐，
// 不知道时是档案名；额度）；打开"只显示图标"后只显示图标。
// 悬停提示和读屏说出各来源的当前档案名（Antigravity 是当前账号的邮箱）。
// 额度的文字来自 quotaLine（没刷新过时是"—"，已过重置时间是"已重置"），颜色与列表同一规则
// （quotaTint：剩余百分比的阈值颜色、超过 30 分钟变灰；没有数字时不着色）。

import SwiftUI

struct MenuBarLabel: View {
    let content: MenuBarContent
    let iconOnly: Bool

    var body: some View {
        Group {
            if iconOnly {
                Image(nsImage: MenuBarImage.icon)
                    .renderingMode(.template)
            } else {
                let image = self.image
                // 不着色时用模板图，由系统按菜单栏明暗着色；着色时保留颜色
                Image(nsImage: image)
                    .renderingMode(image.isTemplate ? .template : .original)
            }
        }
        .accessibilityLabel(Text("CC Pilot"))
        .accessibilityValue(description)
        .help(description)
    }

    private var image: NSImage {
        let resetText = String(localized: "Reset")
        return MenuBarImage.image(blocks: content.blocks.map { summary in
            MenuBarImage.Block(source: summary.source,
                               top: summary.titleLine(tierName: AccountText.tierName,
                                                      planName: ChatGPTAccountText.planName),
                               bottom: summary.quotaLine(resetText: resetText),
                               bottomColor: summary.quotaTint.nsColor)
        })
    }

    private var description: Text {
        let blocks = content.blocks
        if blocks.count == 1, let summary = blocks.first {
            switch summary.source {
            case .claudeCode: return Text("Current profile: \(summary.profileName)")
            case .chatgpt: return Text("Current ChatGPT profile: \(summary.profileName)")
            case .antigravity where summary.profileName.isEmpty: return Text(verbatim: "Antigravity")
            case .antigravity: return Text("Current Antigravity account: \(summary.profileName)")
            }
        }
        let parts = blocks.map { summary -> String in
            let name = Self.sourceName(summary.source)
            return summary.profileName.isEmpty ? name : "\(name) \(summary.profileName)"
        }
        return Text("Current profiles: \(ListFormatter.localizedString(byJoining: parts))")
    }

    private static func sourceName(_ source: MenuBarSource) -> String {
        source.tool?.displayName ?? AntigravitySectionDivider.title
    }
}
