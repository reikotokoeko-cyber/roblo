-- Server state machine. No yielding calls, Instance references, or IDs supplied by a client.
local Core = {}
function Core.create(C, A, P)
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
        return {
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
        local gathered, spent = 0, 0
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
                or P.site(C, partial, t.x, t.z, t.turn)
            then
                return false
            end
            keys[t.id] = true
            table.insert(partial.tents, t)
            spent += C.TentCost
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
                or P.site(C, partial, q.x, q.z, q.turn)
            then
                return false
            end
            keys[q.id] = true
            table.insert(partial.tents, q)
        end
        if gathered > p.harvests or p.harvests * C.WoodPerDelivery ~= spent + p.wood then
            return false
        end
        for i, r in p.residents do
            if not A.valid(r) or i ~= r.index or keys[r.id] or r.seed ~= p.seed then
                return false
            end
            keys[r.id] = true
            if r.role ~= nil and r.role ~= "wood" and r.role ~= "builder" then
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
                else
                    return false
                end
            end
        end
        return next(active) == nil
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
            p.wood += C.TentCost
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
        elseif not r then
            return false, "Выбери жительницу"
        elseif op == "dress" then
            if r.job or r.role then
                return false, "Сначала закончи смену"
            end
            if req.outfit == "arrival" then
                r.outfit = nil
            elseif A.canWear(r.age, req.outfit) then
                r.outfit = if r.look.dress == req.outfit then nil else req.outfit
            else
                return false, "Комплект недоступен"
            end
            msg = r.name .. " сменила наряд"
        elseif op == "role" then
            if req.role == "rest" then
                r.role = nil
                msg = if r.job
                    then r.name .. " закончит дело и отдохнёт"
                    else r.name .. " отдыхает"
            elseif req.role == "wood" or req.role == "builder" then
                r.role = req.role
                msg = if r.role == "wood"
                    then r.name .. " пополняет склад"
                    else r.name .. " ведёт стройку"
            else
                return false, "Неизвестная работа"
            end
        elseif op == "plan" then
            if #p.tents + #p.orders >= C.MaxTents then
                return false, "Достигнут предел палаток"
            end
            local why = P.site(C, p, req.x, req.z, req.turn, ctx.pos) or ctx.ground(req.x, req.z, req.turn)
            if why then
                return false, why
            end
            local q = { id = "Q" .. req.seq, x = req.x, z = req.z, turn = req.turn }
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
            msg = building and "Древесина возвращена на склад"
                or "Рубка отменена"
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
            if #p.tents + #p.orders >= C.MaxTents then
                return false, "Достигнут предел палаток"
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
    -- No network sequence is consumed by the scheduler. Non-yielding assignment
    -- and reservation are one transition. Retries get a fresh, negative token.
    function M.dispatch(p, ctx)
        local workers = {}
        local incoming = 0
        for _, r in p.residents do
            if r.job and r.job.type == "log" then
                incoming += C.WoodPerDelivery
            end
        end
        local function start(r, j)
            p.revision += 1
            j.token = -p.revision
            r.job = j
            table.insert(workers, r)
        end
        -- Try builders first, then foresters. Only skip plans on temporary
        -- cooldown or with blocked terrain. Another plan can proceed in the meantime.
        if p.wood >= C.TentCost and #p.orders > 0 then
            for _, role in { "builder", "wood" } do
                for _, r in p.residents do
                    if #p.orders == 0 or p.wood < C.TentCost then
                        break
                    end
                    if r.role == role and not r.job then
                        for i, q in p.orders do
                            if (not ctx.ready or ctx.ready(q.id)) and not ctx.ground(q.x, q.z, q.turn) then
                                table.remove(p.orders, i)
                                q.stage = 0
                                table.insert(p.tents, q)
                                p.wood -= C.TentCost
                                start(r, { type = "build", tent = q.id, step = "supply" })
                                break
                            end
                        end
                    end
                end
            end
        end
        local need = #p.orders * C.TentCost
        for _, r in p.residents do
            if not r.role or r.job then
                continue
            end
            local target = if r.role == "wood" then math.max(need, C.StockTarget) else need
            if p.wood + incoming >= target then
                continue
            end
            local src = if ctx.position then ctx.position(r) else C.Depot
            local best, score = nil, math.huge
            for i, t in C.Trees do
                if
                    p.trees[i] == 0
                    and not M.taken(p, i)
                    and (not ctx.ready or ctx.ready(i))
                    and ctx.treeAvailable(i)
                then
                    local dist = P.dist(t[1], t[2], src)
                    if dist < score then
                        best, score = i, dist
                    end
                end
            end
            if best then
                start(r, { type = "log", tree = best, step = "walk" })
                incoming += C.WoodPerDelivery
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
                msg = "Палатка готова"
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
