--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Serializers = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.Replication.Serializers)
local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    local MockPlayer = {} :: any
    local TestInstances: {Instance} = {}
    beforeEach(function()
        Serializers._InitializeStreaming()
    end)

    afterEach(function()
        for _, Object in ReplicatedObject._ObjectsById do
            Object:Destroy()
        end
        table.clear(ReplicatedObject._DisposedObjectsById)
        Serializers._InstancesToUpdate = {}

        for _, TestInstance in TestInstances do
            TestInstance:Destroy()
        end
        table.clear(TestInstances)
    end)

    describe("The encode serializer function", function()
        it("should return basic values.", function()
            expect(Serializers.EncodeIds(nil)).to.equal(nil)
            expect(Serializers.EncodeIds(false)).to.equal(false)
            expect(Serializers.EncodeIds(1)).to.equal(1)
            expect(Serializers.EncodeIds("Test")).to.equal("Test")
        end)

        it("should return instance values.", function()
            local Instance = Instance.new("Part")

            local EncodedInstance = Serializers.EncodeIds(Instance)
            expect(EncodedInstance.__Instance).to.equal(Instance)
            expect(Instance:HasTag("NexusReplicationReferencedInstance"))
            expect(Instance:GetAttribute("NexusReplicationInstanceId")).to.equal(EncodedInstance.__InstanceId)
        end)

        it("should return replicated object.", function()
            local TestReplicatedObject = ReplicatedObject.new({
                Id = "TestId",
            })

            expect(Serializers.EncodeIds(TestReplicatedObject).__ObjectId).to.equal("TestId")
        end)

        it("should return non-replicated object.", function()
            expect(Serializers.EncodeIds({
                Id = "TestId",
            }).Id).to.equal("TestId")
        end)

        it("should copy tables.", function()
            local EncodedTable = Serializers.EncodeIds({
                Key1 = "Value1",
                Key2 = "Value2",
            })
            expect(EncodedTable.Key1).to.equal("Value1")
            expect(EncodedTable.Key2).to.equal("Value2")
        end)

        it("should return tables with replicated objects.", function()
            local TestReplicatedObject1 = ReplicatedObject.new({
                Id = "TestId1",
            })
            local TestReplicatedObject2 = ReplicatedObject.new({
                Id = "TestId2",
            })
            local TestReplicatedObject3 = ReplicatedObject.new({
                Id = "TestId3",
            }, {
                Players = {},
            })
            local TestReplicatedObject4 = ReplicatedObject.new({
                Id = "TestId4",
            }, {
                Players = {MockPlayer},
            })
        
            local EncodedTable = Serializers.EncodeIds({TestReplicatedObject1, TestReplicatedObject2, TestReplicatedObject3, TestReplicatedObject4}, MockPlayer)
            expect(EncodedTable[1].__ObjectId).to.equal("TestId1")
            expect(EncodedTable[2].__ObjectId).to.equal("TestId2")
            expect(EncodedTable[3]).to.equal(nil)
            expect(EncodedTable[4].__ObjectId).to.equal("TestId4")
        end)

        it("should handle recursive tables.", function()
            local Table = {
                Key1 = "Value1",
            }
            Table.Key2 = Table

            local EncodedTable = Serializers.EncodeIds(Table)
            expect(EncodedTable.Key1).to.equal("Value1")
            expect(EncodedTable.Key2).to.equal(EncodedTable)
        end)
    end)

    describe("The decode serializer function", function()
        it("should return basic values.", function()
            expect(Serializers.DecodeIds(nil)).to.equal(nil)
            expect(Serializers.DecodeIds(false)).to.equal(false)
            expect(Serializers.DecodeIds(1)).to.equal(1)
            expect(Serializers.DecodeIds("Test")).to.equal("Test")
        end)

        it("should return instance values.", function()
            local Instance = Instance.new("Part")

            expect(Serializers.DecodeIds({__Instance = Instance, __InstanceId = "TestIntanceId"})).to.equal(Instance)
        end)

        it("should eventually set instances references that aren't streamed in yet.", function()
            local TestReplicatedObject = ReplicatedObject.new({
                Id = "TestId",
            })

            local Instance = Instance.new("Part")
            Instance:AddTag("NexusReplicationReferencedInstance")
            Instance:SetAttribute("NexusReplicationInstanceId", "TestIntanceId")
            table.insert(TestInstances, Instance)

            expect(Serializers.DecodeIds({__InstanceId = "TestIntanceId"}, TestReplicatedObject, "TestKey", TestReplicatedObject.Id, "TestKey")).to.equal(nil)

            Instance.Parent = ReplicatedStorage
            task.wait()
            expect(TestReplicatedObject.TestKey).to.equal(Instance)
        end)

        it("should not revert streamed instances changes.", function()
            local TestReplicatedObject = ReplicatedObject.new({
                Id = "TestId",
            })

            local Instance1 = Instance.new("Part")
            Instance1:AddTag("NexusReplicationReferencedInstance")
            Instance1:SetAttribute("NexusReplicationInstanceId", "TestIntanceId1")
            table.insert(TestInstances, Instance1)

            local Instance2 = Instance.new("Part")
            Instance2:AddTag("NexusReplicationReferencedInstance")
            Instance2:SetAttribute("NexusReplicationInstanceId", "TestIntanceId2")
            table.insert(TestInstances, Instance2)

            expect(Serializers.DecodeIds({__InstanceId = "TestIntanceId1"}, TestReplicatedObject, "TestKey", TestReplicatedObject.Id, "TestKey")).to.equal(nil)
            expect(Serializers.DecodeIds({__InstanceId = "TestIntanceId2", __Instance = Instance2}, TestReplicatedObject, "TestKey", TestReplicatedObject.Id, "TestKey")).to.equal(Instance2)
            TestReplicatedObject.TestKey = Instance2

            Instance1.Parent = ReplicatedStorage
            task.wait()
            expect(TestReplicatedObject.TestKey).to.equal(Instance2)
        end)

        it("should return replicated object.", function()
            local TestReplicatedObject = ReplicatedObject.new({
                Id = "TestId",
            })

            expect(Serializers.DecodeIds({
                __ObjectId = "TestId",
            })).to.equal(TestReplicatedObject)
        end)

        it("should return nil for unknown replicated objects.", function()
            expect(Serializers.DecodeIds({
                __ObjectId = "TestId",
            })).to.equal(nil)
        end)

        it("should copy tables.", function()
            local DecodedTable = Serializers.DecodeIds({
                Key1 = "Value1",
                Key2 = "Value2",
            })
            expect(DecodedTable.Key1).to.equal("Value1")
            expect(DecodedTable.Key2).to.equal("Value2")
        end)

        it("should return tables with replicated objects.", function()
            local TestReplicatedObject1 = ReplicatedObject.new({
                Id = "TestId1",
            })
            local TestReplicatedObject2 = ReplicatedObject.new({
                Id = "TestId2",
            })
        
            local DecodedTable = Serializers.DecodeIds({{__ObjectId = "TestId1"}, {__ObjectId = "TestId2"}})
            expect(DecodedTable[1]).to.equal(TestReplicatedObject1)
            expect(DecodedTable[2]).to.equal(TestReplicatedObject2)
        end)

        it("should handle recursive tables.", function()
            local Table = {
                Key1 = "Value1",
            }
            Table.Key2 = Table

            local DecodedTable = Serializers.DecodeIds(Table)
            expect(DecodedTable.Key1).to.equal("Value1")
            expect(DecodedTable.Key2).to.equal(DecodedTable)
        end)
    end)
end