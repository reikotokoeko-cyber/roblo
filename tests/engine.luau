local testSites = require("./sites")
-- End-to-end HARNESS, not Roblox Studio. Deserialize the exported file and run its actual client/server sources.
-- Lune provides Roblox Instances, datatypes, enums and reflection. Methods for engine-only services are substitutes.
local R = require("@lune/roblox")
local fs = require("@lune/fs")
local args = require("@lune/process").args
local path = args[1] or "Geroi_Winter.rbxlx"
local cloud = args[2] == "cloud"
local dm = R.deserializePlace(fs.readFile(path))
local V, CF, I, E = R.Vector3.new, R.CFrame.new, R.Instance.new, R.Enum
local world = dm.Workspace
local rs = dm.ReplicatedStorage
local scripts = dm.ServerScriptService.Ember
local function add(class, parent, n)
    local o = I(class)
    o.Name = n or class
    o.Parent = parent
    return o
end
local function signal()
    local s = { listeners = {} }
    function s:Connect(cb)
        local list = self.listeners
        list[cb] = true
        return {
            Disconnect = function()
                list[cb] = nil
            end,
        }
    end
    function s:Once(cb)
        local con
        con = self:Connect(function(...)
            con:Disconnect()
            cb(...)
        end)
    end
    function s:fire(...)
        local copy = table.clone(self.listeners)
        for cb in copy do
            if self.listeners[cb] then
                cb(...)
            end
        end
    end
    return s
end
local clock = 1
local queue = {}
local task = {}
function task.delay(seconds, fn, ...)
    table.insert(queue, { at = clock + seconds, fn = coroutine.create(fn), args = { ... } })
end
function task.spawn(fn, ...)
    task.delay(0, fn, ...)
end
function task.wait(delay)
    local dt = delay or 0.033
    coroutine.yield(dt)
    return dt
end
local function tick(dt)
    local goal = clock + dt
    local budget = 5000
    while true do
        local best = nil
        for i, e in queue do
            if e.at <= goal and (not best or e.at < queue[best].at) then
                best = i
            end
        end
        if not best then
            break
        end
        local e = table.remove(queue, best)
        clock = e.at
        local ok, t = coroutine.resume(e.fn, table.unpack(e.args))
        if not ok then
            error(debug.traceback(e.fn, tostring(t)), 0)
        end
        if coroutine.status(e.fn) ~= "dead" then
            e.at = clock + t
            e.args = {}
            table.insert(queue, e)
        end
        budget -= 1
        assert(budget > 0, "scheduler loop")
    end
    clock = goal
end
local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
function players:GetPlayers()
    return {}
end
local run = {
    RenderStepped = signal(),
    PreSimulation = signal(),
    IsStudio = function()
        return not cloud
    end,
}
local uis = { TouchEnabled = true, InputBegan = signal(), TouchTapInWorld = signal() }
local uid = 0
local shutdown
local services = {
    GuiService = { ReducedMotionEnabled = false },
    Stats = {
        GetTotalMemoryUsageMb = function()
            return 123
        end,
    },
    Players = players,
    ReplicatedStorage = rs,
    RunService = run,
    UserInputService = uis,
    HttpService = {
        GenerateGUID = function()
            uid += 1
            return "lease-" .. uid
        end,
    },
    PathfindingService = {
        CreatePath = function()
            return { Status = E.PathStatus.NoPath, ComputeAsync = function() end, Destroy = function() end }
        end,
    },
}
local moon7 = require("./moon7")
local legacy = moon7(4)
local reads7 = 0
local mockData = {}
local calls = 0
services.DataStoreService = {
    GetDataStore = function(_, name)
        assert(cloud)
        if name == "Geroi_Camp_Playtest_01" then
            return {
                GetAsync = function(_, key)
                    if key == "glade/789" then
                        reads7 += 1
                        return legacy
                    end
                    return nil
                end,
                UpdateAsync = function()
                    error("Moon must stay read-only")
                end,
            }
        end
        if name == "Geroi_Camp_Winter_02" then
            return {
                GetAsync = function()
                    return nil
                end,
            }
        end
        assert(name == "Geroi_Camp_Solstice_03")
        return {
            GetAsync = function(_, k)
                return mockData[k]
            end,
            UpdateAsync = function(_, k, fn)
                calls += 1
                local nextValue = fn(mockData[k])
                if nextValue then
                    mockData[k] = nextValue
                end
                return nextValue
            end,
        }
    end,
}
local game = {
    GameId = 479640632,
    PlaceId = 1168568393,
    GetService = function(_, n)
        return assert(services[n], n)
    end,
    BindToClose = function(_, cb)
        shutdown = cb
    end,
}
local function newUser(id)
    local p = {
        Parent = players,
        UserId = id,
        CharacterAdded = signal(),
        CharacterAppearanceLoaded = signal(),
        gui = I("PlayerGui"),
    }
    function p:WaitForChild(k)
        assert(k == "PlayerGui")
        return self.gui
    end
    function p:LoadCharacterAsync()
        local char = add("Model", world, "Character" .. id)
        local root = add("Part", char, "HumanoidRootPart")
        root.CFrame = CF(0, 3.8, 14)
        char.PrimaryPart = root
        local h = add("Humanoid", char)
        h.Health = 100
        h.HipHeight = 1.65
        h.RigType = E.HumanoidRigType.R15
        root.Size = V(2, 2, 1)
        local head = add("Part", char, "Head")
        head.CFrame = CF(0, 5.15, 14)
        head.Size = V(1, 1, 1)
        local fakeHat = add("Part", char, "HugeHood")
        fakeHat.CFrame = CF(0, 42, 14)
        self.Character = char
        self.CharacterAdded:fire(char)
        self.CharacterAppearanceLoaded:fire(char)
    end
    function p:Kick(msg)
        error(msg)
    end
    return p
end
local p = newUser(123)
players.LocalPlayer = p
local function method(cl, fn, cb)
    R.implementMethod(cl, fn, cb)
end
local function prop(cl, name, cb)
    R.implementProperty(cl, name, cb)
end
local function event(cl, name)
    local data = {}
    prop(cl, name, function(o)
        data[o] = data[o] or signal()
        return data[o]
    end)
end
event("GuiButton", "Activated")
event("Humanoid", "Died")
event("RemoteEvent", "OnServerEvent")
event("RemoteEvent", "OnClientEvent")
method("Instance", "WaitForChild", function(o, n)
    return assert(o:FindFirstChild(n), o.Name .. "." .. n)
end)
local changeSignals = setmetatable({}, { __mode = "k" })
method("Instance", "GetPropertyChangedSignal", function(o, key)
    if not changeSignals[o] then
        changeSignals[o] = {}
    end
    local group = changeSignals[o]
    if not group[key] then
        group[key] = signal()
    end
    return group[key]
end)
method("Model", "PivotTo", function(o, cf)
    local delta = cf * o.PrimaryPart.CFrame:Inverse()
    for _, p in o:GetChildren() do
        if p:IsA("BasePart") then
            p.CFrame = delta * p.CFrame
        end
    end
end)
local scales = {}
method("Model", "GetScale", function(m)
    return scales[m] or 1
end)
method("Model", "ScaleTo", function(m, target)
    local k = target / (scales[m] or 1)
    for _, p in m:GetChildren() do
        if p:IsA("BasePart") then
            p.Size *= k
        end
    end
    scales[m] = target
end)
local function copy(v)
    if type(v) ~= "table" then
        return v
    end
    local clone = {}
    for k, x in v do
        clone[k] = copy(x)
    end
    return clone
end
local packets = {}
local solids = {}
method("RemoteEvent", "FireClient", function(o, user, v)
    -- A changed site can add solid parts. Invalidate the test-only broad phase.
    local ownerCamp = world:FindFirstChild("Glade_" .. user.UserId)
    if ownerCamp and (#v.tents > 0 or (packets[user] and #packets[user].tents > 0)) then
        local function stages(d)
            local out = ""
            for _, t in d.tents do
                out ..= t.id .. "/" .. t.stage .. "/" .. t.x .. "/" .. t.z .. ";"
            end
            return out
        end
        if not packets[user] or stages(packets[user]) ~= stages(v) then
            solids[ownerCamp] = nil
        end
    end
    packets[user] = copy(v)
    if user == players.LocalPlayer then
        o.OnClientEvent:fire(packets[user])
    end
end)
method("RemoteEvent", "FireServer", function(o, v)
    o.OnServerEvent:fire(players.LocalPlayer, copy(v))
end)
local layers, descriptions, accessories = {}, {}, {}
method("HumanoidDescription", "SetAccessories", function(o, list, include)
    assert(not include and list[1].AccessoryType == E.AccessoryType.DressSkirt)
    layers[o] = list
end)
method("HumanoidDescription", "GetAccessories", function(o)
    return layers[o]
end)
method("Humanoid", "GetAppliedDescription", function(o)
    return descriptions[o]
end)
method("Humanoid", "GetAccessories", function(o)
    return accessories[o]
end)
local avatarMode = "ok"
function players:CreateHumanoidModelFromDescriptionAsync(desc, typ, verification)
    assert(typ == E.HumanoidRigType.R15 and verification == E.AssetTypeVerification.Always)
    assert(desc.Torso == 136833940463116 and desc.LeftLeg == 84780334363562)
    assert(desc.Shirt > 0 and desc.Pants > 0 and layers[desc][1].AssetId > 0)
    if avatarMode == "offline" then
        error("simulated catalog unavailable")
    end
    local model = I("Model")
    local h = add("Humanoid", model)
    h.RigType = typ
    h.HipHeight = 2
    local applied = desc:Clone()
    descriptions[h] = applied
    if avatarMode == "body" then
        applied.LeftLeg = 0
    end
    layers[applied] = if avatarMode == "skirt" then {} else layers[desc]
    accessories[h] = table.create(8, true)
    for _, n in
        {
            "Head",
            "HumanoidRootPart",
            "UpperTorso",
            "LowerTorso",
            "LeftHand",
            "RightHand",
            "LeftFoot",
            "RightFoot",
        }
    do
        add("Part", model, n)
    end
    model.Head.Size = V(1, 1, 1)
    model.Head.CFrame = CF(0, 5, 0)
    model.HumanoidRootPart.Size = V(2, 2, 1)
    model.HumanoidRootPart.CFrame = CF(0, 3, 0)
    for _, joint in
        {
            "Root",
            "Waist",
            "Neck",
            "RightShoulder",
            "LeftShoulder",
            "RightElbow",
            "LeftElbow",
            "RightHip",
            "LeftHip",
            "RightKnee",
            "LeftKnee",
            "LeftAnkle",
            "RightAnkle",
            "LeftWrist",
            "RightWrist",
        }
    do
        add("Motor6D", model.UpperTorso, joint).Transform = CF()
    end
    add("Decal", model.Head, "face")
    add("Shirt", model).ShirtTemplate = "rbxassetid://1"
    add("Pants", model).PantsTemplate = "rbxassetid://2"
    return model
end
local cam = add("Camera", world, "Camera")
world.CurrentCamera = cam
cam.CFrame = CF(0, 5, 14)
cam.ViewportSize = R.Vector2.new(360, 720)
cam.FieldOfView = 70
local target
method("Camera", "ViewportPointToRay", function()
    return { Origin = V(0, 5, 14), Direction = V(0, -0.5, -0.8) }
end)
-- Use actual part AABBs. No claim of parity with physics, mesh collision, pathfinding or humanoids.
local cache = {}
local function aabb(o)
    if cache[o] then
        return cache[o]
    end
    local cf = o.CFrame
    local s = o.Size * 0.5
    local function span(v)
        return math.abs(v.X) * s.X + math.abs(v.Y) * s.Y + math.abs(v.Z) * s.Z
    end
    local right, up, back = cf.RightVector, cf.UpVector, -cf.LookVector
    local a = {
        c = cf.Position,
        cx = cf.X,
        cy = cf.Y,
        cz = cf.Z,
        x = span(V(right.X, up.X, back.X)),
        y = span(V(right.Y, up.Y, back.Y)),
        z = span(V(right.Z, up.Z, back.Z)),
    }
    cache[o] = a
    return a
end
local function boxes(camp)
    if solids[camp] then
        return solids[camp]
    end
    local list = {}
    for _, o in camp:GetDescendants() do
        if o:IsA("BasePart") and o.Name ~= "Meadow" and (o.CanCollide or o:GetAttribute("Solid") == true) then
            table.insert(list, { o = o, a = aabb(o) })
        end
    end
    solids[camp] = list
    return list
end
local function overlaps(camp, c, size)
    for _, row in boxes(camp) do
        local a, o = row.a, row.o
        if math.abs(a.c.X - c.X) < size.X / 2 + a.x and o.Parent and o.CanCollide then
            if
                math.abs(a.c.X - c.X) < size.X / 2 + a.x
                and math.abs(a.c.Z - c.Z) < size.Z / 2 + a.z
                and math.abs(a.c.Y - c.Y) < size.Y / 2 + a.y
            then
                return o
            end
        end
    end
    return nil
end
local blocks = 0
local denyWalk = false
method("Workspace", "Blockcast", function(_, cf, size, delta, opts)
    if denyWalk then
        return {}
    end
    -- Exact swept box vs the conservative axis-aligned solid bounds, no sampling gap.
    local x, y, z = cf.X, cf.Y, cf.Z
    local dx, dz = delta.X, delta.Z
    local wx, wy, wz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
    local mx, mz = x + dx * 0.5, z + dz * 0.5
    local sw, sd = wx + math.abs(dx) * 0.5, wz + math.abs(dz) * 0.5
    assert(delta.Y == 0, "walk must be horizontal")
    for _, row in boxes(opts.FilterDescendantsInstances[1]) do
        local a = row.a
        if
            math.abs(a.cx - mx) >= sw + a.x
            or math.abs(a.cz - mz) >= sd + a.z
            or math.abs(a.cy - y) >= wy + a.y
        then
            continue
        end
        local bound = math.abs(dx) * (wz + a.z) + math.abs(dz) * (wx + a.x)
        if math.abs(dx * (a.cz - z) - dz * (a.cx - x)) <= bound and row.o.Parent and row.o.CanCollide then
            blocks += 1
            return { Instance = row.o }
        end
    end
    return nil
end)
method("Workspace", "GetPartBoundsInBox", function(_, cf, size, opts)
    local right, back = cf.RightVector, cf.LookVector
    local aligned = V(
        math.abs(right.X) * size.X + math.abs(back.X) * size.Z,
        size.Y,
        math.abs(right.Z) * size.X + math.abs(back.Z) * size.Z
    )
    local o = overlaps(opts.FilterDescendantsInstances[1], cf.Position, aligned)
    return o and { o } or {}
end)
-- Exact vertical rays for the flat support parts in this export. Sloped banks
-- remain blocked by Placement. Synthetic clicks are supplied separately below.
local floors = setmetatable({}, { __mode = "k" })
local function patches(model)
    local known = floors[model]
    if known then
        return known
    end
    local result = {}
    for _, o in model:GetChildren() do
        if
            o:IsA("BasePart")
            and o.CanCollide
            and (o.Name == "Meadow" or o.Name == "Bridge" or o.Name == "Creek")
        then
            local u = aabb(o)
            assert(o.CFrame.UpVector.Y > 0.9999)
            table.insert(result, { item = o, size = u, top = u.cy + u.y })
        end
    end
    floors[model] = result
    return result
end
method("Workspace", "Raycast", function(_, origin, delta, opts)
    if opts.RespectCanCollide then
        assert(math.abs(delta.X) < 0.001 and math.abs(delta.Z) < 0.001 and delta.Y < 0)
        local best = nil
        for _, row in patches(opts.FilterDescendantsInstances[1]) do
            local u = row.size
            if
                origin.Y >= row.top
                and origin.Y + delta.Y <= row.top
                and math.abs(origin.X - u.cx) <= u.x
                and math.abs(origin.Z - u.cz) <= u.z
            then
                if not best or best.top < row.top then
                    best = row
                end
            end
        end
        if not best then
            return nil
        end
        return { Instance = best.item, Position = V(origin.X, best.top, origin.Z), Normal = V(0, 1, 0) }
    end
    return target
end)
local function newInstance(cl)
    local obj = I(cl)
    if cl == "Frame" then
        obj.AbsoluteSize = R.Vector2.new(360, 675)
    end
    return obj
end
local worldEnv = {
    game = game,
    workspace = world,
    task = task,
    Enum = E,
    Instance = { new = newInstance },
    os = {
        clock = function()
            return clock
        end,
        time = function()
            return 1600000000 + math.floor(clock)
        end,
    },
    Random = {
        new = function()
            return {
                NextInteger = function()
                    return 624
                end,
            }
        end,
    },
    OverlapParams = {
        new = function()
            return {}
        end,
    },
    RaycastParams = {
        new = function()
            return {}
        end,
    },
}
for _, n in
    {
        "CFrame",
        "Vector3",
        "Vector2",
        "Color3",
        "UDim",
        "UDim2",
        "ColorSequence",
        "NumberSequence",
        "NumberSequenceKeypoint",
    }
do
    worldEnv[n] = R[n]
end
local loaded = {}
local function runScript(o)
    if loaded[o] then
        return loaded[o]
    end
    local fn = assert(loadstring(o.Source, "@" .. o.Name))
    local env = table.clone(worldEnv)
    env.script = o
    env.require = runScript
    setfenv(fn, setmetatable(env, { __index = getfenv() }))
    local v = fn()
    loaded[o] = v
    return v
end
runScript(scripts.Start)
players.PlayerAdded:fire(p)
tick(0.4)
assert(p.CameraMode == E.CameraMode.LockFirstPerson)
runScript(dm.StarterPlayer.StarterPlayerScripts.Ember)
tick(0.3)
run.PreSimulation:fire(0.4)
assert(cam.FieldOfView > 81 and cam.FieldOfView < 83, "portrait FOV")
local current = cam.CFrame
local desired = R.CFrame.lookAt(V(0, 5, 14), V(-1.7, 3.77, -1))
assert((current.LookVector - desired.LookVector).Magnitude < 0.0005, "portrait initial aim")
local turned = R.CFrame.lookAt(V(0, 5, 14), V(8, 3, -1))
cam.CFrame = turned
cam.ViewportSize = R.Vector2.new(720, 360)
run.PreSimulation:fire(0.4)
assert(
    cam.FieldOfView == 70 and (cam.CFrame.LookVector - turned.LookVector).Magnitude < 0.0005,
    "rotation changed aim"
)
cam.ViewportSize = R.Vector2.new(360, 720)
run.PreSimulation:fire(0.4)
assert(
    cam.FieldOfView > 81 and (cam.CFrame.LookVector - turned.LookVector).Magnitude < 0.0005,
    "lost direction"
)
cam.CFrame = current
print("PASS: simulated portrait entry and two orientation changes keep first person and heading")
local root = p.gui.GladeUI.SafeArea
local camp = world.Glade_123
assert(root.Primary.Visible and camp.Book and packets[p].wood == 0)
print("PASS: both embedded entrypoints, isolated camp, first-person flag, initial client sync")

local function press(button)
    assert(button and button:IsA("TextButton") and button.Visible, "button hidden")
    button.Activated:fire()
    tick(0.39)
    run.PreSimulation:fire(0.39)
end
local function row(n, label)
    local menu = root.Menu
    assert(menu.Visible, "menu hidden")
    local b = menu.Choices:FindFirstChild("Row" .. n)
    assert(b and b.Text:find(label, 1, true), tostring(b and b.Text) .. " expected " .. label)
    press(b)
end
local function touch(o)
    target = { Instance = o, Position = o.CFrame.Position }
    uis.TouchTapInWorld:fire(R.Vector2.new(181, 225), false)
    tick(0.41)
    run.PreSimulation:fire(0.41)
end
local function waitUntil(seconds, test)
    for _ = 1, seconds * 4 do
        tick(0.25)
        run.PreSimulation:fire(0.25)
        if test() then
            return
        end
    end
    for _, actor in camp.Residents:GetChildren() do
        print("WAIT", actor.Name, actor:GetAttribute("Action"), actor.Marker.CFrame.Position)
    end
    error(
        "timed out: "
            .. tostring(packets[p].note)
            .. " / "
            .. tostring(root.Toast.Text)
            .. " / "
            .. root.Objective.Next.Text
    )
end
local function me()
    return packets[p].residents[1]
end
local function state()
    return me().job and me().job.step or "idle"
end
local function step(k)
    return function()
        return state() == k
    end
end
local function checkRig()
    local r = camp.Residents.Resident1
    assert(r:GetAttribute("View") == "Tier1", r:GetAttribute("View"))
    assert(
        r.R15:GetAttribute("Torso") == "136833940463116" and r.R15:GetAttribute("LeftLeg") == "84780334363562"
    )
    assert(math.abs(r.R15:GetAttribute("OwnerHeight") - 4.5) < 0.01)
    assert(math.abs(r.R15:GetAttribute("HeightStuds") - 4.5) < 0.01)
    assert(math.abs(r.R15:GetScale() - 4.5 / 5.5) < 0.01)
    assert(
        tonumber(r.R15:GetAttribute("Skirt")) == runScript(scripts.Appearance).effective(me()).skirt
            and r.R15.Head.face.Transparency == 1
    )
end

assert(packets[p].mode == (cloud and "cloud" or "local"))
local C = runScript(rs.Shared.Config)
local P = runScript(rs.Shared.Placement)
local footprint = runScript(rs.Shared.Footprint)
local J = runScript(scripts.Journey)
local fake = { camp = camp }
function fake:point(x, z)
    return V(x, 0, z)
end
local bridges = {}
function fake:move(a, where)
    if where.X > 30 and where.X < 38 then
        local matched
        for _, z in C.BridgeZ do
            if math.abs(where.Z - z) < 1.56 then
                matched = z
            end
        end
        assert(matched, "timber carried off deck " .. tostring(where))
        if (a.pos.X <= 34 and where.X > 34) or (a.pos.X >= 34 and where.X < 34) then
            bridges[matched] = (bridges[matched] or 0) + 1
        end
    end
    a.pos = where
end
function fake:tree(i)
    return camp.Grove:FindFirstChild("Tree" .. i) ~= nil
end
local a = { pos = V(4, 0, 3) }
local function waitFake(dt)
    return dt
end
local function active()
    return true
end
local raw = { tents = {} }
for i, pt in C.Rest do
    local goal = V(pt[1], 0, pt[2])
    a.pos = V(C.Meeting[i][1], 0, C.Meeting[i][2])
    local hit = overlaps(camp, goal + V(0, 2.45, 0), V(1.4, 3.75, 1.4))
    local ok = J.walk(fake, a, goal, active, C, services.PathfindingService, world, waitFake)
    a.pos = V(C.Depot[1], 0, C.Depot[2])
    local depot = J.walk(fake, a, goal, active, C, services.PathfindingService, world, waitFake)
    assert(
        ok and not hit and depot and (a.pos - goal).Magnitude < 0.07,
        "rest " .. i .. " / " .. tostring(ok) .. " / " .. tostring(depot)
    )
    for j, other in C.Rest do
        if j ~= i then
            assert(P.dist(pt[1], pt[2], other) > 2.6)
        end
        assert(P.dist(pt[1], pt[2], C.Meeting[j]) > 2.25)
    end
end
print("PASS: six resting spaces reachable from meeting points and depot, separated from all spawn pads")
for i, pt in C.Gathering do
    a.pos = V(C.Rest[i][1], 0, C.Rest[i][2])
    local goal = V(pt[1], 0, pt[2])
    assert(not overlaps(camp, goal + V(0, 2.45, 0), V(1.4, 3.75, 1.4)), "dance blocked " .. i)
    assert(J.walk(fake, a, goal, active, C, services.PathfindingService, world, waitFake), "dance route " .. i)
    assert(
        J.walk(
            fake,
            a,
            V(C.Rest[i][1], 0, C.Rest[i][2]),
            active,
            C,
            services.PathfindingService,
            world,
            waitFake
        ),
        "return route " .. i
    )
end
print("PASS: six independent square-to-hearth round trips")
local probe = { RespectCanCollide = true, FilterDescendantsInstances = { camp.Glade } }
for _, z in C.BridgeZ do
    local hit = world:Raycast(V(34, 8, z), V(0, -11, 0), probe)
    assert(hit and hit.Instance.Name == "Bridge" and hit.Position.Y > 0.3 and hit.Position.Y < 0.46)
    assert(footprint(world, camp, V(0, 0, 0), C, P, 34, z, 0) == "Нужна сухая земля")
end
for _, xy in { { 34, -2 }, { -166, 0 }, { 157, 143 } } do
    assert(footprint(world, camp, V(0, 0, 0), C, P, xy[1], xy[2], 0) == "Нужна сухая земля")
end
print(
    "PASS: exported ground sampled on both banks. Deck heights, unsupported corners, creek and bridge construction rejected"
)
local fcount, walks = 0, 0
for i, loc in C.Trees do
    a.pos = V(4, 0, 3)
    local ok = J.perform(
        fake,
        a,
        { tree = i, step = "walk" },
        nil,
        active,
        C,
        services.PathfindingService,
        world,
        waitFake
    )
    local back = J.perform(
        fake,
        a,
        { tree = i, step = "carry" },
        nil,
        active,
        C,
        services.PathfindingService,
        world,
        waitFake
    )
    if ok and back then
        walks += 1
    else
        print("ROUTE", i, ok, back)
    end
end
local across = 0
for i, pt in C.Trees do
    if pt[1] > 38 then
        across += 2
    end
end
local total = 0
for _, z in C.BridgeZ do
    total += (bridges[z] or 0)
end
print("TRIPS", total, across, bridges[-46], bridges[10], bridges[54])
assert(total >= across, "a cross-river walk failed")
for _, z in C.BridgeZ do
    for _, s in { -1, 1 } do
        local traversals = bridges[z] or 0
        a.pos = V(34 - s * 9, 0, z)
        assert(J.walk(fake, a, V(34 + s * 9, 0, z), active, C, services.PathfindingService, world, waitFake))
        assert((bridges[z] or 0) > traversals, "did not cross expected bridge " .. z)
    end
end
print("PASS: cross-bank journeys use actual bridge corridors, five decks traversed both directions")
local plots = 0
for _, point in { { -93.35, -30.125 }, { 52.375, -6.5 }, { -38.75, 51.625 }, { 6.8125, -76.125 } } do
    for i = 0, 7 do
        local turn = i * 0.5
        local x, z = table.unpack(point)
        local err = P.site(C, raw, x, z, turn, { x, z + 10 })
            or footprint(world, camp, V(0, 0, 0), C, P, x, z, turn)
        a.pos = V(-13, 0, -3)
        local reached = not err
            and J.perform(
                fake,
                a,
                { step = "bring" },
                { x = x, z = z, turn = turn },
                active,
                C,
                services.PathfindingService,
                world,
                waitFake
            )
        if reached then
            plots += 1
        else
            print("REMOTE", x, z, turn, err, reached)
        end
    end
end
print("HEADLESS: setup and delivery at fractional sites", plots, "of 32")
assert(plots == 32, "check exported site clearance")
for k, v in testSites do
    for turn = 0, 3 do
        local x, z = table.unpack(v)
        local err = P.site(C, raw, x, z, turn, { 0, 14 })
            or footprint(world, camp, V(0, 0, 0), C, P, x, z, turn)
        if not err then
            local t = { x = x, z = z, turn = turn }
            a.pos = V(-13, 0, -3)
            local arrive = J.perform(
                fake,
                a,
                { step = "bring" },
                t,
                active,
                C,
                services.PathfindingService,
                world,
                waitFake
            )
            if arrive then
                fcount += 1
            else
                print("NO ARRIVAL", k, turn)
            end
        else
            print("PLOT", k, turn, err)
        end
    end
end
assert(walks == #C.Trees and fcount == #testSites * 4, "Route/plot regression")
print("HEADLESS: walk and carry", walks, "of", #C.Trees, "and plot rotations", fcount, "of", #testSites * 4)

touch(camp.Book.Touch)
row(1, "Призвать жительницу")
assert(#packets[p].residents == 1)
local id, age, shirt = me().id, me().age, me().look.shirt
checkRig()
print("PASS: simulated tap Book > summon, verified description matching using synthetic catalog response")
-- In this mode we take a separate, full client-led route. The only injected inputs are
-- user taps, elapsed time, character positions and service responses. No inventory edits.
if args[3] == "solstice" then
    local function choose(label)
        assert(root.Menu.Visible, "sheet missing for " .. label)
        local seen = {}
        for i = 1, 70 do
            local button = root.Menu.Choices:FindFirstChild("Row" .. i)
            if not button then
                break
            end
            if button.Text:sub(1, #label) == label then
                press(button)
                return
            end
            table.insert(seen, button.Text)
        end
        error("No action " .. label .. " in " .. root.Menu.Heading.Text .. " / " .. table.concat(seen, " ~ "))
    end
    local function dismiss()
        if root.Menu.Visible then
            press(root.Menu.Close)
        end
    end
    local function journal()
        dismiss()
        if root.Objective.Compass.Visible then
            press(root.Objective.Compass)
        end
        press(root.Objective.Journal)
    end
    local function walkTo(pt)
        dismiss()
        local v = V(pt.x, 3.8, pt.z)
        p.Character:PivotTo(CF(v))
        cam.CFrame = CF(v + V(0, 1.4, 0))
        tick(0.57)
        run.PreSimulation:fire(0.57)
    end
    local function pin(x, z)
        target = { Instance = camp.Glade.Meadow, Position = V(x, 0, z) }
        uis.TouchTapInWorld:fire(R.Vector2.new(164, 273), false)
        tick(0.14)
        run.PreSimulation:fire(0.14)
    end
    local function rejoin()
        local seq = packets[p].seq
        players.PlayerRemoving:fire(p)
        players.PlayerAdded:fire(p)
        tick(0.604)
        camp = world.Glade_123
        run.PreSimulation:fire(0.604)
        assert(packets[p].seq == seq, "snapshot lost")
    end
    local tray = root.Toolbox
    local sites = { { 10.25, 12.125 }, { -12.25, 13.125 }, { 7, 25 }, { -9, 26 }, { -22, 31 } }
    local function plan(k)
        journal()
        choose("Постройки")
        local kind = C.BuildList[k]
        choose(C.Buildings[kind].label)
        assert(tray.Visible, "no ghost for " .. kind .. " / " .. tostring(root.Toast.Text))
        local ghost = world.LocalTentPreview
        assert(ghost:GetAttribute("Design") == kind and ghost.Canvas)
        assert(#ghost:GetDescendants() >= 80)
        if k == 2 then
            press(tray.Tool3)
            press(tray.Tool3)
        end
        pin(sites[k][1], sites[k][2])
        assert(tray.Tool4.Text == "В план", "plot " .. kind .. " / " .. tray.Target.Text)
        local seq = packets[p].seq
        press(tray.Tool4)
        assert(packets[p].seq == seq + 1, "plan denied " .. kind .. " / " .. root.Toast.Text)
    end
    local function craftSteps()
        local a = camp.Residents.Resident1
        return a:GetAttribute("Action")
    end
    -- Real menu callbacks, with catalog assembly simulated. Preserve outfit, age, original roll.
    local originalHair = me().look.hair
    choose("Гардероб")
    choose("Другая причёска")
    assert(me().style.hair ~= originalHair and me().look.hair == originalHair)
    rejoin()
    assert(me().style.hair ~= originalHair and me().age == age)
    tick(6.6)
    touch(camp.Residents.Resident1.R15.Head)
    choose("Гардероб")
    choose("Вернуть причёску")
    assert(me().style == nil and me().look.hair == originalHair)
    print("PASS: hair change and restoration through real wardrobe callbacks including rejoin")
    local HUD = runScript(rs.Shared.Hud)
    local function atlasTest()
        journal()
        choose("Карта и маршруты")
        local menu = root.Menu
        local list = menu.Choices
        local atlas = list.Atlas
        assert(atlas.You and atlas.River and list.Row1.Position.Y.Offset >= HUD.AtlasHeight)
        for i = 1, 5 do
            assert(atlas["Bridge" .. i])
        end
        for _, dimensions in
            {
                { 300, 530 },
                { 320, 510 },
                { 360, 688 },
                { 393, 764 },
                { 412, 800 },
                { 480, 261 },
                { 580, 285 },
                { 712, 314 },
                { 852, 357 },
                { 1280, 660 },
            }
        do
            local w, h = table.unpack(dimensions)
            root.AbsoluteSize = R.Vector2.new(w, h)
            root:GetPropertyChangedSignal("AbsoluteSize"):fire()
            assert(menu.Size.X.Offset <= w - 20 and menu.Size.Y.Offset <= h - 16)
            local aw = menu.Size.X.Offset + list.Size.X.Offset + atlas.Size.X.Offset
            local ah = atlas.Size.Y.Offset
            local markers = {}
            for _, pin in HUD.Pins do
                local b = atlas["Pin" .. pin[1]]
                local x, y = b.Position.X.Scale * aw, b.Position.Y.Scale * ah
                assert(
                    b.Size.X.Offset >= 48
                        and b.Size.Y.Offset >= 48
                        and x >= 24
                        and y >= 24
                        and x <= aw - 24
                        and y <= ah - 24
                )
                for _, pos in markers do
                    assert(
                        math.abs(pos[1] - x) >= 48 or math.abs(pos[2] - y) >= 48,
                        "overlapping touch target " .. b.Name .. " / " .. pos[3]
                    )
                end
                table.insert(markers, { x, y, b.Name })
            end
            assert(#markers == 10 and list.Row1.Size.Y.Offset >= 48)
        end
        root.AbsoluteSize = R.Vector2.new(360, 675)
        root:GetPropertyChangedSignal("AbsoluteSize"):fire()
        -- A sync during a press must not replace buttons that haven't changed.
        local kept = list.Row1
        local oldEvent = kept.Activated
        list.CanvasPosition = R.Vector2.new(0, 135)
        rs.CampRequest:FireServer({ op = "sync" })
        assert(list.Row1 == kept and list.Atlas == atlas and list.CanvasPosition.Y == 135)
        local view = cam.CFrame
        press(atlas.Pin12)
        assert(root.Objective.Compass.Visible and root.Objective.Compass.Text:find("Зимние ворота"))
        assert(cam.CFrame == view and root.Objective.Compass.Text:find("мосту"))
        press(root.Objective.Compass)
        journal()
        oldEvent:fire()
        assert(
            root.Menu.Visible and not root.Objective.Compass.Visible,
            "stale button executed on another page"
        )
        dismiss()
    end
    atlasTest()
    print(
        "PASS: in-place mobile atlas, 10 x 10 touch zones, 5 bridges, durable row/scroll on sync and stale tap rejection"
    )
    for k = 1, 5 do
        plan(k)
    end
    local submitted = packets[p].seq
    assert(#packets[p].orders + #packets[p].tents == 5)
    local saw, berry, mix, basket, interrupt = false, false, false, false, false
    waitUntil(540, function()
        local action = craftSteps()
        if action == "saw" then
            saw = true
            assert(
                camp.Residents.Resident1.Saw.Blade and camp.Construction[me().job.tent]:GetAttribute("Working")
            )
        end
        if action == "gather" then
            berry = true
        end
        if action == "mix" then
            mix = true
            assert(camp.Residents.Resident1.Spoon.Scoop)
        end
        if action == "basket" then
            local cargo = camp.Residents.Resident1.Log
            assert(cargo and cargo:GetAttribute("Goods"))
            local kind = cargo:GetAttribute("Goods")
            assert(cargo:FindFirstChild(({ berry = "Currant", pie = "Crust", plank = "Plank" })[kind]))
            for _, piece in cargo:GetChildren() do
                assert(
                    not piece.Anchored
                        and not piece.CanCollide
                        and not piece.CanQuery
                        and piece.Binding.Part0 == cargo
                )
            end
            basket = true
            if not interrupt then
                local before = packets[p].plank
                local token = me().job.token
                rejoin()
                assert(me().job.token == token and packets[p].plank == before, "double credit")
                interrupt = true
            end
        end
        local data = packets[p]
        return #data.tents == 5
            and data.tents[5].stage == 3
            and data.plank >= 6
            and data.berry >= 6
            and data.pie >= 4
            and not me().job
    end)
    assert(saw and berry and mix and basket and interrupt, "missing poses")
    assert(packets[p].seq == submitted and #packets[p].orders == 0)
    local mill
    for _, t in packets[p].tents do
        local m = camp.Construction[t.id]
        assert(m:GetAttribute("Design") == (t.kind or "tent") and m.Frame and m.Canvas)
        if t.kind == "mill" then
            mill = t.id
        end
    end
    print(
        "PASS: 5 native plan previews via Journal -> taps -> one autonomous builder -> 3 production lines -> hall, reconnect during loaded return; simulated seconds",
        math.floor(clock)
    )
    local function inventory()
        journal()
        choose("Склад и производство")
    end
    inventory()
    choose("Только стройка")
    assert(packets[p].policy == "orders")
    choose("Лесопилка")
    choose("Пауза после партии")
    assert(camp.Construction[mill]:GetAttribute("Paused"))
    choose("Лесопилка")
    choose("Перенести")
    local balance = packets[p].wood
    pin(-12.5, 13.05)
    assert(tray.Tool4.Text == "Сюда", "overlap with own building " .. tray.Target.Text)
    press(tray.Tool4)
    assert(packets[p].tents[2].x == -12.5 and packets[p].tents[2].turn == 0 and packets[p].wood == balance)
    print("PASS: free turn and 0.25-stud correction of a paid building on its own footprint")
    inventory()
    choose("Лесопилка")
    choose("Перенести")
    pin(-31.3, 24.5)
    assert(
        tray.Tool4.Text == "Занято" and tray.Target.Text:find("постройка"),
        "occupied site should be blocked"
    )
    pin(-33, 24.5)
    assert(tray.Tool4.Text == "Сюда", tray.Target.Text)
    local wood = packets[p].wood
    press(tray.Tool4)
    local moved = false
    for _, t in packets[p].tents do
        if t.id == mill and t.x == -33 then
            moved = true
        end
    end
    assert(moved and packets[p].wood == wood, "relocation failed")
    inventory()
    choose("Лесопилка")
    choose("Продолжить")
    assert(not camp.Construction[mill]:GetAttribute("Paused"))
    choose("Для ярмарки")
    assert(packets[p].policy == "fair")
    dismiss()
    waitUntil(325, function()
        local data = packets[p]
        return data.plank >= 12 and data.pie >= 8 and data.berry >= 12 and not me().job
    end)
    print("PASS: tap production controls, pause / move / resume a paid sawmill, double fair reserves")
    journal()
    choose("Фонари и сани")
    choose("Мельница")
    assert(root.Objective.Compass.Visible)
    press(root.Objective.Compass)
    for i, point in C.Stations do
        walkTo(point)
        assert(root.Primary.Text == "Зажечь фонарь", root.Primary.Text)
        if i == 2 then
            touch(camp.Festival.Station2.Beacon)
        else
            press(root.Primary)
        end
        choose("Зажечь  ·")
        assert(packets[p].lights[i] and camp.Festival["Station" .. i]:GetAttribute("Lit"), root.Toast.Text)
        if i == 1 then
            local blade = camp.Festival.Station1.Rotor.Blade
            local here = blade.CFrame
            tick(0.19)
            run.PreSimulation:fire(0.19)
            assert((here.Position - blade.CFrame.Position).Magnitude > 0.02, "windmill remained still")
            choose("На санях  ·  Книга")
            assert(math.abs(p.Character.HumanoidRootPart.CFrame.Z - C.Spawn[2]) < 0.2, root.Toast.Text)
            tick(2.2)
            journal()
            choose("Фонари и сани")
            choose("На санях  ·  Мельница")
            assert(math.abs(p.Character.HumanoidRootPart.CFrame.X - point.x) < 0.2, root.Toast.Text)
        end
    end
    walkTo(C.FestivalPoint)
    press(root.Primary)
    choose("Зажечь ёлку")
    assert(packets[p].fete and camp:GetAttribute("Theme") == 2)
    assert(camp.Festival.StarSquare.CrownLight.Transparency == 0)
    dismiss()
    waitUntil(35, function()
        return craftSteps() == "dance"
    end)
    local sky = camp.LocalAurora
    assert(sky.Band1.Enabled and sky.Band2.Enabled and sky.Band3.Enabled)
    local oldCurve = sky.Band1.CurveSize0
    tick(0.45)
    run.PreSimulation:fire(0.45)
    assert(oldCurve ~= sky.Band1.CurveSize0)
    services.GuiService.ReducedMotionEnabled = true
    tick(0.64)
    run.PreSimulation:fire(0.64)
    assert(not sky.Band1.Enabled and not camp.Festival.LocalSnow.Flakes.Enabled)
    local function countLights()
        local count = 0
        for _, o in camp:GetDescendants() do
            if o:IsA("PointLight") and o.Enabled then
                count += 1
            end
        end
        return count
    end
    assert(countLights() <= 4, "reduced light budget")
    services.GuiService.ReducedMotionEnabled = false
    for _ = 1, 23 do
        run.RenderStepped:fire(1 / 20)
    end
    tick(0.65)
    run.PreSimulation:fire(0.65)
    assert(not sky.Band2.Enabled and camp.Festival.LocalSnow.Flakes.Rate == 21 and countLights() <= 6)
    for _ = 1, 70 do
        run.RenderStepped:fire(1 / 60)
    end
    tick(0.68)
    run.PreSimulation:fire(0.68)
    assert(sky.Band2.Enabled and camp.Festival.LocalSnow.Flakes.Rate == 52 and countLights() <= 12)
    print("PASS: 3 local aurora bands, reduced motion and simulated low/normal rate light caps 4/6/12")
    for _, site in packets[p].tents do
        if site.kind == "lodge" then
            for i = 1, 3 do
                assert(camp.Construction[site.id].Canvas["Seal" .. i].Material == E.Material.Neon)
            end
        end
    end
    local experience = packets[p].revision
    local foot = camp.Residents.Resident1.Marker.CFrame.Position
    assert(math.abs(foot.X - C.Gathering[1][1]) < 0.2)
    tick(1.5)
    assert(packets[p].revision == experience and not me().job)
    print("PASS: autonomous festival visit and dance without extra data mutations")
    walkTo(C.Post)
    press(root.Primary)
    assert(root.Menu.Heading.Text:find("Почта"))
    for i, point in C.Presents do
        walkTo(point)
        touch(camp.Festival["Mail" .. i].Envelope)
        choose("Прочесть")
        assert(packets[p].presents[i] and not camp.Festival:FindFirstChild("Mail" .. i))
    end
    walkTo(C.Fair)
    press(root.Primary)
    for i = 1, 3 do
        choose("Отдать")
        assert(packets[p].trades == i, root.Toast.Text)
    end
    choose("Награда")
    local bulb = camp.Festival.BellsMarket.Fairy
    local previous = bulb.Color
    choose("Лунный лёд")
    assert(packets[p].theme == 4 and bulb.Color ~= previous, "lamp color did not change")
    local initialColor = camp.Store.Pane1.Color
    journal()
    choose("Просьбы жительниц")
    choose(me().name)
    assert(root.Menu.Meta.Text == C.Wishes[1].ask)
    choose("К цели")
    assert(root.Objective.Compass.Text:find("витраж"))
    walkTo(C.Window)
    assert(root.Primary.Text == "Лунный витраж")
    press(root.Primary)
    choose(me().name)
    local before = packets[p].plank
    choose("Помочь")
    assert(packets[p].plank == before - 2 and packets[p].wishes[1] and camp.Store.Pane1.Color ~= initialColor)
    assert(root.Menu.Meta.Text == C.Wishes[1].reply and camp.Store.Garnet1.Transparency == 0)
    print("PASS: wish from Journal, route to granary, audited debit, thanks and stained glass update")
    dismiss()
    local zone = camp.Festival.WinterChapel
    zone.Parent = nil
    tick(0.61)
    run.PreSimulation:fire(0.61)
    zone.Parent = camp.Festival
    tick(0.61)
    run.PreSimulation:fire(0.61)
    print("PASS: streamed landmark reattachment, lit windmill moves and market bulbs change color")
    rejoin()
    assert(packets[p].fete and packets[p].trades == 3 and packets[p].theme == 4)
    assert(
        packets[p].wishes[1] and camp.Store:GetAttribute("Wishes") == 1 and camp.Store.Garnet1.Transparency == 0
    )
    assert(camp:GetAttribute("Theme") == 4 and not camp.Festival:FindFirstChild("Mail1"))
    assert(camp.Festival.Station1:GetAttribute("Lit") and camp.Festival.Station3:GetAttribute("Lit"))
    assert(me().id == id)
    print(
        "PASS: navigation, three beacons, two sleigh transfers, festival, three letters, three market orders, unlocked theme and final rejoin through embedded scripts."
    )
    -- Fill the second half of the Book via the same UI and server as one inhabitant.
    walkTo(C.Home)
    for i = 2, C.MaxResidents do
        touch(camp.Book.Touch)
        choose("Призвать жительницу")
        assert(#packets[p].residents == i and camp.Residents["Resident" .. i]:FindFirstChild("R15"))
        choose(if i == 6 then "Лес  ·" else "Мастерские  ·")
    end
    local function fullShelves()
        local data = packets[p]
        for _, worker in data.residents do
            if worker.job then
                return false
            end
        end
        return data.wood >= C.StockTarget and data.plank >= 12 and data.berry >= 12 and data.pie >= 8
    end
    waitUntil(370, fullShelves)
    walkTo(C.Window)
    local savedAppearances = {}
    for i, r in packets[p].residents do
        local rig = camp.Residents["Resident" .. i].R15
        local height = rig:GetAttribute("HeightStuds")
        assert(height and math.abs(height - camp:GetAttribute("PlayerHeight")) < 0.01)
        savedAppearances[i] = { r.id, r.look.hair, r.look.dress, r.look.eyes }
        if i > 1 then
            dismiss()
            press(root.Primary)
            choose(r.name .. "  ·")
            choose("Помочь")
            assert(camp.Store:GetAttribute("Wishes") == i, root.Toast.Text)
            assert(camp.Store["Garnet" .. i].Transparency == 0)
        end
    end
    choose("Все просьбы")
    choose("Рубиновые огни")
    choose("Рубиновые огни")
    assert(packets[p].theme == 5, root.Toast.Text)
    waitUntil(220, fullShelves)
    rejoin()
    assert(camp.Store:GetAttribute("Wishes") == 6 and packets[p].theme == 5)
    for i, r in packets[p].residents do
        local key = savedAppearances[i]
        assert(r.id == key[1] and r.look.hair == key[2] and r.look.dress == key[3] and r.look.eyes == key[4])
    end
    print(
        "PASS: 6 residents summoned via Book, mixed jobs, resupply, 6 unique favors, full rose window, fifth palette, persistent identities"
    )
    walkTo(C.FestivalPoint)
    local function crowdCount()
        local count = 0
        for _, a in camp.Residents:GetChildren() do
            if a:GetAttribute("Action") == "dance" then
                count += 1
            end
        end
        return count
    end
    waitUntil(34, function()
        return crowdCount() == C.MaxResidents
    end)
    local beforeDance = camp.Residents.Resident2.R15.UpperTorso.RightShoulder.Transform
    for k = 1, 10 do
        tick(0.05)
        run.PreSimulation:fire(0.05)
    end
    assert(camp.Residents.Resident2.R15.UpperTorso.RightShoulder.Transform ~= beforeDance)
    walkTo(C.Home)
    waitUntil(28, function()
        for _, a in camp.Residents:GetChildren() do
            if a:GetAttribute("Action") ~= "warm" then
                return false
            end
        end
        return true
    end)
    print("PASS: six simultaneous party guests, arm motion and full group return when leaving square")
    -- Export only native geometry produced by this exact offline playthrough, for an external renderer.
    -- Deliberately exclude test doubles, named players, rigs, UI, server code and save records.
    if args[4] == "snapshot" then
        local state = camp:Clone()
        state.Name = "FestivalAfterPlay"
        state.Residents:Destroy()
        if state:FindFirstChild("LocalAurora") then
            state.LocalAurora:Destroy()
        end
        for _, v in state:GetDescendants() do
            if v:IsA("BillboardGui") then
                v:Destroy()
            end
        end
        state:SetAttribute("Owner", nil)
        for _, node in state:GetDescendants() do
            assert(
                not node:IsA("LuaSourceContainer") and not node:IsA("Humanoid") and not node:IsA("BillboardGui")
            )
        end
        fs.writeFile("build/Evening.rbxmx", R.serializeModel({ state }, true))
        print(
            "PASS: exported sanitized post-play model from embedded server, five paid buildings, no mock avatars"
        )
    end
    players.PlayerRemoving:fire(p)
    shutdown()
    print(
        "PASS: complete mobile controller scenario, simulated services and inputs only, no Studio or real phone."
    )
    return
end

press(root.Menu.Close)
press(root.Objective.Roster)
row(3, "Проверка")
assert(root.Menu.Heading.Text == "Solstice  ·  0.1.3  ·  v3", root.Menu.Heading.Text)
print("PASS: Solstice 0.1.3 and profile version v3 displayed through the live menu code")
row(2, "Убрать снег")
assert(not camp.Festival.LocalSnow.Flakes.Enabled)
local stowed = camp.Book.Prism.CFrame
local buttonHit = camp.Book.Touch.CFrame
local chain = camp.Festival.WinterChapel.Chain.CFrame
tick(0.3)
run.PreSimulation:fire(0.3)
assert(camp.Book.Prism.CFrame == stowed)
row(2, "Включить снег")
assert(camp.Festival.LocalSnow.Flakes.Enabled)
tick(0.27)
run.PreSimulation:fire(0.27)
assert(
    (camp.Book.Prism.CFrame.Position - stowed.Position).Magnitude > 0.001
        and buttonHit == camp.Book.Touch.CFrame
)
local cameraHome = cam.CFrame
cam.CFrame = CF(72, 5, -44)
tick(0.78)
run.PreSimulation:fire(0.78)
assert(camp.Festival.WinterChapel.Chain.CFrame ~= chain and not camp.Hearth.Hot.Glow.Enabled)
cam.CFrame = cameraHome
tick(0.78)
run.PreSimulation:fire(0.78)
assert(camp.Hearth.Hot.Glow.Enabled)
print(
    "PASS: nearby flicker, floating sigil, bell sway, distant point light culling, static mode and book hitbox"
)
row(1, "Скрыть")
assert(not root.Visible)
uis.TouchTapInWorld:fire(R.Vector2.new(80, 132), false)
assert(root.Visible)
print("PASS: tap to hide and restore HUD without altering the camera")
local heading = cam.CFrame
press(root.Objective.Roster)
row(4, "Маршруты")
row(6, "Часовня")
local compass = root.Objective.Compass
assert(compass.Visible and compass.Text:find("Часовня") and compass.Text:find("мосту"))
assert(not root.Objective.Title.Visible and cam.CFrame == heading)
press(compass)
assert(not compass.Visible and root.Objective.Title.Visible)
print("PASS: mobile route to chapel through bridge, dismiss with no camera snap, toggle local snow")
touch(camp.Residents.Resident1.R15.Head)
row(4, "Разово")
assert(root.Toolbox.Visible)
touch(camp.Grove.Tree1.Trunk)
press(root.Toolbox.Tool4)
assert(state() == "walk")
waitUntil(8, step("chop"))
assert(camp.Residents.Resident1.Axe.Blade.Grip.Part1 ~= nil)
waitUntil(6, step("carry"))
assert(camp.Grove.Tree1.Trunk.Transparency == 1 and packets[p].wood == 0)
assert(camp.Residents.Resident1.Log)
waitUntil(12, step("deposit"))
assert(packets[p].wood == 0)
waitUntil(3, step("idle"))
assert(
    packets[p].wood == 4
        and #camp.Stock:GetChildren() == 4
        and root.Primary.Text == "Поставить палатку"
)
print("PASS: NPC reaches Tree1, harvest, log carried, deposit +4 once. Obstructed casts:", blocks)
press(root.Primary)
local tray = root.Toolbox
assert(tray.Visible and world:FindFirstChild("LocalTentPreview"))
press(tray.Tool3)
assert(tray.Target.Text:find("45°", 1, true) or tray.Tool4.Text == "Занято")
press(tray.Tool3)
assert(tray.Target.Text:find("90°", 1, true), tray.Target.Text)
press(tray.Tool4)
assert(
    #packets[p].tents == 1 and packets[p].tents[1].turn == 1 and packets[p].wood == 0,
    tostring(root.Toast.Text)
)
local tentID = packets[p].tents[1].id
waitUntil(13, step("base"))
assert(camp.Construction[tentID].Base and camp.Residents.Resident1.Mallet)
waitUntil(6, step("frame"))
assert(camp.Construction[tentID].Frame)
waitUntil(6, step("idle"))
assert(camp.Construction[tentID].Canvas and packets[p].tents[1].stage == 3)
print("PASS: rotation, material debit, foundation, frame, finished tent")
local guest = newUser(456)
players.PlayerAdded:fire(guest)
tick(0.4)
assert(packets[guest] and packets[guest].wood == 0 and #packets[guest].tents == 0)
assert(packets[guest].origin ~= packets[p].origin)
rs.CampRequest.OnServerEvent:fire(guest, { id = id, seq = 1, op = "log", tree = 2 })
assert(packets[guest].result == false and #packets[p].tents == 1)
players.PlayerRemoving:fire(guest)
p.Character.Humanoid.Died:fire()
tick(2.8)
assert(p.CameraMode == E.CameraMode.LockFirstPerson and #packets[p].residents == 1)
players.PlayerRemoving:fire(p)
assert(not world:FindFirstChild("Glade_123"))
players.PlayerAdded:fire(p)
tick(0.5)
run.PreSimulation:fire(0.5)
camp = world.Glade_123
assert(me().id == id and me().age == age and me().look.shirt == shirt)
assert(camp.Construction[tentID].Canvas and packets[p].tents[1].stage == 3 and packets[p].trees[1] == 1)
checkRig()
print("PASS: guest isolated, death/respawn, in-memory rejoin restores appearance, timber and construction")
local av = runScript(scripts.Avatar)
local app = runScript(scripts.Appearance)
for _, mode in { "body", "skirt", "offline" } do
    avatarMode = mode
    local rig = av.build(app, me(), players, 1)
    assert(not rig, mode)
end
avatarMode = "ok"
local before = packets[p].seq
denyWalk = true
rs.CampRequest.OnServerEvent:fire(p, { op = "log", id = id, tree = 2, seq = before + 1 })
tick(0.7)
assert(packets[p].seq == before + 1 and not me().job and packets[p].trees[2] == 0)
denyWalk = false
camp.Grove.Tree2:Destroy()
rs.CampRequest.OnServerEvent:fire(p, { op = "log", id = id, tree = 2, seq = before + 2 })
assert(packets[p].result == false and packets[p].seq == before + 1)
print("PASS: wrong body, missing skirt, catalog failure, blocked route and removed target rejected")
avatarMode = "offline"
rs.CampRequest.OnServerEvent:fire(p, { op = "summon", seq = packets[p].seq + 1 })
tick(0.5)
if #packets[p].residents < 2 then
    rs.CampRequest.OnServerEvent:fire(p, { op = "summon", seq = packets[p].seq + 1 })
    tick(0.5)
end
assert(camp.Residents.Resident2:GetAttribute("View") == "Marker")
local pendingID = packets[p].residents[2].id
players.PlayerRemoving:fire(p)
avatarMode = "ok"
players.PlayerAdded:fire(p)
tick(0.6)
assert(
    packets[p].residents[2].id == pendingID
        and world.Glade_123.Residents.Resident2:GetAttribute("View") == "Tier1"
)
print("PASS: marker while catalog unavailable; same saved resident on retry")
camp = world.Glade_123
run.PreSimulation:fire(0.45)
assert(camp.Festival.LocalSnow.Flakes.Enabled)
checkRig()
local function pin(x, z)
    target = { Instance = camp.Glade.Meadow, Position = V(x, 0, z) }
    uis.TouchTapInWorld:fire(R.Vector2.new(164, 273), false)
    tick(0.06)
    run.PreSimulation:fire(0.06)
end
local function plan(x, z, turn)
    touch(camp.Residents.Resident1.R15.Head)
    row(1, "Палатка")
    assert(tray.Visible)
    press(tray.Tool2)
    assert(tray.Tool2.Text == "Закрепить")
    local before = packets[p].seq
    pin(34, 10)
    press(tray.Tool4)
    assert(packets[p].seq == before and tray.Visible, "water should be rejected")
    pin(x, z)
    for _ = 1, turn * 2 do
        press(tray.Tool3)
    end
    assert(tray.Tool2.Text == "Прицел" and tray.Tool4.Text == "В план", tray.Target.Text)
    press(tray.Tool4)
    assert(packets[p].seq == before + 1 and me().role == "builder", tostring(root.Toast.Text))
end
plan(-12.25, 13.125, 1)
local q = packets[p].orders[1]
assert(q and q.x == -12.25 and q.z == 13.125 and q.turn == 1 and camp.Construction[q.id].Flag)
assert(me().job and me().job.type == "log" and me().job.token < 0)
local current = me().job.token
plan(-9.125, 26.125, 2)
assert(#packets[p].orders == 2 and me().job.token == current, "new plan must not interrupt current work")
local second = packets[p].orders[2].id
press(root.Objective.Roster)
row(1, "Очередь")
row(4, "В начало")
assert(packets[p].orders[1].id == second)
press(root.Menu.Close)
local done = packets[p].seq
players.PlayerRemoving:fire(p)
players.PlayerAdded:fire(p)
tick(0.6)
camp = world.Glade_123
run.PreSimulation:fire(0.6)
assert(me().role == "builder" and #packets[p].orders == 2)
assert(me().job.token == current)
local stage = camp.Residents.Resident1.R15.UpperTorso.Waist.Transform
waitUntil(50, function()
    return #packets[p].tents == 2 and packets[p].tents[2].stage == 3
end)
assert(packets[p].tents[2].id == second and camp.Construction[second].Canvas)
assert(camp.Residents.Resident1.R15.UpperTorso.Waist.Transform ~= stage)
waitUntil(55, function()
    return #packets[p].tents == 3 and packets[p].tents[3].stage == 3
end)
assert(packets[p].seq == done and #packets[p].orders == 0 and packets[p].wood == 0 and state() == "idle")
assert(camp.Construction[q.id].Canvas and not camp.Construction[q.id]:FindFirstChild("Flag"))
print(
    "PASS: world tap + aim, water blocked, fractional positions, order priority, reconnect during work, two autonomous builds"
)
touch(camp.Residents.Resident1.R15.Head)
row(2, "Лес")
assert(me().role == "wood" and me().job)
waitUntil(40, function()
    return packets[p].wood >= 8 and me().job ~= nil
end)
touch(camp.Residents.Resident1.R15.Head)
row(3, "Отдых")
assert(not me().role)
waitUntil(40, step("idle"))
local wood = packets[p].wood
tick(2.6)
assert(wood >= 12 and packets[p].wood == wood and state() == "idle")
players.PlayerRemoving:fire(p)
players.PlayerAdded:fire(p)
tick(0.6)
camp = world.Glade_123
assert(not me().role and #packets[p].tents == 3 and packets[p].wood == wood)
checkRig()
print(
    "PASS: player-relative R15 scale, held tools, animated synthetic rig, continuous logging, stop after shift, final rejoin"
)
local original = me().look.dress
local firstStyle = if original == "A01" then "W01" else "A01"
local function change()
    touch(camp.Residents.Resident1.R15.Head)
    row(5, "Гардероб")
    row(1, if original == "A01" then "Хвойный" else "Чёрное")
end
local originalRig = camp.Residents.Resident1.R15
avatarMode = "offline"
change()
assert(not me().outfit and originalRig == camp.Residents.Resident1.R15)
avatarMode = "ok"
press(root.Menu.Close)
tick(6.2)
change()
assert(me().outfit == firstStyle and me().id == id and me().look.dress == original and me().age == age)
assert(
    originalRig ~= camp.Residents.Resident1.R15
        and camp.Residents.Resident1.R15:GetAttribute("Dress") == firstStyle
)
players.PlayerRemoving:fire(p)
players.PlayerAdded:fire(p)
tick(0.6)
camp = world.Glade_123
checkRig()
assert(me().outfit == firstStyle and camp.Residents.Resident1.R15:GetAttribute("Dress") == firstStyle)
touch(camp.Residents.Resident1.R15.Head)
row(5, "Гардероб")
row(1, "Вернуть")
assert(not me().outfit and original == camp.Residents.Resident1.R15:GetAttribute("Dress"))
print(
    "PASS: wardrobe rollback on catalog failure, verified override, persistent identity, restore first outfit"
)
waitUntil(26, function()
    return camp.Residents.Resident1:GetAttribute("Action") == "warm"
end)
local resting = packets[p].wood
-- The first few choices are temporarily unreachable. The unchanged persistent role
-- must move to another tree and finish without a second request.
denyWalk = true
touch(camp.Residents.Resident1.R15.Head)
row(2, "Лес")
assert(me().role == "wood" and camp.Residents.Resident1:GetAttribute("Action") ~= "warm")
tick(1.97)
assert(packets[p].wood == resting and me().role == "wood")
local resumeSeq = packets[p].seq
denyWalk = false
waitUntil(48, function()
    return packets[p].wood >= resting + 4
end)
assert(packets[p].seq == resumeSeq)
print(
    "PASS: hearth rest, wake on assignment, blocked choices, automatic new route and next delivery without a second tap"
)
players.PlayerRemoving:fire(p)
if cloud then
    local guest7 = newUser(789)
    players.PlayerAdded:fire(guest7)
    tick(0.35)
    local record = assert(packets[guest7])
    assert(
        record.wood == 4
            and #record.tents == 1
            and record.tents[1].stage == 2
            and record.residents[1].job.step == "frame"
    )
    assert(record.residents[2].job and record.residents[2].look.dress == "A02")
    players.PlayerRemoving:fire(guest7)
    players.PlayerAdded:fire(guest7)
    tick(18)
    local after = packets[guest7]
    assert(
        #after.tents == 1 and after.tents[1].stage == 3 and after.wood == 8,
        "debit, delivery or build duplicated"
    )
    assert(not after.residents[1].job and not after.residents[2].job)
    assert(world.Glade_789.Construction.T6.Canvas)
    players.PlayerRemoving:fire(guest7)
    players.PlayerAdded:fire(guest7)
    tick(0.5)
    after = packets[guest7]
    assert(
        after.wood == 8
            and after.residents[1].look.dress == "A01"
            and after.residents[1].age == 15
            and after.residents[2].age == 24
    )
    assert(
        reads7 == 1 and legacy.state.schema == 1 and legacy.state.tents[1].stage == 2 and legacy.state.wood == 4
    )
    assert(mockData["glade/789"].state.schema == 3 and mockData["glade/789"].state.wood == 8)
    players.PlayerRemoving:fire(guest7)
    print(
        "PASS: embedded Winter server imported #7 paid frame + carry, interrupted, resumed, finished, rejoined. Legacy read only once, 8 wood."
    )
end
shutdown()
assert((cloud and calls > 0) or (not cloud and calls == 0))
print("PASS: mode and simulated DataStore calls", if cloud then "test store" else "studio", calls)
print("PASS: local vertical slice. Physics, visual fit, data service, devices NOT TESTED.")
