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
-- The server replicates a single anchored cargo root. Small rigid details are
-- massless and welded to it, so the client only needs to ease one transform.
local function pack(a, k)
    local cargo, kind = a.cargo, a.cargo:GetAttribute("Goods")
    if a.packScale == k then
        return
    end
    a.packScale = k
    cargo:ClearAllChildren()
    cargo.CanQuery = false
    cargo.CastShadow = false
    local v, cf = Vector3.new, CFrame.new
    local function detail(name, p, size, col, shape, rotation)
        local offset = cf(p * k) * (rotation or cf())
        local item = part(
            cargo,
            name,
            cargo.CFrame * offset,
            size * k,
            col[1],
            col[2],
            col[3],
            Enum.Material.SmoothPlastic
        )
        if shape then
            item.Shape = shape
        end
        item.Anchored = false
        item.Massless = true
        item.CanQuery = false
        item.CastShadow = false
        local joint = obj("Weld", item, "Binding")
        joint.C0 = offset
        joint.Part0 = cargo
        joint.Part1 = item
    end
    if kind == "wood" then
        cargo.Size = v(2.45, 0.61, 0.61) * k
        cargo.Shape = Enum.PartType.Cylinder
        for _, s in { -1, 1 } do
            detail(
                "Grain",
                v(1.231 * s, 0, 0),
                v(0.039, 0.512, 0.512),
                { 216, 162, 111 },
                Enum.PartType.Cylinder
            )
            detail("Cord", v(0.876 * s, 0, 0), v(0.113, 0.644, 0.644), { 75, 42, 46 }, Enum.PartType.Cylinder)
        end
    elseif kind == "plank" then
        cargo.Size = v(2.315, 0.196, 0.79) * k
        cargo.Color = Color3.fromRGB(179, 119, 75)
        for _, s in { -1, 1 } do
            detail("Plank", v(0, 0.182 * s, 0), v(2.42, 0.157, 0.775), { 233, 183, 124 })
            detail("Buckle", v(0.794 * s, 0, 0), v(0.117, 0.574, 0.851), { 71, 47, 57 })
        end
    else
        cargo.Size = v(1.394, 0.409, 0.791) * k
        cargo.Color = Color3.fromRGB(133, 67, 58)
        detail("Linen", v(0, 0.147, 0), v(1.449, 0.128, 0.836), { 251, 219, 179 })
        detail("Wicker", v(0, -0.11, 0), v(1.421, 0.093, 0.808), { 206, 140, 75 })
        if kind == "pie" then
            detail("Crust", v(0, 0.241, 0), v(1.168, 0.279, 0.716), { 244, 161, 74 }, Enum.PartType.Ball)
            detail("Cherry", v(0, 0.39, 0), v(0.201, 0.18, 0.171), { 175, 31, 71 }, Enum.PartType.Ball)
        else
            for i = -1, 1 do
                for _, s in { -1, 1 } do
                    detail(
                        "Currant",
                        v(i * 0.376, 0.274 + 0.028 * s, 0.167 * s),
                        v(0.368, 0.324, 0.345),
                        if i == s then { 248, 102, 125 } else { 170, 38, 85 },
                        Enum.PartType.Ball
                    )
                end
            end
        end
    end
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
        pack(a, k)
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
        elseif action == "saw" then "Saw"
        elseif action == "mix" then "Spoon"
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
    if kind == "Saw" then
        piece("Blade", v(0, 0.64, -0.52), v(0.073, 0.27, 1.04), 199, 211, 231, Enum.Material.Metal)
        for i = 1, 4 do
            piece("Tooth", v(0, 0.47, -0.209 * i), v(0.068, 0.114, 0.085), 173, 180, 195, Enum.Material.Metal)
        end
    elseif kind == "Spoon" then
        piece("Scoop", v(0, 0.84, -0.1), v(0.26, 0.42, 0.26), 242, 169, 97, Enum.Material.Wood)
    elseif kind == "Axe" then
        piece("Blade", v(0, 0.855, -0.294), v(0.193, 0.43, 0.676), 129, 153, 176, Enum.Material.Metal)
        piece("Edge", v(0, 0.85, -0.645), v(0.119, 0.516, 0.135), 212, 223, 235, Enum.Material.Metal)
    else
        piece("Block", v(0, 0.836, -0.2), v(0.44, 0.39, 0.729), 133, 79, 48, Enum.Material.Wood)
    end
end
function Scene.create(C, T, A, Avatar, players, campTemplate, tent, slot, owner, buildings)
    local offset = Vector3.new((slot % 5) * C.CampSpacing, 0, math.floor(slot / 5) * C.CampSpacing)
    local camp = campTemplate:Clone()
    camp.Name = "Glade_" .. owner
    camp:SetAttribute("Owner", tostring(owner))
    camp:SetAttribute("Origin", offset)
    -- Do not force a whole village to stream when a player sees a tree.
    -- Keep every actor, worksite and distinct landmark internally consistent.
    camp.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic
    for _, model in { camp.Glade, camp.Book, camp.Hearth, camp.Store } do
        model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    end
    for _, m in camp.Grove:GetChildren() do
        m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    end
    for _, m in camp.Festival:GetChildren() do
        if m:IsA("Model") and m.Name ~= "SnowWood" and m.Name ~= "MoonTrails" and m.Name ~= "OuterRoad" then
            m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
        end
    end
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
        group.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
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
        if prev and prev.stage == t.stage and prev.x == t.x and prev.z == t.z and prev.turn == t.turn then
            if prev.paused ~= t.paused then
                prev.model:SetAttribute("Paused", t.paused == true)
                prev.paused = t.paused
            end
            return
        end
        if prev then
            prev.model:Destroy()
        end
        local b = C.Buildings[t.kind or "tent"]
        local m = if t.kind then buildings[b.model]:Clone() else tent:Clone()
        m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
        m:SetAttribute("Building", t.id)
        m:SetAttribute("Design", t.kind or "tent")
        m:SetAttribute("Paused", t.paused == true)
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
        self.models[t.id] = { stage = t.stage, model = m, x = t.x, z = t.z, turn = t.turn, paused = t.paused }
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
                    elseif state == "visit" then "Идёт на праздник"
                    elseif state == "dance" then "Танцует у ёлки"
                    else T.task(a.r)
            )
        if a.group:GetAttribute("View") == "Marker" then
            a.label.Text ..= "\nВременная метка"
        end
    end
    function self:sync(p)
        local cut, inUse = {}, {}
        for _, r in p.residents do
            local a = self.actors[r.id] or actor(r)
            if r.job then
                a.rest = nil
                a.nextWalk = nil
                a.idleAt = nil
            end
            local step = r.job and r.job.step or a.rest or "idle"
            if step == "make" then
                inUse[r.job.tent] = true
                step = ({ mill = "saw", garden = "gather", oven = "mix" })[r.job.recipe]
            end
            if step == "deliver" and r.job.recipe == "garden" then
                step = "walk"
            end
            a.group:SetAttribute("Busy", r.job ~= nil)
            a.group:SetAttribute("Action", step)
            equip(a, step)
            local title = r.name
                .. "  ·  "
                .. (
                    if step == "warm"
                        then "Греется у огня"
                        elseif step == "return" then "К костру"
                        elseif step == "visit" then "Идёт на праздник"
                        elseif step == "dance" then "Танцует у ёлки"
                        else T.task(r)
                )
            if a.group:GetAttribute("View") == "Marker" then
                title ..= "\nВременная метка"
            end
            a.label.Text = title
            local holding = step == "carry"
                or step == "deposit"
                or step == "bring"
                or step == "basket"
                or step == "shelve"
                or step == "deliver"
            if holding and not a.cargo then
                a.cargo = part(a.group, "Log", CFrame.new(), Vector3.new(2.7, 0.64, 0.64), 127, 76, 49)
                a.packScale = nil
                local goods = "wood"
                if r.job.type == "craft" then
                    goods = if step == "deliver"
                        then (if r.job.recipe == "oven" then "berry" else "wood")
                        else C.Recipes[r.job.recipe].output
                end
                a.cargo:SetAttribute("Goods", goods)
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
            entry.label.Text = C.Buildings[q.kind or "tent"].label .. "  ·  №" .. i
            keep[q.id] = true
        end
        for _, t in p.tents do
            renderTent(t)
            local site = self.models[t.id].model
            if t.stage == 3 and t.kind then
                if site:GetAttribute("Working") ~= (inUse[t.id] == true) then
                    site:SetAttribute("Working", inUse[t.id] == true)
                end
                if t.kind == "lodge" then
                    for i, lit in p.lights do
                        local mark = site.Canvas["Seal" .. i]
                        if lit and mark.Material ~= Enum.Material.Neon then
                            mark.Material = Enum.Material.Neon
                            mark.Color = Color3.fromRGB(255, 203, 116)
                        end
                    end
                end
            end
            keep[t.id] = true
        end
        for id, entry in self.models do
            if not keep[id] then
                entry.model:Destroy()
                self.models[id] = nil
            end
        end
        local signature = p.theme .. "/" .. tostring(p.fete) .. "/" .. p.trades
        for i = 1, 3 do
            signature ..= if p.lights[i] then "1" else "0"
            signature ..= if p.presents[i] then "t" else "f"
        end
        for _, done in p.wishes do
            signature ..= if done then "+" else "-"
        end
        if self.signature ~= signature then
            self.signature = signature
            local festival = camp.Festival
            local total = 0
            for i, done in p.wishes do
                if done then
                    total += 1
                    local color = C.Wishes[i].glass
                    local pane = camp.Store["Pane" .. i]
                    pane.Color = Color3.fromRGB(color[1], color[2], color[3])
                    pane.Material = Enum.Material.Neon
                    camp.Store["Ray" .. i].Color = pane.Color
                    camp.Store["Garnet" .. i].Transparency = 0
                end
            end
            camp.Store:SetAttribute("Wishes", total)
            camp:SetAttribute("Theme", p.theme)
            camp:SetAttribute("Fete", p.fete)
            for i, lit in p.lights do
                local station = festival:FindFirstChild("Station" .. i)
                if station then
                    station:SetAttribute("Lit", lit)
                    for _, node in station:GetDescendants() do
                        if node.Name == "Beacon" or node.Name == "LightTrail" then
                            node.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
                            node.Color = if lit
                                then Color3.fromRGB(255, 207, 104)
                                else Color3.fromRGB(73, 80, 124)
                        end
                    end
                end
                local letter = festival:FindFirstChild("Mail" .. i)
                if letter and p.presents[i] then
                    letter:Destroy()
                end
            end
            for _, item in festival.StarSquare:GetChildren() do
                if item.Name == "CrownLight" then
                    item.Transparency = if p.fete then 0 else 1
                end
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
