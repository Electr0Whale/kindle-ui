local K = ...
local M, text, colors = K.metrics, K.typography, K.colors
local BB = require("ffi/blitbuffer")
local Toolbar = {}
Toolbar.filters = { all = "已下载", new = "未读", reading = "阅读中", complete = "已读",
    abandoned = "搁置", favorite = "收藏" }

function Toolbar.draw(self, bb)
    local state = self.state
    M.icon(bb, "searchbar", 36, 108)
    M.icon(bb, "search", 93, 140)
    text(bb, state.query == "" and "搜索 Kindle" or state.query, 162, 171, 36, 759, "medium")
    if state.query ~= "" then M.icon(bb, "clear", 944, 142) end
    M.icon(bb, state.view == "grid" and "list" or "grid", 1059, 142)
    M.icon(bb, "more", 1175, 142)
    if state.tab == "home" then
        text(bb, "最近阅读", 58, 298, 44, 1050, "bold")
    else
        M.icon(bb, "filter", 41, 263)
        if state.filter ~= "all" or not state.hide_downloaded then
            local label = Toolbar.filters[state.filter] or state.filter:sub(8)
            M.icon(bb, "capsule", 108, 236)
            text(bb, label, 124, 290, 32, 125, "medium", "center")
            M.icon(bb, "clear", 253, 263)
        end
        if self:filtered() then
            text(bb, "清除筛选", 374, 290, 32, 250, "medium")
        elseif self:canAscend() then
            M.icon(bb, "back", 377, 260)
            text(bb, "返回上级", 431, 290, 32, 270, "medium")
        end
        M.icon(bb, "sort", 1160, 263)
    end
    bb:paintRect(0, 342, M.width, 4, BB.Color8(112))
    K.deck.tabs(bb, state.tab, M.bottom, self)
end

function Toolbar.folder(self, bb, item, slot)
    local list = self.state.view == "list"
    local width, height = M.gridBox(self.state)
    if list then width, height = 128, 192 end
    local center = list and 107 or M.columns[(slot-1)%3+1]
    local top = list and 359+(slot-1)*M.row_height or M.rows[math.ceil(slot/3)]
    local left = center - math.floor(width/2)
    local Tile = require("kindleport/library").CollectionTile
    local tile = Tile:new{
        width = width, height = height, has_books = true,
        name = not list and item.title or nil, font_size = 16,
    }
    tile:paintTo(bb, left, top)
    tile:free()
    local total = tostring(item.count) .. " 本"
    if list then
        text(bb, item.title, 208, top+80, 34, 850, "bold")
        text(bb, total, 208, top+132, 28, 820, "medium")
        text(bb, "›", 1130, top+107, 52, 80, "medium", "center")
        if slot < 5 then bb:paintRect(36, top+204, 1164, 2, colors.ink) end
    else
        text(bb, total, left+18, top+height-31, 30, width-36, "medium")
    end
end

return Toolbar
