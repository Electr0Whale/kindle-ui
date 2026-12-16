local BookList = require("ui/widget/booklist")
local mode = G_reader_settings:readSetting("kindleui", {})

local reader = mode.reader_controls
local Device = require("device")
local FileManagerCollection = require("apps/filemanager/filemanagercollection")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Library = require("kindleport/library")
local Marks = require("kindleport/marks")
local Panel = require("kindleport/panel")
local Toolbar = require("kindleport/toolbar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local filemanagerutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")
local _ = require("kindleport/zh")
local Common = require("kindleport/common")
local Screen = Device.screen
local Books = Library.Books

local Navigation = Common.Navigation
local TopBar = Panel.TopBar
local U = Common.U

local Bridge = { Panel = Panel, reader = reader }
local Settings = require("kindleport/settings")
Settings.install()
logger.info("KindleUI integration: reader", reader)
if reader then
    Common.Rotation.install()
    Panel.install()
    require("kindleport/bookmenu").install()
    require("kindleport/restyle").install()
    require("kindleport/selection").install()
    require("kindleport/goto").Bookmarks.install()
    require("kindleport/goto").installReturns()
end

local function bottomBar(ui, active, menu)
    local w, h = Screen:getWidth(), 111
    local bar = InputContainer:new{ dimen = Geom:new{w=w, h=h} }
    bar.ges_events = {
        TapBottomBar = { GestureRange:new{ ges="tap", range=function() return bar.dimen end } },
    }
    function bar:paintTo(bb, x, y)
        self.dimen.x, self.dimen.y = x, y
        local plugin = ui.kindleui
        if plugin and plugin.modules then
            plugin.modules.deck.tabs(bb, active == "history" and "home" or "library", y, plugin.library)
        end
    end
    function bar:onTapBottomBar(_, ges)
        local plugin = ui.kindleui
        if plugin and plugin.modules and plugin.modules.deck.hit(plugin.library, ges.pos.x, ges.pos.y) then
            menu.close_callback()
            plugin.library:open(plugin.library.index.last_book)
            return true
        end
        local tab = ges.pos.x < w/2 and "home" or "library"
        menu.close_callback()
        local function go(fm)
            UIManager:nextTick(function()
                local plugin = fm.kindleui
                if not plugin then return end
                if not plugin.library then plugin:showLibrary() end
                if plugin.library then plugin.library:selectTab(tab) end
            end)
        end
        if ui.document then Navigation.toLibrary(ui, go) else go(ui) end
        return true
    end
    return bar
end

local function isMainUI(ui)
    return ui ~= nil and (ui == require("apps/filemanager/filemanager").instance
        or ui == require("apps/reader/readerui").instance)
end

local function tabFor(menu)
    if Marks.building() then
        return "bookmarks"
    end
    local fm = require("apps/filemanager/filemanager").instance
    if menu.name == "history" and menu.ui == fm then
        return "history"
    end
    if menu.name == "filesearcher" and fm and menu.ui == fm then
        return "search"
    end
    if fm and fm.folder_shortcuts and menu._manager == fm.folder_shortcuts and not menu.select_callback then
        return "shortcuts"
    end
    if menu.name == "collections" and isMainUI(menu.ui) then
        return "collection"
    end
    local manager = menu._manager
    if manager and manager.ui and isMainUI(manager.ui) and manager == manager.ui.collections
            and menu.name ~= "collections" and menu.onMenuChoice == manager.onCollListChoice then
        return manager.selected_collections == nil and "collections" or "pick"
    end
end

local function decorate(menu, active, orig_init)
    local fm = require("apps/filemanager/filemanager").instance
    local ui = active == "bookmarks" and Marks.ui() or menu.ui or (menu._manager and menu._manager.ui) or fm
    if active == "bookmarks" then
        Marks.attach(menu)
    else
        Library.attach(menu)
    end
    menu._kcui_tab = active
    menu.no_title = true
    menu.show_path = true
    local top = TopBar.new(ui, function() return menu.show_parent or menu end)
    local bar
    if active == "bookmarks" then
        bar = nil
    elseif active == "pick" then
        bar = Toolbar.actionBar(Screen:getWidth(), {
            { icon = "check-white.svg", text = _("Save"), primary = true, callback = function() menu._kcui_apply() end },
            { icon = "close.svg", text = _("Cancel"), callback = function() menu.close_callback(true) end },
        })
    else
        bar = bottomBar(ui, active, menu)
    end
    local header
    if active == "search" then
        local FileSearcher = require("apps/filemanager/filemanagerfilesearcher")
        header = Toolbar.results(menu, Screen:getWidth(), FileSearcher.search_string)
    elseif active == "shortcuts" then
        local count = 0
        for _i, shortcut in pairs(menu._manager.folder_shortcuts) do
            if shortcut.text then count = count + 1 end
            for _i in pairs(shortcut.providers or {}) do count = count + 1 end
        end
        header = Toolbar.titleHeader(Screen:getWidth(), _("Folder shortcuts"), count,
            function() menu.close_callback() end,
            function() menu._manager:addShortcut() end)
    elseif active == "collections" then
        local ReadCollection = require("readcollection")
        local count = 0
        for _i in pairs(ReadCollection.coll) do count = count + 1 end
        header = Toolbar.titleHeader(Screen:getWidth(), _("Collections"), count,
            function() menu.close_callback(true) end,
            function() menu._manager:addCollection() end,
            function(anchor)
                Toolbar.present(function() menu._manager:showCollListDialog() end, anchor)
            end)
    elseif active == "collection" then
        local ReadCollection = require("readcollection")
        local name = menu.path or ReadCollection.default_collection_name
        local count = 0
        for _i in pairs(ReadCollection.coll[name] or {}) do count = count + 1 end
        local title = menu._manager:getCollectionTitle(name)
        header = Toolbar.titleHeader(Screen:getWidth(), title, count,
            function()
                if menu._kcui_from_list then
                    menu:onReturn()
                else
                    menu.close_callback()
                end
            end,
            nil,
            function(anchor)
                Toolbar.present(function() menu._manager:showCollDialog() end, anchor)
            end)
    elseif active == "bookmarks" then
        header = Marks.header(menu)
    elseif active == "pick" then
        local manager = menu._manager
        header = Toolbar.titleHeader(Screen:getWidth(),
            manager._kcui_adding and _("Add to collection") or _("Select collections"), nil, nil,
            function() manager:addCollection() end)
    end
    local header_h = header and header.dimen.h or 0
    local bar_h = bar and bar.dimen.h or 0
    menu.height = Screen:getHeight() - top.dimen.h - header_h - bar_h
    orig_init(menu)
    local frame = VerticalGroup:new{ align = "left", top }
    if header then
        table.insert(frame, header)
    end
    table.insert(frame, menu[1])
    if bar then
        table.insert(frame, bar)
    end
    menu[1] = frame
    menu.dimen.h = menu.dimen.h + top.dimen.h + header_h + bar_h
    if active == "bookmarks" then
        menu._kcui_refresh_header = function()
            frame[2] = Marks.header(menu)
            frame:resetLayout()
        end
    end
end

local orig_booklist_init = BookList.init
BookList.init = function(menu)
    local active = tabFor(menu)
    if not active or menu.height then
        return orig_booklist_init(menu)
    end
    decorate(menu, active, orig_booklist_init)
end

if reader then Marks.install() end

local Menu = require("ui/widget/menu")
local orig_menu_init = Menu.init
Menu.init = function(menu)
    local active = not menu.height and tabFor(menu)
    if active ~= "shortcuts" and active ~= "collections" and active ~= "pick" and active ~= "bookmarks" then
        return orig_menu_init(menu)
    end
    decorate(menu, active, orig_menu_init)
end

local orig_show_coll_list = FileManagerCollection.onShowCollList
FileManagerCollection.onShowCollList = function(manager, selection, caller_callback, no_dialog)
    local adding = manager._kcui_adding
    local result = orig_show_coll_list(manager, selection, caller_callback, no_dialog)
    local list = manager.coll_list
    if selection ~= nil and list then
        list._kcui_apply = function()
            manager:showCollListDialog(caller_callback, true)
        end
        local recreate = list._recreate_func
        list._recreate_func = function()
            manager._kcui_adding = adding
            recreate()
            manager._kcui_adding = nil
        end
    end
    return result
end

local orig_coll_list_choice = FileManagerCollection.onCollListChoice
FileManagerCollection.onCollListChoice = function(list, item)
    local manager = list._manager
    local opening = manager.selected_collections == nil
    orig_coll_list_choice(list, item)
    if opening and manager.booklist_menu then
        manager.booklist_menu._kcui_from_list = true
    end
end

local orig_add_button = FileManagerCollection.genAddToCollectionButton
FileManagerCollection.genAddToCollectionButton = function(manager, ...)
    local button = orig_add_button(manager, ...)
    local callback = button.callback
    button.callback = function()
        manager._kcui_adding = true
        callback()
        manager._kcui_adding = nil
    end
    return button
end

function Bridge.register(ui)
    if reader then
        require("kindleport/rotation").enterView(ui.document ~= nil)
        if ui.document then
            require("kindleport/goto").Bookmarks.register(ui)
            require("kindleport/themes").register(ui)
            local restyle = require("kindleport/restyle")
            restyle.refreshStatusBar(ui)
            restyle.registerTapZones(ui)
        end
    end
    UIManager:nextTick(function()
        require("kindleport/warmth").installSchedule(ui)
    end)
end

function Bridge.closed()
    if reader then
        require("kindleport/goto").dismissReturn()
        require("kindleport/rotation").leaveBook()
    end
end

function Bridge.invalidate(path)
    if path then Books.forget(path) end
end

Bridge.settings = Settings
return Bridge
