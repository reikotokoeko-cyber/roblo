-- Side effects are confined to a player snapshot. No services, client prices or timers.
local Economy = {}
function Economy.prepare(p)
    p.plank, p.berry, p.pie = 0, 0, 0
    p.lights = { false, false, false }
    p.presents = { false, false, false }
    p.wishes = table.create(6, false)
    p.fete = false
    p.theme = 1
    p.trades = 0
    p.policy = "stock"
    p.batches = { mill = 0, garden = 0, oven = 0 }
end
local function natural(x)
    return type(x) == "number" and x % 1 == 0 and x >= 0 and x <= 100000000
end
local function bits(t, n)
    if type(t) ~= "table" or #t ~= n then
        return false
    end
    local total = 0
    for k, v in t do
        if not natural(k) or k < 1 or k > n or type(v) ~= "boolean" then
            return false
        end
        total += 1
    end
    return total == n
end
function Economy.valid(c, p, town)
    if
        not natural(p.trades)
        or not bits(p.lights, #c.Stations)
        or not bits(p.presents, #c.Presents)
        or not bits(p.wishes, #c.Wishes)
        or type(p.fete) ~= "boolean"
        or not town.theme(p, p.theme)
        or type(p.batches) ~= "table"
        or not table.find({ "stock", "fair", "orders" }, p.policy)
    then
        return false
    end
    local balance = { wood = p.harvests * c.WoodPerDelivery, plank = 0, berry = 0, pie = 0 }
    for _, t in p.tents do
        local b = c.Buildings[town.kind(t)]
        if not b or not town.has(p, b.requires) then
            return false
        end
        town.apply(balance, b.cost, -1)
    end
    for name in p.batches do
        if not c.Recipes[name] then
            return false
        end
    end
    for name, recipe in c.Recipes do
        local n = p.batches[name]
        if not natural(n) or (n > 0 and not town.has(p, name)) then
            return false
        end
        balance[recipe.output] += n * recipe.amount
        town.apply(balance, recipe.cost, -n)
    end
    for _, r in p.residents do
        local j = r.job
        if j and j.type == "craft" then
            town.apply(balance, c.Recipes[j.recipe].cost, -1)
        end
    end
    for i, v in p.lights do
        if v then
            town.apply(balance, c.Stations[i].cost, -1)
        end
    end
    for i, v in p.wishes do
        if v then
            if not p.residents[i] or not town.has(p, "tent") then
                return false
            end
            town.apply(balance, c.Wishes[i].cost, -1)
        end
    end
    if p.fete then
        if town.count(p.lights) ~= #c.Stations or not town.has(p, "lodge") then
            return false
        end
        town.apply(balance, c.FestivalPoint.cost, -1)
    end
    -- Reconstruct repeated fair orders in O(#contracts), even on a long-lived save.
    for i, v in c.Contracts do
        local n = math.floor((p.trades + #c.Contracts - i) / #c.Contracts)
        town.apply(balance, v.cost, -n)
    end
    for _, k in c.Goods do
        if not natural(p[k]) or balance[k] ~= p[k] then
            return false
        end
    end
    return true
end
function Economy.command(c, p, town, ctx, req)
    local op, i = req.op, req.index
    local function near(pt)
        return pt and town.close(pt, ctx.pos) <= c.Interact
    end
    local function pay(cost)
        if town.short(p, cost) then
            return false
        end
        town.apply(p, cost, -1)
        return true
    end
    if op == "wish" then
        local r = natural(i) and p.residents[i]
        if not r or r.id ~= req.id or p.wishes[i] then
            return false, "Проверь просьбу жительницы"
        end
        if not town.has(p, "tent") then
            return false, "Сначала построй палатку"
        end
        if not near(c.Window) then
            return false, "Подойди к витражу над складом"
        end
        if not pay(c.Wishes[i].cost) then
            return false, "Проверь запасы"
        end
        p.wishes[i] = true
        local n = town.count(p.wishes)
        return true,
            if n == 3
                then "Открыт цвет «Рубиновые огни»"
                elseif n == 6 then "Лунный витраж собран!"
                else "Зажжён огонёк  ·  " .. r.name
    elseif op == "beacon" then
        local point = natural(i) and c.Stations[i]
        if not near(point) then
            return false, "Подойди к фонарю"
        end
        if p.lights[i] then
            return false, "Фонарь уже горит"
        end
        if not pay(point.cost) then
            return false, "Нужно  ·  " .. town.cost(c, point.cost)
        end
        p.lights[i] = true
        return true, point.label .. "  ·  зажжён фонарь, открыты сани"
    elseif op == "gift" then
        local point = natural(i) and c.Presents[i]
        if not near(point) or p.presents[i] then
            return false, "Письмо недоступно"
        end
        p.presents[i] = true
        return true,
            if town.count(p.presents) == 3
                then "Все письма собраны! Новый цвет гирлянд."
                else point.letter
    elseif op == "festival" then
        if p.fete then
            return false, "Огни уже зажжены"
        end
        if not near(c.FestivalPoint) then
            return false, "Подойди к ёлке"
        end
        if not town.has(p, "lodge") then
            return false, "Построй ратушу"
        end
        if town.count(p.lights) < #c.Stations then
            return false, "Сперва зажги три фонаря"
        end
        if not pay(c.FestivalPoint.cost) then
            return false, "Нехватка угощений"
        end
        p.fete, p.theme = true, 2
        return true, "Сердце зимы  ·  зажглось северное сияние!"
    elseif op == "sell" then
        if not near(c.Fair) then
            return false, "Подойди к прилавку"
        end
        if req.trade ~= p.trades then
            return false, "Заказ уже изменился"
        end
        local order = town.order(c, p)
        if not pay(order.cost) then
            return false, "Нужно  ·  " .. town.cost(c, order.cost)
        end
        p.trades += 1
        return true,
            if p.trades == 3
                then "Открыт цвет «Лунный лёд»"
                else "Угощения приняты  ·  заказ №" .. p.trades
    elseif op == "tint" then
        if not town.theme(p, i) then
            return false, "Цвет пока закрыт"
        end
        p.theme = i
        return true, "Гирлянды  ·  " .. c.Themes[i]
    elseif op == "policy" then
        if not table.find({ "stock", "fair", "orders" }, req.policy) then
            return false, "Режим недоступен"
        end
        p.policy = req.policy
        return true,
            ({
                stock = "Мастерские держат запас",
                fair = "Двойной запас для ярмарки",
                orders = "Только материалы для стройки",
            })[p.policy]
    elseif op == "ride" then
        local from = town.route(c, p, req.from)
        local to = town.route(c, p, i)
        if not near(from) or not to or to == from or not ctx.landing or not ctx.landing(to) then
            return false, "Проверь остановку саней"
        end
        return true, "Сани  ·  " .. to.label
    end
    return false, "Неизвестная команда"
end
return Economy
