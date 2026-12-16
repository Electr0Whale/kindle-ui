local K = ...
local UIManager = require("ui/uimanager")
local ConfirmBox = require("ui/widget/confirmbox")
local PathChooser = require("ui/widget/pathchooser")
local InfoMessage = require("ui/widget/infomessage")
local Device = require("device")
local Event = require("ui/event")
local realpath = require("ffi/util").realpath
local lfs = require("libs/libkoreader-lfs")
local Setup = {}

local function checkpoint(state, step)
    state.setup = step
    K.settings.save(state)
    G_reader_settings:flush()
end

function Setup.start(plugin)
    local state = plugin.state
    if state.setup == "directory" then
        local path = state.roots[1] and realpath(state.roots[1]) or "/mnt/us/documents"
        local function choose(folder)
            if lfs.attributes(folder, "mode") ~= "directory" then return Setup.start(plugin) end
            for i = #state.roots, 2, -1 do
                if state.roots[i] == folder then table.remove(state.roots, i) end
            end
            state.roots[1] = folder
            state.folder = folder
            G_reader_settings:saveSetting("home_dir", folder)
            if plugin.ui.folder_shortcuts then
                plugin.ui.folder_shortcuts:updateShortcut("home_dir", folder)
            end
            checkpoint(state, "wallpaper")
            UIManager:nextTick(function() Setup.start(plugin) end)
        end
        UIManager:show(ConfirmBox:new{
            text = "选择图书馆主目录\n\n" .. path,
            ok_text = "使用此目录", cancel_text = "另选目录", dismissable = false,
            ok_callback = function() choose(path) end,
            cancel_callback = function()
                local selected
                local chooser = PathChooser:new{
                    path = path, select_directory = true, select_file = false, show_files = false,
                    onConfirm = function(folder) selected = realpath(folder) end,
                }
                local close = chooser.onCloseWidget
                chooser.onCloseWidget = function(...)
                    if close then close(...) end
                    UIManager:nextTick(function()
                        if selected then choose(selected) else Setup.start(plugin) end
                    end)
                end
                UIManager:show(chooser)
            end,
        })
    elseif state.setup == "wallpaper" then
        local function preload()
            checkpoint(state, "preload")
            UIManager:nextTick(function() plugin:showLibrary() end)
        end
        UIManager:show(ConfirmBox:new{
            text = "休眠时随机显示 Kindle 黑白壁纸吗？",
            ok_text = "使用壁纸", cancel_text = "保留当前屏保", dismissable = false,
            ok_callback = function()
                local folder = realpath(K.root .. "/wallpapers")
                if folder then
                    G_reader_settings:saveSetting("screensaver_type", "random_image")
                    G_reader_settings:saveSetting("screensaver_dir", folder)
                    G_reader_settings:saveSetting("screensaver_show_message", false)
                end
                preload()
            end,
            cancel_callback = preload,
        })
    else
        plugin:showLibrary()
    end
end

function Setup.progress(self, bb)
    local index = self.index
    local total = #index.books + (index.extra_count or 0)
    local processed = total - #index.pending + self.loaded
    local label = index.complete and ("正在读取书籍信息  " .. processed .. " / " .. total)
        or ("正在扫描目录，已找到 " .. total .. " 本书")
    K.typography(bb, label, 118, 787, 38, 1000, "medium", "center")
    bb:paintBorder(198, 840, 840, 30, 3, K.colors.ink, 15)
    if index.complete and total > 0 then
        bb:paintRect(205, 847, math.floor(826 * processed / total), 16, K.colors.ink)
    end
end

function Setup.finish(self)
    checkpoint(self.state, "done")
    if not Device:canRestart() then return end
    UIManager:show(InfoMessage:new{ text = "初始化完成，正在重启 KOReader…" })
    UIManager:scheduleIn(1, function() UIManager:broadcastEvent(Event:new("Restart")) end)
end

return Setup
