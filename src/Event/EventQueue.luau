--Queue for handling events, which can be paused.
--!strict

local EventQueue = {}
EventQueue.__index = EventQueue

export type EventQueue = {
    _QueuePaused: boolean,
    _EventQueue: {{Event: BindableEvent, Arguments: {any}}},
} & typeof(setmetatable({}, EventQueue))



--[[
Creates an event queue.
--]]
function EventQueue.new(): EventQueue
    return setmetatable({
        _QueuePaused = false,
        _EventQueue = {},
    }, EventQueue) :: EventQueue
end

--[[
Fires or queues invoking an event.
--]]
function EventQueue.Fire(self: EventQueue, Event: BindableEvent, Arguments: {any}): ()
    if self._QueuePaused then
        table.insert(self._EventQueue, {
            Event = Event,
            Arguments = Arguments,
        })
    else
        Event:Fire(table.unpack(Arguments))
    end
end

--[[
Pauses the event queue.
--]]
function EventQueue.Pause(self: EventQueue): ()
    if self._QueuePaused then return end
    self._QueuePaused = true
end

--[[
Resumes the event queue and fires any queued events.
--]]
function EventQueue.Resume(self: EventQueue): ()
    --Unpause the queue.
    if not self._QueuePaused then return end
    self._QueuePaused = false

    --Fire the events.
    for _, QueuedEvent in self._EventQueue do
        QueuedEvent.Event:Fire(table.unpack(QueuedEvent.Arguments))
    end
    table.clear(self._EventQueue)
end



return EventQueue