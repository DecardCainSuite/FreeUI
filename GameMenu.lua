-- Free UI - the game menu (Escape), 0.2.0: graphite + ember look, and a "Free UI" button (opens Free Hub, or the
-- Free UI window without it), as ElvUI does for its own options. Our own code: the game's buttons are only restyled
-- (textures hidden, a flat background added) and moved down to make room; their own clicks are left untouched.
-- Nothing is written into the game's tables: what we add to a button is kept in tables of our own.
-- /freeui menu = look and button on / off (FreeUICharDB.gameMenu = false).

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local GM = _G.GameMenuFrame
if not GM then return end

local function On() return not (FreeUICharDB and FreeUICharDB.gameMenu == false) end

local skinned = setmetatable({}, { __mode = "k" })   -- button -> { bg, hl }
local hidden = setmetatable({}, { __mode = "k" })    -- texture -> true (alpha 0)
local back                                           -- our background frame

local function HideTex(region)
    if region and region.GetObjectType and region:GetObjectType() == "Texture" and not hidden[region] then
        hidden[region] = true
        region:SetAlpha(0)
    end
end

local function Grad(t, top, bottom)
    if t.SetGradient and CreateColor then
        pcall(t.SetGradient, t, "VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1), CreateColor(top[1], top[2], top[3], top[4] or 1))
    else t:SetColorTexture(top[1], top[2], top[3], top[4] or 1) end
end
-- 05/12: less flat (Thibault): a light top-to-bottom gradient, a 1 px highlight on the top edge, a black outline,
-- and an ember outline under the mouse
local B_TOP, B_BOT = { 0.19, 0.198, 0.222, 1 }, { 0.12, 0.126, 0.142, 1 }
local H_TOP, H_BOT = { 0.25, 0.235, 0.225, 1 }, { 0.16, 0.15, 0.145, 1 }
local function SkinButton(b)
    if skinned[b] or not b.GetRegions then return end
    for _, r in ipairs({ b:GetRegions() }) do HideTex(r) end
    for _, k in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
        if b[k] then HideTex(b[k](b)) end
    end
    local edge = b:CreateTexture(nil, "BACKGROUND", nil, -8)
    edge:SetAllPoints(); edge:SetColorTexture(0, 0, 0, 1)
    local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
    bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1); bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    Grad(bg, B_TOP, B_BOT)
    local hi = b:CreateTexture(nil, "BACKGROUND", nil, -6)
    hi:SetPoint("TOPLEFT", 1, -1); hi:SetPoint("TOPRIGHT", -1, -1); hi:SetHeight(1); hi:SetColorTexture(1, 1, 1, 0.07)
    skinned[b] = { bg = bg, edge = edge }
    b:HookScript("OnEnter", function(self)
        local s = skinned[self]; if not (s and On()) then return end
        Grad(s.bg, H_TOP, H_BOT); s.edge:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.9)
    end)
    b:HookScript("OnLeave", function(self)
        local s = skinned[self]; if not s then return end
        Grad(s.bg, B_TOP, B_BOT); s.edge:SetColorTexture(0, 0, 0, 1)
    end)
end

local function Buttons()
    local out = {}
    if GM.buttonPool and GM.buttonPool.EnumerateActive then
        for b in GM.buttonPool:EnumerateActive() do out[#out + 1] = b end
    else
        for _, c in ipairs({ GM:GetChildren() }) do
            if c.GetObjectType and c:GetObjectType() == "Button" and c:IsShown() then out[#out + 1] = c end
        end
    end
    return out
end

local function SkinFrame()
    if not back then
        back = CreateFrame("Frame", nil, GM)
        back:SetAllPoints(); back:SetFrameLevel(math.max(0, GM:GetFrameLevel() - 1))
        local bg = back:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = back:CreateTexture(nil, "BORDER"); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(2)
        top:SetColorTexture(unpack(C.accent))
        local line = back:CreateTexture(nil, "BACKGROUND", nil, -1)
        line:SetPoint("TOPLEFT", -1, 1); line:SetPoint("BOTTOMRIGHT", 1, -1); line:SetColorTexture(0, 0, 0, 1)
        -- 05/12: a soft shadow around (as the suite's windows), a 1 px light inner edge and a slight gradient
        local sh = back:CreateTexture(nil, "BACKGROUND", nil, -8)
        sh:SetTexture("Interface\\AddOns\\FreeUI\\Media\\shadow")
        sh:SetPoint("TOPLEFT", -30, 30); sh:SetPoint("BOTTOMRIGHT", 30, -30); sh:SetVertexColor(0, 0, 0, 0.8)
        bg:SetTexture("Interface\\Buttons\\WHITE8x8"); Grad(bg, { 0.095, 0.1, 0.114, 0.98 }, { 0.06, 0.063, 0.072, 0.98 })
        for _, side in ipairs({ { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
            local e = back:CreateTexture(nil, "BORDER")
            e:SetPoint(side[1]); e:SetPoint(side[2])
            if side[3] then e:SetWidth(1) else e:SetHeight(1) end
            e:SetColorTexture(1, 1, 1, 0.06)
        end
    end
    back:SetShown(On())
    if not On() then return end
    for _, r in ipairs({ GM:GetRegions() }) do HideTex(r) end
    if GM.Border then GM.Border:SetAlpha(0) end
    local h = GM.Header
    if h then
        for _, r in ipairs({ h:GetRegions() }) do HideTex(r) end
        if h.Text then h.Text:SetTextColor(unpack(C.accent)) end
    end
    for _, b in ipairs(Buttons()) do SkinButton(b) end
end

-- ------------------------------------------------------------ the Free UI button
local free
local function Open()
    if InCombatLockdown() then ns.Print("the Free windows open after this fight.") return end
    if HideUIPanel then HideUIPanel(GM) end
    if FreeHub and FreeHub.Toggle then FreeHub:Toggle()
    elseif FreeUIAPI and FreeUIAPI.Open then FreeUIAPI.Open() end
end

local function MakeButton(model)
    local ok, b = pcall(CreateFrame, "Button", "FreeUI_GameMenuButton", GM, "MainMenuFrameButtonTemplate")
    if not ok or not b then b = CreateFrame("Button", "FreeUI_GameMenuButton", GM, "UIPanelButtonTemplate") end
    b:SetScript("OnClick", Open)
    b:SetText("|cffff8a3dFree UI|r")
    free = b
    return b
end

-- pure: the label of the button after which ours goes (the first found), and which ones move down with it
ns.MENU_AFTER = { "MACROS", "ADDONS", "KEY_BINDINGS", "GAMEMENU_OPTIONS", "SETTINGS" }
ns.MENU_BELOW = { "LOGOUT", "LOG_OUT", "EXIT_GAME", "RETURN_TO_GAME", "GAMEMENU_RETURN" }

local function Position()
    if not On() then if free then free:Hide() end; return end
    local list = Buttons()
    local model = list[1]
    if not model then return end
    if not free then MakeButton(model) end
    free:SetSize(model:GetWidth(), model:GetHeight())
    -- after which button
    local byText, after = {}, nil
    for _, b in ipairs(list) do local t = b:GetText(); if t then byText[t] = b end end
    for _, key in ipairs(ns.MENU_AFTER) do
        local label = _G[key]
        if label and byText[label] then after = byText[label]; break end
    end
    after = after or list[#list - 1] or model
    local gap = model:GetHeight() + 4
    -- the buttons under ours (logout, exit, return) move down; the frame grows
    local afterTop = after:GetTop() or 0
    for _, b in ipairs(list) do
        if b ~= free and (b:GetTop() or 0) < afterTop - 1 then
            local p, rel, rp, x, y = b:GetPoint(1)
            if p then b:SetPoint(p, rel, rp, x, (y or 0) - gap) end
        end
    end
    GM:SetHeight(GM:GetHeight() + gap)
    free:ClearAllPoints(); free:SetPoint("TOP", after, "BOTTOM", 0, -4)
    free:Show()
    SkinButton(free)
end

local function Refresh()
    if InCombatLockdown() then return end
    pcall(SkinFrame)
end

if GM.InitButtons then hooksecurefunc(GM, "InitButtons", function() pcall(SkinFrame) end) end
if GM.Layout then hooksecurefunc(GM, "Layout", function() pcall(Position) end)
else   -- no Layout on this client: the buttons do not move by themselves, so ours is placed once
    local placed = false
    GM:HookScript("OnShow", function() if not placed then placed = true; pcall(Position) end end)
end
GM:HookScript("OnShow", function() pcall(SkinFrame); if free then free:SetEnabled(not InCombatLockdown()) end end)

function ns.GameMenuToggle()
    FreeUICharDB = FreeUICharDB or {}
    FreeUICharDB.gameMenu = not On() and true or false
    ns.Print("game menu look and button " .. (On() and "on." or "off (back to the game's look after /reload)."))
    Refresh()
end
