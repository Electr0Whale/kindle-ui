local BookList = require("ui/widget/booklist")
local Collections = require("readcollection")
local Registry = require("document/documentregistry")
local DocSettings = require("docsettings")
local RenderImage = require("ui/renderimage")
local fileutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")
local Metadata = {}

function Metadata.refresh(book)
    local info = BookList.getBookInfo(book.path)
    book.status = info.been_opened and info.status or "new"
    book.progress = math.max(0, math.min(100, math.floor((info.percent_finished or 0) * 100 + 0.5)))
    book.favorite = Collections:isFileInCollection(book.path, "favorites")
    book.search = (book.title .. "\n" .. book.author .. "\n" .. book.filename):lower()
end

function Metadata.favorite(book)
    if book.favorite then
        Collections:removeItem(book.path, "favorites")
    else
        Collections:addItem(book.path, "favorites")
        Collections:write({ favorites = true })
    end
    Metadata.refresh(book)
end

function Metadata.status(book, status)
    local settings = DocSettings:open(book.path)
    local summary = settings:readSetting("summary") or {}
    summary.status = status
    fileutil.saveSummary(settings, summary)
    BookList.setBookInfoCache(book.path, settings)
    Metadata.refresh(book)
end

-- Keep the document open for both operations. A failed CRE load must never be
-- followed by getProps or getCoverPageImage, even for a partially readable book.
function Metadata.extract(book, bookinfo, target)
    local doc, cover
    local ok, err = pcall(function()
        doc = assert(Registry:openDocument(book.path), "open failed")
        if doc.loadDocument and not doc:loadDocument(false) then error("load failed") end
        local props = bookinfo.extendProps(doc:getProps(), book.path) or {}
        if props.title and props.title ~= "" then book.title = props.title end
        book.author = (props.authors or ""):gsub("\n", "、")
        book.readable = true
        cover = bookinfo:getCoverImage(doc)
        if cover then
            local ratio = math.min(360 / cover:getWidth(), 480 / cover:getHeight())
            cover = RenderImage:scaleBlitBuffer(cover, math.max(1, cover:getWidth() * ratio),
                math.max(1, cover:getHeight() * ratio))
            local tmp = target .. ".tmp"
            if cover:writeToFile(tmp, "png") and os.rename(tmp, target) then
                book.cover = target
            else
                os.remove(tmp)
            end
        end
    end)
    if cover then cover:free() end
    if doc then doc:close() end
    if not ok then
        logger.warn("KindleUI metadata:", book.path, err)
        if not book.readable then book.readable = false end
    end
    Metadata.refresh(book)
end

return Metadata
