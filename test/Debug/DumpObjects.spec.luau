--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DumpObjects = require(ReplicatedStorage.Packages.NexusReplicationRedux.Debug.DumpObjects)
local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    local Lines = {}
    local function AddPrint(Line: string): ()
        table.insert(Lines, `[P]{Line}`)
    end
    local function AddWarning(Line: string): ()
        table.insert(Lines, `[W]{Line}`)
    end
    local function AddIgnore(Line: string): ()
        table.insert(Lines, `[I]{Line}`)
    end

    local function expectLines(AssertLines: {string}): ()
        table.sort(Lines)
        table.sort(AssertLines)

        expect(#Lines).to.equal(#AssertLines)
        for i, Line in AssertLines do
            expect(Lines[i]).to.equal(Line)
        end
    end

    afterEach(function()
        table.clear(Lines)
        for _, Object in ReplicatedObject._ObjectsById do
            Object:Destroy()
        end
        table.clear(ReplicatedObject._DisposedObjectsById)
    end)

    describe("The FormatTags function", function()
        it("should format no tags.", function()
            expect(DumpObjects.FormatTags({})).to.equal("No tags")
        end)

        it("should format tags.", function()
            expect(DumpObjects.FormatTags({"Tag1", "Tag2"})).to.equal("Tag1, Tag2")
        end)
    end)

    describe("The DumpTable function", function()
        it("should dump normal objects.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
            })

            DumpObjects.DumpTable({Key = TestObject}, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[P]  Key: TestId (No tags)",
            })
        end)

        it("should dump disposed objects.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
                Tags = {"Tag1"},
            })
            TestObject:Destroy()

            DumpObjects.DumpTable({Key = TestObject}, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[W]  Key: TestId (Tag1) (Disposed but not garbage collected)",
            })
        end)

        it("should garbage collected objects.", function()
            DumpObjects.DumpTable({Key = {Id = "TestId", Tags = {"Tag1", "Tag2"}}}, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[W]  Key: TestId (Tag1, Tag2) (Garbage collected)",
            })
        end)

        it("should dump tables.", function()
            DumpObjects.DumpTable({Key = {"Test1", "Test2"}}, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[P]  Key (Table):",
                "[I]      1: Test1",
                "[I]      2: Test2",
            })
        end)

        it("should dump normal values.", function()
            DumpObjects.DumpTable({Key = "Test"}, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[I]  Key: Test",
            })
        end)
    end)

    describe("The DumpReplicatedObject function", function()
        it("should dump replicated objects.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
                Tags = {"Tag1", "Tag2"},
                Key = "Value",
            })

            DumpObjects.DumpReplicatedObject(TestObject, "  ", AddPrint, AddWarning, AddIgnore)
            expectLines({
                "[P]  Replicated Object TestId (Tag1, Tag2):",
                "[I]      Id: TestId",
                "[P]      Tags (Table):",
                "[I]          1: Tag1",
                "[I]          2: Tag2",
                "[I]      Key: Value",
            })
        end)
    end)

    describe("The BuildObjectDump function", function()
        local function expectObjectDump(AssertLines: {string})
            for _, Line in DumpObjects.BuildObjectDump() do
                if Line.Type == "PRINT" then
                    AddPrint(Line.Text)
                elseif Line.Type == "WARN" then
                    AddWarning(Line.Text)
                else
                    AddIgnore(Line.Text)
                end
            end
            expectLines(AssertLines)
        end

        it("should dump objects with no disposed objects.", function()
            local TestObject1 = ReplicatedObject.new({
                Id = "TestId1",
                Tags = {"Tag1"},
            })
            ReplicatedObject.new({
                Id = "TestId2",
                Tags = {"Tag2"},
                Key = TestObject1,
            })
        
            expectObjectDump({
                "[P]Object Dump (Server)",
                "[P]    Objects (kept until manually destroyed):",
                "[P]        Replicated Object TestId1 (Tag1):",
                "[I]            Id: TestId1",
                "[P]            Tags (Table):",
                "[I]                1: Tag1",
                "[P]        Replicated Object TestId2 (Tag2):",
                "[I]            Id: TestId2",
                "[P]            Tags (Table):",
                "[I]                1: Tag2",
                "[P]            Key: TestId1 (Tag1)",
            })
        end)

        it("should dump objects with disposed objects.", function()
            local TestObject1 = ReplicatedObject.new({
                Id = "TestId1",
                Tags = {"Tag1"},
            })
            ReplicatedObject.new({
                Id = "TestId2",
                Tags = {"Tag2"},
                Key = TestObject1,
            })
            TestObject1:Destroy()
        
        
            expectObjectDump({
                "[P]Object Dump (Server)",
                "[P]        Replicated Object TestId2 (Tag2):",
                "[I]            Id: TestId2",
                "[P]            Tags (Table):",
                "[I]                1: Tag2",
                "[W]            Key: TestId1 (Tag1) (Disposed but not garbage collected)",
                "[W]    Disposed Objects (kept until de-referenced):",
                "[P]    Objects (kept until manually destroyed):",
                "[P]        Replicated Object TestId1 (Tag1):",
                "[I]            Id: TestId1",
                "[P]            Tags (Table):",
                "[I]                1: Tag1",
            })
        end)
    end)
end