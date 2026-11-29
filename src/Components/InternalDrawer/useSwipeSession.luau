local Vide = require("../../Packages/Vide")

local gestureInput = require("./gestureInput")

export type SwipeHandlers<S> = {
	onInputBegan: (session: S, input: InputObject) -> boolean,
	onInputChanged: (session: S, input: InputObject) -> (),
	onInputEnded: (session: S, input: InputObject) -> boolean,
	reset: (session: S) -> (),
}

--- Listens for pointer input while `enabled` is true and feeds it to `handlers`. `latest` builds the values the
--- handlers read; it is tracked, and `session.latest.current` always holds its last result.
local function useSwipeSession<L, S>(
	latest: () -> L,
	createSession: (latest: { current: L }) -> S,
	handlers: SwipeHandlers<S>,
	enabled: () -> boolean
): ()
	--* Handlers read props through session.latest, so a prop change does not reconnect listeners or cancel a drag.
	local latestRef = { current = Vide.untrack(latest) }
	Vide.effect(function()
		latestRef.current = latest()
	end)
	local session = createSession(latestRef)

	Vide.effect(function()
		if not enabled() then
			return
		end

		Vide.untrack(function()
			local disconnect = gestureInput.connectPointer({
				onBegan = function(input: InputObject)
					return handlers.onInputBegan(session, input)
				end,
				onChanged = function(input: InputObject)
					handlers.onInputChanged(session, input)
				end,
				onEnded = function(input: InputObject)
					return handlers.onInputEnded(session, input)
				end,
			})

			Vide.cleanup(function()
				disconnect()
				handlers.reset(session)
			end)
		end)
	end)
end

return useSwipeSession
