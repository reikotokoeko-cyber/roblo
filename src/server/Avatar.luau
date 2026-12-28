-- Catalog only. No asset extraction or paid purchases. Only verified R15 is attached.
local Avatar = {}
-- Standing feet-to-crown estimate. Never use GetBoundingBox: hats, hair,
-- wings and weapons must have no effect on the scale of a villager.
function Avatar.measure(model)
    if not model then
        return nil
    end
    local root = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild("Head")
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not root or not head or not hum then
        return nil
    end
    local floor = hum.HipHeight + root.Size.Y * 0.5
    if hum.RigType == Enum.HumanoidRigType.R6 then
        local leg = model:FindFirstChild("Left Leg")
        if not leg then
            return nil
        end
        floor += leg.Size.Y
    end
    local top = root.CFrame:PointToObjectSpace(head.CFrame.Position).Y + head.Size.Y * 0.5
    local height = top + floor
    if floor < 0.4 or top < 0.5 or height < 1.7 or height > 12 then
        return nil
    end
    return height, floor
end
function Avatar.fit(rig, playerHeight)
    if not playerHeight or not rig.originalHeight then
        return false
    end
    -- Preserve inf15 proportions. Clamp extremes, do not accumulate scale on respawn.
    local target = math.clamp(playerHeight, 2.4, 6.2)
    local k = math.clamp(target / rig.originalHeight, 0.52, 1.42)
    if rig.relativeScale and math.abs(k - rig.relativeScale) < 0.002 then
        return true
    end
    local ok, err = pcall(function()
        rig.baseScale = rig.baseScale or rig.model:GetScale()
        rig.model:ScaleTo(rig.baseScale * k)
    end)
    if not ok then
        warn("[Camp] Scale unavailable", err)
        return false
    end
    rig.relativeScale = k
    rig.height = rig.baseFloor * k
    rig.model:SetAttribute("RootHeight", rig.height)
    rig.model:SetAttribute("HeightStuds", rig.originalHeight * k)
    rig.model:SetAttribute("OwnerHeight", playerHeight)
    return true
end
local function verify(model, props, skirt)
    local hum = assert(model:FindFirstChildOfClass("Humanoid"), "Humanoid")
    assert(hum.RigType == Enum.HumanoidRigType.R15, "R15")
    local applied = hum:GetAppliedDescription()
    local count = 0
    for k, expected in props do
        if string.find(tostring(k), "Accessory") then
            local actual = "," .. tostring(applied[k]):gsub("%s", "") .. ","
            for token in expected:gmatch("%d+") do
                assert(string.find(actual, "," .. token .. ",", 1, true), k)
                count += 1
            end
        else
            assert(applied[k] == expected, k)
        end
    end
    local matched = false
    for _, layer in applied:GetAccessories(false) do
        if layer.AssetId == skirt and layer.AccessoryType == Enum.AccessoryType.DressSkirt then
            matched = true
        end
    end
    assert(matched, "DressSkirt")
    assert(#hum:GetAccessories() >= count + 1, "Missing accessories")
    local shirt = model:FindFirstChildOfClass("Shirt")
    local pants = model:FindFirstChildOfClass("Pants")
    assert(shirt and shirt.ShirtTemplate ~= "" and pants and pants.PantsTemplate ~= "", "Classic clothing")
    assert(model:FindFirstChild("Head") and model:FindFirstChild("HumanoidRootPart"), "Head and root")
    for _, limb in { "UpperTorso", "LowerTorso", "LeftHand", "RightHand", "LeftFoot", "RightFoot" } do
        assert(model:FindFirstChild(limb), limb)
    end
    return hum
end
function Avatar.build(A, r, players, tier)
    local props = A.description(r, tier)
    local look = A.effective(r)
    local d = Instance.new("HumanoidDescription")
    local model
    local ok, result = pcall(function()
        for k, v in props do
            d[k] = v
        end
        for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
            d[part .. "Color"] = Color3.fromRGB(table.unpack(r.look.skin))
        end
        d.BodyTypeScale = 1
        d.ProportionScale = 0
        d.HeightScale = if r.age < 18 then 0.92 else 1
        d:SetAccessories(
            { { AssetId = look.skirt, AccessoryType = Enum.AccessoryType.DressSkirt, Order = 1 } },
            false
        )
        model = players:CreateHumanoidModelFromDescriptionAsync(
            d,
            Enum.HumanoidRigType.R15,
            Enum.AssetTypeVerification.Always
        )
        assert(model, "No avatar")
        local hum = verify(model, props, look.skirt)
        local root = model.HumanoidRootPart
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        hum.AutoRotate = false
        hum.AutomaticScalingEnabled = false
        hum.EvaluateStateMachine = false
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") then
                part.CanCollide = false
                part.CanTouch = false
                part.Massless = true
                part.Anchored = part == root
            elseif part:IsA("Decal") and part.Parent == model.Head and part.Name:lower() == "face" then
                part.Transparency = 1
            elseif part:IsA("BaseScript") then
                part:Destroy()
            end
        end
        model.PrimaryPart = root
        model.Name = "R15"
        model:SetAttribute("ResidentId", r.id)
        model:SetAttribute("LookVersion", r.look.version)
        model:SetAttribute("Dress", look.dress)
        model:SetAttribute("VisualTier", tier)
        model:SetAttribute("Skirt", string.format("%.0f", look.skirt))
        for k, v in props do
            model:SetAttribute(k, if type(v) == "number" then string.format("%.0f", v :: number) else v)
        end
        local height, base = Avatar.measure(model)
        base = base or hum.HipHeight + root.Size.Y * 0.5
        model:SetAttribute("RootHeight", base)
        model:SetAttribute("HeightStuds", height or 0)
        return {
            originalHeight = height,
            baseFloor = base,
            model = model,
            root = root,
            height = base,
            head = model.Head,
            tier = tier,
        }
    end)
    d:Destroy()
    if not ok then
        if model then
            model:Destroy()
        end
        return nil, tostring(result)
    end
    return result, nil
end
return Avatar
