local ns = NS
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end

-- a real post-hook for the fake frames (the mock only records hooksecurefunc calls)
hooksecurefunc = function(obj, name, fn)
    local orig = obj[name]
    obj[name] = function(self, ...)
        local a, b = orig(self, ...)
        fn(self, ...)
        return a, b
    end
end
local inCombat = false
InCombatLockdown = function() return inCombat end

local function Fake(name)
    local f = { alpha = 1, mouse = true, protected = false }
    f.SetAlpha = function(self, a) self.alpha = a end
    f.EnableMouse = function(self, v) self.mouse = v end
    f.IsMouseEnabled = function(self) return self.mouse end
    f.IsProtected = function(self) return self.protected end
    _G[name] = f
    return f
end

local alerts = Fake("AlertFrame")
local zone = Fake("ZoneTextFrame")
-- BossBanner, SubZoneTextFrame, TalkingHeadFrame: absent on this client, must be skipped without error

FreeUICharDB = {}
ns.ApplyHidden()
eq("off: alpha untouched", alerts.alpha, 1)
eq("off: mouse untouched", alerts.mouse, true)

ns.SetHidden("toasts", true)
eq("on: alpha 0", alerts.alpha, 0)
eq("on: mouse off", alerts.mouse, false)
eq("on: option kept", FreeUICharDB.hide.toasts, true)

-- the game sets the alpha again (fade in): we put 0 back
alerts:SetAlpha(1)
eq("game SetAlpha(1) held at 0", alerts.alpha, 0)
eq("other option untouched", zone.alpha, 1)

ns.SetHidden("toasts", false)
eq("off again: alpha 1", alerts.alpha, 1)
eq("off again: mouse restored", alerts.mouse, true)
eq("off again: option cleared", FreeUICharDB.hide.toasts, nil)
alerts:SetAlpha(0.5)
eq("off: game alpha not held", alerts.alpha, 0.5)

-- zone text option, and a protected frame in a fight: alpha now, mouse after the fight
zone.protected = true
inCombat = true
ns.SetHidden("zone", true)
eq("fight: alpha 0 at once", zone.alpha, 0)
eq("fight: mouse not touched yet", zone.mouse, true)
inCombat = false
FIRE("PLAYER_REGEN_ENABLED")
eq("after fight: mouse off", zone.mouse, false)
eq("after fight: alpha still 0", zone.alpha, 0)

-- a Blizzard load-on-demand addon finishing: options are applied again, nothing breaks
FIRE("ADDON_LOADED", "Blizzard_TalkingHeadUI")
FIRE("ADDON_LOADED", "FreeUI")
eq("ADDON_LOADED of this addon ignored", zone.alpha, 0)

io.write(string.format("test_hide: %d passed, %d failed\n", pass, fail))
