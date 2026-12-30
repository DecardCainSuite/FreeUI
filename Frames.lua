-- Free UI - the game's own frames on the Free UI layout (lot 4 of the layout plan): the complete buff frame,
-- the quest tracker, the damage meter (the game's or Details!), the stance and pet bars, the group finder eye,
-- the zone / extra action button and the frames of the top centre (zone status, breath, errors, raid warnings,
-- alerts and loot rolls, loss of control) plus the vehicle exit button.
--
-- Rules (suite rules, see CLAUDE.md §5): the game's Edit Mode code is never called. A frame is put back in its
-- place after the game places it (its ApplySystemAnchor, post-hooked; entering the world; Edit Mode's layouts
-- event; a new interface scale). Nothing is moved in combat: the pass waits for the end of the fight (0.2.1).
-- Places come from the layout (LibFreeLayout applier "FreeUI") and are kept per character in FreeUICharDB.frames.

local ADDON, ns = ...

-- key -> how to place: frames = names tried (all that exist are placed), size = also set the size,
-- dy = offset under the key's own place (frames stacked in one box)
ns.GAME_FRAMES = {
    { key = "AU:native", frames = { "BuffFrame" } },
    { key = "AU:native", frames = { "DebuffFrame" }, dy = -62 },
    { key = "QT:tracker", frames = { "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame" }, height = true },
    { key = "AB:stance", frames = { "StanceBar", "StanceBarFrame" } },
    { key = "AB:pet", frames = { "PetActionBar", "PetActionBarFrame" } },
    { key = "QT:lfg", frames = { "QueueStatusButton", "MiniMapLFGFrame", "LFGMinimapFrame" } },
    { key = "AB:zone", frames = { "ExtraAbilityContainer", "ZoneAbilityFrame", "ExtraActionBarFrame" } },
    { key = "GF:widgets", frames = { "UIWidgetTopCenterContainerFrame" } },
    { key = "GF:mirror", frames = { "MirrorTimerContainer", "MirrorTimer1" } },
    { key = "GF:errors", frames = { "UIErrorsFrame" } },
    { key = "GF:raidwarn", frames = { "RaidWarningFrame" } },
    -- (audit, unreleased): AlertFrame and GroupLootContainer are no longer placed by us. Moving them is a write on the
    -- game's alert and loot-roll layout that we cannot verify without the client (ElvUI sets
    -- ignoreFramePositionManager and mouse off before moving them). Kept as an empty entry so the layout key stays.
    -- { key = "GF:alerts", frames = { "AlertFrame", "GroupLootContainer" } },
    { key = "GF:alerts", frames = {} },
    { key = "GF:loc", frames = { "LossOfControlFrame" } },
    { key = "GF:vehicle", frames = { "MainMenuBarVehicleLeaveButton" } },
}

local function DB() return FreeUICharDB end
local hooked = setmetatable({}, { __mode = "k" })
local busy = false
local pending = false

local function Usable(f)
    return type(f) == "table" and f.SetPoint and not (f.IsForbidden and f:IsForbidden())
end

-- one frame to one place; false when it has to wait for the end of the fight
-- (audit, unreleased): nothing is moved in a fight, protected or not (the game's trackers and bars are not all protected,
-- and a write from our code in combat can taint them); the pass waits for PLAYER_REGEN_ENABLED (pending).
local function Put(f, e, dy, size)
    if not Usable(f) then return true end
    if InCombatLockdown() then return false end
    local ok = pcall(function()
        f:ClearAllPoints()
        f:SetPoint(e.point, UIParent, e.point, e.x, e.y + (dy or 0))
        if size == "both" and e.w and e.h then f:SetSize(e.w, e.h)
        elseif size == "height" and e.h then f:SetHeight(e.h) end
    end)
    return ok
end

-- the meters: the game's damage meter windows, or Details! windows 1 and 2
local function MeterWindows(mode)
    local list = {}
    if mode == "details" then
        local D = _G.Details
        if D and D.GetInstance then
            for i = 1, 2 do
                local inst = D:GetInstance(i)
                if inst and inst.baseframe and (inst.ativa or inst.IsEnabled and inst:IsEnabled()) then list[#list + 1] = { details = inst } end
            end
        end
    else
        local M = _G.DamageMeter
        if M and M.ForEachSessionWindow then
            pcall(M.ForEachSessionWindow, M, function(w) list[#list + 1] = { frame = w } end)
        end
    end
    return list
end

local function PlaceMeters(places, mode)
    local keys = { "MT:damage", "MT:heal" }
    local ok = true
    for i, w in ipairs(MeterWindows(mode)) do
        local e = places[keys[i]]
        if not e then break end
        if w.details and InCombatLockdown() then
            ok = false   -- (audit, unreleased): Details! windows wait for the end of the fight too
        elseif w.details then
            -- local inst, TITLE = w.details, 20
            -- 22: Details!' title bar sits above its window; with Free Threat's look (title bar 20 + its line) the windows
            -- were 2 px taller than the threat meter next to them (03/12, capture)
            local inst, TITLE = w.details, 22
            local f = inst.baseframe
            -- 03/12: Details! put its windows back where it had saved them (its own restore runs after ours, and
            -- windows stuck together move as one). Now: unstick them, place, save in Details!' own data, restore
            -- through Details! so it keeps the place, and place again whenever Details! restores on its own (hook below).
            ns.placingDetails = true
            pcall(function()
                if inst.snap and next(inst.snap) and inst.Desagrupar then pcall(inst.Desagrupar, inst, -1) end
                f:ClearAllPoints()
                f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", e.x, e.y)
                f:SetSize(e.w, e.h - TITLE)
                if inst.SaveMainWindowPosition then inst:SaveMainWindowPosition() end
                if inst.RestoreMainWindowPosition then inst:RestoreMainWindowPosition() end
                f:ClearAllPoints()
                f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", e.x, e.y)
                f:SetSize(e.w, e.h - TITLE)
                if inst.SaveMainWindowPosition then inst:SaveMainWindowPosition() end
            end)
            ns.placingDetails = false
            local D = _G.Details
            if D and D.RestoreMainWindowPosition and not hooked.detailsRestore then
                hooked.detailsRestore = true
                hooksecurefunc(D, "RestoreMainWindowPosition", function() if not ns.placingDetails then ns.QueuePlace(0.3) end end)
            end
        else
            ok = Put(w.frame, e, 0, "both") and ok
        end
    end
    return ok
end

local function PlaceAll(db, places)
    local ok = true
    for _, g in ipairs(ns.GAME_FRAMES) do
        local e = places[g.key]
        if e then
            for _, name in ipairs(g.frames) do
                local f = _G[name]
                if Usable(f) then
                    ok = Put(f, e, g.dy, g.height and "height" or nil) and ok
                    -- put back after the game's own placing, one frame later: Edit Mode systems (ApplySystemAnchor),
                    -- and frames the game's side containers lay out themselves (the quest tracker stayed at the
                    -- game's place, 03/12): any SetPoint that is not ours
                    if not hooked[f] then
                        hooked[f] = true
                        if f.ApplySystemAnchor then hooksecurefunc(f, "ApplySystemAnchor", function() ns.QueuePlace() end) end
                        hooksecurefunc(f, "SetPoint", function(self, _, rel)
                            if not busy then ns.QueuePlace() end
                        end)
                    end
                end
            end
        end
    end
    ok = PlaceMeters(places, db.meters) and ok
    return ok
end

-- ------------------------------------------------------------ the interface's size (0.4.0)
-- FreeUICharDB.scale: 1, 1.1, 1.2 = size of the interface; "off" = the game's own scale; nil = 1 once the layout has
-- been applied on this character, nothing before. The game puts its own scale back when it loads and when the
-- resolution changes: ours is set again on those events, never in a fight (UIParent holds protected frames).
function ns.CurrentSize()
    local db = DB()
    if type(db) ~= "table" then return nil end
    if db.scale == "off" then return nil end
    return tonumber(db.scale) or (db.frames and 1) or nil
end
local scalePending = false
function ns.ApplyScale()
    local size = ns.CurrentSize()
    if not size or _G.ElvUI then return false end   -- ElvUI sets UIParent's scale itself
    local _, H = ns.ScreenPixels()
    if not H then return false end
    local want = ns.ScaleFor(H, size)
    if math.abs((UIParent:GetScale() or 0) - want) < 0.0005 then scalePending = false; return true end
    if InCombatLockdown() then scalePending = true; return false end
    scalePending = false
    return (pcall(UIParent.SetScale, UIParent, want))
end
-- size = 1, 1.1, 1.2 or "off". The game's settings before the first change are kept (FreeUICharDB.scaleBefore).
local function CVar(name) local ok, v = pcall(GetCVar, name); return ok and v or nil end
function ns.SetSize(size)
    local db = DB()
    if type(db) ~= "table" or InCombatLockdown() then return false end
    if size ~= "off" and not db.scaleBefore then
        db.scaleBefore = { use = CVar("useUiScale"), value = CVar("uiScale"), scale = UIParent:GetScale() }
    end
    db.scale = size
    if size == "off" then
        local b = type(db.scaleBefore) == "table" and db.scaleBefore or {}
        if b.use then pcall(SetCVar, "useUiScale", b.use) end
        if b.value then pcall(SetCVar, "uiScale", b.value) end
        -- 0.64 = the smallest scale the game takes for its setting
        if not _G.ElvUI then pcall(UIParent.SetScale, UIParent, math.max(0.64, b.scale or tonumber(CVar("uiScale")) or 0.64)) end
        db.scaleBefore = nil
        return true
    end
    local _, H = ns.ScreenPixels()
    if H and SetCVar then
        pcall(SetCVar, "useUiScale", "1")
        pcall(SetCVar, "uiScale", string.format("%.4f", ns.ScaleFor(H, size)))
    end
    return ns.ApplyScale()
end
-- the game keeps the chat windows as a share of the screen: after a change of size they are put back on the layout
local function ChatBack()
    local db = DB()
    if type(db) ~= "table" or not db.frames or InCombatLockdown() then return end
    local h = math.floor((UIParent:GetHeight() or 0) + 0.5)
    if db.unitsHigh == h then return end
    local hasChat = false
    for _, id in ipairs(db.layoutDone and db.layoutDone.done or {}) do if id == "FreeChat" then hasChat = true end end
    local lib = LibStub("LibFreeLayout-1.0", true)
    local W, H = ns.ScreenPixels()
    if hasChat and W and lib and lib.appliers and lib.appliers.FreeChat then
        W, H = ns.UnitsFor(W, H, ns.CurrentSize() or 1)
        local layout, _, o = ns.ComputeLayout(W, H, { chat = db.layoutChat or "tabs" })
        if not pcall(lib.appliers.FreeChat, layout, o) then return end
    end
    db.unitsHigh = h
end
ns.ChatBack = ChatBack

-- every frame back in its place (no-op without a saved layout)
function ns.PlaceGameFrames()
    local db = DB()
    local places = db and db.frames
    if not places or busy then return end
    busy = true
    -- the flag is cleared even when a placement raises an error, so it can never stay stuck
    local run, ok = pcall(PlaceAll, db, places)
    busy = false
    if not run then error(ok, 0) end
    pending = not ok
end

local queued = false
function ns.QueuePlace(delay)
    if queued then return end
    queued = true
    C_Timer.After(delay or 0, function() queued = false; ns.PlaceGameFrames() end)
end

-- the layout's applier: keeps the places of the game's frames for this character
local LFL = LibStub("LibFreeLayout-1.0", true)
if LFL and LFL.RegisterApplier then
    LFL:RegisterApplier(ADDON, function(layout, opts)
        local db = DB()
        if not db then return end
        local keep = {}
        local want = { ["MT:damage"] = true, ["MT:heal"] = true }
        for _, g in ipairs(ns.GAME_FRAMES) do want[g.key] = true end
        for k in pairs(want) do
            local e = layout[k]
            if e then keep[k] = { point = e.point, x = e.x, y = e.y, w = e.w, h = e.h } end
        end
        db.frames = keep
        db.meters = opts and opts.meters or db.meters
        ns.PlaceGameFrames()
    end)
end

-- the occasions the game places its frames again
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "LOADING_SCREEN_DISABLED", "PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED",
                     "DISPLAY_SIZE_CHANGED", "ADDON_LOADED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, name)
    -- the scale first: the other addons place their frames from the size of the interface
    if event ~= "ADDON_LOADED" or name == ADDON then
        if event ~= "PLAYER_REGEN_ENABLED" or scalePending then ns.ApplyScale() end
    end
    if event == "PLAYER_LOGIN" or event == "LOADING_SCREEN_DISABLED" then
        if event == "PLAYER_LOGIN" and ns.CurrentSize() then C_Timer.After(4, ChatBack) end
        return
    end
    if event == "ADDON_LOADED" then
        -- the damage meter and Details! load on their own: place their windows once they are made
        if name == "Blizzard_DamageMeter" and _G.DamageMeter and _G.DamageMeter.SetupSessionWindow and not hooked[_G.DamageMeter] then
            hooked[_G.DamageMeter] = true
            hooksecurefunc(_G.DamageMeter, "SetupSessionWindow", function() ns.QueuePlace(0.1) end)
            ns.QueuePlace(0.5)
        elseif name == "Details" then
            ns.QueuePlace(3); C_Timer.After(8, function() ns.QueuePlace(0.1) end)   -- Details! makes its windows late
        end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if pending then ns.QueuePlace() end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        ns.QueuePlace(0.5); C_Timer.After(3, function() ns.PlaceGameFrames() end)
        if _G.DamageMeter and _G.DamageMeter.SetupSessionWindow and not hooked[_G.DamageMeter] then
            hooked[_G.DamageMeter] = true
            hooksecurefunc(_G.DamageMeter, "SetupSessionWindow", function() ns.QueuePlace(0.1) end)
        end
        return
    end
    ns.QueuePlace(0.1)
end)
