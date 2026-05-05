--Event that can be paused and queued for later.
--!strict

local EventQueue = require(script.Parent.EventQueue)

local QueuedEvent = {}
QueuedEvent.__index = QueuedEvent

export type QueuedEvent<T...> = {
    _BindableEvent: BindableEvent,
    _EventQueue: EventQueue.EventQueue,
} & typeof(setmetatable({}, QueuedEvent))



--[[
Creates a queued event.
--]]
function QueuedEvent.new<T...>(EventQueue: EventQueue.EventQueue): QueuedEvent<T...>
    return setmetatable({
        _BindableEvent = Instance.new("BindableEvent"),
        _EventQueue = EventQueue,
    }, QueuedEvent) :: QueuedEvent<T...>
end

--[[
Fires the event.
--]]
function QueuedEvent.Fire<T...>(self: QueuedEvent<T...>, ...: T...): ()
    --table.pack hax requires to silence the typing. Casing the ... drops nil values.
    self._EventQueue:Fire(self._BindableEvent, (table.pack :: any)(...))
end

--[[
Connects the given function to the event and returns an RBXScriptConnection
that represents it.
--]]
function QueuedEvent.Connect<T...>(self: QueuedEvent<T...>, Callback: (T...) -> ()): RBXScriptConnection
    return self._BindableEvent.Event:Connect(Callback)
end

--[[
Establishes a function to be called when the event fires. Returns an
RBXScriptConnection object associated with the connection.
--]]
function QueuedEvent.ConnectParallel<T...>(self: QueuedEvent<T...>, Callback: (T...) -> ()): RBXScriptConnection
    return self._BindableEvent.Event:ConnectParallel(Callback)
end

--[[
Connects the given function to the event (for a single invocation) and
returns an RBXScriptConnection that represents it.
--]]
function QueuedEvent.Once<T...>(self: QueuedEvent<T...>, Callback: (T...) -> ()): RBXScriptConnection
    return self._BindableEvent.Event:Once(Callback)
end

--[[
Yields the current thread until the signal fires and returns the arguments
provided by the signal.
--]]
function QueuedEvent.Wait<T...>(self: QueuedEvent<T...>): T...
    return self._BindableEvent.Event:Wait()
end

--[[
Destroys the queued event.
--]]
function QueuedEvent.Destroy<T...>(self: QueuedEvent<T...>): ()
    self._BindableEvent:Destroy()
end



return QueuedEvent