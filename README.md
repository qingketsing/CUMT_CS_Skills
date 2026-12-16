# CUMT_CS_Skills

## 收下这最后的波纹吧.....

面向 AI Agent（如 DeepSeek Harness / DSH）的可复用技能（Skills）集合仓库，用于沉淀课程与实验的自动化操作经验。

每个技能以**独立文件夹**的形式放在仓库根目录下，文件夹内含 `SKILL.md` 及可选的 `references/`、`scripts/` 等资源。

## 目录结构

```
CUMT_CS_Skills/
├── README.md
├── LICENSE
└── netdefense-lab-ops/          # 技能：360 网络攻防训练平台实验执行规程
    ├── SKILL.md                 # 技能主文档（name / description / whenToUse + 规程正文）
    ├── references/
    │   ├── platform-ops.md               # 场景生命周期、控制台入口、坐标
    │   ├── input-channel.md              # SendKeys / 剪贴板 / NOVNC 输入通道避坑
    │   ├── reporting-and-ledger.md       # 报告结构、证据命名、台账字段
    │   └── computer-control-mcp-install.md  # agent-desktop MCP 安装与排错
    └── scripts/
        └── Input.cs                      # Windows 鼠标键盘辅助（SetForegroundWindow / Click 等）
```

## 技能列表

### netdefense-lab-ops — 网络攻防实践 · 实验执行规程

在 **360 网络攻防训练平台** 上执行《网络攻防实践》课程实验的完整规程：

- 读实验材料 → 按 chapter / lesson UUID 开场景 → 只信节点弹窗读 IP → 探测与执行 → 按验收判据取证 → 截图存档 → 销毁场景并回读「暂无数据」→ 写 9 节报告 → 更新 `ENVIRONMENT_STATE.json` / `PROGRESS.md`。
- 包含平台界面操作坐标、NOVNC / SSH / RDP 控制台的输入通道避坑（SendKeys 特殊字符转义、hex 投递等）、取证命名与报告格式（9 节结构、`【已验证】/【理论预期】/【待补充】` 标注）、台账维护方法。
- 也适用于用 agent-desktop MCP 操作本机桌面。

**SKILL 元信息**

| 字段 | 值 |
| --- | --- |
| name | `netdefense-lab-ops` |
| whenToUse | 需要执行《网络攻防实践》（或类似 360 网络攻防训练平台）课程实验、维护 PLAN/PROGRESS/ENVIRONMENT_STATE、写规范化实验报告，或使用 agent-desktop MCP 操作本机桌面时 |

## 使用方法

将对应技能文件夹整体复制到 Agent 的 skills 目录，例如：

```text
~/.dsh/skills/netdefense-lab-ops/
```

（DSH 用户目录下的 `skills` 目录；目录名与 `SKILL.md` 里的 `name` 保持一致。）

在会话中触发该技能后，Agent 会按 `SKILL.md` 的流程执行，并在需要时加载 `references/` 与 `scripts/` 中的资源。

## 许可

本项目采用 **MIT License** 开源，详见 [LICENSE](./LICENSE)。

```text
MIT License

Copyright (c) 2026 qingketsing
```

> 注意：技能文档中涉及的漏洞利用、实验步骤仅用于**授权靶场与课程实验**；请在法律与平台授权范围内使用。
