local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UIManager = require("ui/uimanager")
local logger = require("logger")

require("core/settings").load()
local bridge
local ok, result = pcall(require, "kindleport/bridge")
if ok then
    bridge = result
else
    logger.err("KindleUI integration:", result)
end

local Plugin = WidgetContainer:extend{ name = "kindleui" }

function Plugin:init()
    self.bridge = bridge
    if bridge then bridge.register(self.ui) end
    if self.ui.document then
        if bridge and bridge.reader then self.ui.menu:registerToMainMenu(self) end
        return
    end
    local function module(name)
        return assert(loadfile(self.path .. "/" .. name .. ".lua"))(self.modules)
    end
    self.modules = { root = self.path }
    for _, name in ipairs({
        "core/settings", "core/thumbnail", "core/navigation", "core/metadata", "core/libraryindex",
        "theme/colors", "theme/metrics", "theme/typography",
        "ui/setup", "ui/deck", "ui/pager", "ui/statusbar", "ui/toolbar", "ui/grid", "ui/list", "ui/search", "ui/dialogs", "ui/library",
    }) do
        self.modules[name:match("/(.+)")] = module(name)
    end
    self.state = self.modules.settings.load()
    self.ui.menu:registerToMainMenu(self)
    if self.state.enabled then
        UIManager:nextTick(function()
            local FM = require("apps/filemanager/filemanager")
            if FM.instance == self.ui and not self.ui.tearing_down then self.modules.setup.start(self) end
        end)
    end
end

function Plugin:showLibrary()
    if self.library then return end
    local ok, message = xpcall(function()
        self.library = self.modules.library:new{ plugin = self, state = self.state, fm = self.ui }
        UIManager:show(self.library)
    end, debug.traceback)
    if not ok then
        logger.err("KindleUI:", message)
        if self.library then UIManager:close(self.library) end
        self.library = nil
    end
end

function Plugin:onCloseDocument()
    if bridge then bridge.closed() end
end

function Plugin:onInvalidateMetadataCache(path)
    if bridge then bridge.invalidate(path) end
    if self.library then self.library:rescan(true) end
end

function Plugin:addToMainMenu(items)
    if bridge then bridge.settings.addTo(items, self.ui) end
    if self.ui.document then return end
    items.kindleui = {
        text = "KindleUI 书库",
        sorting_hint = "tools",
        callback = function() self.modules.setup.start(self) end,
    }
end

function Plugin:onCloseWidget()
    if self.library then UIManager:close(self.library) end
end

return Plugin
