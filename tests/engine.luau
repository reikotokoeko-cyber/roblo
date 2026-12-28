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
        assert(name == "Geroi_Camp_Winter_02")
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
method("Instance", "GetPropertyChangedSignal", function()
    return signal()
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
                out ..= t.id .. "/" .. t.stage .. ";"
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
for _, n in { "CFrame", "Vector3", "Vector2", "Color3", "UDim", "UDim2" } do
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
local probe = { RespectCanCollide = true, FilterDescendantsInstances = { camp.Glade } }
for _, z in C.BridgeZ do
    local hit = world:Raycast(V(34, 8, z), V(0, -11, 0), probe)
    assert(hit and hit.Instance.Name == "Bridge" and hit.Position.Y > 0.3 and hit.Position.Y < 0.46)
    assert(footprint(world, camp, V(0, 0, 0), C, P, 34, z, 0) == "Нужна сухая земля")
end
for _, xy in { { 34, -2 }, { -121, 0 }, { 103, 95 } } do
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
local total = (bridges[10] or 0) + (bridges[-46] or 0) + (bridges[54] or 0)
print("TRIPS", total, across, bridges[-46], bridges[10], bridges[54])
assert(total >= across, "a cross-river walk failed")
for _, z in C.BridgeZ do
    for _, s in { -1, 1 } do
        a.pos = V(34 - s * 9, 0, z)
        assert(J.walk(fake, a, V(34 + s * 9, 0, z), active, C, services.PathfindingService, world, waitFake))
    end
end
print("PASS: cross-bank journeys use actual bridge corridors, 3 decks traversed both directions")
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
press(root.Menu.Close)
press(root.Objective.Roster)
row(3, "Проверка")
assert(root.Menu.Heading.Text == "Winter  ·  0.1.2  ·  v2", root.Menu.Heading.Text)
print("PASS: Winter 0.1.2 and profile version v2 displayed through the live menu code")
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
    assert(mockData["glade/789"].state.schema == 2 and mockData["glade/789"].state.wood == 8)
    players.PlayerRemoving:fire(guest7)
    print(
        "PASS: embedded Winter server imported #7 paid frame + carry, interrupted, resumed, finished, rejoined. Legacy read only once, 8 wood."
    )
end
shutdown()
assert((cloud and calls > 0) or (not cloud and calls == 0))
print("PASS: mode and simulated DataStore calls", if cloud then "test store" else "studio", calls)
print("PASS: local vertical slice. Physics, visual fit, data service, devices NOT TESTED.")
