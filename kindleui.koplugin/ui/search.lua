local K = ...
local UIManager = require("ui/uimanager")
local InputDialog = require("ui/widget/inputdialog")

return function(self, page)
    local input
    local function done()
        local value = input:getInputText()
        if page then
            local number = tonumber(value)
            if not number or number % 1 ~= 0 or number < 1 or number > self.pages then return end
            K.navigation.page(self.state, number)
        else
            self.state.query = value:match("^%s*(.-)%s*$")
            K.navigation.page(self.state, 1)
        end
        UIManager:close(input)
        self:update()
    end
    input = InputDialog:new{
        title = page and ("前往页码（1–" .. self.pages .. "）") or "搜索书名、作者或文件名",
        input = page and tostring(self.state.page) or self.state.query,
        input_type = page and "number" or "string",
        buttons = { {
            { text = "取消", callback = function() UIManager:close(input) end },
            { text = page and "前往" or "搜索", is_enter_default = true, callback = done },
        } },
    }
    UIManager:show(input)
    input:onShowKeyboard()
end
