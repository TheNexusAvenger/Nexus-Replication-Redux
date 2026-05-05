--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventQueue = require(ReplicatedStorage.Packages.NexusReplicationRedux.Event.EventQueue)
local QueuedEvent = require(ReplicatedStorage.Packages.NexusReplicationRedux.Event.QueuedEvent)

return function()
    describe("An QueuedEvent", function()
        local TestEventQueue, TestQueuedEvent = nil, nil
        beforeEach(function()
            TestEventQueue = EventQueue.new()
            TestQueuedEvent = QueuedEvent.new(TestEventQueue)
        end)

        afterEach(function()
            TestQueuedEvent:Destroy()
        end)

        it("should connect events.", function()
            local TestEventCalls = {}
            TestQueuedEvent:Connect(function(...)
                table.insert(TestEventCalls, table.pack(...))
            end)

            TestQueuedEvent:Fire()
            TestQueuedEvent:Fire("1")
            TestQueuedEvent:Fire("1", nil, "3")

            task.wait()
            expect(#TestEventCalls).to.equal(3)
            expect(#TestEventCalls[1]).to.equal(0)
            expect(#TestEventCalls[2]).to.equal(1)
            expect(TestEventCalls[2][1]).to.equal("1")
            expect(TestEventCalls[3][1]).to.equal("1")
            expect(TestEventCalls[3][2]).to.equal(nil)
            expect(TestEventCalls[3][3]).to.equal("3")
        end)

        it("should connect events once.", function()
            local TestEventCalls = {}
            TestQueuedEvent:Once(function(...)
                table.insert(TestEventCalls, table.pack(...))
            end)

            TestQueuedEvent:Fire("1", nil, "3")
            TestQueuedEvent:Fire("1")

            task.wait()
            expect(#TestEventCalls).to.equal(1)
            expect(TestEventCalls[1][1]).to.equal("1")
            expect(TestEventCalls[1][2]).to.equal(nil)
            expect(TestEventCalls[1][3]).to.equal("3")
        end)

        it("should wait for events.", function()
            task.defer(function()
                TestQueuedEvent:Fire("1", nil, "3")
            end)

            local Value1, Value2, Value3 = TestQueuedEvent:Wait()
            expect(Value1).to.equal("1")
            expect(Value2).to.equal(nil)
            expect(Value3).to.equal("3")
        end)
    end)
end