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
local now = 1000
local function clock()
    return now
end
local db = Profiles.memory()
local S = Profiles.create(C, M, db, clock, function() end)
local owner = 777
local s = assert(S.open(owner, 624, "S1"))
local p = s.data
local ctx = {
    owner = owner,
    pos = { 0, 14 },
    atBook = true,
    ground = function()
        return nil
    end,
    treeAvailable = function()
        return true
    end,
}
local function cmd(req, ok)
    req.seq = req.seq or p.seq + 1
    local revision = p.revision
    local success, msg, r = M.command(p, ctx, req)
    assert(success == ok, tostring(req.op) .. " " .. tostring(msg))
    assert(p.revision == revision + (if ok then 1 else 0))
    assert(M.valid(p, owner))
    if ok then
        assert(not M.command(p, ctx, req), "duplicate")
        assert(p.revision == revision + 1)
    end
    return r
end
local function advance(r, expected, success)
    local j = r.job
    assert(j and j.step == expected, expected)
    assert(M.advance(p, r.id, j.token, expected, success ~= false))
    assert(not M.advance(p, r.id, j.token, expected, true), "stale callback")
    assert(M.valid(p, owner), "invalid " .. expected)
end
ctx.owner = 778
cmd({ op = "summon" }, false)
ctx.owner = owner
ctx.pos = { 0, -30 }
cmd({ op = "summon" }, false)
ctx.pos = { 0, 14 }
ctx.atBook = false
cmd({ op = "summon" }, false)
ctx.atBook = true
local a = cmd({ op = "summon", kind = "Human", age = 120, wood = 100, AssetId = 1 }, true)
local b = cmd({ op = "summon" }, true)
assert(a.kind ~= "Human" and a.age <= 25 and a.name ~= b.name and a.id ~= b.id and p.wood == 0)
local function build(x, z, rot, pass)
    return cmd({ op = "build", id = a.id, x = x, z = z, turn = rot }, pass)
end
local function log(r, tree, pass)
    return cmd({ op = "log", id = r.id, tree = tree }, pass)
end
build(10, 12, 0, false)
for _, n in { 0, -3, 1.5, #C.Trees + 1, "2", 0 / 0, math.huge, {} } do
    log(a, n, false)
end
ctx.treeAvailable = function()
    return false
end
log(a, 1, false)
ctx.treeAvailable = function()
    return true
end
log(a, 1, true)
log(b, 1, false)
advance(a, "walk", false)
log(a, 1, true)
advance(a, "walk")
local tok = a.job.token
cmd({ op = "cancel", token = tok, id = a.id }, true)
assert(not M.advance(p, a.id, tok, "chop", true))
log(a, 1, true)
advance(a, "walk")
advance(a, "chop")
assert(p.wood == 0)
assert(S.write(s, true))
assert(not S.write(s, false))
s = assert(S.open(owner, 999, "S2"))
p = s.data
a, b = p.residents[1], p.residents[2]
assert(p.seed == 624 and a.job.step == "carry" and a.job.tree == 1)
advance(a, "carry")
assert(p.wood == 0)
advance(a, "deposit")
assert(p.wood == C.WoodPerDelivery and p.trees[1] == 1)
log(a, 1, false)
for _, site in
    {
        { 31, 4, 0 },
        { 1, 5, 1 },
        { -6, -1, 2 },
        { -17, -13, 1 },
        { 10, 12, 4 },
        { 10, 12, -1 },
        { 0, 14, 0 },
        { -40, 1, 0 },
        { 1e27, 3, 0 },
        { 10, 0 / 0, 1 },
        { 1, 1, {} },
        { 10.5, 12, 1.08 },
        { -25, -20, 1 },
        { 11, -6, 2 },
    }
do
    build(site[1], site[2], site[3], false)
end
assert(P.slope({ 0, 0, 0, 0, 0, 0, 0.55, 0, 0 }) and not P.slope(table.create(9, 0)) and P.slope({}))
ctx.ground = function()
    return "Преграда"
end
build(10, 12, 1, false)
ctx.ground = function()
    return nil
end
for _, stage in { "supply", "bring", "base", "frame" } do
    build(10, 12, 1, true)
    assert(p.wood == 0 and #p.tents == 1)
    while a.job.step ~= stage do
        advance(a, a.job.step)
    end
    local token = a.job.token
    cmd({ op = "cancel", token = token, id = a.id }, true)
    assert(not M.advance(p, a.id, token, stage, true))
    assert(p.wood == C.TentCost and #p.tents == 0)
end
build(10, 12, 1, true)
advance(a, "supply")
advance(a, "bring")
advance(a, "base")
assert(#p.tents == 1 and p.tents[1].stage == 2)
local id, hat, age = a.id, a.look.hat, a.age
assert(S.write(s, true))
s = assert(S.open(owner, 456, "S3"))
p = s.data
a = p.residents[1]
assert(a.id == id and a.look.hat == hat and a.age == age and a.job.step == "frame")
advance(a, "frame")
assert(p.tents[1].stage == 3 and p.wood == 0 and not a.job)
assert(S.write(s, true))
s = assert(S.open(owner, 999, "S4"))
p = s.data
assert(p.tents[1].stage == 3 and p.tents[1].turn == 1 and p.residents[1].id == id)
assert(P.site(C, p, 10, 12, 3, ctx.pos))
assert(not S.open(owner, 999, "another"))
local other = assert(S.open(778, 999, "other"))
assert(not M.command(other.data, ctx, { op = "summon", seq = 1 }))
assert(not M.restore(p, 778))
local legacy = M.copy(p)
legacy.harvests, legacy.orders, legacy.regrow = nil, nil, nil
while #legacy.trees > 9 do
    table.remove(legacy.trees)
end
legacy.schema = 0
legacy.world = nil
assert(M.restore(legacy, owner).world == C.World)
legacy.schema = 52
assert(not M.restore(legacy, owner))
now += C.LeaseSeconds + 1
local s5 = assert(S.open(owner, 999, "S5"))
assert(not S.write(s, false) and S.write(s5, false))
local bad = { expires = 0, state = { wood = 80 } }
local fake = {
    UpdateAsync = function(_, _, fn)
        local result = fn(bad)
        assert(result == nil)
        return nil
    end,
}
assert(not Profiles.create(C, M, fake, clock, function() end).open(1, 1, "bad"))
local attempts = 0
local down = {
    UpdateAsync = function()
        attempts += 1
        error("offline")
    end,
}
local fail, reason = Profiles.create(C, M, down, clock, function() end).open(1, 1, "offline")
assert(not fail and reason == "unavailable" and attempts == 3)
print("PASS: summon > log > carry > reconnect > depot > build > reconnect at frame > complete > reconnect")
print(
    "PASS: replay, ownership, contention, distance, cancellation, rollback at 4 stages, slope, invalid save, offline and lease expiry"
)
