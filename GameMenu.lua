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

local function SkinButton(b)
    if skinned[b] or not b.GetRegions then return end
    for _, r in ipairs({ b:GetRegions() }) do HideTex(r) end
    for _, k in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
        if b[k] then HideTex(b[k](b)) end
    end
    local bg = b:CreateTexture(nil, "BACKGROUND", nil, -7)
    bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1); bg:SetColorTexture(unpack(C.control))
    local edge = b:CreateTexture(nil, "BACKGROUND", nil, -8)
    edge:SetAllPoints(); edge:SetColorTexture(0, 0, 0, 1)
    skinned[b] = { bg = bg }
    b:HookScript("OnEnter", function(self) local s = skinned[self]; if s and On() then s.bg:SetColorTexture(unpack(C.hover)) end end)
    b:HookScript("OnLeave", function(self) local s = skinned[self]; if s then s.bg:SetColorTexture(unpack(C.control)) end end)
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
        local shadow = back:CreateTexture(nil, "BACKGROUND", nil, -1)
        shadow:SetPoint("TOPLEFT", -1, 1); shadow:SetPoint("BOTTOMRIGHT", 1, -1); shadow:SetColorTexture(0, 0, 0, 1)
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
