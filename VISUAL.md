# Paperwhite 5 视觉基准与实测记录

[首页](README.md) · [复现方法](docs/DEVELOPMENT.md)

## 验证环境

使用两台独立的 Paperwhite 5 模拟器，运行 5.19.2 固件（467076），简体中文，竖屏 1236 × 1648。参考机运行 Kindle 界面，开发机运行 KOReader kindlehf v2026.07.1。以下画面由 QMP 直接采集。实体设备的触感、耗电、残影和自动暖光仍需真机验证。

## v0.4.0

| 检查内容 | 实测结果 | 原始截图 |
| --- | --- | --- |
| 主题与菜单 | 核对极小、小号、屏幕方向、设置、工具，收藏夹计数显示中文 | [主题](plugin/issue-themes.png) · [顶部菜单](plugin/issue-tools.png) · [收藏夹](plugin/issue-saved-collections.png) |
| 字体 | 从 Aa 进入原生字体选择、字号和渲染面板，字号可从 22.0 微调至 22.5 | [字体](plugin/issue-font.png) · [微调](plugin/issue-half-point.png) · [渲染](plugin/issue-weight.png) |
| 布局 | 分别打开独立边距、行距百分比、排版与样式微调 | [布局](plugin/issue-layout.png) · [边距](plugin/issue-margins.png) · [行距](plugin/issue-line-fine.png) · [排版](plugin/issue-typeset.png) |
| 目录 | 根目录显示三张叠卡，进入 epub 目录后搜索栏下方显示返回上级操作 | [叠卡](plugin/issue-collections.png) · [目录内](plugin/issue-epub.png) |
| 续读 | 点击中央封面打开 THE MOON，改读《潮汐手记》后底栏更新，再点击可续读 | [第一次打开](plugin/issue-continue.png) · [底栏更新](plugin/issue-deck-update.png) |
| 封面 | 统一裁剪时网格封面 334 × 501，开启书名后 312 × 468，长标题单行省略 | [设置](plugin/issue-options.png) · [裁剪](plugin/issue-crop.png) · [书名](plugin/issue-titles.png) · [历史](plugin/issue-history.png) |

### 书库关键尺寸

坐标从左上角开始，以原生像素为单位。字体字号是渲染使用值。QMP 输出灰度为 0 至 240，步长 16。

| 控件 | 位置或大小 |
| --- | --- |
| 搜索框 | 左上角 (36, 108)，977 × 101，图标 37 × 37 |
| 搜索与排序区下分隔线 | y=342–345，灰度 112 |
| 网格 | 3 列 2 行，列中心 x=225、618、1011，行起点 y=365、908 |
| 列表 | 5 行，行距 218 |
| 分页 | 触区 y=1445–1536，显示最多五个相邻页码 |
| 底栏 | y=1537 起，中间缩略图最大 80 × 120 |
| 排序与筛选弹层 | 顶边分别位于 y=805 和 1069，遮罩为 4 × 4 像素方格交替平铺 |

图标生成程序从参考图测量固定轮廓，书名、作者、时间、电量、进度和封面根据本地数据绘制。书库布局采用固定分页，右侧按钮用于切换网格和列表。校准图也是一部分对照测试的输入，因此固定区域的结果只描述当前样屏。

## 历史记录

**v0.3.0**　选择目录、选择屏保、预读和自动重启已在模拟器中走通。从文件夹第 2 页打开 THE MOON，关书后回到原位。参见[打开前](plugin/ab-page2.png)、[切换标签后](plugin/ab-tabs.png)、[关书返回](plugin/ab-return.png)和[缺省书名卡](plugin/ab-no-cover.png)。

**v0.2.0**　早期书名卡样屏与原生书库使用同一批样书，书序、进度和部分弹层内容存在差异。去除动态区域后每张共比较 2,006,639 个像素。下表只对应这些历史文件。

| 视图 | 变化像素 | 变化率 | 平均绝对灰度差 |
| --- | ---: | ---: | ---: |
| [网格](plugin/grid.png) | 80,192 | 3.996% | 6.0313 |
| [列表](plugin/list.png) | 66,471 | 3.313% | 5.5672 |
| [排序](plugin/sort.png) | 212,625 | 10.596% | 8.4097 |

在仓库根目录运行 `python3 tools/compare.py grid list sort` 可复算。v0.4.0 的实际布局请看上方实测图。
