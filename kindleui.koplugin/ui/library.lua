local K = ...
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local GestureRange = require("ui/gesturerange")
local Geom = require("ui/geometry")
local Screen = require("device").screen
local InfoMessage = require("ui/widget/infomessage")
local logger = require("logger")
local M = K.metrics
local Library = InputContainer:extend{ covers_fullscreen = true }

function Library:init()
    self.dimen = Screen:getSize()
    assert(self.dimen.w == M.width and self.dimen.h == M.height, "KindleUI requires 1236 × 1648 portrait")
    self.ges_events = {}
    for _, name in ipairs({"Tap", "Hold", "Swipe"}) do
        self.ges_events[name] = { GestureRange:new{ ges = name:lower(), range = self.dimen } }
    end
    self.key_events = { Back = { {"Back"} } }
    self.covers, self.books, self.pages, self.turns = {}, {}, 1, 0
    self.step = function() self:protect(self.process) end
    self.clock = function()
        if self.closed then return end
        UIManager:setDirty(self, "ui", Geom:new{x=0,y=0,w=M.width,h=90})
        UIManager:scheduleIn(60, self.clock)
    end
end

function Library:protect(fn, ...)
    if self.closed then return end
    local ok, message = xpcall(fn, debug.traceback, self, ...)
    if not ok then
        self.closed = true
        logger.err("KindleUI:", message)
        UIManager:nextTick(function() UIManager:close(self, "full") end)
    end
end

function Library:onShow()
    self:protect(self.rescan)
    UIManager:scheduleIn(60 - tonumber(os.date("%S")), self.clock)
end

function Library:rescan(force)
    UIManager:unschedule(self.step)
    if self.index then self.index:save() end
    self.index = K.libraryindex.new(self.state.roots, force)
    self.scanning = true
    self.loaded = 0
    self.books, self.pages = {}, 1
    self.first, self.last = 1, 0
    self:freeImages()
    UIManager:nextTick(self.step)
    UIManager:setDirty(self, "ui")
end

function Library:process()
    local index = self.index
    if not index.complete then
        index:batch()
        if index.complete then self:update() end
    else
        local book = index:nextBook(self.books, self.first, self.last)
        if not book then
            self.scanning = false
            index:save()
            if self.state.setup == "preload" then K.setup.finish(self) end
            self:update()
            return
        end
        index:extract(book, self.fm.bookinfo)
        self.loaded = self.loaded + 1
        if self.state.setup == "preload" then
            if self.loaded % 25 == 0 then index:save() end
            if self.loaded % 5 == 0 then UIManager:setDirty(self, "ui") end
        elseif book.visible or book == index.last_book or self.state.query ~= "" or self.state.sort == "title" or self.state.sort == "author" then
            self:update()
        end
    end
    UIManager:scheduleIn(0.05, self.step)
end

function Library:freeImages()
    for _, image in pairs(self.covers) do image:free() end
    self.covers = {}
end

function Library:update(refresh, region)
    if self.closed then return end
    if self.index and self.index.complete then
        local count = M[self.state.view]
        for i = self.first or 1, self.last or 0 do self.books[i].visible = nil end
        self.books, self.pages = K.navigation.select(self.index, self.state, count)
        self.first = (self.state.page-1) * count + 1
        self.last = math.min(#self.books, self.first+count-1)
        for i = self.first, self.last do self.books[i].visible = true end
        if self.previous_view ~= self.state.view or self.previous_page ~= self.state.page then
            self:freeImages()
            self.previous_view, self.previous_page = self.state.view, self.state.page
        end
        K.settings.save(self.state)
    end
    UIManager:setDirty(self, refresh or "ui", region)
end

function Library:draw(bb)
    bb:paintRect(0, 0, M.width, M.height, K.colors.paper)
    if self.state.setup == "preload" then return K.setup.progress(self, bb) end
    K.statusbar(bb)
    K.toolbar.draw(self, bb)
    if #self.books == 0 then
        local message = self.scanning and "正在扫描书库…" or "没有找到符合条件的图书"
        if not self.scanning and not self:filtered() then
            message = self.state.tab == "home" and "还没有最近阅读的图书" or "此目录中没有图书"
        end
        K.typography(bb, message, 30, 537, 32, 1062, "medium", "center")
        if not self.scanning then
            local action = self:filtered() and "清除筛选" or (self.state.tab == "home" and "图书馆" or "管理目录")
            K.typography(bb, action, 30, 603, 32, 1062, "medium", "center")
            bb:paintRect(498, 610, 126, 2, K.colors.ink)
        end
    else
        for i = self.first, self.last do
            local item = self.books[i]
            local draw = item.directory and K.toolbar.folder or K[self.state.view]
            draw(self, bb, item, i-self.first+1)
        end
    end
    K.pager.draw(self, bb)
    if self.popup then K.dialogs.drawMenu(self, bb) end
    if self.sheet then
        M.dim(bb, self.sheet == "sort" and 805 or 1069)
        K.dialogs.sheet(self, bb)
    end
end

function Library:paintTo(bb)
    self:protect(self.draw, bb)
end

function Library:filter(filter)
    self.state.filter = filter
    self.state.hide_downloaded = filter == "all"
    K.navigation.page(self.state, 1)
    self:update()
end

function Library:turn(delta)
    local page = self.state.page + delta
    if page < 1 or page > self.pages then return end
    K.navigation.page(self.state, page)
    self.turns = self.turns + 1
    self:update(self.turns % self.state.refresh_pages == 0 and "full" or "partial")
end

function Library:quick()
    if self.plugin.bridge then
        self.plugin.bridge.Panel.showQuick(self.fm)
    else
        K.dialogs.settings(self)
    end
end

function Library:onSwipe(_, ges)
    if self.state.setup == "preload" then return true end
    if self.popup then return self:onBack() end
    if ges.direction == "south" and ges.pos.y < 150 and not self.sheet then
        self:quick()
        return true
    end
    if self.sheet then
        self.sheet = nil
        self:update()
    elseif ges.direction == "west" or ges.direction == "north" then self:turn(1)
    elseif ges.direction == "east" or ges.direction == "south" then self:turn(-1) end
    return true
end

function Library:bookAt(x, y)
    if #self.books == 0 or x > M.width_books or y < M.top or y >= M.pager then return end
    local slot, more
    if self.state.view == "list" then
        slot = math.floor((y-M.top)/M.row_height) + 1
        more = x > 1110
    else
        local col = math.max(1, math.min(3, math.floor((x-29)/393)+1))
        local row = y < M.rows[2]-25 and 1 or 2
        slot = (row-1)*3+col
        local book = self.books[self.first + slot-1]
        local rect = book and book.actions
        more = rect and x >= rect.x and x < rect.x+rect.w and y >= rect.y and y < rect.y+rect.h
    end
    local i = self.first + slot-1
    if i <= self.last then return self.books[i], more end
end

function Library:onHold(_, ges)
    if self.state.setup ~= "preload" and not self.sheet and not self.popup then
        local book = self:bookAt(ges.pos.x, ges.pos.y)
        if book and not book.directory then
            self.state.anchor = book.path
            self:update("ui", Geom:new{x=0,y=M.top,w=M.width_books,h=M.bottom-M.top})
            K.dialogs.book(self, book)
        end
    end
    return true
end

function Library:open(book)
    if book.readable == false then
        UIManager:show(InfoMessage:new{text="无法读取文件\n" .. book.filename})
        return
    end
    self.state.anchor = book.path
    if self.state.sort == "recent" then
        local recent = self.state.return_recent or {}
        recent[book.path] = recent[book.path] or book.recent
        self.state.return_recent = recent
    end
    K.settings.save(self.state)
    self:close()
    self.fm:openFile(book.path)
end

function Library:filtered()
    return self.state.query ~= "" or self.state.filter ~= "all"
end

function Library:selectTab(tab)
    if self.state.tab == tab then return end
    K.navigation.move(self.state, tab, self.state.folder)
    self:freeImages()
    self:update()
end

function Library:enterFolder(path, anchor)
    K.navigation.move(self.state, "library", path)
    if anchor then
        self.state.query, self.state.filter, self.state.anchor = "", "all", anchor
    end
    self:freeImages()
    self:update()
end

function Library:up()
    if self:filtered() then
        self.state.query = ""
        self:filter("all")
    elseif self:canAscend() then
        self:enterFolder(K.navigation.parent(self.index, self.state.folder))
    end
end

function Library:canAscend()
    return self.state.tab == "library" and self.state.folder_view and self.state.folder
        and (#self.index.roots > 1 or self.index.roots[1] ~= self.state.folder)
end

function Library:tap(x, y)
    local state = self.state
    if state.setup == "preload" then return end
    if self.popup then return K.dialogs.tapMenu(self, x, y) end
    if self.sheet then return K.dialogs.choose(self, x, y) end
    if K.deck.hit(self, x, y) then return self:open(self.index.last_book) end
    if y < 90 then
        if x > 452 and x < 778 then self:quick() end
    elseif y < 224 then
        if x >= 1128 then K.dialogs.more(self)
        elseif x >= 1026 then
            state.view = state.view == "grid" and "list" or "grid"
            self:update()
        elseif x >= 902 and state.query ~= "" then
            state.query = ""
            self:filter(state.filter)
        else K.search(self) end
    elseif y < M.top then
        if state.tab == "home" then return end
        if x >= 1100 then self.sheet = "sort"
        elseif x < 236 then self.sheet = "filter"
        elseif x < 330 then self:filter("all")
        elseif x < 710 and (self:canAscend() or self:filtered()) then return self:up() end
        self:update()
    elseif y >= M.bottom then
        self:selectTab(x < 618 and "home" or "library")
    elseif y >= M.pager then
        K.pager.tap(self, x)
    elseif #self.books == 0 then
        if self:filtered() then self:up()
        elseif state.tab == "home" then self:selectTab("library")
        elseif not self.scanning then K.dialogs.directories(self) end
    else
        local book, more = self:bookAt(x, y)
        if book and book.directory then self:enterFolder(book.path)
        elseif book and more then K.dialogs.book(self, book)
        elseif book then self:open(book) end
    end
end

function Library:onTap(_, ges)
    self:protect(self.tap, ges.pos.x, ges.pos.y)
    return true
end

function Library:onBack()
    if self.popup or self.sheet then
        self.popup = nil
        self.sheet = nil
        self:update()
    elseif self:filtered() or self:canAscend() then self:up()
    else self:close() end
    return true
end

function Library:close()
    UIManager:close(self, "partial")
end

function Library:onCloseWidget()
    self.closed = true
    self.plugin.library = nil
    UIManager:unschedule(self.step)
    UIManager:unschedule(self.clock)
    self:freeImages()
    if self.index then self.index:save() end
    K.settings.save(self.state)
end

return Library
