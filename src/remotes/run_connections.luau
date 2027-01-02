const SecureCall = require("@s/remotes/secure_call")

return function(signal: RBXScriptSignal, mask: Instance, ...: unknown)
	for _, conn in getconnections(signal) do
		const fn = conn.Function
		if fn then
			SecureCall(fn, mask, ...)
		end
	end
end
