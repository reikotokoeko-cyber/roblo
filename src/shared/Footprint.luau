-- Same query in the preview and the authoritative server. All geometry is rebuilt from camp-local units.
return function(world, camp, origin, c, p, x, z, turn, relocating)
    local w, d = c.HalfWidth, c.HalfDepth
    local point = origin + Vector3.new(x, 0, z)
    local frame = CFrame.new(point) * CFrame.Angles(0, turn * math.pi * 0.5, 0)
    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances = { camp.Glade }
    ray.RespectCanCollide = true
    local heights = {}
    for i = -1, 1 do
        for j = -1, 1 do
            local hit = world:Raycast(frame * Vector3.new(i * w, 8, j * d), Vector3.new(0, -11, 0), ray)
            if not hit or hit.Instance.Name ~= "Meadow" then
                return "Нужна сухая земля"
            end
            if hit.Normal.Y < 0.97 then
                return "Слишком крутой склон"
            end
            table.insert(heights, hit.Position.Y - origin.Y)
        end
    end
    local bad = p.slope(heights)
    if bad then
        return bad
    end
    -- An overlap with the building being moved is harmless. All other solids still count.
    local houses = relocating and camp:FindFirstChild("Construction")
    local previous = houses and houses:FindFirstChild(relocating)
    local overlaps = OverlapParams.new()
    overlaps.FilterType = Enum.RaycastFilterType.Include
    overlaps.FilterDescendantsInstances = { camp }
    overlaps.RespectCanCollide = true
    for _, part in
        world:GetPartBoundsInBox(frame * CFrame.new(0, 3.64, 0), Vector3.new(2 * w, 7.1, 2 * d), overlaps)
    do
        if part.CanCollide and part.Name ~= "Meadow" and not (previous and part:IsDescendantOf(previous)) then
            return "Сдвинь контур от препятствия"
        end
    end
    return nil
end
