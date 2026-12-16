local K = ...
local Device = require("device")
local Network = require("ui/network/manager")
local icon = K.metrics.icon

return function(bb)
    local capacity = math.max(0, math.min(100, Device:getPowerDevice():getCapacity() or 0))
    K.typography(bb, os.date("%I:%M %p"):gsub("^0", ""), 30, 60, 29, 240, "medium")
    icon(bb, "down", 552, 25)
    icon(bb, Network:isConnected() and "wifi" or "offline", 1025, 37)
    K.typography(bb, capacity .. "%", 1059, 60, 29, 84, "medium", "right")
    icon(bb, "battery", 1150, 37)
    bb:paintRect(1157, 44, math.floor(36 * capacity / 100), 15, K.colors.ink)
end
