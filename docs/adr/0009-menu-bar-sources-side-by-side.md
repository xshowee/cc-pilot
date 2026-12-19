# 菜单栏各来源横排，Antigravity 也显示在菜单栏

菜单栏显示的每个来源（Claude Code、ChatGPT、Antigravity）都画成一块，从左到右横排，块之间空 8pt。每块都是原来"只显示一个工具"的样子：左侧是图标，右侧上一行是套餐、下一行是 5 小时剩余。显示几块都用这同一种画法。这推翻了两条旧决定：chatgpt-profiles ticket 11 的"两个工具时每行一个工具、上下两行"，以及 ADR 0008 的"Antigravity 不显示在顶部菜单栏"。Antigravity 仍然不是工具：不进 `enum Tool`，菜单栏另用 `MenuBarSource` 区分三方。

- **Antigravity 显示什么**：取最后读到的邮箱对应的卡片（这个邮箱已添加时），按主池优先级 `Gemini -> Argon -> Carbon -> Claude & GPT`，取第一个有数据的 5 小时窗口。这个优先级与统计面板对齐窗口时用的相同（`AntigravityBoard.poolRank`）。不在主池里的组排在最后。剩余、"已重置"、颜色、超过 30 分钟变灰都沿用 `UsageReading`。套餐去掉 `Google AI ` 前缀（"Google AI Ultra" 显示为 "Ultra"），否则这一块宽约 100pt；面板里仍显示全名。不知道套餐、或者没有当前账号（最后读到的邮箱没添加过，或者还没读到过）时，上一行显示 "Antigravity"，不把邮箱放上菜单栏；没有当前账号时下一行显示"—"。
- **何时显示**：Antigravity 添加过账号（看板里有卡片）而且没被隐藏时才显示，排在最右。设置菜单多一个"菜单栏显示 Antigravity"开关。只有 Claude Code 可显示时不出现这些开关。最后一个仍在显示的来源不能关掉；万一一个都不显示，就显示 Claude Code。
- **图标**：Antigravity 直接用面板分割线那张彩色的 `AntigravityIcon`（14pt），不另做单色模板图。用户看过效果图（彩色与单色、8pt 与 12pt 间隔对比）后选了彩色。

## Considered Options

- **左右分栏**：三个都显示时排成 2+1，左列是原来的上下两行（Claude Code、ChatGPT），右列是 Antigravity。没有采用：分栏、上下两行、单块要分别画，三套画法并存；用户更想要统一的样子。
- **设置里最多选两个来源**：不改绘制代码。没有采用：用户希望三个能同时显示。
- **把 Antigravity 加进 `Tool`**：没有采用。`Tool` 牵涉档案和切换，Antigravity 没有档案（ADR 0008）。

## Consequences

- 菜单栏变宽了：两块约 100pt，三块一般约 160pt，套餐名长、显示"已重置"时约 185pt。原来两个工具上下两行只有约 42pt。在带刘海的屏幕上，菜单栏项目多时，cc-pilot 更容易被系统藏起来；嫌宽时可以用"只显示图标"或关掉某个来源。
- 菜单栏仍然只读快照：Antigravity 一块的数字只在手动刷新或桌面端对话活动带来的被动更新后变化（ADR 0008），不为菜单栏额外读取。
- Kimi Code 仍不显示在菜单栏（ADR 0007）。要加的话，按同样的方式多加一块即可。
