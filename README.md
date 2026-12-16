# CUMT_CS_Skills

## 收下这最后的波纹吧.....

面向 AI Agent（如 DeepSeek Harness / DSH）的可复用技能（Skills）集合仓库，用于沉淀课程与实验的自动化操作经验。

每个技能以**独立文件夹**的形式放在仓库根目录下，文件夹内含 `SKILL.md` 及可选的 `references/`、`scripts/` 等资源。

## 目录结构

```
CUMT_CS_Skills/
├── README.md
├── LICENSE
├── netdefense-lab-ops/          # 技能：360 网络攻防训练平台实验执行规程
│   ├── SKILL.md                 # 技能主文档（name / description / whenToUse + 规程正文）
│   ├── references/
│   │   ├── platform-ops.md               # 场景生命周期、控制台入口、坐标
│   │   ├── input-channel.md              # SendKeys / 剪贴板 / NOVNC 输入通道避坑
│   │   ├── reporting-and-ledger.md       # 报告结构、证据命名、台账字段
│   │   └── computer-control-mcp-install.md  # agent-desktop MCP 安装与排错
│   └── scripts/
│       └── Input.cs                      # Windows 鼠标键盘辅助（SetForegroundWindow / Click 等）
└── linux-lab-autosubmit/        # 技能：Linux 内核实验自动领题 / 做题 / 写报告 / 提交
    ├── SKILL.md                 # 技能主文档（Codex 版）
    ├── CLAUDE.md                # 项目说明
    ├── agents/openai.yaml       # Codex agent 配置
    ├── .claude/skills/linux-lab-autosubmit.md   # Claude Code 版技能定义
    ├── references/
    │   ├── environment-discovery.md        # 教程 / 实验环境发现
    │   └── report-workflow.md              # 实验报告 DOCX 生成流程
    ├── scripts/
    │   ├── platform_tasks.ps1              # CodeCode 平台任务列举 / 领题
    │   └── render_report_docx.py           # 实验报告 DOCX 渲染
    └── tests/
        ├── create_mock_docx.py
        ├── test_skill.ps1
        └── validate_docx.py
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

### linux-lab-autosubmit — Linux 内核实验自动提交

作者：[@qianmo-su](https://github.com/qianmo-su)

在 **CodeCode 平台**（默认 `http://202.119.201.215`）上端到端自动完成 Linux 内核 / 操作系统实验的代码任务与报告任务：

- 登录 → 发现课程 → 分页枚举全部 mission（区分代码题 / 报告题 / 已领取）→ 领取（`claim-code` / `claim-report`，遵守 1 分钟冷却）→ clone 生成的仓库 → 读教程与模板 → 完成代码（syscall 表、头文件、实现文件、makefile、用户程序等）→ 本地验证 → 生成 `lab-report.docx`（保留模板、填元数据、截图 / 流程图）→ 分别 commit / push → 清理带凭据的 remote URL。
- 含平台坑位经验：报告题 claim 遇 500 时改用 ASCII 项目名重试、报告仓库只替换 `lab-report.docx`、凭据不落盘、push 后重置 origin 等。

**SKILL 元信息**

| 字段 | 值 |
| --- | --- |
| name | `linux-lab-autosubmit` |
| description | Automate Linux lab course work on the configured CodeCode platform (discover course, enumerate tasks, claim, clone, code, report, commit, push) |
| 需要输入 | 平台 username / password（报告任务另需：姓名、学号、年级、专业、指导教师、课程名）|
| 默认平台 URL | `http://202.119.201.215` |

## 使用方法

将对应技能文件夹整体复制到 Agent 的 skills 目录，例如：

```text
~/.dsh/skills/netdefense-lab-ops/
~/.dsh/skills/linux-lab-autosubmit/
```

（DSH 用户目录下的 `skills` 目录；目录名与 `SKILL.md` 里的 `name` 保持一致。）

在会话中触发该技能后，Agent 会按 `SKILL.md` 的流程执行，并在需要时加载 `references/` 与 `scripts/` 中的资源。

> `linux-lab-autosubmit` 在 Claude Code 下可使用 `.claude/skills/linux-lab-autosubmit.md`；在 Codex 下使用根目录 `SKILL.md` 与 `agents/openai.yaml`。

## 致谢

感谢为本仓库贡献技能的同学们：

- [@qianmo-su](https://github.com/qianmo-su)：贡献了 `linux-lab-autosubmit` 技能（Linux 内核实验自动领题、做题、生成报告与提交）。

## 许可

本项目采用 **MIT License** 开源，详见 [LICENSE](./LICENSE)。

```text
MIT License

Copyright (c) 2026 qingketsing
```

> 注意：技能文档中涉及的漏洞利用、实验步骤仅用于**授权靶场与课程实验**；请在法律与平台授权范围内使用。
