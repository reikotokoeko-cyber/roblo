-- Data-only town rules shared between the server, mobile controller and headless tests.
-- Prices are always looked up here. Remotes never accept an inventory, a price or an amount.
local Town = {}
function Town.kind(t)
    if t.kind == nil then
        return "tent"
    end
    return t.kind
end
function Town.has(p, kind, planned)
    if not kind then
        return true
    end
    for _, t in p.tents do
        if (planned or t.stage == 3) and Town.kind(t) == kind then
            return true
        end
    end
    if planned then
        for _, t in p.orders do
            if Town.kind(t) == kind then
                return true
            end
        end
    end
    return false
end
function Town.permit(c, p, k, plan)
    local def = c.Buildings[k]
    if not def then
        return "Такой постройки нет"
    end
    if #p.tents + #p.orders >= c.MaxTents then
        return "Места для планов закончились"
    end
    if not Town.has(p, def.requires, plan) then
        return "Сначала нужна постройка «" .. c.Buildings[def.requires].label .. "»"
    end
    if k == "lodge" and Town.has(p, k, true) then
        return "Ратуша уже есть в городе или в очереди"
    end
    local missing = 0
    for _, kind in c.BuildList do
        if k ~= kind and not Town.has(p, kind, true) then
            missing += 1
        end
    end
    if #p.tents + #p.orders + missing >= c.MaxTents then
        return "Оставь место для новых типов построек"
    end
    return nil
end
function Town.cost(c, requirements)
    local out = {}
    for _, k in c.Goods do
        local n = requirements[k]
        if n and n > 0 then
            table.insert(out, c.Units[k] .. " ×" .. n)
        end
    end
    return table.concat(out, "  ·  ")
end
function Town.short(p, requirements)
    for k, n in requirements do
        if p[k] < n then
            return true
        end
    end
    return false
end
function Town.apply(p, amount, sign)
    for k, n in amount do
        p[k] += sign * n
    end
end
function Town.count(list)
    local n = 0
    for _, v in list do
        if v then
            n += 1
        end
    end
    return n
end
function Town.district(c, p)
    return c.Districts[if p.fete
        then 5
        elseif Town.has(p, "lodge") then 4
        elseif Town.has(p, "garden") then 3
        elseif Town.has(p, "tent") then 2
        else 1]
end
function Town.theme(p, index)
    if index == 1 then
        return true
    end
    if index == 2 then
        return p.fete
    end
    if index == 3 then
        return Town.count(p.presents) == 3
    end
    if index == 4 then
        return p.trades >= 3
    end
    if index == 5 then
        return Town.count(p.wishes) >= 3
    end
    return false
end
function Town.route(c, p, index)
    if index == 0 then
        return c.Home
    end
    if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #c.Stations or not p.lights[index] then
        return nil
    end
    return c.Stations[index]
end
function Town.close(point, pos)
    return math.sqrt((pos[1] - point.x) ^ 2 + (pos[2] - point.z) ^ 2)
end
function Town.at(c, p, pos)
    for i, pt in c.Stations do
        if Town.close(pt, pos) <= c.Interact then
            return "beacon", i
        end
    end
    for i, pt in c.Presents do
        if not p.presents[i] and Town.close(pt, pos) <= c.Interact then
            return "gift", i
        end
    end
    if #p.residents > 0 and Town.has(p, "tent") and Town.close(c.Window, pos) <= c.Interact then
        return "wishes", 0
    end
    if Town.close(c.FestivalPoint, pos) <= c.Interact then
        return "festival", 0
    end
    if Town.close(c.Fair, pos) <= c.Interact then
        return "sell", 0
    end
    if Town.close(c.Post, pos) <= c.Interact then
        return "post", 0
    end
    return nil
end
function Town.order(c, p)
    return c.Contracts[1 + p.trades % #c.Contracts]
end
function Town.progress(c, p)
    if #p.orders > 0 then
        local b = c.Buildings[Town.kind(p.orders[1])]
        return b.label .. "  ·  планов " .. #p.orders,
            p.waiting or "Жительницы подготовят материалы сами.",
            "queue"
    end
    for _, t in p.tents do
        if t.stage < 3 then
            return c.Buildings[Town.kind(t)].label .. "  ·  " .. t.stage .. "/3",
                "Идёт стройка. Можно открыть ещё один план.",
                "build"
        end
    end
    for _, k in c.BuildList do
        if not Town.has(p, k) then
            local b = c.Buildings[k]
            return b.label .. "  ·  " .. Town.district(c, p), b.use, "build", k
        end
    end
    for i, pt in c.Stations do
        if not p.lights[i] then
            return "Фонари  ·  " .. Town.count(p.lights) .. "/3",
                pt.label .. "  ·  " .. Town.cost(c, pt.cost),
                "beacon",
                i
        end
    end
    if not p.fete then
        return "Праздник у ёлки",
            "Отнеси к ёлке пироги и ягоды.",
            "festival"
    end
    if p.trades < 3 then
        return "Ярмарка  ·  " .. p.trades .. "/3",
            Town.order(c, p).label .. "  ·  " .. Town.cost(c, Town.order(c, p).cost),
            "sell"
    end
    for i, pt in c.Presents do
        if not p.presents[i] then
            return "Письма  ·  " .. Town.count(p.presents) .. "/3",
                "Разыщи посылку «" .. pt.label .. "».",
                "gift",
                i
        end
    end
    return "Сердце зимы",
        "Город сияет. На ярмарке ждут новые заказы.",
        "sell"
end
return Town
