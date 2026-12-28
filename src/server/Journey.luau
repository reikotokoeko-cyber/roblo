-- Walk straight if the corridor is clear. Otherwise use Roblox navigation.
-- Residents are server-driven so no client's character physics can award resources.
local J = {}
local V = Vector3.new
local function flat(x)
    return V(x.X, 0, x.Z)
end
-- The ice is walkable for players. Workers use a bridge even when the native path
-- suggests a shortcut over the frozen river. Clip the entire swept segment to the bank strip.
local function deck(C, origin, p, q)
    local x0, x1 = p.X - origin.X, q.X - origin.X
    if math.max(x0, x1) <= 30 or math.min(x0, x1) >= 38 then
        return true
    end
    local dx = x1 - x0
    local z0, z1 = p.Z - origin.Z, q.Z - origin.Z
    if math.abs(dx) > 0.0001 then
        local t0, t1 = math.clamp((30 - x0) / dx, 0, 1), math.clamp((38 - x0) / dx, 0, 1)
        z0, z1 = z0 + t0 * (z1 - z0), z0 + t1 * (z1 - z0)
    end
    for _, bridge in C.BridgeZ do
        if math.abs(z0 - bridge) <= 1.55 and math.abs(z1 - bridge) <= 1.55 then
            return true
        end
    end
    return false
end
function J.walk(scene, a, target, active, C, pathService, world, wait)
    local origin = scene:point(0, 0)
    local start = a.pos
    local opts = RaycastParams.new()
    opts.FilterType = Enum.RaycastFilterType.Include
    opts.FilterDescendantsInstances = { scene.camp }
    opts.RespectCanCollide = true
    local function clear(x, y)
        if not deck(C, origin, x, y) then
            return false
        end
        local delta = flat(y - x)
        if delta.Magnitude < 0.06 then
            return true
        end
        return not world:Blockcast(CFrame.new(x + V(0, 2.45, 0)), V(1.4, 3.75, 1.4), delta, opts)
    end
    local function segment(dest)
        local direction = flat(dest - a.pos)
        local length = direction.Magnitude
        if length < 0.06 then
            return true
        end
        if not clear(a.pos, dest) then
            return false
        end
        local from = a.pos
        local distance = 0
        while distance < length do
            local dt = wait(1 / 24)
            if not active() then
                return false
            end
            local easeOut = if (target - dest).Magnitude < 0.2
                then math.clamp((length - distance) / 1.77, 0.34, 1)
                else 1
            local easeIn = if from == start then math.clamp(0.42 + distance / 1.8, 0.42, 1) else 1
            distance = math.min(length, distance + C.WalkSpeed * math.min(dt, 0.15) * easeIn * easeOut)
            local nextPos = from + direction.Unit * distance
            if not clear(a.pos, nextPos) then
                return false
            end
            scene:move(a, nextPos, direction)
        end
        return true
    end
    local function route()
        local path = pathService:CreatePath({
            AgentRadius = 1.4,
            AgentHeight = 5,
            AgentCanJump = false,
            WaypointSpacing = 4,
        })
        local ok, waypoints = pcall(function()
            path:ComputeAsync(a.pos + V(0, 2, 0), target + V(0, 2, 0))
            if path.Status ~= Enum.PathStatus.Success then
                return {}
            end
            return path:GetWaypoints()
        end)
        path:Destroy()
        if not ok or #waypoints == 0 or not active() then
            return false
        end
        local prev = a.pos
        for _, wp in waypoints do
            local dest = flat(wp.Position)
            if math.abs(wp.Position.Y) > 2 or not clear(prev, dest) then
                return false
            end
            prev = dest
        end
        for _, wp in waypoints do
            if not segment(flat(wp.Position)) then
                return false
            end
        end
        return segment(target)
    end
    if not active() then
        return false
    end
    if clear(a.pos, target) and segment(target) then
        return true
    end
    if active() and route() then
        return true
    end
    -- A bounded visibility graph handles sharp turns while the navmesh is rebuilding.
    -- Prioritise short routes toward the destination so a bank full of trees cannot
    -- consume the entire query budget before the route reaches a bridge.
    -- Each edge is swept again during movement to detect a new obstacle.
    if not active() then
        return false
    end
    local points = { a.pos }
    local direct = (a.pos - target).Magnitude
    local allowance = if deck(C, origin, a.pos, target) then 52 else 94
    for _, v in C.Crossings do
        local turn = scene:point(v[1], v[2])
        -- Discard landmarks in distant districts on a short journey. For the
        -- creek allow a detour up to either of the two surrounding crossings.
        if (turn - a.pos).Magnitude + (turn - target).Magnitude <= direct + allowance then
            table.insert(points, turn)
        end
    end
    -- Cache the short final approach from each waypoint. Searching only from the
    -- start can spend the whole budget on the north side of the crowded square.
    -- Include destination checks in the cap and yield before every 60th cast.
    local previous = { [1] = 0 }
    local queue = { 1 }
    local scores = { [1] = 0 }
    local travelled = { [1] = 0 }
    local lastLeg = {}
    local queries = 0
    local function test(x, y)
        if queries >= 500 then
            return false
        end
        queries += 1
        if queries % 60 == 0 then
            wait(0.02)
        end
        return active() and clear(x, y)
    end
    local function complete(index)
        local reverse = {}
        while index > 1 do
            table.insert(reverse, points[index])
            index = previous[index]
        end
        for j = #reverse, 1, -1 do
            if not segment(reverse[j]) then
                return false
            end
        end
        return segment(target)
    end
    local edges = {}
    for k = 2, #points do
        if not active() then
            return false
        end
        lastLeg[k] = test(points[k], target)
        table.insert(edges, { index = k, distance = (points[k] - target).Magnitude })
    end
    table.sort(edges, function(x, y)
        if lastLeg[x.index] ~= lastLeg[y.index] then
            return lastLeg[x.index]
        end
        return x.distance < y.distance
    end)
    local finish, cost = nil, math.huge
    while #queue > 0 and queries < 500 do
        local best = 1
        for i = 2, #queue do
            if scores[queue[i]] < scores[queue[best]] then
                best = i
            end
        end
        local index = table.remove(queue, best)
        local item = points[index]
        if not active() then
            return false
        end
        if finish and scores[index] >= cost then
            return complete(finish)
        end
        for _, edge in edges do
            local k = edge.index
            if previous[k] then
                continue
            end
            if finish and not lastLeg[k] and cost <= travelled[index] + (target - item).Magnitude * 1.2 then
                break
            end
            local length = (points[k] - item).Magnitude
            if finish and travelled[index] + length + edge.distance >= cost then
                continue
            end
            if not test(item, points[k]) then
                continue
            end
            previous[k] = index
            if lastLeg[k] then
                finish, cost = k, travelled[index] + length + edge.distance
            else
                travelled[k] = travelled[index] + length
                scores[k] = travelled[k] + edge.distance * 1.18
                table.insert(queue, k)
            end
        end
        if finish and cost <= (target - start).Magnitude * 1.2 then
            return complete(finish)
        end
    end
    return if finish then complete(finish) else false
end
function J.perform(scene, a, job, t, active, C, pathService, world, wait)
    local step = job.step
    local function face(point)
        if active() then
            scene:move(a, a.pos, point - a.pos)
        end
    end
    local function approach(point, spots)
        for _, offset in spots do
            if not active() then
                return false
            end
            if J.walk(scene, a, point + V(offset[1], 0, offset[2]), active, C, pathService, world, wait) then
                face(point)
                return true
            end
        end
        return false
    end
    local function duration(length)
        local dt = 0
        while dt < length do
            dt += wait(math.min(0.24, length - dt))
            if not active() then
                return false
            end
        end
        return true
    end
    local depot = scene:point(C.Depot[1], C.Depot[2])
    if step == "walk" or step == "chop" then
        if not scene:tree(job.tree) then
            return false
        end
        local tree = C.Trees[job.tree]
        local point = scene:point(tree[1], tree[2])
        if not approach(point, { { 0, 2.4 }, { 2.4, 0 }, { -2.4, 0 }, { 0, -2.4 } }) then
            return false
        end
        if step == "chop" and not duration(C.ChopTime) then
            return false
        end
        return scene:tree(job.tree)
    elseif
        step == "fetch"
        or step == "basket"
        or step == "shelve"
        or step == "carry"
        or step == "supply"
        or step == "deposit"
    then
        if not approach(depot, { { 0, 2 }, { 3, 1 }, { -2, 2 } }) then
            return false
        end
        return step == "basket" or step == "carry" or duration(0.66)
    elseif t then
        local point = scene:point(t.x, t.z)
        local theta = math.rad(t.turn * 90)
        local x, z = math.sin(theta) * 4.8, math.cos(theta) * 4.8
        if not approach(point, { { x, z }, { -x, -z }, { -z * 1.2, x * 1.2 }, { z * 1.2, -x * 1.2 } }) then
            return false
        end
        if step == "make" then
            return duration(C.Recipes[job.recipe].time)
        end
        return step == "deliver" or step == "bring" or duration(C.BuildTime)
    end
    return false
end
return J
