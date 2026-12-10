-- The equipped prayer (game 1.1) as a ring left of the water ring, in the look of the survival rings: a gold ring that
-- fills toward the next prayer point, the mod's prayer star in the middle (cream when a prayer can be lit, grey before),
-- and the points as the number under it, with the same switch as the other rings' numbers. No prayer equipped, no ring.
-- The approved sketch: option B (10-12-2026). The game draws the equipped prayer in the menu row, which stays as it is.
-- The ring sits in the water ring's widget, moved one ring to the left, so the rings beside it do not move.
-- The points are read from the player's prayer part (BP_Components_Prayer_C on the player controller).
-- main.lua loads this file with pcall, so an error here leaves the rest of the mod running.

local M = {}

local NAME = "RU_Pray"
local STAR = 36             -- the star picture: with the number on it shows at 62%, about as big as the fork (seen in game, 10-12-2026)
local COLLAPSED, HIT_TEST_INVISIBLE = 1, 3

local Survival, RING, GOLD, GREY
function M.Init(S)
    Survival, RING = S, S.RING
    GOLD = S.Lin(0.890, 0.722, 0.380)   -- #e3b861, the sketch's gold
    GREY = S.Lin(0.549, 0.522, 0.471)   -- #8c8578, the star with no point to spend
end

local Ring, Host, Tried, Builds = nil, nil, false, 0
local Comp, NextFind = nil, 0

-- The local player's prayer part. A host in a game with friends has one per player, so it is the one whose owner is
-- the local controller. Searched at most every 5 s while it is not found.
local function Component(ctx)
    if Comp and Comp:IsValid() then return Comp end
    Comp = nil
    if os.clock() < NextFind then return nil end
    NextFind = os.clock() + 5
    local pc = ctx.Controller()
    if not pc then return nil end
    local want = pc:GetFullName()
    for _, C in ipairs(FindAllOf("BP_Components_Prayer_C") or {}) do
        if C:IsValid() then
            local O = C:GetOwner()
            if O and O:IsValid() and O:GetFullName() == want then Comp = C return C end
        end
    end
end

local function Build(ctx, U)
    Builds = Builds + 1
    local n = NAME .. Builds .. "_" .. os.time()   -- a new name on every build, as survival.lua does
    local water = U.WBP_SurvivalCore_Upkeep_Hydration
    local tree = water.WidgetTree
    local root = tree.RootWidget
    local art = { Back = Survival.LoadArt(ctx, tree, "upkeep_back.png"), Half = Survival.LoadArt(ctx, tree, "upkeep_half.png"),
        Centre = Survival.LoadArt(ctx, tree, "upkeep_centre.png") }
    local star = Survival.LoadArt(ctx, tree, "buff_prayer.png")
    if not (art.Back and art.Half and art.Centre and star) then error("a picture did not load") end
    local ov, rImg, lImg = Survival.Ring(tree, n, RING, art, GOLD)
    local icon = Survival.Picture(tree, n .. "Icon", star, STAR)
    icon:SetColorAndOpacity(GREY)
    Survival.Add(ov, icon, 2, 2)
    local number = Survival.MakeNumber(ctx, tree, ov, n)
    local box = Survival.Sized(tree, n, RING, RING, ov)
    ctx.ClearOurs(root, NAME)   -- our ring from an earlier round
    Survival.Add(root, box, 2, 1)
    box:SetRenderTranslation({ X = -RING, Y = 0 })   -- the rings stand side by side with no gap (read in game, 10-12-2026)
    Ring = { Right = rImg, Left = lImg, Icon = icon, Box = box, Number = number, NumOn = false, Colour = GOLD }
    Survival.Join("prayer", Ring)
    ctx.Log("prayer ring ready")
end

local function Show(b, on)
    if b.On == on then return end
    b.On = on
    b.Box:SetVisibility(on and HIT_TEST_INVISIBLE or COLLAPSED)
end

-- Value is for the immersive mode: it goes up only when a whole point fills, so the ring shows then and not while it fills.
local function Update(ctx, b, C, pd)
    local pts, max = C:GetCurrentPrayerPointsAsFloat(), C:GetMaxPrayerPoints()
    local whole = math.floor(pts + 0.0001)
    local share = (whole >= max) and 1 or (pts - whole)
    if share ~= b.Share then b.Share = share Survival.Turn(b, share) end
    b.Value = max > 0 and whole / max or 0
    b.Digits = string.format("%d", whole)
    local ready = whole >= math.max(1, pd.PrayerPointsCost)
    if ready ~= b.Ready then
        b.Ready = ready
        b.Icon:SetColorAndOpacity(ready and Survival.ICON_TINT or GREY)
    end
    local N = ctx.ById("survnumbers")
    Survival.ShowNumber(ctx, b, N ~= nil and N.Visible == true)
end

local Next = 0
function M.Tick(ctx)
    if os.clock() < Next then return end
    Next = os.clock() + 0.5   -- a point takes minutes to fill
    local E = ctx.ById("survival")
    local U = E.Instances[1]
    if not (U and U:IsValid()) then return end
    local C = Component(ctx)
    local pd = C and C.EquippedPrayer
    local equipped = pd and pd:IsValid()
    if not equipped then
        if Ring and Ring.Box:IsValid() then Show(Ring, false)
        elseif Ring then Ring = nil Survival.Leave("prayer") end
        return
    end
    local name = E.Keys[1]
    if name ~= Host or not (Ring and Ring.Box:IsValid() and Ring.Right:IsValid()) then
        if name == Host and Tried then return end   -- one failed build per host widget
        Host, Tried, Ring = name, true, nil
        Survival.Leave("prayer")   -- the old ring, until a new one joins
        local ok, err = pcall(Build, ctx, U)
        if not ok then ctx.Log("prayer ring failed: " .. tostring(err)) return end
        Tried = false
    end
    Show(Ring, true)
    local ok, err = pcall(Update, ctx, Ring, C, pd)
    if not ok and not Ring.Logged then Ring.Logged = true ctx.Log("prayer ring: " .. tostring(err)) end
end

-- a new world or a player restart: every handle into the old HUD is dropped (survival.lua drops its list of rings)
function M.Forget()
    Ring, Host, Tried, Comp, NextFind = nil, nil, false, nil, 0
end

return M
