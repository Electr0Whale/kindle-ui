local K = ...
local M = K.metrics

return function(self, bb, book, slot)
    local x, y = M.columns[(slot-1)%3 + 1], M.rows[math.ceil(slot/3)]
    local width, height = M.gridBox(self.state)
    local left, top, w = M.cover(self, bb, book, x, y, width, height)
    local bottom = y + height
    if book.status == "new" and book.readable ~= false and w >= 144 then
        M.icon(bb, "new", left+w-144, top)
    else
        local size = book.readable == false and 154 or 112
        bb:paintRoundedRect(left+10, top+10, size, 52, K.colors.ink, 26)
        K.typography(bb, M.progress(book), left+10, top+47, 29, size, "bold", "center", K.colors.paper)
    end
    M.icon(bb, "downloaded", left+14, bottom-63)
    M.icon(bb, "actions", left+w-31, bottom-63)
    book.actions = { x=left+w-76, y=bottom-88, w=96, h=98 }
    if book.favorite then K.typography(bb, "★", left+65, bottom-21, 42, 58, "bold", "center") end
    if self.state.show_titles then
        K.typography(bb, book.title, x-175, bottom+39, 30, 350, "medium", "center")
    end
end
