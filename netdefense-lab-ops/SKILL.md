---
name: netdefense-lab-ops
description: 在“360 网络攻防训练平台”上执行《网络攻防实践》课程实验的完整规程：读材料→开场景→操作机/靶机取证→销毁场景→写 9 节报告并维护台账。包含平台界面操作坐标、NOVNC/SSH/RDP 控制台的输入通道避坑、取证命名与报告格式、ENVIRONMENT_STATE/PROGRESS 维护方法。
whenToUse: 需要帮用户执行《网络攻防实践》（或类似 360 网络攻防训练平台）的课程实验、维护 PLAN/PROGRESS/ENVIRONMENT_STATE、写规范化实验报告时；也要用 agent-desktop MCP 操作本机桌面时。
---

# 网络攻防实践 · 实验执行规程

## 材料与路径约定（workspace 内）

- 课程材料：`攻防\攻防\第NN章-<主题>-实践\实验XX-<名称>\`（`实验介绍.md`、`实验文档.pdf`，有时带 `实验步骤指导.md`、`附件\`）。
- 报告：`reports\第NN章\实验XX-<名称>.md`；证据：`evidence\第NN章\实验XX-<名称>\`。
- 台账：`ENVIRONMENT_STATE.json`；进度：`PROGRESS.md`；计划：`PLAN.md`。
- 工具脚本：`tools\Input.cs` 等，位于 workspace 的 `tools\` 下。

## 时间戳约定（强制）

**从 2026-12-17 起，之后每条实验命令都必须带 `date` 并留下时间戳**（用户明确要求，务必遵守）。

- 在 Kali/靶机终端里，每条命令前先 `date` 输出当前时间，再执行命令：
  - 单行：`date '+%F %T'; <命令>`（例：`date '+%F %T'; curl -s 'http://192.168.0.63/...'`）
  - 多行脚本：首行 `date '+%F %T %Z'`，再写后续命令。
  - 通过平台「剪切板」对话框或 `echo <hex> | xxd -r -p | bash` 输入时，把 `date` 放在同一段命令的最前面，保证回显里有“时间戳 + 命令 + 输出”的连续记录。
- `date` 只作为独立语句放在开头（不要塞进管道里污染解析/文件内容），后面用 `;` 接真正的命令。
- 结果落盘时（`curl -o`、重定向、`tee` 等），文件名或日志内容里不要再混合 date 行；时间戳留在终端回显与截图中即可。
- 宿主端 PowerShell 命令同样带时间：先 `Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'` 再执行；或输出 `[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')]` 作为步骤标记。
- **截图取证要包含时间戳行**：关键截图应能看到命令前的 `date` 输出；报告 §4 的每一步写对应时间（Asia/Shanghai）。
- 台账 `created_at` / `destroyed_at` / `updated_at` 与报告元信息里的时间用带时区的 ISO 8601（如 `2026-12-17T15:52:01+08:00`），时间以终端 `date` 回显为准。
- 若某条命令已经执行但没带 `date`：事后补跑 `date` 并把回显一并截图说明，或在报告 §7 注明该步骤时间戳缺失；不得编造时间。

## 每个实验的固定 12 步

1. **读材料**：先看 `实验文档.pdf`（用 office skill 的 `office_render` 渲染）和 `实验步骤指导.md`。官方 payload/判据通常写在里面，能节省大量试错时间。`实验介绍.md` 往往只有一句原理。
2. **定位课时**：从 `PLAN.md`/`PROGRESS.md` 拿到 chapter_uuid、lesson_uuid、plan_uuid、course_uuid。注意 lesson UUID ≠ 实验序号。
3. **开场景**：在课时页点「实验场景」→「开启场景」→ 等约 50 秒 →「申请成功」→「进入场景」→ 点「操作机」节点弹窗读 IP/系统/账号/服务（SSH/NOVNC/RDP）→ 必要时点「进入终端」。
   - **同一账号同时只能开一个场景**：换实验前必须先销毁上一个。
4. **进入终端**：Kali → 默认(NOVNC) 更稳；win10 → NOVNC（RDP 会把 console 会话锁掉，NOVNC 会显示登录界面，用弹窗给的密码登录）；纯文本可选 SSH。
5. **探测 + 执行注入**：按官方 payload，用 `curl` / PowerShell / 浏览器完成；**每条命令前带 `date '+%F %T';`**（见“时间戳约定”）并在同一会话里逐条留证据。
6. **取证**：拿到库名/表/列/flag（或本实验规定的返回值）。每步截图存入证据目录，命名 `<章代码><实验代码>_NN_说明.png`（例：`C9B_170_继续_库名.png`）。
7. **写 9 节报告**（见下）。
8. **更新台账/进度**：`ENVIRONMENT_STATE.json` 增/改条目，`PROGRESS.md` 更新章节状态与时间线。
9. **销毁场景**：刷新前先 F5，再点浮窗「场景信息」→「销毁场景」→ 刷新 → 面板显示「**暂无数据**」→ 截图留证。
10. **收尾**：确保台账里无 `status != destroyed` 的环境；把本轮结论/坑写进报告 §7。
11. **工具替代**（如平台无 Burp 面板而用 curl/PowerShell 循环）要如实写进报告 §7 与台账 `anomaly`。
12. 若实验失败的：不写正式报告，进「未成功记录」，并说明原因与补做建议。

## 9 节报告结构（固定）

1. 实验目的 2. 实验原理 3. 实验环境 4. 实验过程 5. 实验截图与证据 6. 实验结果及分析 7. 实验问题与解决方法 8. 实验总结 9. 未完成项与后续

- 第 6 节用表格「验证项 / 结果 / 判定」，判定只能写【已验证】【理论预期】【待补充】三者之一。
- 逐条列出证据图号与文件名。
- 没验证的写【待补充】或【理论预期】，不要写成已验证。

## 关键约束（避免踩坑）

- **先 SetForegroundWindow(msedge) 再点击/键入**：DSH 窗口可能在前台，鼠标键盘会打到宿主窗口（曾误开 Windows 设置）。
- **输入通道坑**见 `references/input-channel.md`：SendKeys 特殊字符转义、本平台把 `+` 输成 `=`、中文输入法、NOVNC 黑屏、剪贴板/QuickEdit 等。
- **不要依赖平台“文件上传”**：多次实测文件不落盘（C:\ / 根目录全盘找不到）；改为在终端里直接敲命令。
- **控制台优先用 NOVNC**：web SSH 文本终端易丢字、乱序；长命令要走 NOVNC 桌面终端并分块输入。
- **先销毁再切章**；销毁后“暂无数据”才算真正释放。
- 报告与台账的字段规范见 `references/reporting-and-ledger.md`。

## 平台界面操作坐标（截图宽 2560；预览宽 1764 → 实际 = 预览 × 1.451）

- 「实验场景」页签：(2413, 538)
- 「开启场景」：(1416, 746)；「申请成功→进入场景」：(1393, 746)
- 「操作机」节点：(1114, 682)；节点弹窗「进入终端」：(1130, 506)
- 顶部工具条：「进入终端」≈(458,142)；「文件上传」≈(740…895,142)（布局不同）；「剪贴板」仅在 RDP 控制台出现 ≈(733,142)
- 场景信息浮窗：(2496, 1083)；「销毁场景」≈(2434, 1180)，更稳妥是 `desktop_find --name 销毁场景` 后按 ref 点击。

> 坐标会随页面布局/缩放变化；每次操作后截图确认。用 `desktop_find` 按可访问名点击比硬编码坐标稳。

## 计算机控制（agent-desktop MCP）

工具命名空间 `mcp__desktop__*`（`desktop_snapshot` / `desktop_find` / `desktop_click` / `desktop_screenshot` / `desktop_press` …）。

- 常规循环：`desktop_screenshot` → `desktop_find`（按 role/name 找 ref）→ `desktop_click(@ref)` → 截图验证。
- 鼠标/键盘辅助脚本用 workspace 的 `tools\Input.cs`（`SetForegroundWindow` / `Click(x,y)` / `mouse_event` / `keybd_event`），通过 PowerShell `Add-Type` 加载。
- 安装方法见 `references/computer-control-mcp-install.md`。

## 参考文件

- `references/platform-ops.md`：场景生命周期、控制台入口、坐标与截图核对。
- `references/input-channel.md`：SendKeys/keybd_event、IME、剪贴板、QuickEdit、NOVNC 锁屏等。
- `references/reporting-and-ledger.md`：报告结构、证据命名、ENVIRONMENT_STATE 字段、PROGRESS 写法。
- `references/computer-control-mcp-install.md`：agent-desktop MCP 安装与接入 DSH 的步骤、验证、排错。
