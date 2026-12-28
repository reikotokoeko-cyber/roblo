-- Four distinct construction kits. All face +Z. The live preview and paid build use the same template.
return function(w)
    local R = w.R
    local V, CF = R.Vector3.new, R.CFrame.new
    local rot, group, box, make, orb, post, beam, peak, roof, tile, line, disc, moon =
        w.rot,
        w.group,
        w.box,
        w.make,
        w.orb,
        w.post,
        w.beam,
        w.peak,
        w.roofPoint,
        w.tile,
        w.line,
        w.disc,
        w.moon
    local templates = group("Buildings")
    local function kit(name, h, above, wall, top)
        local model = group(name, templates)
        local base, frame, trim = group("Base", model), group("Frame", model), group("Canvas", model)
        box(base, "StoneFooting", 0, 0.21, 0, 7.54, 0.48, 5.74, "slate", "Slate", true)
        box(base, "Sill", 0, 0.57, 0, 7.51, 0.32, 5.69, "wood", "WoodPlanks")
        for _, s in { -1, 1 } do
            for _, d in { -1, 1 } do
                box(base, "Ashlar", 3.39 * s, 0.51, 2.48 * d, 0.88, 0.77, 0.85, "stone", "Slate")
                box(frame, "Oak", 3.38 * s, (h + 0.54) * 0.5, 2.43 * d, 0.354, h - 0.48, 0.36, "beam", "Wood")
            end
            box(frame, "Eave", 0, h - 0.11, 2.51 * s, 7.72, 0.37, 0.4, "timber", "Wood")
            box(frame, "Brace", s * 3.34, h - 0.23, 0, 0.38, 0.41, 5.95, "beam", "Wood")
            for _, z in { -2.48, 2.48 } do
                beam(frame, "KneeBrace", s * 3.37, h - 1.32, z, s * 2.20, h - 0.18, z, 0.24, "wood")
            end
        end
        box(trim, "Enclosure", 0, (h + 0.45) * 0.5, -0.15, 6.7, h - 0.48, 4.65, wall, "WoodPlanks", true)
        peak(trim, "Gable", CF(0, h - 0.04, 0), 7.3, above, 5, wall, "WoodPlanks")
        local face = CF(0, 0, 2.56)
        for _, side in { -1, 1 } do
            line(trim, "Pitch", face, side * 3.97, h - 0.29, 0, h + above + 0.22, -2.56, 0.3, 6.1, top, "Slate")
            line(
                trim,
                "SnowRoof",
                face,
                side * 3.9,
                h - 0.03,
                0,
                h + above + 0.45,
                -2.56,
                0.23,
                6.12,
                "snow",
                "Snow"
            )
            line(
                trim,
                "Bargeboard",
                face,
                side * 4,
                h - 0.37,
                0,
                h + above + 0.21,
                0.56,
                0.3,
                0.22,
                "beam",
                "Wood"
            )
            line(
                trim,
                "Inlay",
                face,
                side * 3.89,
                h - 0.32,
                0,
                h + above + 0.12,
                0.695,
                0.069,
                0.055,
                "gold",
                "Metal"
            )
            for _, yaw in { 90, -90 } do
                local cf = CF(3.37 * yaw / 90, 1.35, side * 1.016) * rot(0, yaw, 0)
                tile(
                    trim,
                    "Pane",
                    cf,
                    0,
                    1.18,
                    0.018,
                    1.21,
                    2.34,
                    0.098,
                    if name == "Garden" then "glowFlower" else "candle",
                    "Neon"
                )
                tile(trim, "Mullion", cf, 0, 1.18, 0.09, 0.093, 2.45, 0.112, "beam", "Wood")
                tile(trim, "Transom", cf, 0, 1.54, 0.09, 1.36, 0.1, 0.136, "beam", "Wood")
            end
        end
        tile(trim, "KingPost", face, 0, h + above / 2, 0.049, 0.29, above, 0.24, "beam", "Wood")
        box(trim, "Ridge", 0, h + above + 0.46, 0, 0.26, 0.21, 6.47, "steel", "Metal")
        local rear = CF(0, 0, -2.5) * rot(0, 180, 0)
        for _, s in { -1, 1 } do
            tile(trim, "Shutter", rear, 1.067 * s, 2.65, 0.078, 1.95, 2.018, 0.181, "beam", "Wood")
            tile(
                trim,
                "RearGlass",
                rear,
                1.067 * s,
                2.65,
                0.187,
                1.531,
                1.74,
                0.114,
                if name == "Garden" then "glowFlower" else "warm",
                "Neon"
            )
            tile(trim, "Mullion", rear, 1.067 * s, 2.65, 0.258, 0.076, 1.88, 0.083, "beam", "Wood")
            tile(trim, "Rail", rear, 1.067 * s, 3.07, 0.26, 1.66, 0.093, 0.086, "beam", "Wood")
            line(
                trim,
                "Cruck",
                rear,
                2.025 * s,
                2.81,
                3.344 * s,
                h - 0.331,
                0.154,
                0.212,
                0.22,
                "timber",
                "Wood"
            )
        end
        tile(trim, "Snow", rear, 0, 1.574, 0.216, 4.68, 0.175, 0.479, "snow", "Snow")
        tile(trim, "Sill", rear, 0, 1.399, 0.204, 4.81, 0.21, 0.482, "timber", "Wood")
        return trim, face
    end
    local function company(m, f, y, tint)
        for i = -4, 4 do
            local x = 0.73 * i
            local dy = y + (i / 4) ^ 2 * 0.59
            tile(m, "Silk", f, x, dy, 0.38, 0.815, 0.176, 0.26, "holly", "Grass", i * 5)
            local pt = f * V(x, dy - 0.23, 0.49)
            orb(m, "Bulb", pt.X, pt.Y, pt.Z, 0.195, 0.26, 0.19, if i % 2 == 0 then tint else "sun", "Neon")
        end
    end
    do
        local m, f = kit("Mill", 4.48, 2.78, "bark", "holly")
        tile(m, "Split", f, 0, 2.39, -0.18, 5.33, 3.35, 0.41, "ash", "Wood")
        for i = 0, 4 do
            tile(
                m,
                "StackedPlank",
                f,
                -1.52,
                0.984 + i * 0.332,
                0.13,
                2.83 - (i % 3) * 0.34,
                0.299,
                0.92,
                if i % 2 == 0 then "cut" else "log",
                "WoodPlanks"
            )
        end
        for _, s in { -1, 1 } do
            tile(m, "Clamp", f, -1.54 + s * 0.64, 1.65, 0.62, 0.14, 1.73, 0.12, "iron", "Metal")
        end
        local discCF = f * CF(1.49, 2.66, 0)
        disc(m, "Saw", discCF, 0, 0, 0.202, 2.26, 0.18, "stoneHi", "Metal")
        for i = 1, 9 do
            peak(
                m,
                "Tooth",
                discCF * rot(0, 0, i * 40 + 9) * CF(0, 1.06, 0.197),
                0.42,
                0.33,
                0.16,
                "stoneHi",
                "Metal"
            )
        end
        disc(m, "Spool", discCF, 0, 0, 0.34, 0.81, 0.21, "brass", "Metal")
        disc(m, "Pin", discCF, 0, 0, 0.48, 0.32, 0.12, "sun", "Neon")
        tile(m, "Table", f, 1.56, 1.47, 0.49, 2.92, 0.25, 0.9, "wood", "Wood")
        for _, side in { -1, 1 } do
            line(m, "Hanger", f, side * 1.51, 5.553, side * 2.62, 4.09, 0.28, 0.184, 0.177, "beam", "Wood")
            tile(m, "Stud", f, side * 1.85, 5.08, 0.43, 0.248, 0.248, 0.094, "gold", "Metal", 45)
            tile(m, "IronFoot", f, 1.42 + side * 1.018, 1.063, 0.5, 0.154, 0.776, 0.629, "iron", "Metal")
            tile(m, "Bolt", f, -1.51 + side * 0.666, 1.735, 0.723, 0.124, 0.119, 0.083, "gold", "Metal", 45)
        end
        company(m, f, 4.09, "skyice")
        moon(m, f * CF(0, 5.53, 0.26), 0.8, "bark", "sun")
    end
    do
        local m, f = kit("Garden", 4.82, 2.45, "bottle", "juniper")
        tile(m, "Glazing", f, 0, 2.89, -0.29, 6.25, 3.07, 0.092, "glowFlower", "Neon")
        peak(m, "Fan", f * CF(0, 4.98, 0.08), 5.32, 1.75, 0.098, "skyice", "Neon")
        for j = -2, 2 do
            local x = j * 1.13
            line(m, "Copper", f, x * 1.15, 4.896, 0, 6.57, 0.155, 0.125, 0.136, "brass", "Metal")
            tile(m, "Rib", f, x, 2.83, 0, 0.128, 3.28, 0.21, "brass", "Metal")
            local y = 2.32 + 0.24 * math.cos(j * 3)
            tile(m, "Stem", f, x, y - 0.23, 0.38, 0.087, 1.42, 0.1, "holly", "Grass")
            for _, s in { -1, 1 } do
                tile(m, "Leaves", f, x + s * 0.209, y + 0.24, 0.43, 0.589, 0.22, 0.24, "holly", "Grass", s * 45)
                orb(
                    m,
                    "Currant",
                    x + s * 0.185,
                    y - 0.08 * s,
                    3.103,
                    0.403,
                    0.433,
                    0.409,
                    if s == 1 then "ruby" else "rose",
                    "SmoothPlastic"
                )
            end
        end
        tile(m, "WoodenBed", f, 0, 1.29, 0.19, 6.29, 1.11, 0.87, "timber", "WoodPlanks")
        tile(m, "Rim", f, 0, 1.77, 0.26, 6.41, 0.17, 1.02, "copper", "Metal")
        tile(m, "Rail", f, 0, 3.52, 0.07, 6.4, 0.11, 0.16, "timber", "Wood")
        for i = -1, 1 do
            post(m, "GoldSpike", 0, 7.82, i * 2.73, 1.026, 0.101, "gold", "Metal")
            orb(m, "Dew", 0, 8.28, i * 2.73, 0.309, 0.409, 0.309, "sun", "Neon")
        end
        for j = -2, 2 do
            local x = j * 1.13
            local tilt = if j % 2 == 0 then -13 else 15
            tile(m, "Vine", f, x + 0.18, 3.85, 0.185, 0.053, 0.8, 0.044, "bottle", "Grass", tilt)
            tile(m, "Leaf", f, x + 0.25, 3.588, 0.219, 0.178, 0.419, 0.114, "holly", "Grass", -42)
            tile(
                m,
                "Flower",
                f,
                x + 0.036,
                3.622,
                0.226,
                0.217,
                0.246,
                0.145,
                if j % 2 == 0 then "blush" else "warm",
                "Neon",
                37
            )
            tile(m, "BoxBand", f, x, 1.359, 0.663, 0.093, 0.747, 0.076, "brass", "Metal")
        end
        box(m, "Glaze", 0, 0.885, 3.204, 6.471, 0.115, 0.31, "snow", "Snow")
        company(m, f, 4.29, "gem")
    end
    do
        local m, f = kit("Oven", 4.93, 3.13, "panel", "ruby")
        box(m, "Flue", -2, 6.504, -0.9, 1.248, 5.05, 1.16, "wood", "Brick")
        box(m, "Crown", -2, 9.08, -0.9, 1.55, 0.47, 1.55, "slate", "Slate")
        box(m, "Cap", -2, 9.39, -0.9, 1.59, 0.21, 1.59, "snow", "Snow")
        tile(m, "Firelight", f, 0, 2.762, -0.168, 5.42, 2.59, 0.19, "warm", "Neon")
        for i = -3, 3 do
            local tint = if i % 2 == 0 then "gift" else "cream"
            box(m, "Cloth", 0.9 * i, 4.216, 2.762, 0.91, 0.176, 1.29, tint, "Fabric", false, rot(21, 0, 0))
            disc(m, "Scallop", f, 0.9 * i, 3.888, 0.741, 0.89, 0.19, tint, "Fabric")
        end
        tile(m, "Counter", f, 0, 1.38, 0.18, 6.21, 1.42, 0.87, "wood", "WoodPlanks")
        tile(m, "Top", f, 0, 2.13, 0.25, 6.41, 0.2, 1.153, "cream", "Wood")
        for x = -2, 2 do
            local shade = if x % 2 == 0 then "copper" else "gold"
            post(m, "Tin", x * 1.05, 2.332, 2.953, 0.191, 0.88, "timber", "Metal")
            orb(m, "Pie", x * 1.05, 2.47, 2.953, 0.84, 0.34, 0.84, shade, "SmoothPlastic")
            orb(m, "Berry", x * 1.05, 2.65, 2.953, 0.225, 0.189, 0.225, "gift", "SmoothPlastic")
        end
        for _, s in { -1, 1 } do
            tile(m, "Shutter", f, 2.88 * s, 2.947, 0.14, 0.244, 1.59, 0.23, "beam", "Wood")
            tile(m, "Corner", f, 3 * s, 1.389, 0.639, 0.239, 1.36, 0.118, "iron", "Metal")
            tile(m, "Brass", f, 1.625 * s, 1.42, 0.632, 2.07, 0.079, 0.083, "brass", "Metal")
            tile(m, "Stud", f, 2.71 * s, 1.42, 0.659, 0.173, 0.158, 0.095, "gold", "Metal", 45)
            tile(m, "Bracket", f, 2.952 * s, 2.654, 0.452, 0.194, 0.827, 0.134, "gold", "Metal", 21 * s)
            tile(m, "SteamPipe", f, 1.67 * s, 5.337, 0.219, 0.724, 0.141, 0.14, "brass", "Metal", 34 * s)
            line(m, "Sash", f, 1.883 * s, 2.22, 1.883 * s, 3.83, -0.015, 0.127, 0.181, "beam", "Wood")
        end
        tile(m, "Trim", f, 0, 1.902, 0.667, 6.12, 0.075, 0.105, "gold", "Metal")
        tile(m, "Trim", f, 0, 0.951, 0.664, 6.12, 0.075, 0.105, "brass", "Metal")
        tile(m, "Seal", f, 0, 1.412, 0.69, 0.713, 0.713, 0.081, "wine", "Wood", 45)
        tile(m, "HoneyStar", f, 0, 1.412, 0.748, 0.357, 0.357, 0.084, "sun", "Neon", 45)
        box(m, "OvenPlate", -2, 7.85, -0.9, 1.42, 0.222, 1.264, "brass", "Metal")
        box(m, "SmokeStack", -2, 9.554, -0.9, 0.915, 0.198, 0.92, "iron", "Metal")
        disc(m, "Tray", f, 0, 5.941, 0.185, 2.02, 0.145, "brass", "Metal")
        disc(m, "Plate", f, 0, 5.941, 0.29, 1.75, 0.118, "wine", "Wood")
        moon(m, f * CF(0, 5.88, 0.427), 0.82, "wine", "sun")
    end
    do
        local m, f = kit("Lodge", 7.52, 4.45, "wine", "roof")
        tile(m, "Doors", f, 0, 2.327, -0.24, 2.49, 3.94, 0.332, "beam", "Wood")
        peak(m, "Arch", f * CF(0, 4.29, -0.24), 2.48, 1.27, 0.321, "beam", "Wood")
        for _, s in { -1, 1 } do
            w.lancet(m, f * CF(2.27 * s, 1.62, -0.29), 1.04, 3.77, false)
            tile(m, "Carving", f, 0.547 * s, 2.377, -0.01, 0.94, 3.34, 0.143, "wood", "Wood")
            tile(m, "Latch", f, 0.26 * s, 2.319, 0.119, 0.183, 0.183, 0.172, "gold", "Metal", 45)
            box(m, "Watch", s * 3.018, 7.537, 1.24, 1.49, 2.77, 1.49, "beam", "Wood")
            box(m, "Lantern", s * 3.018, 9.39, 1.24, 1.36, 1.161, 1.36, "candle", "Neon")
            roof(m, "Turret", CF(s * 3.018, 9.96, 1.24), 2.145, 3.768, "roof", "Slate", "tile")
            orb(m, "Finial", s * 3.018, 13.812, 1.24, 0.335, 0.554, 0.33, "gold", "Metal")
        end
        disc(m, "Clock", f, 0, 8.77, 0.274, 2.65, 0.28, "brass", "Metal")
        disc(m, "Dial", f, 0, 8.77, 0.44, 2.32, 0.133, "candle", "Neon")
        for i = 1, 12 do
            tile(
                m,
                "Hour",
                f * CF(0, 8.77, 0.57) * rot(0, 0, i * 30),
                0,
                0.933,
                0,
                0.089,
                0.19,
                0.076,
                "ink",
                "Wood"
            )
        end
        line(m, "Hands", f, 0, 8.77, -0.41, 9.42, 0.602, 0.111, 0.15, "iron", "Metal")
        line(m, "Hands", f, 0, 8.77, 0.607, 9.11, 0.602, 0.113, 0.15, "iron", "Metal")
        for _, s in { -1, 1 } do
            for _, y in { 1.318, 3.65 } do
                tile(m, "Strap", f, s * 0.614, y, 0.101, 1.052, 0.129, 0.112, "iron", "Metal")
                tile(m, "Rivet", f, s * 0.276, y, 0.168, 0.152, 0.151, 0.076, "gold", "Metal", 45)
            end
            line(m, "ArchTrim", f, 0, 5.468, s * 1.18, 4.23, 0.131, 0.109, 0.122, "gold", "Metal")
        end
        for j = 1, 3 do
            local x = (j - 2) * 0.621
            local y = 4.705 - math.abs(j - 2) * 0.443
            tile(m, "BeaconTrim", f, x, y, 0.137, 0.524, 0.524, 0.151, "brass", "Metal", 45)
            tile(m, "Seal" .. j, f, x, y, 0.238, 0.341, 0.341, 0.073, "steel", "Metal", 45)
        end
        box(m, "Step", 0, 0.299, 2.88, 3.14, 0.49, 0.714, "slate", "Slate")
        box(m, "Frost", 0, 0.551, 2.929, 3.16, 0.087, 0.628, "snow", "Snow")
        company(m, f, 6.096, "jam")
    end
    for _, item in templates:GetDescendants() do
        if item:IsA("BasePart") then
            if not item.CanCollide then
                item.CanQuery = false
            end
            item.CastShadow = item.Name == "Enclosure"
                or item.Name == "Pitch"
                or item.Name == "Flue"
                or item.Name == "Turret"
        end
    end
    return templates
end
