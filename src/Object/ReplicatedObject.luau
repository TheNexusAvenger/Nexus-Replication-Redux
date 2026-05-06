--Replicated object on the client or server.
--!strict

local HttpService = game:GetService("HttpService")

local EventQueue = require(script.Parent.Parent.Event.EventQueue)
local QueuedEvent = require(script.Parent.Parent.Event.QueuedEvent)

local ReplicatedObject = {}
ReplicatedObject._EventQueue = EventQueue.new()
ReplicatedObject._PropertyChanged = function(Object: ReplicatedObject<any>, Key: any) end
ReplicatedObject._ObjectsById = {} :: {[string]: ReplicatedObject<any>}
ReplicatedObject._DisposedObjectsById = {} :: {[string]: ReplicatedObject<any>}
ReplicatedObject.__index = ReplicatedObject
setmetatable(ReplicatedObject._DisposedObjectsById, {__mode="v"})

export type ReplicatedObject<T> = {
    Id: string,
    Tags: {string},
    Changed: QueuedEvent.QueuedEvent<any>,
    _BaseObject: T,
    _ChangedEvents: {[any]: QueuedEvent.QueuedEvent<>},
} & T & typeof(setmetatable({}, ReplicatedObject))



--[[
Creates a replicated object.
--]]
function ReplicatedObject.new<T>(BaseObject: T): ReplicatedObject<T>
    --Set the id and tags.
    local BaseObjectUntyped = BaseObject :: any
    if not BaseObjectUntyped.Id then
        BaseObjectUntyped.Id = HttpService:GenerateGUID(false)
    end
    if not BaseObjectUntyped.Tags then
        BaseObjectUntyped.Tags = {}
    end

    --Create the object.
    --This involves a proxy table to the original to track changes.
    local self = (setmetatable({
        Changed = QueuedEvent.new(ReplicatedObject._EventQueue),
        _BaseObject = BaseObject,
        _ChangedEvents = {},
    }, {
        __index = function(self, Key: any)
            return BaseObjectUntyped[Key] or (ReplicatedObject :: any)[Key]
        end,
        __newindex = function(self, Key: any, Value: any)
            --Store the change.
            BaseObjectUntyped[Key] = Value

            --Invoke changed events.
            self:SerializeChange(Key)
        end,
    }) :: any) :: ReplicatedObject<T>
    ReplicatedObject._ObjectsById[self.Id] = self

    --Serialize the changes.
    for Key, _ in BaseObject :: any do
        ReplicatedObject._PropertyChanged(self, Key)
    end

    --Return the object.
    return self
end

--[[
Serializes a change to a property.
This is only needed if directly modifying the contents of the property (such as tables).
Direct sets to the property do not need this.
--]]
function ReplicatedObject.SerializeChange<T>(self: ReplicatedObject<T>, Property: any): ()
    --Fire the changed events.
    self.Changed:Fire(Property)
    if self._ChangedEvents[Property] then
        self._ChangedEvents[Property]:Fire()
    end

    --Queue replicating the change.
    ReplicatedObject._PropertyChanged(self, Property)
end

--[[
Returns a changed signal for a property name.
--]]
function ReplicatedObject.GetPropertyChangedSignal<T>(self: ReplicatedObject<T>, Property: any): QueuedEvent.QueuedEvent<>
    if not self._ChangedEvents[Property] then
        self._ChangedEvents[Property] = QueuedEvent.new(ReplicatedObject._EventQueue)
    end
    return self._ChangedEvents[Property]
end

--[[
Destroys the replicated object.
--]]
function ReplicatedObject.Destroy<T>(self: ReplicatedObject<T>): ()
    --Disconnect the events.
    self.Changed:Destroy()
    for _, Event in self._ChangedEvents do
        Event:Destroy()
    end
    table.clear(self._ChangedEvents)

    --Migrate the object to the disposed list.
    --This allows it to be replicated until it can be removed.
    ReplicatedObject._ObjectsById[self.Id] = nil
    ReplicatedObject._DisposedObjectsById[self.Id] = self
end



return ReplicatedObject