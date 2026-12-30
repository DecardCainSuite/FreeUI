-- Free UI - the reference layout, computed for the player's screen (lot 2 of plan-disposition-free-ui).
--
-- Pixel perfect is required (Thibault, 03/12): uiScale = 768 / screen height, so 1 interface unit = 1 pixel and
-- the interface is W x H units (the screen in pixels). Sizes therefore never change (they are the looks' own sizes,
-- in pixels); only places do:
--   * elements of the centre keep their offset from the bottom (or top) centre of the screen;
--   * corner elements are anchored to the screen's edges ("coins aux bords", his choice for wide screens);
--   * a row of the bottom-left corner (chat, extra windows, side bar, meters) is laid out left to right;
--   * then a resolver moves lower-priority elements the shortest way until nothing overlaps that should not.
-- Source: the author's own interface (built from his settings on 02/12), with his changes:
-- minimap on the whole left column, quests on the right, damage / heal / threat meters in the bottom-right corner,
-- no game XP bar, micro menu or bag bar (Free Data Bars), bags and session loot in the bottom-right corner.
-- Pure Lua (no game call): tested outside the game, the same code runs in it.

local ADDON, ns = ...

-- point = anchor of the element AND of the screen; x, y = offset (pixels). w, h = size in pixels.
-- after = laid out right of that element (bottom-left row); when = only with that option (chat = "tabs" | "side")
ns.RAID40_H = 407          -- the 8 raid groups of the look: 8 x 50 + 7 x 1
ns.LAYOUT = {
    -- top left: minimap column, stance bar beside it, LFG eye under it
    -- the minimap column ends above the raid frames (shorter on short screens)
    { key = "FMM:minimap", label = "Minimap", point = "TOPLEFT", x = 4, y = -4, w = 273,
      h = function(W, H, o)
          if o.row == "narrow" then return math.min(603, H - 4 - (4 + o.chatH + 4 + ns.RAID40_H) - 4) end   -- 0.4.0: above the 8 raid groups (was: above the party)
          -- wide: shorter only when the raid (at the party's place) reaches under the minimap column
          if W / 2 - (917 + 272) < 4 + 273 + 4 then return math.min(603, H - 4 - (480 - ns.BAND_DROP - o.dy + 305) - 8) end
          return 603
      end },
    { key = "AB:stance", label = "Stances", point = "TOPLEFT", x = 285, y = -4, w = 309, h = 30 },
    { key = "QT:lfg", label = "LFG", point = "TOPLEFT", x = 285, y = -38, w = 32, h = 32 },
    -- top: XP / reputation
    { key = "DB:xp", label = "XP", point = "TOP", x = 0, y = -4, w = 580, h = 16 },
    -- right: quests, boss frames left of them
    -- quests end above the unit frames' band (shorter on short screens); boss frames beside them
    -- the game's own buff frame, complete, in the top-right corner (the filtered ones stay near the player);
    -- quests below it, boss frames at their left
    { key = "AU:native", label = "Buffs (game, all)", point = "TOPRIGHT", x = -4, y = -4, w = 420, h = 100 },
    { key = "QT:tracker", label = "Quests", point = "TOPRIGHT", x = -4, y = -112, w = 280,
      h = function(W, H, o) return math.min(560, H - 112 - (570 - ns.BAND_DROP - o.dy)) end },
    { key = "UF:boss", label = "Boss", point = "TOPRIGHT", x = -292, y = -112, w = 220, h = 313 },
    -- bottom left: the chat pack. Tabs: one window. Side by side: main, Guild, Whispers, Loot, as many as fit
    -- (Loot goes to the bottom-right corner when it does not fit here). Then the vertical bar 5.
    { key = "CHAT:main", label = "Chat", point = "BOTTOMLEFT", x = 4, y = 4, w = 544, h = 231 },
    { key = "CHAT:guild", label = "Guild", point = "BOTTOMLEFT", pack = 1, y = 4, w = 400, h = 231, when = { chat = "side" } },
    { key = "CHAT:whisper", label = "Whispers", point = "BOTTOMLEFT", pack = 2, y = 4, w = 400, h = 231, when = { chat = "side" } },
    -- { key = "AB:bar5", label = "Bar 5", point = "BOTTOMLEFT", after = "PACK", y = 4, w = 28, h = 231 },   -- 0.1: upright beside the chat
    -- (0.1.2: bar 5 is a fourth row of 12 under bar 4, see the centre)
    -- raid: party and raid never show together, so on wide screens the raid takes the party's place, left of the
    -- centre (its right edge where the party's is); narrow screens: above the chat, narrower cells
    -- far = { x, y } on very wide screens (o.far, 32:9): 0.4.0, the author's own places on 5120 x 1440 (30/12): the raid
    -- further left and 47 px lower (its top at 526), above the extra chat windows
    { band = true, key = "UF:raid", label = "Raid 1-20", point = "BOTTOM", x = -917, y = 480, far = { -1165, 433 }, w = 544, h = 203, group = "group", when = { row = "wide" } },
    { band = true, key = "UF:raid2", label = "Raid 21-40", point = "BOTTOM", x = -917, y = 480, far = { -1165, 349 }, w = 544, h = 305, group = "group", when = { row = "wide" } },
    { key = "UF:raid", label = "Raid 1-20", point = "BOTTOMLEFT", x = 4, chatTop = true, w = 480, h = 203, group = "group", when = { row = "narrow" } },
    { key = "UF:raid2", label = "Raid 21-40", point = "BOTTOMLEFT", x = 4, chatTop = true, w = 480, h = ns.RAID40_H, group = "group", when = { row = "narrow" } },
    -- bottom right: damage / healing / threat meters in a column against the edge; the Loot window (Free Chat's
    -- session window, shown only when there is loot) at their left, or on top of them when there is no room;
    -- bags and tooltips open above
    -- (three meters side by side making a block the same size as the chat, mirrored: symmetry; each holds a header
    -- and at least 5 bars)
    { key = "MT:damage", label = "Damage", point = "BOTTOMRIGHT", meter = 3, y = 4 },
    { key = "MT:heal", label = "Healing", point = "BOTTOMRIGHT", meter = 2, y = 4 },
    { key = "FT:meter", label = "Threat", point = "BOTTOMRIGHT", meter = 1, y = 4 },
    -- the "Log" window (Free Chat's session / gains window): a tab of the chat, or the 4th window of the pack
    { key = "CHAT:gains", label = "Log", point = "BOTTOMLEFT", loot = true, w = 400, h = 180 },
    { key = "BG:bags", label = "Bags (when open)", point = "BOTTOMRIGHT", x = -4, y = 243, w = 520, h = 330, free = true },
    { key = "BG:bank", label = "Bank (when open)", point = "BOTTOMLEFT", x = 4, chatTop = true, w = 520, h = 330, free = true },
    { key = "TT:anchor", label = "Tooltip", point = "BOTTOMRIGHT", x = -4, y = 243, w = 250, h = 100, free = true },
    -- centre (offsets from the bottom centre)
    { key = "AB:bar1", label = "Bar 1", point = "BOTTOM", x = 0, y = 115, w = 359, h = 29 },
    { key = "AB:bar6", label = "Bar 6", point = "BOTTOM", x = 0, y = 85, w = 359, h = 29 },
    { key = "AB:bar4", label = "Bar 4", point = "BOTTOM", x = 0, y = 55, w = 359, h = 29 },
    -- 0.1.2 (Thibault, 04/12): bar 5 a fourth row under bar 4; bars 3 and 2 as tall as the four rows (tops and
    -- bottoms aligned with them) and 6 px further from the centre
    { key = "AB:bar5", label = "Bar 5", point = "BOTTOM", x = 0, y = 25, w = 359, h = 29 },
    { key = "AB:bar3", label = "Bar 3", point = "BOTTOM", x = -232, y = 25, w = 89, h = 119 },
    { key = "AB:bar2", label = "Bar 2", point = "BOTTOM", x = 232, y = 25, w = 89, h = 119 },
    { key = "AB:pet", label = "Pet bar", point = "BOTTOM", x = 0, y = 146, w = 349, h = 30, when = { centre = "column" } },
    { key = "AB:pet", label = "Pet bar", point = "BOTTOM", x = 0, y = 146, w = 349, h = 30, free = true, when = { centre = "rogue" } },
    -- 0.4.0: as wide as the bars above it, bars 3 and 2 included (was 359, the four rows only)
    { key = "DB:dt", label = "Data bar", point = "BOTTOM", x = 0, y = 1, w = 560, h = 20 },
    { band = true, key = "UF:player", label = "Player", point = "BOTTOM", x = -300, y = 480, w = 250, h = 48 },
    { band = true, key = "UF:target", label = "Target", point = "BOTTOM", x = 300, y = 480, w = 250, h = 48 },
    { band = true, key = "UF:targettarget", label = "ToT", point = "BOTTOM", x = 365, y = 425, w = 120, h = 24 },
    { band = true, key = "UF:focus", label = "Focus", point = "BOTTOM", x = 611, y = 460, w = 200, h = 40 },
    { band = true, key = "UF:pet", label = "Pet", point = "BOTTOM", x = -365, y = 418, w = 120, h = 24 },
    { band = true, key = "UF:party", label = "Party", point = "BOTTOM", x = -755, y = 480, far = { -803, 480 }, w = 220, h = 319, group = "group", when = { row = "wide" } },
    { key = "UF:party", label = "Party", point = "BOTTOMLEFT", x = 4, chatTop = true, w = 220, h = 319, group = "group", when = { row = "narrow" } },
    -- 0.4.0: the centre has two arrangements (opts.centre).
    --   "column", every class: swing bars, cast bar, class resource, then the one-column aura pack growing upward;
    --   "rogue", with the Free Auras rogue pack (six auras, combo points included): swing bars right above the action
    --   bars, the pack, then the cast bar above it, so nothing is drawn over the pack.
    -- class resource (combo points, holy power, second power bar...) above the cast bar, between player and target
    -- (the cast bar is 26 high in the look: 228 to 254)
    { key = "UF:classbar", label = "Class power", point = "BOTTOM", x = 0, y = 256, w = 250, h = 12, when = { centre = "column" } },
    { key = "UF:castbar", label = "Cast bar", point = "BOTTOM", x = 0, y = 228, w = 260, h = 26, when = { centre = "column" } },
    -- rogue: the bar of Free Unit Frames takes the place of the pack's combo points until the pack is installed
    { key = "UF:classbar", label = "Class power", point = "BOTTOM", x = 0, y = 294, w = 250, h = 12, free = true, when = { centre = "rogue" } },
    { key = "UF:castbar", label = "Cast bar", point = "BOTTOM", x = 0, y = 319, w = 260, h = 26, when = { centre = "rogue" } },
    { band = true, key = "UF:targetcast", label = "Target cast", point = "BOTTOM", x = 300, y = 455, w = 250, h = 16 },
    { band = true, key = "AU:buffs", label = "Buffs", point = "BOTTOM", x = -397, y = 548, w = 496, h = 124, when = { row = "wide" } },
    { band = true, key = "AU:debuffs", label = "Debuffs", point = "BOTTOM", x = -397, y = 448, w = 496, h = 31, when = { row = "wide" } },
    -- narrow screens: the player's auras go right above the player frame, so the raid fits above the meters
    { band = true, key = "AU:buffs", label = "Buffs", point = "BOTTOM", x = -300, y = 569, w = 360, h = 124, when = { row = "narrow" } },
    { band = true, key = "AU:debuffs", label = "Debuffs", point = "BOTTOM", x = -300, y = 534, w = 360, h = 31, when = { row = "narrow" } },
    { key = "AB:zone", label = "Zone button", point = "BOTTOM", x = 0, y = 182, w = 52, h = 52, free = true },   -- only in some zones, over the swing bars as in ElvUI
    { key = "FS:MH", label = "Swing MH", point = "BOTTOM", x = 0, y = 196, w = 260, h = 12, when = { centre = "column" } },
    { key = "FS:OH", label = "Swing OH", point = "BOTTOM", x = 0, y = 182, w = 260, h = 12, when = { centre = "column" } },
    { key = "FS:RG", label = "Swing RG", point = "BOTTOM", x = 0, y = 210, w = 260, h = 12, when = { centre = "column" } },
    { key = "FS:MH", label = "Swing MH", point = "BOTTOM", x = 0, y = 162, w = 260, h = 12, when = { centre = "rogue" } },
    { key = "FS:OH", label = "Swing OH", point = "BOTTOM", x = 0, y = 148, w = 260, h = 12, when = { centre = "rogue" } },
    { key = "FS:RG", label = "Swing RG", point = "BOTTOM", x = 0, y = 176, w = 260, h = 12, when = { centre = "rogue" } },
    -- 0.1.3: the Free Auras class column (ForeverAuras group of the installed pack) gets its own place above the cast bar
    { key = "FA:column", label = "Class auras", point = "BOTTOM", x = 0, y = 270, w = 200, h = 320, when = { centre = "column" } },   -- grows upward from y = 270 (tallest column ~312)
    -- the rogue pack: cooldowns 195-247, buffs 250-273, energy 273-285, combo points and weapons 285-315
    { key = "FA:rogue", label = "Rogue auras", point = "BOTTOM", x = 0, y = 195, w = 200, h = 120, when = { centre = "rogue" } },
    -- the game's own frames of the top centre, stacked under the XP bar (Thibault, 03/12: "tu peux ranger en haut")
    { key = "GF:widgets", label = "Zone status", point = "TOP", x = 0, y = -26, w = 400, h = 48 },
    { key = "GF:mirror", label = "Breath / fatigue", point = "TOP", x = 0, y = -78, w = 280, h = 58 },
    { key = "GF:errors", label = "Errors", point = "TOP", x = 0, y = -140, w = 512, h = 60 },
    { key = "GF:raidwarn", label = "Raid warnings", point = "TOP", x = 0, y = -204, w = 512, h = 70 },
    { key = "GF:alerts", label = "Alerts, loot rolls", point = "TOP", x = 0, y = -278, w = 400, h = 100 },
    { key = "GF:loc", label = "Loss of control", point = "TOP", x = 0, y = -382, w = 256, h = 58 },
    -- the vehicle exit button right of bar 2
    { key = "GF:vehicle", label = "Leave vehicle", point = "BOTTOM", x = 300, y = 25, w = 32, h = 32 },
}

-- who keeps its place when two collide (first never moves)
ns.LAYOUT_PRIORITY = { "CHAT:main", "FMM:minimap", "AB:bar1", "AB:bar6", "AB:bar4", "AB:bar3", "AB:bar2", "DB:dt", "AB:pet",
    "DB:xp", "UF:player", "UF:target", "UF:castbar", "UF:targetcast", "UF:pet", "UF:targettarget", "UF:focus", "FS:MH", "FS:OH",
    "FS:RG", "FA:column", "FA:rogue", "AU:buffs", "AU:debuffs", "AB:zone", "QT:tracker", "MT:damage", "MT:heal", "FT:meter", "AB:bar5", "CHAT:gains",
    "UF:party", "UF:raid", "UF:raid2", "UF:boss", "AB:stance", "QT:lfg", "CHAT:guild", "CHAT:whisper", "GF:widgets",
    "GF:mirror", "GF:errors", "GF:raidwarn", "GF:alerts", "GF:loc", "GF:vehicle" }

local GAP = -1
-- 0.1.2 (Thibault, 04/12): the unit frames' band (player, target, their auras, party / raid on wide screens) lower
ns.BAND_DROP = 110         -- auras, party and raid 30 px further left (they would touch the cast bar / the auras)

local function Want(e, opts)
    if not e.when then return true end
    for k, v in pairs(e.when) do if opts[k] ~= v then return false end end
    return true
end

-- pure: how the corners fit on a W-wide screen.
--  row: "narrow" when the raid above the chat would run into the player frame (narrow raid cells and the player's
--       auras above the player frame then), "wide" otherwise;
--  pack: how many extra chat windows fit side by side at the left (0 with tabs), loot: where the Loot window goes
--        ("pack" = 4th window of the pack, "tab" = a tab of the main chat).
local BARS_HALF = 280 + 4                -- half the width of the centre bars (the data bar, the widest) and a margin
local SIDE_W, BAR5_W, LOOT_W = 400, 0, 400     -- 0.1.2: bar 5 no longer beside the chat (was 28)
local RAID_LEFT = 917 + 272              -- the wide raid's left edge, from the centre
local FAR_LEFT = 1165 + 272              -- the same on very wide screens: only where it stays clear of the main chat
-- short screens (1080p, 1200p): the centre band 120 px lower, a 444 x 210 chat
local SHORT_H, SHORT_DY = 1300, 0
function ns.LayoutFit(W, H, chat)
    local short = H < SHORT_H
    local chatW, chatH = short and 444 or 544, short and 210 or 231
    local room = W / 2 - BARS_HALF      -- from one edge to the centre bars
    local row = (W / 2 - RAID_LEFT) < 4 and "narrow" or "wide"
    local far = W / 2 - FAR_LEFT >= 4 + chatW + 4
    local pack, loot = 0, nil
    if chat == "side" then
        local used = 4 + chatW + 4
        for n = 1, 3 do
            if used + n * (SIDE_W + 4) <= room then pack = n end
        end
        if pack == 3 then loot = "pack" end
        if pack == 0 then chat = "tabs" end
    end
    loot = loot or "tab"            -- otherwise the Log window is a tab of the main chat
    -- the meters: a block of the chat's size against the right edge, 3 windows
    local meter = math.floor((chatW - 8) / 3)
    return { row = row, far = far, chat = chat, pack = pack, loot = loot, meter = meter, short = short, chatW = chatW, chatH = chatH,
             dy = short and SHORT_DY or 0 }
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
    o.centre = o.centre or "column"
    for k, v in pairs(ns.LayoutFit(W, H, o.chat or "tabs")) do o[k] = v end
    o.W, o.H = W, H
    opts = o
    local els, byKey = {}, {}
    for _, e in ipairs(ns.LAYOUT) do
        if Want(e, opts) and not (e.pack and e.pack > o.pack) and not (e.loot and o.loot == "tab") then
            local c = {}
            for k, v in pairs(e) do c[k] = v end
            if type(c.h) == "function" then c.h = c.h(W, H, opts) end
            if c.meter then c.w, c.h = o.meter, o.chatH end
            -- chat-sized pieces of the bottom corners
            if c.key == "CHAT:main" then c.w, c.h = o.chatW, o.chatH end
            if c.pack then c.h = o.chatH end
            if c.chatTop then c.y = 4 + o.chatH + 4 end
            if c.far and o.far then c.x, c.y = c.far[1], c.far[2] end
            -- short screens: the centre band (unit frames, cast bars, swing, auras) 120 px lower
            if o.dy > 0 and c.point == "BOTTOM" and c.y >= 300 then c.y = c.y - o.dy end
            if c.band then c.y = c.y - ns.BAND_DROP end
            els[#els + 1] = c; byKey[c.key] = c
        end
    end
    local rects = {}
    -- the bottom-left pack, left to right
    local packKeys = { "CHAT:main", "CHAT:guild", "CHAT:whisper" }
    local function RightEdge(key) local r = rects[key]; return r[1] + r[3] / 2 + W / 2 end
    local lastPack = "CHAT:main"
    for _, e in ipairs(els) do
        local x, y = e.x, e.y
        local M = opts.meter
        if e.meter then
            x = -(4 + (e.meter - 1) * (M + 4))
        elseif e.pack then
            x = RightEdge(packKeys[e.pack]) + 4
            lastPack = e.key
        elseif e.loot then
            -- only here as the 4th window of the pack (a tab of the main chat otherwise)
            x = RightEdge(lastPack) + 4; y = 4; e.h = opts.chatH; e.w = SIDE_W
            lastPack = e.key
        end
        if e.after ~= "PACK" then rects[e.key] = Rect(e.point, x, y, e.w, e.h, W, H) end
    end
    -- bar 5 after the whole pack (the Loot window may be its last window)
    for _, e in ipairs(els) do
        if e.after == "PACK" then rects[e.key] = Rect(e.point, RightEdge(lastPack) + 4, e.y, e.w, e.h, W, H) end
    end
    -- bags and tooltips open above the meters (and above the Loot window when it sits on top of them)
    local above = 4 + opts.chatH + 4
    for _, k in ipairs({ "BG:bags", "TT:anchor" }) do
        local e = byKey[k]
        if e then rects[k] = Rect(e.point, -4, above, e.w, e.h, W, H) end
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
        out[e.key] = { point = e.point, x = x, y = y, w = e.w, h = e.h, rect = rects[e.key], moved = moved[e.key], label = e.label }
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
    -- the size the player picked in the Layout step (when the game does not give it, or gives the wrong one)
    local pick = FreeUICharDB and FreeUICharDB.screen
    if type(pick) == "table" and tonumber(pick[1]) and tonumber(pick[2]) then return pick[1], pick[2] end
    if FreeHubSetup and FreeHubSetup.ScreenSize then
        local ok, w, h = pcall(FreeHubSetup.ScreenSize)
        if ok and w and h then return w, h end
    end
    if GetPhysicalScreenSize then
        local w, h = GetPhysicalScreenSize()
        if w and h and w > 0 then return w, h end
    end
end

-- 0.4.0: what the player's aura pack changes in the layout (pure). api = FreeAurasAPI (nil without Free Auras).
--   pack = the pack that counts: the installed one, or the one the window will install (install = true);
--   centre = "rogue" with the rogue pack; comboInPack = the pack is installed and shows the combo points, so the
--   bar of Free Unit Frames stays off; profile = a profile for that class: "Free UI" is shared by all characters
--   and must not take the places of one class.
function ns.PackOptions(class, api, install)
    local out = { centre = "column" }
    if not (class and api and api.ClassPack) then return out end
    local pack, installed = api.ClassPack(class)
    if not pack or not (installed or install) then return out end
    out.pack = pack.key
    if pack.key == "rogue" then out.centre = "rogue" end
    if pack.combo then
        out.comboInPack = installed and true or false
        out.profile = "Free UI " .. (pack.classTitle or pack.title)
    end
    return out
end
function ns.LayoutOptions(chat, meters, install)
    local _, class = UnitClass("player")
    local o = ns.PackOptions(class, FreeAurasAPI, install)
    o.chat, o.meters = chat, meters
    return o
end

-- the pack was imported after the layout (the window asks for it at the next login): put it in its place and
-- switch off the second combo bar. Only these two addons, so nothing else the player moved is touched.
function ns.PlacePack(opts)
    local W, H = ns.ScreenPixels()
    local LFL = LibStub("LibFreeLayout-1.0", true)
    if not (W and LFL and LFL.appliers) then return false end
    W, H = ns.UnitsFor(W, H, ns.CurrentSize and ns.CurrentSize() or 1)
    local layout, _, o = ns.ComputeLayout(W, H, opts)
    o.only = "pack"
    for _, addon in ipairs({ "FreeAuras", "FreeUnitFrames" }) do
        if LFL.appliers[addon] then pcall(LFL.appliers[addon], layout, o) end
    end
    return true
end

-- 0.4.0: the interface's size. The game does not go under a scale of 0.64 for its uiScale setting: at 1440 pixels
-- high (0.5333 wanted) the interface was 1200 units high, everything 1.2 times too big (30/12). UIParent takes the
-- real scale; Frames.lua keeps it. size = 1 (sharp), 1.1 or 1.2.
ns.SIZES = { 1, 1.1, 1.2 }
function ns.ScaleFor(H, size) return 768 / H * (size or 1) end
-- a bigger interface needs the room of a 1080p screen, or frames overlap
function ns.SizeFits(W, H, size) return size <= 1 or (W / size >= 1920 and H / size >= 1080) end
-- the interface in units for a screen and a size (pure): the layout is computed on it, so everything still fits
function ns.UnitsFor(W, H, size)
    size = size or 1
    return math.floor(W / size + 0.5), math.floor(H / size + 0.5)
end

-- puts every installed Free addon on the layout for this screen (out of combat; a reload follows):
-- pixel-perfect scale, then each addon's applier (LibFreeLayout 2). Returns a short report.
function ns.ApplyFreeLayout(opts)
    local W, H = ns.ScreenPixels()
    if not W then return nil, "screen size unknown (Free Hub's setup wizard can set it)" end
    -- if SetCVar then pcall(SetCVar, "uiScale", string.format("%.4f", 768 / H)) end   -- 0.4.0: ns.SetSize (Frames.lua)
    local size = opts and opts.size or 1
    if ns.SetSize then ns.SetSize(size) end
    W, H = ns.UnitsFor(W, H, size)
    local layout, _, o = ns.ComputeLayout(W, H, opts)
    local LFL = LibStub("LibFreeLayout-1.0", true)
    if not LFL or not LFL.ApplyLayout then return nil, "LibFreeLayout 2 missing" end
    local done, failed = LFL:ApplyLayout(layout, o)
    return { W = W, H = H, done = done, failed = failed, opts = o }
end
