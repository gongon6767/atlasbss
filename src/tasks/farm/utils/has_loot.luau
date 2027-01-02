const Types = require("@s/types")
const CheckRange = require("@s/tasks/farm/utils/check_range")

return function(bucket: Types.FieldBucket, origin: Vector3?, range: number?): boolean
	for _, tokens in { bucket.Sticker, bucket.ItemToken } do
		for _, pos in tokens do
			if CheckRange(pos, origin, range) then
				return true
			end
		end
	end

	return false
end
