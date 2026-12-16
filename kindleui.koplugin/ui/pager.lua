local K = ...
local M, text = K.metrics, K.typography
local Pager = {}

-- Five neighboring numbers and paired end/step arrows, as in the reference.
function Pager.draw(self, bb)
    local page, pages = self.state.page, self.pages
    self.targets = {}
    if pages < 2 then return end
    local function button(cx, label, target, enabled, selected)
        local left = cx - 49
        if enabled then self.targets[#self.targets+1] = { left=left, page=target } end
        if selected then bb:paintRoundedRect(cx-32, M.pager+3, 64, 64, K.colors.ink, 32) end
        local color = enabled and K.colors.ink or K.colors.rule
        text(bb, label, left, M.pager+47, 32, 98, "medium", "center", selected and K.colors.paper or color)
    end
    local count = math.min(pages, 5)
    local first = math.max(1, math.min(page-2, pages-count+1))
    local x = 618 - (count-1)*49
    button(105, "«", 1, page > 1)
    button(203, "‹", page-1, page > 1)
    if first > 1 then button(x-98, "…", first-1, true) end
    for i = 0, count-1 do
        button(x+i*98, tostring(first+i), first+i, true, page == first+i)
    end
    if first+count <= pages then button(x+count*98, "…", first+count, true) end
    button(1033, "›", page+1, page < pages)
    button(1131, "»", pages, page < pages)
end

function Pager.tap(self, x)
    for _, target in ipairs(self.targets or {}) do
        if x >= target.left and x < target.left+98 then
            if target.page == self.state.page then K.search(self, true)
            else self:turn(target.page-self.state.page) end
            return
        end
    end
end

return Pager
