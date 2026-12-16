# 开发与打包

[首页](../README.md) · [实测记录](../VISUAL.md) · [资源来源](CREDITS.md)

## 源码结构

| 路径 | 负责的内容 |
| --- | --- |
| `kindleui.koplugin/main.lua`、`_meta.lua` | 插件加载、文件管理器与阅读器生命周期、名称和版本 |
| `core/` | 增量索引、书籍元数据、缩略图、浏览位置与用户偏好 |
| `ui/` | 主页、文件夹、网格、列表、底栏、数字分页、设置与首次启动 |
| `theme/` | 字体、灰度、尺寸和绘制规则 |
| `kindleport/` | 阅读工具、主题、选词、目录、书签、历史、快捷面板及汉化 |
| `tools/` | 图标生成、打包、样书、模拟器控制与截图比较 |

## 本地构建

在 Linux 或 WSL 的仓库根目录运行。需要 Bash、LuaJIT、zip、unzip、Python 3、CairoSVG、Pillow 和 fontconfig。截图比较另需 NumPy，生成样书需要 calibre 的 `ebook-convert`。Ubuntu 环境可用以下命令安装构建和比对依赖。

```sh
sudo apt-get install luajit zip unzip python3-cairosvg python3-pil python3-numpy fontconfig
mkdir -p ~/.local/share/fonts/kindleui
cp kindleui.koplugin/assets/fonts/STHeitiMedium.ttf ~/.local/share/fonts/kindleui/
fc-cache -f ~/.local/share/fonts/kindleui
fc-match STHeiti
bash tools/package.sh
unzip -tq KindleUI-PW5.zip
sha256sum KindleUI-PW5.zip
```

打包脚本会读取 `reference/grid.png` 和 `reference/list.png`，生成 SVG 与 PNG，使用 LuaJIT 检查源码，再将整个 `kindleui.koplugin/` 写入 ZIP。请在干净检出中构建。ZIP 会记录文件时间等属性，比较两次构建时可先解压，按相对路径比对文件内容。

发布前核对 `_meta.lua`、版本标签、[更新记录](../CHANGELOG.md) 与附件哈希。安装包保留固定文件名，便于 README 的最新下载链接复用。

## 用 Paperwhite 5 模拟器验证

本项目使用 [eink-emulator](https://github.com/katadelos/eink-emulator)。先按模拟器项目说明准备 QEMU、KindleTool、5.19.2 固件、SSH 和 QMP。在模拟器目录中创建实例，每台只需创建一次。

```sh
./eink create kui-ref --model kindle-paperwhite-5 --profile production --firmware 5.19.2 --no-opkg
./eink create kui-dev --model kindle-paperwhite-5 --profile production --firmware 5.19.2
```

回到本仓库。脚本默认在 `/opt/eink-emulator` 找模拟器，另有路径时，在每个终端设置 `EINK_DIR`。启动命令会占用终端。

```sh
export EINK_DIR=/opt/eink-emulator
bash tools/emulator.sh ref boot
```

在另一终端运行 `bash tools/emulator.sh boot`。参考机使用 SSH 4122，开发机使用 4222。等待系统就绪后，将参考机切至简体中文，在开发机的 `/mnt/us/` 安装官方 KOReader kindlehf v2026.07.1。确认 `/mnt/us/koreader/plugins` 已存在，再从仓库执行以下步骤。

```sh
python3 tools/books.py
bash tools/emulator.sh ref books
bash tools/emulator.sh books
bash tools/emulator.sh deploy
bash tools/emulator.sh launch
```

`launch` 在开发机上启动 KOReader 并暂停 Kindle 框架。按需使用其他终端执行下列操作。

| 命令 | 用途 |
| --- | --- |
| `bash tools/emulator.sh viewer` | 在本机 6086 端口启动 noVNC 服务，需要 websockify 与 noVNC |
| `bash tools/emulator.sh tap 618 1580` | 点击底栏中央，核对是否打开最近阅读的书籍 |
| `bash tools/emulator.sh log` | 查看 KOReader 最近日志 |
| `bash tools/emulator.sh stop` | 先同步开发机文件系统，再关闭 QEMU |
| `bash tools/emulator.sh ref stop` | 同步并关闭参考机 |

## 截图比对

`reference/` 保留固件参考图，`plugin/` 存放插件原图。使用新的同名文件记录一轮测试，避免覆盖图标生成所需的基准图。

```sh
bash tools/emulator.sh ref shot run-grid
bash tools/emulator.sh shot run-grid
python3 tools/compare.py run-grid
```

比对前让两台机器显示相同的书籍、顺序、阅读状态和视图。输入要求 1236 × 1648。输出位于 `diff/`，黑色表示两个像素相同，`stats.json` 记录各区域变化像素数、平均绝对灰度差和内容边界。脚本会遮罩时间、电量数字及电池内部。预设区域来自原生书库，数字分页等自定义布局需结合实际截图检查。

## 发布前手动检查

1. 首次进入书库，选择目录和屏保，确认预读后重启一次。再次启动应直接进入上次使用的界面。
2. 在多页目录切到第 2 页，打开书、翻页、关书，核对文件夹、页码、选中框和进度。
3. 搜索文件名，切换网格和列表，分别验证筛选、清除、收藏、历史和底栏续读。
4. 分别开启两个显示开关，使用宽窄封面、长标题和缺失封面的样书，确认缩略图、文字、角标和数字页码能同时显示。
5. 从 Aa 面板进入原生字号、行距和边距设置。退出后检查再入、切回文件管理器以及插件停用流程。
