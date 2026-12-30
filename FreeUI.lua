-- Free UI - the whole Free suite in one install.
-- On CurseForge this project requires every addon of the suite, so the CurseForge app installs them all. In game,
-- the first login opens one window in three steps, with a single reload at the end:
--   1. Modules: every Free addon with a switch (enabled / disabled for this character);
--   2. Layout: the Free UI layout for this screen (pixel-perfect scale, each module on a "Free UI" profile, the
--      game's own frames placed by Frames.lua), with a picture of it, the chat style and the meters;
--   3. Game settings: the game's settings most players change (Free Hub's lists; Free Hub keeps the old values).
--   4. Game popups: switches that hide some of the game's own pop-ups (Hide.lua); they take effect at once.
-- "Apply and reload" is a secure /reload button (ReloadUI() is protected on WoW Forever). /freeui opens it again.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local HUBMEDIA = "Interface\\AddOns\\FreeHub\\Media\\"

local PREFIX = "|cffff8a3dFree UI|r: "
local function Print(msg) print(PREFIX .. tostring(msg)) end
ns.Print = ns.Print or Print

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
-- local want = {}
-- the wanted on/off states are Free Hub's (its sidebar switches): both windows show and change the same thing (03/12)
local want = setmetatable({}, {
    __index = function(_, id)
        if FreeHub and FreeHub.WantAddOn then return FreeHub:WantAddOn(id) end
        return false
    end,
    __newindex = function(_, id, v) if FreeHub and FreeHub.SetWantAddOn then FreeHub:SetWantAddOn(id, v) end end,
})
-- the choices of the Layout step (kept per character, so the window opens as it was left)
local function Choice(k, default) if db and db[k] ~= nil then return db[k] end return default end
local function SetChoice(k, v) if db then db[k] = v end end
local function Loaded(name) local ok, v = pcall(IsLoaded, name); return ok and v and true or false end

-- enabled = what the game will load next time for this character: GetAddOnInfo's reason, as in Free Hub.
-- (GetAddOnEnableState needs a character name, and on this server UnitName gives the first name only.)
local function State(id)
    local name, _, _, loadable, reason = GetInfo(id)
    if not name or reason == "MISSING" then return { installed = false, enabled = false } end
    local loaded = Loaded(id)
    -- return { installed = true, enabled = reason ~= "DISABLED", loaded = loaded }
    -- on/off as Free Hub sees it for this character (its own enable state; GetAddOnInfo answers for all characters)
    local st = FreeHub and FreeHub.AddOnState and FreeHub:AddOnState(id)
    local on = loaded or st == "installed"
    return { installed = true, enabled = on, loaded = loaded }
end

-- ------------------------------------------------------------ window: three steps, one reload
local STEPS = { { "modules", "1 · Modules" }, { "layout", "2 · Layout" }, { "game", "3 · Game settings" }, { "popups", "4 · Popups" } }
local kit = UI:New({ name = "FreeUIModules", title = "Free UI", sub = "Modules · layout · game settings", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 740, h = 660 })
kit.o.tabs = STEPS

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
    -- if allChars then tries[#tries + 1] = false end   -- never all characters (Thibault, 03/12)
    for _, who in ipairs(tries) do
        local ok, err = pcall(f, id, who or nil)
        local took = ok and Took(id, on)
        log[#log + 1] = string.format("%s %s for %s: %s", on and "enable" or "disable", id, who or "all characters",
            ok and (took and "took" or "no effect") or ("ERROR " .. tostring(err)))
        if took then return true, who == false end
    end
    return false
end


-- ------------------------------------------------------------ game settings (Free Hub's lists, step 3)
-- rows = { cvar, rec, label, why, cur, same, pick }; built when the window opens (current values may change)
local settings
local function Settings()
    local S = FreeHubSetup
    if not (S and S.Rows) then return nil end
    local out = { { "Game", S.Rows(S.GENERAL or {}) }, { "Nameplates", S.Rows(S.NAMEPLATES or {}) }, { "Chat", S.Rows(S.CHAT or {}) } }
    for _, g in ipairs(out) do for _, r in ipairs(g[2]) do r.pick = not r.same end end
    return out
end
local function SettingsPlan()
    local plan = {}
    for _, g in ipairs(settings or {}) do
        for _, r in ipairs(g[2]) do if r.pick and not r.same then plan[#plan + 1] = { r.cvar, r.rec } end end
    end
    return plan
end

-- the screen sizes offered when the game gives none (or the wrong one)
local SCREENS = { { 1920, 1080 }, { 2560, 1080 }, { 3840, 1080 }, { 1920, 1200 }, { 2560, 1440 }, { 3440, 1440 },
                  { 5120, 1440 }, { 2560, 1600 }, { 3840, 1600 }, { 3840, 2160 } }

-- 0.4.0: the aura pack of the player's class, installed by this window. Only when Free Auras and ForeverAuras run,
-- the class has a pack and none of its packs is installed.
local function PackToInstall()
    local api = FreeAurasAPI
    if not (api and api.ClassPack and api.Ready and api.Ready()) then return nil end
    local _, class = UnitClass("player")
    local pack, installed = api.ClassPack(class)
    if pack and not installed then return pack end
end
local function WantPack() return Choice("installPack", true) and PackToInstall() ~= nil end
-- the size picked in the Layout step (applied by "Apply and reload"), else the one in use
local function PickedSize()
    local v = db and (db.size or (db.scale ~= "off" and db.scale))
    v = tonumber(v) or 1
    local W, H = ns.ScreenPixels()
    return W and ns.SizeFits(W, H, v) and v or 1
end
local function LayoutOptions()
    local o = ns.LayoutOptions(Choice("layoutChat", "tabs"), Choice("meters", Loaded("Details") and "details" or "game"), WantPack())
    o.size = PickedSize()
    return o
end

-- after the reload: ForeverAuras' import window opens on the pack (the player clicks Import), then the pack goes to
-- its place. Waits up to five minutes for the import; a refused or closed window changes nothing.
local function InstallPack()
    local pack = PackToInstall()
    if not pack then return end
    if InCombatLockdown() then C_Timer.After(5, InstallPack); return end
    if not FreeAurasAPI.Install(pack.key) then return end
    Print("click Import to add the " .. pack.title .. " auras; they go to their place on their own.")
    local tries = 0
    local function Wait()
        tries = tries + 1
        local now, installed = FreeAurasAPI.ClassPack(pack.class)
        if installed and not InCombatLockdown() then
            if now then ns.PlacePack(LayoutOptions()) end
        elseif tries < 150 then C_Timer.After(2, Wait) end
    end
    C_Timer.After(2, Wait)
end
ns.InstallPack = InstallPack

local function Apply(allChars)
    local state = {}
    for _, m in ipairs(ns.MODULES) do state[m.id] = State(m.id) end
    local en, dis = ns.Plan(ns.MODULES, state, want)
    local log = { "Apply at " .. date("%H:%M:%S") .. ", enable: " .. table.concat(en, ", ") .. " | disable: " .. table.concat(dis, ", ") }
    local forAll = false
    -- for _, id in ipairs(en) do local _, all = Change(id, true, allChars, log); forAll = forAll or (all and not allChars) end
    -- for _, id in ipairs(dis) do local _, all = Change(id, false, allChars, log); forAll = forAll or (all and not allChars) end
    -- one engine for both windows: Free Hub switches the addons for this character only, under its full name
    if FreeHub and FreeHub.ApplyAddOnChanges then FreeHub:ApplyAddOnChanges()
    else for _, id in ipairs(en) do Change(id, true, false, log) end; for _, id in ipairs(dis) do Change(id, false, false, log) end end
    -- step 2: the Free UI layout (each addon that knows it moves to a "Free UI" profile, the game's frames follow)
    if Choice("layoutWanted", true) and ns.ApplyFreeLayout then
        if db and WantPack() then db.packPending = true end
        local r, err = ns.ApplyFreeLayout(LayoutOptions())
        if r then
            log[#log + 1] = string.format("layout %dx%d: %s%s", r.W, r.H, table.concat(r.done, ", "),
                #r.failed > 0 and (" | failed: " .. table.concat(r.failed, "; ")) or "")
            if db then db.layoutDone = { done = r.done, failed = r.failed }; db.unitsHigh = math.floor(r.H + 0.5); db.chatUnits, db.chatRects = string.format("%dx%d", r.W, r.H), nil end
        else log[#log + 1] = "layout not applied: " .. tostring(err) end
    end
    -- step 3: the game's settings, through Free Hub (it keeps the old values: "Restore my settings")
    local S = FreeHubSetup
    if S and S.Apply and settings then
        FreeHubDB = FreeHubDB or {}
        local done, failed = S.Apply(SettingsPlan(), FreeHubDB)
        log[#log + 1] = string.format("game settings: %d set, %d refused", done, failed)
    end
    -- Free Hub's own setup wizard has nothing left to do
    FreeHubDB = FreeHubDB or {}
    FreeHubDB.setup = FreeHubDB.setup or {}
    FreeHubDB.setup.done = true
    if FreeChatAPI and FreeChatAPI.SetLayout and not Choice("layoutWanted", true) then pcall(FreeChatAPI.SetLayout, "KEEP") end
    -- the game keeps the new states only once they are saved (its own AddOns list does this on "Okay")
    local save = A("SaveAddOns")
    if save then local ok, err = pcall(save); log[#log + 1] = "SaveAddOns: " .. (ok and "ok" or tostring(err)) end
    if db then
        db.debug = log
        db.applied = { enable = en, disable = dis, forAll = forAll }   -- checked after the reload
        db.seen = true
    end
end

-- a small picture of the layout for this screen (step 2)
local COLOURS = {
    FA = { 0.93, 0.72, 0.28 }, CHAT = { 0.36, 0.55, 0.86 }, MT = { 0.24, 0.74, 0.55 }, FT = { 0.24, 0.74, 0.55 }, AB = { 0.55, 0.57, 0.62 },
    UF = { 1, 0.54, 0.24 }, AU = { 0.85, 0.75, 0.35 }, GF = { 0.45, 0.47, 0.52 }, FMM = { 0.5, 0.7, 0.45 },
}
local function BuildPreview(parent, x, y, maxW, maxH)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", x, y)
    local bg = kit:Fill(box, { 0.03, 0.035, 0.04, 1 }); bg:SetAllPoints()
    kit:Border(box, 0.12)
    local pool, texts = {}, {}
    local info = kit:Text(parent, 11, C.muted); info:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -6)
    function box.Draw()
        for _, t in ipairs(pool) do t:Hide() end
        for _, t in ipairs(texts) do t:Hide() end
        local W, H = ns.ScreenPixels()
        if not W then box:SetSize(maxW, 60); info:SetText("Screen size unknown: pick it above."); return end
        local screenW, screenH, size = W, H, PickedSize()
        W, H = ns.UnitsFor(W, H, size)
        local out, left = ns.ComputeLayout(W, H, LayoutOptions())
        local k = math.min(maxW / W, maxH / H)
        box:SetSize(W * k, H * k)
        local i, j = 0, 0
        for key, v in pairs(out) do
            local r = v.rect
            i = i + 1
            local t = pool[i] or box:CreateTexture(nil, "ARTWORK"); pool[i] = t
            t:SetTexture("Interface\\Buttons\\WHITE8x8")
            local col = COLOURS[key:match("^(%u+):")] or C.dim
            t:SetVertexColor(col[1], col[2], col[3], 0.55)
            t:ClearAllPoints()
            t:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", (r[1] - r[3] / 2 + W / 2) * k, (r[2] - r[4] / 2 + H / 2) * k)
            t:SetSize(math.max(1, r[3] * k), math.max(1, r[4] * k))
            t:Show()
            if r[3] * k > 46 and r[4] * k > 10 then
                j = j + 1
                local fs = texts[j] or kit:Text(box, 9, C.text, "OVERLAY"); texts[j] = fs
                fs:ClearAllPoints(); fs:SetPoint("CENTER", t, "CENTER"); fs:SetText(v.label); fs:Show()
            end
        end
        info:SetText(string.format("%d x %d pixels · size %d%% (scale %.4f) · %d frames placed%s", screenW, screenH, size * 100, ns.ScaleFor(screenH, size), i,
            #left > 0 and (" · " .. #left .. " overlap(s)") or ""))
    end
    return box
end

local function Build()
    local pages, footer = kit:Build()
    local PAD, LX, RX, COLW = kit.PAD, kit.LX, kit.RX, kit.COLW
    local function Go(key) kit.activeTab = key; kit:Refresh() end

    -- ---------------------------------------------------------------- 1. modules
    local p = pages.modules
    local intro = kit:Hint(p, "Keep the modules you want. Switched-off modules are disabled for this character only (the switches are the same as in the Free Hub list) and can come back here any time (Free Hub > Free UI, or /freeui). Nothing changes before \"Apply and reload\".", PAD, 0, kit.W - 2 * PAD)
    kit:Flow(intro, "TOPLEFT", PAD, 0, kit.W - 2 * PAD)
    local warn = kit:Text(p, 11, C.accent); warn:SetPoint("TOPLEFT", PAD, -30); warn:SetWidth(kit.W - 2 * PAD); warn:SetJustifyH("LEFT")
    kit:Flow(warn, "TOPLEFT", PAD, -30, kit.W - 2 * PAD)
    local ROWH = 54
    for i, m in ipairs(ns.MODULES) do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local x, y = col == 0 and LX or RX, -52 - row * ROWH
        local card = CreateFrame("Frame", nil, p)
        card:SetSize(COLW, ROWH - 8); card:SetPoint("TOPLEFT", x, y)
        kit:Flow(card, "TOPLEFT", x, y, COLW)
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
    kit:OnRefresh(function()
        local names = {}
        for other in pairs(ns.overlapOthers or {}) do names[#names + 1] = other end
        table.sort(names)
        warn:SetText(#names > 0 and ("Running " .. table.concat(names, ", ") .. ": the modules marked in orange do the same job, switch one of the two off.") or "")
    end)

    -- ---------------------------------------------------------------- 2. layout
    local l = pages.layout
    local Y = function(i) return kit:Y(i) end
    kit:SwitchRow(l, "Put everything on the Free UI layout", LX, 0, COLW,
        function() return Choice("layoutWanted", true) end, function(v) SetChoice("layoutWanted", v); kit:Refresh() end)
    kit:Hint(l, "Every Free module on a \"Free UI\" profile (your profiles stay), the game's buffs, quests, meters and messages in their places.", LX, Y(2) + 14, COLW)
    local function screenItems()
        local out = { { key = "auto", label = "As the game gives it" } }
        for _, s in ipairs(SCREENS) do out[#out + 1] = { key = s[1] .. "x" .. s[2], label = s[1] .. " x " .. s[2] } end
        return out
    end
    kit:Dropdown(l, "Screen", RX, 0, COLW, screenItems,
        function() local s = db and db.screen; return s and (s[1] .. "x" .. s[2]) or "auto" end,
        function(v)
            if not db then return end
            if v == "auto" then db.screen = nil else local w, h = v:match("(%d+)x(%d+)"); db.screen = { tonumber(w), tonumber(h) } end
            kit:Refresh()
        end)
    kit:Segmented(l, { { "tabs", "Chat: one window, tabs" }, { "side", "Chat: windows side by side" } }, RX, Y(2) - 4, COLW,
        function() return Choice("layoutChat", "tabs") end, function(v) SetChoice("layoutChat", v); kit:Refresh() end)
    kit:Segmented(l, { { "game", "Meters: the game's" }, { "details", "Meters: Details!" } }, RX, Y(3) - 4, COLW,
        function() return Choice("meters", Loaded("Details") and "details" or "game") end, function(v) SetChoice("meters", v); kit:Refresh() end)
    local packRow = kit:SwitchRow(l, "Add the aura pack of your class", LX, Y(4) - 4, COLW,
        function() return WantPack() end, function(v) SetChoice("installPack", v); kit:Refresh() end)
    local packHint = kit:Hint(l, "", RX, Y(4) - 8, COLW)
    kit:OnRefresh(function()
        local pack = PackToInstall()
        if packRow and packRow.SetAlpha then packRow:SetAlpha(pack and 1 or 0.4) end
        local api = FreeAurasAPI
        local _, class = UnitClass("player")
        local have, installed
        if api and api.ClassPack then have, installed = api.ClassPack(class) end
        packHint:SetText(pack and ("Free Auras · " .. pack.title .. ": after the reload, click Import in ForeverAuras.")
            or (installed and ("Free Auras · " .. have.title .. " is already installed: the layout keeps its place."))
            or "Needs Free Auras and ForeverAuras.")
    end)
    kit:Segmented(l, { { 1, "Size 100%" }, { 1.1, "Size 110%" }, { 1.2, "Size 120%" } }, LX, Y(5) - 4, COLW,
        PickedSize, function(v) if db then db.size = v end; kit:Refresh() end)
    kit:Hint(l, "100% = sharpest. Bigger sizes need a screen higher than 1080p. /freeui scale off = the game's own scale.", RX, Y(5) - 8, COLW)
    local preview = BuildPreview(l, LX, Y(6) - 8, kit.W - 2 * PAD, 494 - 150 - 40 - 40 - 40)
    kit:OnRefresh(function() if preview:IsVisible() then preview.Draw() end end)
    preview:SetScript("OnShow", function() preview.Draw() end)

    -- ---------------------------------------------------------------- 3. game settings
    local g = pages.game
    local gHint = kit:Hint(g, "The game's own settings most players change. Ticked = will be set; grey = already as recommended. The old values are kept: Free Hub's wizard can put them back.", LX, 0, kit.W - 2 * PAD)
    kit:Flow(gHint, "TOPLEFT", LX, 0, kit.W - 2 * PAD)
    local rows = {}
    local RH = 22
    local function Row(parent, i)
        local r = rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, parent); r:SetSize(COLW, RH)
        r.sw = kit:Switch(r, function() return r.data and r.data.pick end, function(v) if r.data then r.data.pick = v end end)
        r.sw:SetPoint("LEFT", 0, 0)
        r.label = kit:Text(r, 12, C.text); r.label:SetPoint("LEFT", r.sw, "RIGHT", 8, 0); r.label:SetPoint("RIGHT", r, "RIGHT", -120, 0)
        r.label:SetJustifyH("LEFT"); r.label:SetWordWrap(false)
        r.val = kit:Text(r, 11, C.muted); r.val:SetPoint("RIGHT", 0, 0)
        rows[i] = r
        return r
    end
    local caps = {}
    local none = kit:Text(g, 12, C.muted); none:SetPoint("TOPLEFT", LX, -40)
    local function FillSettings()
        for _, r in ipairs(rows) do r:Hide() end
        for _, c in ipairs(caps) do c:Hide() end
        if not settings then none:SetText("Needs Free Hub 1.7 or later."); return end
        none:SetText("")
        -- Game + Chat on the left, Nameplates on the right
        local cols = { { settings[1], settings[3] }, { settings[2] } }
        local n, nc = 0, 0
        for ci, groups in ipairs(cols) do
            local x, y = ci == 1 and LX or RX, -40
            for _, grp in ipairs(groups) do
                nc = nc + 1
                local cap = caps[nc] or kit:Text(g, 11, C.accent); caps[nc] = cap
                cap:ClearAllPoints(); cap:SetPoint("TOPLEFT", x, y); cap:SetText(grp[1]:upper()); cap:Show()
                y = y - 18
                for _, d in ipairs(grp[2]) do
                    n = n + 1
                    local r = Row(g, n)
                    r.data = d
                    r:ClearAllPoints(); r:SetPoint("TOPLEFT", x, y); r:Show()
                    r.label:SetText(d.label); r.label:SetTextColor(unpack(d.same and C.muted or C.text))
                    r.val:SetText(d.same and "already set" or (tostring(d.cur) .. " > " .. tostring(d.rec)))
                    r.sw:SetShown(not d.same)
                    y = y - RH
                end
                y = y - 10
            end
        end
        kit:Refresh()
    end
    g:SetScript("OnShow", FillSettings)

    -- ---------------------------------------------------------------- 4. game popups (Hide.lua)
    -- one switch and one line of explanation per option; each switch applies at once (no reload needed)
    local pp = pages.popups
    local ph = kit:Hint(pp, "The game's own pop-ups you may not want on screen. Each switch takes effect at once and only hides the frame: it comes back when the switch is off. Off by default.", LX, 0, kit.W - 2 * PAD)
    kit:Flow(ph, "TOPLEFT", LX, 0, kit.W - 2 * PAD)
    for i, o in ipairs(ns.HIDE_OPTIONS) do
        local y = -48 - (i - 1) * 54
        kit:SwitchRow(pp, o.label, LX, y, COLW, function() return ns.IsHidden(o.key) end,
            function(v) ns.SetHidden(o.key, v); kit:Refresh() end)
        kit:Hint(pp, o.what, LX, y - 20, COLW)
    end

    -- ---------------------------------------------------------------- footer
    local allChars = false
    local allOn = kit:Button(footer, "All on", 80, false, function() for _, m in ipairs(ns.MODULES) do want[m.id] = true end; kit:Refresh() end)
    allOn:SetPoint("LEFT", PAD, 0)
    local allOff = kit:Button(footer, "All off", 80, false, function() for _, m in ipairs(ns.MODULES) do want[m.id] = false end; kit:Refresh() end)
    allOff:SetPoint("LEFT", allOn, "RIGHT", 8, 0)
    -- "All my characters" switch removed: changes are for this character only (Thibault, 03/12: never all characters)
    local acl = kit:Text(footer, 11, C.muted); acl:SetPoint("LEFT", allOff, "RIGHT", 24, 0); acl:SetText("Same switches as the Free Hub list · this character only")
    local acs = acl
    local apply = kit:Button(footer, "Apply and reload", 160, true, function() end)
    apply:SetPoint("RIGHT", -PAD, 0)
    local nextB = kit:Button(footer, "Next", 90, false, function()
        for i, s in ipairs(STEPS) do if s[1] == kit.activeTab and STEPS[i + 1] then Go(STEPS[i + 1][1]); return end end
    end)
    nextB:SetPoint("RIGHT", apply, "LEFT", -8, 0)
    local back = kit:Button(footer, "Back", 90, false, function()
        for i, s in ipairs(STEPS) do if s[1] == kit.activeTab and STEPS[i - 1] then Go(STEPS[i - 1][1]); return end end
    end)
    back:SetPoint("RIGHT", nextB, "LEFT", -8, 0)
    kit:OnRefresh(function()
        local t = kit.activeTab
        allOn:SetShown(t == "modules"); allOff:SetShown(t == "modules"); acl:SetShown(t == "modules"); acs:SetShown(t == "modules")
        nextB:SetShown(t ~= STEPS[#STEPS][1]); back:SetShown(t ~= "modules")
    end)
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
    -- for _, m in ipairs(ns.MODULES) do want[m.id] = State(m.id).enabled end   -- the wanted states are Free Hub's now
    settings = Settings()
end

function ns.Open(step)
    Prime()
    if FreeHub and FreeHub.Open and FreeHub.IsRegistered and FreeHub:IsRegistered("FreeUI") then FreeHub:Open("FreeUI")
    else DoBuild(); kit.frame:Show() end
    if step then kit.activeTab = step end
    kit:Refresh()
end

-- 0.1.2: Free Hub's "Setup wizard" button and /free setup open this window when Free UI is here, so both do the
-- same thing (they set different things before: Free Hub's wizard had no layout)
FreeUIAPI = FreeUIAPI or {}
FreeUIAPI.Open = function(step) ns.Open(step) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        -- per character: each new character gets the window once
        FreeUICharDB = type(FreeUICharDB) == "table" and FreeUICharDB or {}
        db = FreeUICharDB
        db.openSetup, db.wizardOffered = nil, nil      -- 0.1: Free Hub's wizard came after this window
    elseif event == "PLAYER_LOGIN" then
        Prime()
        -- after Apply: say what took
        if db and db.applied then
            local bad = {}
            for _, id in ipairs(db.applied.disable or {}) do if Loaded(id) then bad[#bad + 1] = id end end
            for _, id in ipairs(db.applied.enable or {}) do if not Loaded(id) then bad[#bad + 1] = id end end
            if #bad > 0 and not (FreeHub and FreeHub.ApplyAddOnChanges) then   -- Free Hub says it otherwise
                Print("the game did not take these changes: " .. table.concat(bad, ", ") .. ". Use the game's AddOns list for these. Details: /freeui debug.")
                db.seen = nil
            else
                db.seen = true
                if db.applied.forAll then Print("the game would not take a change for this character alone: it was made for all your characters.") end
                if (#(db.applied.disable or {}) + #(db.applied.enable or {})) > 0 then Print("modules updated.") end
            end
            db.applied = nil
        end
        if db and db.packPending then
            db.packPending = nil
            if C_Timer then C_Timer.After(5, InstallPack) end
        end
        if db and not db.seen and C_Timer then
            C_Timer.After(3, function() if not InCombatLockdown() then ns.Open() end end)
        end
    end
end)

SLASH_FREEUI1 = "/freeui"
SLASH_FREEUI2 = "/fui"
SlashCmdList.FREEUI = function(msg)
    msg = (msg or ""):lower()
    if msg:match("^%s*debug") then
        for _, l in ipairs((db and db.debug) or { "no Apply recorded yet" }) do Print(l) end
        return
    end
    -- /freeui scale 100 | 110 | 120 | off: at once, without laying everything out again
    local size = msg:match("^%s*scale%s*(%S*)")
    if size then
        local n = tonumber((size:gsub("%%", "")))
        local known
        local sw, sh = ns.ScreenPixels()
        for _, s in ipairs(ns.SIZES) do if n and math.abs(s * 100 - n) < 0.5 then known = s end end
        if size == "" then Print(string.format("scale %.4f, size %s. /freeui scale 100, 110, 120 or off.", UIParent:GetScale(), ns.CurrentSize() and (ns.CurrentSize() * 100 .. "%") or "off (the game's)"))
        elseif InCombatLockdown() then Print("after this fight.")
        elseif known and not ns.SizeFits(sw or 0, sh or 0, known) then Print("this screen is too small for that size: frames would overlap.")
        elseif size == "off" or known then
            ns.SetSize(known or "off")
            if db then db.size = known end
            Print((known and ("size " .. known * 100 .. "%.") or "the game's own scale is back.") .. " Type /reload to finish.")
        else Print("/freeui scale 100, 110, 120 or off.") end
        return
    end
    if msg:match("^%s*layout") then ns.Open("layout") return end
    if msg:match("^%s*menu") then if ns.GameMenuToggle then ns.GameMenuToggle() end return end
    ns.Open()
end
