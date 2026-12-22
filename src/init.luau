--Main module for Nexus Replication Redux.
--!strict

local RunService = game:GetService("RunService")

local DumpObjects = require(script.Debug.DumpObjects)
local NexusAdminIntegration = require(script.Debug.NexusAdminIntegration)
local EventQueue = require(script.Event.EventQueue)
local QueuedEvent = require(script.Event.QueuedEvent)
local ClientReplication = require(script.Object.Replication.ClientReplication)
local Serializers = require(script.Object.Replication.Serializers)
local ServerReplication = require(script.Object.Replication.ServerReplication)
local ReplicatedObject = require(script.Object.ReplicatedObject)
local Timer = require(script.TagClass.Timer)

export type ObjectDumpLineType = DumpObjects.ObjectDumpLineType
export type ObjectDumpLine = DumpObjects.ObjectDumpLine
export type EventQueue = EventQueue.EventQueue
export type QueuedEvent<T> = QueuedEvent.QueuedEvent<T>
export type ClientReplication = ClientReplication.ClientReplication
export type ServerReplication = ServerReplication.ServerReplication
export type ReplicatedObject<T> = ReplicatedObject.ReplicatedObject<T>
export type ReplicatedObjectContext = ReplicatedObject.ReplicatedObjectContext
export type TagClass = ReplicatedObject.TagClass
export type TimerState = Timer.TimerState
export type TimerObject = Timer.TimerObject
export type Timer = Timer.Timer

local NexusReplicationRedux = {
    Debug = {
        DumpObjects = DumpObjects,
        NexusAdminIntegration = NexusAdminIntegration,
    },
    Event = {
        EventQueue = EventQueue,
        QueuedEvent = QueuedEvent,
    },
    Object = {
        Replication = {
            ClientReplication = ClientReplication,
            Serializers = Serializers,
            ServerReplication = ServerReplication,
        },
        ReplicatedObject = ReplicatedObject,
    },
    TagClass = {
        Timer = Timer,
    },
}



--[[
Sets up replication.
Must be called on the client and server.
--]]
function NexusReplicationRedux.SetUpReplication(): ()
    if RunService:IsServer() then
        ServerReplication.new()
    else
        ClientReplication.new()
    end
end

--[[
Sets up the included tag classes.
--]]
function NexusReplicationRedux.SetUpIncludedTagClasses(): ()
    ReplicatedObject.BindToTag("Timer", Timer)
end

--[[
Sets up Nexus Admin debug commands.
Must be called on the client and server.
--]]
function NexusReplicationRedux.SetUpNexusAdmin(): ()
    NexusAdminIntegration.Load()
end




return NexusReplicationRedux