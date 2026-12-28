local A = require("../src/server/Appearance")
local T = require("../src/shared/Text")
local ages, sets = {}, {}
for age = 14, 25 do
    for _, row in T.wardrobe do
        assert(A.canWear(age, row[1]) == (age >= row[3]))
    end
end
assert(not A.canWear(14, "W09") and not A.canWear(25, 131421134) and not A.canWear(18, "D01"))
for i = 1, 10000 do
    local id = "test/" .. i .. "/1"
    local r = A.make(id, i, 1, {})
    local b = A.make(id, i, 1, {})
    assert(A.valid(r) and A.valid(b) and r.name == b.name and r.kind == b.kind and r.age == b.age)
    for k, v in r.look do
        if type(v) == "table" then
            for slot, a in v do
                assert(a == b.look[k][slot])
            end
        else
            assert(v == b.look[k])
        end
    end
    local a = A.description(r, 1)
    for _, v in { a.HairAccessory, a.FaceAccessory, a.HatAccessory } do
        assert(not v:match("[^0-9,]"))
    end
    assert(r.age >= 18 or table.find({ "A01", "W01", "W02", "W04", "W05", "W06", "W07" }, r.look.dress))
    assert(r.look.version == 2)
    if r.age < 18 then
        assert(not pcall(A.description, r, 2))
    end
    local k = r.kind .. (r.age < 18 and " junior" or " adult")
    sets[k] = sets[k] or {}
    sets[k][r.look.dress .. a.HairAccessory .. a.FaceAccessory .. a.HatAccessory] = true
    ages[r.age] = true
end
for i = 14, 25 do
    assert(ages[i], i)
end
for _, k in { "Vampire junior", "Demon junior", "Vampire adult", "Demon adult" } do
    local count = 0
    for _ in sets[k] do
        count += 1
    end
    print(k, count)
    assert(count >= 850)
end
print("PASS: 10000 stable identity pairs, all ages & appearance IDs")
local combos, wardrobe = {}, {}
local population = 0
for seed = 1, 1800 do
    local camp, used = {}, {}
    for i = 1, 6 do
        local r = A.make("camp-" .. seed .. "/" .. i, seed, i, camp)
        assert(A.valid(r) and not used[r.look.hair] and not used[r.look.dress] and not used[r.name])
        used[r.look.hair] = true
        used[r.look.dress] = true
        used[r.name] = true
        local a = A.description(r, 1)
        local stamp = table.concat(
            { r.look.dress, a.HairAccessory, a.FaceAccessory, a.HatAccessory, a.NeckAccessory or "-" },
            "/"
        )
        if not combos[stamp] then
            combos[stamp] = true
            population += 1
        end
        wardrobe[r.look.dress] = true
        table.insert(camp, r)
    end
end
for _, v in { "A01", "W01", "W02", "W03", "W04", "W05", "W06", "W07", "W08", "W09" } do
    assert(wardrobe[v])
end
assert(population > 8000)
print(
    "PASS: 1800 camps x 6 residents. No duplicate hair, dress code or name within a camp.",
    population,
    "unique non-colour combinations in 10800 samples"
)

local count = 0
for i = 1, 260 do
    local r = A.make("style" .. i, i * 23, 1, {})
    local base = r.look
    local shirt = base.shirt
    for j = 1, 12 do
        local before = A.effective(r)
        for _, part in { "hair", "eyes", "hat" } do
            assert(A.change(r, part) and A.valid(r))
            local now = A.effective(r)
            assert(now[part] ~= before[part])
            assert(now.dress == base.dress and now.shirt == shirt and r.look == base)
            before = now
            count += 1
        end
    end
    assert(not A.change(r, "url"))
    r.style.eyes = 0
    assert(not A.valid(r))
    assert(A.change(r, "original") and A.effective(r) == base and A.valid(r))
end
print("PASS: server wardrobe transitions", count, "with role, species, outfit and age preserved")
