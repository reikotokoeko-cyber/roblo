-- Presentation only. No remotes, game state, tweens or new instances. One set of local
-- references per streamed camp. All transforms come from the original rest pose.
local Festival = {}
local sin, cos = math.sin, math.cos
local V = Vector3.new
function Festival.attach(camp)
    local winter = camp:FindFirstChild("Festival")
    local fire = camp:FindFirstChild("Hearth")
    local book = camp:FindFirstChild("Book")
    if not winter or not fire or not book then
        return nil
    end
    local chapel = winter:FindFirstChild("WinterChapel")
    if not chapel or not chapel:FindFirstChild("Chain") or not fire:FindFirstChild("Hot") then
        return nil
    end
    local arm = chapel.Chain.CFrame.Position + V(0, chapel.Chain.Size.X * 0.5, 0)
    local state = {
        camp = camp,
        last = -1,
        lastLights = -1,
        held = {},
        bell = {},
        sparks = {},
        bulbs = {},
        lights = {},
        arm = arm,
        glow = fire.Hot:FindFirstChild("Glow"),
        hearth = fire.Hot.CFrame.Position,
        slim = nil,
    }
    for _, item in book:GetChildren() do
        if item.Name == "Prism" or item.Name == "Facet" or item.Name == "Halo" or item.Name == "Firefly" then
            table.insert(state.held, { part = item, home = item.CFrame })
        end
    end
    for _, item in fire:GetChildren() do
        if item.Name == "Cinder" then
            table.insert(state.sparks, { part = item, home = item.CFrame })
        end
    end
    for _, item in chapel:GetChildren() do
        if item.Name == "Bell" or item.Name == "Chain" or item.Name == "Chime" or item.Name == "Lip" then
            table.insert(state.bell, { part = item, home = item.CFrame })
        end
    end
    for _, o in winter:GetDescendants() do
        if o.Name == "Fairy" and o:IsA("BasePart") then
            local phase = o.CFrame.Position
            table.insert(
                state.bulbs,
                {
                    part = o,
                    home = phase,
                    color = o.Color,
                    phase = phase.X * 0.52 + phase.Y * 0.63 + phase.Z * 0.16,
                }
            )
        end
    end
    for _, model in { winter, camp:FindFirstChild("Store"), book, fire, camp:FindFirstChild("Craft") } do
        for _, o in model:GetDescendants() do
            if o:IsA("PointLight") and o.Parent and o.Parent:IsA("BasePart") then
                table.insert(state.lights, { light = o, point = o.Parent.CFrame.Position })
            end
        end
    end
    return state
end
local function rest(items)
    for _, v in items do
        v.part.CFrame = v.home
    end
end
local star = Color3.fromRGB(255, 239, 193)
function Festival.step(s, eye, t, lightMode, fps)
    local slow = (fps > 0 and fps < 26)
    if s.slim ~= lightMode or t - s.lastLights > 0.54 then
        local reach = if lightMode then 39 elseif slow then 56 else 86
        for _, item in s.lights do
            if item.light.Parent then
                item.light.Enabled = (item.point - eye).Magnitude < reach
            end
        end
        s.lastLights = t
    end
    if lightMode then
        if not s.slim then
            rest(s.bell)
            rest(s.held)
            rest(s.sparks)
            for _, v in s.bulbs do
                v.part.Color = v.color
            end
            if s.glow then
                s.glow.Brightness = 2.53
            end
            s.slim = true
        end
        return
    end
    s.slim = false
    if t - s.last < (if slow then 0.123 else 0.053) then
        return
    end
    s.last = t
    if (eye - s.hearth).Magnitude < 45 then
        if s.glow then
            s.glow.Brightness = 2.53 + 0.155 * sin(t * 7.5) + 0.111 * cos(t * 3.7)
        end
        for i, v in s.sparks do
            local f = (0.52 * t + i * 0.17) % 1
            v.part.CFrame = v.home + V(0.21 * sin(t * 1.66 + i), 1.36 * (f - 0.5), 0.17 * cos(0.88 * t + i))
        end
        local drift = V(0, 0.109 * sin(t * 2.2), 0)
        for _, v in s.held do
            v.part.CFrame = v.home + drift
        end
    end
    if (eye - s.arm).Magnitude < 61 then
        local sway = CFrame.new(s.arm)
            * CFrame.Angles(0, 0, 0.109 * sin(2.6 * t) * (0.71 + 0.29 * cos(0.65 * t)))
            * CFrame.new(-s.arm)
        for _, v in s.bell do
            v.part.CFrame = sway * v.home
        end
    end
    if not slow or t - (s.lastTwinkle or -1) > 0.29 then
        for _, v in s.bulbs do
            if (eye - v.home).Magnitude < 61 then
                v.part.Color = v.color:Lerp(star, 0.17 + 0.17 * sin(t * 1.82 + v.phase))
            end
        end
        s.lastTwinkle = t
    end
end
return Festival
