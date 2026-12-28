--!strict
-- Full immutable appearance is part of the save. No catalog IDs come from clients.
local A = {}
A.body = {
    Torso = 136833940463116,
    LeftArm = 127224166043311,
    RightArm = 118537549245937,
    LeftLeg = 84780334363562,
    RightLeg = 92761310535408,
}
-- Ordered fields are classic Shirt, classic Pants and a single DressSkirt
-- layer. The covered base stays on under each winter coat and dress.
A.clothes = {
    W01 = { 9281872876, 82725340440883, 81520223112294 }, -- evergreen and gold
    W02 = { 12135340277, 82725340440883, 100120486998388 }, -- berry bow
    W03 = { 82994968746101, 82725340440883, 139960355612499 }, -- ivory doll
    W04 = { 9281872876, 82725340440883, 79722316723915 }, -- midnight pleats
    W05 = { 82994968746101, 125111710343754, 14768378039 }, -- ice-blue snow
    W06 = { 9281872876, 82725340440883, 71406103009592 }, -- graphite winter coat
    W07 = { 82994968746101, 73458271127427, 90568680537653 }, -- honey winter coat
    W08 = { 9281872876, 82725340440883, 129378194813567 }, -- black puff sleeves
    W09 = { 82994968746101, 125111710343754, 110961178477715 }, -- blush gown
    -- Moon clothing remains available to the original saved residents.
    A01 = { 118193585818040, 139942721974594, 100120486998388 },
    A02 = { 94721046473828, 274218578, 92477913158951 },
    D01 = { 92118981533139, 103265037711278, 135378574923416 },
}
local legacyEyes = { 108644039980964, 89690063545955 }
local legacyHats = { 90609696120160, 119064361811222, 74142166587661 }
local legacyHair = { 126732384112068, 78779549264633, 133122442101308, 129458135564571 }
local hair = {
    126732384112068,
    78779549264633,
    133122442101308,
    129458135564571,
    84363695821128,
    88511111728914,
    81932808267375,
    82769150291629,
    84196161629562,
    84485330541524,
    112291594888880,
    114079914293331,
}
local ruby = { 108644039980964, 89690063545955, 80715360878002, 85748762438795 }
local night =
    { 80788037033981, 139773949375042, 76426113522533, 106756438729648, 86580378204047, 80715360878002 }
local hats = {
    90609696120160,
    119064361811222,
    74142166587661,
    106783911300662,
    136567384390346,
    99253898576821,
    128897907229175,
}
local sideHats = { 106783911300662, 99253898576821, 128897907229175 }
local horns = { 130349334809839, 13880940680, 108083749085275, 17309215743 }
local daintyHorns = { 130349334809839, 108083749085275 }
local fang = { 88277384460891, 75250784341265, 128411425756560 }
local smiles = { 17431481846, 105295160507373, 91992856188806 }
local collars = { 136122801262927, 125978180201076, 108715324429097, 117297494735886 }
local pearl = { { 255, 234, 229 }, { 249, 228, 237 }, { 238, 220, 224 }, { 254, 240, 222 } }
local lilac = { { 216, 178, 204 }, { 222, 167, 183 }, { 195, 180, 224 }, { 188, 202, 235 }, { 234, 196, 211 } }
local covered = { "A01", "W01", "W02", "W04", "W05", "W06", "W07" }
local adult = { "A01", "W01", "W02", "W03", "W04", "W05", "W06", "W07", "W08", "W09" }
local function headwear(species: string, style: number)
    local tied =
        table.find({ 129458135564571, 81932808267375, 84485330541524, 112291594888880, 114079914293331 }, style)
    if species == "Demon" then
        return if tied then daintyHorns else horns
    end
    return if tied then sideHats else hats
end
local function trim(code: string): { number }
    if code == "W01" or code == "W06" or code == "W07" then
        return { 0 }
    end
    if code == "A01" then
        return { 136122801262927, 125978180201076 }
    end
    return collars
end
local names = {
    "Мира",
    "Элира",
    "Луна",
    "Лея",
    "Рута",
    "Роза",
    "Виола",
    "Нора",
    "Ив",
    "Селена",
    "Лилия",
    "Сильва",
    "Рена",
    "Айрис",
    "Аделия",
    "Эмма",
    "Фрея",
    "Вера",
    "Астрид",
    "Дана",
    "Эсме",
    "Кира",
    "Эрика",
    "Лада",
}
local function pick(id: string, seed: number, part: string, count: number): number
    local h = seed % 2147483647
    local k = id .. "|" .. part
    for i = 1, #k do
        h = (h * 131 + string.byte(k, i)) % 2147483647
    end
    for _ = 1, 3 do
        h = (bit32.bxor(h, bit32.rshift(h, 13)) * 48271 + 17) % 2147483647
    end
    return (h % count) + 1
end
function A.make(id: string, seed: number, index: number, existing: { any }): any
    local function slot(key: string, n: number)
        return pick(id, seed, key, n)
    end
    local species = ({ "Vampire", "Demon" })[slot("species", 2)]
    local age = 13 + slot("age", 12)
    local ix = slot("name", #names)
    local used: { [string]: boolean } = {}
    for _, other in existing do
        used[other.name] = true
    end
    while used[names[ix]] do
        ix = ix % #names + 1
    end
    -- Independently sample a slot; only rotate an exact duplicate while
    -- there are unused choices in the camp. Never re-roll a saved appearance.
    local function choose(key: string, options: { any }): any
        local initial = slot(key, #options)
        for skip = 0, #options - 1 do
            local value = options[(initial + skip - 1) % #options + 1]
            local free = true
            for _, r in existing do
                if r.look[key] == value then
                    free = false
                    break
                end
            end
            if free then
                return value
            end
        end
        return options[initial]
    end
    local vamp = species == "Vampire"
    local style = choose("hair", hair)
    local dress = choose("dress", if age < 18 then covered else adult)
    local outfit = A.clothes[dress]
    local skins = if vamp then pearl else lilac
    local appearance: any = {
        version = 2,
        dress = dress,
        hair = style,
        eyes = choose("eyes", if vamp then ruby else night),
        hat = choose("hat", headwear(species, style)),
        fang = if vamp then choose("fang", fang) else 0,
        smile = if vamp then 0 else choose("smile", smiles),
        collar = choose("collar", trim(dress)),
        shirt = outfit[1],
        pants = outfit[2],
        skirt = outfit[3],
        body = table.clone(A.body),
        skin = table.clone(skins[slot("skin", #skins)]),
    }
    return {
        id = id,
        index = index,
        seed = seed,
        name = names[ix],
        kind = species,
        age = age,
        look = appearance,
    }
end
function A.canWear(age: number, code: any): boolean
    return type(code) == "string" and table.find(if age < 18 then covered else adult, code) ~= nil
end
-- An intentional garment change is a separate field. The original look is
-- kept byte-for-byte, including the historical Moon item IDs.
-- Style changes use the same finite catalog as the original roll; no IDs from the client.
-- Keep the birth look immutable, so restoring it is lossless even for a Moon resident.
local function facial(r: any): { number }
    return if r.kind == "Vampire" then ruby else night
end
function A.effective(r: any): any
    if not r.outfit and not r.style then
        return r.look
    end
    local a = table.clone(r.look)
    if r.outfit then
        assert(A.canWear(r.age, r.outfit))
        local cloth = (A.clothes :: { [string]: { number } })[r.outfit]
        a.dress = r.outfit
        a.shirt, a.pants, a.skirt = cloth[1], cloth[2], cloth[3]
        local options = trim(r.outfit)
        a.collar = options[pick(r.id, r.seed, "hem-" .. r.outfit, #options)]
    end
    if r.style then
        a.hair = r.style.hair
        a.eyes = r.style.eyes
        a.hat = r.style.hat
    end
    return a
end
local function nextValue(values: { number }, current: number): number
    local i = table.find(values, current) or 0
    return values[1 + i % #values]
end
function A.change(r: any, feature: any): boolean
    if feature == "original" then
        r.style = nil
        return true
    end
    local old = A.effective(r)
    local style = { hair = old.hair, eyes = old.eyes, hat = old.hat }
    local eyes = facial(r)
    if feature == "hair" then
        style.hair = nextValue(hair, old.hair)
    elseif feature == "eyes" then
        style.eyes = nextValue(eyes, old.eyes)
    elseif feature == "hat" then
        style.hat = nextValue(headwear(r.kind, old.hair), old.hat)
    else
        return false
    end
    local allowed = headwear(r.kind, style.hair)
    if not table.find(allowed, style.hat) then
        style.hat = allowed[pick(r.id, r.seed, "headwear-" .. tostring(style.hair), #allowed)]
    end
    if not table.find(eyes, style.eyes) then
        style.eyes = eyes[1]
    end
    r.style = style
    return true
end
function A.valid(r: any): boolean
    if
        type(r) ~= "table"
        or type(r.id) ~= "string"
        or #r.id < 1
        or #r.id > 100
        or type(r.seed) ~= "number"
        or r.seed % 1 ~= 0
        or r.seed < 1
        or r.seed > 2147483646
        or type(r.age) ~= "number"
        or r.age % 1 ~= 0
        or r.age < 14
        or r.age > 25
        or not table.find(names, r.name)
        or (r.kind ~= "Demon" and r.kind ~= "Vampire")
    then
        return false
    end
    local a = r.look
    if
        type(a) ~= "table"
        or (a.version ~= 1 and a.version ~= 2)
        or type(a.body) ~= "table"
        or type(a.skin) ~= "table"
    then
        return false
    end
    if r.style ~= nil then
        local style = r.style
        if
            type(style) ~= "table"
            or not table.find(hair, style.hair)
            or not table.find(facial(r), style.eyes)
            or not table.find(headwear(r.kind, style.hair), style.hat)
        then
            return false
        end
        for k in style do
            if k ~= "hair" and k ~= "eyes" and k ~= "hat" then
                return false
            end
        end
    end
    if r.outfit ~= nil and not A.canWear(r.age, r.outfit) then
        return false
    end
    local clothes: { [string]: { number } } = A.clothes
    local o = clothes[a.dress]
    if not o or o[1] ~= a.shirt or o[2] ~= a.pants or o[3] ~= a.skirt then
        return false
    end
    for k, v in A.body :: { [string]: number } do
        if a.body[k] ~= v then
            return false
        end
    end
    local isVampire = r.kind == "Vampire"
    if #a.skin ~= 3 then
        return false
    end
    local match = false
    for _, rgb in (if isVampire then pearl else lilac) do
        if a.skin[1] == rgb[1] and a.skin[2] == rgb[2] and a.skin[3] == rgb[3] then
            match = true
            break
        end
    end
    if not match then
        return false
    end
    if a.version == 1 then
        if
            not table.find({ "A01", "A02", "D01" }, a.dress)
            or (r.age < 18 and a.dress ~= "A01")
            or not table.find(legacyEyes, a.eyes)
            or not table.find(legacyHair, a.hair)
            or a.collar ~= 136122801262927
            or a.smile ~= nil
        then
            return false
        end
        if not isVampire then
            return a.hat == 130349334809839 and a.fang == 0
        end
        return table.find(legacyHats, a.hat) ~= nil and a.fang == 88277384460891
    end
    if not table.find(if r.age < 18 then covered else adult, a.dress) then
        return false
    end
    if not table.find(trim(a.dress), a.collar) or not table.find(hair, a.hair) then
        return false
    end
    if not table.find(headwear(r.kind, a.hair), a.hat) then
        return false
    end
    if isVampire then
        return a.smile == 0 and table.find(ruby, a.eyes) ~= nil and table.find(fang, a.fang) ~= nil
    end
    return a.fang == 0 and table.find(night, a.eyes) ~= nil and table.find(smiles, a.smile) ~= nil
end
-- Types as defined by Roblox AssetType. Used by offline catalog verification.
function A.inventory(): { [number]: number }
    local ids: { [number]: number } = {}
    for i, key in { "Torso", "RightArm", "LeftArm", "LeftLeg", "RightLeg" } do
        ids[(A.body :: { [string]: number })[key]] = 26 + i
    end
    for _, o in A.clothes :: { [string]: { number } } do
        ids[o[1]] = 11
        ids[o[2]] = 12
        ids[o[3]] = 72
    end
    for _, list in { hats, horns } do
        for _, k in list do
            ids[k] = 8
        end
    end
    for _, list in { ruby, night, fang, smiles } do
        for _, k in list do
            ids[k] = 42
        end
    end
    for _, k in hair do
        ids[k] = 41
    end
    for _, k in collars do
        ids[k] = 43
    end
    return ids
end
local function decimal(n: number): string
    return string.format("%.0f", n)
end
function A.description(r: any, tier: number): any
    assert(
        A.valid(r) and (tier == 1 or (tier == 2 and r.age >= 18)),
        "Недопустимый комплект"
    )
    local a = A.effective(r)
    local props: any = table.clone(A.body)
    props.Shirt = a.shirt
    props.Pants = a.pants
    props.HairAccessory = decimal(a.hair)
    props.HatAccessory = decimal(a.hat)
    props.FaceAccessory = decimal(a.eyes)
    if tier == 1 then
        if a.fang ~= 0 then
            props.FaceAccessory ..= "," .. decimal(a.fang)
        end
        if a.smile and a.smile ~= 0 then
            props.FaceAccessory ..= "," .. decimal(a.smile)
        end
        if a.collar ~= 0 then
            props.NeckAccessory = decimal(a.collar)
        end
    end
    return props
end
return A
