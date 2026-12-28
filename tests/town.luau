-- Real scheduler + save code. No Roblox connection, account, clock or random tests needed.
local C = require("../src/shared/Config")
local P = require("../src/shared/Placement")
local T = require("../src/shared/Town")
local A = require("../src/server/Appearance")
local E = require("../src/server/Economy")
local M = require("../src/server/Core").create(C, A, P, T, E)
local Profiles = require("../src/server/Profiles")
local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in a do
        if not same(v, b[k]) then
            return false
        end
    end
    for k in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end
local sites = table.clone(require("./sites"))
sites[5] = { -22, 31 }
local ctx = {
    owner = 190,
    atBook = true,
    pos = { 0, 14 },
    treeAvailable = function()
        return true
    end,
    ground = function()
        return nil
    end,
    landing = function()
        return true
    end,
}
local turns, restored, crafts, stops, done = 0, 0, 0, 0, 0
local function campaign(workers)
    local p = M.new(ctx.owner, 1235 + workers)
    local function validate()
        assert(M.valid(p, ctx.owner))
        local copy = assert(M.restore(p, ctx.owner))
        assert(same(copy, p))
        restored += 1
        p = copy
    end
    local function cmd(t, reject)
        t.seq = p.seq + 1
        t.id = t.id or (p.residents[1] and p.residents[1].id)
        local before = M.copy(p)
        local ok, msg = M.command(p, ctx, t)
        assert(ok == not reject, t.op .. " " .. tostring(msg))
        if reject then
            assert(same(before, p))
        else
            assert(not M.command(p, ctx, t))
        end
        validate()
    end
    ctx.pos = { 0, 14 }
    for i = 1, workers do
        cmd({ op = "summon" })
    end
    cmd({ op = "plan", kind = "oven", x = 10, z = 12, turn = 0 }, true)
    cmd({ op = "plan", kind = "bogus", x = 10, z = 12, turn = 0 }, true)
    for i, k in C.BuildList do
        cmd({ op = "plan", kind = k, x = sites[i][1], z = sites[i][2], turn = 0 })
    end
    for i = 2, workers do
        cmd({ op = "role", role = if i == 3 then "wood" else "maker", id = p.residents[i].id })
    end
    local reset, broken = {}, {}
    local function tick()
        M.dispatch(p, ctx)
        validate()
        local active = false
        local locks = {}
        for i = 1, #p.residents do
            local r = p.residents[i]
            local j = r.job
            if j then
                active = true
                turns += 1
                if j.type == "craft" then
                    assert(not locks[j.tent], "double booking")
                    locks[j.tent] = true
                    if not reset[j.recipe] and j.step == "basket" then
                        reset[j.recipe] = true
                        cmd({ op = "cancel", id = r.id, token = j.token })
                        stops += 1
                        cmd({ op = "role", id = r.id, role = r.role or "builder" })
                        continue
                    end
                end
                local step = j.step
                local interrupt = j.type == "craft" and not broken[j.recipe] and step == "make"
                if interrupt then
                    broken[j.recipe] = true
                    stops += 1
                end
                if j.type == "craft" and step == "shelve" then
                    crafts += 1
                end
                assert(M.advance(p, r.id, j.token, step, not interrupt, 1000 + turns))
                assert(not M.advance(p, r.id, j.token, step, true, 1000 + turns))
                if step == "frame" then
                    done += 1
                end
                validate()
            end
        end
        return active
    end
    local function fill()
        for j = 1, 400 do
            if not tick() then
                return
            end
            if j % 35 == 0 then
                M.recover(p, 10000 + turns * 500, function()
                    return true
                end)
            end
        end
        error("scheduler did not settle")
    end
    fill()
    assert(T.has(p, "lodge") and p.plank >= 6 and p.berry >= 6 and p.pie >= 4 and #p.tents == 5)
    assert(#p.orders == 0)
    local mill
    for _, t in p.tents do
        if t.kind == "mill" then
            mill = t.id
        end
    end
    cmd({ op = "pause", site = mill, pause = true })
    cmd({ op = "move", site = mill, x = 10, z = 12, turn = 1 }, true)
    ctx.pos = { -70, 0 }
    cmd({ op = "move", site = mill, x = -62, z = 0, turn = 0.5 })
    assert(M.site(p, mill).paused and M.site(p, mill).x == -62)
    cmd({ op = "pause", site = mill, pause = false })
    cmd({ op = "policy", policy = "orders" })
    cmd({ op = "beacon", index = 1 }, true)
    cmd({ op = "gift", index = 1 }, true)
    cmd({ op = "tint", index = 2 }, true)
    cmd({ op = "ride", from = 0, index = 2 }, true)
    ctx.pos = { C.FestivalPoint.x, C.FestivalPoint.z }
    cmd({ op = "festival" }, true)
    for i, point in C.Stations do
        ctx.pos = { point.x, point.z }
        cmd({ op = "beacon", index = i })
        cmd({ op = "beacon", index = i }, true)
        cmd({ op = "ride", from = i, index = 0 })
        ctx.landing = function()
            return false
        end
        cmd({ op = "ride", from = i, index = 0 }, true)
        ctx.landing = function()
            return true
        end
    end
    ctx.pos = { C.FestivalPoint.x, C.FestivalPoint.z }
    cmd({ op = "festival" })
    cmd({ op = "festival" }, true)
    assert(p.fete and p.theme == 2)
    assert(not tick())
    cmd({ op = "policy", policy = "fair" })
    fill()
    assert(p.pie >= 8 and p.plank >= 12 and p.berry >= 12)
    ctx.pos = { C.Fair.x, C.Fair.z }
    for i = 1, 6 do
        cmd({ op = "sell", trade = i - 1 })
        cmd({ op = "sell", trade = i - 1 }, true)
        fill()
    end
    local old = M.copy(p)
    old.wishes = nil
    assert(same(assert(M.restore(old, ctx.owner)), p))
    cmd({ op = "tint", index = 5 }, true)
    cmd({ op = "wish", index = 1 }, true) -- still at the fair
    ctx.pos = { C.Window.x, C.Window.z }
    cmd({ op = "wish", index = 6, id = "unknown" }, true)
    for i, r in p.residents do
        cmd({ op = "wish", index = i, id = r.id, amount = 0 })
        cmd({ op = "wish", index = i, id = r.id }, true)
    end
    assert(T.count(p.wishes) == workers)
    cmd({ op = "tint", index = 5 }, workers < 3)
    local fakeWish = M.copy(p)
    fakeWish.wishes[1] = false
    assert(not M.restore(fakeWish, ctx.owner))
    print("PASS: resident wishes, 1 per NPC, rejoin and ledger checks", workers)
    cmd({ op = "tint", index = 4 })
    cmd({ op = "tint", index = 3 }, true)
    for i, point in C.Presents do
        ctx.pos = { point.x, point.z }
        cmd({ op = "gift", index = i })
        cmd({ op = "gift", index = i }, true)
    end
    cmd({ op = "tint", index = 3 })
    assert(T.district(C, p) == "Сердце зимы")
    for _, k in C.Goods do
        local data = M.copy(p)
        data[k] += 1
        assert(not M.restore(data, ctx.owner), "unearned " .. k)
    end
    local fake = M.copy(p)
    fake.batches.oven += 1
    assert(not M.restore(fake, ctx.owner))
    print(
        "PASS town",
        workers,
        "workers",
        p.trades,
        "rotating orders, projects completed",
        #p.tents,
        "stock",
        p.wood,
        p.plank,
        p.berry,
        p.pie
    )
end
for workers = 1, C.MaxResidents do
    campaign(workers)
end
print(
    "PASS economy",
    turns,
    "transitions",
    restored,
    "profile roundtrips",
    crafts,
    "deliveries",
    stops,
    "cancel/failure cases",
    done,
    "buildings"
)
-- Import the shape of Winter #2 with one half-built building and another queued, before a dormant Moon profile.
local winter = M.new(ctx.owner, 97)
ctx.pos = { 0, 14 }
local function winterCmd(t)
    t.seq = winter.seq + 1
    t.id = winter.residents[1] and winter.residents[1].id
    assert(M.command(winter, ctx, t))
end
winterCmd({ op = "summon" })
winterCmd({ op = "plan", x = 10, z = 12, turn = 1.5 })
winterCmd({ op = "plan", x = -12, z = 13, turn = 0 })
for _ = 1, 6 do
    M.dispatch(winter, ctx)
    local r = winter.residents[1]
    local j = assert(r.job)
    assert(M.advance(winter, r.id, j.token, j.step, true, 2000))
end
assert(winter.tents[1].stage == 1 and winter.wood == 0)
for _, k in { "plank", "berry", "pie", "presents", "fete", "lights", "batches", "theme", "policy", "trades" } do
    winter[k] = nil
end
while #winter.trees > 27 do
    table.remove(winter.trees)
    table.remove(winter.regrow)
end
winter.schema = 2
local original = M.copy(winter)
local current = nil
local reads = 0
local prev = {
    GetAsync = function()
        reads += 1
        return { state = winter, expires = 0 }
    end,
    UpdateAsync = function()
        error("old store write")
    end,
}
local store = {
    GetAsync = function()
        return current
    end,
    UpdateAsync = function(_, _, fn)
        local data = fn(current)
        if data then
            current = M.copy(data)
        end
        return data
    end,
}
local older = {
    GetAsync = function()
        error("no fallback when winter exists")
    end,
}
local S = Profiles.create(C, M, store, function()
    return 3000
end, function() end, older, prev)
local handle = assert(S.open(ctx.owner, 452, "import"))
assert(handle.data.schema == 3 and #handle.data.trees == #C.Trees and #handle.data.orders == 1)
local who = handle.data.residents[1]
assert(M.advance(handle.data, who.id, who.job.token, who.job.step, true, 3000))
assert(S.write(handle, true))
handle = assert(S.open(ctx.owner, 452, "rejoin"))
who = handle.data.residents[1]
assert(
    M.command(
        handle.data,
        ctx,
        { op = "cancel", id = who.id, seq = handle.data.seq + 1, token = who.job.token }
    )
)
assert(handle.data.wood == 4 and #handle.data.orders == 1)
assert(S.write(handle, true) and reads == 1 and same(winter, original))
table.remove(winter.trees)
assert(not M.restore(winter, ctx.owner))
print(
    "PASS Winter 2 -> Solstice 3 first login, in-flight reservation, old store untouched, one refund and one import"
)
