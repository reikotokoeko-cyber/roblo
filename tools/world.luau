-- Moon Winter, the grove of the Star. Run from the project root with lune run tools/world.
-- Every surface is a native Part or WedgePart. This generator reads no external assets.
local R = require("@lune/roblox")
local FS = require("@lune/fs")
local C = require("../src/shared/Config")
local V, CF, RGB, E = R.Vector3.new, R.CFrame.new, R.Color3.fromRGB, R.Enum
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local function rot(a, b, c)
    return R.CFrame.Angles(math.rad(a), math.rad(b), math.rad(c))
end
local function obj(cl, n, parent)
    local o = R.Instance.new(cl)
    o.Name = n
    o.Parent = parent
    return o
end
local function group(n, parent)
    return obj("Model", n, parent)
end
local camp = group("Camp")
local woods = group("Grove", camp)
local prop = group("Craft", camp)
local ground = group("Glade", camp)
local rim = group("Horizon", camp)
local gardens = group("MoonGarden", camp)
local tents = group("Tent")
local palette = {
    gift = 0xa41643,
    bottle = 0x123341,
    juniper = 0x35796a,
    holly = 0x184c45,
    creamice = 0xfff4da,
    iceblue = 0x5a9cbc,
    skyice = 0x90e4ff,
    ice = 0x76b4d6,
    shadowsnow = 0xa4bfda,
    snow = 0xfaf6ff,
    pine = 0x244358,
    needle = 0x204958,
    spruce = 0x577594,
    shade = 0x192b40,
    fir = 0x0d3445,
    meadow = 0xc9ddea,
    grass = 0x97bfd1,
    moss = 0x5e829a,
    fern = 0xf1f2ff,
    blossom = 0xee789c,
    blush = 0xffc1cf,
    flower = 0xb9adeb,
    glowFlower = 0x62cac9,
    gold = 0xefbd73,
    brass = 0xac6c45,
    copper = 0xd48057,
    warm = 0xff962e,
    candle = 0xffca78,
    ember = 0xf6541a,
    sun = 0xffd46b,
    fire = 0xf34c3c,
    flame = 0xff8b16,
    plum = 0x492036,
    rose = 0xc74875,
    ruby = 0x8d2446,
    book = 0x912249,
    edge = 0xffd48c,
    paper = 0xffe0b5,
    ink = 0x6c3957,
    cream = 0xf9dfc4,
    parchment = 0xd8a974,
    timber = 0x43273a,
    wood = 0x805050,
    beam = 0x251e2e,
    panel = 0x673743,
    bark = 0x492d3e,
    log = 0x955549,
    cut = 0xd99265,
    birch = 0xe3bfd2,
    birch1 = 0x41527a,
    birch2 = 0x8098bd,
    birch3 = 0xb9d0e1,
    birch4 = 0xffeff9,
    oak1 = 0x39304c,
    oak2 = 0x726689,
    oak3 = 0xc8c4da,
    oak4 = 0xfff8ff,
    iron = 0x1b1c30,
    steel = 0x42405d,
    roof = 0x221d39,
    shingle = 0x332d51,
    tile = 0x514874,
    slate = 0x4d4965,
    stone = 0x817b92,
    stoneHi = 0xa69199,
    cliff = 0x49547a,
    blue = 0x333552,
    mist = 0x59638c,
    water = 0x548eac,
    ripple = 0x94d2e5,
    dirt = 0x9eacca,
    dust = 0xb7c9dd,
    path = 0x8798b5,
    ash = 0x302430,
    wall = 0x9e6458,
    canvas = 0x9d325b,
    wax = 0xffe4bd,
    wine = 0x742241,
    jam = 0xe65486,
    gem = 0xff2962,
    frost = 0xb8d7ff,
    night = 0x302c4c,
}
local function color(k)
    local h = assert(palette[k], k)
    return RGB(math.floor(h / 65536) % 256, math.floor(h / 256) % 256, h % 256)
end
local function make(m, n, s, cf, k, mat, collide, shape, cl)
    local p = obj(cl or "Part", n, m)
    p.Size = s
    p.CFrame = cf
    p.Anchored = true
    p.Color = color(k)
    p.Material = E.Material[mat or "SmoothPlastic"]
    p.CanCollide = collide == true
    p.CanTouch = false
    p.TopSurface = E.SurfaceType.Smooth
    p.BottomSurface = E.SurfaceType.Smooth
    if shape then
        p.Shape = E.PartType[shape]
    end
    if
        m == rim
        or m == gardens
        or n == "Wisteria"
        or n == "FlowerSpray"
        or n == "Bud"
        or n == "Needle"
        or (n == "FirCrown" and cf.Y > 8)
        or n == "Roots"
        or n == "Bower"
        or n == "SnowBough"
        or n == "Notch"
        or n == "Crown"
        or n == "Dew"
        or n == "SnowRoof"
        or n == "Icicle"
        or mat == "Neon"
        or s.X * s.Y * s.Z < 0.155
    then
        p.CastShadow = false
    end
    if not p.CanCollide and (m == rim or m == ground or m == gardens or m == prop) then
        p.CanQuery = false
    end
    return p
end
local function box(m, n, x, y, z, w, h, d, k, mat, c, tilt)
    return make(m, n, V(w, h, d), CF(x, y, z) * (tilt or CF()), k, mat, c)
end
local function post(m, n, x, y, z, h, w, k, mat, c)
    return make(m, n, V(h, w, w), CF(x, y, z) * rot(0, 0, 90), k, mat, c, "Cylinder")
end
local function orb(m, n, x, y, z, w, h, d, k, mat, c)
    return make(m, n, V(w, h, d), CF(x, y, z), k, mat, c, "Ball")
end
local function span(m, n, a, b, w, h, k, mat, c)
    return make(m, n, V(w, h, (b - a).Magnitude), R.CFrame.lookAt((a + b) * 0.5, b), k, mat or "Wood", c)
end
local function beam(m, n, x, y, z, x1, y1, z1, w, k, mat, c)
    return span(m, n, V(x, y, z), V(x1, y1, z1), w, w, k, mat, c)
end
local function lamp(p, r, v, k)
    local l = obj("PointLight", "Glow", p)
    l.Brightness = v
    l.Range = r
    l.Color = color(k or "candle")
    l.Shadows = false
end
-- A triangle is split at the foot of its altitude. +Z is the high back of a Roblox wedge.
local function tri(m, n, a, b, t, d, k, mat)
    local u = b - a
    if (t - a):Dot(u) < 0 then
        a, t = t, a
    elseif (t - b):Dot(u) > 0 then
        b, t = t, b
    end
    u = b - a
    local f = math.clamp((t - a):Dot(u) / u:Dot(u), 0, 1)
    local h = a + u * f
    local up = t - h
    assert(up.Magnitude > 0.004, n)
    for _, endPoint in { a, b } do
        local leg = h - endPoint
        if leg.Magnitude > 0.004 then
            local y, z = up.Unit, leg.Unit
            local matrix = R.CFrame.fromMatrix((endPoint + t) * 0.5, y:Cross(z), y, z)
            make(m, n, V(d, up.Magnitude, leg.Magnitude), matrix, k, mat, false, nil, "WedgePart")
        end
    end
end
local function peak(m, n, cf, w, h, d, k, mat)
    tri(m, n, cf * V(-w / 2, 0, 0), cf * V(w / 2, 0, 0), cf * V(0, h, 0), d, k, mat)
end
local function roofPoint(m, n, cf, w, h, k, mat, alt)
    local tip = cf * V(0, h, 0)
    for j = 0, 3 do
        local side = cf * rot(0, 90 * j, 0)
        tri(
            m,
            n,
            side * V(-w / 2, 0, w / 2),
            side * V(w / 2, 0, w / 2),
            tip,
            math.min(0.16, w * 0.11),
            j % 2 == 1 and (alt or k) or k,
            mat
        )
    end
end
-- Small ornaments share a local XY face normal to +Z. The same silhouette recurs at the book, loft and tent.
local function tile(m, n, cf, x, y, z, w, h, d, k, mat, roll)
    return make(m, n, V(w, h, d), cf * CF(x, y, z) * rot(0, 0, roll or 0), k, mat)
end
local function line(m, n, cf, x, y, x2, y2, z, w, d, k, mat)
    local dx, dy = x2 - x, y2 - y
    return tile(
        m,
        n,
        cf,
        (x + x2) / 2,
        (y + y2) / 2,
        z,
        math.sqrt(dx * dx + dy * dy) + 0.015,
        w,
        d,
        k,
        mat,
        math.deg(math.atan2(dy, dx))
    )
end
local function disc(m, n, cf, u, v, z, diam, d, k, mat)
    return make(m, n, V(d, diam, diam), cf * CF(u, v, z) * rot(0, -90, 0), k, mat, false, "Cylinder")
end
local function kite(m, n, cf, w, h, d, k, mat)
    peak(m, n, cf, w, h * 0.5, d, k, mat)
    peak(m, n, cf * rot(0, 0, 180), w, h * 0.5, d, k, mat)
end
local function moon(m, cf, s, back, bright)
    disc(m, "Moon", cf, 0, 0, 0, 1.54 * s, 0.055, bright, "Neon")
    disc(m, "Eclipse", cf, 0.28 * s, 0.18 * s, 0.033, 1.23 * s, 0.051, back)
    tile(m, "Star", cf, 0.34 * s, 0.02 * s, 0.077, 0.32 * s, 0.32 * s, 0.04, bright, "Neon", 45)
    tile(m, "Spark", cf, 0.37 * s, 0.45 * s, 0.077, 0.118 * s, 0.118 * s, 0.038, bright, "Neon", 45)
end
local function wings(m, cf, s, k, r)
    for _, a in { -1, 1 } do
        local function p(x, y)
            return cf * V(a * x * s, y * s, 0)
        end
        tri(m, "Wing", p(0.1, -0.15), p(1.26, 0.55), p(0.64, 0.47), 0.085, k, "Metal")
        tri(m, "Wing", p(0.1, -0.15), p(1.26, 0.55), p(0.98, 0.04), 0.085, k, "Metal")
        tri(m, "Wing", p(0.08, -0.19), p(0.98, 0.04), p(0.6, -0.37), 0.085, k, "Metal")
        line(
            m,
            "Vein",
            cf,
            0.15 * a * s,
            0.07 * s,
            1.18 * a * s,
            0.52 * s,
            0.054,
            0.057 * s,
            0.036,
            "brass",
            "Metal"
        )
    end
    tile(m, "Bezel", cf, 0, 0, 0.045, 0.57 * s, 0.57 * s, 0.13, "gold", "Metal", 45)
    tile(m, "Heartstone", cf, 0, 0, 0.13, 0.365 * s, 0.365 * s, 0.1, r, "Neon", 45)
end
local function lantern(m, x, y, z, s, lit, yaw)
    s = s or 1
    local function band(n, dy, h, w, k)
        return post(m, n, x, y + dy * s, z, h * s, w * s, k, "Metal")
    end
    local glow = post(m, "HoneyGlass", x, y, z, 1.08 * s, 0.62 * s, "warm", "Neon")
    band("Chalice", -0.58, 0.16, 0.87, "iron")
    band("Gilt", -0.45, 0.08, 0.73, "gold")
    band("Gilt", 0.48, 0.07, 0.73, "gold")
    band("Eave", 0.57, 0.15, 1.02, "iron")
    local face = CF(x, y, z) * rot(0, yaw or 0, 0)
    roofPoint(m, "Hood", face * CF(0, 0.61 * s, 0), 0.91 * s, 0.61 * s, "iron", "Metal", "steel")
    band("Bud", 1.28, 0.2, 0.2, "gold")
    for _, a in { -1, 1 } do
        tile(m, "Cage", face, a * 0.31 * s, 0, 0, 0.085 * s, 1.07 * s, 0.1 * s, "iron", "Metal")
        line(
            m,
            "Rib",
            face,
            a * 0.313 * s,
            0.045 * s,
            0,
            0.469 * s,
            0.319 * s,
            0.045 * s,
            0.057 * s,
            "iron",
            "Metal"
        )
        line(
            m,
            "Scroll",
            face,
            a * 0.308 * s,
            -0.048 * s,
            0,
            -0.473 * s,
            0.319 * s,
            0.041 * s,
            0.057 * s,
            "iron",
            "Metal"
        )
        line(m, "Tab", face, a * 0.37 * s, -0.55 * s, 0, -0.9 * s, 0, 0.082 * s, 0.085 * s, "brass", "Metal")
        span(
            m,
            "Gilt",
            face * V(a * 0.44 * s, 0.624 * s, 0.449 * s),
            face * V(0, 1.21 * s, 0),
            0.047 * s,
            0.044 * s,
            "brass",
            "Metal"
        )
    end
    tile(m, "Pendant", face, 0, -0.98 * s, 0, 0.233 * s, 0.233 * s, 0.146 * s, "gem", "Neon", 45)
    tile(m, "Latch", face, 0, 0.02 * s, 0.332 * s, 0.133 * s, 0.133 * s, 0.036 * s, "ruby", "Metal", 45)
    if lit ~= false then
        lamp(glow, 13 * s, 1.65, "warm")
    end
end

-- The two banks are both buildable. Keep the original coordinate system for Moon saves.
local width, depth = C.EdgeX, C.EdgeZ
box(ground, "Meadow", (31 - width) / 2, -1, 0, width + 31, 2, depth * 2, "meadow", "Snow", true)
box(ground, "Meadow", (37 + width) / 2, -1, 0, width - 37, 2, depth * 2, "meadow", "Snow", true)
box(ground, "Creek", 34, -0.44, 0, 6, 0.63, depth * 2, "water", "Ice", true)
for i = 1, 56 do
    box(
        ground,
        "Ripple",
        34 + sin(i * 12) * 1.6,
        -0.108,
        i * 5 - 142,
        1.7,
        0.034,
        0.092,
        "ripple",
        "SmoothPlastic",
        false,
        rot(0, i * 16, 0)
    )
end
for _, z in { -109, -46, 54, 111 } do
    box(ground, "Bridge", 34, 0.17, z, 11, 0.34, 6, "wood", "WoodPlanks", true)
    for _, u in { -1, 1 } do
        box(ground, "Rail", 34, 1.9, z + u * 2.86, 11, 0.25, 0.25, "beam", "Wood", true)
        box(ground, "RimFrost", 34, 2.07, z + u * 2.86, 11, 0.14, 0.32, "snow", "Snow")
        for _, x in { 29, 39 } do
            post(ground, "Pile", x, 1.24, z + u * 2.86, 2.6, 0.56, "timber", "Wood", true)
            orb(ground, "PathLight", x, 2.82, z + u * 2.86, 0.53, 0.69, 0.53, "candle", "Neon")
        end
    end
end
for j = -1, 1, 2 do
    box(
        ground,
        "Bank",
        34 + 3 * j,
        -0.5,
        0,
        1.55,
        1.1,
        depth * 2,
        "shadowsnow",
        "Snow",
        true,
        rot(0, 0, j * 15)
    )
    box(ground, "Beam", 34, 0.22, 10 + 2.55 * j, 10, 0.38, 0.32, "beam", "Wood", true)
    box(ground, "Rail", 34, 2, 10 + 2.55 * j, 9.7, 0.18, 0.22, "wood", "Wood", true)
    for _, x in { 30, 34, 38 } do
        post(ground, "Pile", x, 0.68, 10 + 2.55 * j, 3.3, 0.46, "timber", "Wood", true)
    end
end
for x = 0, 10 do
    box(
        ground,
        "Bridge",
        29.5 + x * 0.9,
        0.27,
        10,
        0.87,
        0.27,
        5.5,
        x % 2 == 0 and "log" or "wood",
        "Wood",
        true
    )
end

-- Two swept runs of flagstone lead from the spawn to the lectern and from the fire to the workshop.
local function footpath(x, z, x1, z1, count, width, seed)
    for i = 0, count - 1 do
        local f = (i + 0.5) / count
        local s = i + seed
        local px, pz = x + (x1 - x) * f, z + (z1 - z) * f
        local yaw = math.deg(math.atan2(x1 - x, z1 - z))
        local cf = CF(px, 0.027 + 0.002 * seed, pz) * rot(0, yaw, 0)
        local step = math.sqrt((x1 - x) ^ 2 + (z1 - z) ^ 2) / count
        make(
            ground,
            "EarthenPath",
            V(width * (0.91 + 0.09 * cos(s)), 0.042, step * 1.25),
            cf * rot(0, 4 * sin(s), 0),
            "dirt",
            "Ground"
        ).CastShadow =
            false
        for _, side in { -1, 1 } do
            local part = make(
                ground,
                "WornFlagstone",
                V(width * (0.37 + 0.065 * cos(s * 5 + side)), 0.073, step * (0.76 + 0.11 * cos(s + side))),
                cf
                    * CF(width * side * 0.226 + 0.24 * cos(s * 3), 0.032 + 0.004 * side, 0.10 * side)
                    * rot(0, 5 * sin(s + side), 0),
                ({ "path", "slate", "dust", "path" })[(s + side) % 4 + 1],
                "Slate"
            )
            part.CastShadow = false
        end
    end
end
footpath(0, 18, 0, 4.5, 8, 4.75, 1)
footpath(-1, 4.5, -2.1, -4.7, 6, 3.8, 2)
footpath(-2.1, -4.7, -13, -5.65, 7, 3.55, 3)
footpath(-1, 4.8, -7.9, 3.8, 4, 2.85, 4)
footpath(1.8, 12, 29.7, 10, 11, 3.05, 6)
for _, dir in { -1, 1 } do
    local z = 10 + dir * 2.55
    for _, x in { 30, 34, 38 } do
        post(ground, "BronzeCap", x, 2.43, z, 0.22, 0.61, "brass", "Metal")
        box(ground, "BridgeGem", x, 2.76, z, 0.34, 0.34, 0.34, "gem", "Neon", false, rot(0, 0, 45))
    end
    for i = 1, 4 do
        local x = 29 + i * 2
        beam(ground, "Arc", x - 1, 1.9, z, x, 0.87, z, 0.12, "iron", "Metal")
        beam(ground, "Arc", x, 0.87, z, x + 1, 1.9, z, 0.12, "iron", "Metal")
    end
end

local spawn = make(camp, "Start", V(4, 0.25, 4), CF(0, 0.15, 14), "meadow", nil, false, nil, "SpawnLocation")
spawn.Transparency = 1
spawn.Neutral = true
spawn.Duration = 0
spawn.CanQuery = false
-- Clear stops behind the skyline, so a player can't enter an adjacent player's plot.
for _, side in
    {
        { -width, 0, 1, 2 * depth },
        { width, 0, 1, 2 * depth },
        { 0, -depth, 2 * width, 1 },
        { 0, depth, 2 * width, 1 },
    }
do
    local wall = box(rim, "Boundary", side[1], 20, side[2], side[3], 50, side[4], "blue", nil, true)
    wall.Transparency = 1
    wall.CastShadow = false
end
local function rock(m, x, z, s, angle)
    box(m, "Stone", x, s * 0.24, z, s * 1.4, s, s * 1.2, "slate", "Slate", true, rot(15, angle, -17))
    box(
        m,
        "Lichen",
        x + 0.3 * s,
        s * 0.42,
        z,
        s * 0.92,
        s * 0.74,
        s,
        "stone",
        "Slate",
        false,
        rot(9, angle + 21, -24)
    )
end
for i = 1, 54 do
    local a = 2 * pi * i / 54
    local x, z = sin(a), cos(a)
    local r = 1 / math.max(abs(x) / (width + 22), abs(z) / (depth + 25))
    -- A layered alpine contour with irregular facets. The snow shares each summit's slope.
    local h = 24 + 9.5 * (cos(i * 1.73) + 1) + 7 * sin(i * 0.57)
    local spanX = 27 + 4 * cos(i * 2.93)
    local cf = CF(x * r, -4, z * r) * rot(0, math.deg(a) + 18 * sin(i * 1.82), 0)
    local apex = spanX * 0.145 * sin(i * 3.76)
    local l = V(-spanX * 0.5, 0, 0)
    local b = V(spanX * 0.5, 0, 0)
    local tip = V(apex, h, 0)
    local ice = 0.38 + 0.1 * cos(i * 0.86)
    tri(rim, "Crag", cf * l, cf * b, cf * tip, 14, if i % 3 == 0 then "blue" else "cliff", "Slate")
    tri(
        rim,
        "Summit",
        cf * tip:Lerp(l, ice),
        cf * tip:Lerp(b, ice),
        cf * (tip + V(0, 0.64, 0)),
        14.72,
        "shadowsnow",
        "Snow"
    )
    if i % 2 == 0 then
        tri(
            rim,
            "Ridge",
            cf * (l + V(0, 0, -6.9)),
            cf * V(apex + 0.37 * spanX, 0, -6.9),
            cf * V(apex - 1, h * 0.69, -7.53),
            3.97,
            "mist",
            "Slate"
        )
    end
end
-- Beyond the boundary a ruined arcade frames the sky. It is scenery, never a copy of a player's house.
local function tower(x, z, y, w, h)
    local m = rim
    box(m, "DarkTower", x, y * 0.5, z, w, y, w, "blue", "Slate")
    box(m, "Parapet", x, y, z, w + 0.65, 0.81, w + 0.65, "slate", "Slate")
    roofPoint(m, "Pinnacle", CF(x, y + 0.25, z), w + 1.55, h, "night", "Slate", "roof")
    post(m, "Needle", x, y + h + 0.88, z, 2.6, 0.24, "iron", "Metal")
    for i = -1, 1 do
        local f = CF(x + i * w * 0.225, y - 4.65, z + w * 0.5 + 0.03)
        tile(m, "BellLight", f, 0, 0, 0, w * 0.092, 3, 0.08, i == 0 and "gold" or "blossom", "Neon")
        peak(m, "BellArch", f * CF(0, 1.5, 0), w * 0.092, 1.09, 0.09, "gold", "Neon")
    end
end
tower(-13, -169, 37, 9, 18)
tower(1, -171, 46, 9, 22)
tower(7, -170, 21, 4.7, 10)
tower(-32, -163, 18, 5, 9)
for i = 1, 8 do
    local x = -42 + i * 10
    box(rim, "Wall", x, 7, -160, 10.5, 13 + sin(i * 5) * 4, 5, "cliff", "Rock")
end
for j = 0, 3 do
    local x = -13 + j * 8
    box(rim, "Pier", x, 7.65, -151, 1.66, 15.3, 2, "slate", "Slate")
    box(rim, "Capital", x, 12.15, -151, 2.81, 0.56, 2.59, "stone", "Slate")
    peak(rim, "Spire", CF(x, 15.3, -151), 2.05, 3, 2, "blue", "Slate")
    if j < 3 then
        for _, sign in { -1, 1 } do
            tri(
                rim,
                "Vault",
                V(x + 4, 15.24, -151),
                V(x + 4 + sign * 3.52, 15.24, -151),
                V(x + 4 + sign * 3.52, 9.2, -151),
                1.5,
                "slate",
                "Slate"
            )
            beam(
                rim,
                "VaultRim",
                x + 4,
                14.92,
                -150.1,
                x + 4 + sign * 3.56,
                8.73,
                -150.1,
                0.31,
                "stone",
                "Slate"
            )
        end
        box(rim, "Arcade", x + 4, 15.43, -151, 8, 0.71, 2.1, "blue", "Slate")
    end
end
local function fir(m, x, z, s, collidable)
    local far = m == rim
    post(m, "Trunk", x, 3.35 * s, z, 6.7 * s, 1.11 * s, "bark", "Wood", collidable)
    local r = rot(0, far and math.deg(math.atan2(x, z)) + 15 * sin(x) or 17 * cos(x * 2), 0)
    local compact = not far and (tonumber(m.Name:match("%d+")) or 0) > 9
    for level = 0, (if far then 1 elseif compact then 2 else 3) do
        local low = (if far then 2.25 + level * 4.27 else 3.35 + level * (if compact then 3.55 else 2.78)) * s
        local w = (if far then 10.82 - level * 3.04 else 8.6 - level * (if compact then 1.84 else 1.53)) * s
        local h = (if far then 9.84 - level * 0.75 else 6.2 - level * 0.1) * s
        local k = ({ "bottle", "holly", "juniper", "frost" })[level + 1]
        local cf = CF(x + 0.32 * s * cos(x + level), low, z) * r * rot(0, level * 15, 0)
        if far then
            -- A deep triangular prism instead of a nearly flat silhouette, snow off-axis.
            peak(
                m,
                "Frond",
                cf * rot(0, 0, 5 * sin(x)),
                w,
                h,
                w * 0.59,
                if level == 1 then "frost" else "fir",
                "Snow"
            )
            if level == 0 then
                peak(
                    m,
                    "Bough",
                    cf * rot(0, 0, 5 * sin(x)) * CF(0, h * 0.24, 0),
                    w * 0.816,
                    h * 0.79,
                    w * 0.614,
                    "shadowsnow",
                    "Snow"
                )
            end
        else
            if compact then
                for _, angle in { 0, 90 } do
                    peak(m, "FirCrown", cf * rot(0, angle, 0), w * 0.868, h, w * 0.523, k, "Grass")
                    peak(
                        m,
                        "SnowBough",
                        cf * rot(0, angle, 0) * CF(0, h * 0.26, 0),
                        w * 0.673,
                        h * 0.788,
                        w * 0.531,
                        if level == 0 then "shadowsnow" else "snow",
                        "Snow"
                    )
                end
                continue
            end
            roofPoint(
                m,
                "FirCrown",
                cf,
                w * 0.82,
                h,
                k,
                "Grass",
                ({ "fir", "shade", "pine", "needle" })[level + 1]
            )
            roofPoint(
                m,
                "SnowBough",
                cf * CF(0, h * 0.235, 0),
                w * 0.679,
                h * 0.803,
                if level == 0 then "shadowsnow" else "snow",
                "Snow",
                "frost"
            )
            if not compact then
                if level < 3 then
                    for _, sign in { -1, 1 } do
                        local edge = cf * CF(0.16 * w * sign, 0.29 * s, w * 0.387)
                        peak(
                            m,
                            "Needle",
                            edge * rot(0, 0, 180 + sign * 7),
                            2.1 * s,
                            0.934 * s,
                            0.29 * s,
                            k,
                            "Grass"
                        )
                    end
                end
            end
        end
    end
end
-- Low-cost far treeline and snow banks behind the four invisible walls.
for i = 1, 70 do
    local a = i * 2 * pi / 70
    local x, z = sin(a), cos(a)
    local r = 1 / math.max(abs(x) / (width + 3), abs(z) / (depth + 3))
    x, z = x * r, z * r
    local s = 0.9 + (i * 7 % 11) * 0.136
    fir(rim, x, z, s, false)
    local bank = orb(rim, "SnowBank", x, 0.32, z, 13 + 6 * sin(i), 3.4 * s, 13 + 6 * cos(i), "snow", "Snow")
    bank.CanQuery = false
end
rock(prop, 23, -14, 3.1, 40)
rock(prop, 21.5, -12, 1.2, 7)
for i, t in C.Trees do
    local x, z, kind = table.unpack(t)
    local m = group("Tree" .. i, woods)
    m:SetAttribute("TreeId", i)
    m:SetAttribute("Species", kind)
    if kind == "Сосна" then
        fir(m, x, z, 1, true)
    else
        local b = kind == "Берёза"
        local bark = b and "birch" or "bark"
        local crown = b and "birch" or "oak"
        local scale = b and 1 or 1.22
        post(m, "Trunk", x, 3.45, z, 6.9, b and 1.05 or 1.57, bark, "Wood", true)
        if b then
            for j = 1, 6 do
                box(
                    m,
                    "Notch",
                    x + 0.13 * sin(j),
                    j * 0.93,
                    z + 0.491,
                    0.43,
                    0.15,
                    0.12,
                    "timber",
                    "Wood",
                    false,
                    rot(0, 12, j * 32)
                )
            end
        end
        for _, side in { -1, 1 } do
            local tx = x + side * 2.59 * scale
            local ty = 7.12 + side * 0.71 + sin(i)
            beam(m, "Branch", x, 3.4, z, tx, ty, z + 0.5, 0.54, bark)
            beam(m, "Twig", tx, ty - 0.22, z + 0.5, tx + side * 1.66, ty + 0.48, z + 0.94, 0.21, bark)
            orb(m, "Bower", tx, ty + 0.6, z + 0.21, 5.81 * scale, 3.65, 5.8, crown .. "1", "Grass")
            orb(m, "Bower", tx + 0.36, ty + 1.26, z + 0.28, 5.46 * scale, 3.45, 5.32, crown .. "2", "Grass")
            orb(m, "Bower", tx + 1.52 * side, ty + 1.01, z + 1.56, 3.55, 2.22, 3.11, crown .. "3", "Grass")
            for j = 1, (if i <= 9 then 3 else 1) do
                local len = 1.12 + 0.81 * sin(j * 4 + i)
                local bx = tx + j - 1.92
                orb(
                    m,
                    "FlowerSpray",
                    bx,
                    ty + 0.33,
                    z + 2.43,
                    1.92,
                    2.09,
                    1.72,
                    crown .. (j == 2 and "2" or "3"),
                    "Grass"
                )
                orb(
                    m,
                    "Wisteria",
                    bx + 0.18,
                    ty - len * 0.39,
                    z + 2.56,
                    0.964,
                    len * 1.41,
                    1.12,
                    crown .. (j == 2 and "3" or "2"),
                    "Grass"
                )
                orb(m, "Bud", bx + 0.157, ty - len * 0.99, z + 2.60, 0.491, 0.716, 0.55, crown .. "4", "Grass")
            end
        end
        orb(m, "Crown", x, 9.33, z - 0.61, 7.32 * scale, 5.02, 6.8, crown .. "2", "Grass")
        orb(m, "Crown", x - 0.54, 10.65, z - 0.6, 6.79 * scale, 3.85, 6.52, crown .. "3", "Grass")
        orb(m, "Crown", x + 1.57, 11.43, z - 0.41, 4.2 * scale, 2.34, 4.46, crown .. "4", "Grass")
        orb(m, "Crown", x - 2.11, 9.75, z + 2, 3.36, 2.71, 3.46, crown .. "4", "Grass")
    end
    -- Keep the view from the lectern to the Star Square clear.
    if i == 3 or i == 5 then
        for _, o in m:GetChildren() do
            if o.Name ~= "Trunk" and o.Name ~= "Notch" and o.Name ~= "Branch" and o.Name ~= "Twig" then
                o:Destroy()
            end
        end
        local dir = if i == 3 then 1 else -1
        for _, s in { -1, 1 } do
            local y = 7.12 + s * 0.71 + sin(i)
            local u = x + s * 3.17
            beam(
                m,
                "IcicleLimb",
                u,
                y - 0.3,
                z + 0.5,
                u + s * 0.76,
                y + 1.67,
                z - 0.23,
                0.22,
                (if kind == "Берёза" then "birch" else "bark"),
                "Wood"
            )
            orb(m, "Cap", u + s * 0.76, y + 1.67, z - 0.23, 2.92, 1.27, 2.127, "snow", "Snow")
            orb(m, "Cap", u + s * 1.44, y + 0.32, z + 0.81, 1.96, 1.07, 2.28, "shadowsnow", "Snow")
            for k = 1, 3 do
                local ox = u + s * (0.46 + 0.27 * k)
                local height = 0.54 + 0.65 * math.abs(sin(k * 3.68 + i))
                peak(
                    m,
                    "Icicle",
                    CF(ox, y + 0.13, z + 1.69) * rot(0, 0, 180),
                    0.23,
                    height,
                    0.152,
                    "frost",
                    "Ice"
                )
            end
        end
        beam(m, "Bough", x, 6.4, z, x + dir * 1.14, 10.74, z - 1.56, 0.45, "bark", "Wood")
        orb(m, "Crown", x + dir * 1.24, 10.611, z - 1.77, 3.74, 2, 3.21, "shadowsnow", "Snow")
        orb(m, "Crown", x + dir * 1.55, 11.13, z - 1.66, 3.26, 1.77, 3.11, "snow", "Snow")
    end
    if kind == "Берёза" then
        for _, side in { -1, 1 } do
            local tx = x + 3.17 * side
            local high = 6.79 + 0.66 * side + sin(i)
            local low = high - 2.25 - 0.43 * side
            box(m, "Twine", tx, (high + low) / 2, z + 0.52, 0.035, high - low, 0.035, "brass", "Metal")
            box(
                m,
                "Bead",
                tx,
                low + 0.237,
                z + 0.52,
                0.139,
                0.145,
                0.138,
                "gold",
                "Metal",
                false,
                rot(0, 0, 45)
            )
            kite(m, "Bellflower", CF(tx, low, z + 0.52), 0.405, 0.68, 0.185, "blossom", "Neon")
        end
    end
    post(m, "Roots", x, 0.28, z, 0.56, 1.96, "bark", "Wood", false).CanQuery = false
end

for i = 1, 5 do
    local x, z = -29 + i * 0.46, 12 + math.cos(i)
    orb(prop, "BerryBush", x, 1, z, 2.75, 2.6, 2.65, "needle", "Grass", true)
    for j = 1, 4 do
        orb(
            prop,
            "Berry",
            x + math.cos(i * j),
            1.75 + math.sin(i * j) * 0.4,
            z + 0.9,
            0.28,
            0.33,
            0.28,
            "rose",
            "SmoothPlastic"
        )
    end
end
post(prop, "Stump", -11, 0.8, 1, 1.6, 2, "bark", "Wood", true)
post(prop, "Rings", -11, 1.61, 1, 0.05, 1.8, "cut", "Wood")
for i = 1, 3 do
    local z = i == 3 and 1 or (i == 1 and 0.45 or 1.55)
    local y = i == 3 and 1.5 or 0.55
    make(prop, "Timber", V(5.5, 1.03, 1.03), CF(-15, y, z), "wood", "Wood", true, "Cylinder")
    post(prop, "LogPeg", -15 + (i - 2) * 2, 1, -0.15, 2, 0.26, "timber", "Wood", true)
    make(prop, "Cut", V(0.08, 0.82, 0.82), CF(-12.22, y, z), "cut", "Wood", false, "Cylinder")
end

-- Ember bed and chipped stone. Part flames remain readable even at low particle settings.
local fire = group("Hearth", camp)
local fx, fz = table.unpack(C.Hearth)
post(fire, "Ash", fx, 0.13, fz, 0.22, 5.9, "ash", "Slate", true)
post(fire, "Rim", fx, 0.25, fz, 0.16, 4.9, "iron", "Metal")
post(fire, "Coal", fx, 0.38, fz, 0.1, 3.65, "fire", "Neon")
for i = 1, 15 do
    local a = i * pi * 2 / 15
    local x, z = fx + 2.67 * sin(a), fz + 2.67 * cos(a)
    box(
        fire,
        "Stone",
        x,
        0.42,
        z,
        1.12,
        0.74 + 0.17 * cos(i * 5),
        0.83,
        i % 2 == 0 and "stone" or "slate",
        "Slate",
        true,
        rot(4 * sin(i), math.deg(a), 6 * cos(i))
    )
    if i % 3 == 0 then
        local cf = CF(x, 0.45, z) * rot(0, math.deg(a), 0)
        tile(fire, "HearthStud", cf, 0, 0, 0.43, 0.31, 0.31, 0.068, "brass", "Metal", 45)
        tile(fire, "HearthEye", cf, 0, 0, 0.475, 0.176, 0.176, 0.06, "ember", "Neon", 45)
    end
end
for i = 1, 6 do
    local a = i * pi / 3
    beam(fire, "Char", fx + sin(a) * 2.12, 0.45, fz + cos(a) * 2.12, fx - 0.28, 1.62, fz, 0.58, "timber")
end
local live = orb(fire, "Hot", fx, 1.18, fz, 1.55, 1.69, 1.51, "flame", "Neon")
local flame = obj("Fire", "Flame", live)
flame.Size = 3.6
flame.Heat = 5
flame.Color = color("candle")
flame.SecondaryColor = color("fire")
lamp(live, 19, 2.53, "flame")
for i = 1, 5 do
    local t = i * pi * 0.4
    local h = 1.22 + 0.73 * sin(i * 2)
    local cf = CF(fx + 0.656 * cos(t), 0.83, fz + 0.656 * sin(t)) * rot(0, 90 - i * 45, 13 * cos(t))
    roofPoint(fire, "Flare", cf, 0.77, h, i % 3 == 0 and "flame" or "ember", "Neon")
end
roofPoint(fire, "Tongue", CF(fx, 1.21, fz) * rot(0, 4, -8), 1.27, 1.82, "flame", "Neon")
roofPoint(fire, "Tongue", CF(fx + 0.23, 1.14, fz + 0.41) * rot(0, 4, 12), 0.86, 1.29, "sun", "Neon")
for i = 1, 12 do
    local s = 0.04 + i % 4 * 0.019
    box(
        fire,
        "Cinder",
        fx + sin(i * 1.2) * 1.03,
        1.99 + 0.275 * i,
        fz + cos(i * 3) * 0.93,
        s,
        s * 1.33,
        s,
        "flame",
        "Neon",
        false,
        rot(15, i * 8, 34)
    )
end

-- The gilded book. The panels, page markings and ornaments are all geometry, including the little pair of wings.
local book = group("Book", camp)
local bx, bz = table.unpack(C.Book)
post(book, "Step", bx, 0.16, bz, 0.25, 4.25, "blue", "Slate", true)
post(book, "Inlay", bx, 0.31, bz, 0.09, 3.98, "brass", "Metal")
post(book, "Ring", bx, 0.38, bz, 0.085, 3.65, "plum", "Slate")
post(book, "Inlay", bx, 0.45, bz, 0.07, 2.92, "gold", "Metal")
post(book, "Foot", bx, 0.59, bz, 0.28, 2.72, "steel", "Slate", true)
post(book, "Pillar", bx, 1.65, bz, 2.25, 1.25, "timber", "Wood", true)
for i = 0, 11 do
    local cf = CF(bx, 0.44, bz) * rot(0, 30 * i, 0)
    tile(
        book,
        "MoonDial",
        cf,
        0,
        0,
        1.63,
        0.185,
        0.045,
        0.185,
        i % 3 == 0 and "gem" or "gold",
        i % 3 == 0 and "Neon" or "Metal"
    )
    if i % 2 == 0 then
        tile(book, "Fluting", cf, 0, 1.05, 0.61, 0.14, 1.75, 0.18, "brass", "Metal")
        tile(book, "Pearl", cf, 0, 0.94, 0.76, 0.18, 0.18, 0.1, "blossom", "Neon", 45)
    end
end
for _, h in { 0.77, 1.04, 2.34, 2.54 } do
    post(book, "Band", bx, h, bz, 0.13, 1.57, "gold", "Metal")
end
local desk = CF(bx, 2.95, bz) * rot(24, 0, 0)
make(book, "Desk", V(3.97, 0.29, 2.87), desk, "timber", "Wood", true)
make(book, "Fillet", V(3.99, 0.053, 2.88), desk * CF(0, 0.057, 0), "brass", "Metal")
make(book, "Velvet", V(3.75, 0.07, 2.77), desk * CF(0, 0.176, 0), "plum", "Fabric")
for _, s in { -1, 1 } do
    local cf = desk * CF(s * 0.825, 0.346, 0) * rot(0, 0, 4.9 * s)
    make(book, "Binding", V(1.67, 0.145, 2.54), cf, "book", "Fabric")
    make(book, "Gilding", V(1.57, 0.16, 2.36), cf * CF(0, 0.126, 0), "parchment", "SmoothPlastic")
    make(book, "Leaf", V(1.56, 0.065, 2.34), cf * CF(0, 0.229, 0), "paper")
    for _, j in { -1, 1 } do
        make(book, "Cap", V(0.29, 0.083, 0.34), cf * CF(0.698 * s, 0.068, j * 1.105), "gold", "Metal")
    end
    local ink = cf * CF(0, 0.27, 0) * rot(-90, 0, 0)
    for _, side in { -1, 1 } do
        tile(book, "Margin", ink, 0.683 * side, 0, 0, 0.017, 2.11, 0.009, "brass")
        tile(book, "Margin", ink, 0, 1.02 * side, 0, 1.42, 0.018, 0.009, "brass")
        tile(book, "Fleur", ink, 0.65 * s, 0.98 * side, 0.011, 0.107, 0.107, 0.014, "rose", nil, 45)
    end
    for j = 0, 4 do
        local w = ({ 0.92, 1.06, 0.79, 1.02, 0.52 })[j + 1]
        tile(
            book,
            "Calligraphy",
            ink,
            0.02 * s - 0.02,
            -0.179 - j * 0.164,
            0.007,
            w,
            0.032,
            0.014,
            j == 4 and "ruby" or "ink"
        )
        if j ~= 4 then
            tile(book, "Stop", ink, -0.57 * s, -0.175 - j * 0.164, 0.01, 0.051, 0.051, 0.022, "rose", nil, 45)
        end
    end
    if s < 0 then
        local seal = ink * CF(0, 0.45, 0.025)
        disc(book, "Illumination", seal, 0, 0, 0, 0.864, 0.016, "ruby")
        moon(book, seal * CF(0, 0, 0.017), 0.415, "ruby", "edge")
    else
        wings(book, ink * CF(0, 0.48, 0.018), 0.441, "wine", "gem")
        for _, j in { -1, 1 } do
            tile(book, "TinyStar", ink, 0.49 * j, 0.16, 0.019, 0.079, 0.079, 0.02, "rose", nil, 45)
        end
        tile(book, "Drop", ink, 0, 0.154, 0.023, 0.153, 0.153, 0.023, "brass", "Metal", 45)
    end
    for j = 1, 2 do
        local x, z = bx + s * (j == 1 and 1.72 or 1.82), bz - (j == 1 and 1.02 or 0.41)
        local y0 = (j == 1 and 3.59 or 3.25)
        local h = (j == 1 and 1.11 or 0.66) + 0.088 * s
        post(book, "Holder", x, y0, z, 0.13, 0.37, "gold", "Metal")
        post(book, "Candle", x, y0 + h / 2, z, h, 0.215, "wax")
        post(book, "Wax", x, y0 + h - 0.093, z, 0.16, 0.24, "cream")
        local wick = orb(book, "Wick", x, y0 + h + 0.145, z, 0.132, 0.302, 0.137, "candle", "Neon")
        if j == 1 then
            lamp(wick, 6.7, 0.82, "warm")
        end
    end
    beam(book, "WingBrace", bx + s * 0.42, 1.45, bz, bx + s * 1.79, 2.83, bz + 0.19, 0.19, "beam")
    beam(
        book,
        "GoldBrace",
        bx + s * 0.5,
        1.38,
        bz + 0.14,
        bx + s * 1.81,
        2.74,
        bz + 0.33,
        0.067,
        "gold",
        "Metal"
    )
end
make(book, "Spine", V(0.133, 0.115, 2.59), desk * CF(0, 0.508, 0), "brass", "Metal")
make(book, "Silk", V(0.168, 0.04, 1.44), desk * CF(0.083, 0.586, 0.652), "rose", "Fabric")
box(book, "Ribbon", bx + 0.11, 2.248, bz + 1.52, 0.23, 1.31, 0.062, "wine", "Fabric")
wings(book, CF(bx + 0.11, 1.92, bz + 1.583), 0.72, "brass", "gem")
box(book, "Drop", bx + 0.11, 1.42, bz + 1.66, 0.195, 0.195, 0.13, "gem", "Neon", false, rot(0, 0, 45))
local page = make(book, "Touch", V(4.08, 0.28, 2.94), desk * CF(0, 0.642, 0), "paper")
page.Transparency = 1
page.CastShadow = false
-- A small floating stone and two crescent shards guide the eye without hiding the pages.
local sigil = CF(bx, 4.56, bz - 1.03)
kite(book, "Prism", sigil, 0.44, 0.87, 0.143, "gem", "Neon")
kite(book, "Facet", sigil * CF(0, 0, 0.109), 0.195, 0.63, 0.06, "blush", "Neon")
for _, s in { -1, 1 } do
    line(book, "Halo", sigil, s * 0.17, -0.57, s * 0.61, -0.12, 0, 0.055, 0.094, "gold", "Metal")
    line(book, "Halo", sigil, s * 0.61, -0.12, s * 0.54, 0.25, 0, 0.053, 0.09, "gold", "Metal")
    tile(book, "Firefly", sigil, s * 0.54, 0.337, 0, 0.116, 0.116, 0.116, "candle", "Neon", 45)
    tile(book, "Firefly", sigil, s * 0.94, -0.125 * s, 0, 0.082, 0.082, 0.087, "gem", "Neon", 45)
end

-- Half-timbered workshop. One lit lancet is reused on both sides, the entrance and the watch lantern.
local shop = group("Store", camp)
local sx, sz = table.unpack(C.Store)
local front = CF(sx, 0, sz + 4.72)
local function lancet(m, cf, w, h, lit)
    local peakH = w * 0.63
    local hh = h - peakH
    local panel = cf * CF(0, hh / 2, 0)
    tile(m, "Casing", panel, 0, 0, 0, w + 0.37, hh + 0.19, 0.23, "beam", "Wood")
    peak(m, "Arch", cf * CF(0, hh, 0), w + 0.36, peakH + 0.29, 0.23, "beam", "Wood")
    local pane = tile(m, "Pane", panel, 0, 0, 0.15, w, hh, 0.095, "warm", "Neon")
    peak(m, "Fanlight", cf * CF(0, hh, 0.15), w, peakH, 0.098, "candle", "Neon")
    tile(m, "Transom", panel, 0, hh / 2, 0.26, w + 0.25, 0.106, 0.117, "beam", "Wood")
    tile(m, "Bar", panel, 0, 0.08, 0.26, 0.093, hh + 0.11, 0.117, "timber", "Wood")
    tile(m, "Rail", panel, 0, -0.18, 0.26, w + 0.06, 0.103, 0.118, "timber", "Wood")
    for _, a in { -1, 1 } do
        line(m, "Tracery", cf, a * w * 0.49, hh * 0.69, 0, hh, 0.26, 0.075, 0.117, "iron", "Metal")
        line(m, "ArchTrim", cf, a * (w / 2 + 0.19), hh, 0, h + 0.256, 0.21, 0.108, 0.18, "brass", "Metal")
    end
    tile(m, "Rose", cf, 0, hh + 0.235, 0.26, w * 0.245, w * 0.245, 0.12, "gem", "Neon", 45)
    tile(m, "Sill", cf, 0, -0.1, 0.14, w + 0.66, 0.17, 0.55, "log", "Wood")
    if lit then
        lamp(pane, 12, 1.53, "warm")
    end
end
box(shop, "Base", sx, 0.37, sz, 14.4, 0.81, 10, "slate", "Slate", true)
box(shop, "Shell", sx, 3.96, sz, 13.54, 6.48, 9.34, "panel", "WoodPlanks", true)
for j = 0, 6 do
    tile(
        shop,
        "Footstone",
        front,
        (j - 3) * 2,
        0.444,
        0.277,
        1.97,
        0.524,
        0.31,
        j % 2 == 0 and "stone" or "slate",
        "Slate"
    )
end
-- The two slopes at each eave form a kicked roof with a steep upper pitch.
peak(shop, "Gable", CF(sx, 7.05, sz), 13.72, 8.01, 9.39, "wood", "WoodPlanks")
local function rafter(m, n, cf, x0, y0, x1, y1, z, thick, depth, k, mat)
    local dx, dy = x1 - x0, y1 - y0
    return make(
        m,
        n,
        V(math.sqrt(dx * dx + dy * dy) + 0.076, thick, depth),
        cf * CF((x0 + x1) / 2, (y0 + y1) / 2, z) * rot(0, 0, math.deg(math.atan2(dy, dx))),
        k,
        mat
    )
end
for _, s in { -1, 1 } do
    for _, q in { -1, 1 } do
        box(shop, "Post", sx + s * 6.69, 3.94, sz + q * 4.66, 0.54, 6.56, 0.54, "beam", "Wood", true)
        box(shop, "Socket", sx + s * 6.69, 1, sz + q * 4.66, 0.75, 0.86, 0.75, "stone", "Slate")
        box(shop, "Band", sx + s * 6.69, 1.51, sz + q * 4.66, 0.77, 0.13, 0.77, "brass", "Metal")
        box(shop, "Capital", sx + s * 6.69, 6.69, sz + q * 4.66, 0.83, 0.44, 0.83, "timber", "Wood")
    end
    box(shop, "Tie", sx, 7.04, sz + s * 4.71, 14.32, 0.46, 0.49, "beam", "Wood")
    box(shop, "Tie", sx + s * 6.74, 6.84, sz, 0.46, 0.48, 9.93, "timber", "Wood")
    local root = CF(sx, 0, sz)
    for _, v in { { 0, 15.18, 4.95, 8.69, 5 }, { 4.95, 8.69, 8.29, 6.79, 3 } } do
        local x0, y0, x1, y1, n = table.unpack(v)
        rafter(shop, "Roof", root, x0 * s, y0, x1 * s, y1, 0, 0.37, 12.19, "roof", "Slate")
        rafter(shop, "SnowRoof", root, x0 * s, y0 + 0.51, x1 * s, y1 + 0.51, 0, 0.224, 11.74, "snow", "Snow")
        for j = 1, n do
            local t, u = (j - 1) / n, j / n
            local off = 0.207
            rafter(
                shop,
                "Shingle",
                root,
                s * (x0 + (x1 - x0) * t),
                y0 + (y1 - y0) * t + off,
                s * (x0 + (x1 - x0) * u),
                y0 + (y1 - y0) * u + off + 0.064,
                0,
                0.19,
                12.26,
                j % 2 == 0 and "shingle" or "tile",
                "Slate"
            )
        end
        for _, q in { -1, 1 } do
            rafter(shop, "CarvedBeam", root, s * x0, y0, s * x1, y1, 6.17 * q, 0.56, 0.39, "beam", "Wood")
            rafter(
                shop,
                "RoofEdge",
                root,
                s * x0,
                y0 + 0.03,
                s * x1,
                y1 + 0.03,
                6.395 * q,
                0.112,
                0.083,
                "gold",
                "Metal"
            )
        end
    end
    -- Exposed timber and the carved returns of the front roof.
    for j = 1, 3 do
        local x = s * (8.06 - 0.4 * (j - 1))
        tile(shop, "Eave", front, x, 6.7 + 0.25 * (j - 1), -4.72, 0.55, 0.24, 12.27, "beam", "Wood")
    end
    for j = -2, 2 do
        local z = sz + 2.22 * j
        beam(shop, "Cantilever", sx + s * 6.9, 5.61, z, sx + s * 8.1, 6.73, z, 0.227, "timber")
    end
    tile(shop, "DoorPost", front, s * 2.38, 3.95, 0.1, 0.43, 6.48, 0.51, "beam", "Wood")
    line(shop, "Chevron", front, s * 2.12, 7.17, s * 4.32, 8.93, 0.16, 0.28, 0.32, "beam", "Wood")
    line(shop, "Brace", front, s * 6.46, 5.09, s * 4.83, 6.95, 0.16, 0.26, 0.32, "beam", "Wood")
    line(shop, "Brace", front, s * 2.58, 5.15, s * 4.09, 6.95, 0.16, 0.26, 0.32, "beam", "Wood")
    line(shop, "Crook", front, s * 2.22, 6.76, 0, 8.75, 0.174, 0.25, 0.33, "timber", "Wood")
    line(shop, "Arch", front, s * 2.22, 4.42, 0, 6.78, 0.58, 0.215, 0.22, "log", "Wood")
    if s == 1 then
        tile(shop, "Beam", front, 0, 7.64, 0, 11.71, 0.19, 0.26, "beam", "Wood")
    end
    line(shop, "WallTrim", front, s * 5.48, 7.27, 0, 14.65, 0.04, 0.26, 0.35, "timber", "Wood")
    tile(shop, "Door", front, s * 1.047, 2.655, 0.252, 2.05, 3.81, 0.326, "timber", "WoodPlanks")
    tile(shop, "Border", front, s * 2.06, 2.75, 0.507, 0.13, 4.02, 0.16, "brass", "Metal")
    for j = 0, 2 do
        local y = 1.26 + j * 1.37
        tile(shop, "Strap", front, s * 1.29, y, 0.469, 1.44, 0.185, 0.17, "iron", "Metal")
        tile(shop, "Pin", front, s * 0.64, y, 0.57, 0.196, 0.196, 0.081, "gold", "Metal", 45)
    end
    disc(shop, "Plate", front, s * 0.387, 2.95, 0.54, 0.421, 0.145, "brass", "Metal")
    disc(shop, "Lock", front, s * 0.387, 2.95, 0.626, 0.24, 0.126, "gold", "Metal")
    lancet(shop, front * CF(s * 4.45, 1.56, 0.16), 2.15, 4.52, s == 1)
    local side = CF(sx + s * 6.81, 0, sz) * rot(0, s * 90, 0)
    for _, q in { -1, 1 } do
        lancet(shop, side * CF(q * 2.28, 1.66, 0), 1.65, 4.28, s == 1 and q == -1)
        line(shop, "HalfTimber", side, q * 0.11, 4.26, q * 2.31, 6.74, 0.127, 0.26, 0.23, "beam", "Wood")
    end
    tile(shop, "Stud", side, 0, 3.76, 0.12, 0.35, 6.2, 0.38, "beam", "Wood")
    tile(shop, "LowerRail", side, 0, 1.32, 0.086, 9.55, 0.27, 0.3, "timber", "Wood")
    for _, q in { -1, 1 } do
        if s == -1 or q == 1 then
            post(shop, "EavePin", sx + s * 8.1, 6.89, sz + q * 6.12, 1.4, 0.16, "brass", "Metal")
            box(
                shop,
                "Star",
                sx + s * 8.1,
                7.67,
                sz + q * 6.12,
                0.341,
                0.341,
                0.312,
                "gold",
                "Metal",
                false,
                rot(0, 0, 45)
            )
        end
    end
end
peak(shop, "DoorTop", front * CF(0, 4.55, 0.26), 4.15, 2.09, 0.35, "timber", "WoodPlanks")
peak(shop, "DoorLight", front * CF(0, 4.68, 0.479), 3.33, 1.55, 0.15, "warm", "Neon")
tile(shop, "Mullion", front, 0, 5.4, 0.613, 0.13, 1.52, 0.162, "beam", "Wood")
wings(shop, front * CF(0, 4.81, 0.713), 1.19, "iron", "gem")
box(shop, "Ridge", sx, 15.27, sz, 0.55, 0.59, 12.69, "beam", "Wood")
box(shop, "CopperLine", sx, 15.61, sz, 0.213, 0.156, 12.84, "brass", "Metal")
for j = -2, 2 do
    post(shop, "Cresting", sx, 15.859, sz + j * 2.5, 0.73, 0.193, "iron", "Metal")
    box(shop, "Cresting", sx, 16.2, sz + j * 2.5, 0.24, 0.245, 0.211, "gold", "Metal", false, rot(0, 0, 45))
end
local rose = front * CF(0, 10.46, 0.25)
disc(shop, "Rosette", rose, 0, 0, 0, 4.32, 0.46, "beam", "Wood")
disc(shop, "Inlay", rose, 0, 0, 0.24, 3.97, 0.12, "gold", "Metal")
disc(shop, "Rosette", rose, 0, 0, 0.34, 3.79, 0.14, "iron", "Metal")
for i = 1, #C.Wishes do
    local petal = rose * rot(0, 0, (i - 1) * 360 / #C.Wishes)
    disc(
        shop,
        "Pane" .. i,
        petal,
        0,
        1.33,
        0.43,
        0.961,
        0.116,
        if i % 2 == 0 then "warm" else "blossom",
        "Neon"
    )
    tile(
        shop,
        "Ray" .. i,
        petal,
        0,
        0.86,
        0.454,
        0.427,
        0.7,
        0.13,
        if i % 2 == 0 then "warm" else "blossom",
        "Neon"
    )
    local gem = tile(shop, "Garnet" .. i, petal, 0, 1.37, 0.536, 0.352, 0.352, 0.12, "paper", "Neon", 45)
    gem.Transparency = 1
    gem.CanQuery = false
end
disc(shop, "Boss", rose, 0, 0, 0.549, 1.98, 0.14, "brass", "Metal")
disc(shop, "Centre", rose, 0, 0, 0.641, 1.78, 0.087, "wine")
moon(shop, rose * CF(0, 0, 0.734), 0.942, "wine", "sun")
lamp(shop.Centre, 9, 1.36, "gem")
for _, s in { -1, 1 } do
    local flag = front * CF(6.59 * s, 4.34, 0.591)
    tile(shop, "Brocade", flag, 0, 0, 0, 0.83, 3.71, 0.118, "wine", "Fabric")
    peak(shop, "Tail", flag * CF(0, -1.833, 0) * rot(0, 0, 180), 0.83, 0.69, 0.11, "wine", "Fabric")
    tile(shop, "Staff", flag, 0, 1.881, 0, 1.13, 0.13, 0.27, "gold", "Metal")
    tile(shop, "Star", flag, 0, 0.47, 0.072, 0.464, 0.464, 0.071, "gold", "Metal", 45)
    tile(shop, "Inlay", flag, 0, 0.47, 0.128, 0.265, 0.265, 0.057, "ruby", "Fabric", 45)
    tile(shop, "Ray", flag, 0, -0.56, 0.072, 0.055, 1.18, 0.05, "gold", "Fabric")
end
-- The smaller corner tower is visible past the eave when walking from the fire to the store.
local tx, tz = sx + 4.47, sz - 2.47
box(shop, "WatchTower", tx, 10.31, tz, 3.8, 8.86, 3.86, "timber", "WoodPlanks")
for _, a in { 0, 90, 180, 270 } do
    local side = CF(tx, 0, tz) * rot(0, a, 0) * CF(0, 0, 1.94)
    for _, sign in { -1, 1 } do
        tile(shop, "Stud", side, sign * 1.74, 12.11, 0, 0.233, 5.52, 0.313, "beam", "Wood")
    end
    lancet(shop, side * CF(0, 11.06, 0), 1.59, 2.94, false)
end
box(shop, "BellBelt", tx, 14.61, tz, 4.38, 0.46, 4.45, "brass", "Metal")
roofPoint(shop, "BellHood", CF(tx, 14.8, tz), 5.74, 3.56, "shingle", "Slate", "tile")
roofPoint(shop, "BellSpire", CF(tx, 16.58, tz), 3.64, 4.72, "shingle", "Slate", "roof")
for _, q in { -1, 1 } do
    for _, s in { -1, 1 } do
        beam(shop, "Fret", tx + 1.81 * s, 16.58, tz + q * 1.81, tx, 21.30, tz, 0.092, "brass", "Metal")
    end
end
post(shop, "Spire", tx, 21.56, tz, 2.42, 0.176, "gold", "Metal")
orb(shop, "Pomme", tx, 21.38, tz, 0.72, 0.72, 0.72, "gold", "Metal")
kite(shop, "Guidestar", CF(tx, 22.61, tz) * rot(0, 31, 0), 0.81, 1.57, 0.25, "candle", "Neon")
box(shop, "Flue", sx - 4.4, 10.05, sz - 2, 1.56, 8.81, 1.73, "slate", "Brick")
for j = 0, 2 do
    box(
        shop,
        "Cornice",
        sx - 4.4,
        13.51 + j * 0.557,
        sz - 2,
        1.948,
        0.28,
        2.11,
        j == 1 and "brass" or "stone",
        "Slate"
    )
end
for j = 1, 3 do
    box(shop, "Step", sx, 0.13 * j, sz + 7.13 - 0.72 * j, 5.57, 0.26 * j, 0.85, "log", "Wood", true)
end

local function crate(x, y, z)
    box(shop, "Box", x, y, z, 1.91, 1.91, 1.91, "log", "WoodPlanks", true)
    for _, s in { -1, 1 } do
        box(shop, "Edge", x, y + 0.86 * s, z, 2.03, 0.19, 2.03, "timber", "Wood")
        box(shop, "Batten", x, y, z + 0.98, 2.31, 0.16, 0.15, "wood", "Wood", false, rot(0, 0, s * 45))
    end
end
crate(-23, 1, -6.8)
crate(-21, 1, -6.8)
crate(-22, 3, -6.8)
box(shop, "Depot", C.Depot[1], 0.12, C.Depot[2], 4.6, 0.24, 2.9, "bark", "WoodPlanks", true)

-- Wall sconce, cast iron path lights and a few quiet pools of pink and pale blue.
box(shop, "Hook", sx - 2.525, 5.66, sz + 5.26, 0.19, 0.155, 1.38, "iron", "Metal")
lantern(shop, sx - 2.525, 4.33, sz + 5.85, 0.91)
for i, pos in { { -5.56, 9.03, -1 }, { 8, -11, -1 }, { -25, -2, 1 }, { 28, 7, 1 }, { -1, 26, -1 } } do
    local x, z, s = table.unpack(pos)
    local cfg = CF(x, 0, z) * rot(0, 0, 0)
    post(prop, "Stand", x, 3.476, z, 6.95, 0.265, "iron", "Metal", true)
    post(prop, "Pedestal", x, 0.347, z, 0.73, 0.81, "slate", "Slate")
    post(prop, "Socket", x, 0.942, z, 0.628, 0.535, "steel", "Metal")
    for _, y in { 1.32, 5.48, 6.52 } do
        post(prop, "Rim", x, y, z, 0.153, 0.422, "brass", "Metal")
    end
    tile(prop, "Fleur", cfg, 0, 7.18, 0, 0.41, 0.41, 0.32, "brass", "Metal", 45)
    tile(prop, "Fork", cfg, 0.84 * s, 6.79, 0, 2.03, 0.146, 0.175, "iron", "Metal")
    line(prop, "Gibbet", cfg, 0, 5.47, 1.13 * s, 6.81, 0, 0.173, 0.185, "iron", "Metal")
    line(prop, "Arch", cfg, 0, 6.51, 0.772 * s, 6.049, 0, 0.093, 0.112, "brass", "Metal")
    tile(prop, "Dew", cfg, 0.7 * s, 6.395, 0, 0.233, 0.233, 0.149, "gem", "Neon", 45)
    post(prop, "Chain", x + s * 1.703, 6.44, z, 0.713, 0.118, "iron", "Metal")
    lantern(prop, x + s * 1.703, 5.059, z, 0.886, true, math.deg(math.atan2(-x - s * 1.703, 14 - z)))
end
-- Short ground cover has no collision, touch or raycast surface.
local function bunch(x, z, s, seed)
    local cf = CF(x, 0, z) * rot(0, seed * 17, 0)
    for j = -1, 1 do
        local h = (0.741 + 0.257 * sin(seed + j)) * s
        local leaf = cf * CF(j * s * 0.22, h * 0.37, 0.035 * j) * rot(18 * j, 18 * j, -j * 29)
        make(gardens, "Leaf", V(s * 0.206, h, 0.234 * s), leaf, ({ "moss", "grass", "fern" })[j + 2], "Grass")
    end
    if seed % 3 == 1 then
        for _, k in { -1, 1 } do
            local f = cf * CF(0.29 * s * k, (0.895 + 0.159 * k) * s, 0)
            make(
                gardens,
                "Stalk",
                V(0.064 * s, (0.93 + 0.13 * k) * s, 0.068 * s),
                cf * CF(0.257 * s * k, (0.446 + 0.065 * k) * s, 0),
                "fern",
                "Grass"
            )
            make(
                gardens,
                "Bell",
                V(0.389 * s, 0.419 * s, 0.385 * s),
                f * rot(0, 0, 32 * k),
                k == -1 and "blossom" or "flower",
                "SmoothPlastic",
                false,
                "Ball"
            )
            make(
                gardens,
                "Bead",
                V(0.18 * s, 0.194 * s, 0.176 * s),
                f * CF(0, 0.149 * s, 0.091 * s),
                "blush",
                "Neon",
                false,
                "Ball"
            )
        end
    elseif seed % 3 == 2 then
        post(gardens, "Stem", x, 0.263 * s, z, 0.563 * s, 0.13 * s, "cream")
        orb(
            gardens,
            "Mushroom",
            x,
            0.561 * s,
            z,
            0.753 * s,
            0.362 * s,
            0.736 * s,
            seed % 2 == 0 and "glowFlower" or "jam",
            "Neon"
        )
    end
end
for i, p in
    {
        { -2.81, 6.64, 0.74 },
        { -3.55, 7.13, 0.57 },
        { 2.36, 6.37, 0.79 },
        { 2.54, 7.05, 0.59 },
        { 2.9, 5.63, 0.78 },
        { -4.61, 9.87, 1.18 },
        { -5.65, 9.66, 1.21 },
        { -6.31, 2.5, 0.79 },
        { -8.65, 1.85, 0.81 },
        { -9.27, 0.65, 0.93 },
        { -10.21, -7.47, 1.34 },
        { -9.2, -8.1, 1.51 },
        { -19.97, -7.09, 1.09 },
        { -23.6, -5.59, 1.15 },
        { -13.56, 2.49, 1.07 },
        { -16.74, 2.94, 0.92 },
        { -14.4, 2.52, 1.14 },
        { -1.34, -3.51, 0.89 },
        { -0.81, -4.25, 0.71 },
        { 7.33, -11.44, 1.28 },
        { 8.61, -10.83, 1.22 },
        { 20.08, -12.41, 1.54 },
        { 23.7, -10.87, 1.12 },
        { -26.15, 10.87, 1.19 },
        { 29.1, 6.73, 1.12 },
        { 30.61, 4.71, 1.21 },
        { 30.15, 13.21, 1.06 },
        { 37.39, 13.44, 1.16 },
        { 37.89, 5.55, 1.26 },
        { -21.55, 16.33, 1.06 },
        { -25.98, 12.13, 1.19 },
        { -2.74, 12.51, 0.94 },
        { -3.36, 12.249, 0.72 },
        { 2.85, 13.75, 0.72 },
        { 9.16, -5.2, 0.96 },
        { 10.27, -4.67, 0.73 },
        { 11.69, -4.46, 0.68 },
        { 12.46, -5.43, 0.93 },
        { 7.04, -2.82, 0.76 },
        { 6.47, -2.42, 0.51 },
        { 6.79, -2.35, 0.63 },
        { -2.76, 8.41, 0.56 },
        { -14.54, -7.46, 1.09 },
        { -23.34, -4.91, 0.9 },
    }
do
    bunch(p[1], p[2], p[3], i)
end
for i = 1, 30 do
    local a = i * 2.4
    local x, z = sin(a) * (11 + i % 18), cos(a) * (10 + i % 18)
    local size = 0.04 + (i % 4) * 0.021
    orb(
        gardens,
        "Mote",
        x,
        0.74 + (i % 11) * 0.48,
        z,
        size,
        size,
        size,
        i % 2 == 0 and "glowFlower" or "blossom",
        "Neon"
    )
end
for i = 1, 18 do
    local a = i * 0.77
    local x, z = sin(a) * (2.93 + i % 6), cos(a) * (2.3 + i % 5) + 3
    local w = 0.164 + i % 3 * 0.044
    make(
        gardens,
        "FallenPetal",
        V(w, 0.032, w * 0.548),
        CF(x, 0.113 + (i % 4) * 0.009, z) * rot(5, i * 107, 7),
        i % 3 == 0 and "rose" or "blossom",
        "SmoothPlastic"
    )
end

local kit = {
    R = R,
    C = C,
    camp = camp,
    ground = ground,
    shop = shop,
    prop = prop,
    rim = rim,
    obj = obj,
    group = group,
    make = make,
    rot = rot,
    box = box,
    post = post,
    orb = orb,
    span = span,
    beam = beam,
    lamp = lamp,
    tri = tri,
    peak = peak,
    roofPoint = roofPoint,
    tile = tile,
    line = line,
    disc = disc,
    kite = kite,
    moon = moon,
    wings = wings,
    lantern = lantern,
    rock = rock,
    fir = fir,
    lancet = lancet,
    rafter = rafter,
    color = color,
}
require("./winter")(kit)
local buildings = require("./buildings")(kit)
FS.writeFile("generated/Buildings.rbxmx", R.serializeModel({ buildings }, true))
-- The same template drives the ghost and all three building phases.
local planks = group("Base", tents)
local frame = group("Frame", tents)
local cover = group("Canvas", tents)
for j = -3, 3 do
    box(
        planks,
        "Timber",
        j * 1.1,
        0.18,
        0,
        1.065,
        0.36,
        6.1,
        j % 2 == 0 and "wood" or "log",
        "WoodPlanks",
        true
    )
end
for _, s in { -1, 1 } do
    beam(frame, "Rafter", -3.61, 0.3, 2.7 * s, 0, 5.63, 2.7 * s, 0.24, "beam", "Wood", true)
    beam(frame, "Rafter", 3.61, 0.3, 2.7 * s, 0, 5.63, 2.7 * s, 0.24, "beam", "Wood", true)
    box(cover, "Cloth", 1.94 * s, 2.88, 0, 6.82, 0.16, 6.55, "canvas", "Fabric", true, rot(0, 0, -s * 55.25))
    box(cover, "Edging", 1.94 * s, 2.88, 3.31, 6.89, 0.23, 0.17, "gold", "Fabric", false, rot(0, 0, -s * 55.25))
    local drape = CF(0, 0, 3.163)
    tri(
        cover,
        "Fold",
        V(s * 3.62, 0.3, 3.17),
        V(s * 1.61, 0.30, 3.17),
        V(s * 0.25, 5.17, 3.17),
        0.136,
        "plum",
        "Fabric"
    )
    line(cover, "Braid", drape, s * 1.61, 0.38, s * 0.25, 5.17, 0.095, 0.078, 0.048, "brass", "Fabric")
    tile(cover, "Clasp", drape, s * 1.84, 1.968, 0.11, 0.27, 0.27, 0.127, "gold", "Metal", 45)
    line(cover, "Gather", drape, s * 1.15, 1.95, s * 2.495, 1.95, 0.1, 0.094, 0.114, "rose", "Fabric")
    post(planks, "Stake", 3.73 * s, 0.52, -2.81, 1.13, 0.21, "beam", "Wood", true)
    post(planks, "Stake", 3.73 * s, 0.52, 2.81, 1.13, 0.21, "beam", "Wood", true)
    for _, q in { -1, 1 } do
        box(
            cover,
            "Stripe",
            1.98 * s,
            2.91,
            2.41 * q,
            6.82,
            0.2,
            0.125,
            "gold",
            "Fabric",
            false,
            rot(0, 0, -s * 55.25)
        )
    end
end
box(frame, "Spine", 0, 5.61, 0, 0.24, 0.25, 7.15, "timber", "Wood")
for j = 0, 6 do
    box(cover, "Back", 0, 0.66 + j * 0.72, -2.95, 6.7 - j, 0.78, 0.13, "plum", "Fabric", true)
end
box(cover, "Rug", 0, 0.39, 0.61, 3.55, 0.06, 4.75, "cream", "Fabric")
box(cover, "Pillow", 0, 0.64, -1.45, 3, 0.43, 1.28, "rose", "Fabric")

-- In the tent the same hanging gemstone and wine-red piping identify a friendly shelter.
local crest = CF(0, 4.48, 3.26)
peak(cover, "Lining", CF(0, 3.613, 3.155), 2.66, 1.83, 0.149, "plum", "Fabric")
wings(cover, crest, 0.811, "gold", "gem")
for _, s in { -1, 1 } do
    for j = 0, 3 do
        local cf = CF(s * (1.12 + j * 0.657), 4.009 - j * 0.943, 3.374) * rot(0, 0, -s * 55.25)
        peak(cover, "Vandyke", cf * rot(0, 0, 180), 1.02, 0.54, 0.087, "wine", "Fabric")
        tile(cover, "Thread", cf, 0, -0.282, 0.074, 0.145, 0.145, 0.063, "gold", "Metal", 45)
    end
    box(frame, "Finial", 0, 5.91, 3.002 * s, 0.355, 0.355, 0.355, "gold", "Metal", false, rot(0, 0, 45))
end
box(cover, "Pennon", 0, 6.334, -0.6, 0.125, 1.74, 0.125, "timber", "Wood")
box(cover, "Pennon", 0.662, 6.757, -0.6, 1.26, 0.792, 0.088, "wine", "Fabric")
peak(cover, "PennonTail", CF(1.28, 6.757, -0.6) * rot(0, 0, -90), 0.792, 0.735, 0.088, "wine", "Fabric")
tile(cover, "PennonStar", CF(), 0.724, 6.76, -0.532, 0.372, 0.372, 0.063, "gold", "Fabric", 45)
lantern(cover, 0, 3.107, 2.63, 0.623)
FS.writeFile("generated/Camp.rbxmx", R.serializeModel({ camp }, true))
FS.writeFile("generated/Tent.rbxmx", R.serializeModel({ tents }, true))
print("Generated camp/tent descendants", #camp:GetDescendants(), #tents:GetDescendants())
