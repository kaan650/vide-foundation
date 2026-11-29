local Vide = require("../../Packages/Vide")

local Motion = require("../../Utility/Motion")
local Tokens = require("../../Providers/Style/Tokens")
type Tokens = Tokens.Tokens
type Goal = Motion.Goal

export type SetGoal = (goal: Goal) -> ()

export type SetDrag = (progress: number?) -> ()

--- `drag` is the panel progress while a pointer is held. While non-nil it overrides the animated panel and backdrop
--- values.
export type DrawerMotion = {
	panelProgress: () -> number,
	backdropTransparency: () -> number,
	setPanelGoal: SetGoal,
	setBackdropGoal: SetGoal,
	drag: () -> number?,
	setDrag: SetDrag,
}

local function useDrag(): (() -> number?, SetDrag)
	local drag = Vide.source(nil :: number?)
	local get: () -> number? = drag :: any
	return get, function(progress: number?)
		drag(progress)
	end
end

--* Otter's ease starts from its startingValue only when the motor is idle, so a drag first stops any in-flight
--* animation.
local function hold(motion: DrawerMotion)
	motion.setPanelGoal(Motion.instant(Vide.untrack(motion.panelProgress)))
	motion.setBackdropGoal(Motion.instant(Vide.untrack(motion.backdropTransparency)))
end

--* Otter's `startingValue`, which Motion's ease lacks. Every caller passes one only after `hold` left the motor idle,
--* where Otter honors it.
local function easeFrom(setGoal: SetGoal, startingValue: number?, goal: Goal)
	if startingValue ~= nil then
		setGoal(Motion.instant(startingValue))
	end
	setGoal(goal)
end

local function animate(motion: DrawerMotion, isOpen: boolean, tokens: Tokens, reducedMotion: boolean)
	local dragged = Vide.untrack(motion.drag)
	local backdropFrom = if dragged ~= nil then 1 - dragged else nil

	if reducedMotion then
		motion.setPanelGoal(Motion.instant(if isOpen then 1 else 0))
		motion.setBackdropGoal(Motion.instant(if isOpen then 0 else 1))
	elseif isOpen then
		easeFrom(
			motion.setPanelGoal,
			dragged,
			Motion.ease(1, {
				easingStyle = tokens.Ease.StandardOut,
				duration = tokens.Time.Time_300,
			})
		)
		easeFrom(
			motion.setBackdropGoal,
			backdropFrom,
			Motion.ease(0, {
				duration = tokens.Time.Time_100,
			})
		)
	else
		easeFrom(
			motion.setPanelGoal,
			dragged,
			Motion.ease(0, {
				easingStyle = tokens.Ease.StandardIn,
				duration = tokens.Time.Time_100,
			})
		)
		easeFrom(
			motion.setBackdropGoal,
			backdropFrom,
			Motion.ease(1, {
				duration = tokens.Time.Time_100,
			})
		)
	end

	if dragged ~= nil then
		motion.setDrag(nil)
	end
end

return {
	animate = animate,
	hold = hold,
	useDrag = useDrag,
}
