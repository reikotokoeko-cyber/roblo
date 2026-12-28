local Text = {}
Text.wardrobe = {
    { "A01", "Чёрное кружево", 14 },
    { "W01", "Хвойный бархат", 14 },
    { "W02", "Брусничный бант", 14 },
    { "W03", "Кремовые оборки", 18 },
    { "W04", "Полуночные складки", 14 },
    { "W05", "Снежный вальс", 14 },
    { "W06", "Графитовое пальто", 14 },
    { "W07", "Медовое пальто", 14 },
    { "W08", "Чёрная роза", 18 },
    { "W09", "Лепестки на снегу", 18 },
}
function Text.dress(r)
    local code = r.outfit or r.look.dress
    for _, entry in Text.wardrobe do
        if entry[1] == code then
            return entry[2]
        end
    end
    return if code == "D01" then "Розовое кружево" else "Белый шёлк"
end
Text.status = {
    idle = "Свободна",
    walk = "Идёт к дереву",
    chop = "Рубит",
    carry = "Несёт брёвна",
    deposit = "Сдаёт древесину",
    supply = "Идёт на склад",
    bring = "Несёт материалы",
    base = "Кладёт основание",
    frame = "Отделывает крышу",
    fetch = "Забирает сырьё",
    deliver = "Идёт в мастерскую",
    basket = "Несёт готовую партию",
    shelve = "Раскладывает товар",
}
Text.species = { Vampire = "Вампирша", Demon = "Демоница" }
function Text.role(r)
    return if r.role == "wood"
        then "Лес"
        elseif r.role == "maker" then "Мастерские"
        elseif r.role == "builder" then "Стройка"
        else "Без смены"
end
function Text.task(r)
    if r.job and r.job.step == "make" then
        return ({
            mill = "Пилит доски",
            garden = "Собирает ягоды",
            oven = "Печёт пироги",
        })[r.job.recipe]
    end
    if r.role == "maker" and not r.job then
        return "Проверяет запасы"
    end
    if not r.job and r.role then
        return if r.role == "wood" then "Следит за запасом" else "Ждёт план"
    end
    return Text.status[r.job and r.job.step or "idle"] or "В пути"
end
function Text.age(n)
    local suffix = if n == 21 then " год" elseif n >= 22 and n <= 24 then " года" else " лет"
    return tostring(n) .. suffix
end
function Text.goal(p, c, town)
    if town and #p.residents > 0 and (#p.tents > 0 or #p.orders > 0) then
        return town.progress(c, p)
    end
    if p.orders and #p.orders > 0 then
        return "В очереди  ·  " .. #p.orders,
            p.waiting or "Жительницы сами соберут дерево и построят."
    end
    local anyLog = false
    for _, t in p.tents do
        if t.stage == 3 then
            return "Лагерь основан",
                "Палатка готова. Продолжай обустраивать поляну."
        end
    end
    if #p.tents > 0 then
        return "Строительство", "Дождись установки каркаса и полога."
    end
    if #p.residents == 0 then
        return "Первая искра", "Открой Книгу на подставке у костра."
    end
    if p.wood >= c.TentCost then
        return "Первый кров", "Выбери жительницу и поставь палатку."
    end
    for _, r in p.residents do
        if r.job and r.job.type == "log" then
            anyLog = true
        end
    end
    if anyLog then
        return "К складу", "Дождись доставки брёвен к тёплым окнам."
    end
    return "Первый план", "Выбери палатку. Дерево принесут сами."
end
return Text
