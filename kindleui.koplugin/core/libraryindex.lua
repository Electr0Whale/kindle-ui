local K = ...
local lfs = require("libs/libkoreader-lfs")
local md5 = require("ffi/sha2").md5
local realpath = require("ffi/util").realpath
local Registry = require("document/documentregistry")
local History = require("readhistory")
local LuaSettings = require("luasettings")
local DataStorage = require("datastorage")
local logger = require("logger")

local Index = {}
Index.__index = Index

function Index.new(roots, force)
    local directory = DataStorage:getDataDir() .. "/cache/kindleui"
    lfs.mkdir(directory)
    local index = setmetatable({
        dir = directory,
        cache = LuaSettings:open(directory .. "/index.lua"),
        books = {}, counts = {}, by_path = {}, directories = {}, roots = {}, pending = {}, cursor = 1, seen = {}, recent = {},
    }, Index)
    for _, entry in ipairs(History.hist) do
        index.recent[entry.file] = entry.time
    end
    index.walk = coroutine.create(function()
        for _, root in ipairs(roots) do
            local path = realpath(root)
            if path and lfs.attributes(path, "mode") == "directory" then
                index.roots[#index.roots+1] = path
                index:scan(path, force)
            end
        end
        index:findLastBook()
        index.complete = true
    end)
    return index
end

function Index:findLastBook()
    self.last_book = nil
    for _, entry in ipairs(History.hist) do
        local path = entry.file
        local book = self.by_path[path]
        if entry.select_enabled and not book and path:match("%.[^./]+$") and
                Registry:hasProvider(path) and not Registry:isImageFile(path) then
            local attr = lfs.attributes(path)
            if attr and attr.mode == "file" then
                self.seen[path] = true
                book = self:add(path, path:match("[^/]+$"), attr, false, true)
            end
        end
        if book and entry.select_enabled and book.readable ~= false then
            self.last_book = book
            break
        end
    end
end

function Index:add(path, name, attr, force, deck_only)
    local old = self.cache.data[path]
    local key = md5("2:" .. path .. "\0" .. attr.size .. ":" .. attr.modification)
    local book = {
        filename = name, format = name:match("%.([^%.]+)$"):upper(),
        title = name:gsub("%.[^.]+$", ""), author = "", path = path, key = key,
        recent = self.recent[path] or 0, added = old and old.added or attr.change or os.time(),
    }
    if not force and old and old.key == key and old.readable
        and (not old.cover or lfs.attributes(self.dir .. "/" .. key .. ".png", "mode") == "file") then
        book.title, book.author, book.readable = old.title, old.author, true
        if old.cover then book.cover = self.dir .. "/" .. key .. ".png" end
    else
        self.pending[#self.pending + 1] = book
    end
    K.metadata.refresh(book)
    self.by_path[path] = book
    if deck_only then
        self.extra_count = (self.extra_count or 0) + 1
        return book
    end
    self.books[#self.books + 1] = book
    local dir = path:match("^(.*)/[^/]+$")
    while dir do
        self.counts[dir] = (self.counts[dir] or 0) + 1
        dir = dir:match("^(.*)/[^/]+$")
    end
end

function Index:scan(root, force)
    local dir = realpath(root)
    if not dir or self.seen[dir] then return end
    self.seen[dir] = true
    local ok, iter, handle = pcall(lfs.dir, dir)
    if not ok then
        logger.warn("KindleUI cannot scan", dir)
        return
    end
    self.directories[dir] = true
    for name in iter, handle do
        if name:sub(1, 1) ~= "." and not name:match("%.sdr$") and not name:match("%.koplugin$") then
            local path = dir:gsub("/$", "") .. "/" .. name
            local attr = lfs.symlinkattributes(path)
            if attr and attr.mode == "directory" then
                self:scan(path, force)
            elseif attr and attr.mode == "file" and name:match("%.[^.]+$")
                and not name:lower():match("%.sh$") and not name:lower():match("%.svg$")
                and Registry:hasProvider(path) and not Registry:isImageFile(path) then
                self.seen[path] = true
                self:add(path, name, attr, force)
            end
        end
        coroutine.yield()
    end
end

function Index:batch()
    for i = 1, 32 do
        local ok, err = coroutine.resume(self.walk)
        if not ok then error(err) end
        if self.complete then break end
    end
end

function Index:nextBook(visible, first, last)
    for i = first, last do
        local book = visible[i]
        if book and not book.directory and book.readable == nil then return book end
    end
    if self.last_book and self.last_book.readable == nil then return self.last_book end
    while self.cursor <= #self.pending do
        local book = self.pending[self.cursor]
        self.cursor = self.cursor + 1
        if book.readable == nil then return book end
    end
end

function Index:extract(book, bookinfo)
    K.metadata.extract(book, bookinfo, self.dir .. "/" .. book.key .. ".png")
    if book == self.last_book and not book.readable then self:findLastBook() end
    self.cache.data[book.path] = {
        key = book.key, added = book.added, title = book.title, author = book.author,
        readable = book.readable, cover = book.cover ~= nil,
    }
    self.dirty = true
end

function Index:save()
    if self.complete then
        local retained = {}
        for path, entry in pairs(self.cache.data) do
            if self.seen[path] then
                if entry.cover then retained[entry.key .. ".png"] = true end
            else
                self.cache.data[path] = nil
                self.dirty = true
            end
        end
        if self.dirty and lfs.attributes(self.dir, "mode") == "directory" then
            for name in lfs.dir(self.dir) do
                if name:match("^%x+%.png$") and not retained[name] then
                    os.remove(self.dir .. "/" .. name)
                end
            end
        end
    end
    if self.dirty then
        self.cache:flush()
        self.dirty = false
    end
end

return Index
