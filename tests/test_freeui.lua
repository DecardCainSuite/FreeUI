local ns = NS
function UnitClass() return "Rogue", "ROGUE", 4 end
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
local state = { FreeBars = { installed = true, enabled = true }, FreeBags = { installed = true, enabled = false },
                FreeChat = { installed = false, enabled = false } }
local en, dis = ns.Plan(ns.MODULES, state, { FreeBars = false, FreeBags = true, FreeChat = true })
eq("enable", table.concat(en, ","), "FreeBags")
eq("disable", table.concat(dis, ","), "FreeBars")
local o = ns.Overlaps(function(n) return n == "Bartender4" end)
eq("overlap", o.FreeBars, "Bartender4")
eq("no overlap", o.FreeChat, nil)
C_AddOns = { GetAddOnInfo = function(id) if id == "FreeBars" then return id, "", "", true, nil end return nil, nil, nil, false, "MISSING" end,
             IsAddOnLoaded = function() return false end, GetAddOnEnableState = function() return 2 end,
             EnableAddOn = function() end, DisableAddOn = function(id) DISABLED = id end }
FIRE("ADDON_LOADED", "FreeUI"); FIRE("PLAYER_LOGIN")
eq("db", type(FreeUICharDB), "table")
eq("first run timer", TIMERS and #TIMERS or 0, 1)
SlashCmdList.FREEUI("")
eq("window", FreeUIModules ~= nil, true)
-- game frames on the layout (lot 4)
local placed = {}
BuffFrame = { SetPoint = function(self, ...) placed.buff = { ... } end, ClearAllPoints = function() end,
              ApplySystemAnchor = function() end }
ObjectiveTrackerFrame = { SetPoint = function(self, ...) placed.quest = { ... } end, ClearAllPoints = function() end,
                          SetHeight = function(self, h) placed.questH = h end }
local L = LibStub("LibFreeLayout-1.0")
local out = ns.ComputeLayout(5120, 1440, { chat = "tabs" })
L:ApplyLayout(out, { meters = "game" })
eq("frames kept", FreeUICharDB.frames and FreeUICharDB.frames["AU:native"] ~= nil, true)
eq("buff placed", placed.buff and placed.buff[1], "TOPRIGHT")
eq("quest placed", placed.quest and placed.quest[1], "TOPRIGHT")
eq("quest height", placed.questH, out["QT:tracker"].h)
eq("meters kept", FreeUICharDB.meters, "game")
-- (audit, unreleased): nothing moves in a fight; the pass runs again after it
placed.buff = nil
InCombatLockdown = function() return true end
ns.PlaceGameFrames()
eq("no move in combat", placed.buff, nil)
InCombatLockdown = function() return false end
FIRE("PLAYER_REGEN_ENABLED")
while TIMERS and #TIMERS > 0 do table.remove(TIMERS, 1)() end
eq("placed after the fight", placed.buff and placed.buff[1], "TOPRIGHT")
-- (audit, unreleased): alerts and loot roll frames are not moved by us any more
local alerts = ns.GAME_FRAMES
local nAlerts = 0
for _, g in ipairs(alerts) do if g.key == "GF:alerts" then nAlerts = nAlerts + #g.frames end end
eq("no alert frame placed", nAlerts, 0)
-- 0.4.0: the aura pack decides how the centre is arranged
local installed = false
local function Api(key, title, combo) return { ClassPack = function(c) return { key = key, title = title, class = c, classTitle = title, combo = combo }, installed end } end
eq("no Free Auras", ns.PackOptions("ROGUE", nil, true).centre, "column")
eq("pack not wanted", ns.PackOptions("ROGUE", Api("rogue", "Rogue", true), false).centre, "column")
local po = ns.PackOptions("ROGUE", Api("rogue", "Rogue", true), true)
eq("rogue to install", po.centre .. "/" .. po.profile .. "/" .. tostring(po.comboInPack), "rogue/Free UI Rogue/false")
installed = true
eq("rogue installed", ns.PackOptions("ROGUE", Api("rogue", "Rogue", true), false).comboInPack, true)
po = ns.PackOptions("WARRIOR", Api("warrior", "Warrior", false), false)
eq("warrior", po.centre .. "/" .. tostring(po.profile) .. "/" .. tostring(po.comboInPack), "column/nil/nil")
-- no overlap on any screen, for both arrangements; the rogue pack keeps its own place
for _, s in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 1920, 1200 }, { 2560, 1080 }, { 3440, 1440 }, { 5120, 1440 } }) do
    for _, centre in ipairs({ "column", "rogue" }) do
        for _, chat in ipairs({ "tabs", "side" }) do
            local lay, left = ns.ComputeLayout(s[1], s[2], { chat = chat, centre = centre })
            eq("overlaps " .. s[1] .. "x" .. s[2] .. " " .. centre .. " " .. chat, table.concat(left, ","), "")
            eq("rogue place " .. centre, lay["FA:rogue"] and lay["FA:rogue"].y, centre == "rogue" and 195 or nil)
            eq("column place " .. centre, lay["FA:column"] and lay["FA:column"].y, centre == "column" and 270 or nil)
        end
    end
end
-- 0.4.0: narrow screens: the minimap column ends above the 8 raid groups
for _, h in ipairs({ 1080, 1200 }) do
    local lay = ns.ComputeLayout(1920, h, { chat = "tabs" })
    local mm, raid = lay["FMM:minimap"], lay["UF:raid2"]
    eq("minimap above the raid " .. h, h - 4 - mm.h >= raid.y + raid.h, true)
end
-- 0.4.0: very wide screens: party and raid at the author's places (5120 x 1440); the other wide screens keep theirs
for _, s in ipairs({ { 5120, 1440, -803, -1165, 526 }, { 3440, 1440, -755, -917, 573 }, { 2560, 1440, -755, -917, 573 } }) do
    local lay = ns.ComputeLayout(s[1], s[2], { chat = "side", centre = "rogue" })
    local party, raid = lay["UF:party"], lay["UF:raid"]
    eq("party " .. s[1], party.x, s[3])
    eq("raid " .. s[1], raid.x, s[4])
    eq("raid top " .. s[1], raid.y + raid.h, s[5])
end
-- the three steps
SlashCmdList.FREEUI("layout")
-- 0.4.0: the interface's size. The game's own setting stops at 0.64; ours goes on UIParent and stays there
do
    local scale, inFight, cvars = 0.64, false, { useUiScale = "0", uiScale = "0.9" }
    local function H() return 768 / scale end
    UIParent.GetScale = function() return scale end
    UIParent.SetScale = function(_, v) if inFight then error("protected") end scale = v end
    UIParent.GetHeight = function() return H() end
    GetCVar = function(k) return cvars[k] end
    SetCVar = function(k, v) cvars[k] = v end
    InCombatLockdown = function() return inFight end
    local px = { 5120, 1440 }
    ns.ScreenPixels = function() return px[1], px[2] end
    local function units() return math.floor(H() + 0.5) end
    local function drain() for _ = 1, 5 do local t = TIMERS or {}; TIMERS = {}; for _, f in ipairs(t) do pcall(f) end end end
    local keep = FreeUICharDB
    FreeUICharDB = {}
    FIRE("PLAYER_LOGIN"); eq("no layout on this character: scale untouched", scale, 0.64)
    FreeUICharDB = { frames = keep.frames, layoutChat = "side", layoutDone = { done = { "FreeChat" } } }
    local chats = 0
    L.appliers.FreeChat = function(layout, o) chats = chats + 1; CHATW = o.W end
    FIRE("ADDON_LOADED", "FreeUI"); eq("layout already applied: 1440 units", units(), 1440)
    FIRE("PLAYER_LOGIN"); drain(); eq("chat put back once", chats, 1); eq("chat for 5120 units", CHATW, 5120)
    scale = 0.64; FIRE("PLAYER_LOGIN"); drain(); eq("set again after a reload", units(), 1440); eq("chat left alone", chats, 1)
    scale = 0.64; FIRE("LOADING_SCREEN_DISABLED"); eq("after a loading screen", units(), 1440)
    inFight = true; scale = 0.64; FIRE("UI_SCALE_CHANGED"); eq("nothing in a fight", scale, 0.64)
    inFight = false; FIRE("PLAYER_REGEN_ENABLED"); eq("after the fight", units(), 1440)
    px = { 1920, 1080 }; scale = 0.64; FIRE("DISPLAY_SIZE_CHANGED"); eq("1080p", units(), 1080)
    px = { 3840, 2160 }; FIRE("DISPLAY_SIZE_CHANGED"); eq("4K", units(), 2160)
    px = { 5120, 1440 }; FIRE("DISPLAY_SIZE_CHANGED")
    SlashCmdList.FREEUI("scale 120"); eq("120%", units(), 1200); eq("120% kept", FreeUICharDB.scale, 1.2)
    scale = 0.7; FIRE("PLAYER_ENTERING_WORLD"); eq("120% after a loading", units(), 1200)
    SlashCmdList.FREEUI("scale off"); eq("off: the game's settings are back", cvars.useUiScale .. cvars.uiScale, "00.9")
    scale = 0.77; FIRE("PLAYER_LOGIN"); eq("off stays off", scale, 0.77)
    local r = ns.ApplyFreeLayout({ chat = "side", centre = "rogue", size = 1 })
    eq("wizard 100%", r.W .. "x" .. r.H .. " " .. units(), "5120x1440 1440")
    r = ns.ApplyFreeLayout({ chat = "side", centre = "rogue", size = 1.2 })
    eq("wizard 120%", r.W .. "x" .. r.H .. " " .. units(), "4267x1200 1200")
    ElvUI = {}; scale = 0.64; FIRE("PLAYER_LOGIN"); eq("ElvUI keeps the scale", scale, 0.64); ElvUI = nil
    for _, sc in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 5120, 1440 }, { 3840, 2160 } }) do
        for _, size in ipairs(ns.SIZES) do if ns.SizeFits(sc[1], sc[2], size) then for _, chat in ipairs({ "tabs", "side" }) do for _, c in ipairs({ "rogue", "column" }) do
            local w, h = ns.UnitsFor(sc[1], sc[2], size)
            local _, left = ns.ComputeLayout(w, h, { chat = chat, centre = c })
            eq("fits " .. sc[1] .. "x" .. sc[2] .. " " .. size .. " " .. chat .. " " .. c, table.concat(left, ","), "")
        end end end end
    end
    eq("1080p: 100% only", ns.SizeFits(1920, 1080, 1.1), false); eq("1440p: 120%", ns.SizeFits(2560, 1440, 1.2), true)
    FreeUICharDB = keep
end
io.write(string.format("%d passed, %d failed\n", pass, fail))
