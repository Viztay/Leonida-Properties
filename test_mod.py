"""Run with python test_mod.py [path-to-luau]. No game files are used."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parent
stub = r'''
local tick, hud, key, button, visible
local sprites, peak = 0, 0
local saved, gen, day, writes, spend, credit = nil, 1, 1, 0, 0, 0
local x, y = -6959.8, 467.8
local bank, cash = 300000, 180000
local mode = ...
local modern = mode == "buck" or mode == "reject" or mode == "locked"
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
        if mode == "partial" and b < 0 then b = -1 end
        bank += b
        return bank
    end
end
local vise = {
    log=function(s)
        if string.find(s,"error:") or string.find(s, "drawing the page failed") then print(s) end
    end,
    input={just_pressed=function(k) return k == key end, pad_just_pressed=function(k) return k == button end},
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
if mode == "hud" then vise.gameui.phone=nil end
if mode == "missing" then vise.gameui.phone=nil vise.gameui.save_get=nil end
if mode == "gang" then saved="v=2;own=10002;day=1;got=;gang=10002:3:3" end
if mode == "unread" then vise.gameui.save_get=function() return gen,nil,"not_read" end end
if mode == "surface" then vise.gameui.picture_load=nil end
local app = (function()
'''
helpers = r'''
end)()
local function require(name)
    if name == "rent_phone" then return app end
    error("optional module absent")
end
'''
cases = r'''
assert(tick and hud and #props==511)
local function frame(k,pad,delta)
    sprites=0
    key, button = k,pad
    tick(delta or 0.06)
    hud()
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
        input.is_down=function(k) return k==modifier end
        press("F7")
        assert(not phone.open)
    end
    input.is_down=noPress
end
press("F7")
if mode=="surface" then frame(nil,nil,3.2) assert(phone.render=="HUD") end
assert(phone.open and (phone.render=="HUD" or app.live), phone.render)
press("RIGHT")
assert(app.page==2)
if mode=="locked" then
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
    press("O") press("RETURN") press("RETURN")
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
    press("RIGHT") press("RETURN") press("RETURN")
    assert(nav.current and not app.ask and spend==0)
    press("LEFT") press("RETURN") press(nil,"A")
    assert(not app.ask and app.method=="cash" and spend==0)
    press("RETURN") press("F7")
    assert(not app.ask and phone.render=="HUD" and spend==0)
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
source = (stub + (root / "rent_phone.luau").read_text("utf-8") + helpers
          + (root / "rent_mod.luau").read_text("utf-8") + cases)
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / "simulation.luau"
    script.write_text(source, encoding="utf-8")
    cli = sys.argv[1] if len(sys.argv) > 1 else "luau"
    for scenario in ("cash", "pad", "hud", "missing", "nocash", "buck", "reject",
                     "partial", "cancel", "short", "full", "readonly", "gang", "unread",
                     "ps", "offer", "surface", "nobank", "load", "held", "badges", "locked", "payment_key"):
        subprocess.run([cli, str(script), "-a", scenario], check=True)
