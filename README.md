# vscode-scratch-new-file

A VS Code extension that makes Cmd+N create a real file in a configurable, date-based folder instead of an untitled buffer.

`Cmd+N` 不再产生 untitled 草稿，而是直接创建并打开一个真实文件；目录与文件名都由用户配置决定。

## 为什么需要它

VS Code 默认的 `Cmd+N` 只创建内存中的 untitled 缓冲区，没有真实路径，因此 `files.autoSave` 对它无效，未保存内容只能依赖 `files.hotExit` 的备份。空窗口在还有其他窗口时被关闭，备份会被丢弃；长期累积的草稿 tab 与备份还会拖慢启动、占用内存。

本扩展把「新 tab」变成「新文件」：配合 `files.autoSave=afterDelay`，内容自动落盘，随时可以放心关窗，无需保留大量 tab。

## 效果

按下面的配置，按一次 `Cmd+N` 会生成并打开：

```
~/Doc/vscode/20261229/scratch-112720.txt
```

同一秒内重复创建会在文件名后追加 `-2`、`-3`。

## 安装

```bash
zsh build.sh
```

`build.sh` 会做语法检查、组装 VSIX、调用 `code --install-extension --force` 安装，随后在 VSCode 里执行 `Developer: Reload Window`。扩展 ID 为 `local.scratch-new-file`，要求 VS Code `^1.90.0`，`onCommand` 懒激活，不开机常驻。

## 键位

在 `keybindings.json` 中先解绑默认行为，再绑定到扩展命令：

```json
[
  { "key": "cmd+n", "command": "-workbench.action.files.newUntitledFile" },
  { "key": "cmd+n", "command": "scratch.newFile" }
]
```

## 配置

在 `settings.json`（或 Settings UI）中配置：

| 配置项 | 默认值 | 说明 |
|---|---|---|
| `scratch.newFileDir` | 空（回退 `~/Doc/vscode`） | 落盘根目录，支持绝对路径、`~` 开头、相对路径 |
| `scratch.newFilePathTemplate` | `${date}/${time}.txt` | 相对根目录的路径模板，决定文件夹层级与文件名 |

相对根目录以**工作区第一个文件夹**为基准（例如工作区是 `~/Doc` 时，`./vscode` 解析为 `~/Doc/vscode`）；没有打开文件夹时以用户主目录为基准。这是因为扩展宿主进程的 cwd 是 `/`，不能直接用 `path.resolve` 处理相对路径。

模板占位符：

| 占位符 | 展开 | 示例 |
|---|---|---|
| `${date}` | `yyyyMMdd` | `20261229` |
| `${time}` | `HHmmss` | `112720` |
| `${datetime}` | `yyyyMMdd-HHmmss` | `20261229-112720` |

当前使用的配置：

```json
{
  "scratch.newFileDir": "./vscode",
  "scratch.newFilePathTemplate": "${date}/scratch-${time}.txt"
}
```

模板解析后会做路径越界校验，解析结果必须仍在根目录内，避免 `../` 写出到其它目录。

## 工作流程

```mermaid
flowchart LR
    A["Cmd+N"] --> B["scratch.newFile"]
    B --> C["resolveBase 解析根目录"]
    C --> D["resolveTarget 展开模板并校验越界"]
    D --> E["mkdirSync 与 writeFileSync"]
    E --> F["openTextDocument 与 showTextDocument"]
```

## 目录结构

```
├── extension.js   # 命令实现：根目录解析、模板展开、同名序号、错误提示
├── package.json   # 命令与配置项注册
├── build.sh       # 打包 VSIX 并安装
├── README.md
├── LICENSE        # Apache-2.0
└── *.vsix         # 构建产物，由 build.sh 生成，不入库
```

改完 `extension.js` 后执行 `zsh build.sh` 再 `Developer: Reload Window` 即可生效。

## 可选配套

启动时不恢复历史空窗口，可在 `settings.json` 增加：

```json
{ "window.restoreWindows": "folders" }
```

## License

Apache-2.0
