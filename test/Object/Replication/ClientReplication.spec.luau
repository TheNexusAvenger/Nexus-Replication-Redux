--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientReplication = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.Replication.ClientReplication)
local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    describe("A ClientReplication", function()
        local TestClientReplication = nil
        beforeEach(function()
            TestClientReplication = ClientReplication.new()
        end)

        afterEach(function()
            TestClientReplication:Destroy()
            for _, Object in ReplicatedObject._ObjectsById do
                Object:Destroy()
            end
            table.clear(ReplicatedObject._DisposedObjectsById)
        end)

        it("should create new objects from replication.", function()
            TestClientReplication:_HandleReplicationData({
                Objects = {
                    TestId = {
                        {
                            Key = "Id",
                            Value = "TestId",
                        } :: any,
                        {
                            Key = "Tags",
                            Value = {"TestTag1", "TestTag2"},
                        },
                    },
                },
            })

            local TestObject = ReplicatedObject._ObjectsById["TestId"]
            expect(TestObject.Id).to.equal("TestId")
            expect(#TestObject.Tags).to.equal(2)
            expect(TestObject.Tags[1]).to.equal("TestTag1")
            expect(TestObject.Tags[2]).to.equal("TestTag2")
        end)

        it("should update objects from replication.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
                TestKey1 = "TestValue1",
            })

            local ChangedTestKey1, ChangedTestKey2 = "TestValue1", nil
            local Sub1ChangedTestKey1, Sub1ChangedTestKey2 = "TestValue1", nil
            local Sub2ChangedTestKey1, Sub2ChangedTestKey2 = "TestValue1", nil
            TestObject.Changed:Connect(function()
                ChangedTestKey1 = TestObject.TestKey1
                ChangedTestKey2 = TestObject.TestKey2
            end)
            TestObject:GetPropertyChangedSignal("TestKey1"):Connect(function()
                Sub1ChangedTestKey1 = TestObject.TestKey1
                Sub1ChangedTestKey2 = TestObject.TestKey2
            end)
            TestObject:GetPropertyChangedSignal("TestKey2"):Connect(function()
                Sub2ChangedTestKey1 = TestObject.TestKey1
                Sub2ChangedTestKey2 = TestObject.TestKey2
            end)

            TestClientReplication:_HandleReplicationData({
                Objects = {
                    TestId = {
                        {
                            Key = "TestKey1",
                            --Value is unset.
                        } :: any,
                        {
                            Key = "TestKey2",
                            Value = "TestValue2",
                        },
                    },
                },
            })

            expect(TestObject.TestKey1).to.equal(nil)
            expect(TestObject.TestKey2).to.equal("TestValue2")
            task.wait()

            --Tests that events are held until all updates are complete.
            --This test might only fail in Immediate event mode, if it will fail.
            expect(ChangedTestKey1).to.equal(nil)
            expect(ChangedTestKey2).to.equal("TestValue2")
            expect(Sub1ChangedTestKey1).to.equal(nil)
            expect(Sub1ChangedTestKey2).to.equal("TestValue2")
            expect(Sub2ChangedTestKey1).to.equal(nil)
            expect(Sub2ChangedTestKey2).to.equal("TestValue2")
        end)
    end)
end