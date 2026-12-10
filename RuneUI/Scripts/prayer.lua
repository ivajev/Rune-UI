-- The active prayer under the bars (WBP_ActivePrayerDisplay, new in game 1.1) in the look of a buff: the mod's prayer
-- icon in cream, which is also its timer (bufftime.lua). The game's icon and its seconds are folded away. Its tree
-- (probe, 10-12-2026): VerticalBox_0 > VerticalBox_1 > [DomSizeBox_0 > PrayerIcon, Overlay_0 > [TextBackground,
-- DurationText]]. The game shows the whole widget while a prayer is on and writes the seconds left into DurationText;
-- the share of time left is those seconds against the most seen since the prayer began.
-- main.lua loads this file with pcall, so an error here leaves the rest of the mod running.

local M = {}
local Log, G, ClearOurs, FindClass, CachedTex, MayTry, Failed, BuffTime
function M.Init(ctx)
    Log, G, ClearOurs, FindClass, CachedTex = ctx.Log, ctx.G, ctx.ClearOurs, ctx.FindClass, ctx.CachedTex
    MayTry, Failed, BuffTime = ctx.MayTry, ctx.Failed, ctx.BuffTime
end

-- the buff face is 42 in the buff row, which the layout scales by 0.8; this widget sits in the bars, scaled by 0.9
local ICON = 37
local NAME = "STATUS_EFFECT_Prayer"   -- the mod's prayer icon (bufftime.lua)
local Deco, Tries = {}, {}            -- by the widget's full name: { W, Box, Under, Text, the face's parts, Most, Last }

local function Alive(d)
    return d.W:IsValid() and d.Box:IsValid() and d.Under:IsValid() and d.Text:IsValid() and BuffTime.Alive(d)
end

-- the seconds left, from the game's text ("14", or "1:05" for a longer prayer)
local function Seconds(d)
    local s = d.Text:GetText():ToString()
    local m, sec = string.match(s, "^%s*(%d+):(%d+)")
    if m then return tonumber(m) * 60 + tonumber(sec) end
    return tonumber(string.match(s, "%d+"))
end

local function Decorate(A)
    local k = A:GetFullName()
    if Deco[k] then return end
    Tries[k] = Tries[k] or {}
    if not MayTry(Tries[k]) then return end
    local d = { W = A, Positive = true }
    local ok, err = pcall(function()
        local icon, text = A.PrayerIcon, A.DurationText
        if not (icon and icon:IsValid() and text and text:IsValid()) then error("icon or seconds not found") end
        local box, under = icon:GetParent(), text:GetParent()
        local col = box:GetParent()
        ClearOurs(col, "RU_Buff")   -- our face from an earlier round
        local tex, edge = BuffTime.Picture(NAME, A, CachedTex, Log)
        if not tex then error("the prayer picture did not load") end
        BuffTime.Build(A.WidgetTree, G, d, ICON, 0)
        local s = col:AddChildToVerticalBox(d.Face)
        s:SetHorizontalAlignment(2)
        BuffTime.SetPicture(d, tex, edge)
        d.Face:SetRenderOpacity(1.0)
        d.Box, d.Under, d.Text = box, under, text
        box:SetVisibility(1) under:SetVisibility(1)   -- at once, not only at the next look
    end)
    if ok then Deco[k] = d else Failed(Tries[k]) Log("active prayer failed: " .. tostring(err)) end
end

-- The game's icon and seconds fold away on every look: the game can show them again.
local function Look(d)
    if d.Box:GetVisibility() ~= 1 then d.Box:SetVisibility(1) end
    if d.Under:GetVisibility() ~= 1 then d.Under:SetVisibility(1) end
    local left = Seconds(d)
    -- a new prayer; the margin keeps a one-step rise of the game's text from starting the face again, as for a drink
    if left and (not d.Most or not d.Last or left > d.Last + 1) then d.Most = left end
    d.Last = left
    BuffTime.Show(d, (left and d.Most and d.Most > 0) and left / d.Most or nil, ICON)
end

function M.Scan()
    for _, A in ipairs(FindClass("WBP_ActivePrayerDisplay_C")) do Decorate(A) end
end

local NextLook = 0
function M.Tick()
    local now = os.clock()
    if now < NextLook then return end
    NextLook = now + 0.5
    for k, d in pairs(Deco) do
        if Alive(d) then
            local ok, err = pcall(Look, d)
            if not ok and not d.Logged then d.Logged = true Log("active prayer: " .. tostring(err)) end
        else
            Deco[k] = nil
        end
    end
end

-- a new world or a player restart: every handle into the old HUD is dropped
function M.Forget()
    Deco, Tries = {}, {}
end

return M
