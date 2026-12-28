-- Server state machine. No yielding calls, Instance references, or IDs supplied by a client.
local Core = {}
function Core.create(C, A, P, B, Economy)
    local M = {}
    local function int(n, lo, hi)
        return type(n) == "number" and n % 1 == 0 and n >= lo and n <= hi
    end
    local function copy(t)
        if type(t) ~= "table" then
            return t
        end
        local out = {}
        for k, v in t do
            out[k] = copy(v)
        end
        return out
    end
    M.copy = copy
    function M.new(owner, seed)
        local p = {
            schema = C.Schema,
            owner = owner,
            seed = seed,
            world = C.World,
            seq = 0,
            revision = 0,
            wood = 0,
            residents = {},
            tents = {},
            trees = table.create(#C.Trees, 0),
            orders = {},
            harvests = 0,
            regrow = table.create(#C.Trees, 0),
        }
        Economy.prepare(p)
        return p
    end
    function M.who(p, id)
        for _, r in p.residents do
            if r.id == id then
                return r
            end
        end
        return nil
    end
    function M.site(p, id)
        for i, v in p.tents do
            if v.id == id then
                return v, i
            end
        end
        return nil, nil
    end
    function M.taken(p, k)
        for _, r in p.residents do
            if r.job and r.job.tree == k then
                return true
            end
        end
        return false
    end
    local function checkArray(t, len)
        if type(t) ~= "table" or #t > len then
            return false
        end
        local count = 0
        for k in t do
            if not int(k, 1, #t) then
                return false
            end
            count += 1
        end
        return #t == count
    end
    -- Reject invalid data rather than saving a blank profile on top of a damaged one.
    function M.valid(p, owner)
        if
            type(p) ~= "table"
            or p.schema ~= C.Schema
            or owner ~= p.owner
            or p.world ~= C.World
            or not int(p.seed, 1, 2147483646)
            or not int(p.seq, 0, 1e12)
            or not int(p.revision, p.seq, 1e12)
            or not int(p.wood, 0, 100000)
            or not checkArray(p.residents, C.MaxResidents)
            or not checkArray(p.tents, C.MaxTents)
            or not checkArray(p.orders, C.MaxTents)
            or #p.tents + #p.orders > C.MaxTents
            or not int(p.harvests, 0, 1e9)
            or not checkArray(p.regrow, #C.Trees)
            or #p.regrow ~= #C.Trees
            or not checkArray(p.trees, #C.Trees)
            or #p.trees ~= #C.Trees
        then
            return false
        end
        local gathered = 0
        local keys, locks, active = {}, {}, {}
        for i, n in p.trees do
            if n ~= 0 and n ~= 1 then
                return false
            end
            if not int(p.regrow[i], 0, 1e12) or (n == 0) ~= (p.regrow[i] == 0) then
                return false
            end
            gathered += n
        end
        local partial = { tents = {} }
        for _, t in p.tents do
            if
                type(t) ~= "table"
                or type(t.id) ~= "string"
                or keys[t.id]
                or not int(t.stage, 0, 3)
                or not C.Buildings[B.kind(t)]
                or (t.paused ~= nil and (t.paused ~= true or not C.Recipes[t.kind] or t.stage ~= 3))
                or P.site(C, partial, t.x, t.z, t.turn)
            then
                return false
            end
            keys[t.id] = true
            table.insert(partial.tents, t)
            if t.stage < 3 then
                active[t.id] = true
            end
        end
        for _, q in p.orders do
            if
                type(q) ~= "table"
                or type(q.id) ~= "string"
                or not string.match(q.id :: string, "^Q%d+$")
                or keys[q.id]
                or q.stage ~= nil
                or q.paused ~= nil
                or not C.Buildings[B.kind(q)]
                or P.site(C, partial, q.x, q.z, q.turn)
            then
                return false
            end
            keys[q.id] = true
            table.insert(partial.tents, q)
        end
        if gathered > p.harvests then
            return false
        end
        for i, r in p.residents do
            if not A.valid(r) or i ~= r.index or keys[r.id] or r.seed ~= p.seed then
                return false
            end
            keys[r.id] = true
            if r.role ~= nil and r.role ~= "wood" and r.role ~= "builder" and r.role ~= "maker" then
                return false
            end
            local j = r.job
            if j ~= nil then
                if type(j) ~= "table" or not (int(j.token, 1, p.seq) or int(j.token, -p.revision, -1)) then
                    return false
                end
                if j.type == "log" then
                    if
                        not int(j.tree, 1, #C.Trees)
                        or p.trees[j.tree] ~= 0
                        or locks[j.tree]
                        or not table.find({ "walk", "chop", "carry", "deposit" }, j.step)
                    then
                        return false
                    end
                    locks[j.tree] = true
                elseif j.type == "build" then
                    local t = M.site(p, j.tent)
                    local expected = ({ supply = 0, bring = 0, base = 1, frame = 2 })[j.step]
                    if
                        not t
                        or not active[t.id]
                        or t.stage ~= expected
                        or (j.token < 0 and not string.match(t.id, "^Q%d+$"))
                    then
                        return false
                    end
                    active[t.id] = nil
                elseif j.type == "craft" then
                    local station = M.site(p, j.tent)
                    if
                        not station
                        or station.stage ~= 3
                        or station.kind ~= j.recipe
                        or not C.Recipes[j.recipe]
                        or j.token >= 0
                        or locks[j.tent]
                        or not table.find({ "fetch", "deliver", "make", "basket", "shelve" }, j.step)
                        or (j.step == "fetch" and j.recipe == "garden")
                    then
                        return false
                    end
                    locks[j.tent] = true
                else
                    return false
                end
            end
        end
        return next(active) == nil and Economy.valid(C, p, B)
    end
    function M.restore(raw, owner)
        if type(raw) ~= "table" then
            return nil
        end
        local data = copy(raw)
        if data.schema == 0 and data.world == nil then
            data.world = C.World
            data.schema = 1
        end
        -- Only import the real nine-tree v1 shape. Never fill holes in a damaged save.
        if
            data.schema == 1
            and data.world == C.World
            and checkArray(data.trees, 9)
            and #data.trees == 9
            and data.orders == nil
            and data.harvests == nil
            and data.regrow == nil
        then
            data.schema = C.Schema
            Economy.prepare(data)
            data.orders = {}
            data.harvests = 0
            data.regrow = table.create(#C.Trees, 0)
            for i = 1, #C.Trees do
                if i > 9 then
                    data.trees[i] = 0
                end
                if data.trees[i] == 1 then
                    data.harvests += 1
                    data.regrow[i] = 1 -- arm at first tick, after the camp has loaded
                end
            end
        end
        if data.schema == 2 then
            if
                data.world ~= C.World
                or not checkArray(data.trees, 27)
                or #data.trees ~= 27
                or not checkArray(data.regrow, 27)
                or #data.regrow ~= 27
                or not checkArray(data.orders, 8)
                or not checkArray(data.tents, 8)
                or #data.tents + #data.orders > 8
                or data.batches ~= nil
            then
                return nil
            end
            for _, rows in { data.tents, data.orders } do
                for _, v in rows do
                    if
                        type(v) ~= "table"
                        or v.kind ~= nil
                        or not P.number(v.x)
                        or not P.number(v.z)
                        or not P.number(v.turn)
                        or v.turn < 0
                        or v.turn >= 4
                        or v.turn % 0.5 ~= 0
                    then
                        return nil
                    end
                    local w, d = P.size(C, v.turn)
                    if math.abs(v.x) + w > 102 or math.abs(v.z) + d > 90 then
                        return nil
                    end
                end
            end
            for i = 28, #C.Trees do
                data.trees[i] = 0
                data.regrow[i] = 0
            end
            data.schema = C.Schema
            Economy.prepare(data)
        end
        -- Preserve the first, unpublished Solstice saves when an album has never been opened.
        if data.schema == C.Schema and data.wishes == nil then
            data.wishes = table.create(#C.Wishes, false)
        end
        local ok, valid = pcall(M.valid, data, owner)
        if ok and valid then
            return data
        end
        return nil
    end
    local function cancel(p, r)
        local j = r.job
        if not j then
            return false
        end
        if j.type == "build" then
            local t, i = M.site(p, j.tent)
            if not t or t.stage >= 3 then
                return false
            end
            table.remove(p.tents, i)
            B.apply(p, C.Buildings[B.kind(t)].cost, 1)
        elseif j.type == "craft" then
            B.apply(p, C.Recipes[j.recipe].cost, 1)
        end
        r.job = nil
        return true
    end
    -- Only the server builds ctx. treeAvailable and ground must be non-yielding.
    function M.command(p, ctx, req)
        if ctx.owner ~= p.owner then
            return false, "Чужая поляна"
        end
        if type(req) ~= "table" or not int(req.seq, 1, 1e12) or req.seq ~= p.seq + 1 then
            return false, "Команда устарела"
        end
        if not ctx.pos or not P.number(ctx.pos[1]) or not P.number(ctx.pos[2]) then
            return false, "Персонаж ещё не появился"
        end
        local op = req.op
        local r = M.who(p, req.id)
        local msg
        if op == "summon" then
            if P.dist(C.Book[1], C.Book[2], ctx.pos) > C.BookRange or not ctx.atBook then
                return false, "Подойди к Книге"
            end
            if #p.residents >= C.MaxResidents then
                return false, "Лагерь заполнен"
            end
            local index = #p.residents + 1
            local id = tostring(p.owner) .. "/" .. tostring(p.seed) .. "/" .. tostring(index)
            r = A.make(id, p.seed, index, p.residents)
            table.insert(p.residents, r)
            msg = "В лагере теперь " .. r.name
        elseif table.find({ "beacon", "gift", "festival", "sell", "tint", "policy", "ride", "wish" }, op) then
            if #p.residents == 0 then
                return false, "Сначала открой Книгу"
            end
            local granted, why = Economy.command(C, p, B, ctx, req)
            if not granted then
                return false, why
            end
            msg = why
            r = if op == "wish" then p.residents[req.index] else p.residents[1]
        elseif op == "pause" or op == "move" then
            local site = M.site(p, req.site)
            if not site or site.stage ~= 3 then
                return false, "Постройка недоступна"
            end
            if op == "pause" then
                if not C.Recipes[site.kind] or type(req.pause) ~= "boolean" then
                    return false, "Не мастерская"
                end
                site.paused = if req.pause then true else nil
                msg = if site.paused
                    then "После партии — перерыв"
                    else "Смена возобновлена"
            else
                for _, worker in p.residents do
                    if worker.job and worker.job.tent == site.id then
                        return false, "Подожди конца партии"
                    end
                end
                local why = P.site(C, p, req.x, req.z, req.turn, ctx.pos, site.id)
                    or ctx.ground(req.x, req.z, req.turn, site.id)
                if why then
                    return false, why
                end
                site.x, site.z, site.turn = req.x, req.z, req.turn
                msg = "Постройка перенесена"
            end
            r = p.residents[1]
        elseif not r then
            return false, "Выбери жительницу"
        elseif op == "dress" then
            if r.job or r.role then
                return false, "Сначала закончи смену"
            end
            if req.feature ~= nil then
                if not A.change(r, req.feature) then
                    return false, "Неизвестная деталь"
                end
            elseif req.outfit == "arrival" then
                r.outfit = nil
            elseif A.canWear(r.age, req.outfit) then
                r.outfit = if r.look.dress == req.outfit then nil else req.outfit
            else
                return false, "Комплект недоступен"
            end
            msg = r.name .. "  ·  образ обновлён"
        elseif op == "role" then
            if req.role == "rest" then
                r.role = nil
                msg = if r.job
                    then r.name .. " закончит дело и отдохнёт"
                    else r.name .. " отдыхает"
            elseif req.role == "wood" or req.role == "builder" or req.role == "maker" then
                r.role = req.role
                msg = if r.role == "wood"
                    then r.name .. " пополняет склад"
                    elseif r.role == "maker" then r.name .. " работает в мастерских"
                    else r.name .. " ведёт стройку"
            else
                return false, "Неизвестная работа"
            end
        elseif op == "plan" then
            local kind = if req.kind == nil then "tent" else req.kind
            local denied = B.permit(C, p, kind, true)
            if denied then
                return false, denied
            end
            local why = P.site(C, p, req.x, req.z, req.turn, ctx.pos) or ctx.ground(req.x, req.z, req.turn)
            if why then
                return false, why
            end
            local q = {
                id = "Q" .. req.seq,
                kind = if kind == "tent" then nil else kind,
                x = req.x,
                z = req.z,
                turn = req.turn,
            }
            table.insert(p.orders, q)
            if not r.role then
                r.role = "builder"
            end
            msg = "План №" .. #p.orders .. " принят. Материалы соберут сами."
        elseif op == "first" or op == "drop" then
            local index = nil
            for i, q in p.orders do
                if req.order == q.id then
                    index = i
                    break
                end
            end
            if not index then
                return false, "План уже взят в работу"
            end
            local q = table.remove(p.orders, index)
            if op == "first" then
                table.insert(p.orders, 1, q)
                msg = "План передвинут в начало"
            else
                msg = "Место свободно"
            end
        elseif op == "cancel" then
            if not r.job or req.token ~= r.job.token then
                return false, "Приказ уже завершён"
            end
            local building = r.job.type == "build"
            if not cancel(p, r) then
                return false, "Задача изменилась"
            end
            r.role = nil -- immediate cancellation is also a stop, not an automatic restart
            msg = if building
                then "Материалы вернулись на склад"
                else "Работа остановлена без потерь"
        elseif r.job ~= nil then
            return false, "Сначала отмени текущий приказ"
        elseif op == "log" then
            local tree = req.tree
            if not int(tree, 1, #C.Trees) or p.trees[tree] ~= 0 or not ctx.treeAvailable(tree) then
                return false, "Дерево недоступно"
            end
            local t = C.Trees[tree]
            if P.dist(t[1], t[2], ctx.pos) > C.TargetRange then
                return false, "Подойди ближе к дереву"
            end
            if M.taken(p, tree) then
                return false, "Дерево уже выбрано"
            end
            r.job = { type = "log", token = req.seq, tree = tree, step = "walk" }
            msg = r.name .. " идёт за деревом"
        elseif op == "build" then
            local denied = B.permit(C, p, "tent", false)
            if denied then
                return false, denied
            end
            if p.wood < C.TentCost then
                return false, "Нужна древесина со склада"
            end
            local x, z, turn = req.x, req.z, req.turn
            local why = P.site(C, p, x, z, turn, ctx.pos) or ctx.ground(x, z, turn)
            if why then
                return false, why
            end
            local id = "T" .. tostring(req.seq)
            p.wood -= C.TentCost
            table.insert(p.tents, { id = id, x = x, z = z, turn = turn, stage = 0 })
            r.job = { type = "build", token = req.seq, tent = id, step = "supply" }
            msg = r.name .. " заберёт материалы со склада"
        else
            return false, "Неизвестный приказ"
        end
        p.seq = req.seq
        p.revision += 1
        return true, msg, r
    end
    -- Jobs lock a resource or workshop and debit the input in a single non-yielding transition.
    -- The queue is dependency aware. A temporarily inaccessible plan cannot block all other work.
    function M.dispatch(p, ctx)
        local workers, locked = {}, {}
        local incoming: { [string]: number } = { wood = 0, plank = 0, berry = 0, pie = 0 }
        local function reserve(j)
            if j.type == "log" then
                incoming.wood += C.WoodPerDelivery
                locked[j.tree] = true
            elseif j.type == "craft" then
                local output = C.Recipes[j.recipe]
                incoming[output.output] += output.amount
                locked[j.tent] = true
            end
        end
        for _, r in p.residents do
            if r.job then
                reserve(r.job)
            end
        end
        local function start(r, j)
            p.revision += 1
            j.token = -p.revision
            r.job = j
            reserve(j)
            table.insert(workers, r)
        end
        local function ready(id)
            return not ctx.ready or ctx.ready(id)
        end
        local function plan(r)
            for i, q in p.orders do
                local b = C.Buildings[B.kind(q)]
                if
                    B.has(p, b.requires)
                    and not B.short(p, b.cost)
                    and ready(q.id)
                    and not ctx.ground(q.x, q.z, q.turn)
                then
                    table.remove(p.orders, i)
                    q.stage = 0
                    table.insert(p.tents, q)
                    B.apply(p, b.cost, -1)
                    start(r, { type = "build", tent = q.id, step = "supply" })
                    return
                end
            end
        end
        for _, role in { "builder", "wood", "maker" } do
            for _, r in p.residents do
                if #p.orders == 0 then
                    break
                end
                if r.role == role and not r.job then
                    plan(r)
                end
            end
        end
        local need: { [string]: number } = { wood = 0, plank = 0, berry = 0, pie = 0 }
        for _, q in p.orders do
            B.apply(need, C.Buildings[B.kind(q)].cost, 1)
        end
        local reserveScale = if p.policy == "fair" then 2 elseif p.policy == "stock" then 1 else 0
        -- Expand the recipe graph backwards. Include goods already travelling to the store.
        -- Re-evaluate only once per tick. Inputs for jobs started below are immediately reserved.
        for _, name in C.RecipesOrder do
            if B.has(p, name) then
                local recipe = C.Recipes[name]
                local output = recipe.output
                need[output] = math.max(need[output], recipe.target * reserveScale)
                local missing = need[output] - p[output] - incoming[output]
                if missing > 0 then
                    B.apply(need, recipe.cost, math.ceil(missing / recipe.amount))
                end
            end
        end
        local function manufacture(r)
            for _, name in C.RecipesOrder do
                local recipe = C.Recipes[name]
                local output = recipe.output
                if p[output] + incoming[output] >= need[output] or B.short(p, recipe.cost) then
                    continue
                end
                local station, best = nil, math.huge
                local pos = if ctx.position then ctx.position(r) else C.Depot
                for _, t in p.tents do
                    if
                        t.stage == 3
                        and t.kind == name
                        and not t.paused
                        and not locked[t.id]
                        and ready(t.id)
                    then
                        local distance = P.dist(t.x, t.z, pos)
                        if distance < best then
                            station, best = t, distance
                        end
                    end
                end
                if station then
                    B.apply(p, recipe.cost, -1)
                    need.wood = math.max(0, need.wood - (recipe.cost.wood or 0))
                    start(r, {
                        type = "craft",
                        recipe = name,
                        tent = station.id,
                        step = if name == "garden" then "deliver" else "fetch",
                    })
                    return true
                end
            end
            return false
        end
        local function timber(r)
            local target = if r.role == "wood" then math.max(need.wood, C.StockTarget) else need.wood
            if p.wood + incoming.wood >= target then
                return false
            end
            local src = if ctx.position then ctx.position(r) else C.Depot
            local best, score = nil, math.huge
            for i, t in C.Trees do
                if p.trees[i] == 0 and not locked[i] and ready(i) and ctx.treeAvailable(i) then
                    local dist = P.dist(t[1], t[2], src)
                    if dist < score then
                        best, score = i, dist
                    end
                end
            end
            if best then
                start(r, { type = "log", tree = best, step = "walk" })
                return true
            end
            return false
        end
        for _, role in { "maker", "builder", "wood" } do
            for _, r in p.residents do
                if r.job or role ~= r.role then
                    continue
                end
                if role == "wood" and need.wood > p.wood + incoming.wood and timber(r) then
                    continue
                end
                if not manufacture(r) then
                    timber(r)
                end
            end
        end
        return workers
    end
    function M.recover(p, now, clear)
        local changed = false
        for i, n in p.regrow do
            if n == 1 then
                p.regrow[i] = now + C.RegrowSeconds
                changed = true
            elseif n > 1 and now >= n and clear(i) then
                p.regrow[i] = 0
                p.trees[i] = 0
                changed = true
            end
        end
        if changed then
            p.revision += 1
        end
        return changed
    end
    function M.advance(p, id, token, step, success, now)
        local r = M.who(p, id)
        local j = r and r.job
        if not j or j.token ~= token or j.step ~= step then
            return false, "Устаревший этап"
        end
        local msg
        if not success then
            local retry = if j.token < 0 and j.type == "build" then M.site(p, j.tent) else nil
            if not cancel(p, r) then
                return false, "Задача изменилась"
            end
            if retry then
                retry.stage = nil
                table.insert(p.orders, 1, retry)
                msg = "Путь закрыт. План возвращён в очередь."
            elseif j.type == "craft" then
                msg = "Путь в мастерскую закрыт. Сырьё возвращено."
            elseif j.token < 0 then
                msg = "Ищу другой путь за древесиной"
            else
                msg = "Путь закрыт. Приказ отменён без потерь."
            end
        elseif j.type == "log" then
            if step == "walk" then
                j.step = "chop"
            elseif step == "chop" then
                j.step = "carry"
            elseif step == "carry" then
                j.step = "deposit"
            elseif step == "deposit" then
                if p.trees[j.tree] ~= 0 then
                    return false, "Ресурс уже учтён"
                end
                p.trees[j.tree] = 1
                p.harvests += 1
                p.regrow[j.tree] = (now or 0) + C.RegrowSeconds
                p.wood += C.WoodPerDelivery
                r.job = nil
                msg = "На складе  +" .. tostring(C.WoodPerDelivery) .. " древесины"
            else
                return false, "Неверный этап"
            end
        elseif j.type == "craft" then
            local recipe = C.Recipes[j.recipe]
            if step == "shelve" then
                p[recipe.output] += recipe.amount
                p.batches[j.recipe] += 1
                r.job = nil
                msg = "На складе  ·  " .. C.Units[recipe.output] .. "  +" .. recipe.amount
            else
                local nextStep = ({ fetch = "deliver", deliver = "make", make = "basket", basket = "shelve" })[step]
                if not nextStep then
                    return false, "Неверный этап"
                end
                j.step = nextStep
            end
        else
            local t = M.site(p, j.tent)
            if not t then
                return false, "Нет основания"
            end
            if step == "supply" then
                j.step = "bring"
            elseif step == "bring" then
                j.step = "base"
                t.stage = 1
            elseif step == "base" then
                j.step = "frame"
                t.stage = 2
            elseif step == "frame" then
                t.stage = 3
                r.job = nil
                msg = C.Buildings[B.kind(t)].label .. "  ·  готово"
            else
                return false, "Неверный этап"
            end
        end
        p.revision += 1
        return true, msg
    end
    return M
end
return Core
