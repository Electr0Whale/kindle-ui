local RenderImage = require("ui/renderimage")
local BB = require("ffi/blitbuffer")
local K = ...
local M = {
    width = 1236, height = 1648, top = 346, pager = 1445, bottom = 1537,
    width_books = 1236, grid = 6, list = 5,
    columns = { 225, 618, 1011 }, rows = { 365, 908 },
    row_height = 218, icons = {},
}

function M.icon(bb, name, x, y)
    local image = M.icons[name]
    if not image then
        image = assert(RenderImage:renderImageFile(K.root .. "/assets/icons/" .. name .. ".png"))
        M.icons[name] = image
    end
    bb:pmulalphablitFrom(image, x, y, 0, 0, image:getWidth(), image:getHeight())
end

function M.gridBox(state)
    local height = state.show_titles and 468 or 515
    if state.crop_covers then height = math.min(height, 501) end
    return state.crop_covers and height*2/3 or 334, height
end

function M.cover(self, bb, book, center, top, width, height)
    local image
    if not self.state.title_cards then
        image = K.thumbnail.get(self, book, width, height)
    end
    local w = image and image:getWidth() or width
    local h = image and image:getHeight() or height
    local left = center - math.floor(w / 2)
    local y = top + height - h
    if image then
        bb:blitFrom(image, left, y, 0, 0, w, h)
    else
        if height > 300 then
            bb:paintRect(left, y+103, w, h-103, BB.Color8(192))
            if book.status == "new" then M.icon(bb, "book", left+14, y+24) end
            K.typography(bb, book.title, left+14, y+146, 32, w-28, "bold")
            K.typography(bb, book.author, left+14, y+178, 26, w-28, "medium")
        else
            bb:paintRect(left+5, y+5, w-10, h-10, BB.Color8(192))
            M.icon(bb, "smallbook", left+50, y+87)
        end
    end
    bb:paintBorder(left, y, w, h, 2, K.colors.muted)
    if book.path == self.state.anchor then
        bb:paintBorder(left-6, y-6, w+12, h+12, 4, K.colors.ink)
    end
    return left, y, w
end

-- Transparent checkerboard shared by all bottom sheets.
local dimmer
function M.dim(bb, height)
    if not dimmer then
        dimmer = assert(RenderImage:renderImageFile(K.root .. "/assets/icons/shade.png"))
    end
    bb:pmulalphablitFrom(dimmer, 0, 0, 0, 0, M.width, height)
end

function M.progress(book)
    if book.readable == false then return "无法读取" end
    if book.status == "complete" then return "已读" end
    if book.status == "new" then return "新" end
    return book.progress .. "%"
end

return M
