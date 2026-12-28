-- Mathematical projection/line-of-sight check only. No screenshot or renderer.
local R = require("@lune/roblox")
local fs = require("@lune/fs")
local dm = R.deserializePlace(fs.readFile(require("@lune/process").args[1] or "Geroi_Winter.rbxlx"))
local c = dm.Workspace.Camp
local V = R.Vector3.new
local function intersection(part, a, b)
    local cf = part.CFrame
    local pos = cf:PointToObjectSpace(a)
    local dir = cf:PointToObjectSpace(b) - pos
    local half = part.Size * 0.5
    local lo, hi = 0, 1
    for _, axis in { "X", "Y", "Z" } do
        if math.abs(dir[axis]) < 0.0001 then
            if math.abs(pos[axis]) > half[axis] then
                return false
            end
        else
            local r = (-half[axis] - pos[axis]) / dir[axis]
            local s = (half[axis] - pos[axis]) / dir[axis]
            lo = math.max(lo, math.min(r, s))
            hi = math.min(hi, math.max(r, s))
            if lo > hi then
                return false
            end
        end
    end
    return lo < 0.99
end
local H = require("../src/shared/Hud")
local total, corners = 0, 0
local views = {
    { 360, 720 },
    { 320, 640 },
    { 412, 792 },
    { 360, 800 },
    { 393, 873 },
    { 320, 712 },
    { 760, 350 },
    {
        850,
        393,
    },
    {
        1280,
        720,
    },
    {
        720,
        720,
    },
}
local targets = { c.Book.Touch, c.Hearth.Hot }
for _, height in { 4.5, 5.2, 5.8 } do
    local eye = V(0, height, 14)
    for _, obj in targets do
        local point = obj.CFrame.Position
        for _, part in c:GetDescendants() do
            if part:IsA("BasePart") and part.Transparency < 0.94 and not part:IsDescendantOf(obj.Parent) then
                assert(not intersection(part, eye, point), obj.Name .. " blocked by " .. part.Name)
            end
        end
    end
    for _, vp in views do
        local w, h = table.unpack(vp)
        local x, y, z, fov = H.entryView(w, h)
        assert(fov >= 70 and fov <= 91)
        local cam = R.CFrame.lookAt(eye, V(x, y, z))
        local scale = (h / 2) / math.tan(math.rad(fov / 2))
        local function project(point)
            local q = cam:PointToObjectSpace(point)
            assert(q.Z < 0)
            return w / 2 + scale * q.X / -q.Z, h / 2 - scale * q.Y / -q.Z
        end
        for _, obj in targets do
            local px, py = project(obj.CFrame.Position)
            assert(
                px > 4 and px < w - 4 and py >= 73 and py < h - 70,
                string.format("%s %dx%d -> %d,%d", obj.Name, w, h, px, py)
            )
            total += 1
        end
        for _, part in c.Book:GetChildren() do
            if part.Name == "Binding" or part.Name == "Leaf" or part.Name == "Touch" or part.Name == "Wick" then
                local size = part.Size * 0.5
                for i = -1, 1, 2 do
                    for j = -1, 1, 2 do
                        for k = -1, 1, 2 do
                            local px, py = project(part.CFrame * V(i * size.X, j * size.Y, k * size.Z))
                            assert(
                                px >= 3 and px <= w - 3 and py > 0 and py < h,
                                string.format("cropped %s %dx%d at %d,%d", part.Name, w, h, px, py)
                            )
                            corners += 1
                        end
                    end
                end
            end
        end
    end
end
print(
    "PASS: spawn centres on book and fire",
    total,
    "line-of-sight projections; leaf, binding, wick and touch corners",
    corners,
    "for",
    #views,
    "layouts"
)
