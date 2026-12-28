-- Mobile journal. It displays a server snapshot and never grants resources.
-- Children invoke high-level actions only. The server recomputes position, stock and prices.
local Journal = {}
local policyNames = {
    orders = "Только стройка",
    stock = "Обычный запас",
    fair = "Для ярмарки",
}
local function short(p)
    return "Брёвна  "
        .. p.wood
        .. "    Доски  "
        .. p.plank
        .. "\nЯгоды  "
        .. p.berry
        .. "    Пироги  "
        .. p.pie
end
function Journal.focus(c, b, h, P, p, here)
    if #p.residents == 0 then
        return "book", "Книга призывов"
    end
    local op, i = b.at(c, p, here)
    if op == "wishes" then
        return "wishes", "Лунный витраж"
    elseif op == "beacon" then
        return "beacons", if p.lights[i] then "Сани" else "Зажечь фонарь", i
    elseif op == "gift" then
        return "letters", "Взять письмо", i
    elseif op == "festival" then
        return "beacons", if p.fete then "Огни ёлки" else "Праздник", 0
    elseif op == "sell" then
        return "fair", "Ярмарка"
    elseif op == "post" then
        return "letters", "Зимняя почта"
    end
    for _, t in p.tents do
        if t.stage == 3 and P.dist(t.x, t.z, here) < 6.3 then
            return "site", c.Buildings[b.kind(t)].label, t.id
        end
    end
    if P.dist(c.Book[1], c.Book[2], here) < 6 and #p.residents < c.MaxResidents then
        return "book", "Книга призывов"
    end
    if #p.orders + #p.tents > 0 then
        if #p.orders > 0 then
            return "journal", "Планы и запасы"
        end
        for _, k in c.BuildList do
            if not b.has(p, k, true) then
                return "build", "Строить"
            end
        end
        return "journal", "Журнал"
    end
    return h.focus(c, P, p, here)
end
function Journal.pages(c, b, p, mode, id, here, open, submit, navigate, plot)
    local rows = {}
    local function add(label, fn, key)
        table.insert(rows, { label, fn, key })
    end
    local function jump(page, option)
        return function()
            open(page, option)
        end
    end
    local function order(t)
        return function()
            submit(table.clone(t))
        end
    end
    local function near(point)
        return b.close(point, here) <= c.Interact
    end
    local function travel(point)
        return function()
            navigate(point.label, point.x, point.z)
        end
    end
    local function nextTo(point, fn)
        return if near(point) then fn else travel(point)
    end
    local function actionable(title, point, cost, req)
        local line = b.cost(c, cost)
        if not near(point) then
            add("К цели  ·  " .. point.label .. "\n" .. line, travel(point), true)
        elseif b.short(p, cost) then
            local missing = {}
            for k, n in cost do
                missing[k] = math.max(0, n - p[k])
            end
            add("Не хватает  ·  " .. b.cost(c, missing))
            add("Проверить производство", jump("stock"), true)
        else
            add(title .. "\n" .. line, order(req), true)
        end
    end
    local function finish(title, subtitle)
        if mode ~= "journal" then
            add("Вернуться в журнал", jump("journal"))
        end
        return title, subtitle, rows
    end
    if mode == "journal" then
        local name, hint, page, index = b.progress(c, p)
        if #p.residents == 0 then
            add("Открыть Книгу", jump("book"), true)
        elseif page == "build" and index and not b.permit(c, p, index, true) then
            add(
                "Дальше  ·  " .. c.Buildings[index].label .. "\n" .. b.cost(c, c.Buildings[index].cost),
                function()
                    plot(index)
                end,
                true
            )
        elseif page == "beacon" or page == "festival" then
            add(name .. "\n" .. hint, jump("beacons", index or 0), true)
        elseif page == "sell" then
            add("Заказ ярмарки  ·  " .. b.order(c, p).label, jump("fair"), true)
        elseif page == "gift" then
            add("Зимняя почта  ·  " .. b.count(p.presents) .. "/3", jump("letters", index), true)
        elseif page == "queue" then
            add("Очередь строительства  ·  " .. #p.orders, jump("queue"), true)
        else
            add("Идёт стройка  ·  выбрать ещё один план", jump("build"), true)
        end
        if #p.residents > 0 then
            add("Постройки  ·  " .. (#p.tents + #p.orders) .. " / " .. c.MaxTents, jump("build"))
            add("Склад и производство  ·  " .. policyNames[p.policy], jump("stock"))
            add("Жительницы  ·  " .. #p.residents .. " / " .. c.MaxResidents, jump("list"))
            add("Фонари и сани  ·  " .. b.count(p.lights) .. " / 3", jump("beacons"))
            add("Просьбы жительниц  ·  " .. b.count(p.wishes) .. "/6", jump("wishes"))
            add("Заказы ярмарки  ·  " .. p.trades, jump("fair"))
            add("Письма из долины  ·  " .. b.count(p.presents) .. " / 3", jump("letters"))
            add("Цвет гирлянд  ·  " .. c.Themes[p.theme], jump("themes"))
        end
        add("Карта и маршруты", jump("routes"))
        add("Фото и производительность", jump("qa"))
        return finish(b.district(c, p), short(p))
    elseif mode == "build" then
        if #p.residents == 0 then
            add("Позвать жительницу", jump("book"), true)
        else
            for _, k in c.BuildList do
                local def = c.Buildings[k]
                local why = b.permit(c, p, k, true)
                local current = b.has(p, k, true)
                local nextStep = not why and not current
                local function selectKind()
                    plot(k, nil, id)
                end
                add(
                    def.label .. "\n" .. (why or b.cost(c, def.cost)),
                    if why then nil else selectKind,
                    nextStep
                )
            end
            if #p.orders > 0 then
                add("Очередь строительства  ·  " .. #p.orders, jump("queue"))
            end
            for _, t in p.tents do
                local label = c.Buildings[b.kind(t)].label
                add(
                    label
                        .. "  ·  "
                        .. t.id
                        .. "  ·  "
                        .. (
                            if t.stage == 3
                                then "Управление"
                                else "Стройка " .. t.stage .. "/3"
                        ),
                    jump("site", t.id)
                )
            end
        end
        return finish(
            "Строительство",
            "Отметь место на снегу. Жительницы сами заготовят всё нужное."
        )
    elseif mode == "site" then
        local t = nil
        for _, entry in p.tents do
            if entry.id == id then
                t = entry
                break
            end
        end
        if not t then
            add("К чертежам", jump("build"))
            return finish("Место свободно", short(p))
        end
        local k = b.kind(t)
        local def = c.Buildings[k]
        local busy = false
        for _, r in p.residents do
            if r.job and r.job.tent == t.id then
                busy = true
                add(r.name .. "  ·  за работой", jump("card", r.id))
            end
        end
        if t.stage == 3 then
            if c.Recipes[k] then
                add(
                    if t.paused
                        then "Продолжить производство"
                        else "Пауза после партии",
                    order({ op = "pause", site = t.id, pause = not t.paused }),
                    true
                )
            end
            if not busy then
                add("Перенести на другое место", function()
                    plot(k, t.id)
                end)
            end
        end
        add("Показать на местности", function()
            navigate(def.label, t.x, t.z)
        end)
        add("Выбрать постройку", jump("build"))
        return finish(def.label .. "  ·  " .. id, def.use)
    elseif mode == "stock" then
        for _, k in { "stock", "fair", "orders" } do
            local multiplier = if k == "stock"
                then "6 досок  ·  6 ягод  ·  4 пирога"
                elseif k == "fair" then "12 досок  ·  12 ягод  ·  8 пирогов"
                else "Только материалы планов"
            local active = k == p.policy
            add(
                (if active then "Сейчас  ·  " else "") .. policyNames[k] .. "\n" .. multiplier,
                if active then nil else order({ op = "policy", policy = k })
            )
        end
        local employed = false
        for _, r in p.residents do
            if r.role then
                employed = true
            end
        end
        if not employed and p.residents[1] then
            add(
                "Начать смену  ·  " .. p.residents[1].name,
                order({ op = "role", id = p.residents[1].id, role = "maker" }),
                true
            )
        end
        for _, k in { "mill", "garden", "oven" } do
            local def = c.Buildings[k]
            local found = false
            for _, t in p.tents do
                if t.kind ~= k or t.stage ~= 3 then
                    continue
                end
                found = true
                add(
                    def.label .. "  ·  " .. (if t.paused then "Пауза" else t.id) .. "\n" .. def.use,
                    jump("site", t.id),
                    t.paused
                )
            end
            if not found then
                add(def.label .. "  ·  построить\n" .. def.use, jump("build"))
            end
        end
        add("Назначить смену", jump("list"))
        return finish("Склад", short(p))
    elseif mode == "beacons" then
        local lit = b.count(p.lights)
        local current = nil
        for i, pt in c.Stations do
            if near(pt) then
                current = i
                break
            end
        end
        local focus = current or id
        if focus and c.Stations[focus] and not p.lights[focus] then
            local point = c.Stations[focus]
            actionable("Зажечь  ·  " .. point.label, point, point.cost, { op = "beacon", index = focus })
        end
        if p.fete then
            add("Огни праздника  ·  выбрать цвет", jump("themes"), true)
        elseif lit == 3 and b.has(p, "lodge") then
            actionable("Зажечь ёлку", c.FestivalPoint, c.FestivalPoint.cost, { op = "festival" })
        elseif near(c.FestivalPoint) then
            add("Для праздника нужны ратуша и три фонаря", jump("build"))
        end
        if lit > 0 then
            local from = if near(c.Home) then 0 elseif current and p.lights[current] then current else nil
            if from ~= nil then
                for _, i in { 0, 1, 2, 3 } do
                    local pt = b.route(c, p, i)
                    if i ~= from and pt then
                        add(
                            "На санях  ·  " .. pt.label,
                            order({ op = "ride", from = from, index = i }),
                            true
                        )
                    end
                end
            else
                add("Сани  ·  найти остановку у Книги", travel(c.Home))
            end
        end
        for i, point in c.Stations do
            add(
                point.label
                    .. "  ·  "
                    .. (if p.lights[i] then "горит" else b.cost(c, point.cost))
                    .. "\n"
                    .. point.hint,
                nextTo(point, jump("beacons", i))
            )
        end
        add("К праздничной ёлке", nextTo(c.FestivalPoint, jump("beacons", 0)))
        return finish(
            "Фонари  ·  " .. lit .. "/3",
            "Доставь припасы. Зажжённый фонарь открывает остановку саней."
        )
    elseif mode == "fair" then
        local contract = b.order(c, p)
        actionable(
            "Отдать  ·  " .. contract.label,
            c.Fair,
            contract.cost,
            { op = "sell", trade = p.trades }
        )
        add("Запасы для ярмарки", jump("stock"))
        add("Награда  ·  Лунный лёд", jump("themes"))
        return finish("Заказ №" .. (p.trades + 1), contract.label .. "\n" .. b.cost(c, contract.cost))
    elseif mode == "letters" then
        for i, point in c.Presents do
            if not p.presents[i] and near(point) then
                add("Прочесть  ·  " .. point.label, order({ op = "gift", index = i }), true)
            end
        end
        for i, point in c.Presents do
            if p.presents[i] then
                add(point.letter)
            else
                add("Найти письмо  ·  " .. point.label, travel(point))
            end
        end
        if not near(c.Post) then
            add("К зимней почте", travel(c.Post))
        end
        if b.count(p.presents) == 3 then
            add("Цветущая вишня  ·  открыть", jump("themes"), true)
        end
        return finish(
            "Почта  ·  " .. b.count(p.presents) .. "/3",
            "Три конверта спрятаны в долине. Награда — розовые огни."
        )
    elseif mode == "wishes" then
        local n = b.count(p.wishes)
        for i, r in p.residents do
            local entry = c.Wishes[i]
            add(
                r.name
                    .. "  ·  "
                    .. entry.title
                    .. "\n"
                    .. (if p.wishes[i] then "Огонёк зажжён" else b.cost(c, entry.cost)),
                jump("wish", r.id),
                not p.wishes[i]
            )
        end
        if #p.residents < c.MaxResidents then
            add("Позвать жительницу", jump("book"))
        end
        if n >= 3 then
            add("Рубиновые огни  ·  выбрать", jump("themes"))
        end
        add("Показать витраж у склада", travel(c.Window))
        return finish(
            "Лунный витраж  ·  " .. n .. "/6",
            "У каждой жительницы своя просьба. Исполни три, чтобы открыть новый цвет огней."
        )
    elseif mode == "wish" then
        local r = nil
        for _, member in p.residents do
            if member.id == id then
                r = member
                break
            end
        end
        if not r then
            add("Показать просьбы", jump("wishes"))
            return finish("Лунный витраж", "Выбери жительницу.")
        end
        local entry = c.Wishes[r.index]
        local done = p.wishes[r.index]
        if done then
            add("Огонёк зажжён  ·  " .. b.count(p.wishes) .. " из 6")
            add("Посмотреть витраж", travel(c.Window))
        elseif not b.has(p, "tent") then
            add("Сначала нужен первый дом", jump("build"), true)
        elseif b.short(p, entry.cost) then
            add("Нужно  ·  " .. b.cost(c, entry.cost))
            add("Открыть склад и мастерские", jump("stock"), true)
        else
            actionable(
                "Помочь  ·  " .. r.name,
                c.Window,
                entry.cost,
                { op = "wish", index = r.index, id = r.id }
            )
        end
        add("Все просьбы", jump("wishes"))
        return finish(r.name .. "  ·  " .. entry.title, if done then entry.reply else entry.ask)
    elseif mode == "themes" then
        local captions = {
            "Всегда доступно",
            "Праздник у ёлки",
            "Три письма",
            "Три заказа ярмарки",
            "Три просьбы жительниц",
        }
        for i, tint in c.Themes do
            local unlock = b.theme(p, i)
            add(
                tint
                    .. (
                        if i == p.theme
                            then "  ·  горит"
                            elseif not unlock then "\n" .. captions[i]
                            else ""
                    ),
                if unlock and i ~= p.theme then order({ op = "tint", index = i }) else nil,
                unlock
            )
        end
        return finish(
            "Зимние огни",
            "Гирлянды сменят цвет по всей долине. Выбор сохранится."
        )
    end
    return nil
end
return Journal
