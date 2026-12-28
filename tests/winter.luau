-- Deterministic checks. Never use a Roblox service or a user profile.
local C = require("../src/shared/Config")
local A = require("../src/server/Appearance")
local P = require("../src/shared/Placement")
local M = require("../src/server/Core").create(
    C,
    A,
    P,
    require("../src/shared/Town"),
    require("../src/server/Economy")
)
local Profiles = require("../src/server/Profiles")
local owner, clock = 81, 1000
local p = M.new(owner, 3127)
local closed = {}
local ctx = {
    owner = owner,
    pos = { 0, 14 },
    atBook = true,
    position = function()
        return { 11, -5 }
    end,
    treeAvailable = function(i)
        return not closed["tree" .. i]
    end,
    ground = function(x)
        return if closed[x] then "Занято" else nil
    end,
    ready = function(id)
        return closed[id] ~= true
    end,
}
local function valid()
    assert(M.valid(p, owner), "invalid save")
    assert(M.restore(p, owner), "lost save")
end
local function cmd(op, i, extra, expect)
    local req = extra or {}
    req.id = if i then p.residents[i].id else nil
    req.op = op
    req.seq = p.seq + 1
    local revision = p.revision
    local ok, msg = M.command(p, ctx, req)
    assert(ok == (expect ~= false), msg)
    assert(p.revision == revision + (if ok then 1 else 0))
    if ok then
        assert(not M.command(p, ctx, req))
    end
    valid()
end
local function dispatch()
    local seq = p.seq
    local assigned = M.dispatch(p, ctx)
    assert(seq == p.seq)
    valid()
    return #assigned
end
local function step(i, success)
    local r = p.residents[i]
    local j = assert(r.job)
    local k = j.step
    assert(M.advance(p, r.id, j.token, k, success ~= false, clock))
    assert(not M.advance(p, r.id, j.token, k, true, clock), "replayed step")
    valid()
end
local function finish(i)
    while p.residents[i].job do
        step(i)
    end
end
cmd("summon")
local legacy = M.copy(p)
legacy.schema = 1
legacy.orders, legacy.regrow, legacy.harvests = nil, nil, nil
local original = legacy.residents[1]
original.kind = "Vampire"
original.look = {
    version = 1,
    dress = "A01",
    shirt = 118193585818040,
    pants = 139942721974594,
    skirt = 100120486998388,
    eyes = 108644039980964,
    hair = 126732384112068,
    hat = 90609696120160,
    fang = 88277384460891,
    collar = 136122801262927,
    skin = { 255, 234, 229 },
    body = table.clone(A.body),
}
legacy.trees = table.create(9, 0)
legacy.trees[6] = 1
legacy.wood = 4
local old = { state = legacy, expires = 0 }
local imported = 0
local readOnly = {
    GetAsync = function(_, key)
        assert(key == "glade/81")
        imported += 1
        return old
    end,
}
local db = Profiles.memory()
local latest
local write = db.UpdateAsync
db.GetAsync = function()
    return latest
end
db.UpdateAsync = function(self, k, edit)
    latest = write(self, k, edit)
    return latest
end
local S = Profiles.create(C, M, db, function()
    return clock
end, function() end, readOnly)
old.lock = "previous"
old.expires = 1012
assert(not S.open(owner, 27, "v2"))
old.lock, old.expires = nil, 0
local handle = assert(S.open(owner, 27, "v2"))
local copy = handle.data
assert(copy.schema == 3 and #copy.trees == #C.Trees and copy.trees[6] == 1 and copy.wood == 4)
assert(copy.residents[1].id == p.residents[1].id and copy.residents[1].look.version == 1)
assert(copy.harvests == 1 and copy.regrow[6] == 1)
assert(M.recover(copy, clock, function()
    return true
end))
assert(copy.regrow[6] == clock + C.RegrowSeconds)
assert(S.write(handle, true))
assert(S.open(owner, 89, "resume").data.seed == 3127 and imported == 2)
assert(#legacy.trees == 9 and not legacy.regrow and legacy.schema == 1)
table.remove(legacy.trees)
assert(not M.restore(legacy, owner))
print("PASS: Moon read-only migration, active lease blocked, no overwrite or reseed, damaged source denied")
cmd("plan", 1, { x = 10.375, z = 12.125, turn = 1 })
assert(#p.orders == 1 and p.residents[1].role == "builder" and p.wood == 0)
cmd("plan", 1, { x = 10.375, z = 12.125, turn = 2 }, false)
cmd("plan", 1, { x = 250, z = 12, turn = 1 }, false)
cmd("role", 1, { role = "unknown" }, false)
cmd("plan", 1, { x = -12.2, z = 13.125, turn = 0 })
local first, second = p.orders[1].id, p.orders[2].id
cmd("first", 1, { order = second })
assert(p.orders[1].id == second)
local seq = p.seq
assert(dispatch() == 1 and p.residents[1].job.tree == 1)
assert(dispatch() == 0)
step(1, false)
closed[1] = true
assert(dispatch() == 1 and p.residents[1].job.tree ~= 1)
step(1)
step(1)
assert(p.wood == 0)
p = assert(M.restore(p, owner))
finish(1)
assert(p.wood == 4 and p.harvests == 1)
assert(dispatch() == 1 and p.tents[1].id == second and p.wood == 0)
step(1)
step(1)
p = assert(M.restore(p, owner))
step(1, false)
assert(#p.tents == 0 and p.orders[1].id == second and p.wood == 4)
closed[second] = true
assert(dispatch() == 1 and p.tents[1].id == first)
finish(1)
closed[second] = nil
assert(dispatch() == 1)
finish(1)
assert(dispatch() == 1 and #p.orders == 0 and p.tents[2].id == second)
p = assert(M.restore(p, owner))
finish(1)
assert(p.seq == seq and #p.tents == 2 and p.tents[2].stage == 3 and p.wood == 0)
assert(dispatch() == 0)
print(
    "PASS: two free positions, priority, cooldown and retry, two automatic deliveries / builds, no extra command"
)
cmd("plan", 1, { x = -9, z = 26, turn = 3 })
cmd("drop", 1, { order = p.orders[1].id })
cmd("drop", 1, { order = "unknown" }, false)
for i = 2, C.MaxResidents do
    cmd("summon")
end
for i = 1, C.MaxResidents do
    cmd("role", i, { role = "wood" })
end
assert(dispatch() == C.MaxResidents)
local tokens, trees = {}, {}
for i, r in p.residents do
    assert(r.job.token < 0 and not tokens[r.job.token] and not trees[r.job.tree])
    tokens[r.job.token] = true
    trees[r.job.tree] = true
end
local stopped = p.residents[2].job
cmd("cancel", 2, { token = stopped.token })
assert(not p.residents[2].role and not p.residents[2].job)
cmd("role", 3, { role = "rest" })
assert(p.residents[3].job and not p.residents[3].role)
for i = 1, C.MaxResidents do
    finish(i)
end
while dispatch() > 0 do
    for i = 1, C.MaxResidents do
        finish(i)
    end
end
assert(p.wood == C.StockTarget)
assert(not M.recover(p, clock + C.RegrowSeconds - 1, function()
    return true
end))
clock += C.RegrowSeconds
assert(not M.recover(p, clock, function()
    return false
end))
assert(M.recover(p, clock, function()
    return true
end))
for _, n in p.trees do
    assert(n == 0)
end
valid()
cmd("plan", 1, { x = -9.5, z = 26.25, turn = 2 })
assert(dispatch() == 2)
assert(p.residents[1].job.type == "build" and p.residents[4].job.type == "log")
finish(1)
finish(4)
assert(p.wood == C.StockTarget and #p.tents == 3 and dispatch() == 0)
local bad = M.copy(p)
bad.harvests += 1
assert(not M.restore(bad, owner))
bad = M.copy(p)
bad.orders = { { id = "Q222", x = 10.375, z = 12.125, turn = 1 } }
assert(not M.restore(bad, owner))
print(
    "PASS: parallel work without double claim, immediate stop or finish shift, automatic restock and safe regrowth"
)
local blank = { tents = {}, orders = {} }
local sample = 0
for i = 0, 7 do
    local turn = i * 0.5
    for _, point in { { -93.35, -30.125 }, { 52.375, -6.5 }, { -38.75, 51.625 }, { 6.8125, -76.125 } } do
        local x, z = table.unpack(point)
        local why = P.site(C, blank, x, z, turn, { x, z + 10 })
        assert(not why, tostring(why))
        local shape = { id = "Q99", x = x, z = z, turn = turn }
        for j = 0, 7 do
            assert(P.site(C, { tents = { shape } }, x + 1, z - 1, j * 0.5))
            assert(P.site(C, { tents = {}, orders = { shape } }, x + 1, z - 1, j * 0.5))
            sample += 1
        end
    end
end
assert(P.site(C, blank, 52.375, -6.5, 3.6))
assert(P.site(C, blank, 41.5, 22, 0.5))
assert(P.site(C, blank, 157.9, 41, 1.5))
assert(not P.intersects(C, 0, 0, 0.5, 5.4, 5.2, 0.01, 0.01, 0, 0))
assert(P.intersects(C, 0, 0, 0.5, 3.1, -2.1, 0.1, 0.1, 0, 0))
print(
    "PASS: eight rotations at four fractional sites, both banks,",
    sample,
    "queued and built overlap pairs, corners and water"
)
