-- Static seasonal scenery. This module is a build tool only.
return function(w)
    local R, C, camp, ground, shop = w.R, w.C, w.camp, w.ground, w.shop
    local V, CF, E = R.Vector3.new, R.CFrame.new, R.Enum
    local sin, cos, pi = math.sin, math.cos, math.pi
    local color, rot, group, make, box, post, orb, span, beam, lamp =
        w.color, w.rot, w.group, w.make, w.box, w.post, w.orb, w.span, w.beam, w.lamp
    local tri, peak, roofPoint, tile, line, disc, kite, moon =
        w.tri, w.peak, w.roofPoint, w.tile, w.line, w.disc, w.kite, w.moon
    local rafter, lantern, lancet = w.rafter, w.lantern, w.lancet
    local winter = group("Festival", camp)
    local grove = group("SnowWood", winter)

    local function parcel(m, x, y, z, s, col, twist)
        local cf = CF(x, y, z) * rot(0, twist or 0, 0)
        local wrap = if col == "cream" then "gift" else "gold"
        tile(m, "Present", cf, 0, s * 0.43, 0, s, 0.86 * s, s * 0.91, col, "Fabric")
        tile(m, "Lid", cf, 0, s * 0.81, 0, s * 1.05, s * 0.16, 0.97 * s, col, "SmoothPlastic")
        tile(m, "Ribbon", cf, 0, s * 0.46, 0, s * 0.172, s * 0.92, 0.976 * s, wrap, "Fabric")
        tile(m, "Ribbon", cf, 0, s * 0.46, 0, s * 1.057, s * 0.92, 0.174 * s, wrap, "Fabric")
        for _, d in { -1, 1 } do
            tile(
                m,
                "Bow",
                cf,
                s * d * 0.134,
                s * 1.001,
                0,
                s * 0.32,
                s * 0.16,
                s * 0.19,
                wrap,
                "Fabric",
                28 * d
            )
        end
    end
    -- A curved chain of bulbs with sag at midspan. Every third lantern is a ruby or a blue pearl.
    local function festoon(m, a, b, sag, count, pine)
        local prev = a
        for i = 1, count do
            local u = i / count
            local pt = a + (b - a) * u - V(0, 4 * u * (1 - u) * sag, 0)
            local r = if pine then 0.276 else 0.085
            local cord = span(
                m,
                if pine then "Evergreen" else "Cable",
                prev,
                pt,
                r,
                r,
                if pine then "holly" else "iron",
                "Fabric"
            )
            cord.CastShadow = false
            local mid = (pt + prev) * 0.5
            local col = ({ "candle", "gem", "candle", "skyice", "sun" })[(i - 1) % 5 + 1]
            local bulb =
                orb(m, "Fairy", mid.X, mid.Y - r * 0.62 - 0.11, mid.Z, 0.225, 0.316, 0.225, col, "Neon")
            bulb.CastShadow = false
            prev = pt
        end
    end
    local function star(m, cf, s)
        for i = 0, 7 do
            local r = cf * rot(0, 0, i * 45)
            local a = if i % 2 == 0 then 1 else 0.6
            peak(m, "StarRay", r * CF(0, 0.12 * s, 0), 0.37 * s, a * s, 0.14 * s, "sun", "Neon")
        end
        local heart = disc(m, "NorthStar", cf, 0, 0, 0, 0.59 * s, 0.211 * s, "creamice", "Neon")
        return heart
    end
    local function bow(m, cf, s)
        for _, d in { -1, 1 } do
            tile(
                m,
                "Velvet",
                cf,
                d * 0.37 * s,
                0.06 * s,
                0,
                s * 0.68,
                s * 0.49,
                s * 0.25,
                "gift",
                "Fabric",
                d * 12
            )
            tile(
                m,
                "Tail",
                cf,
                d * 0.26 * s,
                -0.47 * s,
                0,
                0.26 * s,
                s * 0.91,
                s * 0.13,
                "ruby",
                "Fabric",
                d * 18
            )
            tile(
                m,
                "Hem",
                cf,
                d * 0.37 * s,
                -0.811 * s,
                0,
                0.28 * s,
                s * 0.061,
                s * 0.15,
                "gold",
                "Metal",
                d * 18
            )
        end
        tile(m, "Knot", cf, 0, 0, 0.129 * s, 0.37 * s, 0.41 * s, 0.32 * s, "gem", "Fabric", 45)
    end
    local function wreath(m, cf, s)
        for i = 0, 11 do
            local f = cf * rot(0, 0, i * 30)
            tile(
                m,
                "Wreath",
                f,
                0,
                s,
                0,
                s * 0.69,
                s * 0.445,
                s * 0.421,
                if i % 2 == 0 then "juniper" else "holly",
                "Grass",
                -8
            )
            if i % 2 == 1 then
                tile(m, "Berry", f, 0, s, s * 0.207, s * 0.235, s * 0.235, s * 0.192, "gem", "Neon", 45)
            end
        end
        bow(m, cf * CF(0, -0.846 * s, s * 0.27), 0.85 * s)
    end
    local square = group("StarSquare", winter)
    -- Icy star, asymmetric skirt edges and alternating snow on six tiers.
    local tx, tz = 2, -40
    post(square, "Plinth", tx, 0.175, tz, 0.35, 14, "stone", "Slate", true)
    post(square, "Skirt", tx, 0.409, tz, 0.14, 13.3, "gift", "Fabric")
    post(square, "FirTrunk", tx, 4, tz, 8, 2.7, "bark", "Wood", true)
    for tier = 0, 5 do
        local width = 11.08 - tier * 1.59
        local y = 3.54 + tier * 3.045
        local h = 7.48 - tier * 0.38
        local cf = CF(tx, y, tz) * rot(0, tier * 24 + 21, 0)
        roofPoint(
            square,
            "Bough",
            cf,
            width,
            h,
            if tier % 2 == 0 then "holly" else "juniper",
            "Grass",
            "bottle"
        )
        roofPoint(
            square,
            "Bough",
            cf * rot(0, 45, 0) * CF(0, 0.18, 0),
            width * 0.91,
            h,
            "holly",
            "Grass",
            "pine"
        )
        roofPoint(
            square,
            "FirSnow",
            cf * CF(0, h * 0.28, 0),
            width * 0.76,
            h * 0.757,
            "snow",
            "Snow",
            "shadowsnow"
        )
        for i = 0, 7 do
            local angle = i * pi * 0.25
            local d = width * (if i % 2 == 0 then 0.628 else 0.683)
            local off = cf * V(sin(angle) * d, 0.53 + 0.26 * cos(i * 1.6), cos(angle) * d)
            local s = if tier >= 4 then 0.38 else 0.566
            local col = ({ "gem", "sun", "gift", "skyice", "gold", "sun", "jam", "creamice" })[((i + tier) % 8) + 1]
            orb(
                square,
                "Bauble",
                off.X,
                off.Y,
                off.Z,
                s,
                s * 1.18,
                s,
                col,
                if i % 3 == 2 then "Metal" else "Neon"
            )
        end
    end
    -- Continuous golden spiral, warm local light under the lowest branches.
    -- Fit the cord around the two rotated sets of branches at its actual height.
    local function radiusAt(t, y)
        local radius = 0
        for tier = 0, 5 do
            local width = 11.08 - tier * 1.59
            local height = 7.48 - tier * 0.38
            local base = 3.54 + tier * 3.045
            for side = 0, 1 do
                local theta = t - math.rad(tier * 24 + 21 + 45 * side)
                local f = (y - base - 0.18 * side) / height
                if f > -0.121 and f < 1 then
                    local cross = width * 0.5 * (1 - side * 0.09) * (1 - math.max(0, f))
                    radius = math.max(radius, cross / math.max(math.abs(cos(theta)), math.abs(sin(theta))))
                end
            end
        end
        return radius
    end
    local prev
    for i = 0, 84 do
        local u = i / 84
        local y = 4 + 16.42 * u
        local t = 8.3 * pi * u
        local r = 0.365
            + math.max(radiusAt(t, y), radiusAt(t + 0.124, y + 0.109), radiusAt(t - 0.124, y - 0.109))
        local pt = V(tx + sin(t) * r, y, tz + cos(t) * r)
        if i % 3 == 0 then
            orb(
                square,
                "Fairy",
                pt.X,
                pt.Y - 0.106,
                pt.Z,
                0.317,
                0.39,
                0.316,
                if i % 2 == 0 then "gem" else "creamice",
                "Neon"
            )
        end
        if prev then
            span(square, "Tinsel", prev, pt, 0.094, 0.092, "gold", "Neon")
        end
        prev = pt
    end
    local top = star(square, CF(tx, 24.67, tz), 1.91)
    lamp(top, 16, 2.32, "sun")
    star(square, CF(tx, 24.67, tz) * rot(0, 90, 0), 1.8)
    lamp(orb(square, "Lantern", tx, 3.33, tz + 2.2, 0.48, 0.6, 0.48, "sun", "Neon"), 17, 2.22, "candle")
    for i = 1, 9 do
        local x, z = sin(i * 2.4) * 5.07, cos(i * 2.4) * 5.07
        parcel(
            square,
            tx + x,
            0.488,
            tz + z,
            1.13 + 0.28 * (i % 3),
            ({ "gift", "cream", "juniper", "plum" })[i % 4 + 1],
            37 * i
        )
    end
    -- Celebrate at the spawn as well as in the distance. Nothing new in a legacy footprint.
    local welcome = group("YuleLanterns", winter)
    festoon(welcome, V(-5.56, 6.95, 9.03), V(-10.36, 7.29, -7.8), 1.36, 12, true)
    festoon(welcome, V(-10.36, 7.29, -7.8), V(8, 7.02, -11), 1.35, 13, false)
    festoon(welcome, V(-23.76, 7.16, -7.44), V(-10.35, 7.16, -7.44), 1.34, 12, true)
    festoon(welcome, V(8, 7.05, -11), V(28, 7.01, 7), 1.41, 16, false)
    for _, side in { -1, 1 } do
        for i = 1, 10 do
            local x = side * 8.23 - 17
            local z = -18.7 + i * 1.1
            local h = 0.31 + 0.85 * (0.5 + 0.5 * sin(i * 6.57 + side))
            peak(welcome, "Icicle", CF(x, 6.61, z) * rot(0, 90, 180), 0.289, h, 0.27, "frost", "Ice")
        end
    end
    bow(welcome, CF(-5.55, 5.17, 9.22), 0.81)
    bow(welcome, CF(8, 5.11, -10.8), 0.98)
    wreath(welcome, CF(-17, 4.14, -7.93), 0.782)
    parcel(welcome, 1.239, 0, 5.53, 0.842, "gift", 18)
    parcel(welcome, 1.76, 0, 5.21, 0.61, "juniper", -11)
    parcel(welcome, -1.25, 0, 4.83, 0.791, "cream", -7)
    for _, p in
        {
            { -5.67, 8.93, 1.5 },
            { -6.75, -4, 1.83 },
            { 1.44, 4.17, 1.17 },
            { -5, 1.72, 1.14 },
            { -25, -2, 1.34 },
            { -17.85, -7, 1.64 },
            { -21, 1.41, 1.17 },
            { 25, -15, 2.14 },
            { 8, -11, 1.85 },
            { -28, 13, 2.07 },
        }
    do
        orb(welcome, "Drift", p[1], 0.008, p[2], p[3] * 2, 0.78, p[3] * 1.51, "snow", "Snow")
    end

    -- A high canopy of boughs supported by the two existing lamp bases above the reading path.
    -- Track the player's line of sight from the open book to the distant star.
    local arrival = group("Arrival", winter)
    local a, b = V(-5.56, 9.24, 9.03), V(8, 15.33, -11)
    for _, p in { a, b } do
        post(arrival, "Extension", p.X, (p.Y + 6.91) / 2, p.Z, p.Y - 6.82, 0.181, "iron", "Metal")
        post(arrival, "Braid", p.X, p.Y - 0.283, p.Z, 0.187, 0.392, "brass", "Metal")
        orb(arrival, "Bead", p.X, p.Y + 0.12, p.Z, 0.348, 0.54, 0.348, "gold", "Metal")
    end
    festoon(arrival, a, b, 1.53, 22, true)
    for j = 1, 13 do
        local u = (j - 0.5) / 13
        local at = a + (b - a) * u - V(0, 4 * u * (1 - u) * 1.53, 0)
        local height = if j % 3 == 0 then 1.28 elseif j % 2 == 0 then 0.834 else 0.52
        if j == 5 or j == 6 then
            height = 0.378
        end
        post(arrival, "FineChain", at.X, at.Y - height / 2, at.Z, height, 0.04, "gold", "Metal")
        local cf = CF(at.X, at.Y - height, at.Z)
        if j % 3 == 0 and j ~= 6 then
            w.kite(arrival, "Crystal", cf * CF(0, -0.407, 0), 0.429, 0.886, 0.237, "candle", "Neon")
            for _, s in { -1, 1 } do
                line(arrival, "Gilt", cf, 0, 0.22, 0.343 * s, -0.411, 0, 0.064, 0.086, "gold", "Metal")
                line(arrival, "Gilt", cf, 0, -1.03, 0.343 * s, -0.411, 0, 0.064, 0.086, "gold", "Metal")
            end
        else
            orb(
                arrival,
                "Fairy",
                at.X,
                at.Y - height - 0.12,
                at.Z,
                0.239,
                0.287,
                0.239,
                if j % 2 == 0 then "blush" else "candle",
                "Neon"
            )
        end
    end
    for i = 0, 4 do
        local theta = math.rad(-75 + i * 34)
        local x, z = math.sin(theta) * 1.864, 5 + math.cos(theta) * 1.62
        local size = if i % 2 == 0 then 0.305 else 0.234
        if math.abs(x) > 0.69 then
            post(arrival, "TeaLight", x, 0.254, z, 0.367, size, "cream", "SmoothPlastic")
            orb(arrival, "Wick", x, 0.579, z, 0.139, 0.27, 0.144, "candle", "Neon")
        end
    end
    -- A chain of lanterns on each of the three winter roads, with lower contrast than the interactable book.
    local trails = group("MoonTrails", winter)
    local function bollard(x, z, lit)
        post(trails, "Post", x, 1.63, z, 3.22, 0.39, "timber", "Wood", true)
        post(trails, "Ironwork", x, 3.28, z, 0.27, 0.898, "iron", "Metal")
        local l = post(trails, "Beacon", x, 3.92, z, 1.08, 0.573, "candle", "Neon")
        post(trails, "Hood", x, 4.5, z, 0.27, 1.036, "iron", "Metal")
        orb(trails, "SnowHood", x, 4.66, z, 1.12, 0.4, 1.12, "snow", "Snow")
        if lit then
            lamp(l, 13, 1.7, "warm")
        end
    end
    local function trail(list, n)
        for i = 2, #list do
            local a, b = list[i - 1], list[i]
            local from, to = V(a[1], 0.019 + 0.004 * n, a[2]), V(b[1], 0.019 + 0.004 * n, b[2])
            local l = (to - from).Magnitude
            local cf = R.CFrame.lookAt((from + to) * 0.5, to)
            make(trails, "PackedSnow", V(4.02, 0.034, l + 0.84), cf, "shadowsnow", "Snow").CastShadow = false
            for k = 1, math.floor(l / 3.5) do
                local dir = k % 2 == 1 and 1 or -1
                local step = cf * CF(dir * 0.96, 0.036, (k - 0.5) * 3.5 - l * 0.5) * rot(0, 11 * sin(k + n), 0)
                make(
                    trails,
                    "Flagstone",
                    V(1.7, 0.058, 1.31 + 0.24 * sin(k)),
                    step,
                    if k % 3 == 1 then "path" else "dust",
                    "Slate"
                ).CastShadow =
                    false
            end
        end
    end
    trail({ { -2, -5 }, { -0.3, -17 }, { 2, -28 }, { 2, -34 } }, 1)
    trail({ { -4, -40 }, { -15, -42 }, { -33, -37 }, { -46, -41 } }, 2)
    trail({ { 8, -40 }, { 23, -46 }, { 29, -46 } }, 2)
    trail({ { 39, -46 }, { 58, -41 }, { 72, -44 }, { 72, -48 } }, 3)
    trail({ { 0, 17 }, { -5, 32 }, { -2, 42 }, { 14, 48 }, { 28, 54 } }, 1)
    trail({ { 40, 54 }, { 48, 54 }, { 57, 56 } }, 2)
    trail({ { -8, 4 }, { -20, 9 }, { -33, 13 }, { -50, 22 }, { -60, 24 } }, 4)
    trail({ { 40, 10 }, { 51, 7 }, { 63, 10 }, { 69, 20 }, { 65, 38 }, { 57, 55 } }, 1)
    trail({ { -66, 16 }, { -60, -7 }, { -58, -30 } }, 3)
    for i, coord in
        {
            { -4, -26 },
            { 12, -44 },
            { -25, -43 },
            { 47, -47 },
            { 65, -46 },
            { -38, 18 },
            { -55, 20 },
            { -43, -43 },
            { -6, 39 },
            { 20, 47 },
            { 52, 59 },
            { 60, 13 },
            { 70, 34 },
            { -59, 2 },
        }
    do
        bollard(coord[1], coord[2], i == 1 or i == 6 or i == 12)
    end
    -- Snow-laden banks lead the eye to a real crossing.
    for j = -10, 10 do
        for _, side in { -1, 1 } do
            local z0 = 8.74 * j + sin(j * 7 + side)
            if math.abs(z0 - 10) > 4 and math.abs(z0 + 46) > 4 and math.abs(z0 - 54) > 4 then
                local x0 = 34 + side * (3.94 + sin(j * 6.5) * 0.453)
                orb(
                    trails,
                    "Drift",
                    x0,
                    -0.084,
                    z0,
                    2.6,
                    1.23 + 0.18 * cos(j),
                    6.8 + 1.81 * cos(j),
                    "snow",
                    "Snow"
                )
                if j % 3 == 0 then
                    orb(
                        trails,
                        "RiverRock",
                        x0 + side * 0.62,
                        0.241,
                        z0 - 0.52,
                        1.501,
                        1.34,
                        1.896,
                        "slate",
                        "Slate"
                    )
                    orb(trails, "Snowcap", x0 + side * 0.6, 0.71, z0 - 0.54, 1.52, 0.708, 1.85, "snow", "Snow")
                end
            end
        end
    end
    -- Open-air winter market with ribbon-striped awnings. Counter faces south.
    local market = group("BellsMarket", winter)
    local function stall(x, z, tint)
        local cf = CF(x, 0, z)
        box(market, "ShopBase", x, 0.43, z, 10, 1, 5.21, "timber", "WoodPlanks", true)
        box(market, "Counter", x, 1.54, z + 2, 10.25, 2.97, 1.15, tint, "Wood", true)
        box(market, "Shelf", x, 3, z + 2, 10.66, 0.23, 1.58, "log", "WoodPlanks")
        box(market, "Back", x, 3.52, z - 2.23, 9.64, 5.78, 0.43, "panel", "Wood", true)
        for _, sign in { -1, 1 } do
            box(market, "Beam", x + sign * 4.66, 3.17, z + 2.38, 0.39, 6.72, 0.426, "beam", "Wood", true)
            box(market, "Eave", x, 6.31, z + sign * 2.35, 10.6, 0.46, 0.39, "beam", "Wood")
            lancet(market, cf * CF(sign * 2.38, 2.77, -1.96), 1.225, 2.8, false)
        end
        for i = -4, 4 do
            local col = if i % 2 == 0 then tint else "cream"
            local u = x + i * 1.225
            box(market, "Awning", u, 7.12, z + 0.147, 1.224, 0.214, 7.897, col, "Fabric", false, rot(18, 0, 0))
            box(market, "Frill", u, 5.63, z + 3.905, 1.224, 0.58, 0.17, col, "Fabric")
            disc(market, "Scallop", cf, 1.225 * i, 5.31, 3.93, 1.223, 0.138, col, "Fabric")
        end
        box(market, "WinterRoof", x, 7.58, z - 0.61, 11.18, 0.27, 6.4, "snow", "Snow", false, rot(18, 0, 0))
        festoon(market, V(x - 5.31, 5.92, z + 4.13), V(x + 5.31, 5.92, z + 4.13), 0.63, 10, false)
        for i = 0, 3 do
            parcel(
                market,
                x - 3.34 + i * 2.15,
                3.117,
                z + 2.084,
                0.76 + 0.32 * (i % 2),
                ({ "gift", "juniper", "gold", "cream" })[i + 1],
                i * 34
            )
        end
        lamp(orb(market, "Candle", x, 4.83, z + 0.97, 0.64, 0.96, 0.64, "warm", "Neon"), 12, 2.16, "warm")
    end
    stall(-75, 18, "gift")
    stall(-63, 18, "juniper")
    festoon(market, V(-81.14, 8.82, 17), V(-57, 8.82, 17), 1.443, 14, true)
    for _, cx in { -75, -63 } do
        local cf = CF(cx, 0, 20.635)
        for _, y in { 1.06, 2.71 } do
            tile(market, "GoldLeaf", cf, 0, y, 0, 10.14, 0.124, 0.16, "gold", "Metal")
        end
        for ix = -2, 2 do
            local x0 = ix * 1.8
            for _, side in { -1, 1 } do
                line(
                    market,
                    "Panel",
                    cf,
                    x0 - 0.778,
                    1.88,
                    x0,
                    1.88 + side * 0.674,
                    0,
                    0.091,
                    0.19,
                    "copper",
                    "Metal"
                )
                line(
                    market,
                    "Panel",
                    cf,
                    x0 + 0.778,
                    1.88,
                    x0,
                    1.88 + side * 0.674,
                    0,
                    0.091,
                    0.19,
                    "copper",
                    "Metal"
                )
            end
            if ix == 0 then
                moon(market, cf * CF(0, 1.84, 0.113), 0.64, if cx == -75 then "gift" else "juniper", "sun")
            else
                tile(market, "Star", cf, x0, 1.841, 0.051, 0.33, 0.33, 0.136, "sun", "Neon", 45)
            end
        end
    end
    -- Warm timber watch pavilion and open porch with a hanging bell.
    local chapel = group("WinterChapel", winter)
    local x, z = 72, -54
    box(chapel, "Porch", x, 0.192, z, 16, 0.384, 16, "slate", "Slate", true)
    box(chapel, "Nave", x, 6.34, z - 1.9, 12.71, 12.09, 9.4, "panel", "WoodPlanks", true)
    box(chapel, "Lintel", x, 11.96, z, 15.29, 0.81, 15.33, "beam", "Wood")
    for _, s in { -1, 1 } do
        for _, q in { -1, 1 } do
            box(chapel, "Column", x + s * 6.92, 6, z + q * 6.92, 0.817, 12, 0.817, "timber", "Wood", true)
            box(chapel, "Capital", x + s * 6.92, 10.82, z + q * 6.92, 1.29, 0.97, 1.29, "gold", "Metal")
            box(chapel, "Foot", x + s * 6.92, 1, z + q * 6.92, 1.36, 1.89, 1.36, "stone", "Slate", true)
        end
        lancet(chapel, CF(x + s * 4.21, 2.679, z + 2.83), 1.842, 6.592, false)
        for i = -1, 1 do
            lancet(chapel, CF(x + s * 6.375, 2.277, z - 1.72 + i * 2.71) * rot(0, s * 90, 0), 1.41, 6.94, false)
        end
        line(chapel, "Portico", CF(x, 0, z + 7), s * 6.77, 6.16, 0, 11.69, 0, 0.49, 0.62, "wood", "Wood")
        beam(chapel, "Brace", x + s * 6.94, 6, z + 6.72, x + s * 6.94, 11.6, z + 2.6, 0.436, "wood", "Wood")
    end
    local entrance = CF(x, 0, z + 2.83)
    tile(chapel, "Door", entrance, 0, 3.663, 0.04, 4.29, 6.57, 0.29, "wood", "Wood")
    peak(chapel, "DoorPeak", entrance * CF(0, 6.933, 0), 4.31, 2.655, 0.39, "wood", "Wood")
    for _, s in { -1, 1 } do
        tile(chapel, "Clasp", entrance, s * 0.28, 3.89, 0.24, 0.312, 0.522, 0.17, "gold", "Metal", 45)
        line(chapel, "Arch", entrance, s * 2.17, 6.91, 0, 9.71, 0.181, 0.217, 0.332, "gold", "Metal")
    end
    wreath(chapel, entrance * CF(0, 5.92, 0.32), 1.043)
    roofPoint(chapel, "Spire", CF(x, 12.2, z), 18.21, 16.33, "shingle", "Slate", "roof")
    roofPoint(chapel, "SnowSpire", CF(x, 15.2, z), 15.39, 13.71, "snow", "Snow", "frost")
    for _, side in { -1, 1 } do
        box(chapel, "Eave", x + side * 8.51, 12.22, z, 0.392, 0.36, 17.45, "brass", "Metal")
        box(chapel, "Eave", x, 12.22, z + side * 8.51, 17.45, 0.36, 0.392, "brass", "Metal")
    end
    for j = 0, 3 do
        local cf = CF(x, 0, z) * rot(0, j * 90, 0)
        peak(chapel, "Gable", cf * CF(0, 12.21, 7.92), 7.42, 6.7, 2.52, "timber", "Wood")
        lancet(chapel, cf * CF(0, 12.46, 9.193), 2.496, 4.72, false)
        for _, s in { -1, 1 } do
            rafter(chapel, "Chevron", cf, 0, 19.2, s * 4.36, 12.02, 7.88, 0.49, 3.873, "snow", "Snow")
        end
    end
    -- Layered eaves, wrought gate and brass ribs read from the bridge.
    local porch = CF(x, 0, z + 7.01)
    for _, side in { -1, 1 } do
        line(chapel, "CarvedRib", porch, side * 6.766, 6.87, 0, 12.036, 0.244, 0.139, 0.125, "gold", "Metal")
        tile(chapel, "Jamb", entrance, side * 2.22, 3.714, 0.159, 0.239, 6.61, 0.289, "timber", "Wood")
        for j = 1, 2 do
            local y = 1.27 + 2.24 * (j - 1)
            tile(chapel, "Hinge", entrance, side * 1.653, y, 0.228, 1.2, 0.107, 0.15, "iron", "Metal")
            tile(chapel, "Leaf", entrance, side * 1.04, y, 0.247, 0.246, 0.246, 0.14, "gold", "Metal", 45)
        end
        for j = 0, 4 do
            local sx = side * (4.9 + 0.771 * j)
            local len = 0.68 + 0.5 * cos(j * 4.11 + side)
            peak(
                chapel,
                "Icicle",
                porch * CF(sx, 12.093, 1.844) * rot(0, 0, 180),
                0.295,
                len,
                0.195,
                "frost",
                "Ice"
            )
        end
    end
    tile(chapel, "Lock", entrance, 0, 3.65, 0.207, 0.065, 6.481, 0.076, "beam", "Wood")
    for _, j in { -1, 1 } do
        bow(chapel, porch * CF(j * 6.967, 6.15, 0.412), 1.33)
    end
    local bell = orb(chapel, "Bell", x, 8.46, z + 6.53, 2.289, 2.56, 2.289, "gold", "Metal")
    post(chapel, "Chain", x, 10.58, z + 6.53, 2.56, 0.12, "iron", "Metal")
    post(chapel, "Lip", x, 7.49, z + 6.53, 0.41, 2.7, "brass", "Metal")
    orb(chapel, "Chime", x, 7.17, z + 6.53, 0.564, 0.733, 0.564, "sun", "Neon")
    lamp(bell, 16, 2.16, "candle")
    post(chapel, "Spindle", x, 29, z, 4.083, 0.232, "gold", "Metal")
    moon(chapel, CF(x, 30.91, z), 2.13, "night", "sun")
    -- A playable ice oval, scored with an eight-rayed snow crystal. Thin overlays are non-collidable.
    local pond = group("GlassLake", winter)
    local ice = post(pond, "FrozenPond", -63, 0.027, -47, 0.063, 30, "iceblue", "Ice", true)
    post(pond, "Rink", -63, 0.078, -47, 0.034, 28, "ice", "Ice", false)
    for i = 1, 18 do
        local a = i * pi / 9
        local u, b = sin(a), cos(a)
        orb(
            pond,
            "Drift",
            -63 + u * 15,
            0.081,
            -47 + b * 15,
            4.85,
            1.12 + 0.43 * cos(i * 1.81),
            4.98,
            "snow",
            "Snow"
        )
    end
    for i = 0, 7 do
        local cf = CF(-63, 0.104, -47) * rot(0, i * 45, 0)
        tile(pond, "Crystal", cf, 0, 0, 4.27, 0.19, 0.035, 8.44, "frost", "Ice")
        for _, s in { -1, 1 } do
            make(
                pond,
                "Crystal",
                V(0.18, 0.035, 3.1),
                cf * CF(s * 1.064, 0, 5.82) * rot(0, s * 43, 0),
                "frost",
                "Ice"
            )
        end
    end
    for _, z0 in { -57, -37 } do
        for _, x0 in { -75, -51 } do
            bollard(x0, z0, false)
        end
        festoon(pond, V(-75, 7.1, z0), V(-51, 7.1, z0), 1.04, 13, false)
        for _, x0 in { -75, -51 } do
            post(pond, "Hook", x0, 5.93, z0, 2.83, 0.15, "iron", "Metal")
        end
    end
    local sleigh = group("Sleigh", winter)
    local sled = CF(58, 0, 61)
    for _, s in { -1, 1 } do
        local side = sled * CF(0, 0, s * 2.1)
        line(sleigh, "Runner", side, -5.11, 0.31, 5.11, 0.31, 0, 0.28, 0.29, "brass", "Metal")
        local last = V(5.11, 0.31, 0)
        for i = 0, 12 do
            local theta = math.rad(-90 + 24 * i)
            local size = 1.13 - i * 0.055
            local pt = V(5.79 + cos(theta) * size, 1.44 + sin(theta) * size, 0)
            span(sleigh, "Curl", side * last, side * pt, 0.19, 0.237, "gold", "Metal")
            last = pt
        end
        disc(sleigh, "Finial", side, last.X, last.Y, 0, 0.32, 0.33, "sun", "Neon")
        line(sleigh, "Rail", side, -4.8, 1.37, 4.81, 1.37, 0, 0.127, 0.517, "brass", "Metal")
        line(sleigh, "Rail", side, -4.65, 4.67, -1.92, 3.84, 0, 0.155, 0.5, "gold", "Metal")
        for _, dir in { -1, 1 } do
            for j = 1, 3 do
                local d = dir * (0.711 + j * 1.01)
                tile(sleigh, "Stitch", side, d, 2.06, 0.244 * s, 0.455, 0.455, 0.089, "gold", "Metal", 45)
                tile(sleigh, "Stitch", side, d, 2.06, 0.283 * s, 0.29, 0.29, 0.066, "plum", "Wood", 45)
            end
        end
        for _, k in { -1, 1 } do
            line(sleigh, "Leg", side, k * 3.632, 0.375, k * 2.5, 1.91, 0, 0.24, 0.28, "brass", "Metal")
        end
        tile(sleigh, "Flank", side, 0, 2, 0, 9.691, 1.515, 0.459, "gift", "Wood")
        tile(sleigh, "Glint", side, 0, 2.78, 0, 9.82, 0.158, 0.51, "gold", "Metal")
        tile(sleigh, "Seat", side, -3.55, 3.37, 0, 3.291, 1.93, 0.43, "gift", "Wood", -17)
        moon(
            sleigh,
            side * CF(0, 1.987, 0.265 * s) * rot(0, if s == 1 then 0 else 180, 0),
            0.787,
            "gift",
            "gold"
        )
    end
    box(sleigh, "Deck", 58, 1.58, 61, 9.651, 0.65, 4.37, "wood", "Wood", true)
    box(sleigh, "Seat", 54.1, 3.098, 61, 0.726, 2.7, 4.37, "gift", "Wood", true, rot(0, 0, 14))
    for i = 1, 5 do
        parcel(
            sleigh,
            55.6 + i * 1.113,
            1.943,
            61 + cos(i * 3),
            1.21 + i % 2 * 0.64,
            ({ "juniper", "cream", "plum" })[i % 3 + 1],
            i * 37
        )
    end
    local function snowman(x, z)
        orb(sleigh, "Base", x, 1.07, z, 2.76, 2.75, 2.76, "snow", "Snow", true)
        orb(sleigh, "Face", x, 2.98, z, 2.073, 2.152, 2.073, "snow", "Snow")
        post(sleigh, "Scarf", x, 2.168, z, 0.44, 1.94, "gift", "Fabric")
        post(sleigh, "Hat", x, 4.32, z, 1.19, 1.56, "night", "Fabric")
        post(sleigh, "Brim", x, 3.833, z, 0.205, 2.344, "night", "Fabric")
        post(sleigh, "Hatband", x, 4.03, z, 0.21, 1.59, "gift", "Fabric")
        for _, sign in { -1, 1 } do
            orb(sleigh, "Coal", x + sign * 0.398, 3.257, z + 0.918, 0.195, 0.245, 0.167, "iron", "Slate")
            beam(
                sleigh,
                "Twig",
                x + sign * 0.632,
                1.56,
                z,
                x + sign * 2.172,
                2.35,
                z + 0.106,
                0.15,
                "wood",
                "Wood"
            )
        end
        box(
            sleigh,
            "Carrot",
            x,
            2.972,
            z + 1.323,
            0.212,
            0.261,
            0.957,
            "warm",
            "SmoothPlastic",
            false,
            rot(3, 20, 0)
        )
    end
    snowman(52, 59)
    snowman(-61, 26)
    snowman(-6, -35)
    -- Seasonal copses leave the two large snowfields open for building.
    for i, coord in
        {
            { -88, -67 },
            { -83, -59 },
            { -92, -53 },
            { -90, 12 },
            { -85, 5 },
            { -74, 45 },
            { -68, 49 },
            { -79, 53 },
            { -83, 61 },
            { -45, 73 },
            { -42, 79 },
            { -32, 80 },
            { 7, 78 },
            { 15, 82 },
            { -36, -67 },
            { -41, -71 },
            { -53, -76 },
            { -61, -81 },
            { 14, -67 },
            { 20, -73 },
            { 46, -74 },
            { 43, -68 },
            { 54, -64 },
            { 93, -51 },
            { 97, -39 },
            { 93, -29 },
            { 74, 5 },
            { 78, 9 },
            { 86, 14 },
            { 46, 74 },
            { 63, 76 },
            { 66, 83 },
        }
    do
        local u, v = coord[1], coord[2]
        local s = 0.717 + 0.615 * (0.5 + 0.5 * sin(i * 2.71))
        post(grove, "Spruce", u, 3 * s, v, 6 * s, 1.18 * s, "bark", "Wood", true)
        for j = 0, 2 do
            local cf = CF(u, (2.79 + j * 3.2) * s, v) * rot(0, i * 17 + j * 29, 0)
            local width = (9 - j * 1.924) * s
            peak(grove, "Crown", cf, width, 7.11 * s, width * 0.682, if j == 2 then "snow" else "holly", "Snow")
            if j < 2 then
                peak(
                    grove,
                    "SnowTassel",
                    cf * CF(0, 1.68 * s, 0),
                    width * 0.808,
                    5.69 * s,
                    width * 0.704,
                    if j == 0 then "shadowsnow" else "snow",
                    "Snow"
                )
            end
        end
    end
    require("./solstice")(w, winter, festoon, parcel, wreath, star)
    local weather = box(winter, "LocalSnow", 0, 23, 0, 54, 0.18, 54, "frost", "SmoothPlastic", false)
    weather.Transparency = 1
    weather.CanQuery = false
    local emitter = w.obj("ParticleEmitter", "Flakes", weather)
    emitter.Enabled = false
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.EmissionDirection = E.NormalId.Bottom
    emitter.LightEmission = 0.38
    emitter.LightInfluence = 0.29
    emitter.Rate = 52
    emitter.Lifetime = R.NumberRange.new(4.2, 6.6)
    emitter.Speed = R.NumberRange.new(3.9, 5.45)
    emitter.SpreadAngle = R.Vector2.new(5, 9)
    emitter.Acceleration = V(0.29, -0.25, 0.22)
    emitter.Rotation = R.NumberRange.new(0, 240)
    emitter.RotSpeed = R.NumberRange.new(-52, 58)
    emitter.Size = R.NumberSequence.new(0.153)
    emitter.Color = R.ColorSequence.new(color("snow"))
    emitter.Transparency = R.NumberSequence.new(0.212)
    for _, o in winter:GetDescendants() do
        if o:IsA("BasePart") then
            -- Preserve intentional raycast targets for seasonal interactions.
            if not o.CanCollide and o.Name ~= "Beacon" and o.Name ~= "Envelope" then
                o.CanQuery = false
            end
            if
                o.Size.X * o.Size.Y * o.Size.Z < 1.4
                or o.Parent == trails
                or o.Name == "SnowTassel"
                or o.Name == "Drift"
                or o.Name == "Wreath"
                or o.Parent == square and o.Name ~= "Bough"
            then
                o.CastShadow = false
            end
        end
    end
end
