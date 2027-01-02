-- Leonida Properties 0.7.3. All amounts are whole units of game currency.
-- Quotes are pure. Only the core commits them after a confirmed bank operation.
local P = {build="LP073", entries={}, history={}, revision=0}
local function round(n) return math.floor(n + 0.5) end
function P.market(p,base,day)
    if not p.game or not day or day == 1 then return base end
    -- Stable across reloads. Different groups of shops rotate through the cycle.
    local movement = ((p.id * 17 + day * 7) % 21) - 10
    return math.max(1,round(base * (100+movement)/100))
end
function P.gross(rent,entry)
    return round(rent * (5 + (entry and entry.level or 0)) / 5)
end
function P.net(gross,entry)
    local payment = math.min(entry and entry.debt or 0, math.floor(gross/2))
    return gross-payment,payment
end
function P.cost(basis,entry)
    local level = entry and entry.level or 0
    local sum = basis + (entry and entry.fees or 0)
    for i=1,level do sum += math.max(1,round(basis*(10+i*5)/100)) end
    return sum
end
function P.purchase(price,mortgage)
    local charge = mortgage and math.ceil(price/4) or price
    local principal = price-charge
    local fee = math.ceil(principal/10)
    return charge,{basis=price,level=0,debt=principal+fee,fees=fee}
end
-- Bank API reports the booked amount; ADD_CASH reports the resulting balance.
-- An absent or inconsistent result after a write is ambiguous, not a rejection.
-- Stop further transactions until a fresh story save is read instead of retrying.
function P.paymentResult(bank,before,delta,value)
    local expected=before+delta
    if type(value)~="number" or value<0 or value%1~=0 then return nil,true end
    if value==(bank and math.abs(delta) or expected) then return expected,false end
    if value==(bank and 0 or before) then return nil,false end
    return nil,true
end
function P.quote(id,basis,action)
    local e = P.entries[id] or {basis=basis,level=0,debt=0,fees=0}
    local nextEntry = {basis=e.basis,level=e.level,debt=e.debt,fees=e.fees}
    local delta
    if action=="upgrade" and e.level<3 then
        nextEntry.level += 1
        delta = -math.max(1,round(basis*(15+e.level*5)/100))
    elseif action=="loan" and e.debt==0 and basis>=4 then
        delta = math.floor(basis/4)
        local fee = math.ceil(delta/10)
        nextEntry.debt = delta+fee
        nextEntry.fees += fee
    elseif action=="repay" and e.debt>0 then
        delta = -e.debt
        nextEntry.debt = 0
    elseif action=="sell" then
        delta = math.floor(basis/2)-e.debt
        if delta < 0 then return nil end
    end
    if not delta then return nil end
    return {action=action,id=id,delta=delta,entry=nextEntry,oldDebt=e.debt}
end
function P.put(id,entry)
    P.entries[id] = entry
    P.revision += 1
end
function P.record(day,gross,net)
    table.insert(P.history,1,{day=day,gross=gross,net=net})
    if #P.history>5 then table.remove(P.history) end
    P.revision += 1
end
function P.encode(ids,overrideId,override)
    local parts = {}
    for _,id in ipairs(ids) do
        local e = id==overrideId and override or P.entries[id]
        if e then
            table.insert(parts,table.concat({id,e.basis,e.level,e.debt,e.fees},":"))
        end
    end
    return ";lp=" .. table.concat(parts,",")
end
function P.historyText(room)
    local parts = {}
    for _,h in ipairs(P.history) do
        local row = table.concat({h.day,h.gross,h.net},":")
        if #row+1 > room then break end
        table.insert(parts,row)
        room -= #row+1
    end
    return #parts>0 and ";hist="..table.concat(parts,",") or ""
end
function P.decode(raw,own)
    P.entries,P.history,P.invalid = {},{},false
    P.revision += 1
    if type(raw)~="string" then return end
    local version = tonumber(string.match(raw,"^v=(%d+)"))
    local field = string.match(raw,";lp=([^;]*)")
    if version and (version>3 or (version==3 and not field)) then P.invalid=true return end
    if field and field~="" then
        for row in string.gmatch(field..",","([^,]*),") do
            local a,b,c,d,e = string.match(row,"^(%d+):(%d+):(%d+):(%d+):(%d+)$")
            local id,basis,level,debt,fees = tonumber(a),tonumber(b),tonumber(c),tonumber(d),tonumber(e)
            if not id or not own[id] or P.entries[id] or basis<1 or basis>999999999
                or level>3 or debt>basis or fees>999999999 then P.invalid=true return end
            P.entries[id]={basis=basis,level=level,debt=debt,fees=fees}
        end
    end
    local hist = string.match(raw,";hist=([%d:,]+)") or ""
    for day,gross,net in string.gmatch(hist,"(%d+):(%d+):(%d+)") do
        if #P.history>=5 then break end
        if tonumber(day)<=31 and tonumber(net)<=tonumber(gross) then
            table.insert(P.history,{day=tonumber(day),gross=tonumber(gross),net=tonumber(net)})
        end
    end
end
return P
