-- The post-build audit reads the actual place. No external assets are loaded.
local R = require("@lune/roblox")
local fs = require("@lune/fs")
local path = require("@lune/process").args[1] or "Geroi_Winter.rbxlx"
local dm = R.deserializePlace(fs.readFile(path))
local C = require("../src/shared/Config")
local c, t = dm.Workspace.Camp, dm.ReplicatedStorage.Tent
local function close(a, b)
    return math.abs(a - b) < 0.001
end
assert(C.Universe == 479640632 and C.Place == 1168568393)
assert(dm.StarterPlayer.CameraMode == R.Enum.CameraMode.LockFirstPerson)
assert(dm.Workspace.StreamingEnabled)
assert(c.Start.Neutral and not c.Start.CanCollide and not c.Start.CanQuery)
assert(c.Book.Touch.CanQuery and c.Book.Touch.Transparency == 1)
for _, pair in
    { { c.Start, C.Spawn }, { c.Book.Touch, C.Book }, { c.Hearth.Hot, C.Hearth }, { c.Store.Depot, C.Depot } }
do
    local a = pair[1].CFrame.Position
    local b = pair[2]
    assert(close(a.X, b[1]) and math.abs(a.Z - b[2]) < 0.31, pair[1].Name)
end
for i, tree in C.Trees do
    local src = c.Grove["Tree" .. i]
    local base = src.Trunk.CFrame.Position
    assert(src.Trunk.CanCollide and src:GetAttribute("TreeId") == i)
    assert(close(base.X, tree[1]) and close(base.Z, tree[2]))
    for _, part in src:GetDescendants() do
        assert(part:IsA("BasePart") and part.Parent == src, "Cut must hide the whole crown")
    end
end
local function stats(m)
    local n, geom, wedges, collide, shadow, lights = 0, 0, 0, 0, 0, 0
    for _, o in m:GetDescendants() do
        if o:IsA("BasePart") then
            n += 1
            assert(o.Anchored and not o.CanTouch)
            local cf = o.CFrame
            local x, y, z = cf.RightVector, cf.UpVector, -cf.LookVector
            assert(
                close(x:Cross(y):Dot(z), 1)
                    and close(x.Magnitude, 1)
                    and close(y.Magnitude, 1)
                    and close(z.Magnitude, 1),
                o.Name
            )
            if o.Transparency < 0.99 then
                geom += 1
            end
            if o.ClassName == "WedgePart" then
                wedges += 1
            end
            if o.CanCollide then
                collide += 1
            end
            if o.CastShadow and o.Transparency < 0.99 then
                shadow += 1
            end
            if o:IsDescendantOf(c.MoonGarden) then
                assert(not o.CanQuery and not o.CanCollide and not o.CastShadow, o.Name)
            end
            if m ~= c then
                local a = o.Size / 2
                local maxX = math.abs(cf.X) + math.abs(a.X * x.X) + math.abs(a.Y * y.X) + math.abs(a.Z * z.X)
                local maxZ = math.abs(cf.Z) + math.abs(a.X * x.Z) + math.abs(a.Y * y.Z) + math.abs(a.Z * z.Z)
                assert(
                    maxX <= C.HalfWidth + 0.01 and maxZ <= C.HalfDepth + 0.01,
                    o.Name .. " outside footprint " .. maxX .. " x " .. maxZ
                )
            end
        elseif o:IsA("PointLight") then
            assert(not o.Shadows and o.Range <= 20)
            lights += 1
        else
            assert(
                o.ClassName == "Model" or o.ClassName == "Fire" or o.ClassName == "ParticleEmitter",
                o.ClassName
            )
        end
    end
    print(
        "AUDIT",
        m.Name,
        "parts",
        n,
        "visible",
        geom,
        "wedges",
        wedges,
        "collidable",
        collide,
        "cast shadows",
        shadow,
        "lights",
        lights
    )
    if m == c then
        assert(shadow < 1040 and collide < 325, "expensive geometry")
    end
    return n, lights
end
local n, l = stats(c)
local tN, tL = stats(t)
assert(n >= 2900 and n <= 8250 and l >= 12 and l <= 24 and tN == 118 and tL == 1)
assert(c.Book.Moon and c.Book.Wing and c.Book.Prism)
assert(c.Store.Rosette and c.Store.Spire and c.Store.DoorLight and c.Store.Latch)
assert(c.Horizon.Pinnacle and c.Horizon.Vault and c.Craft.HoneyGlass)
assert(dm.Lighting.FogStart == 29 and dm.Lighting.FogEnd == 184)
print("PASS: spawn, book, depot, trunk anchors, cuttable foliage, transforms, lanterns and footprint")
assert(C.EdgeX == 160 and C.EdgeZ == 144 and #C.Trees == 38)
local span, deck, grove = 0, {}, 0
for _, part in c.Glade:GetChildren() do
    if part.Name == "Meadow" then
        assert(part.Material == R.Enum.Material.Snow and part.Size.Z == 288)
        span += part.Size.X
    elseif part.Name == "Creek" then
        span += part.Size.X
    elseif part.Name == "Bridge" then
        assert(part.CanCollide and part.Size.Z >= 5.49)
        local which = part.CFrame.Z
        assert(table.find(C.BridgeZ, which))
        deck[which] = (deck[which] or 0) + 1
    end
end
assert(
    span == 320 and deck[-109] == 1 and deck[111] == 1 and deck[10] == 11 and deck[-46] == 1 and deck[54] == 1
)
local f = c.Festival
assert(
    f.StarSquare.NorthStar and f.BellsMarket.Star and f.WinterChapel.Bell and f.GlassLake and f.Sleigh.Runner
)
assert(f.YuleLanterns and f.MoonTrails.PackedSnow)
assert(not f.LocalSnow.Flakes.Enabled and f.LocalSnow.Transparency == 1 and not f.LocalSnow.CanQuery)
for _, part in f.SnowWood:GetChildren() do
    if part.Name == "Spruce" then
        grove += 1
    end
end
assert(grove == 32)
for _, m in dm.ReplicatedStorage.Buildings:GetChildren() do
    local count, lights = stats(m)
    assert(count < 175 and lights == 0)
    assert(m.Base and m.Frame and m.Canvas)
end
assert(f.Station1.Rotor.Axle and f.Station2.Astrolabe.Axle and f.Station3.Walkway and f.PostHouse.Seal)
for i = 1, 3 do
    assert(f["Mail" .. i].Envelope.CanQuery)
    local beacon = f["Station" .. i]:FindFirstChild("Beacon", true)
    assert(beacon and beacon.CanQuery, "Seasonal station must remain queryable")
end
print(
    "PASS: 320 x 288 snow valley, 9 landmarks, 5 bridges, 32 inner spruces, 38 resource trees, client-only precipitation"
)
