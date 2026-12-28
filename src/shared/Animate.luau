-- Client-only display easing. Marker is the replicated server pose. Rendering
-- changes neither path decisions nor delivery timing. Apply Motor6D poses at PreSimulation.
local Animate = {}
local rad, sin, cos = math.rad, math.sin, math.cos
local function approach(a, b, k, dt)
    return a + (b - a) * (1 - math.exp(-k * dt))
end
function Animate.new(phase)
    return {
        phase = phase,
        gait = phase,
        stride = 0,
        warm = 0,
        dance = 0,
        work = 0,
        holding = 0,
        unload = 0,
        tool = 0,
        effort = 0,
        saw = 0,
        gather = 0,
        mix = 0,
        gaze = 0,
        nod = 0,
        welcome = 0,
        cool = 0,
        nearby = false,
        age = 0,
    }
end
function Animate.motion(s, step, dt, studs, height)
    dt = math.clamp(dt, 0.001, 0.12)
    local scale = math.clamp(height / 5, 0.55, 1.35)
    local travel = math.min(math.max(studs, 0), dt * 14)
    s.age += dt
    s.stride = approach(s.stride, math.clamp(travel / (dt * 6.25), 0, 1), 14, dt)
    -- Advance the feet by distance, not a timer, so a blocked actor stops walking.
    s.gait = (s.gait + travel * 1.304 / scale) % (math.pi * 2)
    s.holding = approach(
        s.holding,
        if step == "carry"
                or step == "deposit"
                or step == "bring"
                or step == "deliver"
                or step == "shelve"
                or step == "basket"
            then 1
            else 0,
        10.9,
        dt
    )
    s.unload = approach(s.unload, if step == "deposit" or step == "shelve" then 1 else 0, 8.3, dt)
    local still = 1 - s.stride
    s.saw = approach(s.saw, if step == "saw" then still else 0, 7, dt)
    s.mix = approach(s.mix, if step == "mix" then still else 0, 7, dt)
    s.gather = approach(s.gather, if step == "gather" then still else 0, 7, dt)
    local action = step == "chop" or step == "base" or step == "frame"
    s.work = approach(s.work, if action then 1 - s.stride else 0, 9.15, dt)
    s.dance = approach(s.dance, if step == "dance" then still else 0, 5.7, dt)
    s.warm = approach(s.warm, if step == "warm" then 1 else 0, 5.83, dt)
    s.tool = approach(s.tool, if step == "chop" then 1 else 0, 10, dt)
    s.effort = (s.effort + dt * (if step == "chop" then 6.24 else 7.31)) % (math.pi * 2)
    return s
end
local function pose(joints, name, x, y, z)
    local j = joints[name]
    if j then
        j.Transform = CFrame.Angles(rad(x), rad(y), rad(z))
    end
end
local function apply(s, root, group)
    local j = s.joints
    local g = s.gait
    local t = s.age + s.phase
    local breath = sin(t * 1.91)
    local step = s.stride
    local load, work = s.holding, s.work
    local craft = math.max(s.saw, s.mix, s.gather)
    local idle = math.max(0, 1 - math.max(step, work, load, craft))
    local saw = s.saw * sin(t * 6.3)
    local stir = s.mix * sin(t * 4.1)
    local reach = s.gather * (0.5 + 0.5 * sin(t * 3.46))
    local dance = s.dance * idle
    local rhythm = t * 3.25
    local waltz = dance * sin(rhythm)
    local sway = idle * math.sin(1.13 * t) * 0.064 + 0.158 * waltz
    local welcome = idle * math.sin(math.pi * math.clamp(s.welcome, 0, 1)) ^ 2
    local swing = sin(g) * step
    local push = (0.5 + 0.5 * cos(s.effort)) ^ 2
    local rise = (0.5 + 0.5 * cos(s.effort - 0.68))
    local hit = work * push
    local dip = hit * (0.079 + 0.044 * s.tool) + s.unload * 0.144 + reach * 0.18 + 0.045 * craft
    local scale = s.height / 5
    local bob = (
        0.038 * dance * (math.cos(2 * rhythm) - 0.7)
        + 0.019 * breath
        + 0.087 * step * math.abs(cos(g))
        - dip
    ) * scale
    local joint = j.Root or j.RootJoint
    if joint then
        joint.Transform = CFrame.new(
            (0.052 * swing + sway) * scale,
            bob,
            (-0.058 * saw - 0.096 * reach) * scale
        ) * CFrame.Angles(0, rad(-3 * swing + 7 * waltz), rad(-1.7 * swing - 2.5 * waltz))
    end
    pose(
        j,
        "Waist",
        1.7 * breath - 4 * step - 4.1 * load - 16 * hit - 11 * s.unload - craft * 7 - 10 * reach - 4 * saw,
        6 * swing
            + work * (17 * rise - 8)
            - 9 * saw
            + 4 * stir
            + 7 * reach
            + 0.21 * s.gaze * idle
            + 8 * dance * cos(rhythm),
        1.7 * breath + 2.7 * swing - 28 * sway + 3 * reach
    )
    pose(
        j,
        "Neck",
        1.9 * breath + 1.8 * step - 7 * hit - 5 * s.unload - 8 * craft + idle * (s.nod - 4 * welcome),
        idle * (6 * sin(t * 0.753) + s.gaze) - 4 * swing - 8 * work * (rise - 0.5),
        -1.85 * breath + 4.2 * waltz
    )
    for _, side in { -1, 1 } do
        local k = if side == 1 then "Right" else "Left"
        local lift = math.max(0, side * cos(g - 0.16)) * step + 0.64 * math.max(0, -side * waltz)
        local back = math.max(0, -side * sin(g)) * step
        local curl = if side == 1 then 1 else 0.51
        local right = if side == 1 then 1 else 0
        local wave = right * welcome
        local pick = if right == 1 then reach else s.gather - reach
        local reachArm = craft * 18
            + s.gather * 11
            + pick * 27
            + s.saw * 22
            + (17 * saw + 8 * stir) * right
            + s.mix * 12
            + 61 * wave * (1 - dance)
            + dance * (33 + 14 * side * sin(rhythm + 1.1))
        local upper = work * curl * (26 + 59 * rise + 17 * s.tool) + s.warm * (24 + 5 * breath)
        pose(
            j,
            k .. "Hip",
            side * 27 * swing + 9 * dance * lift + 5 * lift + hit * 6,
            side * 2,
            side * (2 + work * 2)
        )
        pose(j, k .. "Knee", -2 - 33 * lift - 6 * back - 10 * hit - 5 * s.unload - 11 * reach, 0, 0)
        pose(j, k .. "Ankle", 9 * lift - 12 * back + 2 * hit, 0, side * 1.1)
        pose(
            j,
            k .. "Shoulder",
            4 + upper + reachArm + (1 - load) * (breath * 1.7 - 21 * swing * side) + load * 42 - s.unload * 12,
            -side * (4 + load * 7 + work * 9 + craft * 12) + 14 * stir * right,
            side * (5 + 3 * load + work * 8 + 4 * craft)
                + 27 * wave * (1 - dance)
                + side * dance * (39 + 13 * side * cos(rhythm))
        )
        pose(
            j,
            k .. "Elbow",
            8
                + load * 27
                + work * (14 + rise * 19) * curl
                + 5 * back
                + s.warm * (39 + 5 * sin(t * 3 + side * 0.2))
                + craft * 33
                - right * 16 * saw
                + 9 * pick
                + 58 * wave * (1 - dance)
                + dance * (22 + 9 * side * cos(rhythm)),
            0,
            0
        )
        pose(
            j,
            k .. "Wrist",
            load * 7 + work * (rise * 28 - 13) + 15 * stir - 14 * s.saw,
            side * (load * 10 + work * 12 + s.warm * 14),
            -side * 4 * work + 12 * stir + 21 * wave * sin(t * 12)
        )
    end
    local log = group:FindFirstChild("Log")
    if log then
        log.CFrame = root.CFrame
            * CFrame.new(0, (-0.23 - 0.34 * s.unload) * scale + 0.69 * bob, -(0.92 + 0.18 * s.unload) * scale)
            * CFrame.Angles(0, rad(3 * swing), rad(1.9 * breath))
    end
end
function Animate.step(camp, cache, t, eye)
    local folder = camp and camp:FindFirstChild("Residents")
    if not folder then
        return
    end
    for _, group in folder:GetChildren() do
        local model = group:FindFirstChild("R15")
        local marker = group:FindFirstChild("Marker")
        local root = model and model:FindFirstChild("HumanoidRootPart")
        if not root or not marker then
            continue
        end
        local goal = marker.CFrame * CFrame.new(0, (model:GetAttribute("RootHeight") or 2.4) - 2.4, 0)
        local s = cache[model]
        if eye then
            local distance = (goal.Position - eye).Magnitude
            if distance > 135 or (s and distance > 60 and t - s.last < 0.067) then
                continue
            end
        end
        if not s then
            s = Animate.new(group:GetAttribute("Cycle") or 0)
            s.joints = {}
            for _, o in model:GetDescendants() do
                if o:IsA("Motor6D") then
                    s.joints[o.Name] = o
                end
            end
            s.last = t - 0.016
            s.pose = goal
            if s.joints.Waist and s.joints.LeftShoulder and s.joints.RightShoulder then
                cache[model] = s
            end
        end
        local dt = math.clamp(t - s.last, 0.001, 0.12)
        local last = s.pose
        local reset = (goal.Position - last.Position).Magnitude > 4.4 or t - s.last > 0.51
        s.last = t
        s.pose = if reset then goal else last:Lerp(goal, 1 - math.exp(-18 * dt))
        root.CFrame = s.pose
        local travel = if reset then 0 else (last.Position - s.pose.Position).Magnitude
        s.height = math.clamp(model:GetAttribute("HeightStuds") or 5, 2.4, 6.2)
        Animate.motion(s, group:GetAttribute("Action"), dt, travel, s.height)
        -- Greet once on approach, with a short refractory period. No remote or gameplay change.
        local direction = 0
        local nod = 0
        if eye then
            local localEye = s.pose:PointToObjectSpace(eye)
            local close = localEye.Magnitude < 10.5 and localEye.Z < -1
            if close then
                direction = math.clamp(math.deg(math.atan2(-localEye.X, -localEye.Z)), -28, 28)
                nod = math.clamp((localEye.Y - s.height * 0.34) * 3.6, -9, 9)
                if not s.nearby and t >= s.cool and not group:GetAttribute("Busy") and s.stride < 0.22 then
                    s.welcome, s.cool = 1, t + 13
                end
            end
            s.nearby = close
        end
        s.welcome = math.max(0, s.welcome - dt * 0.717)
        s.gaze = approach(s.gaze, direction, 4.8, dt)
        s.nod = approach(s.nod, nod, 4.8, dt)
        apply(s, root, group)
    end
end
return Animate
