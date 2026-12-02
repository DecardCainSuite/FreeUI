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
io.write(string.format("%d passed, %d failed\n", pass, fail))
