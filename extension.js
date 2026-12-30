const vscode = require('vscode');
const fs = require('fs');
const os = require('os');
const path = require('path');

function pad(n) {
    return String(n).padStart(2, '0');
}

// 根目录支持绝对路径、~ 开头路径、以及相对工作区第一个文件夹的路径
function resolveBase(configured) {
    const home = os.homedir();
    let base = configured || path.join(home, 'Doc', 'vscode');
    if (base === '~' || base.startsWith('~' + path.sep)) {
        base = path.join(home, base.slice(1));
    }
    if (!path.isAbsolute(base)) {
        // 扩展宿主进程 cwd 是 /，相对目录必须以工作区目录为基准
        const folder = vscode.workspace.workspaceFolders?.[0]?.uri.fsPath;
        base = path.resolve(folder || home, base);
    }
    return base;
}

// 相对路径模板来自用户设置 scratch.newFilePathTemplate
function resolveTarget(base, template, now) {
    const date = `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}`;
    const time = `${pad(now.getHours())}${pad(now.getMinutes())}${pad(now.getSeconds())}`;
    const relative = template
        .replace(/\$\{datetime\}/g, `${date}-${time}`)
        .replace(/\$\{date\}/g, date)
        .replace(/\$\{time\}/g, time);
    const root = path.resolve(base);
    const full = path.resolve(root, relative);
    // 模板由用户配置，必须限制在根目录内，避免路径穿越写出到其它目录
    if (full !== root && !full.startsWith(root + path.sep)) {
        throw new Error(`路径模板越出根目录: ${template}`);
    }
    return full;
}

// 同名文件存在时在扩展名前追加序号
function nextAvailable(full) {
    if (!fs.existsSync(full)) {
        return full;
    }
    const dir = path.dirname(full);
    const ext = path.extname(full);
    const stem = path.basename(full, ext);
    for (let seq = 2; ; seq++) {
        const candidate = path.join(dir, `${stem}-${seq}${ext}`);
        if (!fs.existsSync(candidate)) {
            return candidate;
        }
    }
}

function activate(context) {
    const disposable = vscode.commands.registerCommand('scratch.newFile', async () => {
        try {
            const config = vscode.workspace.getConfiguration();
            const base = resolveBase(config.get('scratch.newFileDir'));
            const template = config.get('scratch.newFilePathTemplate') || '${date}/${time}.txt';
            const file = nextAvailable(resolveTarget(base, template, new Date()));
            fs.mkdirSync(path.dirname(file), { recursive: true });
            fs.writeFileSync(file, '');

            const doc = await vscode.workspace.openTextDocument(vscode.Uri.file(file));
            await vscode.window.showTextDocument(doc);
        } catch (err) {
            vscode.window.showErrorMessage(`Scratch New File 失败: ${err.message}`);
        }
    });
    context.subscriptions.push(disposable);
}

exports.activate = activate;
exports.deactivate = function () {};
exports.resolveBase = resolveBase;
exports.resolveTarget = resolveTarget;
