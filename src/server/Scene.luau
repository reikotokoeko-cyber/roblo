local Scene = {}
local function obj(cl, parent, name)
    local o = Instance.new(cl)
    o.Name = name
    o.Parent = parent
    return o
end
local function part(parent, n, cf, size, r, g, b, mat)
    local p = Instance.new("Part")
    p.Name = n
    p.Size = size
    p.CFrame = cf
    p.Color = Color3.fromRGB(r, g, b)
    p.Material = mat or Enum.Material.Wood
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.Parent = parent
    return p
end
local function caption(parent, base, h)
    local board = obj("BillboardGui", parent, "Label")
    board.Adornee = base
    board.Size = UDim2.fromOffset(165, 44)
    board.StudsOffsetWorldSpace = Vector3.new(0, h, 0)
    board.MaxDistance = 35
    board.AlwaysOnTop = false
    board.LightInfluence = 0
    local t = obj("TextLabel", board, "Status")
    t.Size = UDim2.fromScale(1, 1)
    t.TextColor3 = Color3.fromRGB(255, 241, 211)
    t.BackgroundColor3 = Color3.fromRGB(31, 24, 39)
    t.BackgroundTransparency = 0.18
    t.TextSize = 15
    t.Font = Enum.Font.GothamMedium
    t.TextWrapped = true
    obj("UICorner", t, "Curve").CornerRadius = UDim.new(0, 10)
    return t
end
local function pose(a)
    local feet = a.pos + Vector3.new(0, a.rise or 0, 0)
    local cf = CFrame.lookAt(feet, feet + a.face)
    a.anchor.CFrame = cf * CFrame.new(0, 2.4, 0)
    if a.rig then
        a.rig.root.CFrame = cf * CFrame.new(0, a.rig.height, 0)
    end
    if a.cargo then
        local h = if a.rig then a.rig.height else 2.55
        local k = h / 2.55
        a.cargo.CFrame = cf * CFrame.new(0, h - 0.23 * k, -0.92 * k)
        a.cargo.Size = Vector3.new(2.53, 0.59, 0.59) * k
    end
end
-- Visible tools follow the same animated RightHand as the rest of the body.
local function equip(a, action)
    if not a.rig then
        return
    end
    local kind = if action == "chop"
        then "Axe"
        elseif action == "base" or action == "frame" then "Mallet"
        else nil
    if a.toolName == kind then
        return
    end
    if a.tool then
        a.tool:Destroy()
        a.tool = nil
    end
    a.toolName = kind
    if not kind then
        return
    end
    local hand = a.rig.model:FindFirstChild("RightHand")
    if not hand then
        return
    end
    local k = a.rig.height / 2.55
    local tool = obj("Model", a.group, kind)
    a.tool = tool
    local function piece(n, off, size, r, g, b, mat)
        local cf = hand.CFrame * CFrame.Angles(math.rad(-76), 0, 0) * CFrame.new(off * k)
        local p = part(tool, n, cf, size * k, r, g, b, mat)
        p.Anchored = false
        p.Massless = true
        p.CanQuery = false
        p.CastShadow = false
        local joint = obj("WeldConstraint", p, "Grip")
        joint.Part0 = hand
        joint.Part1 = p
    end
    local v = Vector3.new
    piece("Handle", v(0, 0.31, -0.084), v(0.126, 1.32, 0.131), 134, 75, 52, Enum.Material.Wood)
    if kind == "Axe" then
        piece("Blade", v(0, 0.855, -0.294), v(0.193, 0.43, 0.676), 129, 153, 176, Enum.Material.Metal)
        piece("Edge", v(0, 0.85, -0.645), v(0.119, 0.516, 0.135), 212, 223, 235, Enum.Material.Metal)
    else
        piece("Block", v(0, 0.836, -0.2), v(0.44, 0.39, 0.729), 133, 79, 48, Enum.Material.Wood)
    end
end
function Scene.create(C, T, A, Avatar, players, campTemplate, tent, slot, owner)
    local offset = Vector3.new((slot % 5) * C.CampSpacing, 0, math.floor(slot / 5) * C.CampSpacing)
    local camp = campTemplate:Clone()
    camp.Name = "Glade_" .. owner
    camp:SetAttribute("Owner", tostring(owner))
    camp:SetAttribute("Origin", offset)
    camp.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    if slot ~= 0 then
        for _, o in camp:GetDescendants() do
            if o:IsA("BasePart") then
                o.CFrame += offset
            end
        end
    end
    local footing = RaycastParams.new()
    footing.FilterType = Enum.RaycastFilterType.Include
    footing.FilterDescendantsInstances = { camp.Glade, camp.Festival }
    footing.RespectCanCollide = true
    local residents = obj("Folder", camp, "Residents")
    local construction = obj("Folder", camp, "Construction")
    local piles = obj("Folder", camp, "Stock")
    local self = { camp = camp, offset = offset, actors = {}, treeState = {}, models = {}, lastStock = -1 }
    function self:point(x, z)
        return offset + Vector3.new(x, 0, z)
    end
    function self:fitToPlayer(character)
        local h = Avatar.measure(character)
        if not h then
            return
        end
        self.playerHeight = h
        camp:SetAttribute("PlayerHeight", h)
        for _, a in self.actors do
            if a.rig and Avatar.fit(a.rig, h) then
                pose(a)
                a.toolName = nil
                if a.tool then
                    a.tool:Destroy()
                    a.tool = nil
                end
                equip(a, a.group:GetAttribute("Action"))
            end
        end
    end
    local bookLabel = caption(camp.Book, camp.Book.Touch, 2.76)
    bookLabel.Text = "Книга призывов"
    local stockLabel = caption(camp.Store, camp.Store.Depot, 3.05)
    local stockPose = camp.Store.Depot.CFrame
    function self:tree(i)
        local tree = camp.Grove:FindFirstChild("Tree" .. i)
        return tree and tree:FindFirstChild("Trunk") ~= nil
    end
    local function setTree(i, cut)
        if self.treeState[i] == cut then
            return
        end
        local m = camp.Grove:FindFirstChild("Tree" .. i)
        if not m then
            return
        end
        for _, o in m:GetChildren() do
            if o:IsA("BasePart") and o.Name ~= "Roots" then
                if o:GetAttribute("Solid") == nil then
                    o:SetAttribute("Solid", o.CanCollide)
                end
                o.Transparency = if cut then 1 else 0
                o.CanCollide = not cut and o:GetAttribute("Solid")
                o.CanQuery = not cut
            end
        end
        m:SetAttribute("Cut", cut)
        self.treeState[i] = cut
    end
    function self:install(r, rig)
        local a = self.actors[r.id]
        local old = a.rig
        local group = a.group
        a.rig = rig
        Avatar.fit(rig, self.playerHeight)
        pose(a)
        if a.tool then
            a.tool:Destroy()
            a.tool = nil
        end
        a.toolName = nil
        equip(a, group:GetAttribute("Action"))
        rig.model.Parent = group
        a.anchor.Transparency = 1
        a.anchor.CanQuery = false
        a.light.Enabled = false
        a.label.Parent.Adornee = rig.head
        a.label.Parent.StudsOffsetWorldSpace = Vector3.new(0, 1.43, 0)
        group:SetAttribute("View", if rig.tier == 1 then "Tier1" else "Tier2")
        a.label.Text = r.name .. "  ·  " .. T.task(r)
        if old then
            old.model:Destroy()
        end
        print("[Camp] R15", r.index, r.outfit or r.look.dress, "tier", rig.tier, "visual review pending")
    end
    local function actor(r)
        local group = obj("Model", residents, "Resident" .. r.index)
        group:SetAttribute("ResidentId", r.id)
        group:SetAttribute("View", "Loading")
        group:SetAttribute("Cycle", r.index * 2.39)
        local pad = C.Meeting[r.index]
        local anchor = part(
            group,
            "Marker",
            CFrame.new(),
            Vector3.new(0.95, 0.95, 0.95),
            252,
            172,
            209,
            Enum.Material.Neon
        )
        anchor.Shape = Enum.PartType.Ball
        local light = obj("PointLight", anchor, "Wisp")
        light.Color = anchor.Color
        light.Range = 5
        light.Brightness = 0.7
        local label = caption(group, anchor, 1.5)
        local a = {
            group = group,
            pos = self:point(pad[1], pad[2]),
            face = Vector3.new(0, 0, 1),
            anchor = anchor,
            label = label,
            light = light,
            r = r,
        }
        self.actors[r.id] = a
        pose(a)
        task.spawn(function()
            for tier = 1, (if r.age < 18 then 1 else 2) do
                local rig, err = Avatar.build(A, r, players, tier)
                if self.closed or not group.Parent then
                    if rig then
                        rig.model:Destroy()
                    end
                    return
                end
                if rig then
                    self:install(r, rig)
                    return
                end
                warn("[Camp] Catalog assembly", r.index, tier, err)
            end
            group:SetAttribute("View", "Marker")
            label.Text = r.name .. "  ·  " .. T.task(r) .. "\nВременная метка"
        end)
        return a
    end
    function self:move(a, pos, face)
        a.travelling = (a.pos - pos).Magnitude > 0.005
        a.pos = pos
        -- Keep the path on X/Z. Sample the actual deck, bank or ice for foot height only.
        if not a.lastSample or (pos - a.lastSample).Magnitude > 0.63 then
            local floor = workspace:Raycast(pos + Vector3.new(0, 1.22, 0), Vector3.new(0, -2.2, 0), footing)
            a.rise = if floor then math.clamp(floor.Position.Y - offset.Y, -0.19, 0.46) else 0
            a.lastSample = pos
        end
        local flat = Vector3.new(face.X, 0, face.Z)
        if flat.Magnitude > 0.01 then
            local old, goal = math.atan2(a.face.X, a.face.Z), math.atan2(flat.X, flat.Z)
            local delta = math.atan2(math.sin(goal - old), math.cos(goal - old))
            local yaw = old + math.clamp(delta, -0.48, 0.48)
            a.face = if not a.travelling then flat.Unit else Vector3.new(math.sin(yaw), 0, math.cos(yaw))
        end
        pose(a)
    end
    local function renderTent(t)
        local prev = self.models[t.id]
        if prev and prev.stage == t.stage then
            return
        end
        if prev then
            prev.model:Destroy()
        end
        local m = tent:Clone()
        m.Name = t.id
        local cf = CFrame.new(self:point(t.x, t.z)) * CFrame.Angles(0, math.rad(90 * t.turn), 0)
        for _, o in m:GetDescendants() do
            if o:IsA("BasePart") then
                o.CFrame = cf * o.CFrame
            end
        end
        for i, name in { "Base", "Frame", "Canvas" } do
            if t.stage < i then
                m[name]:Destroy()
            end
        end
        if t.stage == 0 then
            for _, x in { -1, 1 } do
                for _, z in { -1, 1 } do
                    part(
                        m,
                        "Stake",
                        cf * CFrame.new(x * 3.72, 0.65, z * 2.9),
                        Vector3.new(0.23, 1.3, 0.23),
                        232,
                        181,
                        113
                    )
                end
                part(
                    m,
                    "Rope",
                    cf * CFrame.new(x * 3.72, 0.82, 0),
                    Vector3.new(0.06, 0.06, 5.85),
                    237,
                    200,
                    148
                )
                part(m, "Rope", cf * CFrame.new(0, 0.82, x * 2.9), Vector3.new(7.45, 0.06, 0.06), 237, 200, 148)
            end
        end
        m:SetAttribute("Stage", t.stage)
        m.Parent = construction
        self.models[t.id] = { stage = t.stage, model = m }
    end
    function self:relax(a, state)
        a.rest = state
        a.group:SetAttribute("Action", state or "idle")
        a.label.Text = a.r.name
            .. "  ·  "
            .. (
                if state == "warm"
                    then "Греется у огня"
                    elseif state == "return" then "К костру"
                    else T.task(a.r)
            )
        if a.group:GetAttribute("View") == "Marker" then
            a.label.Text ..= "\nВременная метка"
        end
    end
    function self:sync(p)
        local cut = {}
        for _, r in p.residents do
            local a = self.actors[r.id] or actor(r)
            if r.job then
                a.rest = nil
                a.idleAt = nil
            end
            local step = r.job and r.job.step or a.rest or "idle"
            a.group:SetAttribute("Action", step)
            equip(a, step)
            local title = r.name
                .. "  ·  "
                .. (
                    if step == "warm"
                        then "Греется у огня"
                        elseif step == "return" then "К костру"
                        else T.task(r)
                )
            if a.group:GetAttribute("View") == "Marker" then
                title ..= "\nВременная метка"
            end
            a.label.Text = title
            local holding = step == "carry" or step == "deposit" or step == "bring"
            if holding and not a.cargo then
                a.cargo = part(a.group, "Log", CFrame.new(), Vector3.new(2.7, 0.64, 0.64), 127, 76, 49)
                a.cargo.Shape = Enum.PartType.Cylinder
                pose(a)
            elseif not holding and a.cargo then
                a.cargo:Destroy()
                a.cargo = nil
            end
            if r.job and r.job.tree and holding then
                cut[r.job.tree] = true
            end
        end
        for i, n in p.trees do
            setTree(i, n == 1 or cut[i] == true)
        end
        local keep = {}
        for i, q in p.orders do
            local entry = self.models[q.id]
            if not entry then
                local m = obj("Model", construction, q.id)
                local cf = CFrame.new(self:point(q.x, q.z)) * CFrame.Angles(0, math.rad(q.turn * 90), 0)
                local plate = part(
                    m,
                    "Plan",
                    cf * CFrame.new(0, 0.19, 0),
                    Vector3.new(7.65, 0.08, 6.12),
                    103,
                    226,
                    211,
                    Enum.Material.Neon
                )
                plate.Transparency = 0.76
                local pin =
                    part(m, "Flag", cf * CFrame.new(0, 1.35, 0), Vector3.new(0.13, 2.7, 0.13), 223, 184, 122)
                part(m, "Ribbon", cf * CFrame.new(0.61, 2.15, 0), Vector3.new(1.14, 0.78, 0.1), 159, 36, 88)
                entry = { model = m, stage = -1, label = caption(m, pin, 2.25) }
                self.models[q.id] = entry
            end
            entry.label.Text = "План №" .. i
            keep[q.id] = true
        end
        for _, t in p.tents do
            renderTent(t)
            keep[t.id] = true
        end
        for id, entry in self.models do
            if not keep[id] then
                entry.model:Destroy()
                self.models[id] = nil
            end
        end
        if self.lastStock ~= p.wood then
            self.lastStock = p.wood
            stockLabel.Text = "Склад   ·   " .. p.wood .. " древесины"
            piles:ClearAllChildren()
            for i = 1, math.min(12, p.wood) do
                local cf = stockPose
                    * CFrame.new(0, 0.4 + math.floor((i - 1) / 4) * 0.48, ((i - 1) % 4 - 1.5) * 0.54)
                local log = part(piles, "Timber", cf, Vector3.new(3.3, 0.5, 0.5), 153, 94, 61)
                log.Shape = Enum.PartType.Cylinder
            end
        end
    end
    function self:destroy()
        self.closed = true
        camp:Destroy()
    end
    camp.Parent = workspace
    return self
end
return Scene
