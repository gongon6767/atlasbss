const Manager = require("@s/core/manager")

const Config = require("@s/core/config")
const StateConfig = Config.State

const State = require("@s/state")
const Context = State.Context

const Mobs = require("@s/listeners/state").Items.Mob
const PreRender = require("@s/services").RunService.PreRender

const Remotes = require("@s/remotes")
const Move = require("@s/movement").Move
const Loot = require("@s/features/loot")
const IsChasing = require("@s/tasks/farm/avoid/avoid_mobs").IsChasing

const NAME = "Escaped Ant"
const SPAWNERS = { "EscapedAnt1", "EscapedAnt2" }

const CENTER = Vector3.new(180, 75.5, 605)
const ESCAPE_POINTS = {
	Vector3.new(167, 0, 586),
	Vector3.new(182, 0, 586),
	Vector3.new(196, 0, 586),
	Vector3.new(196, 0, 613),
	Vector3.new(196, 0, 640),
	Vector3.new(182, 0, 640),
	Vector3.new(167, 0, 640),
	Vector3.new(167, 0, 613),
}

const AVOID_RANGE = 14
const SAFE_RANGE = 8

local next_try = 0

const function get_ready(): number
	local count = 0
	for _, spawner in SPAWNERS do
		if Remotes.IsMobReady(spawner) then
			count += 1
		end
	end
	return count
end

const function get_ants(): { BasePart }
	const ants: { BasePart } = {}

	for mob in Mobs do
		const root = mob:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and string.find(mob.Name, NAME, 1, true) and IsChasing(mob) then
			table.insert(ants, root)
		end
	end

	return ants
end

const function flatten(pos: Vector3): Vector3
	return Vector3.new(pos.X, 0, pos.Z)
end

const function get_distance(ants: { BasePart }, from: Vector3, to: Vector3): number
	const path = to - from
	local nearest = math.huge

	for _, ant in ants do
		const pos = flatten(ant.Position)
		const progress = math.clamp((pos - from):Dot(path) / math.max(path:Dot(path), 1), 0, 1)
		nearest = math.min(nearest, (from + path * progress - pos).Magnitude)
	end

	return nearest
end

const function avoid(ants: { BasePart })
	const pos = flatten(State.Root.Position)
	local best, best_score = Vector3.zero, 0

	if get_distance(ants, pos, pos) < AVOID_RANGE then
		for _, point in ESCAPE_POINTS do
			const offset = point - pos
			const clearance = math.min(get_distance(ants, pos, point), SAFE_RANGE)
			const score = clearance * 10 + get_distance(ants, point, point)

			if offset.Magnitude > 1 and score > best_score then
				best, best_score = offset.Unit, score
			end
		end
	end

	State.Humanoid:Move(best, false)
end

Manager.Add("escaped_ants", function()
	const count = get_ready()
	if count == 0 or os.clock() < next_try then
		return true
	end

	const console = assert(State.Console)
	console.Status(nil, "Killing Escaped Ants")
	next_try = os.clock() + 300

	if not Move(CENTER, "Escaped Ants") then
		return false
	end

	const roots: { [BasePart]: boolean? } = {}
	const end_time = os.clock() + 120
	local last_seen = os.clock()

	while get_ready() > 0 and os.clock() < end_time and os.clock() - last_seen < 10 do
		const ants = get_ants()
		for _, ant in ants do
			roots[ant] = true
			last_seen = os.clock()
		end

		avoid(ants)
		PreRender:Wait()

		if State.Humanoid.Health <= 0 then
			console.Warn("Died to Escaped Ants")
			next_try = os.clock() + 900
			return false
		elseif Context.Cancelled then
			return false
		end
	end

	State.Humanoid:Move(Vector3.zero, false)

	const killed = count - get_ready()
	if killed > 0 then
		console.Log("Killed", killed, "Escaped Ants")
		const origins = { CENTER }

		for root in roots do
			table.insert(origins, root.Position)
		end

		Loot(nil, 4, 20, origins)
	end

	return false
end, { "Passive" })

const function refresh()
	next_try = 0
	Manager.Cancel("escaped_ants", StateConfig.escaped_ants, State.Task1, "Cancelled", true)
end

refresh()
Config.OnChange("escaped_ants", refresh)
return nil
