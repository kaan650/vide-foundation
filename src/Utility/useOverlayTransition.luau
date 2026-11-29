local Vide = require("../Packages/Vide")

local Motion = require("./Motion")
local Types = require("../Components/Types")
local Value = require("./Value")
local usePreferences = require("../Providers/Preferences/usePreferences")
local useTokens = require("../Providers/Style/useTokens")

type Value<T> = Types.Value<T>

export type OverlayTransitionOptions = {
	-- Whether the overlay should be shown. Switching to false plays the exit transition before unmounting.
	isOpen: Value<boolean>,
	-- Called once the exit transition finishes.
	onExited: (() -> ())?,
}

export type OverlayTransition = {
	-- True while the overlay is open or still playing its exit transition. Render nothing when false.
	isMounted: () -> boolean,
	-- True while entering or exiting. Apply GroupTransparency only then so settled content is not drawn through a CanvasGroup.
	isAnimating: () -> boolean,
	-- 0 when fully hidden, 1 when fully shown.
	progress: () -> number,
}

local HIDDEN = 0
local SHOWN = 1

--- Fades and moves an overlay in while `isOpen` is true and out after it turns false, keeping it mounted until the
--- exit finishes. Call it while the component is being created.
local function useOverlayTransition(options: OverlayTransitionOptions): OverlayTransition
	local tokens = useTokens()
	local preferences = usePreferences()
	local onExited = options.onExited

	local function isOpen(): boolean
		return Value.read(options.isOpen) == true
	end

	local initiallyOpen = Vide.untrack(isOpen)
	local mounted = Vide.source(initiallyOpen)
	--* Set whenever a new goal starts and cleared when one is reached: a goal replaced partway never completes, so
	--* comparing the target with the last reached value would miss an interrupted transition. Content mounted open
	--* starts animating, so its first frame already fades in.
	local animating = Vide.source(initiallyOpen)

	local progress, setProgressGoal = Motion.useAnimatedBinding(HIDDEN, function(value: number)
		Vide.batch(function()
			animating(false)
			if value == HIDDEN and not Vide.untrack(isOpen) and Vide.untrack(mounted) then
				mounted(false)
				if onExited then
					onExited()
				end
			end
		end)
	end)

	Vide.effect(function()
		local open = isOpen()
		local reducedMotion = preferences().reducedMotion == true
		local current = tokens()
		Vide.untrack(function()
			local target = if open then SHOWN else HIDDEN
			if open then
				mounted(true)
			end
			if reducedMotion then
				setProgressGoal(Motion.instant(target))
			else
				animating(progress() ~= target)
				setProgressGoal(Motion.ease(target, {
					easingStyle = if open then current.Ease.StandardOut else current.Ease.StandardIn,
					duration = if open then current.Time.Time_300 else current.Time.Time_200,
				}))
			end
		end)
	end)

	return {
		isMounted = function()
			return isOpen() or mounted()
		end,
		isAnimating = animating,
		progress = progress,
	}
end

return useOverlayTransition
