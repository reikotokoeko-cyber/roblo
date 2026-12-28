local r = require("@lune/roblox")
local fs = require("@lune/fs")
local args = require("@lune/process").args
local path = args[1] or "Geroi_Winter.rbxlx"
local dm = r.deserializePlace(fs.readFile(path))
local camp = dm.Workspace.Camp
assert(dm.StarterPlayer.CameraMode == r.Enum.CameraMode.LockFirstPerson)
assert(camp.Start.ClassName == "SpawnLocation" and camp.Start.Neutral)
assert(
    #camp.Grove:GetChildren() == #require("../src/shared/Config").Trees
        and camp.Book.Touch
        and camp.Store.Depot
        and camp.Hearth.Hot.Flame
)
assert(camp.Glade.Meadow.CanCollide and camp.Glade.Creek)
local tent = dm.ReplicatedStorage.Tent
assert(tent.Base and tent.Frame and tent.Canvas)
local parts, scripts = 0, 0
for _, o in dm:GetDescendants() do
    if o:IsA("LuaSourceContainer") then
        scripts += 1
        assert(
            o:IsDescendantOf(dm.ServerScriptService)
                or o:IsDescendantOf(dm.StarterPlayer)
                or o:IsDescendantOf(dm.ReplicatedStorage.Shared)
        )
        assert(loadstring(o.Source, o.Name))
    end
    if o:IsA("BasePart") then
        parts += 1
        local size = o.Size
        assert(size.X > 0 and size.Y > 0 and size.Z > 0 and o.Anchored, o.Name)
        local p = o.CFrame.Position
        assert(p.X == p.X and p.Y == p.Y and p.Z == p.Z)
    end
end
print(
    path,
    "PASS",
    #camp:GetDescendants(),
    "in camp",
    #tent:GetDescendants(),
    "in tent",
    parts,
    "anchored parts",
    scripts,
    "Luau sources"
)
