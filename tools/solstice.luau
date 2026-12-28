-- Solstice: animated windmill, astronomical clock, winter gate and snowy post house.
-- Native Roblox primitives only. All gameplay entrances and protected pads are in Config.
return function(w, f, festoon, parcel, wreath, star)
    local R, C = w.R, w.C
    local CF, V, rot = R.CFrame.new, R.Vector3.new, w.rot
    local group, box, orb, post, span, beam, lamp, peak, roof, tile, line, disc, moon =
        w.group,
        w.box,
        w.orb,
        w.post,
        w.span,
        w.beam,
        w.lamp,
        w.peak,
        w.roofPoint,
        w.tile,
        w.line,
        w.disc,
        w.moon
    local sin, cos, pi = math.sin, math.cos, math.pi
    local function mast(m, x, z, h, t)
        post(m, "Granite", x, 1.05, z, 2.1, 2.6, "slate", "Slate", true)
        post(m, "StoneCap", x, 2.04, z, 0.45, 2.98, "stone", "Slate")
        post(m, "Pillar", x, h / 2 + 0.69, z, h - 0.55, 1.89, t, "Wood", true)
        post(m, "Collar", x, h - 0.11, z, 0.42, 2.58, "brass", "Metal")
        post(m, "Lamp", x, h + 1.24, z, 2.39, 1.84, "candle", "Neon")
        for _, s in { -1, 1 } do
            box(m, "Ironwork", x + 0.7 * s, h + 1.24, z + 0.78, 0.126, 2.41, 0.16, "iron", "Metal")
        end
        roof(m, "Spindle", CF(x, h + 2.4, z), 3.29, 5.82, "shingle", "Slate", "roof")
        orb(m, "Pearl", x, h + 8.34, z, 0.396, 0.65, 0.396, "sun", "Neon")
    end
    local function banner(m, x, y, z, k)
        box(m, "Flagstaff", x, y, z, 2.75, 0.14, 0.19, "brass", "Metal")
        box(m, "Pennant", x, y - 2.07, z, 2.13, 4.15, 0.089, k, "Fabric")
        peak(m, "Tail", CF(x, y - 4.13, z) * rot(0, 0, 180), 2.14, 1.37, 0.092, k, "Fabric")
        moon(m, CF(x, y - 2.12, z + 0.102), 0.857, k, "sun")
        for _, s in { -1, 1 } do
            box(m, "Filigree", x + 0.969 * s, y - 2.105, z + 0.057, 0.049, 4.08, 0.083, "gold", "Metal")
        end
    end
    local function dial(m, cf, s)
        disc(m, "AstralFrame", cf, 0, 0, 0, 2.25 * s, 0.37, "brass", "Metal")
        disc(m, "Face", cf, 0, 0, 0.273, 2.097 * s, 0.228, "night", "Metal")
        for j = 1, 12 do
            local a = cf * rot(0, 0, j * 30)
            tile(
                m,
                "LightTrail",
                a,
                0,
                s * 0.899,
                0.447,
                0.055 * s,
                0.211 * s,
                0.094,
                "steel",
                "SmoothPlastic",
                if j % 3 == 0 then 45 else 0
            )
            local t = cf * rot(0, 0, j * 30 + 15)
            tile(m, "Tracer", t, 0, 0.998 * s, 0.435, 0.51 * s, 0.033 * s, 0.093, "gold", "Metal")
        end
        for j = 1, 8 do
            local a = cf * rot(0, 0, j * 45)
            peak(
                m,
                "Tick",
                a * CF(0, 0.23 * s, 0.451),
                0.192 * s,
                (if j % 2 == 0 then 0.57 else 0.35) * s,
                0.111,
                if j % 2 == 0 then "sun" else "blossom",
                "Neon"
            )
        end
        disc(m, "Hub", cf, 0, 0, 0.592, s * 0.616, 0.192, "candle", "Neon")
        disc(m, "Pole", cf, 0, 0, 0.779, s * 0.329, 0.19, "brass", "Metal")
    end
    -- Leave each route's landing pad clear. The lantern is offset to the right of the traveler.
    for i, point in C.Stations do
        local m = group("Station" .. i, f)
        m:SetAttribute("Location", i)
        local x, z = point.x + 3.72, point.z - 1.2
        post(m, "Base", x, 0.49, z, 1.13, 2.1, "slate", "Slate", true)
        post(m, "GoldHeel", x, 1.06, z, 0.189, 2.31, "brass", "Metal")
        post(m, "Stem", x, 1.92, z, 1.77, 0.87, "iron", "Metal", true)
        post(m, "Chalice", x, 2.71, z, 0.356, 2.24, "brass", "Metal")
        local core = orb(m, "Beacon", x, 4.03, z, 1.23, 2.04, 1.23, "steel", "SmoothPlastic")
        core.CanQuery = true
        for _, s in { -1, 1 } do
            beam(m, "FlameFrame", x + s * 0.59, 2.63, z, x + s * 1.16, 4.06, z, 0.151, "iron", "Metal")
            beam(m, "FlameFrame", x + s * 1.16, 4.06, z, x, 5.83, z, 0.151, "gold", "Metal")
        end
        box(m, "Signal", x, 5.86, z, 0.54, 0.54, 0.54, "sun", "Neon", false, rot(0, 0, 45))
        post(m, "Landing", point.x, 0.044, point.z, 0.081, 4.42, "path", "Slate")
        post(m, "Medal", point.x, 0.103, point.z, 0.053, 3.8, "parchment", "Slate")
        for j = 1, 4 do
            tile(
                m,
                "Carving",
                CF(point.x, 0.153, point.z) * rot(0, j * 45, 0),
                0,
                0,
                0,
                0.112,
                0.068,
                3.48,
                "wood",
                "Wood"
            )
        end
    end
    do
        local m = f.Station1
        local x, z = -121, 2
        post(m, "Fieldstone", x, 1.907, z, 3.826, 14.35, "slate", "Slate", true)
        post(m, "Mill", x, 9.49, z, 12.96, 11.43, "stoneHi", "Slate", true)
        for i = 0, 7 do
            local cf = CF(x, 0, z) * rot(0, 45 * i, 0)
            tile(m, "Beam", cf, 0, 9.88, 5.78, 0.52, 13.35, 0.46, "beam", "Wood")
            local glass = cf * rot(0, 22.5, 0) * CF(0, 6.35, 5.65)
            tile(m, "Window", glass, 0, 1.89, 0, 1.63, 3.71, 0.21, "warm", "Neon")
            peak(m, "Window", glass * CF(0, 3.67, 0), 1.636, 1.26, 0.204, "candle", "Neon")
            tile(m, "Leaded", glass, 0, 1.667, 0.172, 0.167, 3.76, 0.25, "beam", "Wood")
            tile(m, "Leaded", glass, 0, 2.61, 0.175, 1.93, 0.154, 0.24, "beam", "Wood")
        end
        for _, y in { 3.77, 11.73, 15.69 } do
            post(m, "Skirt", x, y, z, 0.723, 13.458, "beam", "Wood")
            post(m, "Drift", x, y + 0.36, z, 0.21, 13.62, "snow", "Snow")
        end
        roof(m, "MillCap", CF(x, 15.96, z) * rot(0, 24, 0), 14.9, 11.67, "ruby", "Slate", "wine")
        roof(m, "Dusting", CF(x, 19.61, z) * rot(0, 24, 0), 10.78, 8.55, "snow", "Snow", "shadowsnow")
        post(m, "Spire", x, 28.69, z, 3.35, 0.29, "iron", "Metal")
        orb(m, "Finial", x, 30.26, z, 0.767, 0.984, 0.767, "gold", "Metal")
        box(m, "Pennant", x + 1.793, 29.99, z, 3.434, 1.36, 0.126, "gift", "Fabric")
        local cf = CF(x, 15.41, z + 8.76)
        disc(m, "Shaft", cf, 0, 0, -2.008, 1.68, 4.012, "wood", "Wood")
        local rotor = group("Rotor", m)
        disc(rotor, "Axle", cf, 0, 0, 0.15, 2.13, 0.899, "brass", "Metal")
        for i = 0, 3 do
            local a = cf * rot(0, 0, i * 90 + 23)
            tile(rotor, "Blade", a, 0, 6.38, 0, 0.454, 13.06, 0.44, "beam", "Wood")
            tile(rotor, "Canvas", a, 1.268, 8.003, -0.076, 2.22, 9.49, 0.105, "parchment", "Fabric")
            tile(rotor, "Braid", a, 1.284, 11.98, 0.04, 2.26, 0.8, 0.096, "ruby", "Fabric")
            for j = 0, 4 do
                tile(rotor, "Batons", a, 1.3, 3.419 + 2.31 * j, 0.111, 2.713, 0.16, 0.129, "timber", "Wood")
            end
            tile(rotor, "Tip", a, 0, 12.943, 0.17, 0.42, 0.465, 0.42, "sun", "Neon", 45)
        end
        disc(m, "Beacon", cf, 0, 0, 0.783, 1.136, 0.487, "steel", "SmoothPlastic")
        banner(m, x - 4.025, 10.46, z + 4.807, "gift")
        banner(m, x + 4.025, 10.46, z + 4.807, "gift")
        for i = 0, 4 do
            local u, v = x - 8.074 - i % 3 * 1.831, z + 3.123 + math.floor(i / 3) * 1.654
            post(m, "Cask", u, 1, v, 2.0, 1.665, "log", "Wood")
            for _, y in { 0.33, 1.72 } do
                post(m, "Hoop", u, y, v, 0.12, 1.796, "steel", "Metal")
            end
        end
        for _, side in { -1, 1 } do
            local u = x + side * 8.5
            post(m, "IronPole", u, 3.06, z + 4.3, 6.14, 0.196, "iron", "Metal")
            post(m, "PoleCollar", u, 5.78, z + 4.3, 0.198, 0.383, "brass", "Metal")
            orb(m, "Finial", u, 6.29, z + 4.3, 0.475, 0.588, 0.475, "sun", "Neon")
        end
        box(m, "Pin", x, 9, z + 5.95, 0.184, 0.182, 1.19, "iron", "Metal")
        festoon(m, V(x - 8.5, 6, z + 4.3), V(x, 9, z + 6.31), 1.1, 8, true)
        festoon(m, V(x, 9, z + 6.31), V(x + 8.5, 6, z + 4.3), 1.1, 8, true)
    end
    do
        local m = f.Station2
        local x, z = 0, -126
        box(m, "Granite", x, 1.34, z, 31, 2.704, 16.19, "slate", "Slate", true)
        box(m, "Library", x, 9.84, z, 22.43, 16.76, 13.87, "blue", "Slate", true)
        box(m, "Balcony", x, 17.95, z, 23.85, 1.03, 15.03, "timber", "Wood")
        box(m, "Frost", x, 18.58, z, 24.04, 0.296, 15.137, "snow", "Snow")
        peak(m, "Facade", CF(x, 18.67, z), 22.38, 12.63, 13.86, "night", "Slate")
        for _, s in { -1, 1 } do
            line(m, "Ridge", CF(x, 0, z), s * 11.94, 18.01, 0, 31.95, 0, 0.771, 15.86, "roof", "Slate")
            line(m, "Ice", CF(x, 0, z), s * 11.96, 18.19, 0, 32.33, 0, 0.39, 15.98, "snow", "Snow")
            line(m, "Valance", CF(x, 0, z + 8), s * 11.94, 18.01, 0, 31.95, 0, 0.366, 0.205, "gold", "Metal")
            mast(m, x + s * 13.07, z + 1.7, 17.59, "iron")
            mast(m, x + s * 9.77, z + 7.04, 23.46, "timber")
            for j = 1, 3 do
                w.lancet(m, CF(x + s * (2.325 + j * 1.94), 4.014, z + 6.977), 1.17, 10.326, false)
            end
            banner(m, x + s * 9.807, 14.134, z + 8.463, "wine")
            w.lancet(m, CF(x + s * 11.25, 5.1, z - 2.108) * rot(0, s * 90, 0), 3.452, 8.135, false)
        end
        local face = CF(x, 0, z + 7.119)
        tile(m, "Portal", face, 0, 5.24, 0.203, 6.563, 8.89, 0.48, "iron", "Metal")
        peak(m, "Portal", face * CF(0, 9.671, 0.19), 6.56, 4.24, 0.502, "iron", "Metal")
        for _, s in { -1, 1 } do
            tile(m, "Door", face, 1.472 * s, 5.274, 0.504, 2.718, 8.057, 0.237, "wood", "WoodPlanks")
            tile(m, "DoorGlass", face, 1.472 * s, 7.58, 0.67, 1.142, 3.089, 0.119, "warm", "Neon")
            tile(m, "Lock", face, 1.472 * s, 4.071, 0.701, 0.415, 0.414, 0.165, "gold", "Metal", 45)
            line(m, "Carving", face, 3.28 * s, 9.682, 0, 14.225, 0.59, 0.31, 0.44, "brass", "Metal")
        end
        local starLight = star(m, face * CF(0, 10.733, 0.802), 1.369)
        lamp(starLight, 19.3, 1.82, "warm")
        dial(m, CF(x, 20.23, z + 8.35), 5.524)
        local needle = group("Astrolabe", m)
        disc(needle, "Axle", CF(x, 20.23, z + 9.42), 0, 0, 0, 0.68, 0.23, "jam", "Neon")
        line(
            needle,
            "Pointer",
            CF(x, 20.23, z + 9.49),
            0,
            -0.965,
            0,
            5.79,
            0.057,
            0.155,
            0.238,
            "gold",
            "Metal"
        )
        orb(needle, "Satellite", x, 25.787, z + 9.49, 0.873, 0.873, 0.873, "skyice", "Neon")
        post(m, "Antenna", 0, 33.769, z, 5.61, 0.306, "steel", "Metal")
        star(m, CF(0, 36, z), 1.61)
        for i = 0, 4 do
            box(m, "Step", 0, 0.27 * i, z + 11.655 - i * 0.696, 8.529, 0.4, 1.75, "stone", "Slate", true)
        end
        festoon(m, V(-9.75, 16.84, z + 8.49), V(0, 16.33, z + 8.64), 2.087, 9, true)
        festoon(m, V(0, 16.33, z + 8.64), V(9.75, 16.84, z + 8.49), 2.087, 9, true)
    end
    do
        local m = f.Station3
        local x, z = 119, 55
        for _, s in { -1, 1 } do
            mast(m, x + s * 5.58, z, 16.64, "wine")
            mast(m, x + s * 10.68, z - 1.51, 10.74, "iron")
            beam(m, "Arcade", x + s * 5.48, 7.07, z, x, 15.07, z, 0.725, "slate", "Slate")
            beam(m, "Frost", x + s * 5.48, 7.46, z, x, 15.46, z, 0.376, "snow", "Snow")
            beam(m, "Gilt", x + s * 5.48, 7.087, z + 0.424, x, 15.07, z + 0.424, 0.19, "gold", "Metal")
            banner(m, x + s * 5.58, 12.75, z + 1.44, "gift")
            box(m, "Balustrade", x + s * 8.13, 4.53, z - 0.55, 5.81, 0.43, 1.69, "slate", "Slate")
            for k = 1, 4 do
                post(m, "Spike", x + s * (5.79 + 0.935 * k), 3.53, z - 0.56, 6.83, 0.189, "iron", "Metal")
                orb(
                    m,
                    "Finial",
                    x + s * (5.79 + 0.935 * k),
                    7.012,
                    z - 0.56,
                    0.298,
                    0.613,
                    0.298,
                    "gold",
                    "Metal"
                )
            end
        end
        box(m, "Walkway", x, 14.313, z, 11.23, 0.82, 1.81, "blue", "Slate")
        box(m, "Dusting", x, 14.857, z, 11.23, 0.265, 2.004, "snow", "Snow")
        dial(m, CF(x, 15.03, z + 1.126), 2.651)
        festoon(m, V(x - 10.69, 11.373, z), V(x - 5.56, 15.98, z + 1.37), 1.14, 7, true)
        festoon(m, V(x - 5.56, 12.143, z + 1.371), V(x + 5.56, 12.143, z + 1.371), 2.41, 12, true)
        festoon(m, V(x + 5.56, 15.98, z + 1.37), V(x + 10.69, 11.373, z), 1.14, 7, true)
        for i = -1, 1 do
            local u = x + i * 9
            box(
                m,
                "House",
                u,
                4.751,
                z - 8.62,
                8.01,
                9.56,
                7.03,
                if i == 0 then "plum" else "panel",
                "WoodPlanks",
                true
            )
            peak(m, "Loft", CF(u, 9.5, z - 8.62), 8.11, 5.24, 7.12, "timber", "Wood")
            for _, s in { -1, 1 } do
                line(
                    m,
                    "SnowRoof",
                    CF(u, 0, z - 8.612),
                    4.43 * s,
                    9.23,
                    0,
                    15.34,
                    0,
                    0.453,
                    8.11,
                    "snow",
                    "Snow"
                )
                box(m, "Lookout", u + 2.07 * s, 5.89, z - 5.01, 1.28, 3.21, 0.201, "candle", "Neon")
                box(m, "Trim", u + 2.07 * s, 5.89, z - 4.866, 1.54, 0.147, 0.12, "timber", "Wood")
            end
            disc(m, "Roundel", CF(u, 10.55, z - 4.951), 0, 0, 0, 1.73, 0.213, "warm", "Neon")
        end
    end
    do
        local m = group("PostHouse", f)
        local x, z = -53, 120
        -- The sorting counter faces north toward the village.
        local cf = CF(x, 0, z) * rot(0, 180, 0)
        box(m, "Cabin", x, 3.81, z, 17.682, 7.616, 9.1, "panel", "WoodPlanks", true)
        peak(m, "Gable", cf * CF(0, 7.52, 0), 17.7, 9.266, 9.2, "timber", "Wood")
        for _, s in { -1, 1 } do
            line(m, "Eaves", cf, 9.67 * s, 7.36, 0, 17.24, 0, 0.712, 11.49, "roof", "Slate")
            line(m, "SnowRoof", cf, 9.67 * s, 7.79, 0, 17.64, 0, 0.322, 11.58, "snow", "Snow")
            tile(m, "Post", cf, s * 8.48, 4.121, 4.59, 0.545, 8.89, 0.53, "beam", "Wood")
            w.lancet(m, cf * CF(s * 6.43, 2.02, 4.53), 2.207, 4.25, false)
            w.lancet(m, cf * CF(s * 8.943, 2.02, 0) * rot(0, 90 * s, 0), 2.207, 4.25, false)
        end
        tile(m, "Hall", cf, 0, 4.372, 4.626, 8.048, 3.35, 0.27, "warm", "Neon")
        tile(m, "Counter", cf, 0, 1.551, 5.14, 8.563, 3.08, 1.286, "wood", "WoodPlanks")
        tile(m, "Snow", cf, 0, 3.173, 5.14, 8.663, 0.211, 1.38, "snow", "Snow")
        for j = -3, 3 do
            tile(
                m,
                "Awning",
                cf,
                1.184 * j,
                6.235,
                5.197,
                1.182,
                0.39,
                2.233,
                if j % 2 == 0 then "gift" else "cream",
                "Fabric"
            )
            if j % 2 == 0 then
                parcel(m, x + j * 1.281, 3.268, z - 5.1, 0.917, "wine", j * 16)
            end
        end
        disc(m, "Seal", cf, 0, 10.71, 4.712, 5.73, 0.282, "brass", "Metal")
        disc(m, "Wax", cf, 0, 10.71, 4.926, 5.348, 0.217, "wine", "SmoothPlastic")
        tile(m, "Letter", cf, 0, 10.71, 5.121, 3.395, 2.14, 0.142, "creamice", "Neon")
        for _, s in { -1, 1 } do
            line(m, "Flap", cf, s * 1.723, 11.78, 0, 10.51, 5.238, 0.162, 0.11, "ruby", "Fabric")
        end
        disc(m, "Seal", cf, 0, 10.431, 5.35, 0.573, 0.163, "gift", "Fabric")
        festoon(m, V(x - 8.5, 7.95, z - 5.84), V(x + 8.5, 7.95, z - 5.84), 1.321, 16, true)
        for i = 1, 4 do
            parcel(
                m,
                x - 5.125 - i * 0.901,
                0.099,
                z - 5.41 - math.abs(sin(i)) * 1.88,
                1.136 + 0.51 * cos(i),
                if i % 2 == 0 then "cream" else "gift",
                i * 29
            )
        end
    end
    local road = group("OuterRoad", f)
    -- Single ribbons of pressed snow with occasional inlaid stars. No per-stone physics.
    local function path(points)
        for j = 2, #points do
            local a, b = points[j - 1], points[j]
            local start = V(a[1], 0.018, a[2])
            local last = V(b[1], 0.018, b[2])
            local axis = last - start
            local unit = axis.Unit
            local side = V(-unit.Z, 0, unit.X)
            span(road, "Trail", start, last, 5.36, 0.072, "dust", "Snow")
            for _, sign in { -1, 1 } do
                span(
                    road,
                    "Verge",
                    start + side * 2.607 * sign,
                    last + side * 2.607 * sign,
                    0.26,
                    0.124,
                    "shadowsnow",
                    "Snow"
                )
            end
            local n = math.ceil(axis.Magnitude / 13)
            for k = 1, n do
                local pt = start + axis * ((k - 0.5) / n)
                local pos = pt + side * (if k % 2 == 0 then -3 else 3)
                post(road, "Amber", pos.X, 0.472, pos.Z, 1.08, 0.317, "steel", "Metal")
                orb(road, "Fairy", pos.X, 1.148, pos.Z, 0.431, 0.539, 0.431, "candle", "Neon")
                for i = 0, 1 do
                    local at = pt + side * math.cos(13 * k + i) * 0.58 + unit * (i - 0.5) * 0.952
                    box(
                        road,
                        "Tracks",
                        at.X,
                        0.074,
                        at.Z,
                        0.366,
                        0.039,
                        0.74,
                        "grass",
                        "Snow",
                        false,
                        rot(0, math.deg(math.atan2(unit.X, unit.Z)) + i * 27, 0)
                    )
                end
            end
        end
    end
    path({
        { -68, 30 },
        { -91, 31 },
        { -105, 21 },
        { -121, 17 },
        { -135, 35 },
        { -135, 58 },
        { -108, 83 },
        {
            -78,
            99,
        },
        {
            -53,
            111,
        },
    })
    path({ { -121, 17 }, { -122, -27 }, { -96, -43 }, { -77, -40 } })
    path({ { -62, -50 }, { -68, -80 }, { -50, -99 }, { -26, -109 }, { 0, -112 }, { 27, -109 } })
    path({ { -6, -47 }, { 0, -67 }, { 1, -92 }, { 0, -112 } })
    path({
        { 41, -109 },
        { 65, -100 },
        { 82, -81 },
        { 84, -54 },
        { 98, -30 },
        { 113, 2 },
        { 119, 35 },
        {
            119,
            45,
        },
    })
    path({ { 119, 64 }, { 109, 83 }, { 78, 86 }, { 59, 71 } })
    path({ { -53, 111 }, { -20, 111 }, { 0, 104 }, { 27, 111 } })
    path({ { 41, 111 }, { 62, 104 }, { 78, 86 } })
    path({ { -3, 55 }, { -12, 78 }, { -20, 111 } })
    -- Staggered forest vistas. A sparse, shadowless secondary tree costs only seven parts.
    local forest = group("DistantFirs", road)
    for j, p in
        {
            { -139, -28 },
            { -98, -93 },
            { -81, -112 },
            { -68, -127 },
            { -21, -129 },
            { 19, -132 },
            { 46, -126 },
            { 98, -103 },
            { 125, -90 },
            { 142, -53 },
            { 113, -57 },
            { 134, -2 },
            { 141, 17 },
            { 138, 85 },
            { 137, 108 },
            { 103, 120 },
            { 84, 132 },
            { 48, 126 },
            { 18, 126 },
            { -18, 133 },
            { -78, 125 },
            { -123, 119 },
            { -135, 96 },
            { -141, 66 },
            { -146, 1 },
        }
    do
        for i = 1, 2 do
            local x, z = p[1] + 7.21 * sin(i * 13.61 + j), p[2] + 6.77 * cos(i * 4.09 + j)
            local s = 1.27 + 0.59 * sin(i * 7.674 + j * 17.833)
            post(forest, "Bark", x, 2.12 * s, z, 4.35 * s, 1.12 * s, "bark", "Wood", true)
            local cf = CF(x, 1.786 * s, z) * rot(0, i * 49 + j * 17, 0)
            peak(forest, "Pine", cf, 7.912 * s, 8.507 * s, 5.27 * s, "fir", "Grass")
            peak(
                forest,
                "Cowl",
                cf * rot(0, 50, 0) * CF(0, 3.626 * s, 0),
                6.328 * s,
                7.769 * s,
                4.924 * s,
                "juniper",
                "Grass"
            )
            peak(
                forest,
                "Snow",
                cf * rot(0, 50, 0) * CF(0, 5.846 * s, 0),
                4.871 * s,
                6.169 * s,
                4.032 * s,
                "snow",
                "Snow"
            )
        end
    end
    for i, p in C.Presents do
        local m = group("Mail" .. i, f)
        m:SetAttribute("Present", i)
        parcel(m, p.x, 0.184, p.z, 1.521, if i == 1 then "gift" elseif i == 2 then "holly" else "ruby", i * 11)
        local note =
            box(m, "Envelope", p.x, 2.259, p.z, 1.431, 0.932, 0.131, "creamice", "Neon", false, rot(3, 0, -9))
        note.CanQuery = true
        disc(m, "Seal", CF(p.x, 2.198, p.z + 0.105), 0, 0, 0, 0.331, 0.19, "gift", "Fabric")
        for _, s in { -1, 1 } do
            line(
                m,
                "Crease",
                CF(p.x, 2.323, p.z + 0.081),
                0.661 * s,
                0.356,
                0,
                -0.119,
                0.04,
                0.08,
                0.093,
                "brass",
                "Metal"
            )
        end
        box(m, "Glow", p.x, 3.431, p.z, 0.462, 0.462, 0.312, "gold", "Neon", false, rot(0, 0, 45))
    end
    -- Once restored the tree wears a crown visible throughout the square.
    for i = 1, 12 do
        local fturn = CF(2, 23.399, -40) * rot(0, 0, 30 * i)
        local part = tile(
            f.StarSquare,
            "CrownLight",
            fturn,
            0,
            3.117,
            0,
            0.227,
            if i % 3 == 0 then 2.367 else 1.151,
            0.24,
            "sun",
            "Neon",
            0
        )
        part.Transparency = 1
    end
    for _, m in { f.Station1, f.Station2, f.Station3, f.PostHouse, road, f.Mail1, f.Mail2, f.Mail3 } do
        for _, o in m:GetDescendants() do
            if o:IsA("BasePart") then
                o.CastShadow = o.CanCollide and o.Size.X * o.Size.Y * o.Size.Z > 8 and m ~= road
                if not o.CanCollide and o.Name ~= "Beacon" and o.Name ~= "Envelope" then
                    o.CanQuery = false
                end
            end
        end
    end
end
