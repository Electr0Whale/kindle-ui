local K = ...
local Font = require("ui/font")
local Text = require("ui/widget/textwidget")
local Screen = require("device").screen
local logger = require("logger")
local lfs = require("libs/libkoreader-lfs")
local faces = {}

local function face(value, px, weight)
    local cjk = value:find("[\228-\233]")
    local name = cjk and (weight == "bold" and "STHeitiBold" or "STHeitiMedium")
        or (weight == "book" and "Bookerly-Regular")
        or (weight == "bold" and "Amazon-Ember-Bold")
        or (weight == "medium" and "Amazon-Ember-Medium" or "Amazon-Ember-Regular")
    local key = name .. px
    if not faces[key] then
        local path = K.root .. "/assets/fonts/" .. name .. ".ttf"
        local size = px * 1000 / Screen:scaleBySize(1000)
        if lfs.attributes(path, "mode") == "file" then
            faces[key] = Font:getFace("../" .. path, size)
        end
        if not faces[key] then
            logger.warn("KindleUI font fallback:", name)
            faces[key] = Font:getFace("cfont", size)
        end
    end
    return faces[key]
end

return function(bb, value, x, baseline, pixels, width, weight, align, color)
    if not value or value == "" then return end
    local label = Text:new{
        text = value, face = face(value, pixels, weight), max_width = width,
        fgcolor = color or K.colors.ink, padding = 0,
    }
    if align == "center" then x = x + math.floor((width - label:getWidth()) / 2) end
    if align == "right" then x = x + width - label:getWidth() end
    label:paintTo(bb, x, baseline - label:getBaseline())
    label:free()
end
