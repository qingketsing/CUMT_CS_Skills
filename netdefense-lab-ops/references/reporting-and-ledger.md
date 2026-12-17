# 报告、证据与台账规范

## 报告（9 节）

文件：`reports\第NN章\实验XX-<名称>.md`。标题下先放一行元信息（章节/实验、平台课时、实验时间、证据目录、记录状态）。

小节固定：

1. 实验目的
2. 实验原理
3. 实验环境（表格：角色 / 系统 / IP / 说明）
4. 实验过程（按步骤写命令/URL/payload + 结果；标注证据图号）
5. 实验截图与证据（表：图号 / 文件 / 内容）
6. 实验结果及分析（表：验证项 / 结果 / 判定 —— 判定只用【已验证】/【理论预期】/【待补充】）
7. 实验问题与解决方法（表：# / 现象 / 原因 / 解决）
8. 实验总结
9. 未完成项与后续（表：项 / 状态 / 原因 / 补做建议）

写作要求：

- 只写“本次真的跑过”的结论；没验证的放【理论预期】或【待补充】。
- 工具替代（Burp→curl/PowerShell 等）如实写明。
- 失败实验不进正式报告，写进“未成功记录”。
- 报告里引用证据文件名要真实存在（写前 `Get-ChildItem` 核对）。

## 证据

- 路径：`evidence\第NN章\实验XX-<名称>\`
- 命名：`<章代码><实验代码>_NN_<中文说明>.png`。
- 截图应能独立证明结果：库名/表/列/flag 的界面、失败与成功的对照、销毁后“暂无数据”。
- 数量不限，但“关键结论”每项至少一张。

## 时间戳（强制）

- 实验终端里每条命令都必须带 `date`：`date '+%F %T'; <命令>`；回显应包含“时间戳行 + 命令 + 输出”。
- 关键截图尽量包含该时间戳行（见 SKILL.md「时间戳约定」）。
- 报告 §4 每步写时间；报告元信息与台账时间用带时区 ISO 8601（Asia/Shanghai）。
- 台账 `created_at` / `destroyed_at` / `updated_at` 以终端 `date` 回显为准，不编造。

## ENVIRONMENT_STATE.json

数组 `environments`，一条环境记录（字段以本项目为准）：

```json
{
  "id": "B4-第09章-实验04-盲注",
  "experiment": "实验04-SQL注入-盲注",
  "platform_lesson": "第09章 课时04 SQL注入-盲注",
  "platform_scene_name": "SQL注入-盲注",
  "lesson_uuid": "26345313-090b-4a2b-a23e-1c224fcf5450",
  "chapter": "第09章-SQL注入攻击专题-实践",
  "chapter_uuid": "84976edb-8f4a-4d3f-9806-967f76cb319a",
  "course_uuid": "c9696109-da30-45ac-801c-06e419402469",
  "plan_uuid": "edfb1264-c608-4476-a75e-59b94baef9e2",
  "owner": "本任务 agent 创建（第09章）",
  "created_by": "agent",
  "machine_ip": "192.168.10.10",
  "target_ip": "192.168.10.41",
  "machine_os": "win10（RDP 3389 administrator/admin；NOVNC 桌面）",
  "created_at": "2026-12-14T19:56:00+08:00",
  "status": "destroyed",
  "result": "succeeded",
  "result_note": "库 note / 表 fl4g / 列 fllllag / flag{...}",
  "evidence_dir": "C:\\...\\evidence\\第09章\\实验04-盲注",
  "evidence_count": 175,
  "report": "reports/第09章/实验04-SQL注入-盲注.md",
  "destroyed_at": "2026-12-14T22:32:00+08:00",
  "release_confirmed": true,
  "release_evidence": "刷新后场景信息“暂无数据”（C9B_175）",
  "anomaly": "输入通道/上传不落盘 等异常"
}
```

规则：

- `status` 取值 `running` / `destroyed`。收尾时**不允许存在非 destroyed**。
- 销毁必须有 `release_confirmed=true` 与 `release_evidence`。
- 每次变更后用脚本检查：`[e for e in envs if e.status != 'destroyed']` 为空。
- 文件用 UTF-8 写回，`ensure_ascii=False, indent=1`。

## PROGRESS.md

- 阶段表：把“四 后续 60 个实验执行”的状态更新为“已做 N/60（章节明细）；剩 M 个”。
- 每章配额表行：`| 章 | 主题 | 池 | 配额 | 选中 | 批次 | 状态 |`，状态写 `✅ n/n`。
- 每章实验明细表：`| 实验 | 证据目录 | 截图 | 报告 | 状态 | 备注 |`。
- 时间线追加一行：`| 2026-12-14 22:32 | 第09章实验04（盲注）完成：…… |`（更新时按时间顺序）。

## 常见流程

- 每完成一个实验：写报告 → 更新 ENVIRONMENT_STATE → 更新 PROGRESS → 销毁场景确认“暂无数据” → 截图。
- 章节所有实验完成后：把配额表状态从 🟡 改 ✅，并核对报告数 = 配额数。
- 用 Python 脚本读写 JSON/Markdown 比手工替换更稳（避免编码/转义问题）。
