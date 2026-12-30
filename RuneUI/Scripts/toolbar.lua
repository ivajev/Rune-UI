-- The tool bar as tiles: each slot gets a see-through square, a thin and a bright gold edge, and the font of the HUD.
-- The bar: WBP_Inventory_QuickAccesBar_C > SlotGridContainer > 8 x WBP_Inventory_QuickAccess_ItemSlot_C > InventorySlot.
-- An outline ignores the opacity of the widgets above it, so the edges take that opacity in their own colour.

local M = {}

local BACK = 0.32    -- the square's opacity: the cooldown tiles' 32%
local INSET = 3.25   -- the game's square is this much smaller than the slot on each side (screenshot, 02-10-2026)
local TEXT = 11      -- the cooldown tiles' seconds; the game's number is 12
local EVERY = 0.15   -- seconds between two looks: the edge follows the item in hand without a wait to be seen
local PROVE = 7      -- looks between two proofs of one slot, about a second: the structure, and the material's values
local OPACITY = 0.25 -- seconds between two reads of the opacity above the bar
local SEEN, COLLAPSED, HIDDEN = 3, 1, 2   -- ESlateVisibility: SEEN takes no clicks

local function Lin1(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
local function Lin(r, g, b, a) return { R = Lin1(r), G = Lin1(g), B = Lin1(b), A = a or 1.0 } end
local EDGE = Lin(0.72, 0.57, 0.31, 0.45)    -- #b8924f at 45%, the cooldown tiles' edge
local GOLD = Lin(0.89, 0.72, 0.35, 1.0)     -- #e3b85a, the slot in use
local CREAM = Lin(0.945, 0.902, 0.784)      -- #f1e6c8, the numbers
local TRACK = Lin(0.086, 0.071, 0.051, 0.5) -- #16120d at 50%, behind the durability

M.Slots = {}   -- bar number -> place in the bar (0 to 7) -> what Paint found in that slot
M.Swaps = 0    -- how many times the slot in use changed: a new one brings the tool bar back in immersive mode
local Bars = {}      -- bar number -> what the bar keeps between looks (Refresh, Tick)
local Names = nil   -- the material's value names, made on first use
local Logged = {}
local function Once(ctx, key, msg) if not Logged[key] then Logged[key] = true ctx.Log(msg) end end

local function Nm(w) return w:GetFName():ToString() end
local function Ok(w) return w and w:IsValid() end
-- a child by its name, and its index; nil when there is none
local function Child(panel, name)
    for i = 0, panel:GetChildrenCount() - 1 do
        local c = panel:GetChildAt(i)
        if Ok(c) and Nm(c) == name then return c, i end
    end
end

-- a text of the game in the HUD's font, cream, with the soft shadow of our own texts
local function Style(ctx, T)
    if not Ok(T) then return end
    local fi = T.Font
    local font = ctx.Font()
    if font then fi.FontObject = font end
    fi.Size = TEXT
    T:SetFont(fi)
    T:SetColorAndOpacity({ SpecifiedColor = CREAM, ColorUseRule = 0 })
    T:SetShadowOffset({ X = 1, Y = 1 })
    T:SetShadowColorAndOpacity({ R = 0, G = 0, B = 0, A = 0.8 })
end

local function OutlineColour(c, op)
    return { SpecifiedColor = { R = c.R, G = c.G, B = c.B, A = c.A * op }, ColorUseRule = 0 }
end

local function MakeEdge(ctx, tree, name, width, colour)
    local img = StaticConstructObject(StaticFindObject("/Script/UMG.Image"), tree, ctx.G(name))
    if not Ok(img) then error("the edge " .. name .. " was not made") end
    local b = img.Brush
    b.DrawAs = 4   -- RoundedBox: an outline with nothing inside, so it covers nothing
    b.TintColor = { SpecifiedColor = { R = 0, G = 0, B = 0, A = 0 }, ColorUseRule = 0 }
    b.OutlineSettings.RoundingType = 0
    b.OutlineSettings.CornerRadii = { X = 0, Y = 0, Z = 0, W = 0 }   -- square, as the game's square under it
    b.OutlineSettings.Width = width
    b.OutlineSettings.Color = OutlineColour(colour, 1)
    img:SetBrush(b)
    img:SetVisibility(COLLAPSED)
    return img
end

local function AddEdge(overlay, edge)
    local place = overlay:AddChildToOverlay(edge)
    if not Ok(place) then error("an edge was not added") end
    place:SetHorizontalAlignment(0)
    place:SetVerticalAlignment(0)
    place:SetPadding({ Left = INSET, Top = INSET, Right = INSET, Bottom = INSET })
end

local function FadeEdge(edge, colour, op)
    local b = edge.Brush
    b.OutlineSettings.Color = OutlineColour(colour, op)
    edge:SetBrush(b)
    edge:SetVisibility(COLLAPSED)   -- the game draws a new brush only after a change of visibility
end

local function ShowEdge(S, used, op)
    if S.Used == used and S.Op == op then return end
    local faded = S.Op ~= op
    S.Op = nil   -- after a call that failed, the next look does the whole change again
    if faded then
        FadeEdge(S.Thin, EDGE, op)
        FadeEdge(S.Bright, GOLD, op)
    end
    local shown = op > 0.01 and SEEN or HIDDEN
    S.Thin:SetVisibility(used and COLLAPSED or shown)
    S.Bright:SetVisibility(used and shown or COLLAPSED)
    S.Used, S.Op = used, op
end

-- The opacity of the bar on the screen: its own times that of every widget above it. The widgets are found once
-- for each bar: the parents in a tree, then the widget that holds the tree, up to the top of the HUD. Returns nil
-- when one of them is gone: the chain is found again at the next read.
local function Opacity(B, bar)
    local C = B.Above
    if not C then
        C = {}
        local w = bar
        while Ok(w) and #C < 20 do
            C[#C + 1] = w
            local p = w:GetParent()
            if not Ok(p) then
                local tree = w:GetOuter()
                p = Ok(tree) and tree:GetClass():GetFName():ToString() == "WidgetTree" and tree:GetOuter() or nil
            end
            w = p
        end
        B.Above = C
    end
    local op = 1
    for j = 1, #C do
        local w = C[j]
        if not w:IsValid() then B.Above = nil return nil end
        op = op * w:GetRenderOpacity()
    end
    return op
end

-- The durability bar keeps the game's colours: its pale tan, and its warning colours. Only the track behind
-- the bar changes.

-- One slot, painted whole. W: the slot; ov: its overlay; inv: the game's inner slot, idx its place in ov. Returns
-- what the steps after it need, or nil while the game has not built the slot's parts yet.
local function Paint(ctx, W, ov, inv, idx)
    local itree = inv.WidgetTree
    local iroot = Ok(itree) and itree.RootWidget
    local box = Ok(iroot) and iroot:GetChildAt(0)
    local iov = Ok(box) and box:GetChildAt(0)
    if not Ok(iov) then return nil end
    local S = { WAddr = W:GetAddress(), InvAddr = inv:GetAddress(), InvIdx = idx, Ov = ov }
    S.Eq = Child(iov, "EquippedImage")
    if S.Eq then S.Eq:SetRenderOpacity(1.0) end
    local bar
    for i = iov:GetChildrenCount() - 1, 0, -1 do
        local c = iov:GetChildAt(i)
        if Ok(c) then
            local n = Nm(c)
            if n == "ItemImage" then S.Item = c
            elseif n == "DurabilityBar" then bar = c
            elseif n == "StackSizeText" then
                local okT, errT = pcall(Style, ctx, c)
                if not okT then Once(ctx, "style", "tool bar: a text not styled: " .. tostring(errT)) end
            elseif string.find(n, "^RU_Tb") then c:RemoveFromParent() end   -- an edge of ours from an earlier paint
        end
    end
    if not S.Item then return nil end
    local okH, errH = pcall(Style, ctx, Child(ov, "HeaderText"))
    if not okH then Once(ctx, "style", "tool bar: a text not styled: " .. tostring(errH)) end
    if bar then
        pcall(function()
            local dtree = bar.WidgetTree
            local droot = Ok(dtree) and dtree.RootWidget
            local border = Ok(droot) and droot:GetChildAt(0)
            local pb = Ok(border) and border:GetChildAt(0)
            if not Ok(pb) then return end
            -- the bar reads its style in place, so the track changes with no call (in game, 02-10-2026;
            -- this UE4SS has no SetWidgetStyle for it)
            pb.WidgetStyle.BackgroundImage.TintColor = { SpecifiedColor = TRACK, ColorUseRule = 0 }
        end)
    end
    S.Thin = MakeEdge(ctx, itree, "RU_TbThin", 1, EDGE)
    S.Bright = MakeEdge(ctx, itree, "RU_TbBright", 2, GOLD)
    AddEdge(iov, S.Thin)
    AddEdge(iov, S.Bright)
    S.Thin:SetVisibility(SEEN)
    S.Used, S.Op = false, 1
    if S.Eq then S.Eq:SetRenderOpacity(0.0) end   -- its visibility still says which slot is in use
    return S
end

-- A known slot, on every look: the edge of the slot in use, and the material of the square. The material is read at
-- every look (a struct and an object made for each read): a new item brings a new material, and with a read once a
-- second the game's dark square showed for up to a second (seen in the game, 09-10-2026). Its values are written
-- when the material is a new one, and once a second in case the game wrote its own again. turn: this look is the
-- slot's turn.
local function Keep(S, turn, op)
    local m = S.Item.Brush.ResourceObject
    if Ok(m) then
        local a = m:GetAddress()
        local new = a ~= S.MatAddr
        if new then S.MatAddr, S.MatOk = a, m:GetClass():GetFName():ToString() == "MaterialInstanceDynamic" end
        if S.MatOk and (new or turn) then
            m:SetScalarParameterValue(Names.Back, BACK)
            m:SetScalarParameterValue(Names.Tex, 0.0)
        end
    end
    local v = S.Eq and S.Eq:GetVisibility()
    ShowEdge(S, v ~= nil and v ~= COLLAPSED and v ~= HIDDEN, op)
end

-- Held: every part that Keep calls is alive. This is the check of each look, and it costs one call per part.
local function Held(S)
    return S.Item:IsValid() and S.Thin:IsValid() and S.Bright:IsValid() and (not S.Eq or S.Eq:IsValid())
end

local function InSlot(edge) return edge:IsValid() and Ok(edge:GetParent()) end

-- A part that the game took out of the slot reads valid until the engine frees it, so each edge is asked for its parent.
local function Look(ctx, grid, slots, i)
    local W = grid:GetChildAt(i)
    if not Ok(W) then slots[i] = nil return end
    local S = slots[i]
    local known = false
    if S and S.WAddr == W:GetAddress() and S.Ov:IsValid() then
        local inv, idx = S.Ov:GetChildAt(S.InvIdx), S.InvIdx
        local same = Ok(inv) and inv:GetAddress() == S.InvAddr
        if not same then
            inv, idx = Child(S.Ov, "InventorySlot")
            same = inv and inv:GetAddress() == S.InvAddr
        end
        if same then
            S.InvIdx = idx
            known = S.Item:IsValid() and (not S.Eq or S.Eq:IsValid()) and InSlot(S.Thin) and InSlot(S.Bright)
        end
    end
    if not known then
        local tree = W.WidgetTree
        local root = Ok(tree) and tree.RootWidget
        local ov = Ok(root) and root:GetChildAt(0)
        local inv, idx
        if Ok(ov) then inv, idx = Child(ov, "InventorySlot") end
        slots[i] = nil   -- a paint that fails must not leave the old edges in use
        S = inv and Paint(ctx, W, ov, inv, idx) or nil
        slots[i] = S
        if S then M.Painted = (M.Painted or 0) + 1 end
    end
end

-- One slot of a bar, on one look. turn: the slot is proved on this look.
local function Visit(ctx, B, i, turn)
    local slots = B.Slots
    local S = slots[i]
    if turn or (S and not Held(S)) then
        Look(ctx, B.Grid, slots, i)
        S = slots[i]
    end
    if S then Keep(S, turn, B.Op) end
end

-- The grid of the bar, how many slots it has, and whether it is the bar of the last look. A new bar is proved whole.
local function Refresh(B, bar)
    local addr = bar:GetAddress()
    if addr ~= B.Addr then B.Addr, B.Above, B.OpAt, B.Fresh = addr, nil, 0, true end
    local tree = bar.WidgetTree
    local grid = Ok(tree) and tree.RootWidget
    B.Grid = Ok(grid) and grid or nil
    B.Count = B.Grid and B.Grid:GetChildrenCount() or 0
end

function M.Forget() M.Slots = {} Bars = {} end

-- The slot's turn comes once in PROVE looks, and a slot is proved at once only when a part of it stopped being alive.
-- The grid is a handle from a property: it is read again when the engine freed it (Ok), not only on the bar's turn.
-- The bar is looked at in the bag too: it sits in the bag while the bag is open (apply.lua), and a slot the game
-- builds there gets its look at once.
function M.Tick(ctx)
    local now = os.clock()
    if now < (M.Next or 0) then return end
    M.Next = now + EVERY
    if not Names then Names = { Back = FName("Background Opacity"), Tex = FName("Background Texture Opacity") } end
    for n, bar in ipairs(ctx.ById("toolbar").Instances) do
        if Ok(bar) then
            local B = Bars[n]
            if not B then
                B = { Slots = {}, K = 0, OpAt = 0, Op = 1, Count = 0, Fresh = true }
                Bars[n], M.Slots[n] = B, B.Slots
            end
            local k = B.K
            B.K = (k + 1) % PROVE
            if k == 0 or not Ok(B.Grid) then
                local okR, errR = pcall(Refresh, B, bar)
                if not okR then Once(ctx, "bar", "tool bar: the bar not read: " .. tostring(errR)) B.Grid = nil end
            end
            if now >= B.OpAt then
                B.OpAt = now + OPACITY
                local okO, op = pcall(Opacity, B, bar)
                if not okO then Once(ctx, "opacity", "tool bar: opacity not read: " .. tostring(op)) B.Op = 1
                elseif op then
                    if op ~= B.Op then B.OpAt = now end   -- a fade: read again at the next look, so the edges follow it
                    B.Op = op
                else B.OpAt = 0 end
            end
            if Ok(B.Grid) then
                local fresh = B.Fresh
                for i = 0, B.Count - 1 do
                    local ok, err = pcall(Visit, ctx, B, i, fresh or i % PROVE == k)
                    if not ok then Once(ctx, "slot", "tool bar: a slot not painted: " .. tostring(err)) end
                end
                if B.Count > 0 then B.Fresh = nil end
                local used = -1
                for i = 0, B.Count - 1 do
                    local S = B.Slots[i]
                    if S and S.Used then used = i break end
                end
                if B.InUse and used ~= B.InUse then M.Swaps = M.Swaps + 1 end
                B.InUse = used
            end
        end
    end
    if M.Painted then Once(ctx, "ready", "tool bar: tiles") end
end

return M
