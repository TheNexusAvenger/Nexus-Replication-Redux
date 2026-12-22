--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerReplication = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.Replication.ServerReplication)
local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    describe("A ServerReplication", function()
        local TestServerReplication, TestReplicatedObject = nil, nil
        local MockPlayer = {} :: any
        beforeEach(function()
            TestServerReplication = ServerReplication.new()

            TestReplicatedObject = ReplicatedObject.new({
                TestKey1 = "TestValue1",
                TestKey2 = "TestValue2",
            })
        end)

        afterEach(function()
            TestServerReplication:Destroy()
            TestReplicatedObject:Destroy()
        end)

        it("should serialize objects.", function()
            local SerializedData = TestServerReplication:_SerializeObjects(MockPlayer)
            local SerializedObject = SerializedData.Objects[TestReplicatedObject.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(4)
            expect(SerializedObject[1].Key).to.equal("Id")
            expect(SerializedObject[1].Value).to.equal(TestReplicatedObject.Id)
            expect(SerializedObject[2].Key).to.equal("Tags")
            expect(#SerializedObject[2].Value).to.equal(0)
            expect(SerializedObject[3].Key).to.equal("TestKey1")
            expect(SerializedObject[3].Value).to.equal("TestValue1")
            expect(SerializedObject[4].Key).to.equal("TestKey2")
            expect(SerializedObject[4].Value).to.equal("TestValue2")
            expect(next(SerializedData.Events)).to.equal(nil)

            expect(TestServerReplication._ConnectedPlayers[MockPlayer]).to.equal(true)
        end)

        it("should serialize objects with replicated object references.", function()
            TestReplicatedObject.TestKey3 = TestReplicatedObject

            local SerializedData = TestServerReplication:_SerializeObjects(MockPlayer)
            local SerializedObject = SerializedData.Objects[TestReplicatedObject.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(5)
            expect(SerializedObject[1].Key).to.equal("Id")
            expect(SerializedObject[1].Value).to.equal(TestReplicatedObject.Id)
            expect(SerializedObject[2].Key).to.equal("Tags")
            expect(#SerializedObject[2].Value).to.equal(0)
            expect(SerializedObject[3].Key).to.equal("TestKey1")
            expect(SerializedObject[3].Value).to.equal("TestValue1")
            expect(SerializedObject[4].Key).to.equal("TestKey2")
            expect(SerializedObject[4].Value).to.equal("TestValue2")
            expect(SerializedObject[5].Key).to.equal("TestKey3")
            expect(SerializedObject[5].Value.__ObjectId).to.equal(TestReplicatedObject.Id)
            expect(next(SerializedData.Events)).to.equal(nil)

            expect(TestServerReplication._ConnectedPlayers[MockPlayer]).to.equal(true)
        end)

        it("should not serialize empty changes.", function()
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            table.clear(TestServerReplication._PropertyChanges)

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize new objects.", function()
            TestServerReplication._ConnectedPlayers[MockPlayer] = true

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            local SerializedObject = PlayerSerializedData[MockPlayer].Objects[TestReplicatedObject.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(4)
            expect(SerializedObject[1].Key).to.equal("Id")
            expect(SerializedObject[1].Value).to.equal(TestReplicatedObject.Id)
            expect(SerializedObject[2].Key).to.equal("Tags")
            expect(#SerializedObject[2].Value).to.equal(0)
            expect(SerializedObject[3].Key).to.equal("TestKey1")
            expect(SerializedObject[3].Value).to.equal("TestValue1")
            expect(SerializedObject[4].Key).to.equal("TestKey2")
            expect(SerializedObject[4].Value).to.equal("TestValue2")

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize changes.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject.TestKey1 = nil --Tests serializing nil values.
            TestReplicatedObject.TestKey2 = "TestValue3"
            TestReplicatedObject.TestKey2 = "TestValue4" --Tests serilaizing the latest change.

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            local SerializedObject = PlayerSerializedData[MockPlayer].Objects[TestReplicatedObject.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(2)
            expect(SerializedObject[1].Key).to.equal("TestKey1")
            expect(SerializedObject[1].Value).to.equal(nil)
            expect(SerializedObject[2].Key).to.equal("TestKey2")
            expect(SerializedObject[2].Value).to.equal("TestValue4")

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize changes with replicated object references.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject.TestKey1 = TestReplicatedObject

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            local SerializedObject = PlayerSerializedData[MockPlayer].Objects[TestReplicatedObject.Id]
            expect(#SerializedObject).to.equal(1)
            expect(SerializedObject[1].Key).to.equal("TestKey1")
            expect(SerializedObject[1].Value.__ObjectId).to.equal(TestReplicatedObject.Id)

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize events.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject:FireEvent("TestEvent1")
            TestReplicatedObject:FireEvent("TestEvent2", 1, nil, 3)
        
            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            local SerializedObjectEvents = PlayerSerializedData[MockPlayer].Events[TestReplicatedObject.Id]
            expect(#SerializedObjectEvents).to.equal(2)
            expect(SerializedObjectEvents[1].Name).to.equal("TestEvent1")
            expect(#SerializedObjectEvents[1].Arguments).to.equal(0)
            expect(SerializedObjectEvents[2].Name).to.equal("TestEvent2")
            expect(SerializedObjectEvents[2].Arguments[1]).to.equal(1)
            expect(SerializedObjectEvents[2].Arguments[2]).to.equal(nil)
            expect(SerializedObjectEvents[2].Arguments[3]).to.equal(3)

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize events with replicated object references.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject:FireEvent("TestEvent", TestReplicatedObject)

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            local SerializedObjectEvents = PlayerSerializedData[MockPlayer].Events[TestReplicatedObject.Id]
            expect(#SerializedObjectEvents).to.equal(1)
            expect(SerializedObjectEvents[1].Name).to.equal("TestEvent")
            expect(SerializedObjectEvents[1].Arguments[1].__ObjectId).to.equal(TestReplicatedObject.Id)

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)
    end)

    describe("A ServerReplication with replication contexts", function()
        local TestServerReplication, TestReplicatedObject1, TestReplicatedObject2 = nil, nil, nil
        local MockPlayer = {} :: any
        beforeEach(function()
            TestServerReplication = ServerReplication.new()

            TestReplicatedObject1 = ReplicatedObject.new({
                TestKey1 = "TestValue1",
                TestKey2 = "TestValue2",
            }, {
                Players = {},
            })
            TestReplicatedObject2 = ReplicatedObject.new({
                TestKey1 = "TestValue1",
                TestKey2 = "TestValue2",
                TestKey3 = TestReplicatedObject1,
            }, {
                Players = {MockPlayer},
            })
            TestReplicatedObject2.TestKey4 = TestReplicatedObject2
        end)

        afterEach(function()
            TestServerReplication:Destroy()
            TestReplicatedObject1:Destroy()
            TestReplicatedObject2:Destroy()
        end)

        it("should serialize objects.", function()
            local SerializedData = TestServerReplication:_SerializeObjects(MockPlayer)
            expect(SerializedData.Objects[TestReplicatedObject1.Id]).to.equal(nil)

            local SerializedObject = SerializedData.Objects[TestReplicatedObject2.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(6)
            expect(SerializedObject[1].Key).to.equal("Id")
            expect(SerializedObject[1].Value).to.equal(TestReplicatedObject2.Id)
            expect(SerializedObject[2].Key).to.equal("Tags")
            expect(#SerializedObject[2].Value).to.equal(0)
            expect(SerializedObject[3].Key).to.equal("TestKey1")
            expect(SerializedObject[3].Value).to.equal("TestValue1")
            expect(SerializedObject[4].Key).to.equal("TestKey2")
            expect(SerializedObject[4].Value).to.equal("TestValue2")
            expect(SerializedObject[5].Key).to.equal("TestKey3")
            expect(SerializedObject[5].Value).to.equal(nil)
            expect(SerializedObject[6].Key).to.equal("TestKey4")
            expect(SerializedObject[6].Value.__ObjectId).to.equal(TestReplicatedObject2.Id)
            expect(next(SerializedData.Events)).to.equal(nil)

            expect(TestServerReplication._ConnectedPlayers[MockPlayer]).to.equal(true)
        end)

        it("should serialize changes.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject2.TestKey1 = "TestValue"
            TestReplicatedObject2.TestKey1 = nil --Tests serializing nil values.
            TestReplicatedObject2.TestKey2 = "TestValue3"
            TestReplicatedObject2.TestKey2 = "TestValue4" --Tests serilaizing the latest change.
            TestReplicatedObject2.TestKey5 = TestReplicatedObject1
            TestReplicatedObject2.TestKey6 = TestReplicatedObject2

            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(PlayerSerializedData[MockPlayer].Objects[TestReplicatedObject1.Id]).to.equal(nil)

            local SerializedObject = PlayerSerializedData[MockPlayer].Objects[TestReplicatedObject2.Id]
            table.sort(SerializedObject, function(a, b) return a.Key < b.Key end)
            expect(#SerializedObject).to.equal(4)
            expect(SerializedObject[1].Key).to.equal("TestKey1")
            expect(SerializedObject[1].Value).to.equal(nil)
            expect(SerializedObject[2].Key).to.equal("TestKey2")
            expect(SerializedObject[2].Value).to.equal("TestValue4")
            expect(SerializedObject[3].Key).to.equal("TestKey5")
            expect(SerializedObject[3].Value).to.equal(nil)
            expect(SerializedObject[4].Key).to.equal("TestKey6")
            expect(SerializedObject[4].Value.__ObjectId).to.equal(TestReplicatedObject2.Id)

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)

        it("should serialize events.", function()
            table.clear(TestServerReplication._PropertyChanges)
            TestServerReplication._ConnectedPlayers[MockPlayer] = true
            TestReplicatedObject1:FireEvent("TestEvent1")
            TestReplicatedObject2:FireEvent("TestEvent2", 1, nil, TestReplicatedObject1, TestReplicatedObject2)
        
            local PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(PlayerSerializedData[MockPlayer].Events[TestReplicatedObject1.Id]).to.equal(nil)

            local SerializedObjectEvents = PlayerSerializedData[MockPlayer].Events[TestReplicatedObject2.Id]
            expect(#SerializedObjectEvents).to.equal(1)
            expect(SerializedObjectEvents[1].Name).to.equal("TestEvent2")
            expect(SerializedObjectEvents[1].Arguments[1]).to.equal(1)
            expect(SerializedObjectEvents[1].Arguments[2]).to.equal(nil)
            expect(SerializedObjectEvents[1].Arguments[3]).to.equal(nil)
            expect(SerializedObjectEvents[1].Arguments[4].__ObjectId).to.equal(TestReplicatedObject2.Id)

            PlayerSerializedData = TestServerReplication:_SerializeChanges(MockPlayer)
            expect(next(PlayerSerializedData[MockPlayer].Objects)).to.equal(nil)
            expect(next(PlayerSerializedData[MockPlayer].Events)).to.equal(nil)
        end)
    end)
end