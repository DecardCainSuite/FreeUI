local ns = NS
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
-- the three steps
SlashCmdList.FREEUI("layout")
io.write(string.format("%d passed, %d failed\n", pass, fail))
