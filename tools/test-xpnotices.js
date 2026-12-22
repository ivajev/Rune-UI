// Tests that xp.lua sees every XP notice of the game: the game makes a second notice only when two skills gain XP at
// once, long after the first one, and shows later gains in either of them.
// Needs fengari. Run: node tools/test-xpnotices.js
const { lua, lauxlib, lualib, to_luastring } = require('fengari');
const fs = require('fs');
const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
const src = fs.readFileSync(require('path').join(__dirname, '..', 'RuneUI', 'Scripts', 'xp.lua'), 'utf8');
const test = `
local M = load(SRCTEXT)()
local function check(name, cond) if not cond then error("FAIL " .. name, 2) end print("ok   " .. name) end

local now = 0
os.clock = function() return now end
FText = function(s) return s end
local function Named(name) return { ToString = function() return name end } end
local Any = setmetatable({}, { __index = function(t) return t end, __newindex = function() end, __call = function(t) return t end })
StaticFindObject = function() return Any end

-- our own widgets: only the words are kept
local made = {}
StaticConstructObject = function(_, _, name)
    made[name] = setmetatable({}, { __index = function(_, key)
        if key == "Words" then return nil end
        if key == "SetText" then return function(self, words) rawset(self, "Words", words) end end
        return Any
    end, __newindex = function() end })
    return made[name]
end

local addresses = 0
local function Object(fields)
    addresses = addresses + 1
    local address = addresses
    fields.IsValid = function() return not fields.Gone end
    fields.GetAddress = function() return address end
    return fields
end

local finds = 0
local function Notice(skill, words)
    local texture = Object({ GetFName = function() return Named("T_Notification_Skill_" .. skill) end })
    local material = Object({ GetClass = function() return { GetFName = function() return Named("MaterialInstanceDynamic") end } end,
        ScalarParameterValues = { ForEach = function(_, fn)
            fn(1, { get = function() return { ParameterInfo = { Name = Named("FillBar") }, ParameterValue = 0.4 } end })
        end } })
    local notice = { Shown = false }
    notice.Parts = {
        SkillIcon = Object({ Brush = { ResourceObject = texture } }),
        XP_Text = Object({ GetText = function() return Named(words) end }),
        Ring_Fill = Object({ Brush = { ResourceObject = material } }),
    }
    notice.GetVisibility = function() return notice.Shown and 0 or 1 end
    return Object(notice)
end

local slots, scale = {}, 1
for i = 1, 3 do
    slots[i] = Object({})
    slots[i].GetContent = function(self) return self.Content end
end
local grid = Object({ GetChildrenCount = function() return #slots end, GetChildAt = function(_, i) return slots[i + 1] end,
    SetRenderScale = function(_, s) scale = s.X end })
local elements = {
    vitals = { Instances = { Any }, Keys = { "vitals-key" } },
    xp = { Instances = { Object({ WidgetTree = { RootWidget = grid } }) }, Keys = { "xp-key" } },
    levelup = { Instances = {}, Keys = {} },
}
local ctx = { Log = function() end, G = function(name) return name end, ClearOurs = function() end, Asset = function() return Any end,
    Font = function() return nil end, MayTry = function() return true end, Failed = function() end,
    GoldLine = { PATH = "x", Row = function() return Any end }, Trim = function() return nil end,
    Find = function(notice, name) finds = finds + 1 return notice.Parts[name] end,
    On = function() return true end, Slim = function() return false end, ById = function(id) return elements[id] end }
local function Wait(seconds) for _ = 1, math.floor(seconds / 0.05 + 0.5) do now = now + 0.05 M.Tick(ctx) end end
local function Words() return made.RU_XpName.Words, made.RU_XpGain.Words end

M.Forget(false)
Wait(0.4)
check("no notice yet: the game's circles stay", scale == 1)

local first = Notice("Mining", "+ 13 XP")
slots[1].Content, first.Shown = first, true
Wait(0.4)
local name, gain = Words()
check("the first notice shows in our row", name == "MINING" and gain == "+13 XP" and scale == 0)
first.Shown = false
Wait(2)

local second = Notice("Woodcutting", "+ 7 XP")
slots[2].Content, second.Shown = second, true
Wait(0.4)
name, gain = Words()
check("a notice the game makes later shows too", name == "WOODCUTTING" and gain == "+7 XP")
second.Shown = false
Wait(2)

local before = finds
slots[1].Content, slots[2].Content = nil, nil
Wait(1)
check("the circles stay unseen while the slots are empty", scale == 0)
slots[3].Content, first.Shown = first, true
Wait(0.4)
check("a known notice in another slot shows, and its parts are not searched again", Words() == "MINING" and finds == before)

first.Gone, slots[3].Content = true, nil
slots[1].Content, second.Shown = second, true
Wait(0.4)
check("a notice that is gone does not stop the others", Words() == "WOODCUTTING")
print("ALL OK")
`;
lua.lua_pushstring(L, to_luastring(src)); lua.lua_setglobal(L, to_luastring('SRCTEXT'));
if (lauxlib.luaL_dostring(L, to_luastring(test)) !== 0) { console.log('FAIL', lua.lua_tojsstring(L, -1)); process.exit(1); }
