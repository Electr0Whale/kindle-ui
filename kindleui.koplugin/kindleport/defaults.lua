local DocSettings = require("docsettings")
local Themes = require("kindleport/themes")
local Defaults = {}

-- Only the explicit reset action may modify a book's existing typography.
function Defaults.resetBook(ui)
    if not ui.rolling then return end
    ui:reloadDocument(function(path)
        local settings = DocSettings:open(path)
        for key in pairs(settings.data) do
            if key:sub(1, 5) == "copt_" or key == "font_face" then
                settings:delSetting(key)
            end
        end
        settings:saveSetting("font_face", Themes.defaultFont())
        settings:flush()
    end)
end

return Defaults
