-- Local visual effects. Only cache named, streamed landmarks; never rescan a whole map per frame.
local Festival = {}
local V, CF = Vector3.new, CFrame.new
local sin, cos = math.sin, math.cos
local white = Color3.fromRGB(255, 242, 193)
local palettes = {
    [5] = { Color3.fromRGB(255, 84, 111), Color3.fromRGB(255, 214, 138), Color3.fromRGB(245, 137, 169) },
    [2] = { Color3.fromRGB(88, 244, 210), Color3.fromRGB(174, 143, 255), Color3.fromRGB(139, 204, 255) },
    [3] = { Color3.fromRGB(255, 111, 154), Color3.fromRGB(255, 210, 208), Color3.fromRGB(253, 161, 208) },
    [4] = { Color3.fromRGB(185, 226, 255), Color3.fromRGB(118, 174, 255), Color3.fromRGB(250, 247, 255) },
}
local direct = { "Hearth", "Book", "Store", "Craft" }
local seasonal = {
    "WinterChapel",
    "StarSquare",
    "YuleLanterns",
    "BellsMarket",
    "Sleigh",
    "GlassLake",
    "Station1",
    "Station2",
    "Station3",
    "PostHouse",
    "Arrival",
    "MoonTrails",
}
local function bind(model)
    local a = {
        model = model,
        lights = {},
        bulbs = {},
        moving = {},
        sparks = {},
        rays = {},
        nextStep = -1,
        loaded = #model:GetChildren(),
    }
    local canvas = model:FindFirstChild("Canvas")
    if canvas and canvas:IsA("Model") then
        local blade = canvas:FindFirstChild("Saw")
        if blade then
            a.saw = blade.CFrame
        end
        local heat = canvas:FindFirstChild("Firelight")
        if heat then
            a.oven = heat
            a.warm = heat.Color
        end
        if canvas:FindFirstChild("Glazing") then
            a.berries = {}
        end
    end
    local wheel = model:FindFirstChild("Rotor") or model:FindFirstChild("Astrolabe")
    if wheel and wheel:FindFirstChild("Axle") then
        a.hub = wheel.Axle.CFrame.Position
    end
    local chain = model:FindFirstChild("Chain")
    if chain then
        a.arm = chain.CFrame.Position + V(0, chain.Size.X * 0.5, 0)
    end
    local fire = model:FindFirstChild("Hot")
    if fire then
        a.glow = fire:FindFirstChild("Glow")
        a.hearth = fire.CFrame.Position
    end
    for _, o in model:GetDescendants() do
        if o:IsA("PointLight") and o.Parent and o.Parent:IsA("BasePart") then
            table.insert(a.lights, { part = o, position = o.Parent.CFrame.Position })
        elseif o:IsA("BasePart") then
            local name = o.Name
            if a.saw and name == "Tooth" then
                table.insert(a.moving, { part = o, home = o.CFrame })
            elseif a.berries and name == "Currant" then
                table.insert(a.berries, { part = o, home = o.CFrame })
            elseif name == "Fairy" or name == "Bulb" then
                local pt = o.CFrame.Position
                table.insert(
                    a.bulbs,
                    { part = o, base = o.Color, home = pt, phase = pt.X * 0.52 + pt.Y * 0.63 + pt.Z * 0.16 }
                )
            elseif
                (
                    model.Name == "Book"
                    and (name == "Prism" or name == "Facet" or name == "Halo" or name == "Firefly")
                )
                or (wheel and wheel == o.Parent and name ~= "Axle")
                or (a.arm and (name == "Chain" or name == "Bell" or name == "Chime" or name == "Lip"))
            then
                table.insert(a.moving, { part = o, home = o.CFrame })
            elseif name == "Cinder" then
                table.insert(a.sparks, { part = o, home = o.CFrame })
            elseif name == "CrownLight" then
                table.insert(a.rays, { part = o, home = o.CFrame })
            end
        end
    end
    return a
end
local function refresh(s)
    local function check(folder, name)
        local item = folder and folder:FindFirstChild(name)
        if not item then
            s.sections[name] = nil
        elseif
            not s.sections[name]
            or s.sections[name].model ~= item
            or ((name == "Craft" or name == "MoonTrails") and s.sections[name].loaded ~= #item:GetChildren())
        then
            s.sections[name] = bind(item)
        end
    end
    for _, name in direct do
        check(s.camp, name)
    end
    local winter = s.camp:FindFirstChild("Festival")
    for _, name in seasonal do
        check(winter, name)
    end
    -- Each constructed model is streamed atomically and replaced on stage changes.
    for key, a in s.sections do
        if a.building and not a.model.Parent then
            s.sections[key] = nil
        end
    end
    local sites = s.camp:FindFirstChild("Construction")
    if sites then
        for _, house in sites:GetChildren() do
            if house:GetAttribute("Stage") == 3 then
                check(sites, house.Name)
                s.sections[house.Name].building = true
            end
        end
    end
end
function Festival.attach(camp)
    local state = { camp = camp, sections = {}, last = -2, check = -2 }
    refresh(state)
    return state
end
local function reset(items)
    for _, v in items do
        if v.part.Parent then
            v.part.CFrame = v.home
        end
    end
end
local function spin(list, center, angle)
    local turn = CF(center) * CFrame.Angles(0, 0, angle) * CF(-center)
    for _, v in list do
        v.part.CFrame = turn * v.home
    end
end
-- Open sky above the north ridge. Only three untextured beams are drawn locally.
-- No particle, mesh, texture or avatar asset request is needed.
local function aurora(s, t, show, theme)
    local carrier = s.sky
    if carrier and carrier.Parent ~= s.camp then
        carrier = nil
        s.sky, s.bands = nil, nil
    end
    if not show and not carrier then
        return
    end
    if not carrier then
        carrier = Instance.new("Part")
        carrier.Name = "LocalAurora"
        carrier.Size = V(0.1, 0.1, 0.1)
        carrier.Anchored = true
        carrier.CanCollide = false
        carrier.CanTouch = false
        carrier.CanQuery = false
        carrier.CastShadow = false
        carrier.Transparency = 1
        carrier.CFrame = CF(s.camp:GetAttribute("Origin") or V(0, 0, 0))
        local bands = {}
        for i = 1, 3 do
            local a = Instance.new("Attachment")
            a.Name = "Left" .. i
            a.CFrame = CF(-99, 28 + 3.8 * i, -80 - 3.3 * i) * CFrame.Angles(0, 0, 0.72)
            a.Parent = carrier
            local b = Instance.new("Attachment")
            b.Name = "Right" .. i
            b.CFrame = CF(94, 39 + 3.9 * i, -90 - 3.3 * i) * CFrame.Angles(0, 0, 0.46)
            b.Parent = carrier
            local ribbon = Instance.new("Beam")
            ribbon.Name = "Band" .. i
            ribbon.Attachment0, ribbon.Attachment1 = a, b
            ribbon.FaceCamera = true
            ribbon.Segments = 18
            ribbon.Width0 = 5.9 + i * 0.74
            ribbon.Width1 = 9.2 + i * 1.1
            ribbon.LightEmission = 0.65
            ribbon.LightInfluence = 0
            ribbon.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.32, 0.68 + i * 0.031),
                NumberSequenceKeypoint.new(0.64, 0.63 + i * 0.049),
                NumberSequenceKeypoint.new(1, 1),
            })
            ribbon.Parent = carrier
            table.insert(bands, ribbon)
        end
        carrier.Parent = s.camp
        s.sky, s.bands = carrier, bands
        s.skyTheme = nil
    end
    if s.skyTheme == theme and s.shown == show and (not show or t - (s.lastSky or -1) < 0.12) then
        return
    end
    local palette = palettes[theme] or palettes[2]
    for i, beam in s.bands do
        if s.skyTheme ~= theme then
            beam.Color = ColorSequence.new(palette[i], palette[1 + i % 3])
        end
        beam.Enabled = show
        if show then
            beam.CurveSize0 = 59 + 8 * sin(t * 0.31 + i * 0.52)
            beam.CurveSize1 = 72 + 12 * cos(t * 0.238 + i * 0.37)
        end
    end
    s.lastSky, s.skyTheme, s.shown = t, theme, show
end

-- Bound the number of live dynamic lights even if the player groups many tents together.
local function relight(s, eye, reach, budget)
    local nearby = {}
    for _, a in s.sections do
        for _, v in a.lights do
            if not v.part.Parent then
                continue
            end
            v.distance = (eye - v.position).Magnitude
            if v.distance < reach then
                table.insert(nearby, v)
            elseif v.part.Enabled then
                v.part.Enabled = false
            end
        end
    end
    table.sort(nearby, function(a, b)
        return a.distance < b.distance
    end)
    for i, v in nearby do
        if v.part.Enabled ~= (i <= budget) then
            v.part.Enabled = i <= budget
        end
    end
    s.activeLights = math.min(budget, #nearby)
end
function Festival.step(s, eye, t, reduced, fps)
    local slow = fps > 0 and fps < 26
    local theme = s.camp:GetAttribute("Theme") or 1
    local modeChange = s.reduced ~= reduced or theme ~= s.theme
    if not modeChange and t - s.last < (if reduced then 0.26 elseif slow then 0.115 else 0.052) then
        return
    end
    s.last = t
    if modeChange or slow ~= s.slow or t - s.check > 0.48 then
        refresh(s)
        s.check = t
        s.slow = slow
        relight(
            s,
            eye,
            if reduced then 39 elseif slow then 52 else 82,
            if reduced then 4 elseif slow then 6 else 12
        )
    end
    local centerOffset = s.camp:GetAttribute("Origin") or V(0, 0, 0)
    aurora(
        s,
        t,
        s.camp:GetAttribute("Fete") == true
            and not reduced
            and not slow
            and (eye - centerOffset).Magnitude < 125,
        theme
    )
    local palette = palettes[theme]
    for name, a in s.sections do
        if not a.model.Parent then
            continue
        end

        if reduced and (modeChange or not a.reduced) then
            reset(a.moving)
            reset(a.sparks)
            reset(a.rays)
            if a.berries then
                reset(a.berries)
            end
            if a.oven then
                a.oven.Color = a.warm
            end
            a.work = false
            if a.glow then
                a.glow.Brightness = 2.53
            end
        end
        a.reduced = reduced
        if
            a.theme ~= theme
            or modeChange
            or (not reduced and t - a.nextStep > (if slow then 0.28 else 0.13))
        then
            for i, v in a.bulbs do
                if not v.part.Parent then
                    continue
                end
                local base = if palette then palette[1 + (i - 1) % 3] else v.base
                if not reduced and (eye - v.home).Magnitude < 61 then
                    v.part.Color = base:Lerp(white, 0.17 + 0.17 * sin(t * 1.82 + v.phase))
                elseif a.theme ~= theme or modeChange then
                    v.part.Color = base
                end
            end
            a.theme = theme
            a.nextStep = t
        end
        if reduced then
            continue
        end
        if a.building then
            local active = a.model:GetAttribute("Working") == true
            if active and a.saw and (eye - a.saw.Position).Magnitude < 52 then
                local turn = a.saw * CFrame.Angles(0, 0, t * 3.1) * a.saw:Inverse()
                for _, tooth in a.moving do
                    tooth.part.CFrame = turn * tooth.home
                end
            elseif a.oven then
                local on = active and (eye - a.oven.CFrame.Position).Magnitude < 52
                a.oven.Color = if on
                    then a.warm:Lerp(Color3.fromRGB(255, 123, 67), 0.37 + 0.26 * sin(t * 5.11))
                    else a.warm
            elseif a.berries and (active or a.work) then
                for j, fruit in a.berries do
                    fruit.part.CFrame = if active
                        then fruit.home + V(0, 0.126 * sin(t * 4.73 + j), 0)
                        else fruit.home
                end
            end
            a.work = active
        elseif a.hearth and (eye - a.hearth).Magnitude < 45 then
            if a.glow then
                a.glow.Brightness = 2.53 + 0.155 * sin(t * 7.5) + 0.111 * cos(t * 3.7)
            end
            for i, v in a.sparks do
                local f = (0.52 * t + i * 0.17) % 1
                v.part.CFrame = v.home + V(0.21 * sin(t * 1.66 + i), 1.36 * (f - 0.5), 0.17 * cos(0.88 * t + i))
            end
        elseif name == "Book" and a.moving[1] and (eye - a.moving[1].home.Position).Magnitude < 40 then
            local drift = V(0, 0.109 * sin(t * 2.2), 0)
            for _, v in a.moving do
                v.part.CFrame = v.home + drift
            end
        elseif a.arm and (eye - a.arm).Magnitude < 61 then
            spin(a.moving, a.arm, 0.109 * sin(2.6 * t) * (0.71 + 0.29 * cos(0.65 * t)))
        elseif a.hub and a.model:GetAttribute("Lit") and (eye - a.hub).Magnitude < 91 then
            local dt = math.min(0.17, t - (a.last or t))
            a.last = t
            a.angle = ((a.angle or 0) - dt * (if name == "Station1" then 0.62 else 0.208)) % (2 * math.pi)
            spin(a.moving, a.hub, a.angle)
        elseif
            name == "StarSquare"
            and #a.rays > 0
            and s.camp:GetAttribute("Fete")
            and (eye - a.rays[1].home.Position).Magnitude < 94
        then
            local center = V(0, 0, 0)
            for _, v in a.rays do
                center += v.home.Position
            end
            spin(a.rays, center / #a.rays, t * 0.17)
        end
    end
    s.reduced, s.theme = reduced, theme
end
return Festival
