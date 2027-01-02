-- Leonida Properties UI 0.7.3 (Viztay), compatible with LP04. Base: Rent Mod by extralifemike.
-- rent_mod.luau loads this with require() and hands it a context table (ctx) with its data and actions.
--
-- Phone pages:
--   1 Mine      owned portfolio, or nearby listings until the first purchase.
--               A listing detail can only place a waypoint. Only an owned detail may start a sale.
--   2 Here      A / Cross changes the payment method. Confirm twice with X / Square.
--   3 For Sale  proximity, yield, favorites and affordability. F / Y toggles a favorite.
--   4 Ledger    recent rents, outstanding debt and language selection.
-- Left / Right: page. Up / Down: pick. Enter / X: open, buy, sell, waypoint. B / Backspace: back, or close.
--
-- Drawing: the same way as the disc golf app (discgolf_course.luau, "The phone's own screen"): our own surface
-- (GRAPHICS::_ALLOCATE_RENDER_TARGET) is put on the phone in your hand in place of its screen
-- (GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY), and the page is drawn into it as script sprites
-- (GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV with HUD::SET_TEXT_RENDER_ID). Prefer lp03_font.png, fall back
-- to vise.gameui.game_atlas. The compact view uses the same controller profile.

local M = {build = "LP073", method = "bank"}

M.page, M.detail, M.ask = 1, nil, nil
M.sel = {1,1,1,1}
M.sort = 1
M.action = 1
M.live = false
M.TABS = {"Mías","Aquí","En venta","Balance"}
local filters = {"Cerca","Rentabilidad","Favoritos","A mi alcance"}
local methods = {bank="cash",cash="mortgage",mortgage="bank"}
local favorites = {}

local WHITE, MUTED, DIM = { 1, 1, 1 }, { 0.62, 0.66, 0.74 }, { 0.35, 0.38, 0.45 }
local BG, PANEL, PANEL2, BORDER = { 0.02, 0.03, 0.06 }, { 0.07, 0.09, 0.13 }, { 0.11, 0.14, 0.20 }, { 0.20, 0.24, 0.32 }
local GOLD, GREEN, ORANGE, RED = { 1.0, 0.78, 0.25 }, { 0.45, 1.0, 0.55 }, { 0.98, 0.38, 0.10 }, { 1.0, 0.35, 0.32 }

---------------------------------------------------------------- the drawing kit (from the disc golf app)

local SW, SH = 690, 1206                  -- surface size in pixels
local CW = 496                            -- card width in card units
local CH = math.floor(CW * SH / SW)
local SK = SW / CW
local BOX_DICT, BOX_TEX = "0xFEE7DFDA875924C4", -2113433239
local atlas, faces = nil, nil
local atlasTex, atlasTries, atlasNext = 0, 0, 0
local rt, rtWas, rtEnt, phoneEnt = -1, -1, nil, nil
local findTries, screenFails, logged = 0, 0, {}
local clip = nil
local fpx, fface = 20, "plain"
local C -- ctx of this frame
local function T(key) return C.T(key) end
local function init(ctx)
    C=ctx
    if not M.initialized then
        local ok,ids=pcall(vise.storage.get,"lp_favorites")
        if ok and type(ids)=="string" then
            for id in string.gmatch(ids,"%d+") do favorites[tonumber(id)]=true end
        end
        M.initialized=true
    end
end
local function account() return M.method=="cash" and "cash" or "bank" end
local function charge(p) return C.P.purchase(C.priceOf(p),M.method=="mortgage") end
local function quote(p)
    local e=C.P.entries[p.id]
    local actions={"sell","upgrade",e and e.debt>0 and "repay" or "loan"}
    local action=actions[M.action]
    return C.P.quote(p.id,C.priceOf(p),action),action
end
local function actionLabel(p,q,action)
    if C.pastDue(p) then return T("Impago") end
    if not q then
        if action=="upgrade" then return T("Nivel máximo") end
        if action=="sell" then return T("Deuda superior a la venta") end
        return T("No disponible")
    end
    local labels={sell=T("Vender"),upgrade=T("Mejorar"),loan=T("Pedir préstamo"),repay=T("Liquidar deuda")}
    local prefix=M.ask and T("Confirmar") or labels[action]
    return prefix.."  "..(q.delta>0 and "+" or "")..C.money(q.delta)
end

local function i32(n)
    n = n % 4294967296
    if n >= 2147483648 then n -= 4294967296 end
    return n
end
local function once(key, s)
    if logged[key] then return end
    logged[key] = true
    C.log(s)
end

-- Dark phone palette for the Suspect 2.0.1 display.
-- Keep the compact HUD and full-screen notifications on their original palette.
-- Precompute the per-channel tint once, outside the drawing loop.
local function tone(r,g,b) return {r/255,g/255,b/255} end
local darkPhone = {
    [BG] = tone(0,0,1),
    [PANEL] = tone(2,3,5),
    [PANEL2] = tone(5,7,11),
    [BORDER] = tone(11,15,23),
    [MUTED] = tone(94,105,135),
    [DIM] = tone(56,63,82),
    [GOLD] = tone(255,144,10),
    [GREEN] = tone(30,255,56),
    [ORANGE] = tone(250,47,5),
    [RED] = tone(255,33,26),
}

-- The game's 400 script sprites are shared. One character costs one sprite.
local spriteCount, spriteLimit = 0, 360
local function spr(dict, tex, px, py, pw, ph, c, a, u1, v1, u2, v2)
    spriteCount += 1
    if spriteCount > spriteLimit then return end
    c = darkPhone[c] or c
    local _,err = C.call("GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV", "u64,i32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->",
        dict, tex, (px + pw / 2) * SK / SW, (py + ph / 2) * SK / SH, pw * SK / SW, ph * SK / SH, 0,
        math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), math.floor((a or 1) * 255),
        u1 or 0, v1 or 0, u2 or 1, v2 or 1)
    if err then error(tostring(err)) end
end

local function rect(x, y, w, h, c, a)
    if clip then
        local x2, y2 = math.min(x + w, clip[1] + clip[3]), math.min(y + h, clip[2] + clip[4])
        x, y = math.max(x, clip[1]), math.max(y, clip[2])
        w, h = x2 - x, y2 - y
        if w <= 0 or h <= 0 then return end
    end
    spr(BOX_DICT, BOX_TEX, x, y, w, h, c, a)
end

-- Bitmap metrics are in pixels. Both faces use the same picture dictionary.
local function localAtlas(g)
    local name = "lp03_font"
    local key, why = g.picture_load("rent/lp03_font.png",name)
    if type(key) ~= "string" or key == "" or type(vise.joaat) ~= "function" then return nil,why end
    return {key=key,name=name,width=1024,height=1024,fonts={
      {face="plain",size=44,glyphs={32,3,1,58,55,-4,12.22,33,67,1,58,55,-4,12.22,34,131,1,58,55,-4,15.62,35,195,1,58,55,-4,24.47,36,259,1,58,55,-4,24.47,37,323,1,58,55,-4,39.12,38,387,1,58,55,-4,29.35,39,451,1,58,55,-4,8.4,40,515,1,58,55,-4,14.65,41,579,1,58,55,-4,14.65,42,643,1,58,55,-4,17.12,43,707,1,58,55,-4,25.7,44,771,1,58,55,-4,12.22,45,835,1,58,55,-4,14.65,46,899,1,58,55,-4,12.22,47,963,1,58,55,-4,12.22,48,3,57,58,55,-4,24.47,49,67,57,58,55,-4,24.47,50,131,57,58,55,-4,24.47,51,195,57,58,55,-4,24.47,52,259,57,58,55,-4,24.47,53,323,57,58,55,-4,24.47,54,387,57,58,55,-4,24.47,55,451,57,58,55,-4,24.47,56,515,57,58,55,-4,24.47,57,579,57,58,55,-4,24.47,58,643,57,58,55,-4,12.22,59,707,57,58,55,-4,12.22,60,771,57,58,55,-4,25.7,61,835,57,58,55,-4,25.7,62,899,57,58,55,-4,25.7,63,963,57,58,55,-4,24.47,64,3,113,58,55,-4,44.67,65,67,113,58,55,-4,29.35,66,131,113,58,55,-4,29.35,67,195,113,58,55,-4,31.78,68,259,113,58,55,-4,31.78,69,323,113,58,55,-4,29.35,70,387,113,58,55,-4,26.88,71,451,113,58,55,-4,34.22,72,515,113,58,55,-4,31.78,73,579,113,58,55,-4,12.22,74,643,113,58,55,-4,22,75,707,113,58,55,-4,29.35,76,771,113,58,55,-4,24.47,77,835,113,58,55,-4,36.65,78,899,113,58,55,-4,31.78,79,963,113,58,55,-4,34.22,80,3,169,58,55,-4,29.35,81,67,169,58,55,-4,34.22,82,131,169,58,55,-4,31.78,83,195,169,58,55,-4,29.35,84,259,169,58,55,-4,26.88,85,323,169,58,55,-4,31.78,86,387,169,58,55,-4,29.35,87,451,169,58,55,-4,41.53,88,515,169,58,55,-4,29.35,89,579,169,58,55,-4,29.35,90,643,169,58,55,-4,26.88,91,707,169,58,55,-4,12.22,92,771,169,58,55,-4,12.22,93,835,169,58,55,-4,12.22,94,899,169,58,55,-4,20.65,95,963,169,58,55,-4,24.47,96,3,225,58,55,-4,14.65,97,67,225,58,55,-4,24.47,98,131,225,58,55,-4,24.47,99,195,225,58,55,-4,22,100,259,225,58,55,-4,24.47,101,323,225,58,55,-4,24.47,102,387,225,58,55,-4,12.22,103,451,225,58,55,-4,24.47,104,515,225,58,55,-4,24.47,105,579,225,58,55,-4,9.78,106,643,225,58,55,-4,9.78,107,707,225,58,55,-4,22,108,771,225,58,55,-4,9.78,109,835,225,58,55,-4,36.65,110,899,225,58,55,-4,24.47,111,963,225,58,55,-4,24.47,112,3,281,58,55,-4,24.47,113,67,281,58,55,-4,24.47,114,131,281,58,55,-4,14.65,115,195,281,58,55,-4,22,116,259,281,58,55,-4,12.22,117,323,281,58,55,-4,24.47,118,387,281,58,55,-4,22,119,451,281,58,55,-4,31.78,120,515,281,58,55,-4,22,121,579,281,58,55,-4,22,122,643,281,58,55,-4,22,123,707,281,58,55,-4,14.7,124,771,281,58,55,-4,11.43,125,835,281,58,55,-4,14.7,126,899,281,58,55,-4,25.7,225,963,281,58,55,-4,24.47,233,3,337,58,55,-4,24.47,237,67,337,58,55,-4,12.22,243,131,337,58,55,-4,24.47,250,195,337,58,55,-4,24.47,193,259,337,58,55,-4,29.35,201,323,337,58,55,-4,29.35,205,387,337,58,55,-4,12.22,211,451,337,58,55,-4,34.22,218,515,337,58,55,-4,31.78,252,579,337,58,55,-4,24.47,220,643,337,58,55,-4,31.78,241,707,337,58,55,-4,24.47,209,771,337,58,55,-4,31.78,191,835,337,58,55,-4,26.88,161,899,337,58,55,-4,14.65,234,963,337,58,55,-4,24.47,231,3,393,58,55,-4,22,224,67,393,58,55,-4,24.47,192,131,393,58,55,-4,29.35,232,195,393,58,55,-4,24.47,227,259,393,58,55,-4,24.47,249,323,393,58,55,-4,24.47,226,387,393,58,55,-4,24.47,200,451,393,58,55,-4,29.35,244,515,393,58,55,-4,24.47,245,579,393,58,55,-4,24.47,261,643,393,58,55,-4,24.47,263,707,393,58,55,-4,22,281,771,393,58,55,-4,24.47,322,835,393,58,55,-4,9.78,324,899,393,58,55,-4,24.47,347,963,393,58,55,-4,22,378,3,449,58,55,-4,22,380,67,449,58,55,-4,22,260,131,449,58,55,-4,29.35,262,195,449,58,55,-4,31.78,280,259,449,58,55,-4,29.35,321,323,449,58,55,-4,24.47,323,387,449,58,55,-4,31.78,346,451,449,58,55,-4,29.35,377,515,449,58,55,-4,26.88,379,579,449,58,55,-4,26.88}},
      {face="bold",size=44,glyphs={32,3,513,58,55,-4,12.22,33,67,513,58,55,-4,14.65,34,131,513,58,55,-4,20.86,35,195,513,58,55,-4,24.47,36,259,513,58,55,-4,24.47,37,323,513,58,55,-4,39.12,38,387,513,58,55,-4,31.78,39,451,513,58,55,-4,10.46,40,515,513,58,55,-4,14.65,41,579,513,58,55,-4,14.65,42,643,513,58,55,-4,17.12,43,707,513,58,55,-4,25.7,44,771,513,58,55,-4,12.22,45,835,513,58,55,-4,14.65,46,899,513,58,55,-4,12.22,47,963,513,58,55,-4,12.22,48,3,569,58,55,-4,24.47,49,67,569,58,55,-4,24.47,50,131,569,58,55,-4,24.47,51,195,569,58,55,-4,24.47,52,259,569,58,55,-4,24.47,53,323,569,58,55,-4,24.47,54,387,569,58,55,-4,24.47,55,451,569,58,55,-4,24.47,56,515,569,58,55,-4,24.47,57,579,569,58,55,-4,24.47,58,643,569,58,55,-4,14.65,59,707,569,58,55,-4,14.65,60,771,569,58,55,-4,25.7,61,835,569,58,55,-4,25.7,62,899,569,58,55,-4,25.7,63,963,569,58,55,-4,26.88,64,3,625,58,55,-4,42.9,65,67,625,58,55,-4,31.78,66,131,625,58,55,-4,31.78,67,195,625,58,55,-4,31.78,68,259,625,58,55,-4,31.78,69,323,625,58,55,-4,29.35,70,387,625,58,55,-4,26.88,71,451,625,58,55,-4,34.22,72,515,625,58,55,-4,31.78,73,579,625,58,55,-4,12.22,74,643,625,58,55,-4,24.47,75,707,625,58,55,-4,31.78,76,771,625,58,55,-4,26.88,77,835,625,58,55,-4,36.65,78,899,625,58,55,-4,31.78,79,963,625,58,55,-4,34.22,80,3,681,58,55,-4,29.35,81,67,681,58,55,-4,34.22,82,131,681,58,55,-4,31.78,83,195,681,58,55,-4,29.35,84,259,681,58,55,-4,26.88,85,323,681,58,55,-4,31.78,86,387,681,58,55,-4,29.35,87,451,681,58,55,-4,41.53,88,515,681,58,55,-4,29.35,89,579,681,58,55,-4,29.35,90,643,681,58,55,-4,26.88,91,707,681,58,55,-4,14.65,92,771,681,58,55,-4,12.22,93,835,681,58,55,-4,14.65,94,899,681,58,55,-4,25.7,95,963,681,58,55,-4,24.47,96,3,737,58,55,-4,14.65,97,67,737,58,55,-4,24.47,98,131,737,58,55,-4,26.88,99,195,737,58,55,-4,24.47,100,259,737,58,55,-4,26.88,101,323,737,58,55,-4,24.47,102,387,737,58,55,-4,14.65,103,451,737,58,55,-4,26.88,104,515,737,58,55,-4,26.88,105,579,737,58,55,-4,12.22,106,643,737,58,55,-4,12.22,107,707,737,58,55,-4,24.47,108,771,737,58,55,-4,12.22,109,835,737,58,55,-4,39.12,110,899,737,58,55,-4,26.88,111,963,737,58,55,-4,26.88,112,3,793,58,55,-4,26.88,113,67,793,58,55,-4,26.88,114,131,793,58,55,-4,17.12,115,195,793,58,55,-4,24.47,116,259,793,58,55,-4,14.65,117,323,793,58,55,-4,26.88,118,387,793,58,55,-4,24.47,119,451,793,58,55,-4,34.22,120,515,793,58,55,-4,24.47,121,579,793,58,55,-4,24.47,122,643,793,58,55,-4,22,123,707,793,58,55,-4,17.12,124,771,793,58,55,-4,12.31,125,835,793,58,55,-4,17.12,126,899,793,58,55,-4,25.7,225,963,793,58,55,-4,24.47,233,3,849,58,55,-4,24.47,237,67,849,58,55,-4,12.22,243,131,849,58,55,-4,26.88,250,195,849,58,55,-4,26.88,193,259,849,58,55,-4,31.78,201,323,849,58,55,-4,29.35,205,387,849,58,55,-4,12.22,211,451,849,58,55,-4,34.22,218,515,849,58,55,-4,31.78,252,579,849,58,55,-4,26.88,220,643,849,58,55,-4,31.78,241,707,849,58,55,-4,26.88,209,771,849,58,55,-4,31.78,191,835,849,58,55,-4,26.88,161,899,849,58,55,-4,14.65,234,963,849,58,55,-4,24.47,231,3,905,58,55,-4,24.47,224,67,905,58,55,-4,24.47,192,131,905,58,55,-4,31.78,232,195,905,58,55,-4,24.47,227,259,905,58,55,-4,24.47,249,323,905,58,55,-4,26.88,226,387,905,58,55,-4,24.47,200,451,905,58,55,-4,29.35,244,515,905,58,55,-4,26.88,245,579,905,58,55,-4,26.88,261,643,905,58,55,-4,24.47,263,707,905,58,55,-4,24.47,281,771,905,58,55,-4,24.47,322,835,905,58,55,-4,12.22,324,899,905,58,55,-4,26.88,347,963,905,58,55,-4,24.47,378,3,961,58,55,-4,22,380,67,961,58,55,-4,22,260,131,961,58,55,-4,31.78,262,195,961,58,55,-4,31.78,280,259,961,58,55,-4,29.35,321,323,961,58,55,-4,26.88,323,387,961,58,55,-4,31.78,346,451,961,58,55,-4,29.35,377,515,961,58,55,-4,26.88,379,579,961,58,55,-4,26.88}}
    }}
end
local function loadAtlas()
    if atlas or atlasTries >= 5 or C.S.t < atlasNext then return end
    atlasNext = C.S.t + 2 ^ atlasTries
    atlasTries += 1
    local g = vise.gameui
    -- Use the same typefaces and advances as the reference preview.
    local ok,a,why = pcall(localAtlas,g)
    if ok and type(a) == "table" then
        C.log("LP04 fuente de la vista previa " .. a.key)
    else
        local firstError = why or a
        ok,a,why = pcall(g.game_atlas)
        if not ok or type(a) ~= "table" or type(a.fonts) ~= "table" or type(a.fonts[1]) ~= "table"
            or not a.key or not (a.hash or a.name)
            or (not a.hash and type(vise.joaat) ~= "function")
            or type(a.width) ~= "number" or type(a.height) ~= "number" or a.width <= 0 or a.height <= 0 then
            if atlasTries == 1 or atlasTries == 5 then
                C.log("LP04 sin fuente: " .. tostring(firstError) .. " / " .. tostring(why or a))
            end
            return
        end
        C.log("LP04 fuente del juego (respaldo)")
    end
    faces = {}
    for _, f in ipairs(a.fonts) do
        if type(f) == "table" and type(f.face) == "string" and type(f.size) == "number" and f.size > 0
            and type(f.glyphs) == "table" and #f.glyphs >= 7 and #f.glyphs % 7 == 0 then
            local cur = faces[f.face]
            if cur == nil or f.size > cur.size then
                local bc = {}
                local fg = f.glyphs
                for i = 1, #fg, 7 do bc[fg[i]] = { fg[i + 1], fg[i + 2], fg[i + 3], fg[i + 4], fg[i + 5], fg[i + 6] } end
                faces[f.face] = { size = f.size, g = bc }
            end
        end
    end
    if not faces.plain then
        for _, v in pairs(faces) do faces.plain = v break end
    end
    if not faces.plain then return end
    atlasTex = i32(a.hash or vise.joaat(a.name))
    atlas = {key=a.key,width=a.width,height=a.height}
    local names = {}
    for n in pairs(faces) do table.insert(names, n) end
    table.sort(names)
    C.log("phone: font metrics ready (" .. table.concat(names, ", ") .. ")")
end

local function font(px, face) fpx, fface = px, face or "plain" end
local function face() return (faces and (faces[fface] or faces.plain)) end

local accents = {[261]=97,[263]=99,[281]=101,[322]=108,[324]=110,[347]=115,[378]=122,[380]=122,[260]=65,[262]=67,[280]=69,[321]=76,[323]=78,[346]=83,[377]=90,[379]=90,
    [261]=97,[263]=99,[281]=101,[322]=108,[324]=110,[347]=115,[378]=122,[380]=122,[260]=65,[262]=67,[280]=69,[321]=76,[323]=78,[346]=83,[377]=90,[379]=90,
    [225]=97,[233]=101,[237]=105,[243]=111,[250]=117,[241]=110,[252]=117,
    [193]=65,[201]=69,[205]=73,[211]=79,[218]=85,[209]=78,[220]=85}
local function glyph(f,b)
    return f.g[b] or f.g[accents[b] or 63]
end
-- LP04. VISE can omit the standard Unicode library. The loop variable
-- is the final byte of a complete scalar, safe to use as a substring end.
-- A malformed sequence consumes one byte, so iteration always advances.
local function nextChar(s, last)
    local i = last + 1
    local lead = string.byte(s, i)
    if lead == nil then return nil end
    if lead < 128 then return i, lead end
    if lead < 194 or lead > 244 then return i, 63 end
    local n = lead < 224 and 1 or (lead < 240 and 2 or 3)
    local cp = lead - (n == 1 and 192 or (n == 2 and 224 or 240))
    for j = 1, n do
        local b = string.byte(s, i + j)
        if not b or b < 128 or b > 191 then return i, 63 end
        cp = cp * 64 + b - 128
    end
    if (n == 2 and cp < 2048) or (n == 3 and cp < 65536)
        or (cp >= 55296 and cp <= 57343) or cp > 1114111 then
        return i, 63
    end
    return i + n, cp
end

local function firstChars(s, limit)
    if #s <= limit then return s end
    local count = 0
    for last, _ in nextChar, s, 0 do
        count = count + 1
        if count == limit then return string.sub(s, 1, last) end
    end
    return s
end

local function tw(t)
    local fg = face()
    if not fg then return #t * fpx * 0.55 end
    local k, w = fpx / fg.size, 0
    for _,b in nextChar, t, 0 do
        local gl = glyph(fg,b)
        if gl then w += gl[6] * k end
    end
    return w
end

local function text(x, y, t, c, a)
    local fg = face()
    if not fg then return end
    if clip and (y + fpx < clip[2] or y > clip[2] + clip[4]) then return end
    local k = fpx / fg.size
    for _,b in nextChar, t, 0 do
        local gl = glyph(fg,b)
        if gl then
            if b ~= 32 and gl[3] > 0 then
                spr(atlas.key, atlasTex, x + gl[5] * k, y - 4, gl[3] * k, gl[4] * k, c, a,
                    gl[1] / atlas.width, gl[2] / atlas.height, (gl[1] + gl[3]) / atlas.width, (gl[2] + gl[4]) / atlas.height)
            end
            x += gl[6] * k
        end
    end
end

-- text cut with "..." to fit maxW
local function fit(t, maxW)
    if tw(t) <= maxW then return t end
    local fg = face()
    local space = maxW - tw("...")
    if space < 0 then return "" end
    local k = fg and fpx / fg.size or 0
    local cut = 0
    for last, cp in nextChar, t, 0 do
        local gl = fg and glyph(fg, cp)
        space = space - (gl and gl[6] * k or fpx * 0.55)
        if space < 0 then break end
        cut = last
    end
    return string.sub(t, 1, cut) .. "..."
end
local function textR(xr, y, t, c, a) text(xr - tw(t), y, t, c, a) end
local function textC(x, w, y, t, c, a) text(x + (w - tw(t)) / 2, y, t, c, a) end
local function hline(x1, x2, y, c, a) rect(x1, y, x2 - x1, 2, c, a) end

---------------------------------------------------------------- the phone in your hand, and our surface on it

local function phoneFind(ped)
    phoneEnt = nil
    local model = C.call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
    for _, name in ipairs({ "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }) do
        local e = C.call(name, "h->h", ped)
        if e and vise.native.handle_valid(e) then
            local m = C.call("ENTITY::GET_ENTITY_MODEL", "h->u32", e)
            if type(m) == "number" and m ~= 0 and m == model then
                phoneEnt = e
                return
            end
        end
    end
    findTries += 1
    if findTries == 20 then C.log("phone: could not find the phone in your hand; retrying phone lookup") end
end

local function giveBack()
    if rt < 0 then return end
    if rtWas > 0 and rtEnt and vise.native.handle_valid(rtEnt) then
        C.call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", rtEnt, 0, rtWas)
    end
    C.call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt)
    C.log("phone: screen given back (ours " .. rt .. ", phone's " .. rtWas .. ")")
    rt, rtWas, rtEnt = -1, -1, nil
end
M.giveBack = function(ctx) C = ctx; pcall(giveBack) end

---------------------------------------------------------------- data for the pages

local function dist(p)
    local me = C.S.pos
    if not me then return nil end
    local dx, dy = p.x - me.x, p.y - me.y
    return math.sqrt(dx * dx + dy * dy)
end
local function distText(m)
    if m == nil or m >= 1e9 then return "--" end
    if m < 1000 then return string.format("%.0f m", math.ceil(m)) end
    return string.format("%.1f km", m / 1000)
end

-- Read-only estimate for the v3 story record. Reserve two digits for
-- the day and one maximum-sized standard takeover. Never call save_set here.
local function storageHint()
    return C.space()
end

local cache = { at = -1 }
local function lists()
    local count = C.ownCount()
    if C.S.t - cache.at < 0.5 and cache.ownN == count and cache.owner == C.own and cache.size == #C.props and cache.revision==C.P.revision then return cache end
    cache.revision=C.P.revision
    cache.at, cache.ownN, cache.owner, cache.size = C.S.t, count, C.own, #C.props
    local shops, purchased, collected = 0,0,0
    local mine, sale, here = {}, {}, {}
    for _, p in ipairs(C.props) do
        local d = dist(p) or 1e9
        if p.game then
            shops = shops + 1
            if C.own[p.id] then purchased = purchased + 1 end
        end
        if C.own[p.id] then
            collected += C.got(p.id)
            table.insert(mine, { p = p, d = d })
        else
            table.insert(sale, { p = p, d = d })
        end
        if d <= C.BUY_NEAR then table.insert(here, { p = p, d = d }) end
    end
    table.sort(mine, function(a,b)
        local ar,br = C.rentOf(a.p),C.rentOf(b.p)
        if ar == br then return a.p.id < b.p.id end
        return ar > br
    end)
    local function byDistance(a,b)
        if a.d == b.d then return a.p.id < b.p.id end
        return a.d < b.d
    end
    table.sort(sale, byDistance)
    table.sort(here, byDistance)
    cache.shops,cache.purchased,cache.forSale = shops,purchased,#sale
    local offers = {}
    local budget=math.max(C.S.bank or 0,C.S.cash or 0)
    for _,e in ipairs(sale) do
        local affordable=false
        if M.sort==4 then
            local price=C.priceOf(e.p)
            affordable=price<=budget or (C.S.bank or 0)>=C.P.purchase(price,true)
        end
        if M.sort<=2 or (M.sort==3 and favorites[e.p.id]) or affordable then
            if M.sort==2 then e.yieldRate=C.rentOf(e.p)/math.max(1,C.priceOf(e.p)) end
            table.insert(offers,e)
        end
    end
    if M.sort==2 then
        table.sort(offers,function(a,b)
            if a.yieldRate==b.yieldRate then return byDistance(a,b) end
            return a.yieldRate>b.yieldRate
        end)
    end
    cache.matches=#offers
    while #offers>40 and M.sort~=3 do table.remove(offers) end
    cache.offers=offers
    cache.collected = collected
    cache.total,cache.paying = C.rentTotal()
    cache.bytes = count >= 50 and storageHint() or 0
    while #sale > 40 do table.remove(sale) end
    -- Keep payment selection on the business the user saw, not its volatile list index.
    if M.page==2 and cache.here and cache.here[M.sel[2]] then
        local selected=cache.here[M.sel[2]].p
        local nextIndex=nil
        for i,entry in ipairs(here) do
            if entry.p==selected then nextIndex=i break end
        end
        if nextIndex then M.sel[2]=nextIndex
        else
            M.ask=nil
            M.sel[2],M.method=1,"bank"
        end
    end
    cache.mine, cache.sale, cache.here = mine, sale, here
    cache.discover = #mine == 0
    cache.home = cache.discover and sale or mine
    -- Outside the purchase radius, Here is a route preview only.
    cache.around = #here > 0 and here or (sale[1] and {sale[1]} or {})
    if M.detail and (M.detailOwner ~= C.own or not C.findProp(M.detail)
        or M.preview == (C.own[M.detail] == true)) then
        M.detail, M.ask, M.preview, M.detailOwner = nil, nil, nil, nil
    end
    return cache
end

---------------------------------------------------------------- input (called every tick while the app is open)

local function pressed(key, pad)
    return pad and C.input.pad_just_pressed(pad)
end

local function key(button) return C.input.label(button) end
local function modKey(button) return C.input.chord(button) end

local function currentList(L)
    if M.page == 1 then return L.home end
    if M.page == 2 then return L.around end
    if M.page==4 then return {} end
    return L.offers
end

-- Only allow native accept fallback on non-financial screens. Source keys
-- are sampled by the core before it masks the stock phone controls.
function M.mapInput()
    if M.detail then return M.preview == true end
    return M.page == 3 or (M.page == 2 and cache.here and #cache.here == 0)
        or (M.page == 1 and cache.discover == true)
end

local gpsText = {
    wait = "Comprobando mapa...", ok = "Destino marcado",
    pin = "Pin creado. GPS sin confirmar", near = "Ya estás cerca del negocio",
    error = "Mapa sin confirmar. Reintenta"
}
local gpsTag = {wait="...",ok="GPS",pin="PIN",near="CERCA",error="REINTENTAR"}
local function status(p)
    local r = C.nav.current
    if not r or not p or r.p.id ~= p.id then return nil end
    return r.state
end
local function colorOf(state)
    if state=="ok" or state=="near" then return GREEN end
    if state=="error" then return RED end
    return state and GOLD or MUTED
end
local function routeButton(p)
    local state = status(p)
    if not state then return T("Marcar en el mapa"),WHITE end
    return T(gpsText[state]),colorOf(state)
end

local function mark(p)
    M.ask = nil
    if p and not C.own[p.id] then
        M.destination = {id=p.id, owner=C.own}
        C.waypoint(p,C.phone.action)
    end
end

local function shortfall(p)
    local balance = C.S[account()]
    if type(balance) ~= "number" then return nil end
    return math.max(0, charge(p) - balance)
end

local function investment(p)
    local price, got = C.P.cost(C.priceOf(p),C.P.entries[p.id]), C.got(p.id)
    local ratio = math.min(1,got / math.max(1,price))
    if got >= price then return T("Beneficio en rentas"),C.money(got-price),ratio end
    local days = math.ceil((price-got) / math.max(1,C.grossOf(p)))
    return string.format(T("Recuperado %d%%"), math.floor(100*ratio)), days .. (days == 1 and (" "..T("cobro más")) or (" "..T("cobros más"))),ratio
end

local function closeDetail()
    M.detail, M.ask, M.preview, M.detailOwner = nil, nil, nil, nil
end

-- Focus the chosen listing by id, even when several businesses share an address.
-- This transition never arms a purchase. Only a fresh input in Here can do that.
local function showPayment(p)
    if C.own[p.id] or (dist(p) or math.huge) > C.BUY_NEAR then return false end
    cache.at = -1
    for i,entry in ipairs(lists().here) do
        if entry.p.id == p.id then
            closeDetail()
            M.page, M.sel[2], M.method, M.destination = 2, i, "bank", nil
            C.pay.refresh()
            return true
        end
    end
    return false
end

function M.arrival(ctx)
    init(ctx)
    local target = M.destination
    if not target then return end
    local p = target.owner == C.own and C.findProp(target.id)
    if not p or C.own[p.id] then M.destination = nil return end
    showPayment(p)
end

local function selectOffer(p,action)
    if action == "pago" then return end
    if action == "Enter" or action == "X/Square" or action == "A/Cross" then
        if showPayment(p) then return end
    end
    mark(p)
end

function M.input(ctx)
    init(ctx)
    local action = C.phone.action
    local option = action=="pago" or action=="A/Cross"
    if action=="lang" or (M.page==4 and option) then
        C.setLocale(C.I.next())
        cache.at=-1
        return false
    end
    if action=="fav" then
        M.ask=nil
        local item=cache.offers and cache.offers[M.sel[3]]
        if M.page==3 and item and not M.detail then
            local id=item.p.id
            favorites[id]=not favorites[id] or nil
            local ids={}
            for key in pairs(favorites) do table.insert(ids,tostring(key)) end
            table.sort(ids)
            pcall(vise.storage.set,"lp_favorites",table.concat(ids,","))
            cache.at=-1
            if M.sort==3 then M.sel[3]=math.max(1,M.sel[3]-1) end
        end
        return false
    end
    if M.page==3 and action=="pago" then
        M.sort=M.sort%#filters+1
        M.sel[3],M.ask,cache.at=1,nil,-1
        C.pay.refresh()
        return false
    end
    if action=="pago" and M.page==1 and not M.detail then return false end
    local ok = action ~= nil
    -- Only the original two actions can confirm purchases/sales.
    local financial = action == "Enter" or action == "X/Square"
    if ok then
        C.log("LP050 boton=" .. action .. " pagina=" .. M.page ..
            " ficha=" .. tostring(M.detail or "-"))
    end
    local back = pressed("BACKSPACE", "B")
    if back then
        if M.detail then closeDetail() return true end
        return false
    end
    -- The mobile and compact views share one list and selection. Do not
    -- turn a key press for a displayed route into a purchase after moving.
    local shown = M.page == 3 and cache.owner == C.own and cache.offers and cache.offers[M.sel[3]]
    local previous = M.page == 2 and cache.around and cache.around[M.sel[2]]
    local routeOnly = M.page == 2 and cache.here and #cache.here == 0
    if ok and M.page == 2 then cache.at = -1 end
    local L = lists()
    if M.ask and (C.S.t >= M.ask.untilT or M.ask.owner ~= C.own) then M.ask = nil end
    if M.detail then
        if not ok then return false end
        local p = C.findProp(M.detail)
        if not p or M.detailOwner ~= C.own then closeDetail() return false end
        if M.preview then
            if C.own[p.id] then closeDetail() else selectOffer(p,action) end
        elseif not C.own[p.id] then
            closeDetail()
        elseif option then
            M.action=M.action%3+1
            M.ask=nil
        elseif not financial or C.pastDue(p) or not C.pay.allowed() then
            M.ask=nil
        else
            local q=quote(p)
            if not q then M.ask=nil return false end
            if M.ask and M.ask.what=="manage" and M.ask.id==p.id then
                local previousQ=M.ask.q
                M.ask=nil
                if previousQ.action==q.action and C.manage(p,previousQ) then
                    cache.at=-1
                    if q.action=="sell" then closeDetail() M.sel[1]=1 end
                end
            else
                M.ask={what="manage",id=p.id,owner=C.own,q=q,untilT=C.S.t+C.CONFIRM}
            end
        end
        return false
    end
    local lr = (pressed("RIGHT", "DPAD_RIGHT") and 1) or (pressed("LEFT", "DPAD_LEFT") and -1) or 0
    if lr ~= 0 then
        M.page = (M.page - 1 + lr) % #M.TABS + 1
        M.ask = nil
        return false
    end
    local list = currentList(L)
    local n = #list
    if n == 0 then M.sel[M.page] = 1 M.ask = nil return false end
    local i = math.clamp(M.sel[M.page], 1, n)
    local ud = (pressed("DOWN", "DPAD_DOWN") and 1) or (pressed("UP", "DPAD_UP") and -1) or 0
    if ud ~= 0 then
        M.sel[M.page] = (i - 1 + ud) % n + 1
        M.ask = nil
        return false
    end
    M.sel[M.page] = i
    local p = list[i].p
    if M.ask and (M.ask.id ~= p.id or #L.here == 0 or M.ask.method ~= M.method
        or M.ask.price ~= C.priceOf(p) or shortfall(p) ~= 0 or not C.pay.allowed()) then M.ask = nil end
    if not ok then return false end
    if M.page == 1 then
        if L.discover and financial and showPayment(p) then
            return false
        elseif L.discover and action == "teclado-X" then
            mark(p)
        else
            M.action=1
            M.detail, M.ask, M.preview, M.detailOwner = p.id, nil, L.discover, C.own
        end
    elseif M.page == 3 then
        if shown and shown.p == C.findProp(shown.p.id) then selectOffer(shown.p,action) end
    elseif not previous or previous.p.id ~= p.id or routeOnly ~= (#L.here == 0) then
        M.ask = nil
    elseif #L.here == 0 then
        if action ~= "pago" then mark(p) end
    elseif (action == "pago" or action == "A/Cross") and not C.own[p.id] then
        M.ask = nil
        M.method = methods[M.method]
        C.pay.refresh()
    elseif not financial then
        M.ask = nil
        if action == "teclado-X" and not C.own[p.id] then mark(p) end
    elseif C.own[p.id] or (dist(p) or math.huge) > C.BUY_NEAR or shortfall(p) ~= 0 or not C.pay.allowed() then
        M.ask = nil
        local allowed,reason=C.pay.allowed()
        local missing=shortfall(p)
        if C.own[p.id] then reason=T("Ya es tuya")
        elseif (dist(p) or math.huge)>C.BUY_NEAR then reason=T("Comprar a menos de").." "..C.BUY_NEAR.." m"
        elseif allowed then
            reason=missing and T("Te faltan").." "..C.money(missing) or T("Saldo no disponible")
            reason=reason.." / "..modKey("A").." "..T("Cambiar pago")
        end
        C.tell(reason,4)
        C.log("LP073 blocked id="..p.id.." method="..M.method)
    elseif M.ask and M.ask.what == "buy" and M.ask.id == p.id then
        M.ask = nil
        C.buy(p,M.method)
        if C.own[p.id] then
            M.sel[1] = 1
            if status(p) then C.nav.clear() end
            if M.destination and M.destination.id == p.id then M.destination = nil end
            cache.at = -1
        end
    else
        C.S.msg=nil
        C.log("LP073 confirm id="..p.id.." method="..M.method)
        M.ask = {what="buy", id=p.id, owner=C.own, method=M.method,
            price=C.priceOf(p), untilT=C.S.t+C.CONFIRM}
    end
    return false
end

---------------------------------------------------------------- pages

local function header()
    rect(0, 0, CW, 96, PANEL, 1)
    font(25, "bold")
    text(24, 22, fit(T("Propiedades"),210), WHITE)
    local method = M.page == 2 and account() or "bank"
    local bank = C.pay.names[method] .. " " .. (C.S[method] and C.money(C.S[method]) or "--")
    font(18)
    if tw(bank) > CW - 235 then font(15) end
    textR(CW - 24, 30, bank, GREEN)
    local tabW = CW / #M.TABS
    for i, name in ipairs(M.TABS) do
        local x = (i - 1) * tabW
        font(17, i == M.page and "bold" or "plain")
        textC(x, tabW, 66, fit(T(name),tabW-6), i == M.page and WHITE or MUTED)
        if i == M.page then rect(x + 24, 90, tabW - 48, 4, GOLD, 1) end
    end
    hline(0, CW, 96, BORDER, 1)
end

local function footer(hint)
    local r = C.nav.current
    if r and C.S.t-r.since < 3.5 and not M.ask and not M.detail and
        (M.page==3 or (M.page==1 and cache.discover) or (M.page==2 and #cache.here==0)) then
        rect(0,CH-52,CW,52,PANEL,1)
        hline(0,CW,CH-52,BORDER,1)
        font(16,"bold")
        textC(0,CW,CH-34,fit(T(gpsText[r.state]) .. " / " .. C.pname(r.p),CW-28),colorOf(r.state))
        return
    end
    rect(0, CH - 52, CW, 52, PANEL, 1)
    hline(0, CW, CH - 52, BORDER, 1)
    font(16)
    if tw(hint) > CW - 24 then font(15) end
    textC(0, CW, CH - 34, fit(hint,CW-24), MUTED)
end

local function scrollList(list, sel, y0, y1, rowH, draw)
    sel = math.clamp(sel,1,math.max(1,#list))
    local fitN = math.clamp(math.floor((spriteLimit - spriteCount - 58) / 75), 1, 4)
    fitN = math.min(fitN, math.max(1, math.floor((y1 - y0) / rowH)))
    local step = math.min(134, math.floor((y1 - y0) / fitN))
    local first = math.clamp(sel - math.floor(fitN / 2), 1, math.max(1, #list - fitN + 1))
    clip = { 0, y0, CW, y1 - y0 }
    for i = first, math.min(#list, first + fitN - 1) do
        draw(list[i], i == sel, y0 + (i - first) * step, step)
    end
    clip = nil
    if #list > fitN then
        font(14)
        textR(CW - 16, y1 + 4, sel.."/"..#list, DIM)
    end
end

local function kv(y, k, v, vc)
    font(20)
    text(32, y, k, MUTED)
    local room = CW - 84 - tw(k)
    font(20, "bold")
    if tw(v) > room then font(17,"bold") end
    textR(CW - 32, y, fit(v,room), vc or WHITE)
    hline(32, CW - 32, y + 34, PANEL2, 1)
end

-- Give the empty portfolio a useful first screen. The header only
-- reports real earnings. Rows below it show offers, never fictional assets.
local function discover(L)
    font(18,"bold")
    text(24, 232, T("Cerca de ti"), WHITE)
    font(16)
    textR(CW-24,234,T("Precio / renta"), MUTED)
    if #L.sale == 0 then
        textC(0,CW,324,T("No hay negocios disponibles."),MUTED)
        footer(C.input.navigation().." / "..key("B"))
        return
    end
    scrollList(L.sale,M.sel[1],264,CH-80,85,function(e,on,y,step)
        local p = e.p
        rect(16,y,CW-32,step-10,on and PANEL2 or PANEL,1)
        if on then rect(16,y,5,step-10,GOLD,1) end
        y += math.floor((step-85)/2)
        font(20,"bold")
        local price = C.money(C.priceOf(p))
        text(34,y+13,fit(C.pname(p),CW-86-tw(price)),WHITE)
        textR(CW-34,y+13,price,GOLD)
        font(16)
        local rent = C.money(C.rentOf(p)) .. (" "..T("al día"))
        local location = distText(e.d)
        local state = status(p)
        if state then location = T(gpsTag[state]) .. " / " .. location end
        text(34,y+45,fit(location,CW-86-tw(rent)),colorOf(state))
        textR(CW-34,y+45,rent,GREEN)
    end)
    local row=L.sale[M.sel[1]]
    footer(modKey("X").." / "..(row and row.d<=C.BUY_NEAR and T("Ver pagos") or T("Ver ficha")))
end

local function mine(L)
    -- An occupied business remains owned even if its rent is suspended.
    local total, paying = L.total,L.paying
    local n, gotAll = #L.mine,L.collected
    rect(16, 112, CW - 32, 104, PANEL2, 1)
    font(18)
    text(32, 124, string.format(T("Negocios %d/%d"), L.purchased, L.shops), MUTED)
    local extras = n - L.purchased
    if extras > 0 then textR(CW - 32,124,(T("Otros:").." ") .. extras,MUTED) end
    font(28, "bold")
    text(32, 150, C.money(total), GREEN)
    font(18)
    textR(CW - 32, 158, T("al día"), MUTED)
    if n > paying then text(32,185,(T("Impago:").." ") .. (n-paying),RED) end
    textR(CW - 32, 185, (T("Cobrado:").." ") .. C.money(gotAll), MUTED)
    rect(16,214,CW-32,3,BORDER,1)
    if L.purchased > 0 and L.shops > 0 then
        rect(16,214,(CW-32)*L.purchased/L.shops,3,GOLD,1)
    end
    local y0 = 232
    if L.bytes >= 3481 then
        font(17, "bold")
        local warn = L.bytes >= 4096 and T("El próximo cobro podría no guardarse.") or T("Queda poco espacio para guardar los cobros.")
        text(24,231,fit(warn,CW-48), L.bytes >= 4096 and RED or GOLD)
        y0 = 265
    end
    if n == 0 then discover(L) return end
    scrollList(L.mine, M.sel[1], y0, CH - 80, 76, function(e, on, y, step)
        local p = e.p
        rect(16, y, CW - 32, step-10, on and PANEL2 or PANEL, 1)
        if on then rect(16, y, 5, step-10, GOLD, 1) end
        y += math.floor((step-76)/2)
        font(20, "bold")
        text(34, y + 12, fit(C.pname(p), CW - 210), WHITE)
        font(16)
        text(34, y + 42, fit(C.about(p), CW - 210), MUTED)
        local due = C.pastDue and C.pastDue(p)
        font(20, "bold")
        textR(CW - 34, y + 12, C.money(due and 0 or C.rentOf(p)), due and RED or GREEN)
        font(16)
        textR(CW - 34, y + 42, due and T("IMPAGO") or T("al día"), due and RED or MUTED)
    end)
    footer(key("LT").." + "..key("X").." / "..key("B"))
end

local function mineDetail()
    local p = C.findProp(M.detail)
    if not p or not C.own[p.id] then closeDetail() return end
    font(18)
    text(24, 116, T("< Volver (B)"), MUTED)
    font(28, "bold")
    text(24, 150, fit(C.pname(p), CW - 48), WHITE)
    font(18)
    text(24, 190, fit(C.about(p), CW - 48), MUTED)
    local due = C.pastDue and C.pastDue(p)
    local entry = C.P.entries[p.id]
    local q,action=quote(p)
    local y=224
    kv(y,T("Inversión"),C.money(C.P.cost(C.priceOf(p),entry))) y+=44
    kv(y,T("Nivel"),(entry and entry.level or 0).." / 3") y+=44
    kv(y,T("Renta neta"),due and T("Impago") or C.money(C.rentOf(p)),due and RED or GREEN) y+=44
    kv(y,T("Rentas brutas"),C.money(C.got(p.id))) y+=44
    kv(y,T("Deuda"),C.money(entry and entry.debt or 0),GOLD) y+=44
    local label,value,ratio=investment(p)
    kv(y,label,value,GREEN)
    rect(32,y+35,CW-64,5,PANEL2,1)
    if ratio>0 then rect(32,y+35,(CW-64)*ratio,5,GREEN,1) end
    y+=56
    if q and action=="loan" then
        kv(y,T("Deuda con 10%"),C.money(q.entry.debt),GOLD)
    elseif q and action=="upgrade" then
        local gross=C.P.gross(p.rent or C.grossOf(p)*5/(5+q.entry.level-1),q.entry)
        kv(y,T("Nueva renta"),C.money((C.P.net(gross,q.entry))),GREEN)
    elseif action=="sell" then
        kv(y,T("Venta base"),C.money(math.floor(C.priceOf(p)/2)))
    else kv(y,T("Dirección"),C.addr(p) or "--") end
    font(17,"bold")
    textC(0,CW,596,fit(modKey("A").." / "..T("Cambiar acción"),CW-44),GOLD)
    font(16)
    local note = action=="sell" and T("50% menos deuda") or (action=="upgrade" and T("+20% de renta base") or T("Cuota del 50% de la renta"))
    textC(0,CW,641,fit(note,CW-40),MUTED)
    rect(32,CH-140,CW-64,64,M.ask and ORANGE or PANEL2,1)
    font(20,"bold")
    textC(32,CW-64,CH-122,fit(actionLabel(p,q,action),CW-80),WHITE)
    footer(modKey("X").." x2 / "..modKey("B"))
end

local function paymentPicker(p)
    font(16,"bold")
    local bank = M.method=="bank" and C.pay.buck
    text(32,525,bank and "BuckMe" or T("PAGO"),MUTED)
    textR(CW-32,525,modKey("A"),GOLD)
    local w=(CW-80)/3
    for i,method in ipairs({"bank","cash","mortgage"}) do
        local x=32+(i-1)*(w+8)
        local selected=M.method==method
        local amount=C.S[method]
        if method=="mortgage" then amount=C.P.purchase(C.priceOf(p),true) end
        rect(x,551,w,78,selected and PANEL2 or PANEL,1)
        if selected then rect(x,551,w,4,GOLD,1) end
        font(16,"bold")
        textC(x,w,565,fit(C.pay.names[method],w-6),selected and GOLD or MUTED)
        font(15,"bold")
        textC(x,w,594,fit(amount and C.money(amount) or "--",w-4),amount and WHITE or MUTED)
    end
    if M.method=="mortgage" then
        local _,e=charge(p)
        font(15)
        textC(0,CW,641,fit(T("Deuda con 10%").." "..C.money(e.debt).." / "..T("Renta diaria").." -50%",CW-36),GOLD)
    end
end

local function offerHint(d)
    if d and d <= C.BUY_NEAR then return modKey("X").." / "..T("Ver pagos") end
    return modKey("X").." GPS / 25 m"
end

-- Preview offers either open the payment picker or mark a route.
local function offer(p,d,preview,count)
    local yours = C.own[p.id]
    local far = not d or d > C.BUY_NEAR
    local missing = shortfall(p)
    local price = C.money(C.priceOf(p))
    local due = C.pastDue and C.pastDue(p)
    font(16,"bold")
    if preview then
        text(24,112,T("< Volver"),MUTED)
        textR(CW-24,112,T("En venta"),GOLD)
    elseif far then
        text(24,112,T("Negocio en venta más cercano"),GOLD)
    elseif count > 1 then
        textR(CW-24,112,M.sel[2].."/"..count,MUTED)
    else
        text(24,112,yours and T("En propiedad") or T("Aquí"),GOLD)
    end
    font(28,"bold")
    text(24,144,fit(firstChars(C.pname(p),26),CW-48),WHITE)
    font(18)
    text(24,184,fit(firstChars(C.about(p),29),CW-48),MUTED)
    local y = 230
    local diff=C.priceOf(p)-C.basePrice(p)
    if diff~=0 and not yours then price=price.." ("..(diff>0 and "+" or "")..math.round(100*diff/C.basePrice(p)).."%)" end
    kv(y,T("Precio"),price,GOLD); y += 48
    kv(y,T("Renta diaria"),due and T("Impago") or C.money(C.rentOf(p)),due and RED or GREEN); y += 48
    local _,planned=charge(p)
    local days=math.ceil((C.priceOf(p)+(not preview and not yours and not far and planned.fees or 0))/math.max(1,C.grossOf(p)))
    kv(y, T("Amortización"), days == 1 and T("1 día") or string.format(T("%d días"), days)); y += 48
    local route = preview or far
    if route or yours then
        kv(y,T("Dirección"),C.addr(p) or T("Sin calle cercana")); y+=48
        kv(y,T("Distancia"),distText(d)); y+=48
    else
        if M.method=="mortgage" then kv(y,T("Entrada").." 25%",C.money((charge(p))),GOLD)
        else kv(y,T("Distancia"),distText(d)) end
        y+=52
    end
    local allowed, reason = C.pay.allowed()
    if not yours and not route then
        paymentPicker(p)
        if missing == nil then kv(y,T("Saldo"),T("No disponible"),MUTED)
        elseif missing > 0 then kv(y,T("Te faltan"),C.money(missing),GOLD)
        else kv(y,T("Tras la compra"),C.money(C.S[account()]-charge(p)),GREEN) end
    end
    local asking = M.ask and M.ask.what == "buy" and M.ask.id == p.id
    local button, hint, tint = "", C.input.navigation().." / "..key("B"), WHITE
    if yours then
        button,tint = T("Ya es tuya"),GREEN
    elseif route then
        font(18)
        if far then
            textC(0,CW,568,T("Comprar a menos de").." "..C.BUY_NEAR.." m",MUTED)
            button,tint = routeButton(p)
            hint = modKey("X").." / "..modKey("B")
        else
            button,tint = T("Ver formas de pago"),GREEN
            hint = offerHint(d)
        end
    elseif not allowed then
        button,tint = reason,RED
    elseif missing == nil or missing > 0 then
        button = missing == nil and T("No disponible") or T("Saldo insuficiente")
        tint = GOLD
        hint = modKey("A").." / "..T("Cambiar pago")
    else
        button = (asking and T("Confirmar") or T("Comprar")) .. " / " .. C.pay.names[M.method] .. " / " .. C.money((charge(p)))
        hint = asking and modKey("X").." / "..T("Confirmar compra") or modKey("X").." x2"
        if asking then
            font(17,"bold")
            textC(0,CW,679,math.max(0,math.ceil(M.ask.untilT-C.S.t)) .. " s",GOLD)
        end
    end
    rect(32,CH-140,CW-64,64,asking and ORANGE or PANEL2,1)
    font(22,"bold")
    if tw(button) > CW-88 then font(18,"bold") end
    textC(32,CW-64,CH-122,fit(button,CW-88),tint)
    footer(hint)
end

local function here(L)
    local e = L.around[M.sel[2]] or L.around[1]
    if not e then
        font(20,"bold")
        textC(0,CW,225,L.forSale == 0 and T("No quedan negocios en venta.") or T("Sin negocios cercanos"),WHITE)
        footer(C.input.navigation().." / "..key("B"))
        return
    end
    offer(e.p,e.d,false,#L.here)
end

local function forSale(L)
    font(16)
    text(24,112,"O / "..T(filters[M.sort]),GOLD)
    textR(CW-24,112,modKey("Y").." "..T("Favoritos"),MUTED)
    if #L.offers==0 then
        textC(0,CW,238,T("Sin resultados"),WHITE)
    else
        scrollList(L.offers,M.sel[3],153,CH-84,76,function(e,on,y,step)
            local p=e.p
            rect(16,y,CW-32,step-10,on and PANEL2 or PANEL,1)
            if on then rect(16,y,5,step-10,GOLD,1) end
            y+=math.floor((step-76)/2)
            font(19,"bold")
            local name=(favorites[p.id] and "* " or "")..C.pname(p)
            text(34,y+12,fit(firstChars(name,23),CW-195),WHITE)
            textR(CW-34,y+12,C.money(C.priceOf(p)),GOLD)
            font(16)
            local rate=string.format("%.2f%%",100*C.rentOf(p)/C.priceOf(p))
            text(34,y+42,rate.." / "..T("al día"),GREEN)
            local state=status(p)
            textR(CW-34,y+42,fit((state and (T(gpsTag[state]).." ") or "")..distText(e.d),155),colorOf(state))
        end)
    end
    local pick = L.offers[M.sel[3]]
    footer(pick and offerHint(pick.d) or key("LT").." + "..key("X").." GPS / "..key("A"))
end

local function balance()
    font(19,"bold")
    text(24,122,T("Historial diario"),WHITE)
    font(16)
    textR(CW-24,124,T("Bruto / Neto"),MUTED)
    if #C.P.history==0 then textC(0,CW,225,T("Sin cobros todavía"),MUTED) end
    for i,h in ipairs(C.P.history) do
        local y=167+(i-1)*76
        rect(16,y,CW-32,65,PANEL,1)
        font(17,"bold")
        text(32,y+21,T("Día").." "..h.day,WHITE)
        font(16)
        textR(CW-32,y+21,fit(C.money(h.gross).." / "..C.money(h.net),CW-160),GREEN)
    end
    local debt=0
    for _,e in pairs(C.P.entries) do debt+=e.debt end
    kv(570,T("Deuda"),C.money(debt),GOLD)
    kv(624,T("Renta neta"),C.money((C.rentTotal())),GREEN)
    rect(24,703,CW-48,68,PANEL2,1)
    font(20,"bold")
    textC(0,CW,724,modKey("RS").." "..C.I.name(),GOLD)
    footer(T("Cambiar idioma").." / "..modKey("RS"))
end

-- Compact views share selection, transaction prompts and cache with M.input.
function M.compact(ctx)
    init(ctx)
    local L = lists()
    local rows = {}
    local function add(s,c)
        c = c or WHITE
        table.insert(rows,{firstChars(s, 39),c[1],c[2],c[3]})
    end
    local list = currentList(L)
    local k = math.clamp(M.sel[M.page],1,math.max(1,#list))
    local p = M.detail and C.findProp(M.detail) or (list[k] and list[k].p)
    add(T("Propiedades").."   "..T("Banco").." " .. (C.S.bank and C.money(C.S.bank) or "--"),GOLD)
    if M.page == 1 and not M.detail then
        add(string.format(T("Negocios %d/%d"),L.purchased,L.shops),WHITE)
        if L.bytes >= 3481 then add(T("Poco espacio para guardar cobros"),GOLD) end
    end
    add("< " .. T(M.TABS[M.page]) .. " >   " .. (#list == 0 and "0" or (k .. "/" .. #list)),MUTED)
    if M.page==3 then add(modKey("A").." "..T(filters[M.sort]).." / "..key("Y"),GOLD) end
    if M.page==4 then
        add(T("Historial diario").." / "..T("Bruto / Neto"))
        for _,h in ipairs(C.P.history) do add(T("Día").." "..h.day.."  "..C.money(h.gross).." / "..C.money(h.net),GREEN) end
        if #C.P.history==0 then add(T("Sin cobros todavía")) end
        local debt=0
        for _,e in pairs(C.P.entries) do debt+=e.debt end
        add(T("Deuda").." "..C.money(debt),GOLD)
        add(modKey("RS").." "..C.I.name(),GOLD)
    elseif p then
        add((favorites[p.id] and "* " or "")..C.pname(p))
        if M.page==3 then add(string.format("%.2f%%",100*C.rentOf(p)/C.priceOf(p)).." / "..T("al día")) end
        add((C.own[p.id] and T("Tuya") or (T("Precio").." ") .. C.money(C.priceOf(p))) .. "   " .. distText(dist(p)))
        local due = C.pastDue and C.pastDue(p)
        add(due and T("IMPAGO") or ((T("Al día").." ") .. C.money(C.rentOf(p))),due and RED or GREEN)
        if M.detail and M.preview then
            add(C.addr(p) or T("Sin dirección"))
            add(offerHint(dist(p)),GOLD)
        elseif M.detail then
            add(C.addr(p) or T("Sin dirección"))
            add((T("Cobrado").." ") .. C.money(C.got(p.id)))
            local label,value = investment(p)
            add(label .. " / " .. value,GREEN)
            local q,action=quote(p)
            local entry=C.P.entries[p.id]
            add(T("Nivel").." "..(entry and entry.level or 0).."/3   "..T("Deuda").." "..C.money(entry and entry.debt or 0))
            if q and action=="loan" then add(T("Deuda con 10%").." "..C.money(q.entry.debt)) end
            if action=="loan" or action=="repay" then add(T("Cuota del 50% de la renta")) end
            add(modKey("A").." / "..T("Cambiar acción"),MUTED)
            add(actionLabel(p,q,action),GOLD)
        elseif M.page == 1 then add(L.discover and ((status(p) and T(gpsText[status(p)])) or modKey("X").." / "..((dist(p) or math.huge)<=C.BUY_NEAR and T("Ver pagos") or T("Ver ficha"))) or modKey("X").." / "..T("Ver detalles"),GOLD)
        elseif M.page == 2 then
            local missing = shortfall(p)
            if C.own[p.id] then add(T("Ya es tuya"),GREEN)
            elseif #L.here == 0 then add(offerHint(dist(p)),GOLD)
            else
                local allowed, reason = C.pay.allowed()
                add((T("Efectivo").." ") .. (C.S.cash and C.money(C.S.cash) or "--"))
                add(modKey("A").." >".." "..(M.method=="bank" and C.pay.buck and "BuckMe" or C.pay.names[M.method]),GOLD)
                if M.method=="mortgage" then
                    local cost,e=charge(p)
                    add(T("Entrada").." "..C.money(cost))
                    add(T("Deuda con 10%").." "..C.money(e.debt))
                    add(T("Cuota del 50% de la renta"))
                end
                if not allowed then add(reason,RED)
                elseif missing == nil then add(T("Saldo no disponible"),MUTED)
                elseif missing > 0 then add((T("Te faltan").." ") .. C.money(missing),GOLD)
                else
                    add((T("Tras la compra").." ") .. C.money(C.S[account()]-charge(p)),GREEN)
                    add(M.ask and modKey("X").." / "..T("Confirmar compra") or modKey("X").." x2",GOLD)
                end
            end
        else add(offerHint(dist(p)),GOLD) end
    elseif M.page == 1 then add(T("Aún no tienes propiedades"))
    elseif M.page == 2 then add(T("Sin negocios cercanos"))
    else add(T("Sin resultados")) end
    if C.S.msg and C.S.t < C.S.msgUntil then add(C.S.msg,GREEN) end
    add(M.detail and modKey("B").." "..T("Volver") or C.input.navigation(),MUTED)
    add(key("LT").." + "..key("X").." / "..key("A").." / "..key("B"),MUTED)
    add(key("LT").." + "..key("RS").." / "..key("Y"),MUTED)
    return rows
end

---------------------------------------------------------------- every tick: put the page on the phone

function M.screenStep(ctx, ped, open)
    init(ctx)
    spriteCount, M.overLimit = 0, false
    local r = C.nav.current
    M.wp = r and r.state=="ok" and r.p.id or nil
    if open then once("patch04", "LP04 interfaz 0.7.3 activa") end
    if not open then
        if M.wasOpen then
            M.wasOpen, M.live = false, false
            closeDetail()
            giveBack()
            phoneEnt = nil
        end
        return
    end
    if not M.wasOpen then
        cache.at = -1
        M.wasOpen, findTries, screenFails, M.nextFind = true, 0, 0, 0
        if atlasTries == 5 and C.S.t >= atlasNext then atlasTries = 0 end
    end
    if type(vise.native.handle_valid) ~= "function" then
        M.live = false
        once("noHandle","LP04 falta native.handle_valid para el movil")
        return
    end
    loadAtlas()
    if not (open and atlas and screenFails < 3 and ped) then
        M.live = false
        giveBack()
        if not open then M.detail, M.ask = nil, nil end
        return
    end
    if phoneEnt == nil or not vise.native.handle_valid(phoneEnt) then
        if C.S.t < (M.nextFind or 0) then M.live = false return end
        M.nextFind = C.S.t + (findTries >= 20 and 0.5 or 0.05)
        phoneFind(ped)
        if phoneEnt == nil then M.live = false return end
    end
    if rt < 0 then
        local id = C.call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", SW, SH, 28, false)
        if type(id) ~= "number" or id < 0 then
            screenFails += 1
            C.log("phone: no surface for the phone screen (" .. tostring(id) .. "); retry pending")
            M.live = false
            return
        end
        rt = id
        C.log("phone: surface " .. id .. " made for the phone screen")
    end
    local now = C.call("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", phoneEnt, 0)
    if rtEnt ~= phoneEnt and type(now) == "number" and now < 0 then
        phoneEnt = nil -- not the phone in your hand; look again next tick
        findTries += 1
        M.live = false
        return
    end
    if rtEnt ~= phoneEnt or (type(now) == "number" and now ~= rt) then
        if type(now) == "number" and now ~= rt and now > 0 then rtWas = now
        elseif rtEnt ~= phoneEnt then rtWas = -1 end
        local _,attachErr = C.call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", phoneEnt, 0, rt)
        if attachErr then error(tostring(attachErr)) end
        if rtEnt ~= phoneEnt then C.log("phone: surface " .. rt .. " put on the phone (it had " .. tostring(now) .. ")") end
        rtEnt = phoneEnt
    end
    C.call("TXD::REQUEST_STREAMED_TXD", "u64->", BOX_DICT)
    C.call("TXD::REQUEST_STREAMED_TXD", "u64->", atlas.key)
    local _, bindErr = C.call("HUD::SET_TEXT_RENDER_ID", "i32->", rt)
    if bindErr then error(tostring(bindErr)) end
    local ok, err = pcall(function()
        rect(0, 0, CW, CH, BG, 1)
        local L = lists()
        header()
        if M.page == 1 then
            if M.detail and M.preview then
                local p = C.findProp(M.detail)
                if p and not C.own[p.id] then offer(p,dist(p),true,1)
                else closeDetail() mine(L) end
            elseif M.detail then mineDetail() else mine(L) end
        elseif M.page == 2 then here(L)
        elseif M.page==3 then forSale(L) else balance() end
    end)
    clip = nil
    C.call("HUD::SET_TEXT_RENDER_ID", "i32->", 1)
    if not ok then
        screenFails += 1
        C.log("phone: drawing the page failed: " .. tostring(err))
        M.live = false
        giveBack()
        return
    end
    if spriteCount > spriteLimit then
        once("budget","LP051 vista compacta por limite de sprites")
        M.live, M.overLimit = false, true
        giveBack()
        return
    end
    M.live = true
    once("drawn", "phone: Properties app drawn on the phone's own screen")
end

---------------------------------------------------------------- messages: big, in the middle, game font

-- lines: { text, size (fraction of screen height), colour }; drawn from on_tick on the screen (render id 1).
function M.bigText(ctx, list, yFrac)
    init(ctx)
    if not atlas then return false end
    -- Keep the passive proximity caption off the phone. Transaction
    -- confirmations and alerts must still be shown.
    if #list == 1 and list[1][1] == C.S.infoLine then
        if M.live then return true end
        local name,rent = string.match(list[1][1], "^(.-) is yours%. Rent: (.-) every game day%.$")
        if name then
            list = {{name .. " / " .. T("Renta diaria") .. " " .. rent, list[1][2], list[1][3]}}
        end
    end
    -- Let the HUD show long alerts instead of clipping the confirmation.
    local chars = 0
    for _,item in ipairs(list) do chars += #item[1] end
    if spriteCount + chars > spriteLimit then return false end
    local passes = spriteCount + chars * 5 <= spriteLimit and 5 or 1
    local vw, vh = C.S.view.w, C.S.view.h
    local fg = faces.bold or faces.plain
    local function sp(t, x, y, w, h, c, a, u1, v1, u2, v2)
        C.call("GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV", "u64,i32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->",
            atlas.key, t, (x + w / 2) / vw, (y + h / 2) / vh, w / vw, h / vh, 0,
            math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), a, u1, v1, u2, v2)
    end
    local y = vh * yFrac
    for _, item in ipairs(list) do
        local px = vh * item[2]
        local k = px / fg.size
        local function wOf(t)
            local w = 0
            for _,b in nextChar, t, 0 do local gl = glyph(fg,b); if gl then w += gl[6] * k end end
            return w
        end
        local rows, cur = {}, ""
        for word in string.gmatch(item[1], "%S+") do
            local t = cur == "" and word or cur .. " " .. word
            if cur ~= "" and wOf(t) > vw * 0.6 then table.insert(rows, cur); cur = word else cur = t end
        end
        table.insert(rows, cur)
        local lh = px * 1.3
        local o = px * 0.06
        for pass = 6 - passes, 5 do
            local ox = pass < 5 and (pass % 2 * 2 - 1) * o or 0
            local oy = pass < 5 and (pass > 2 and o or -o) or 0
            local col = pass < 5 and { 0, 0, 0 } or item[3]
            for i, l in ipairs(rows) do
                local x, yy = vw / 2 - wOf(l) / 2 + ox, y + (i - 1) * lh + oy
                for _,cp in nextChar, l, 0 do
                    local gl = glyph(fg,cp)
                    if gl then
                        if gl[3] > 0 then
                            sp(atlasTex, x + gl[5] * k, yy, gl[3] * k, gl[4] * k, col, pass < 5 and 220 or 255,
                                gl[1] / atlas.width, gl[2] / atlas.height, (gl[1] + gl[3]) / atlas.width, (gl[2] + gl[4]) / atlas.height)
                        end
                        x += gl[6] * k
                    end
                end
            end
        end
        y += #rows * lh + px * 0.4
    end
    once("big", "messages now drawn in the game's bold font in the middle of the screen")
    return true
end

return M
