-- Free UI - the whole Free suite in one install.
-- On CurseForge this project requires every addon of the suite, so the CurseForge app installs them all. In game,
-- the first login opens "Choose your modules": every Free addon with a switch; Apply enables / disables them and
-- reloads the interface (a secure /reload button: ReloadUI() is protected on WoW Forever).
-- After that, everything is in Free Hub (minimap button): this page is "Free UI · Modules", and Free Hub's setup
-- wizard places the frames for your screen.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local HUBMEDIA = "Interface\\AddOns\\FreeHub\\Media\\"

local PREFIX = "|cffff8a3dFree UI|r: "
local function Print(msg) print(PREFIX .. tostring(msg)) end

-- the game's addon functions, looked up when used (C_AddOns on this client, the old globals elsewhere)
local function A(name) return (C_AddOns and C_AddOns[name]) or _G[name] end
local function GetInfo(id) return A("GetAddOnInfo")(id) end
local function IsLoaded(id) local f = A("IsAddOnLoaded"); return f and f(id) end
local function EnableA(id, who) return A("EnableAddOn")(id, who) end
local function DisableA(id, who) return A("DisableAddOn")(id, who) end

-- the modules, in the order of the suite (Free Hub is required and always on)
ns.MODULES = {
    { id = "FreeUnitFrames", label = "Unit Frames", what = "Player, target, party and raid frames on oUF." },
    { id = "FreeBars",       label = "Action Bars", what = "Nine action bars, paging, fade, key binding mode." },
    { id = "FreeNameplates", label = "Nameplates",  what = "Clean plates, threat colours, cast bar, debuffs." },
    { id = "FreeChat",       label = "Chat",        what = "Tidy chat, tabs, URLs, the session ledger." },
    { id = "FreeMinimap",    label = "Minimap",     what = "Square minimap, region map, quest areas." },
    { id = "FreeBags",       label = "Bags",        what = "All bags and the bank in compact windows." },
    { id = "FreeTooltip",    label = "Tooltip",     what = "Class colours, target, item level, health bar." },
    { id = "FreeDataBars",   label = "Data Bars",   what = "XP, reputation, durability, gold, clock." },
    { id = "FreeSwing",      label = "Swing Timer", what = "Main hand, off hand and ranged swing bars." },
    { id = "FreeThreat",     label = "Threat",      what = "Your threat on the target, warnings before a pull." },
    { id = "FreeAuras",      label = "Auras",       what = "Buff and debuff tracking packs per class." },
    { id = "FreeQoL",        label = "Quality of Life", what = "Auto-repair, quick loot, small helpers." },
    { id = "FreeLFG",        label = "Group Finder", what = "Compact group finder list with a live filter." },
    { id = "FreeGuild",      label = "Guild",       what = "Guild rules, ranks, stats and raids (officers)." },
}

-- pure: what Apply must do. state[id] = { installed, enabled }, want[id] = true/false
-- returns lists toEnable, toDisable (installed modules only)
function ns.Plan(modules, state, want)
    local en, dis = {}, {}
    for _, m in ipairs(modules) do
        local s = state[m.id]
        if s and s.installed and want[m.id] ~= nil then
            if want[m.id] and not s.enabled then en[#en + 1] = m.id
            elseif not want[m.id] and s.enabled then dis[#dis + 1] = m.id end
        end
    end
    return en, dis
end

-- pure: modules that do the same job as another addon the player runs
local OVERLAP = {
    ElvUI = { "FreeUnitFrames", "FreeBars", "FreeNameplates", "FreeChat", "FreeMinimap", "FreeBags", "FreeTooltip", "FreeDataBars" },
    Bartender4 = { "FreeBars" }, Dominos = { "FreeBars" }, Plater = { "FreeNameplates" }, Chattynator = { "FreeChat" },
    Bagnon = { "FreeBags" }, BetterBags = { "FreeBags" }, AdiBags = { "FreeBags" }, Baganator = { "FreeBags" },
}
function ns.Overlaps(isLoaded)
    local out = {}
    for other, list in pairs(OVERLAP) do
        if isLoaded(other) then for _, id in ipairs(list) do out[id] = out[id] or other end end
    end
    return out
end

local db
local want = {}
local layoutWanted, layoutChat = true, "tabs"   -- the chooser's "Layout" choices
local function Loaded(name) local ok, v = pcall(IsLoaded, name); return ok and v and true or false end

-- enabled = what the game will load next time for this character: GetAddOnInfo's reason, as in Free Hub.
-- (GetAddOnEnableState needs a character name, and on this server UnitName gives the first name only.)
local function State(id)
    local name, _, _, loadable, reason = GetInfo(id)
    if not name or reason == "MISSING" then return { installed = false, enabled = false } end
    local loaded = Loaded(id)
    return { installed = true, enabled = reason ~= "DISABLED", loaded = loaded }
end

-- ------------------------------------------------------------ window
local kit = UI:New({ name = "FreeUIModules", title = "Free UI", sub = "Choose your modules", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 900, h = 660 })
kit.o.tabs = { { "modules", "Modules" } }

-- enable state as the game sees it for a character (nil = "all characters"); nil if the client cannot say
local function StateFor(id, who)
    local ES = A("GetAddOnEnableState")
    if not ES then return nil end
    local ok, v
    if C_AddOns and C_AddOns.GetAddOnEnableState then ok, v = pcall(ES, id, who) else ok, v = pcall(ES, who, id) end
    if ok then return v end
end

-- Every call and its result goes into FreeUICharDB.debug (/freeui debug).
-- Found on 03/12: names have a space on this server and UnitName("player") gives the first name only ("Eazrd" for
-- "Eazrd Xcbxcb"), so "this character" calls went to a character that does not exist. Each change is now checked
-- with the game's own state (GetAddOnInfo); names are tried in turn, then "all characters" as the last resort.
local function Took(id, on)
    local _, _, _, _, reason = GetInfo(id)
    if on then return reason ~= "DISABLED" end
    return reason == "DISABLED"
end
local function Names()
    local out, seen = {}, {}
    local function add(n) if type(n) == "string" and n ~= "" and not seen[n] then seen[n] = true; out[#out + 1] = n end end
    add(UnitName("player"))
    if UnitFullName then add((UnitFullName("player"))) end
    if GetUnitName then add(GetUnitName("player", false)) end
    if UnitPVPName then add(UnitPVPName("player")) end
    -- "First Last" from the character folder spelling, when some call gives it with a hyphen
    for i = 1, #out do if out[i]:find("-") then add((out[i]:gsub("-", " "))) end end
    return out
end
local function Change(id, on, allChars, log)
    local f = A(on and "EnableAddOn" or "DisableAddOn")
    if not f then log[#log + 1] = "no Enable/DisableAddOn on this client"; return false end
    local tries = {}
    if not allChars then for _, n in ipairs(Names()) do tries[#tries + 1] = n end end
    -- all characters only when asked: falling back to it would also switch the addon on or off on characters
    -- where the player chose otherwise (ElvUI characters...)
    if allChars then tries[#tries + 1] = false end
    for _, who in ipairs(tries) do
        local ok, err = pcall(f, id, who or nil)
        local took = ok and Took(id, on)
        log[#log + 1] = string.format("%s %s for %s: %s", on and "enable" or "disable", id, who or "all characters",
            ok and (took and "took" or "no effect") or ("ERROR " .. tostring(err)))
        if took then return true, who == false end
    end
    return false
end

local function Apply(allChars)
    local state = {}
    for _, m in ipairs(ns.MODULES) do state[m.id] = State(m.id) end
    local en, dis = ns.Plan(ns.MODULES, state, want)
    local log = { "Apply at " .. date("%H:%M:%S") .. ", names tried: " .. table.concat(Names(), ", ") }
    local forAll = false
    for _, id in ipairs(en) do local _, all = Change(id, true, allChars, log); forAll = forAll or (all and not allChars) end
    for _, id in ipairs(dis) do local _, all = Change(id, false, allChars, log); forAll = forAll or (all and not allChars) end
    -- the Free UI layout, when asked (each addon that knows it moves to a "Free UI" profile)
    if layoutWanted and ns.ApplyFreeLayout then
        local r, err = ns.ApplyFreeLayout({ chat = layoutChat })
        if r then
            log[#log + 1] = string.format("layout %dx%d: %s%s", r.W, r.H, table.concat(r.done, ", "),
                #r.failed > 0 and (" | failed: " .. table.concat(r.failed, "; ")) or "")
            if db then db.layoutDone = { done = r.done, failed = r.failed } end
        else log[#log + 1] = "layout not applied: " .. tostring(err) end
    end
    -- the game keeps the new states only once they are saved (its own AddOns list does this on "Okay")
    local save = A("SaveAddOns")
    if save then local ok, err = pcall(save); log[#log + 1] = "SaveAddOns: " .. (ok and "ok" or tostring(err)) end
    if db then
        db.debug = log
        db.applied = { enable = en, disable = dis, forAll = forAll }   -- checked after the reload
        if not db.wizardOffered then db.openSetup = true end
    end
end

local function Build()
    local pages, footer = kit:Build()
    local p = pages.modules
    local PAD = kit.PAD
    local colW = kit.COLW
    local intro = kit:Hint(p, "Every module is installed; keep the ones you want. Switched-off modules are disabled for this character and can come back here any time (Free Hub > Free UI). Apply reloads the interface.", PAD, 0, kit.W - 2 * PAD)
    kit:Flow(intro, "TOPLEFT", PAD, 0, kit.W - 2 * PAD)
    local warn = kit:Text(p, 11, C.accent); warn:SetPoint("TOPLEFT", PAD, -30); warn:SetWidth(kit.W - 2 * PAD); warn:SetJustifyH("LEFT")
    kit:Flow(warn, "TOPLEFT", PAD, -30, kit.W - 2 * PAD)
    local ROWH = 54
    for i, m in ipairs(ns.MODULES) do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local x, y = col == 0 and kit.LX or kit.RX, -52 - row * ROWH
        local card = CreateFrame("Frame", nil, p)
        card:SetSize(colW, ROWH - 8); card:SetPoint("TOPLEFT", x, y)
        kit:Flow(card, "TOPLEFT", x, y, colW)
        local bg = kit:Fill(card, C.panel); bg:SetAllPoints()
        local ic = card:CreateTexture(nil, "ARTWORK"); ic:SetSize(32, 32); ic:SetPoint("LEFT", 8, 0)
        ic:SetTexture(HUBMEDIA .. "icon_" .. m.id:lower())
        local name = kit:Text(card, 13, C.text); name:SetPoint("TOPLEFT", ic, "TOPRIGHT", 10, -1); name:SetText(m.label)
        local what = kit:Text(card, 11, C.muted); what:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3); what:SetPoint("RIGHT", card, "RIGHT", -56, 0)
        what:SetJustifyH("LEFT"); what:SetWordWrap(false)
        local sw = kit:Switch(card, function() return want[m.id] end, function(v) want[m.id] = v; kit:Refresh() end)
        sw:SetPoint("RIGHT", -10, 0)
        local tag = kit:Text(card, 11, C.muted); tag:SetPoint("LEFT", name, "RIGHT", 8, 0)
        kit:OnRefresh(function()
            local s = State(m.id)
            sw:SetShown(s.installed)
            local over = ns.overlaps and ns.overlaps[m.id]
            if not s.installed then tag:SetText("not installed"); tag:SetTextColor(unpack(C.muted)); card:SetAlpha(0.5)
            elseif over and want[m.id] then tag:SetText("also done by " .. over); tag:SetTextColor(unpack(C.accent)); card:SetAlpha(1)
            elseif want[m.id] ~= s.enabled then tag:SetText(want[m.id] and "will be enabled" or "will be disabled"); tag:SetTextColor(unpack(C.accent)); card:SetAlpha(1)
            else tag:SetText(""); card:SetAlpha(want[m.id] and 1 or 0.7) end
        end)
    end
    -- layout choices (lot 3 of the layout plan; the full 3-step window comes later)
    local ly = -52 - 7 * ROWH - 6
    local lcap = kit:Text(p, 11, C.accent); lcap:SetPoint("TOPLEFT", kit.LX, ly); lcap:SetText("LAYOUT")
    kit:Flow(lcap, "TOPLEFT", kit.LX, ly)
    local lsw = kit:Switch(p, function() return layoutWanted end, function(v) layoutWanted = v; kit:Refresh() end)
    lsw:SetPoint("TOPLEFT", kit.LX, ly - 22); kit:Flow(lsw, "TOPLEFT", kit.LX, ly - 22)
    local ltx = kit:Text(p, 13, C.text); ltx:SetPoint("LEFT", lsw, "RIGHT", 10, 0); ltx:SetText("Put the modules on the Free UI layout for this screen")
    kit:Segmented(p, { { "tabs", "Chat: one window with tabs" }, { "side", "Chat: windows side by side" } }, kit.RX, ly - 22, kit.COLW,
        function() return layoutChat end, function(v) layoutChat = v; kit:Refresh() end)
    kit:OnRefresh(function()
        local names = {}
        for other in pairs(ns.overlapOthers or {}) do names[#names + 1] = other end
        table.sort(names)
        warn:SetText(#names > 0 and ("Running " .. table.concat(names, ", ") .. ": the modules marked in orange do the same job, switch one of the two off.") or "")
    end)
    -- footer: all on / all off, all characters, apply (secure reload)
    local allChars = false
    local allOn = kit:Button(footer, "All on", 80, false, function() for _, m in ipairs(ns.MODULES) do want[m.id] = true end; kit:Refresh() end)
    allOn:SetPoint("LEFT", PAD, 0)
    local allOff = kit:Button(footer, "All off", 80, false, function() for _, m in ipairs(ns.MODULES) do want[m.id] = false end; kit:Refresh() end)
    allOff:SetPoint("LEFT", allOn, "RIGHT", 8, 0)
    local acl = kit:Text(footer, 13, C.text); acl:SetPoint("LEFT", allOff, "RIGHT", 24, 0); acl:SetText("All my characters")
    local acs = kit:Switch(footer, function() return allChars end, function(v) allChars = v end)
    acs:SetPoint("LEFT", acl, "RIGHT", 10, 0)
    local later = kit:Button(footer, "Later", 90, false, function()
        if db then
            db.seen = true
            -- a new character: the layout wizard comes next, once
            if not db.wizardOffered and FreeHubSetup and FreeHubSetup.Show then
                db.wizardOffered = true
                if FreeHub and FreeHub.Hide then FreeHub:Hide() end
                kit.frame:Hide()
                FreeHubSetup.Show()
                return
            end
        end
        if kit.frame.fhEmbedded then return end
        kit.frame:Hide()
    end)
    local apply = kit:Button(footer, "Apply and reload", 160, true, function() end)
    apply:SetPoint("RIGHT", -PAD, 0)
    later:SetPoint("RIGHT", apply, "LEFT", -8, 0)
    local wiz = kit:Button(footer, "Layout wizard", 130, false, function()
        if FreeHubSetup and FreeHubSetup.Show then FreeHubSetup.Show() else Print("needs Free Hub 1.7.") end
    end)
    wiz:SetPoint("RIGHT", later, "LEFT", -8, 0)
    if FreeHub and FreeHub.ReloadOverlay then
        local sec = FreeHub:ReloadOverlay(apply, function() Apply(allChars) end)
        if sec then sec:Show() end
    else
        apply:SetScript("OnClick", function() Apply(allChars); Print("done: type /reload to apply.") end)
    end
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeUI", DoBuild)

local function Prime()
    ns.overlaps = ns.Overlaps(Loaded)
    ns.overlapOthers = {}
    for _, other in pairs(ns.overlaps) do ns.overlapOthers[other] = true end
    for _, m in ipairs(ns.MODULES) do want[m.id] = State(m.id).enabled end
end

function ns.Open()
    Prime()
    if FreeHub and FreeHub.Open and FreeHub.IsRegistered and FreeHub:IsRegistered("FreeUI") then FreeHub:Open("FreeUI")
    else DoBuild(); kit.frame:Show() end
    kit:Refresh()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        -- per character: each new character gets the module chooser, then the layout wizard, once
        FreeUICharDB = type(FreeUICharDB) == "table" and FreeUICharDB or {}
        db = FreeUICharDB
    elseif event == "PLAYER_LOGIN" then
        Prime()
        -- after Apply: say what took, then the layout wizard if it has never run
        if db and db.applied then
            local bad = {}
            for _, id in ipairs(db.applied.disable or {}) do if Loaded(id) then bad[#bad + 1] = id end end
            for _, id in ipairs(db.applied.enable or {}) do if not Loaded(id) then bad[#bad + 1] = id end end
            if #bad > 0 then
                Print("the game did not take these changes for this character: " .. table.concat(bad, ", ") .. ". On this server an addon cannot name a character whose name has a space: switch on \"All my characters\" (it changes every character), or use the game's AddOns list. Details: /freeui debug.")
                db.seen = nil; db.openSetup = nil
            else
                db.seen = true
                if db.applied.forAll then Print("the game would not take a change for this character alone: it was made for all your characters.") end
            end
            if #bad > 0 then
            elseif (#(db.applied.disable or {}) + #(db.applied.enable or {})) > 0 then Print("modules updated.") end
            db.applied = nil
        end
        if db and db.openSetup and C_Timer then
            db.openSetup = nil
            db.wizardOffered = true
            C_Timer.After(4, function() if not InCombatLockdown() and FreeHubSetup and FreeHubSetup.Show then FreeHubSetup.Show() end end)
        end
        if db and not db.seen and C_Timer then
            C_Timer.After(3, function() if not InCombatLockdown() then ns.Open() end end)
        end
    end
end)

SLASH_FREEUI1 = "/freeui"
SLASH_FREEUI2 = "/fui"
SlashCmdList.FREEUI = function(msg)
    if msg and msg:lower():match("^%s*debug") then
        for _, l in ipairs((db and db.debug) or { "no Apply recorded yet" }) do Print(l) end
        return
    end
    ns.Open()
end
