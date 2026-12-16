local K = ...
local M = K.metrics
local text = K.typography
local Deck = {}
local center = M.width/2

function Deck.tabs(bb, tab, y, library)
    local home = tab == "home"
    bb:paintRect(0, y, M.width, 111, K.colors.paper)
    bb:paintRect(0, y, M.width, 5, K.colors.ink)
    text(bb, "主页", 40, y+65, 36, 500, home and "bold" or "medium", "center")
    text(bb, "图书馆", 697, y+65, 36, 500, home and "medium" or "bold", "center")
    bb:paintRect(home and 246 or 904, y+76, 86, 5, K.colors.ink)
    local book = library and library.index and library.index.last_book
    if not book then
        bb:paintRect(center-2, y+24, 4, 63, K.colors.ink)
        return
    end
    local image = K.thumbnail.get(library, book, 80, 120)
    local w = image and image:getWidth() or 80
    local h = image and image:getHeight() or 120
    local left, top = center - math.floor(w/2), y+97-h
    bb:paintRect(left-8, top-6, w+16, h+12, K.colors.paper)
    if image then
        bb:blitFrom(image, left, top, 0, 0, w, h)
    else
        bb:paintRect(left, top+32, w, h-32, K.colors.light)
        text(bb, book.title, left+4, top+62, 16, w-8, "bold", "center")
    end
    bb:paintBorder(left, top, w, h, 2, K.colors.ink)
end

function Deck.hit(library, x, y)
    return library and library.index and library.index.last_book and
        math.abs(x-center) < 64 and y >= M.bottom-23
end

return Deck
