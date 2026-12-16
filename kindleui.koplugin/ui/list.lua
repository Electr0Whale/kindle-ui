local K = ...
local M = K.metrics
return function(self, bb, book, slot)
    local top = 359 + (slot-1)*M.row_height
    local height = 192
    M.cover(self, bb, book, 107, top, self.state.crop_covers and 128 or 143, height)
    K.typography(bb, book.title, 208, top+26, 32, 811, "bold")
    K.typography(bb, book.author, 208, top+62, 28, 811, "medium")
    local label = (book.favorite and "★  " or "") .. M.progress(book)
    local width = label == "新" and 54 or 184
    bb:paintRoundedRect(208, top+76, width, 36, K.colors.ink, 4)
    K.typography(bb, label, 208, top+103, 26, width, "bold", "center", K.colors.paper)
    M.icon(bb, "more", 1175, top+27)
    M.icon(bb, "smallcheck", 1160, top+118)
    if slot < 5 then bb:paintRect(36, top+204, 1164, 2, K.colors.ink) end
end
