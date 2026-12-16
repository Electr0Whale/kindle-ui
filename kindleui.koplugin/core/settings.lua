local Settings = {}

function Settings.load()
    local state = G_reader_settings:readSetting("kindleui", {})
    if not state.navigation_version then
        state.navigation_version = 1
        state.reader_controls = true
        state.folder_view = true
        state.title_cards = false
        state.tab = "home"
        state.query, state.filter, state.page = "", "all", 1
        state.anchor, state.return_recent = nil, nil
    end
    local defaults = {
        roots = { G_reader_settings:readSetting("home_dir") or "/mnt/us/documents" },
        enabled = true, view = "grid", page = 1, query = "",
        sort = "recent", descending = true, filter = "all",
        refresh_pages = 6, folder_view = true, reader_controls = true,
        tab = "home", setup = "directory",
        crop_covers = false, show_titles = false,
    }
    for key, value in pairs(defaults) do
        if type(state[key]) ~= type(value) then state[key] = value end
    end
    G_reader_settings:saveSetting("kindleui", state)
    return state
end

function Settings.save(state)
    G_reader_settings:saveSetting("kindleui", state)
end

return Settings
