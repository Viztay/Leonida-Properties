"""Run with python test_mod.py [path-to-luau]. No game files are used."""
from pathlib import Path
import json
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parent
translations = (root / "rent_locale.luau").read_text("utf8")
keys = set()
letters = set()
for key, data in re.findall(r'^\s*\["([^"]+)"\]\s*=\s*(\{.*\}),?$', translations, re.M):
    row = json.loads("[" + data[1:-1] + "]")
    assert key not in keys and len(row) == 6 and all(v.strip() for v in row), key
    assert all(re.findall(r"%[sd%]", v) == re.findall(r"%[sd%]", row[0]) for v in row), key
    keys.add(key)
    letters.update("".join(row))
atlas = (root / "rent_phone.luau").read_text("utf8")
faces = re.findall(r'glyphs=\{([^}]+)\}', atlas)
assert len(faces) == 2
for face in faces:
    missing = letters - {chr(int(cp)) for cp in face.split(",")[::7]}
    assert not missing, missing
for module in ("rent_mod", "rent_phone", "rent_gangs"):
    source = (root / (module + ".luau")).read_text("utf8")
    missing = set(re.findall(r'\bT\("([^"]+)"\)', source)) - keys
    assert not missing, (module, missing)
print("OK", len(keys), "labels in six languages")

stub = r'''
local tick, hud, key, button, visible
local controller=true
local padLT=true
local extraButtons={}
local suppressHud=false
local family="xbox"
local sprites, peak = 0, 0
local saved, gen, day, writes, spend, credit = nil, 1, 1, 0, 0, 0
local x, y = -6959.8, 467.8
local bank, cash = 300000, 180000
local mode = ...
local catalog = string.match(mode, "^catalog_(%l%l)$")
local locale = catalog or string.match(mode, "^bank_(%l%l)$")
if catalog then bank,cash=987654321,987654321 end
local modern = string.match(mode,"^all_stores") or locale or mode == "buck" or mode == "reject" or mode == "locked" or mode == "buck_unknown"
local function noop() return nil end
local function native(name, sig, a, b)
    if name == "GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then sprites+=1 end
    if name == "PLAYER::PLAYER_PED_ID" then return 42 end
    if name == "ENTITY::GET_ENTITY_COORDS" and x then return x,y,7.4 end
    if name == "CLOCK::GET_CLOCK_DAY_OF_MONTH" then return day end
    if name == "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED" or name == "ENTITY::GET_ENTITY_MODEL" then return 10 end
    if name == "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND" then return 11 end
    if name == "GRAPHICS::_ALLOCATE_RENDER_TARGET" then return 9 end
    if name == "HUD::_GET_ENTITY_RENDER_TARGET_ID" then return 9 end
    if name == "VISE::_GET_BANK_BALANCE" then return bank end
    if name == "VISE::_BANK_ROOM" then return mode=="locked" and -1 or 999999999-bank end
    if name == "VISE::_BANK_DEBIT" then
        spend += 1
        if mode == "reject" then return 0 end
        if mode == "buck_unknown" then bank -= a return nil end
        bank -= a
        return a
    end
    if name == "VISE::_BANK_CREDIT" then credit += 1 bank += a return a end
    if name == "VISE::_ADD_CASH" then
        assert(sig == "u32,i64->i64")
        if mode == "readonly" then error("missing") end
        if a == 0x96F2DE61 then
            if mode == "nocash" then return -1 end
            if b ~= 0 then spend += 1 end
            cash += b
            return cash
        end
        if mode == "nobank" then return -1 end
        assert(a == 0x545AA73A and not modern)
        if b < 0 then spend += 1 elseif b > 0 then credit += 1 end
        if mode == "unknown" and b < 0 then bank += b return nil end
        if mode == "partial" and b < 0 then b = -1 end
        bank += b
        return bank
    end
end
local vise = {
    log=function(s)
        if string.find(s,"error:") or string.find(s, "drawing the page failed") then print(s) end
    end,
    input={just_pressed=function(k) return k == key end,
        pad_connected=function() return controller end,
        pad_type=function() return family end,
        pad_is_down=function(k) return k==button or (k=="LT" and padLT) or extraButtons[k]==true end},
    native={call=native,resolve=function() return modern end,handle_valid=function() return true end},
    on_tick=function(fn) tick=fn end, joaat=function() return 1 end,
    storage={get=noop,set=noop},
    gameui={
        phone={is_open=function() return visible end},
        picture_load=function() return "font" end,
        save_get=function() return gen, saved end,
        save_set=function(_,g,v) assert(g==gen) saved=v writes+=1 return true end
    },
    ui={draw_text=noop,draw_rect=noop,on_hud=function(fn) hud=fn end},
}
if mode == "hud" or mode == "hud_cancel" or mode=="first_hud" then vise.gameui.phone=nil end
if mode == "missing" then vise.gameui.phone=nil vise.gameui.save_get=nil end
if mode == "gang" then saved="v=2;own=10002;day=1;got=;gang=10002:3:3" end
if mode == "unread" then vise.gameui.save_get=function() return gen,nil,"not_read" end end
if mode == "surface" then vise.gameui.picture_load=nil end
local memory={lp_locale=locale}
vise.storage.get=function(k) return memory[k] end
vise.storage.set=function(k,v) memory[k]=v end
local app = (function()
'''
helpers = r'''
end)()
local function require(name)
    if name == "rent_phone" then return app end
    if name == "rent_portfolio" then
@portfolio@
    end
    if name == "rent_locale" then
@locale@
    end
    error("optional module absent")
end
'''
cases = r'''
assert(tick and hud and #props==511)
-- Historical simulation action names map to the actual controller-only layer.
-- Real keyboard rejection is covered separately by tests/controller.test.luau.
local aliases={F7="DPAD_UP",RIGHT="DPAD_RIGHT",LEFT="DPAD_LEFT",UP="DPAD_UP",DOWN="DPAD_DOWN",O="A",L="RS",F="Y",RETURN="X",BACKSPACE="B",CROSS="A",SQUARE="X"}
local function frame(k,pad,delta)
    sprites=0
    key, button = k, (pad and (aliases[pad] or pad) or aliases[k])
    tick(delta or 0.06)
    if not suppressHud then hud() end
    peak=math.max(peak,sprites)
    assert(sprites <= 360 and not app.overLimit, "sprite count "..sprites.." on page "..app.page)
    assert(not S.inErr and not S.drawErr and not S.ctlErr and not S.phoneErr and not S.hudFailure)
end
local function press(k,pad)
    frame(k,pad)
    frame()
end
local function done()
    print("OK",mode,peak)
end
visible = true
frame(nil,nil,16)
if mode=="badges" then
    for _, modifier in ipairs({"SHIFT","CTRL"}) do
        key=modifier
        frame("KEYBOARD_F7")
        assert(not phone.open)
    end
end
press("F7")
if mode=="surface" then frame(nil,nil,3.2) assert(phone.render=="HUD") end
assert(phone.open and (phone.render=="HUD" or app.live), phone.render)
press("RIGHT")
assert(app.page==2)
if string.match(mode,"^all_stores") then
    local targetMethod=string.match(mode,"^all_stores_(%l+)$") or "bank"
    day=16
    for i,shop in ipairs(props) do
        -- Each location starts with a new simulated story save.
        saved=nil gen+=1 bank=5000000 cash=5000000
        x,y=shop.x,shop.y
        frame(nil,nil,1.1)
        assert(not own[shop.id] and not app.ask)
        local before=spend
        for i=1,2 do if app.method~=targetMethod then press(nil,"A") end end
        assert(app.method==targetMethod)
        -- Shared coordinates can put another business at index 1.
        local seen=false
        for index=1,20 do
            press(nil,"X")
            assert(app.ask and spend==before,"no checkout at "..shop.id)
            if app.ask.id==shop.id then seen=true break end
            press(nil,"DPAD_DOWN")
        end
        assert(seen,"cannot select "..shop.id)
        local price=app.ask.price
        local method=app.method
        local cost=P.purchase(price,method=="mortgage")
        press(nil,"X")
        assert(own[shop.id] and spend==before+1 and ctx.ownCount()==1,"purchase "..shop.id)
        assert(bank==5000000-(method=="cash" and 0 or cost))
        assert(cash==5000000-(method=="cash" and cost or 0))
        assert(not story.dirty and string.find(saved,"own="..shop.id..";",1,true))
        gen+=1 frame()
        assert(own[shop.id] and spend==before+1)
    end
    assert(spend==511)
elseif mode=="first_shop" or mode=="first_hud" then
    press("LEFT") -- first-time buyer, nearest business in Mías
    press(nil,"X")
    assert(app.page==2 and not app.ask and spend==0,"nearby shop must show payment options without arming a charge")
    press(nil,"X") assert(app.ask and spend==0)
    press(nil,"X") assert(own[10001] and spend==1 and bank==120000)
    gen+=1 frame() assert(own[10001] and spend==1)
elseif mode=="moving_checkout" then
    -- At Capri's two adjacent stores a step must not switch the purchase.
    x,y=-6860.2,543.3 frame(nil,nil,1.1)
    press(nil,"X") assert(app.ask and app.ask.id==10007 and spend==0)
    x,y=-6849.0,542.2 frame(nil,nil,0.65)
    assert(app.ask and app.ask.id==10007,"checkout lost the chosen shop after a nearby shop became closer")
    press(nil,"X")
    assert(own[10007] and not own[10008] and spend==1 and bank==30000)
elseif mode=="outside_radius" then
    press(nil,"X") assert(app.ask and spend==0)
    x=-6959.8+25.1 frame(nil,nil,0.7)
    press(nil,"X") assert(not app.ask and spend==0 and not own[10001])
    x=-6959.8+25 frame(nil,nil,0.7)
    press(nil,"X") assert(app.ask and spend==0)
    press(nil,"X") assert(own[10001] and spend==1)
elseif mode=="mortgage_filter" then
    bank,cash=45000,0 frame(nil,nil,1.1)
    press("RIGHT") press("O") press("O") press("O")
    assert(app.sort==4)
    press(nil,"X")
    assert(app.page==2 and not app.ask and spend==0,"affordable mortgage hidden by filter")
    press("O") press("O") assert(app.method=="mortgage")
    press(nil,"X") press(nil,"X")
    assert(own[10001] and spend==1 and bank==0 and P.entries[10001].debt==148500)
elseif mode=="release_notice" then
    press(nil,"X") assert(app.ask)
    padLT=false frame()
    assert(not app.ask and S.msg and string.find(S.msg,"LT",1,true),"silent cancelled checkout")
    padLT=true frame() press(nil,"X") assert(app.ask and spend==0)
    press(nil,"X") assert(own[10001] and spend==1)
elseif mode=="short_notice" then
    bank,cash=0,0 frame(nil,nil,1.1)
    press(nil,"X")
    assert(not app.ask and spend==0 and S.msg and string.find(S.msg,"Te faltan",1,true),"silent insufficient funds")
elseif catalog then
    -- Scroll each filter with large balances, then visit all shop locations.
    assert(I.code()==catalog)
    press("RIGHT")
    for filter=1,4 do
        assert(app.sort==filter)
        for i=1,40 do press("DOWN") end
        press("O")
    end
    press("LEFT")
    press("O") press("O")
    assert(app.page==2 and app.method=="mortgage")
    for i,p in ipairs(props) do
        x,y=p.x,p.y
        frame(nil,nil,1.1)
        assert(phone.mode==0 and app.live, "compact fallback at "..i)
    end
    assert(spend==0 and credit==0)
elseif locale then
    local names={es="Banco",en="Bank",pt="Banco",fr="Banque",it="Banca",pl="Bank"}
    assert(I.code()==locale and pay.names.bank==names[locale] and pay.buck)
    press("RETURN") assert(app.ask and spend==0)
    press("L") assert(not app.ask and spend==0 and I.code()~=locale)
    for i=1,5 do press("L") end
    assert(I.code()==locale and memory.lp_locale==locale)
    press("RETURN") press("RETURN")
    assert(own[10001] and spend==1 and bank==120000 and cash==180000)
    press("LEFT") press("RETURN") press("O") press("RETURN") press("RETURN")
    assert(P.entries[10001].level==1 and bank==93000)
    press("BACKSPACE") press("LEFT") assert(app.page==4)
    for d=2,6 do day=d for i=1,5 do frame(nil,nil,1.1) end end
    assert(#P.history==5 and P.history[1].net==8640 and bank==136200)
    press(nil,"A") assert(I.code()~=locale and not app.ask)
elseif mode=="mortgage" then
    press("O") press("O")
    assert(app.method=="mortgage" and bank==300000)
    press("RETURN") press("RETURN")
    assert(own[10001] and bank==255000 and P.entries[10001].debt==148500)
    gen+=1 frame()
    assert(P.entries[10001].fees==13500 and sellValue(props[1])<0)
    press("LEFT") press("RETURN") press("RETURN") press("RETURN")
    assert(own[10001] and not app.ask)
    day=2
    for i=1,5 do frame(nil,nil,1.1) end
    assert(P.entries[10001].debt==144900 and bank==258600 and got[10001]==7200)
    assert(P.history[1].net==3600 and P.history[1].gross==7200)
    gen+=1 frame()
    assert(P.history[1].net==3600 and P.entries[10001].debt==144900)
    -- Day 42 covers the last $900. A reload or another tick must not repeat the credit.
    for i=2,42 do
        day=(i%31)+1
        for tickN=1,5 do frame(nil,nil,1.1) end
    end
    assert(P.entries[10001].debt==0 and P.history[1].net==6300)
    assert(bank==255000+42*7200-148500 and got[10001]==42*7200)
    gen+=1 frame()
    assert(P.entries[10001].debt==0 and credit==42 and rentOf(props[1])==7200)
    day+=1
    for i=1,5 do frame(nil,nil,1.1) end
    assert(P.history[1].net==7200 and credit==43)
elseif mode=="upgrade" or mode=="loan" then
    press("RETURN") press("RETURN")
    press("LEFT") press("RETURN") press("O")
    if mode=="upgrade" then
        for i=1,3 do
            press("RETURN") assert(app.ask)
            press("RETURN") assert(P.entries[10001].level==i)
        end
        assert(bank==12000 and rentOf(props[1])==11520)
        press("RETURN") press("RETURN")
        assert(bank==12000 and not app.ask)
        gen+=1 frame()
        assert(P.entries[10001].level==3 and priceOf(props[1])==180000)
    else
        press("O") press("RETURN") press("RETURN")
        assert(bank==165000 and P.entries[10001].debt==49500)
        press("RETURN") press("O")
        assert(not app.ask and bank==165000)
        press("O") press("O") press("RETURN") press("RETURN")
        assert(bank==115500 and P.entries[10001].debt==0)
    end
elseif mode=="legacy" then
    saved="v=2;own=10001;day=1;got=10001:7200;gang="
    gen+=1 frame()
    assert(own[10001] and got[10001]==7200 and priceOf(props[1])==180000)
    for d=2,8 do day=d for i=1,4 do frame(nil,nil,1.1) end end
    assert(#P.history==5 and P.history[5].day==4 and P.history[1].day==8)
    assert(got[10001]==57600 and priceOf(props[1])==180000 and priceOf(props[2])~=basePrice(props[2]))
    gen+=1 frame()
    assert(#P.history==5)
    gen+=1 saved=nil frame()
    assert(not own[10001] and not P.entries[10001] and #P.history==0)
elseif mode=="filters" then
    press("RIGHT") press("F") assert(memory.lp_favorites=="10001")
    press("O") assert(app.sort==2)
    press("O") assert(app.sort==3)
    x=1000 y=1000 frame(nil,nil,1.1)
    press("RETURN") assert(nav.current and nav.current.p.id==10001)
    press("F") assert(memory.lp_favorites=="")
    press("O") assert(app.sort==4 and spend==0)
elseif mode=="invalid" then
    saved="v=3;own=10002;day=1;got=;gang=;lp=10002:5:9:1:0"
    gen+=1 frame()
    assert(P.invalid)
    press("RETURN") press("RETURN")
    assert(spend==0 and not own[10001])
elseif mode=="languages" then
    for _,code in ipairs({"es","en","pt","fr","it","pl"}) do
        assert(I.code()==code)
        press("O") press("O") press("RETURN")
        assert(app.ask and app.method=="mortgage")
        press("O") assert(not app.ask and app.method=="bank")
        press("RIGHT") press("RIGHT") assert(app.page==4)
        local a=app.compact(ctx)
        assert(string.find(a[1][1],T("Propiedades"),1,true))
        press("RIGHT") press("RIGHT") press("L")
        assert(memory.lp_locale==I.code() and not app.ask)
    end
    assert(I.code()=="es" and spend==0)
elseif mode=="debtfail" then
    press("O") press("O") press("RETURN") press("RETURN")
    local fn=pay.change
    pay.change=function() return nil,"declined" end
    day=2 for i=1,5 do frame(nil,nil,1.1) end
    assert(P.entries[10001].debt==148500 and not got[10001] and #P.history==0)
    pay.change=fn
    for i=1,5 do frame(nil,nil,1.1) end
    assert(P.entries[10001].debt==144900 and #P.history==1)
elseif mode=="locked" then
    assert(pay.buck and S.bank==nil)
    press("RETURN") press("RETURN")
    assert(spend==0 and not own[10001])
    press("O") press("RETURN") press("RETURN")
    assert(spend==1 and own[10001] and cash==0 and bank==300000)
    day=2
    for i=1,5 do frame(nil,nil,1.1) end
    assert(credit==0 and S.rentWaiting)
elseif mode=="readonly" or mode=="gang" or mode=="unread" then
    press("RETURN") press("RETURN") press("O") press("RETURN") press("RETURN")
    assert(spend==0 and not own[10001])
elseif mode=="nocash" then
    press("O") press("RETURN") press("RETURN")
    assert(not app.ask and spend==0 and bank==300000)
    press("O") press("O") press("RETURN") press("RETURN")
    assert(own[10001] and bank==120000)
elseif mode=="buck" or mode=="reject" or mode=="partial" then
    press("RETURN") press("RETURN")
    assert(spend==1 and cash==180000)
    if mode=="buck" then
        assert(own[10001] and bank==120000 and pay.buck)
        day=2
        for i=1,5 do frame(nil,nil,1.1) end
        assert(credit==1 and bank==127200 and got[10001]==7200)
        press("LEFT") press("RETURN") press("RETURN") press("RETURN")
        assert(credit==2 and bank==217200 and not own[10001] and cash==180000)
    else
        assert(not own[10001] and (mode~="partial" or pay.blocked))
    end
elseif mode=="cancel" then
    press("RETURN") assert(app.ask)
    press("O") assert(not app.ask and app.method=="cash")
    press("RETURN") assert(app.ask and spend==0)
    frame(nil,nil,6.1) assert(not app.ask)
    press("RETURN") gen+=1 frame() assert(not app.ask)
    press("RETURN") press("LEFT") assert(not app.ask)
    press("RIGHT") press("RETURN") x=nil press("RETURN") assert(not app.ask and spend==0)
    x=-6959.8 frame(nil,nil,1.1)
    press("RETURN") x+=50 press("RETURN")
    assert(not app.ask and spend==0 and not own[10001])
elseif mode=="short" then
    press("O") press("RETURN") cash=179999 press("RETURN")
    assert(not own[10001] and spend==0 and bank==300000 and not app.ask)
elseif mode=="full" then
    for i=2,400 do own[props[i].id]=true end
    press("RETURN") press("RETURN")
    assert(spend==0 and not own[10001])
elseif mode=="offer" then
    x=1000 y=1000 frame(nil,nil,1.1)
    press("RIGHT") press("RETURN") press("RETURN")
    assert(nav.current and not app.ask and spend==0)
    x=-6959.8 y=467.8 frame(nil,nil,1.1)
    press("LEFT") press(nil,"A")
    assert(not app.ask and app.method=="cash" and spend==0)
    press("RETURN") press("BACKSPACE")
    assert(not app.ask and not phone.open and spend==0)
    press("F7")
    assert(not app.ask and phone.open and spend==0)
elseif mode=="ps" then
    press(nil,"CROSS") press(nil,"SQUARE") press(nil,"SQUARE")
    assert(own[10001] and cash==0 and bank==300000 and spend==1)
elseif mode=="load" then
    press("RETURN")
    local read = vise.gameui.save_get
    vise.gameui.save_get=function() error("loading") end
    press("RETURN") assert(not app.ask and spend==0)
    vise.gameui.save_get=read
    press("RETURN") assert(app.ask and spend==0)
elseif mode=="controller_finance" then
    press("RETURN") assert(app.ask and spend==0)
    padLT=false frame() assert(not app.ask)
    padLT=true frame() press("RETURN") assert(app.ask and spend==0)
    controller=false frame() assert(not app.ask and not phone.open)
    controller=true frame() press("F7") assert(phone.open)
    press("RETURN") assert(app.ask and spend==0)
    family="dualsense" frame() assert(not app.ask and not phone.open)
    press("F7") press("RETURN") assert(app.ask and spend==0)
    extraButtons.DPAD_UP=true frame() frame("RETURN")
    assert(not app.ask and spend==0)
    extraButtons.DPAD_UP=nil frame() press("RETURN") assert(app.ask and spend==0)
    press("RETURN") assert(own[10001] and spend==1 and bank==120000)
    press("RETURN") press("RETURN") assert(spend==1)
elseif mode=="hud_cancel" then
    assert(phone.render=="HUD")
    press("RETURN") assert(app.ask and spend==0)
    suppressHud=true frame(nil,nil,0.7)
    assert(not app.ask and spend==0)
    press("RETURN") assert(not app.ask and spend==0)
    suppressHud=false frame()
    press("RETURN") assert(app.ask and spend==0)
    press("RETURN") assert(own[10001] and spend==1)
elseif mode=="foreign_cancel" then
    press("RETURN") assert(app.ask and spend==0)
    padLT=false extraButtons.LB=true frame() press("LEFT")
    assert(not phone.open and not app.ask and spend==0)
    extraButtons.LB=nil padLT=true frame() press("F7")
    press("RETURN") assert(app.ask and spend==0)
    padLT=false extraButtons.RB=true frame() press("RIGHT")
    assert(not phone.open and not app.ask and spend==0)
elseif mode=="unknown" or mode=="buck_unknown" then
    press("RETURN") press("RETURN")
    assert(spend==1 and bank==120000 and not own[10001] and pay.blocked)
    press("RETURN") press("RETURN") assert(spend==1)
    assert(not app.ask and not own[10001])
elseif mode=="payment_key" then
    press("P")
    assert(app.method=="bank" and not app.ask and spend==0)
    press("RETURN")
    assert(app.ask)
    input.is_down=function(k) return k=="O" end
    for i=1,5 do frame("O") end
    assert(app.method=="cash" and not app.ask and spend==0)
    input.is_down=noPress
    frame()
    press("O")
    assert(app.method=="mortgage" and not app.ask and spend==0)
    press("O")
    assert(app.method=="bank" and not app.ask and spend==0)
elseif mode=="held" then
    input.is_down=function(k) return k=="RETURN" end
    for i=1,5 do frame("RETURN") end
    assert(app.ask and spend==0)
else
    if mode=="pad" then press(nil,"A") else press("O") end
    assert(app.method=="cash")
    press("X") assert(not app.ask and spend==0)
    if mode=="pad" then press(nil,"X") press(nil,"X")
    else press("RETURN") assert(app.ask and spend==0) press("RETURN") end
    assert(own[10001] and spend==1 and cash==0 and bank==300000)
    press("RETURN") press("RETURN") assert(spend==1)
    if mode~="missing" then
        assert(string.find(saved,"own=10001;"))
        gen+=1 frame() assert(own[10001])
    end
end
done()
'''
helpers=helpers.replace("@portfolio@",(root/"rent_portfolio.luau").read_text("utf8")).replace(
    "@locale@",translations)
source = (stub + (root / "rent_phone.luau").read_text("utf-8") + helpers
          + (root / "rent_mod.luau").read_text("utf-8") + cases)
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / "simulation.luau"
    script.write_text(source, encoding="utf-8")
    cli = sys.argv[1] if len(sys.argv) > 1 else "luau"
    for scenario in (sys.argv[2:] or ("all_stores","all_stores_cash","all_stores_mortgage","first_shop","first_hud","moving_checkout","outside_radius","mortgage_filter","release_notice","short_notice",
                     "cash", "pad", "hud", "missing", "nocash", "buck", "reject",
                     "partial", "cancel", "short", "full", "readonly", "gang", "unread",
                     "ps", "offer", "surface", "nobank", "load", "held", "badges", "locked", "payment_key",
                     "mortgage", "upgrade", "loan", "legacy", "filters", "invalid", "languages", "debtfail",
                     "controller_finance", "hud_cancel", "foreign_cancel", "unknown", "buck_unknown",
                     "bank_es", "bank_en", "bank_pt", "bank_fr", "bank_it", "bank_pl",
                     "catalog_es", "catalog_en", "catalog_pt", "catalog_fr", "catalog_it", "catalog_pl")):
        subprocess.run([cli, str(script), "-a", scenario], check=True)
