const Types = require("@s/types")
const Manager = require("@s/core/manager")

const State = require("@s/state")
const FindField = require("@s/movement/field").Find

--todo only do FindField(pos) once for the particle
return function(name: Types.TaskName, pos: Vector3)
	if FindField(pos) == State.FieldName then
		Manager.CancelTask2(name)
	end
end
