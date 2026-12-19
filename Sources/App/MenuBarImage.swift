// 把菜单栏的内容画成一张图片（ADR 0009）：显示的每个来源一块，从左到右横排，块之间空 blockGap。
// MenuBarExtra 的 label 里放 VStack 两个 Text 会被压成一行，所以沿用 codex-pilot 的做法：
// 画成 22pt 高的图片；整张不着色时是模板图（isTemplate），由系统按菜单栏的明暗着色。
// 每块是两行文字（MenuBarSummary.titleLine：套餐，不知道时是档案名；额度），左侧是这一方的图标，竖直方向对准两行文字的中线，
// 一眼看出说的是哪一方（Pro 等套餐名几方都有）；两行文字在图标右侧的区域里互相居中。找不到图标时这一块只画文字。
// 图标：Claude Code / ChatGPT 用 ToolIcon 的 .menuBarSummary 规格（14pt，Claude 15pt）；Antigravity 用面板分割线那张
// 彩色的 AntigravityIcon（14pt，原样画，不着色）。
// 着色：有品牌色的（Claude Code，ToolIcon.brandColor）画 tinted(..., color: 品牌色)；ChatGPT 整张是模板图时画模板图，
// 不是时画 tinted(..., color: .labelColor)（黑色模板图在深色菜单栏上看不见）。
// 额度一行需要着色时（ticket 12），或画了品牌色、彩色图标时，整张就不是模板图：不着色的文字改用 labelColor
// （绘制时按菜单栏明暗取色），额度用传入的颜色（过期灰也是动态色，同样在绘制时按菜单栏明暗取浅色/深色那个，ticket 26）。
// "只显示图标"模式用的图标（icon）也放在这里。

import AppKit

@MainActor
enum MenuBarImage {
    /// 第一行（MenuBarSummary.titleLine）的最大宽度（pt），超出时中间截断
    static let maxWidth: CGFloat = 96

    /// "只显示图标"模式的图标（ticket 17）：Resources/MenuBarIcon.png 与 @2x，18pt 的单色模板图，
    /// 由系统按菜单栏明暗着色。由 scripts/make-icons.sh 从 Resources/Icons/MenuBarIcon.svg 生成。
    /// 不在 App 包里运行（找不到资源）时退回 SF Symbol。
    static let icon: NSImage = {
        let image = Bundle.main.image(forResource: "MenuBarIcon")
            ?? NSImage(systemSymbolName: "person.2.circle", accessibilityDescription: nil)
            ?? NSImage()
        image.isTemplate = true
        return image
    }()

    /// 两块之间的空白（pt）
    static let blockGap: CGFloat = 8

    private static var cachedKey: [AnyHashable] = []
    private static var cachedImage: NSImage?

    /// 菜单栏上的一块：来源、两行文字（titleLine、quotaLine）、额度的颜色（nil 表示不着色）
    struct Block: Hashable {
        let source: MenuBarSource
        let top: String
        let bottom: String
        let bottomColor: NSColor?
    }

    /// 各块从左到右横排。所有块都不着色、也没有品牌色或彩色图标时画成模板图
    static func image(blocks: [Block]) -> NSImage {
        let key: [AnyHashable] = blocks
        if key == cachedKey, let cachedImage { return cachedImage }

        let colorIcons = blocks.map { colorIcon($0.source) }
        let isTemplate = blocks.allSatisfy { $0.bottomColor == nil } && colorIcons.allSatisfy { $0 == nil }
        let fonts = [NSFont.systemFont(ofSize: 10.5, weight: .medium),
                     NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)]
        // 字符串绘制自带基线留白，偏移一下让两行可见部分都落在 22pt 的状态栏里
        let lineY: [CGFloat] = [10, -2]
        // 两行文字可见部分的中线：第二行的基线与第一行大写字母顶端之间
        let middle = ((lineY[1] - fonts[1].descender) + (lineY[0] - fonts[0].descender + fonts[0].capHeight)) / 2

        let drawn = zip(blocks, colorIcons).map { block, colorIcon in
            let colors: [NSColor] = isTemplate ? [.black, .black] : [.labelColor, block.bottomColor ?? .labelColor]
            let lines = zip([block.top, block.bottom], zip(fonts, colors)).map { value, style in
                truncated(value, font: style.0, color: style.1, maxWidth: maxWidth)
            }
            let icon = colorIcon ?? block.source.tool.flatMap {
                isTemplate ? ToolIcon.template($0, .menuBarSummary) : ToolIcon.tinted($0, .menuBarSummary, color: .labelColor)
            }
            let iconSize = icon?.size.width ?? 0
            let iconWidth = icon == nil ? 0 : iconSize + 4
            let textWidth = ceil(lines.map { $0.size().width }.max() ?? 0)
            return (icon: icon, iconSize: iconSize, iconWidth: iconWidth, lines: lines, textWidth: textWidth,
                    width: ceil(iconWidth + textWidth) + 4)
        }
        let width = drawn.map(\.width).reduce(0, +) + blockGap * CGFloat(max(drawn.count - 1, 0))
        let image = NSImage(size: NSSize(width: width, height: 22), flipped: false) { _ in
            var x0: CGFloat = 0
            for block in drawn {
                if let icon = block.icon {
                    let size = block.iconSize
                    let iconY = ((middle - size / 2) * 2).rounded() / 2
                    icon.draw(in: NSRect(x: x0 + 2, y: min(max(iconY, 0), 22 - size), width: size, height: size))
                }
                for (index, line) in block.lines.enumerated() {
                    let x = x0 + 2 + block.iconWidth + ((block.textWidth - line.size().width) * 2).rounded() / 4
                    line.draw(at: NSPoint(x: x, y: lineY[index]))
                }
                x0 += block.width + blockGap
            }
            return true
        }
        image.isTemplate = isTemplate
        cachedKey = key
        cachedImage = image
        return image
    }

    /// 不跟菜单栏明暗着色的图标：Claude Code 涂成品牌色，Antigravity 是原样的彩色图；
    /// 其他来源或找不到图标时为 nil
    private static func colorIcon(_ source: MenuBarSource) -> NSImage? {
        switch source {
        case .antigravity:
            return antigravityIcon
        case .claudeCode, .chatgpt:
            return source.tool.flatMap { tool in
                ToolIcon.brandColor(tool).flatMap { ToolIcon.tinted(tool, .menuBarSummary, color: $0) }
            }
        }
    }

    /// Antigravity 的彩色图标（同面板分割线 AntigravitySectionDivider 的资源与边长）；不在 App 包里运行时为 nil
    private static let antigravityIcon: NSImage? = {
        guard let image = Bundle.main.image(forResource: "AntigravityIcon")?.copy() as? NSImage else { return nil }
        image.size = NSSize(width: AntigravitySectionDivider.iconPoints, height: AntigravitySectionDivider.iconPoints)
        image.accessibilityDescription = AntigravitySectionDivider.title
        return image
    }()

    /// 超过 maxWidth 时从中间截断，保留开头和结尾（档案名常以序号或用途结尾）
    private static func truncated(_ value: String, font: NSFont, color: NSColor,
                                  maxWidth: CGFloat) -> NSAttributedString {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        func make(_ s: String) -> NSAttributedString { NSAttributedString(string: s, attributes: attributes) }
        let full = make(value)
        guard full.size().width > maxWidth else { return full }
        let chars = Array(value)
        var keep = chars.count - 1
        while keep > 1 {
            let head = chars.prefix((keep + 1) / 2), tail = chars.suffix(keep / 2)
            let candidate = make(String(head) + "…" + String(tail))
            if candidate.size().width <= maxWidth { return candidate }
            keep -= 1
        }
        return make(String(chars.prefix(1)) + "…")
    }
}
