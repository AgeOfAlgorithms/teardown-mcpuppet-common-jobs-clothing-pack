-- The miner helmet's head lamp (job_miner_helmet): a glow at the lamp and a pool of light where it points, for everyone
-- wearing it - players, and other mods' NPCs dressed through inventory.npc.* (client side: every machine lights its
-- own copies, nothing is sent). The lamp is found on the worn helmet itself, the voxel of the lamp's colour, so it
-- sits and points where the helmet does on any character. Your own lamp points where you look.
JOBS_LAMP_ITEM = "job_miner_helmet"
JOBS_LAMP_RANGE = 30               -- metres the beam reaches
JobsLampStats = {lit = 0, scanned = 0, missing = 0}   -- (tests)

local lampCache = {}                -- helmet shape -> {x, y, z} of its lamp voxel (false: none found)
local pruneAt = 0

local function jlWears(list)
	return string.find(" " .. (list or "") .. " ", " " .. JOBS_LAMP_ITEM .. " ", 1, true) ~= nil
end

local function jlLampVoxel(sh)
	local v = lampCache[sh]
	if v ~= nil then return v end
	v = false
	local sx, sy, sz = GetShapeSize(sh)
	for x = 0, sx - 1 do
		for y = 0, sy - 1 do
			for z = 0, sz - 1 do
				local ty, r, g, b = GetShapeMaterialAtIndex(sh, x, y, z)
				if ty and ty ~= "" and r > 0.95 and g > 0.9 and b > 0.7 and b < 0.86 then v = {x, y, z} end
			end
		end
	end
	JobsLampStats.scanned = JobsLampStats.scanned + 1
	if not v then JobsLampStats.missing = JobsLampStats.missing + 1 end
	lampCache[sh] = v
	return v
end

-- the helmet's shape on this character's head bone
local function jlHelmet(anim)
	if not anim or anim == 0 or not IsHandleValid(anim) then return nil end
	local hb = GetBoneBody(anim, "head")
	if not hb or hb == 0 then return nil end
	for _, sh in ipairs(GetBodyShapes(hb) or {}) do
		if HasTag(sh, "invclothing") and GetTagValue(sh, "invclothing") == JOBS_LAMP_ITEM then return sh end
	end
	return nil
end

-- the lamp's place and the way it points (dir: given for your own, else from the helmet's middle to the lamp, level)
function JobsLampPose(sh, dir)
	local v = jlLampVoxel(sh)
	if not v then return nil end
	local t = GetShapeWorldTransform(sh)
	local sx, sy, sz, s = GetShapeSize(sh)
	s = s or 0.05
	local pos = TransformToParentPoint(t, Vec((v[1] + 0.5) * s, (v[2] + 0.5) * s, (v[3] + 0.5) * s))
	if not dir then
		local mid = TransformToParentPoint(t, Vec(sx * s / 2, sy * s / 2, sz * s / 2))
		local d = VecSub(pos, mid)
		dir = VecNormalize(Vec(d[1], d[2] * 0.25 - 0.08 * VecLength(d), d[3]))
	end
	return pos, dir
end

local function jlShine(sh, dir)
	local pos, d = JobsLampPose(sh, dir)
	if not pos then return false end
	PointLight(VecAdd(pos, VecScale(d, 0.12)), 1, 0.93, 0.76, 0.5)
	local from = VecAdd(pos, VecScale(d, 0.25))
	local hit, dist = QueryRaycast(from, d, JOBS_LAMP_RANGE)
	local far = hit and math.max(0.3, dist - 0.35) or JOBS_LAMP_RANGE * 0.6
	PointLight(VecAdd(from, VecScale(d, far)), 1, 0.93, 0.76, 1.2 + far * 0.3)
	return true
end

-- (client tick)
function JobsLampTick()
	local n = 0
	local cam = GetCameraTransform().pos
	local me = GetLocalPlayer()
	for _, p in ipairs(GetAllPlayers()) do
		if jlWears(GetString("inventory.worn." .. p)) and GetPlayerHealth(p) > 0 then
			local anim = GetPlayerAnimator(p)
			local sh = jlHelmet(anim)
			if sh and VecLength(VecSub(GetShapeWorldTransform(sh).pos, cam)) < 80 then
				local dir = nil
				if p == me then dir = TransformToParentVec(GetPlayerEyeTransform(p), Vec(0, 0, -1)) end
				if jlShine(sh, dir) then n = n + 1 end
			end
		end
	end
	for key in string.gmatch(GetString("inventory.npc.list"), "%S+") do
		if jlWears(GetString("inventory.worn.npc_" .. key)) then
			local sh = jlHelmet(GetInt("inventory.npc." .. key .. ".anim"))
			if sh and VecLength(VecSub(GetShapeWorldTransform(sh).pos, cam)) < 80 and jlShine(sh) then n = n + 1 end
		end
	end
	JobsLampStats.lit = n
	local now = GetTime()
	if now > pruneAt then                                          -- (helmets taken off or gone)
		pruneAt = now + 5
		for sh in pairs(lampCache) do
			if not IsHandleValid(sh) then lampCache[sh] = nil end
		end
	end
end
