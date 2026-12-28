-- Pure validation shared by client and server. All positions are relative to the owning glade.
local P = {}
function P.number(n)
    return type(n) == "number" and n == n and math.abs(n) < 100000
end
function P.dist(x, z, pos)
    return math.sqrt((x - pos[1]) ^ 2 + (z - pos[2]) ^ 2)
end
-- Angles are still expressed in quarter-turns so Moon coordinates are unchanged.
-- Half-steps are 45 degrees. Use exact cardinal directions to avoid rounding a touching edge.
local diag = math.sqrt(0.5)
local axes = {
    { 1, 0 },
    { diag, diag },
    { 0, 1 },
    { -diag, diag },
    { -1, 0 },
    { -diag, -diag },
    { 0, -1 },
    {
        diag,
        -diag,
    },
}
local function axis(turn)
    local basis = axes[turn * 2 + 1]
    return basis[1], basis[2]
end
function P.size(c, turn)
    local cos, sin = axis(turn)
    return c.HalfWidth * math.abs(cos) + c.HalfDepth * math.abs(sin),
        c.HalfDepth * math.abs(cos) + c.HalfWidth * math.abs(sin)
end
-- Separating axes of both rectangles, including the needed walking margin.
function P.intersects(c, x, z, turn, xx, zz, w, d, otherTurn, gap)
    local ax, az = axis(turn)
    local bx, bz = axis(otherTurn)
    local dx, dz = xx - x, zz - z
    local dot, cross = math.abs(ax * bx + az * bz), math.abs(ax * bz - az * bx)
    return math.abs(dx * ax - dz * az) < c.HalfWidth + w * dot + d * cross + gap
        and math.abs(dx * az + dz * ax) < c.HalfDepth + w * cross + d * dot + gap
        and math.abs(dx * bx - dz * bz) < w + c.HalfWidth * dot + c.HalfDepth * cross + gap
        and math.abs(dx * bz + dz * bx) < d + c.HalfWidth * cross + c.HalfDepth * dot + gap
end
function P.site(c, profile, x, z, turn, origin, relocating)
    if not P.number(x) or not P.number(z) or not P.number(turn) or turn % 0.5 ~= 0 or turn < 0 or turn >= 4 then
        return "Проверь место и угол"
    end
    local w, d = P.size(c, turn)
    if x + w >= 30 and x - w < 38 then
        return "Слишком близко к воде"
    end
    if math.abs(x) + w > c.EdgeX - 6 or math.abs(z) + d > c.EdgeZ - 6 then
        return "За границей поляны"
    end
    if origin and P.dist(x, z, origin) > c.BuildRange then
        return "Подойди ближе"
    end
    if origin and P.intersects(c, x, z, turn, origin[1], origin[2], 0, 0, 0, 0.6) then
        return "Отойди от контура"
    end
    local function hit(xx, zz, ww, dd)
        return P.intersects(c, x, z, turn, xx, zz, ww, dd, 0, 0.45)
    end
    -- Never move or invalidate a legacy save. Protect standing spaces on new placement only.
    if origin then
        for _, pad in c.Rest do
            if hit(pad[1], pad[2], 0.74, 0.74) then
                return "Место у костра"
            end
        end
        for _, pad in c.Gathering do
            if hit(pad[1], pad[2], 0.9, 0.9) then
                return "Дорожка у ёлки"
            end
        end
        for _, pad in c.Meeting do
            if hit(pad[1], pad[2], 0.74, 0.74) then
                return "Место призыва"
            end
        end
    end
    for _, o in c.Bounds do
        if hit(o[1], o[2], o[3], o[4]) then
            return o[5]
        end
    end
    for _, o in c.Trees do
        if hit(o[1], o[2], 1.6, 1.6) then
            return "Дерево или пень"
        end
    end
    for _, o in { { -5, 10 }, { 8, -11 }, { -25, -2 }, { 28, 7 }, { -1, 26 }, { -11, 1 } } do
        if hit(o[1], o[2], 0.55, 0.55) then
            return "Фонарь или пень"
        end
    end
    for _, a in profile.orders or {} do
        if P.intersects(c, x, z, turn, a.x, a.z, c.HalfWidth, c.HalfDepth, a.turn, 1.25) then
            return "Место уже в очереди"
        end
    end
    for _, a in profile.tents do
        if relocating and a.id == relocating then
            continue
        end
        if P.intersects(c, x, z, turn, a.x, a.z, c.HalfWidth, c.HalfDepth, a.turn, 1.25) then
            return "Здесь уже есть постройка"
        end
    end
    return nil
end
function P.slope(values)
    local lo, hi = math.huge, -math.huge
    if #values ~= 9 then
        return "Нет опоры"
    end
    for _, v in values do
        if not P.number(v) then
            return "Нет опоры"
        end
        lo, hi = math.min(lo, v), math.max(hi, v)
    end
    if hi - lo > 0.46 or hi > 0.48 or lo < -0.25 then
        return "Нужна ровная площадка"
    end
    return nil
end
return P
