// Tests that the big map (bigmap.lua) calls nothing on a quest area the engine is destroying (pending kill).
// A teleport streams quest areas out: the Lua wrapper's IsValid still says true, the engine's own
// KismetSystemLibrary:IsValid says false. The mod must ask the engine, and must still work where that function is missing.
// A shield that already stands is left to the engine when its owner dies, and the shields still show after the teleport.
// Needs npm install once. Run: node tools/test-bigmap-pendingkill.js
const { lua, lauxlib, lualib, to_luastring } = require('fengari');
const fs = require('fs'), path = require('path');
const src = fs.readFileSync(path.join(__dirname, '..', 'RuneUI', 'Scripts', 'bigmap.lua'), 'utf8');
const test = `
local function check(name, cond) if not cond then error("FAIL " .. name, 2) end print("ok   " .. name) end
local nextAddr = 1000
local function Obj() nextAddr = nextAddr + 1 local o = { Addr = nextAddr, Valid = true, Dying = false }
    function o:IsValid() return self.Valid end function o:GetAddress() return self.Addr end return o end

local primary, iconClass = Obj(), Obj()
local krl = Obj()
function krl:ImportFileAsTexture2D() return Obj() end
local ksl = Obj()
-- the engine's IsValid: a UFunction called with the library first, like UE4SS does
local engineValid = setmetatable(Obj(), { __call = function(_, lib, o) assert(lib == ksl) return o.Valid and not o.Dying end })
local withEngine = ENGINE_VALID
function StaticFindObject(p)
    if p == "/Game/Art/UI/Map/T_Map_Primary_Quest_Outline.T_Map_Primary_Quest_Outline" then return primary end
    if p == "/Script/MinimapPlugin.MapIconComponent" then return iconClass end
    if p == "/Script/Engine.Default__KismetRenderingLibrary" then return krl end
    if withEngine and p == "/Script/Engine.Default__KismetSystemLibrary" then return ksl end
    if withEngine and p == "/Script/Engine.KismetSystemLibrary:IsValid" then return engineValid end
end

local calls = 0   -- every call on an object that is dying
dyingDestroys = 0 -- K2_DestroyComponent on a shield the engine is already destroying
local function Watch(o) return setmetatable({}, { __index = function(_, k)
    local v = o[k]
    if type(v) == "function" and k ~= "IsValid" and k ~= "GetAddress" then
        return function(self, ...) if o.Dying then calls = calls + 1 end return v(o, ...) end
    end
    return v end, __newindex = o }) end

local owner = Obj() owner.Icons = {}
function owner:AddComponentByClass() local i = Obj() i.IconSize = 40
    function i:SetIconTexture(t) self.IconTexture = t end function i:SetIconSize() end
    function i:K2_SetWorldLocation() end function i:K2_DestroyComponent() if self.Dying then dyingDestroys = dyingDestroys + 1 end self.Valid = false end
    owner.Icons[#owner.Icons + 1] = i return i end
function owner:FinishAddComponent() end
local comp = Obj() comp.IconTexture = primary
function comp:GetOwner() return owner end function comp:GetFullName() return "Comp" end
function comp:K2_GetComponentLocation() return { X = 1, Y = 2, Z = 3 } end
function comp:IsIconVisible() return true end
local W = Obj() W.MapIconComp = comp
W.Image_Icon = Obj() W.Image_Icon.Op = 1
function W.Image_Icon:GetRenderOpacity() return self.Op end
function W.Image_Icon:SetRenderOpacity(o) self.Op = o end
local root = Obj() root.Vis = 0 function root:GetVisibility() return self.Vis end function root:SetVisibility(v) self.Vis = v end
W.WidgetTree = { RootWidget = root }
function W:ResetCursor() end function W:GetParent() return nil end function W:GetVisibility() return 4 end

clock = 100
os.clock = function() return clock end
local M = load(SRCTEXT)()
local arrivals
local ctx = { Log = function() end, Controller = function() return Obj() end, SmallMap = function() return nil end,
    Arrived = function() local a = arrivals arrivals = nil return a end, Find = function() return { Watch(W) }, {} end }
M.Scan(ctx)
if SHIELD_FIRST then
    -- a shield stands on the map before the teleport: the check of the engine must not hide it
    clock = clock + 2 M.Tick(ctx)
    check("a live quest area gets its shield", #owner.Icons == 1 and owner.Icons[1].Valid)
    local shield = owner.Icons[1]
    -- the teleport: the area, its owner and our shield on it are being destroyed
    W.Dying, comp.Dying, owner.Dying, W.Image_Icon.Dying, shield.Dying = true, true, true, true, true
    clock = clock + 2 M.Tick(ctx)
    check("the dying shield is left to the engine: no K2_DestroyComponent on it", dyingDestroys == 0)
    check("nothing is called on the dying marker", calls == 0)
    check("no second shield on the dying owner", #owner.Icons == 1)
    -- after the teleport the game makes the area's marker new (a widget report): its shield comes back
    W.Dying, comp.Dying, owner.Dying, W.Image_Icon.Dying = false, false, false, false
    shield.Valid = false
    arrivals = { Watch(W) }
    clock = clock + 2 M.Tick(ctx)
    check("after the teleport the shield shows again", #owner.Icons == 2 and owner.Icons[2].Valid)
else
    -- the teleport: the marker and its area are being destroyed; the wrappers still say IsValid
    W.Dying, comp.Dying, owner.Dying, W.Image_Icon.Dying = true, true, true, true
    clock = clock + 2 M.Tick(ctx)
    if withEngine then
        check("a dying quest area gets no shield", #owner.Icons == 0)
        check("nothing is called on the dying marker", calls == 0)
    else
        check("without the engine's IsValid the wrapper's check alone is used (the old behaviour)", #owner.Icons == 1)
    end
end
print("ALL OK")
`;
for (const [engine, shieldFirst] of [[true, false], [false, false], [true, true]]) {
  const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
  lua.lua_pushstring(L, to_luastring(src)); lua.lua_setglobal(L, to_luastring('SRCTEXT'));
  lua.lua_pushboolean(L, engine); lua.lua_setglobal(L, to_luastring('ENGINE_VALID'));
  lua.lua_pushboolean(L, shieldFirst); lua.lua_setglobal(L, to_luastring('SHIELD_FIRST'));
  console.log('-- with the engine IsValid: ' + engine + (shieldFirst ? ', a shield on the map first' : ''));
  if (lauxlib.luaL_dostring(L, to_luastring(test)) !== 0) { console.log('FAIL', lua.lua_tojsstring(L, -1)); process.exit(1); }
}
