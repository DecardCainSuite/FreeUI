-- Free UI - the reference layout, computed for the player's screen (lot 2 of plan-disposition-free-ui).
--
-- Pixel perfect is required (Thibault, 03/12): uiScale = 768 / screen height, so 1 interface unit = 1 pixel and
-- the interface is W x H units (the screen in pixels). Sizes therefore never change (they are the looks' own sizes,
-- in pixels); only places do:
--   * elements of the centre keep their offset from the bottom (or top) centre of the screen;
--   * corner elements are anchored to the screen's edges ("coins aux bords", his choice for wide screens);
--   * a row of the bottom-left corner (chat, extra windows, side bar, meters) is laid out left to right;
--   * then a resolver moves lower-priority elements the shortest way until nothing overlaps that should not.
-- Source: Decard Exe (ElvUI + reference UI "FreeUI Main 4.27", built from his WTF on 02/12), with his changes:
-- minimap on the whole left column, quests on the right, damage / heal / threat meters in the bottom-left corner,
-- no game XP bar, micro menu or bag bar (Free Data Bars), bags and session loot in the bottom-right corner.
-- Pure Lua (no game call): tested outside the game, the same code runs in it.

local ADDON, ns = ...

-- point = anchor of the element AND of the screen; x, y = offset (pixels). w, h = size in pixels.
-- after = laid out right of that element (bottom-left row); when = only with that option (chat = "tabs" | "side")
ns.LAYOUT = {
    -- top left: minimap column, stance bar beside it, LFG eye under it
    -- the minimap column ends above the raid frames (shorter on short screens)
    { key = "FMM:minimap", label = "Minimap", point = "TOPLEFT", x = 4, y = -4, w = 273,
      h = function(W, H, o) return math.min(603, H - 4 - ((o.row == "narrow") and 637 or 544) - 8) end },
    { key = "AB:stance", label = "Stances", point = "TOPLEFT", x = 285, y = -4, w = 309, h = 30 },
    { key = "QT:lfg", label = "LFG", point = "TOPLEFT", x = 285, y = -38, w = 32, h = 32 },
    -- top: XP / reputation
    { key = "DB:xp", label = "XP", point = "TOP", x = 0, y = -4, w = 580, h = 16 },
    -- right: quests, boss frames left of them
    -- quests end above the unit frames' band (shorter on short screens); boss frames beside them
    { key = "QT:tracker", label = "Quests", point = "TOPRIGHT", x = -4, y = -40, w = 280,
      h = function(W, H) return math.min(620, H - 40 - 570) end },
    { key = "UF:boss", label = "Boss", point = "TOPRIGHT", x = -292, y = -40, w = 220, h = 313 },
    -- bottom left: chat, extra windows (side by side), vertical bar, meters column
    { key = "CHAT:main", label = "Chat", point = "BOTTOMLEFT", x = 4, y = 4, w = 544, h = 231 },
    { key = "CHAT:guild", label = "Guild", point = "BOTTOMLEFT", after = "CHAT:main", y = 4, w = 420, h = 231, when = { chat = "side" } },
    { key = "CHAT:whisper", label = "Whispers", point = "BOTTOMLEFT", after = "CHAT:guild", y = 4, w = 420, h = 231, when = { chat = "side" } },
    { key = "AB:bar5", label = "Bar 5", point = "BOTTOMLEFT", after = "LASTCHAT", y = 4, w = 28, h = 231 },
    -- wide screens: meters in a column right of the chat, raid above the chat
    { key = "MT:damage", label = "Damage", point = "BOTTOMLEFT", after = "AB:bar5", y = 160, w = 230, h = 75, when = { row = "wide" } },
    { key = "MT:heal", label = "Healing", point = "BOTTOMLEFT", after = "AB:bar5", y = 82, w = 230, h = 75, when = { row = "wide" } },
    { key = "FT:meter", label = "Threat", point = "BOTTOMLEFT", after = "AB:bar5", y = 4, w = 230, h = 75, when = { row = "wide" } },
    { key = "UF:raid", label = "Raid 1-20", point = "BOTTOMLEFT", x = 4, y = 239, w = 544, h = 203, group = "group", when = { row = "wide" } },
    { key = "UF:raid2", label = "Raid 21-40", point = "BOTTOMLEFT", x = 4, y = 239, w = 544, h = 305, group = "group", when = { row = "wide" } },
    -- narrow screens (no room between the chat and the bars): meters in a row on top of the chat, raid above them
    { key = "MT:damage", label = "Damage", point = "BOTTOMLEFT", x = 4, y = 239, w = 178, h = 75, when = { row = "narrow" } },
    { key = "MT:heal", label = "Healing", point = "BOTTOMLEFT", x = 187, y = 239, w = 178, h = 75, when = { row = "narrow" } },
    { key = "FT:meter", label = "Threat", point = "BOTTOMLEFT", x = 370, y = 239, w = 178, h = 75, when = { row = "narrow" } },
    -- (narrower raid cells there: 4 groups in 480 px, so it stays left of the player frame)
    { key = "UF:raid", label = "Raid 1-20", point = "BOTTOMLEFT", x = 4, y = 318, w = 480, h = 203, group = "group", when = { row = "narrow" } },
    { key = "UF:raid2", label = "Raid 21-40", point = "BOTTOMLEFT", x = 4, y = 318, w = 480, h = 305, group = "group", when = { row = "narrow" } },
    -- bottom right: session loot window, bags and tooltips open above it
    { key = "CHAT:gains", label = "Loot", point = "BOTTOMRIGHT", x = -4, y = 4, w = 400, h = 180 },
    { key = "BG:bags", label = "Bags (when open)", point = "BOTTOMRIGHT", x = -4, y = 190, w = 520, h = 330, free = true },
    { key = "TT:anchor", label = "Tooltip", point = "BOTTOMRIGHT", x = -4, y = 190, w = 250, h = 100, free = true },
    -- centre (offsets from the bottom centre): FreeUI
    { key = "AB:bar1", label = "Bar 1", point = "BOTTOM", x = 0, y = 115, w = 359, h = 29 },
    { key = "AB:bar6", label = "Bar 6", point = "BOTTOM", x = 0, y = 85, w = 359, h = 29 },
    { key = "AB:bar4", label = "Bar 4", point = "BOTTOM", x = 0, y = 55, w = 359, h = 29 },
    { key = "AB:bar3", label = "Bar 3", point = "BOTTOM", x = -226, y = 19, w = 89, h = 119 },
    { key = "AB:bar2", label = "Bar 2", point = "BOTTOM", x = 226, y = 19, w = 89, h = 119 },
    { key = "AB:pet", label = "Pet bar", point = "BOTTOM", x = 0, y = 146, w = 349, h = 30 },
    { key = "DB:dt", label = "Data bar", point = "BOTTOM", x = 0, y = 1, w = 359, h = 20 },
    { key = "UF:player", label = "Player", point = "BOTTOM", x = -321, y = 480, w = 280, h = 54 },
    { key = "UF:target", label = "Target", point = "BOTTOM", x = 320, y = 480, w = 280, h = 54 },
    { key = "UF:targettarget", label = "ToT", point = "BOTTOM", x = 391, y = 425, w = 140, h = 28 },
    { key = "UF:focus", label = "Focus", point = "BOTTOM", x = 611, y = 460, w = 200, h = 40 },
    { key = "UF:pet", label = "Pet", point = "BOTTOM", x = -344, y = 418, w = 140, h = 28 },
    { key = "UF:party", label = "Party", point = "BOTTOM", x = -725, y = 480, w = 220, h = 319, group = "group", when = { row = "wide" } },
    { key = "UF:party", label = "Party", point = "BOTTOMLEFT", x = 4, y = 318, w = 220, h = 319, group = "group", when = { row = "narrow" } },
    { key = "UF:castbar", label = "Cast bar", point = "BOTTOM", x = 0, y = 378, w = 297, h = 26 },
    { key = "UF:targetcast", label = "Target cast", point = "BOTTOM", x = 320, y = 455, w = 280, h = 18 },
    { key = "AU:buffs", label = "Buffs", point = "BOTTOM", x = -367, y = 548, w = 496, h = 124, when = { row = "wide" } },
    { key = "AU:debuffs", label = "Debuffs", point = "BOTTOM", x = -367, y = 448, w = 496, h = 31, when = { row = "wide" } },
    -- narrow screens: the player's auras go right above the player frame, so the raid fits above the meters
    { key = "AU:buffs", label = "Buffs", point = "BOTTOM", x = -200, y = 575, w = 496, h = 124, when = { row = "narrow" } },
    { key = "AU:debuffs", label = "Debuffs", point = "BOTTOM", x = -200, y = 540, w = 496, h = 31, when = { row = "narrow" } },
    { key = "AB:zone", label = "Zone button", point = "BOTTOM", x = 0, y = 333, w = 52, h = 52, free = true },   -- only in some zones, over the swing bars as in ElvUI
    { key = "FS:MH", label = "Swing MH", point = "BOTTOM", x = 0, y = 341, w = 361, h = 14 },
    { key = "FS:OH", label = "Swing OH", point = "BOTTOM", x = 0, y = 326, w = 361, h = 14 },
    { key = "FS:RG", label = "Swing RG", point = "BOTTOM", x = 0, y = 413, w = 297, h = 14 },
}

-- who keeps its place when two collide (first never moves)
ns.LAYOUT_PRIORITY = { "CHAT:main", "FMM:minimap", "AB:bar1", "AB:bar6", "AB:bar4", "AB:bar3", "AB:bar2", "DB:dt", "AB:pet",
    "DB:xp", "UF:player", "UF:target", "UF:castbar", "UF:targetcast", "UF:pet", "UF:targettarget", "UF:focus", "FS:MH", "FS:OH",
    "FS:RG", "AU:buffs", "AU:debuffs", "AB:zone", "QT:tracker", "CHAT:gains", "AB:bar5", "MT:damage", "MT:heal", "FT:meter",
    "UF:party", "UF:raid", "UF:raid2", "UF:boss", "AB:stance", "QT:lfg", "CHAT:guild", "CHAT:whisper" }

local GAP = -1

local function Want(e, opts)
    if not e.when then return true end
    for k, v in pairs(e.when) do if opts[k] ~= v then return false end end
    return true
end

-- pure: which bottom-left arrangement fits. Room = from the left edge to the left of the centre bars (bar 3).
-- Returns row ("wide" | "narrow") and the chat style that fits ("side" falls back to "tabs" when too wide).
local BARS_HALF = 226 + 45 + 8           -- half the width of the centre bars, bar 3 included, and a margin
local CHAT_W, SIDE_W, BAR5_W, METER_W = 544, 420, 28, 230
function ns.LayoutFit(W, chat)
    local room = W / 2 - BARS_HALF
    local base = 4 + CHAT_W + 4 + BAR5_W + 4
    local side = 2 * (SIDE_W + 4)
    if chat == "side" and base + side + METER_W <= room then return "wide", "side" end
    if chat == "side" and base + side <= room then return "narrow", "side" end
    if base + METER_W <= room then return "wide", "tabs" end
    return "narrow", "tabs"
end

-- centre-origin rectangle { cx, cy, w, h } from a point and offset
local function Rect(point, x, y, w, h, W, H)
    local ax = point:find("LEFT") and -W / 2 or (point:find("RIGHT") and W / 2 or 0)
    local ay = point:find("BOTTOM") and -H / 2 or (point:find("TOP") and H / 2 or 0)
    local fx, fy = ax + x, ay + y                      -- where the element's own point sits
    local cx = point:find("LEFT") and fx + w / 2 or (point:find("RIGHT") and fx - w / 2 or fx)
    local cy = point:find("BOTTOM") and fy + h / 2 or (point:find("TOP") and fy - h / 2 or fy)
    return { cx, cy, w, h }
end
ns.LayoutRect = Rect
-- back from a rectangle to the element's own point and offset
local function Offset(point, r, W, H)
    local ax = point:find("LEFT") and -W / 2 or (point:find("RIGHT") and W / 2 or 0)
    local ay = point:find("BOTTOM") and -H / 2 or (point:find("TOP") and H / 2 or 0)
    local fx = point:find("LEFT") and r[1] - r[3] / 2 or (point:find("RIGHT") and r[1] + r[3] / 2 or r[1])
    local fy = point:find("BOTTOM") and r[2] - r[4] / 2 or (point:find("TOP") and r[2] + r[4] / 2 or r[2])
    return math.floor(fx - ax + 0.5), math.floor(fy - ay + 0.5)
end

local function Hits(a, b, gap)
    return math.abs(a[1] - b[1]) * 2 < a[3] + b[3] + 2 * gap and math.abs(a[2] - b[2]) * 2 < a[4] + b[4] + 2 * gap
end

-- pure: positions for a W x H screen (pixels). opts.chat = "tabs" | "side".
-- returns { [key] = { point, x, y, rect, moved } }, list of overlaps left
function ns.ComputeLayout(W, H, opts)
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.row, o.chat = ns.LayoutFit(W, o.chat or "tabs")
    opts = o
    local els, byKey = {}, {}
    for _, e in ipairs(ns.LAYOUT) do
        if Want(e, opts) then
            local c = {}
            for k, v in pairs(e) do c[k] = v end
            if type(c.h) == "function" then c.h = c.h(W, H, opts) end
            els[#els + 1] = c; byKey[c.key] = c
        end
    end
    local rects = {}
    -- the bottom-left row, left to right
    local lastChat = byKey["CHAT:whisper"] and "CHAT:whisper" or "CHAT:main"
    for _, e in ipairs(els) do
        local x = e.x
        if e.after then
            local prev = e.after == "LASTCHAT" and lastChat or e.after
            local r = rects[prev]
            x = r and (r[1] + r[3] / 2 + W / 2 + 4) or 4
        end
        rects[e.key] = Rect(e.point, x, e.y, e.w, e.h, W, H)
    end
    -- resolver
    local prio = {}
    for i, k in ipairs(ns.LAYOUT_PRIORITY) do prio[k] = i end
    table.sort(els, function(a, b) return (prio[a.key] or 999) < (prio[b.key] or 999) end)
    local placed, moved = {}, {}
    local function mayOverlap(a, b)
        if byKey[a].free or byKey[b].free then return true end
        return byKey[a].group ~= nil and byKey[a].group == byKey[b].group
    end
    local function free(k, r)
        if r[1] - r[3] / 2 < -W / 2 - 0.5 or r[1] + r[3] / 2 > W / 2 + 0.5 then return false end
        if r[2] - r[4] / 2 < -H / 2 - 0.5 or r[2] + r[4] / 2 > H / 2 + 0.5 then return false end
        for _, o in ipairs(placed) do
            if not mayOverlap(k, o) and Hits(r, rects[o], GAP) then return false end
        end
        return true
    end
    for _, e in ipairs(els) do
        local k, r = e.key, rects[e.key]
        if not e.free and not free(k, r) then
            local best
            for d = 2, H, 2 do
                local ring = {}
                for a = 0, d, 2 do
                    for _, v in ipairs({ { a, d }, { a, -d }, { -a, d }, { -a, -d }, { d, a }, { -d, a }, { d, -a }, { -d, -a } }) do
                        ring[#ring + 1] = v
                    end
                end
                table.sort(ring, function(p, q)
                    local dp, dq = p[1] * p[1] + p[2] * p[2], q[1] * q[1] + q[2] * q[2]
                    if dp ~= dq then return dp < dq end
                    return math.abs(p[1]) < math.abs(q[1])   -- vertical moves first
                end)
                for _, v in ipairs(ring) do
                    local c = { r[1] + v[1], r[2] + v[2], r[3], r[4] }
                    if free(k, c) then best = c; moved[k] = { v[1], v[2] }; break end
                end
                if best then break end
            end
            if best then rects[k] = best end
        end
        if not e.free then placed[#placed + 1] = k end
    end
    local out, left = {}, {}
    for _, e in ipairs(els) do
        local x, y = Offset(e.point, rects[e.key], W, H)
        out[e.key] = { point = e.point, x = x, y = y, rect = rects[e.key], moved = moved[e.key], label = e.label }
    end
    for i = 1, #placed do
        for j = i + 1, #placed do
            local a, b = placed[i], placed[j]
            if not mayOverlap(a, b) and Hits(rects[a], rects[b], GAP) then left[#left + 1] = a .. " / " .. b end
        end
    end
    return out, left, opts
end

-- the screen in pixels, as Free Hub's wizard finds it (several sources on Forever); nil when unknown
function ns.ScreenPixels()
    if FreeHubSetup and FreeHubSetup.ScreenSize then
        local ok, w, h = pcall(FreeHubSetup.ScreenSize)
        if ok and w and h then return w, h end
    end
    if GetPhysicalScreenSize then
        local w, h = GetPhysicalScreenSize()
        if w and h and w > 0 then return w, h end
    end
end
