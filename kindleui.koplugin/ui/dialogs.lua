local K = ...
local UIManager = require("ui/uimanager")
local ButtonDialog = require("ui/widget/buttondialog")
local PathChooser = require("ui/widget/pathchooser")
local Dialogs = {}

local function menu(title, items)
    local dialog
    local rows = {}
    for _, item in ipairs(items) do
        rows[#rows+1] = { {
            text = item[1],
            callback = function()
                UIManager:close(dialog)
                item[2]()
            end,
        } }
    end
    dialog = ButtonDialog:new{ title = title, buttons = rows, width = 960 }
    UIManager:show(dialog)
end

function Dialogs.book(self, book)
    local function status(value)
        return function()
            K.metadata.status(book, value)
            self:update()
        end
    end
    menu(book.title, {
        { "书籍信息", function() self.fm.bookinfo:show(book.path) end },
        { "编辑收藏夹", function()
            local button = self.fm.collections:genAddToCollectionButton(book.path, nil, function()
                K.metadata.refresh(book)
                self:update()
            end)
            button.callback()
        end },
        { "书签与笔记", function()
            require("ui/widget/bookmarkbrowser"):show({[book.path]=true}, self.fm)
        end },
        { book.favorite and "取消收藏" or "加入收藏", function()
            K.metadata.favorite(book)
            self:update()
        end },
        { "标为阅读中", status("reading") },
        { "标为已读", status("complete") },
        { "标为搁置", status("abandoned") },
        { "所在目录", function()
            self.state.folder_view = true
            self:selectTab("library")
            self:enterFolder(book.path:match("(.+)/"), book.path)
        end },
        { "删除…", function()
            self.fm:showDeleteFileDialog(book.path, function()
                self.state.anchor = nil
                self:rescan()
            end)
        end },
    })
end

function Dialogs.directories(self)
    local roots = self.state.roots
    local items = { { "添加目录", function()
        UIManager:show(PathChooser:new{
            path = roots[1] or "/mnt/us", select_file = false, show_files = false,
            onConfirm = function(path)
                for _, root in ipairs(roots) do
                    if path == root then return end
                end
                roots[#roots+1] = path
                self:rescan()
            end,
        })
    end } }
    for i, root in ipairs(roots) do
        items[#items+1] = { "移出书库  " .. root, function()
            table.remove(roots, i)
            self:rescan()
        end }
    end
    menu("书库目录", items)
end

function Dialogs.settings(self)
    local state = self.state
    local function toggle(key)
        return function()
            state[key] = not state[key]
            K.settings.save(state)
            G_reader_settings:flush()
            UIManager:show(require("ui/widget/infomessage"):new{text="下次启动 KOReader 时生效"})
        end
    end
    local function displayOption(key, label)
        return { label .. (state[key] and "　已开启" or "　已关闭"), function()
            state[key] = not state[key]
            K.settings.save(state)
            G_reader_settings:flush()
            self:freeImages()
            self:update()
        end }
    end
    menu("KindleUI 设置", {
        displayOption("crop_covers", "统一裁剪封面（2∶3）"),
        displayOption("show_titles", "封面下显示书名"),
        { state.title_cards and "显示原书封面" or "使用 Kindle 书名卡", function()
            state.title_cards = not state.title_cards
            self:freeImages()
            self:update()
        end },
        { state.reader_controls and "关闭 Kindle 阅读工具" or "启用 Kindle 阅读工具", toggle("reader_controls") },
        { state.folder_view and "切换到合并书库" or "改为按文件夹浏览", function()
            state.folder_view = not state.folder_view
            self:selectTab("library")
            self:enterFolder(nil)
        end },
        { state.enabled and "关闭默认书库" or "设为默认书库", function()
            state.enabled = not state.enabled
            K.settings.save(state)
            if not state.enabled then self:close() end
        end },
        { "全刷间隔  ·  " .. state.refresh_pages .. " 页", function()
            local items = {}
            for _, interval in ipairs({1, 3, 6, 12}) do
                items[#items+1] = { interval .. " 页", function() state.refresh_pages = interval end }
            end
            menu("每隔多少页全刷", items)
        end },
    })
end

function Dialogs.more(self)
    self.popup = {
        { "阅读历史", function() self.fm.history:onShowHist() end },
        { "收藏夹", function() self.fm.collections:onShowCollList() end },
        { "书签与笔记", function() self.fm.collections:onShowBookmarkBrowser() end },
        { "文件夹快捷方式", function() self.fm.folder_shortcuts:onShowFolderShortcutsDialog() end },
        { "管理目录", function() Dialogs.directories(self) end },
        { "重新扫描", function() self:rescan(true) end },
        { "前往页码", function() K.search(self, true) end },
        { "插件设置", function() Dialogs.settings(self) end },
        { "文件管理器", function() self:close() end },
    }
    self:update()
end

function Dialogs.drawMenu(self, bb)
    local height = #self.popup * 101 + 59
    bb:paintRect(741, 223, 459, height, K.colors.paper)
    bb:paintBorder(741, 223, 459, height, 5, K.colors.ink)
    for i, row in ipairs(self.popup) do
        K.typography(bb, row[1], 803, 317+(i-1)*101, 36, 371, "medium")
    end
end

function Dialogs.tapMenu(self, x, y)
    local row = self.popup[math.floor((y-252)/101)+1]
    self.popup = nil
    self:update()
    if x >= 741 and x < 1200 and row then row[2]() end
end

function Dialogs.formats(self)
    local formats, items = {}, {}
    for _, book in ipairs(self.index.books) do formats[book.format] = true end
    for format in pairs(formats) do
        items[#items+1] = { format, function() self:filter("format:" .. format) end }
    end
    table.sort(items, function(a, b) return a[1] < b[1] end)
    if #items > 0 then menu("文件格式", items) end
end

local function pill(bb, x, y, width, label, active)
    if active then
        bb:paintRoundedRect(x, y, width, 86, K.colors.ink, 43)
    else
        bb:paintBorder(x, y, width, 86, 4, K.colors.ink, 43, true)
    end
    K.typography(bb, label, x, y+54, 32, width, "medium", "center",
        active and K.colors.paper or K.colors.ink)
end

function Dialogs.sheet(self, bb)
    local sort = self.sheet == "sort"
    local top = sort and 805 or 1069
    local state = self.state
    self.choices = {}
    local function option(x, y, width, label, field, value)
        pill(bb, x, y, width, label, state[field] == value)
        self.choices[#self.choices+1] = { x=x, y=y, w=width, field=field, value=value }
    end
    bb:paintRect(0, top, 1236, 1648-top, K.colors.paper)
    bb:paintRect(0, top, 1236, 9, K.colors.ink)
    K.metrics.icon(bb, "down", 555, top+35)
    if sort then
        K.typography(bb, "排序依据", 93, 944, 36, 600, "bold")
        bb:paintRect(36, 977, 1164, 4, K.colors.ink)
        option(93, 1010, 137, "最近", "sort", "recent")
        option(244, 1010, 137, "作品", "sort", "title")
        option(395, 1010, 265, "作者", "sort", "author")
        option(675, 1010, 201, "添加时间", "sort", "added")
        bb:paintRect(72, 1110, 1092, 2, K.colors.rule)
        option(93, 1141, 137, "升序", "descending", false)
        option(244, 1141, 137, "降序", "descending", true)
        K.typography(bb, "查看选项", 93, 1336, 36, 600, "bold")
        bb:paintRect(36, 1368, 1164, 4, K.colors.ink)
        option(93, 1401, 209, "全部", "filter", "all")
        option(316, 1401, 241, "收藏", "filter", "favorite")
        bb:paintRect(72, 1501, 1092, 2, K.colors.rule)
        option(93, 1532, 209, "网格", "view", "grid")
        option(316, 1532, 209, "列表", "view", "list")
    else
        K.typography(bb, "筛选器", 58, 1212, 42, 550, "bold")
        bb:paintRect(0, 1250, 1236, 4, K.colors.ink)
        K.typography(bb, "状态", 58, 1305, 35, 550, "bold")
        for i, id in ipairs({"all","new","reading","complete","favorite","abandoned"}) do
            local label = id == "all" and "全部" or K.toolbar.filters[id]
            option(58+(i-1)*187, 1344, 173, label, "filter", id)
        end
        bb:paintRect(72, 1443, 1092, 2, K.colors.rule)
        if #self.index.books > 0 then option(58, 1532, 220, "文件格式", "formats", true) end
    end
end

function Dialogs.choose(self, x, y)
    self.sheet = nil
    self:update()
    for _, item in ipairs(self.choices) do
        if x >= item.x and x < item.x+item.w and y >= item.y and y < item.y+86 then
            if item.field == "formats" then return Dialogs.formats(self) end
            if item.field == "filter" then return self:filter(item.value) end
            self.state[item.field] = item.value
            if item.field ~= "view" then K.navigation.page(self.state, 1) end
            self:update()
            break
        end
    end
end

return Dialogs
