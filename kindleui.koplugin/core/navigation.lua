local Navigation = {}

function Navigation.page(state, page)
    state.return_recent = nil
    state.page = page
    state.anchor = nil
end

-- Preserve independent positions when switching tabs or descending a directory.
local position = {"page", "query", "filter", "anchor", "return_recent", "hide_downloaded"}

local function key(state)
    if state.tab == "home" then return "home" end
    return state.folder_view and (state.folder or "roots") or "merged"
end

function Navigation.move(state, tab, folder)
    local views = state.positions or {}
    state.positions = views
    local saved = {}
    for _, field in ipairs(position) do saved[field] = state[field] end
    views[key(state)] = saved
    state.tab = tab
    if tab == "library" then state.folder = folder end
    saved = views[key(state)] or { page=1, query="", filter="all" }
    for _, field in ipairs(position) do state[field] = saved[field] end
end

local function parent(path)
    local dir = path:match("^(.*)/[^/]+$")
    return dir == "" and "/" or dir
end

function Navigation.parent(index, folder)
    for _, root in ipairs(index.roots) do
        if root == folder then return nil end
    end
    return parent(folder)
end

local function folderItem(index, path)
    return { directory=true, path=path, title=path:match("[^/]+$") or path, count=index.counts[path] or 0 }
end

function Navigation.select(index, state, per_page)
    local home = state.tab == "home"
    local query, filter = state.query:lower(), state.filter
    local browsing = not home and state.folder_view and query == "" and filter == "all"
    if state.folder and not index.directories[state.folder] then state.folder = nil end
    if not state.folder and #index.roots == 1 then state.folder = index.roots[1] end
    local list = {}
    if browsing then
        if state.folder then
            for path in pairs(index.directories) do
                if parent(path) == state.folder then list[#list+1] = folderItem(index, path) end
            end
        else
            for _, root in ipairs(index.roots) do list[#list+1] = folderItem(index, root) end
        end
    end
    for _, book in ipairs(index.books) do
        local matches = filter == "all" or filter == book.status
            or (filter == "favorite" and book.favorite)
            or filter == "format:" .. book.format
        local visible = (not home or book.recent > 0) and (not browsing or parent(book.path) == state.folder)
        if visible and matches and (query == "" or book.search:find(query, 1, true)) then
            list[#list+1] = book
        end
    end
    local field = home and "recent" or state.sort
    table.sort(list, function(a, b)
        if a.directory ~= b.directory then return a.directory == true end
        if a.directory then return a.path < b.path end
        local left, right = a[field], b[field]
        if field == "recent" and state.return_recent and not home then
            left = state.return_recent[a.path] or left
            right = state.return_recent[b.path] or right
        end
        if left == right then return a.path < b.path end
        if home or state.descending then return left > right end
        return left < right
    end)
    local pages = math.max(1, math.ceil(#list / per_page))
    if state.anchor then
        for i, book in ipairs(list) do
            if book.path == state.anchor then
                state.page = math.ceil(i / per_page)
                break
            end
        end
    end
    state.page = math.max(1, math.min(pages, state.page))
    return list, pages
end

return Navigation
