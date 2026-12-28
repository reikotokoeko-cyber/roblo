-- Touch layout inside CoreUISafeInsets. All sizes below are usable screen pixels.
local Hud = {}
-- Keep the full lectern in the initial portrait field of view without unlocking the camera.
function Hud.entryView(width, height)
    local ratio = width / math.max(height, 1)
    if ratio < 0.74 and ratio > 0 then
        local fov = math.clamp(math.deg(2 * math.atan(0.435 / ratio)), 70, 91)
        return -1.7, 3.77, -1, fov
    end
    return -3, 4.22, -1, 70
end
function Hud.layout(w, h, count)
    local sheetW = math.min(372, w - 20)
    local sheetH = math.min(109 + count * 55, h - 16)
    local landscape = w > h
    local panelW = math.min(w - 16, 480)
    local rowW = math.min(392, w - 16)
    return {
        sheetW = sheetW,
        sheetH = sheetH,
        panelW = panelW,
        bottomW = math.min(180, math.max(132, w - 202)),
        bottomY = if w < 395 then 103 else 18,
        actionY = if landscape and w >= 610 then 14 else (if h > 470 then 112 else 82),
        rowW = rowW,
        controlW = math.floor((rowW - 18) / 4),
        noteY = if h >= 435 then 90 else 72,
    }
end
function Hud.cursor(here, vx, vy, vz, height, limit)
    local flat = math.sqrt(vx * vx + vz * vz)
    if flat < 0.0001 then
        return here[1], here[2]
    end
    local reach = if vy < -0.04 then math.clamp(height * flat / -vy, 0, limit - 0.25) else 15
    return here[1] + reach * vx / flat, here[2] + reach * vz / flat
end
function Hud.orderedTrees(C, P, d, pos)
    local trees = {}
    for i, v in C.Trees do
        local free = d.trees[i] == 0
        for _, r in d.residents do
            if r.job and r.job.tree == i then
                free = false
            end
        end
        if free then
            table.insert(trees, { i = i, dist = P.dist(v[1], v[2], pos) })
        end
    end
    table.sort(trees, function(a, b)
        return a.dist < b.dist
    end)
    return trees
end
function Hud.canWork(d, id)
    for _, r in d.residents do
        if r.id == id then
            return r.job == nil
        end
    end
    return false
end
function Hud.find(d, id)
    for _, r in d.residents do
        if r.id == id then
            return r
        end
    end
    return nil
end
function Hud.focus(C, P, d, pos)
    if #d.residents == 0 then
        return "book", "Книга призывов"
    end
    local free = nil
    for _, r in d.residents do
        if not r.job and not free then
            free = r
        end
    end
    if d.wood >= C.TentCost and #d.tents + #(d.orders or {}) < C.MaxTents and free then
        return "place", "Поставить палатку", free.id
    end
    if P.dist(C.Book[1], C.Book[2], pos) < 6 and #d.residents < C.MaxResidents then
        return "book", "Книга призывов"
    end
    if #d.residents == 1 then
        return "card", if free then "Планы и работа" else "Работа", d.residents[1].id
    end
    return "list", "Лагерь"
end
-- Use the nearest crossing along the route. Keep camera control with the player.
-- Direction is evaluated in the horizontal camera plane, including at steep pitch.
function Hud.bearing(C, here, lx, lz, x, z)
    local hx, hz = here[1], here[2]
    local dx, dz = x - hx, z - hz
    local remaining = math.sqrt(dx * dx + dz * dz)
    if remaining <= 4.6 then
        return "На месте", 0, false
    end
    local bridge = false
    if (x > 38 and hx < 38) or (x < 30 and hx > 30) then
        local side = if x > 38 then 1 else -1
        local startX, exitX = 34 - 6 * side, 34 + 6 * side
        local length, chosen = math.huge, 10
        for _, height in C.BridgeZ do
            local before = math.sqrt((hx - startX) ^ 2 + (hz - height) ^ 2)
            local after = math.sqrt((x - exitX) ^ 2 + (z - height) ^ 2)
            if before + after < length then
                length = before + after
                chosen = height
            end
        end
        dz = chosen - hz
        if math.abs(dz) < 1.79 and (hx - startX) * side >= -3.5 then
            dx = exitX - hx
        else
            dx = startX - hx
        end
        bridge = true
    end
    local dot = lx * dx + lz * dz
    local side = lx * dz - lz * dx
    local caption = if lx * lx + lz * lz < 0.00004
        then "Взгляни вперёд"
        elseif math.abs(side) <= math.abs(dot) * 0.405 then (if dot >= 0
            then "Прямо"
            else "Назад")
        elseif side > 0 then "Правее"
        else "Левее"
    return caption, math.ceil(remaining), bridge
end
-- Draw in local coordinates. Pins are offset slightly from the paths to keep each
-- tap target 48x48 even in a narrow portrait safe area. Markers show actual positions.
Hud.AtlasHeight = 275
Hud.Pins = {
    { 1, 0.499, 0.538 },
    { 3, 0.501, 0.317 },
    { 4, 0.305, 0.59 },
    { 5, 0.282, 0.354 },
    { 6, 0.738, 0.338 },
    { 7, 0.677, 0.733 },
    { 10, 0.105, 0.559, 1 },
    { 11, 0.5, 0.116, 2 },
    { 12, 0.879, 0.722, 3 },
    { 13, 0.335, 0.883 },
}
function Hud.project(c, x, z)
    return math.clamp(0.5 + x / (c.EdgeX * 2), 0.025, 0.975), math.clamp(0.5 + z / (c.EdgeZ * 2), 0.025, 0.975)
end
return Hud
