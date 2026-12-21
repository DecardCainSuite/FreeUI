-- Free UI - hide some of the game's own popups, each one a switch in step 4 of the window (all off by default).
-- Frames seen in the suite's references: AlertFrame (toasts: achievements, objectives, rare loot), BossBanner,
-- ZoneTextFrame / SubZoneTextFrame, TalkingHeadFrame (ElvUI and Leatrix Plus name them as globals).
--
-- Method (CLAUDE §5, Blizzard frames): the frame is never hidden (no Hide, no re-parenting, no event changes):
-- its alpha is held at 0 and a post-hook on SetAlpha puts it back to 0 when the game sets it again; the mouse is
-- turned off on it. Frames that are protected in a fight get the mouse change after the fight (alpha is always
-- allowed). Switching an option off restores the alpha and the mouse. The choices are kept per character.

local ADDON, ns = ...

-- key = the option (FreeUICharDB.hide[key]); frames = global names, each one that exists on the client is held
ns.HIDE_OPTIONS = {
    { key = "toasts", label = "Toasts", frames = { "AlertFrame" },
      what = "Achievement, objective and rare loot pop-ups (the alert frame and its toasts)." },
    { key = "boss",   label = "Boss banner", frames = { "BossBanner" },
      what = "The banner shown when a boss dies, with its loot." },
    { key = "zone",   label = "Zone text", frames = { "ZoneTextFrame", "SubZoneTextFrame" },
      what = "The zone and sub-zone names shown when you enter an area." },
    { key = "talking", label = "Talking head", frames = { "TalkingHeadFrame" },
      what = "The speech bubble with a portrait for quest and story dialogue." },
}

local held = setmetatable({}, { __mode = "k" })      -- frame -> true while its alpha is held at 0
local saved = setmetatable({}, { __mode = "k" })     -- frame -> mouse state before we turned it off
local hooked = setmetatable({}, { __mode = "k" })    -- frame -> true once SetAlpha is post-hooked
local waitMouse = setmetatable({}, { __mode = "k" }) -- frame -> true: mouse change waits for the end of the fight
local busy = false

local function Want(key)
    local h = FreeUICharDB and FreeUICharDB.hide
    return h and h[key] == true
end

local function Usable(f)
    return type(f) == "table" and f.SetAlpha and not (f.IsForbidden and f:IsForbidden())
end

local function HoldMouse(f, on)
    if InCombatLockdown() and f.IsProtected and f:IsProtected() then
        waitMouse[f] = true
        return
    end
    waitMouse[f] = nil
    if on then
        if saved[f] == nil then
            saved[f] = f.IsMouseEnabled and f:IsMouseEnabled() or false
        end
        pcall(f.EnableMouse, f, false)
    elseif saved[f] ~= nil then
        pcall(f.EnableMouse, f, saved[f])
        saved[f] = nil
    end
end

-- post-hook: the game sets the alpha again, we put 0 back (busy stops the hook calling itself)
local function Hook(f)
    if hooked[f] then return end
    hooked[f] = true
    hooksecurefunc(f, "SetAlpha", function(self)
        if busy or not held[self] then return end
        busy = true
        pcall(self.SetAlpha, self, 0)
        busy = false
    end)
end

local function Set(f, on)
    if on then
        Hook(f)
        held[f] = true
        busy = true
        pcall(f.SetAlpha, f, 0)
        busy = false
        HoldMouse(f, true)
    elseif held[f] then
        held[f] = nil
        busy = true
        pcall(f.SetAlpha, f, 1)
        busy = false
        HoldMouse(f, false)
    end
end

-- every option against the frames of this client (cheap: called at login, when Blizzard addons load, after a
-- fight, and after each switch). A frame that is not there is skipped; Set does nothing on a frame already as wanted.
function ns.ApplyHidden()
    for _, o in ipairs(ns.HIDE_OPTIONS) do
        local on = Want(o.key)
        for _, n in ipairs(o.frames) do
            local f = _G[n]
            if Usable(f) then Set(f, on) end
        end
    end
end

-- the switch of one option (window step 4)
function ns.SetHidden(key, on)
    if FreeUICharDB then
        FreeUICharDB.hide = FreeUICharDB.hide or {}
        FreeUICharDB.hide[key] = on and true or nil
    end
    ns.ApplyHidden()
end
ns.IsHidden = Want

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and not (type(name) == "string" and name:find("^Blizzard_")) then return end
    if event == "PLAYER_REGEN_ENABLED" then
        -- the mouse changes that waited for the fight
        for _, o in ipairs(ns.HIDE_OPTIONS) do
            for _, n in ipairs(o.frames) do
                local f = _G[n]
                if Usable(f) and waitMouse[f] then HoldMouse(f, held[f] and true or false) end
            end
        end
        return
    end
    -- frames the game creates later (Blizzard_* addons) are picked up here; errors are kept out of the game
    pcall(ns.ApplyHidden)
end)
