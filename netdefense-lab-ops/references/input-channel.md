# 输入通道避坑（SendKeys / keybd_event / NOVNC / RDP）

本规程里最耗时的不是注入本身，而是**把命令可靠地送进远端的 Windows/Kali 控制台**。以下全部是实测结论。

## 1. 先保前台：SetForegroundWindow(msedge)

DSH 自己的窗口可能抢到前台；此时 PowerShell 的 `mouse_event` / `SendKeys` 会打到宿主窗口（曾经误开 Windows“设置”和浏览器搜索页）。

```powershell
$p = Get-Process msedge -ErrorAction SilentlyContinue |
     Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
[Input]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
```

每个“操作块”开始前都执行一次；执行后截图确认页面还在原位。

## 2. SendKeys 的字符转义

SendKeys 把 `+ ^ % ~ ( ) { } [ ]` 当作特殊字符，必须转义：

| 字符 | 发送 | 字符 | 发送 |
|---|---|---|---|
| `(` | `{(}` | `)` | `{)}` |
| `{` | `{{}` | `}` | `{}}` |
| `[` | `{[}` | `]` | `{]}` |
| `+` | `{+}` | `^` | `{^}` |
| `%` | `{%}` | `~` | `{~}` |

```powershell
function Esc3([string]$s){
  $map = @{ '('='{(}'; ')'='{)}'; '{'='{{}'; '}'='{}}'; '+'='{+}'; '^'='{^}'; '%'='{%}'; '~'='{~}'; '['='{[}'; ']'='{]}' }
  return [regex]::Replace($s, '[(){}^+%~\[\]]', { param($m) $map[$m.Value] })
}
```

**常见错误**：漏掉 `[` `]` —— `[uri]::EscapeDataString` 会被 SendKeys 当作特殊结构吃掉，整条命令变乱码/中文。曾经因此连绕 4 轮。

**不要**用 lone `+` 当 Shift：`SendWait("+")` 非法（“缺少关键字分隔符”）。要单独按 Shift 用 `keybd_event(0x10,0,0,0)` + 抬起 `keybd_event(0x10,0,2,0)`。

## 3. 本平台 VNC 通道会把 `+` 输入成 `=`

实测：`Esc3` 把 `+` 转成 `{+}` 后，进入 Windows 控制台变成 `=`。于是 `$u='...' + [uri]...` 被解析成赋值，报 `InvalidLeftHandSide`。

**对策：脚本里不要出现 `+`**：

- `for($i=1;$i -le $n;$i++)` → `foreach($i in 1..$n)`
- `$r+=$h` → `$r="$r$h"`
- 字符串拼接 `'...'+...` → `"http://.../id=$([uri]::EscapeDataString("..."))"`

改写后定义成功，并一次跑通盲注提取。

## 4. 中文输入法（IME）

- Shift 会切中/英；IME 处于“中”时，键入字母会变拼音（屏幕出现汉字）。
- 检查：看 guest 任务栏右下角「英/中」指示。**点击该指示可在中/英间切换**（不是菜单）。
- 出现“fnction 变中文”先查 IME，再查转义。

## 5. 输入长度与分块

- NOVNC 的 Windows 控制台：**逐字符/分块**最稳。建议每块 40 字符、间隔 100–120ms。
- **web SSH 文本终端（Kali）**：长命令丢字、乱序严重，即使分块也一样 → 改走 NOVNC 桌面终端（`进入终端 → 默认(NOVNC)` → 右键桌面「在终端中打开」）。
- Kali 的 zsh 会把 `!` 当历史展开（如 `/*!union*/`）→ 先单独执行 `setopt nobanghist`。

## 6. 剪贴板（只有 RDP 控制台有按钮）

RDP 工具栏「剪贴板」：面板里是**靶机剪贴板**内容，改好后点“确定”即写入靶机剪贴板。

粘贴到 Windows 控制台：
1. 先点控制台标题栏（或先 `Esc`）——**不要在正文里点**，否则进入 QuickEdit 选区；
2. 在正文里右键；
3. 回车用另一次 `SendKeys("{ENTER}")` 发送。

- 选区存在时右键 = “复制”而不是“粘贴”，这是“第一次能粘、之后都不行”的原因。
- 对 web SSH 终端无效（Ctrl+V 是 zsh 的 quoted-insert，Shift+Insert 也不行）。

## 7. NOVNC 黑屏 / RDP 断线

- RDP 登录后 Windows 会把 console session 锁屏 → NOVNC 看到黑屏。点一下画面唤醒，出现登录界面后输入节点弹窗里的密码（常见 `admin`）回车即可。
- RDP 显示“连接已关闭，重新连接”就重连；RDP 与 NOVNC 会互相影响，只能用一个。
- 不要把 `Ctrl+Alt+Del` 按钮和“文件上传”搞混（布局会变），点错会把 guest 锁屏。

## 8. 文件上传不可靠

多次实测：三种控制台（NOVNC / RDP / SSH）里的「文件上传」对话框提示成功，但文件既不在 `C:\`、也不在 Kali 的 `/`、`~`、`/root`（`find / -name` 为空）。**不要依赖它**；把内容直接敲进终端。

## 9. 键盘输入辅助函数（keybd_event）

```powershell
Add-Type -TypeDefinition @'
using System;
using System.Threading;
using System.Runtime.InteropServices;
public class In5 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte b, byte s, uint f, IntPtr e);
  public static void Click(int x,int y){ SetCursorPos(x,y); Thread.Sleep(120); mouse_event(2,0,0,0,IntPtr.Zero); Thread.Sleep(60); mouse_event(4,0,0,0,IntPtr.Zero); }
  public static void RClick(int x,int y){ SetCursorPos(x,y); Thread.Sleep(150); mouse_event(8,0,0,0,IntPtr.Zero); Thread.Sleep(70); mouse_event(16,0,0,0,IntPtr.Zero); }
  public static void Key(byte vk){ keybd_event(vk,0,0,IntPtr.Zero); Thread.Sleep(40); keybd_event(vk,0,2,IntPtr.Zero); }
  public static void Type(string s){ foreach(char c in s){ keybd_event(0,(byte)c,4,IntPtr.Zero); keybd_event(0,(byte)c,6,IntPtr.Zero); Thread.Sleep(8);} }
  public static void Shift(){ keybd_event(0x10,0,0,IntPtr.Zero); Thread.Sleep(60); keybd_event(0x10,0,2,IntPtr.Zero); }
}
'@
```

注意：**Unicode 方式的 `keybd_event` 在 web 控制台上会被打乱**（字符丢失），不要代替代 SendKeys 输入长文本；它适合发**单个特殊键**（Shift / Enter / 功能键）。

## 10. 判真/判假的小技巧

- 文本判据：`(iwr $url -UseBasicParsing -TimeoutSec 5).Content -match 'yes'`
- 时间判据：`curl -w '%{time_total}'` 或 PowerShell `Measure-Command`。
- PowerShell 5.1 若报 `{` 相关语法错误，先确认字符串里的 `{}` 是否被转义正确。
