<p align="center"><img src="docs/icon.png" width="100" height="100" alt="QuickJump"></p>
<h1 align="center">QuickJump</h1>
<p align="center">在 Mac 上输入快捷名称和变量，回车就能打开目标网页。</p>
<p align="center"><a href="../../releases/latest">下载 macOS 版</a> · <a href="README.md">English</a> · <a href="CHANGELOG.md">更新日志</a></p>

按 **⌥ 空格** 唤起窗口，输入 `demo 123`，可以先预览跳转地址。按下回车后，QuickJump 会把模板中的 `{Query}` 替换成输入的变量，再用系统默认浏览器打开。

```text
快捷名称    demo
URL 模板    https://example.invalid/?q={Query}
输入        demo hello world
结果        https://example.invalid/?q=hello%20world
```

内置的 `demo` 仅供预览，示例域名不会指向实际网站。**请先按 ⌘E 把模板换成你信任的网址**，或者按 **⌘N** 新建自己的快捷链接。

## 安装与更新

支持 **macOS 13 及以上**，Apple 芯片和 Intel 机型共用同一个安装包。

1. 在仓库的 **Releases → Latest** 下载 `universal.dmg`，打开后将 **QuickJump** 拖入「应用程序」。也可以下载 ZIP，解压后将应用移到「应用程序」。
2. 启动后，屏幕顶部菜单栏会出现方框箭头 **↗**，程序坞不显示图标。单击显示或隐藏窗口，右键可退出。
3. 更新时先退出旧版本，再替换应用。已保存的快捷链接和设置单独存储，不在安装包里。

安装包使用本地临时签名，**没有 Apple Developer ID 签名和公证**。首次启动若被系统拦截，请先确认来源可信，再到「系统设置 → 隐私与安全性」选择「仍要打开」，也可以自行编译。无需关闭系统安全保护。

如需校验下载文件，可同时下载 `SHA256SUMS`，在下载目录执行 `shasum -a 256 QuickJump-*.dmg`（ZIP 则替换扩展名），核对同名文件的校验值。

## 使用

| 操作 | 快捷键 |
| --- | --- |
| 显示或隐藏窗口 | ⌥ 空格，可在设置中修改 |
| 选择快捷链接 | ↑ / ↓ |
| 补全名称 | 未输入变量时按 Tab 或回车 |
| 打开预览地址 | 输入变量后按回车 |
| 新建 / 编辑 / 保存 | ⌘N / ⌘E / ⌘S |
| 返回或隐藏 | Esc |
| 打开设置 | ⌘, |

- 名称不区分大小写，不能含空格。变量可以包含中文和空格。没有名称冲突时，纯数字可以连写，如 `demo123`。
- 仅支持 HTTP(S) 模板。把 `{Query}` 放在域名之后，多个占位符会替换成同一个经过 URL 编码的值。要删除某个快捷链接，先进入编辑页。
- 点击窗外会收起面板；粘贴时保留原光标位置或选区，不占用剪贴板工具的 **⌘⇧C**。
- 点击右下角齿轮可以录制快捷键。如需使用 **⌘ 空格**，请先在「键盘 → 键盘快捷键 → 聚焦」中释放该组合键。

## 隐私

模板和设置保存在本机偏好设置中。QuickJump 不收集统计信息，不保存查询历史。跳转时完整网址会交给默认浏览器，浏览器可能保留访问记录。请不要把密码或令牌写入模板或变量。

## 构建

安装 Xcode 或命令行工具（Swift 5.9 及以上），在项目根目录执行：

```sh
bash build.sh
open dist/QuickJump.app
```

脚本会合并两个架构、验证应用签名，在 `dist/` 生成应用、DMG、ZIP 和 `SHA256SUMS`。无第三方依赖。开发时也可以用 `swift build` 检查编译。

[贡献和发布流程](CONTRIBUTING.md) · [MIT 许可证](LICENSE)
