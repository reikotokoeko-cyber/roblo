-- Synthetic snapshots, generated with the unmodified Moon 0.1.1 command+advance functions
-- and checked by the original validator. No live data. Only 3 fields differ.
-- Two deliveries, a third in transit, one tent already paid. 789 is a fixture.
return function(i)
    local data = {
        owner = 789,
        residents = {
            {
                age = 15,
                id = "789/316/1",
                index = 1,
                job = { step = "supply", tent = "T6", token = 6, type = "build" },
                kind = "Vampire",
                look = {
                    body = {
                        LeftArm = 127224166043311,
                        LeftLeg = 84780334363562,
                        RightArm = 118537549245937,
                        RightLeg = 92761310535408,
                        Torso = 136833940463116,
                    },
                    collar = 136122801262927,
                    dress = "A01",
                    eyes = 108644039980964,
                    fang = 88277384460891,
                    hair = 129458135564571,
                    hat = 119064361811222,
                    pants = 139942721974594,
                    shirt = 118193585818040,
                    skin = { 255, 234, 229 },
                    skirt = 100120486998388,
                    version = 1,
                },
                name = "Кира",
                seed = 316,
            },
            {
                age = 24,
                id = "789/316/2",
                index = 2,
                job = { step = "carry", token = 5, tree = 3, type = "log" },
                kind = "Demon",
                look = {
                    body = {
                        LeftArm = 127224166043311,
                        LeftLeg = 84780334363562,
                        RightArm = 118537549245937,
                        RightLeg = 92761310535408,
                        Torso = 136833940463116,
                    },
                    collar = 136122801262927,
                    dress = "A02",
                    eyes = 108644039980964,
                    fang = 0,
                    hair = 129458135564571,
                    hat = 130349334809839,
                    pants = 274218578,
                    shirt = 94721046473828,
                    skin = { 216, 178, 204 },
                    skirt = 92477913158951,
                    version = 1,
                },
                name = "Эсме",
                seed = 316,
            },
        },
        revision = 16,
        schema = 1,
        seed = 316,
        seq = 6,
        tents = { { id = "T6", stage = 0, turn = 1, x = 10, z = 12 } },
        trees = { 1, 1, 0, 0, 0, 0, 0, 0, 0 },
        wood = 4,
        world = "Роща у ручья",
    }
    data.residents[1].job.step = assert(({ "supply", "bring", "base", "frame" })[i])
    data.tents[1].stage = ({ 0, 0, 1, 2 })[i]
    data.revision += i - 1
    return { state = data, expires = 0 }
end
