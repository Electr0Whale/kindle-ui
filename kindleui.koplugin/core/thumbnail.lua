local RenderImage = require("ui/renderimage")
local BB = require("ffi/blitbuffer")
local Thumbnail = {}

-- Crop at source resolution before scaling to avoid stretching or oversized buffers.
function Thumbnail.scale(source, width, height, crop)
    local w, h = source:getWidth(), source:getHeight()
    if crop then
        local ratio = math.min(w / width, h / height)
        local cw = math.min(w, math.max(1, math.floor(width * ratio + 0.5)))
        local ch = math.min(h, math.max(1, math.floor(height * ratio + 0.5)))
        local cut = BB.new(cw, ch, source:getType())
        cut:blitFrom(source, 0, 0, math.floor((w-cw)/2), math.floor((h-ch)/2), cw, ch)
        source:free()
        return RenderImage:scaleBlitBuffer(cut, width, height)
    end
    local ratio = math.min(width / w, height / h)
    return RenderImage:scaleBlitBuffer(source, math.max(1, math.floor(w*ratio + 0.5)),
        math.max(1, math.floor(h*ratio + 0.5)))
end

function Thumbnail.get(self, book, width, height)
    if not book.cover then return end
    local crop = self.state.crop_covers
    local key = table.concat({book.key, width, height, crop and "crop" or "fit"}, ":")
    local image = self.covers[key]
    if image then return image end
    local ok, source = pcall(RenderImage.renderImageFile, RenderImage, book.cover)
    if not ok or not source then return end
    image = Thumbnail.scale(source, width, height, crop)
    self.covers[key] = image
    return image
end

return Thumbnail
