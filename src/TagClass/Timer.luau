--Managers a timer state as a tag class.
--!strict

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local ReplicatedObject = require(script.Parent.Parent.Object.ReplicatedObject)

local Timer = {}
Timer.__index = Timer

export type TimerState = "STOPPED" | "ACTIVE" | "COMPLETE"
export type TimerObject = ReplicatedObject.ReplicatedObject<{
    State: TimerState,
    _StartTime: number,
    _RemainingTimeFromStart: number,
}>
export type Timer = {
    State: TimerState,
    _TimerObject: TimerObject,
} & typeof(setmetatable({}, Timer))



--[[
Creates a timer.
--]]
function Timer.new(TimerObject: TimerObject): Timer
    --Set the state if it isn't set.
    if not TimerObject.State then
        TimerObject.State = "STOPPED"
        TimerObject._StartTime = 0
        TimerObject._RemainingTimeFromStart = 0
    end

    --Create and return the object.
    return setmetatable({
        State = TimerObject.State,
        _TimerObject = TimerObject,
    }, Timer) :: Timer
end

--[[
Creates a timer replicated object and timer class.
--]]
function Timer.Create(OverrideTagName: string?): (TimerObject, Timer)
    local TimerObject = ReplicatedObject.new({
        Tags = {"Timer"},
        State = "STOPPED",
        _StartTime = 0,
        _RemainingTimeFromStart = 0,
    }) :: TimerObject
    return TimerObject, TimerObject:WaitForTagClassInstance(Timer) :: Timer
end

--[[
Returns the current server time.
--]]
function Timer._GetServerTime(self: Timer): number
    return Workspace:GetServerTimeNow()
end

--[[
Delays calling a callback for a given amount of seconds.
--]]
function Timer._Delay(self: Timer, DelaySeconds: number, Callback: () -> ()): ()
    task.delay(DelaySeconds, Callback)
end

--[[
Sets the state of the timer.
--]]
function Timer._SetState(self: Timer, State: TimerState): ()
    self.State = State
    self._TimerObject.State = State
end

--[[
Sets the timer duration.
--]]
function Timer.SetDuration(self: Timer, Duration: number): ()
    local TimerObject = self._TimerObject
    TimerObject._RemainingTimeFromStart = Duration
    if TimerObject.State == "COMPLETE" and Duration > 0 then
        self:_SetState("STOPPED")
    end
end

--[[
Starts the timer.
--]]
function Timer.Start(self: Timer): ()
    local TimerObject = self._TimerObject
    if TimerObject.State ~= "STOPPED" then return end

    --Start the timer.
    local StartTime,RemainingTime = self:_GetServerTime(), TimerObject._RemainingTimeFromStart
    TimerObject._StartTime = StartTime
    self:_SetState("ACTIVE")

    --Wait for the timer to finish.
    if RunService:IsServer() then
        self:_Delay(RemainingTime, function()
            if (TimerObject.State :: TimerState) == "ACTIVE" and TimerObject._StartTime == StartTime and TimerObject._RemainingTimeFromStart == RemainingTime then
                TimerObject._StartTime = self:_GetServerTime()
                TimerObject._RemainingTimeFromStart = 0
                self:_SetState("COMPLETE")
            end
        end)
    end
end

--[[
Stops the timer.
--]]
function Timer.Stop(self: Timer): ()
    local TimerObject = self._TimerObject
    if TimerObject.State ~= "ACTIVE" then return end
    self:_SetState("STOPPED")
    TimerObject._RemainingTimeFromStart = math.max(0, TimerObject._RemainingTimeFromStart - (self:_GetServerTime() - TimerObject._StartTime))
end

--[[
Completes the timer.
--]]
function Timer.Complete(self: Timer): ()
    local TimerObject = self._TimerObject
    if TimerObject.State == "COMPLETE" then return end
    self:_SetState("COMPLETE")
    TimerObject._RemainingTimeFromStart = 0
end

--[[
Returns the remaining time of the timer.
--]]
function Timer.GetRemainingTime(self: Timer): number
    local TimerObject = self._TimerObject
    if TimerObject.State == "ACTIVE" then
        return math.max(0, TimerObject._RemainingTimeFromStart - (self:_GetServerTime() - TimerObject._StartTime))
    else
        return TimerObject._RemainingTimeFromStart
    end
end



return Timer