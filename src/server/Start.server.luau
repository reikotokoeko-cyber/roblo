-- Server entry for the single playable glade. Never publishes and never accepts objects from clients.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Runtime = game:GetService("RunService")
local Path = game:GetService("PathfindingService")
local Http = game:GetService("HttpService")
local shared = RS:WaitForChild("Shared")
local C = require(shared.Config)
local studio = Runtime:IsStudio()
if not studio and (game.GameId ~= C.Universe or game.PlaceId ~= C.Place) then
    warn("[Camp] Wrong place. No save access.")
    return
end
Players.CharacterAutoLoads = false
local P = require(shared.Placement)
local Footprint = require(shared.Footprint)
local T = require(shared.Text)
local A = require(script.Parent.Appearance)
local B = require(shared.Town)
local M = require(script.Parent.Core).create(C, A, P, B, require(script.Parent.Economy))
local Profiles = require(script.Parent.Profiles)
local Scene = require(script.Parent.Scene)
local Journey = require(script.Parent.Journey)
local Avatar = require(script.Parent.Avatar)
local request, update = RS.CampRequest, RS.CampUpdate
local dataStore = if studio
    then Profiles.memory()
    else game:GetService("DataStoreService"):GetDataStore(C.SaveName)
local legacy = if studio then nil else game:GetService("DataStoreService"):GetDataStore(C.LegacyName)
local previous = if studio then nil else game:GetService("DataStoreService"):GetDataStore(C.WinterName)
local storage = Profiles.create(C, M, dataStore, os.time, task.wait, legacy, previous)
local template = workspace:WaitForChild("Camp")
template.Parent = nil
local sessions, joining, slots = {}, {}, {}
local closing = false
local function emit(s, note, result)
    if s.closing or not s.player.Parent then
        return
    end
    local d = s.handle.data
    update:FireClient(s.player, {
        residents = d.residents,
        tents = d.tents,
        orders = d.orders,
        waiting = s.waiting,
        wood = d.wood,
        plank = d.plank,
        berry = d.berry,
        pie = d.pie,
        lights = d.lights,
        presents = d.presents,
        wishes = d.wishes,
        policy = d.policy,
        theme = d.theme,
        fete = d.fete,
        trades = d.trades,
        trees = d.trees,
        seq = d.seq,
        revision = d.revision,
        origin = s.scene.offset,
        mode = studio and "local" or "cloud",
        saved = s.handle.saved,
        note = note,
        result = result,
        paused = s.paused,
    })
end
local function save(s, release)
    if not release and (s.closing or s.handle.busy) then
        return
    end
    local ok, why = storage.write(s.handle, release)
    if release then
        if not ok then
            warn("[Camp] Closing save failed", why)
        end
        return
    end
    if s.closing then
        return
    end
    if ok then
        s.paused = false
        emit(s)
    elseif why == "blocked" or os.time() >= s.handle.expires - 6 then
        s.paused = true
        emit(s, "Сохранение заблокировано. Перезайди в игру.")
    else
        emit(s, "Нет связи с хранилищем. Повторяем сохранение.")
    end
end
local function scheduleSave(s)
    if s.queued or s.closing then
        return
    end
    s.queued = true
    task.delay(9, function()
        s.queued = false
        if not s.closing and s.handle.data.revision > s.handle.saved then
            if s.handle.busy then
                scheduleSave(s)
            else
                save(s, false)
            end
        end
    end)
end
local function sync(s, note, result)
    s.scene:sync(s.handle.data)
    emit(s, note, result)
    scheduleSave(s)
end
local function runJob(s, r)
    local job = r.job
    if not job or s.running[r.id] == job then
        return
    end
    s.running[r.id] = job
    local data = s.handle.data
    local actor = s.scene.actors[r.id]
    local function active()
        return not s.closing and not s.paused and r.job == job and os.time() < s.handle.expires
    end
    task.spawn(function()
        while active() do
            local step = job.step
            local site = job.tent and M.site(data, job.tent)
            local ran, done =
                pcall(Journey.perform, s.scene, actor, job, site, active, C, Path, workspace, task.wait)
            if not active() then
                break
            end
            if not ran then
                warn("[Camp] Task failed", done)
            end
            if not ran or done ~= true then
                s.skip[job.tree or job.tent] = os.clock() + C.RetrySeconds
            end
            local ok, note = M.advance(data, r.id, job.token, step, ran and done == true, os.time())
            if not ok then
                break
            end
            sync(s, note, nil)
        end
        if s.running[r.id] == job then
            s.running[r.id] = nil
        end
    end)
end
-- A resident can leave the fireside for the feast. A new job always wins.
-- The outing is transient: no profile writes, inventory mutations or held resource.
local function rest(s, r)
    local a = s.scene.actors[r.id]
    local now = os.clock()
    a.idleAt = a.idleAt or now
    if s.running[r.id] or now < (a.nextWalk or 0) then
        return
    end
    local start = s.feast
    local visit = start and now - start >= 0.6 * (r.index - 1) and now - start < 36
    local activity = if visit then "dance" else "warm"
    local moving = if visit then "visit" else "return"
    if a.rest == moving or a.rest == activity then
        return
    end
    if not visit and not a.rest and now - a.idleAt < 6 + r.index * 0.7 then
        return
    end
    local key = {}
    a.walkKey = key
    local function active()
        return not s.closing
            and not s.paused
            and not r.job
            and a.rest == moving
            and a.walkKey == key
            and os.time() < s.handle.expires
    end
    local point = if visit then C.Gathering[r.index] else C.Rest[r.index]
    s.scene:relax(a, moving)
    task.spawn(function()
        local ok, arrived = pcall(
            Journey.walk,
            s.scene,
            a,
            s.scene:point(point[1], point[2]),
            active,
            C,
            Path,
            workspace,
            task.wait
        )
        if a.walkKey ~= key or s.closing or a.rest ~= moving or r.job then
            return
        end
        if ok and arrived and active() then
            local interest = if visit then s.scene:point(2, -30.4) else s.scene:point(C.Hearth[1], C.Hearth[2])
            s.scene:move(a, a.pos, interest - a.pos)
            s.scene:relax(a, activity)
        else
            if not ok then
                warn("[Camp] Social route", r.index, arrived)
            end
            s.scene:relax(a, nil)
            a.nextWalk = os.clock() + C.RetrySeconds
        end
    end)
end
local function heartbeat(s)
    if s.closing or s.paused or os.time() >= s.handle.expires then
        return
    end
    local d, scene = s.handle.data, s.scene
    local char = s.player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local here = if root then root.CFrame.Position - scene.offset else nil
    -- Repeat only for a player who actually visits the lit tree. Limit the pathfinding burst.
    if
        d.fete
        and here
        and os.clock() >= (s.nextFestival or 0)
        and B.close(C.FestivalPoint, { here.X, here.Z }) < 16
    then
        s.feast = os.clock()
        s.nextFestival = s.feast + 93
    end
    if
        s.feast and (not here or os.clock() > s.feast + 36 or B.close(C.FestivalPoint, { here.X, here.Z }) > 23)
    then
        s.feast = nil
    end
    local function clear(x, z, w, h)
        if here and math.abs(here.X - x) < w and math.abs(here.Z - z) < h then
            return false
        end
        for _, a in scene.actors do
            local rel = a.pos - scene.offset
            if math.abs(rel.X - x) < w and math.abs(rel.Z - z) < h then
                return false
            end
        end
        return true
    end
    local changed = M.recover(d, os.time(), function(i)
        local tree = C.Trees[i]
        return clear(tree[1], tree[2], 1.85, 1.85)
    end)
    local groundBlocked = false
    -- While the player is at the feast, postpone only *unassigned* replenishment.
    -- Existing work and queued orders keep running. Leaving town resumes production.
    local assigned = if s.feast and #d.orders == 0
        then {}
        else M.dispatch(d, {
            position = function(r)
                local pos = scene.actors[r.id].pos - scene.offset
                return { pos.X, pos.Z }
            end,
            ready = function(id)
                return (s.skip[id] or 0) <= os.clock()
            end,
            treeAvailable = function(i)
                return scene:tree(i)
            end,
            ground = function(x, z, turn)
                local w, h = P.size(C, turn)
                local why = if clear(x, z, w + 0.15, h + 0.15)
                    then Footprint(workspace, scene.camp, scene.offset, C, P, x, z, turn)
                    else "Отойди от контура"
                if why then
                    groundBlocked = true
                end
                return why
            end,
        })
    local working, assignedRole = false, false
    for _, r in d.residents do
        if r.job then
            working = true
        end
        if r.role then
            assignedRole = true
        end
    end
    local status = nil
    if #d.orders > 0 and not working then
        if not assignedRole then
            status = "В лагере назначь строительницу."
        elseif groundBlocked then
            status = "Освободи площадку или отмени план."
        elseif not B.has(d, C.Buildings[B.kind(d.orders[1])].requires, true) then
            status = "Нужна постройка «"
                .. C.Buildings[C.Buildings[B.kind(d.orders[1])].requires].label
                .. "»"
        elseif d.wood < C.TentCost then
            status = "Ждём свободное дерево или путь."
        else
            status = "Ищем обход. Повторим автоматически."
        end
    end
    local notify = status ~= s.waiting
    s.waiting = status
    if changed or #assigned > 0 then
        sync(s)
    elseif notify then
        emit(s)
    end
    for _, r in d.residents do
        if r.job then
            runJob(s, r)
        else
            rest(s, r)
        end
    end
end
local function handle(player, msg)
    local s = sessions[player]
    if not s or s.closing or type(msg) ~= "table" then
        return
    end
    local now = os.clock()
    if now - s.lastPing < 0.12 and msg.op == "sync" then
        return
    end
    if now - s.lastPing < 0.08 and s.recentRequest then
        return
    end
    s.recentRequest = msg.op ~= "sync"
    s.lastPing = now
    if msg.op == "sync" then
        emit(s)
        return
    end
    if s.paused or os.time() >= s.handle.expires then
        emit(s, "Сеанс сохранения закончился. Перезайди.", false)
        return
    end
    if s.fitting then
        emit(s, "Идёт примерка. Дождись результата.", false)
        return
    end
    if now - s.lastCommand < 0.32 then
        emit(s, "Подожди мгновение", false)
        return
    end
    s.lastCommand = now
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then
        emit(s, "Дождись появления", false)
        return
    end
    local scene = s.scene
    local rpos = root.CFrame.Position - scene.offset
    if math.abs(rpos.Y) > 14 or math.abs(rpos.X) > C.EdgeX + 1 or math.abs(rpos.Z) > C.EdgeZ + 1 then
        emit(s, "Вернись в лагерь", false)
        return
    end
    local ctx = {
        owner = player.UserId,
        pos = { rpos.X, rpos.Z },
        atBook = (root.CFrame.Position - scene.camp.Book.Touch.CFrame.Position).Magnitude <= C.BookRange,
        treeAvailable = function(i)
            return scene:tree(i)
        end,
        ground = function(x, z, turn, relocating)
            if relocating or msg.op == "build" then
                for _, a in scene.actors do
                    local rel = a.pos - scene.offset
                    if P.intersects(C, x, z, turn, rel.X, rel.Z, 0.65, 0.65, 0, 0.15) then
                        return "Подожди, пока жительница отойдёт"
                    end
                end
            end
            return Footprint(workspace, scene.camp, scene.offset, C, P, x, z, turn, relocating)
        end,
    }
    -- Only server-defined, permanently reserved pads can be destinations.
    -- A character can never choose another plot or supply a CFrame in the remote.
    local landing = nil
    ctx.landing = function(destination)
        if now < (s.nextRide or 0) then
            return false
        end
        local spot = scene:point(destination.x, destination.z)
        local scan = OverlapParams.new()
        scan.FilterType = Enum.RaycastFilterType.Include
        scan.FilterDescendantsInstances = { scene.camp }
        scan.RespectCanCollide = true
        for _, part in
            workspace:GetPartBoundsInBox(
                CFrame.new(spot + Vector3.new(0, 3.4, 0)),
                Vector3.new(2.2, 5.25, 2.2),
                scan
            )
        do
            if part.CanCollide then
                return false
            end
        end
        local aim = if destination == C.Home
            then scene:point(C.Book[1], C.Book[2])
            else spot + Vector3.new(0, 0, -5)
        landing = CFrame.lookAt(spot + Vector3.new(0, 3.8, 0), aim + Vector3.new(0, 3.8, 0))
        return true
    end
    local replacement = nil
    if msg.op == "dress" then
        local before = s.handle.data
        local permitted, reason, preview = M.command(M.copy(before), ctx, msg)
        if not permitted then
            emit(s, reason, false)
            return
        end
        local actor = scene.actors[preview.id]
        if not actor or actor.group:GetAttribute("View") == "Loading" then
            emit(s, "Подожди загрузку образа", false)
            return
        end
        if now < (s.nextFit or 0) then
            emit(s, "Подожди несколько секунд между примерками", false)
            return
        end
        s.fitting = true
        s.nextFit = now + 6
        emit(s, "Примеряем наряд…")
        -- Loading can yield. Do not debit a command or remove the previous rig until verified.
        local loaded, rig = pcall(Avatar.build, A, preview, Players, 1)
        s.fitting = nil
        if not loaded or not rig then
            emit(s, "Наряд не загрузился. Оставили прежний.", false)
            return
        end
        if s.closing or s.paused or sessions[player] ~= s or os.time() >= s.handle.expires then
            rig.model:Destroy()
            return
        end
        replacement = rig
    end
    local ok, note, r = M.command(s.handle.data, ctx, msg)
    if not ok then
        if replacement then
            replacement.model:Destroy()
        end
        emit(s, note, false)
        return
    end
    if msg.op == "role" or msg.op == "plan" or msg.op == "policy" or msg.op == "pause" then
        s.feast = nil
    end
    if replacement then
        scene:install(r, replacement)
    end
    if landing and msg.op == "ride" then
        s.nextRide = now + 2
        char:PivotTo(landing)
    end
    sync(s, note, { op = msg.op, id = r.id })
    if r.job then
        runJob(s, r)
    end
    if msg.op == "plan" or msg.op == "role" or msg.op == "policy" or msg.op == "pause" or msg.op == "first" then
        heartbeat(s)
    end
end
request.OnServerEvent:Connect(handle)
local function shutdown(s)
    if s.closing then
        return
    end
    s.closing = true
    if s.link then
        s.link:Disconnect()
    end
    if s.appearance then
        s.appearance:Disconnect()
    end
    s.scene:destroy()
    slots[s.slot] = nil
    while s.handle.busy do
        task.wait(0.1)
    end
    save(s, true)
    sessions[s.player] = nil
end
local function spawnCharacter(s)
    if s.closing or not s.player.Parent then
        return
    end
    local ok, err = pcall(function()
        s.player:LoadCharacterAsync()
    end)
    if not ok and not s.closing then
        warn("[Camp] Spawn failed", err)
        task.delay(4, spawnCharacter, s)
    end
end
local function enter(player)
    if sessions[player] or joining[player] or closing then
        return
    end
    joining[player] = true
    local seed = Random.new():NextInteger(1, 2147483646)
    local handle, err = storage.open(player.UserId, seed, Http:GenerateGUID(false))
    if not handle then
        joining[player] = nil
        warn("[Camp] Cannot open profile", err)
        if player.Parent then
            player:Kick(
                "Не удалось безопасно загрузить поляну. Подожди пару минут и войди снова."
            )
        end
        return
    end
    if not player.Parent or closing then
        storage.write(handle, true)
        joining[player] = nil
        return
    end
    local slot = 0
    while slots[slot] do
        slot += 1
    end
    slots[slot] = player
    local scene = Scene.create(C, T, A, Avatar, Players, template, RS.Tent, slot, player.UserId, RS.Buildings)
    local s = {
        handle = handle,
        player = player,
        scene = scene,
        slot = slot,
        running = {},
        skip = {},
        lastPing = -10,
        lastCommand = -10,
        paused = false,
    }
    sessions[player] = s
    joining[player] = nil
    scene:sync(handle.data)
    player.RespawnLocation = scene.camp.Start
    player.CameraMode = Enum.CameraMode.LockFirstPerson
    s.appearance = player.CharacterAppearanceLoaded:Connect(function(char)
        if not s.closing and player.Character == char then
            scene:fitToPlayer(char)
        end
    end)
    s.link = player.CharacterAdded:Connect(function(char)
        local root = char:WaitForChild("HumanoidRootPart", 12)
        local hum = char:WaitForChild("Humanoid", 12)
        if not root or not hum or s.closing then
            return
        end
        local start = scene.offset + Vector3.new(C.Spawn[1], 3.8, C.Spawn[2])
        char:PivotTo(CFrame.lookAt(start, scene.offset + Vector3.new(-3, 3.8, -1)))
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        scene:fitToPlayer(char)
        task.delay(1.4, function()
            if not s.closing and player.Character == char then
                scene:fitToPlayer(char)
            end
        end)
        hum.Died:Once(function()
            task.delay(2, spawnCharacter, s)
        end)
        emit(s)
    end)
    for _, r in handle.data.residents do
        if r.job then
            runJob(s, r)
        end
    end
    task.spawn(spawnCharacter, s)
    task.spawn(function()
        while not s.closing do
            task.wait(C.WorkTick)
            if not s.closing then
                heartbeat(s)
            end
        end
    end)
    task.spawn(function()
        while not s.closing do
            task.wait(C.SavePeriod)
            if not s.closing then
                save(s, false)
            end
        end
    end)
end
Players.PlayerRemoving:Connect(function(player)
    local s = sessions[player]
    if s then
        shutdown(s)
    end
end)
Players.PlayerAdded:Connect(enter)
for _, player in Players:GetPlayers() do
    task.spawn(enter, player)
end
game:BindToClose(function()
    closing = true
    for _, s in sessions do
        task.spawn(shutdown, s)
    end
    local deadline = os.clock() + 25
    while (next(sessions) or next(joining)) and os.clock() < deadline do
        task.wait(0.1)
    end
end)
