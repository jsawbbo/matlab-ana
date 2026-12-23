classdef testlist < matlab.unittest.TestCase
    %TESTLIST   Contract and regression tests for ana.config.node.list.
    %
    % List elements are leaf nodes; get() returns ordinary MATLAB values.

    methods (Test)
        %% Construction and inspection
        function defaultConstructorIsEmpty(testCase)
            obj = ana.config.node.list();
            testCase.verifyClass(obj, 'ana.config.node.list');
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEqual(numel(obj), 0);
            testCase.verifyEqual(length(obj), 0);
        end

        function emptyListReturnsEmptyCell(testCase)
            obj = ana.config.node.list();
            testCase.verifyEqual(obj.get(), {});
            testCase.verifyEqual(+obj, {});
        end

        function setCellCreatesLeafNodes(testCase)
            obj = ana.config.node.list();
            obj.set({10, 20, 30});
            testCase.verifyClass(obj(1), 'ana.config.node.leaf');
            testCase.verifyEqual(numel(obj), 3);
            testCase.verifyFalse(isempty(obj));
        end

        function getReturnsValuesNotNodes(testCase)
            obj = ana.config.node.list();
            obj.set({10, 20, 30});
            data = obj.get();
            testCase.verifyClass(data, 'cell');
            testCase.verifyEqual(data(:), {10; 20; 30});
            testCase.verifyFalse(isa(data{1}, 'ana.config.node.base'));
        end

        function plusReturnsPlainCellArray(testCase)
            obj = ana.config.node.list();
            obj.set({"a", "b"});
            out = +obj;
            testCase.verifyEqual(out(:), {"a"; "b"});
        end

        function sizeReflectsInternalStorage(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            testCase.verifyEqual(size(obj), [1 3]);
            testCase.verifyEqual(size(obj, 2), 3);
            testCase.verifyEqual(length(obj), 3);
        end

        function cellReturnsNodesInsteadOfValues(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            nodes = cell(obj);
            testCase.verifyClass(nodes, 'cell');
            testCase.verifyClass(nodes{1}, 'ana.config.node.leaf');
            testCase.verifyEqual(nodes{1}.get(), 1);
            testCase.verifyTrue(nodes{1} == obj(1));
        end

        function emptyParenSelectionReturnsCell(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            nodes = obj([]);
            testCase.verifyClass(nodes, 'cell');
            testCase.verifyEmpty(nodes);
        end

        %% Setting and replacing elements
        function setSingleIndexAppends(testCase)
            obj = ana.config.node.list();
            obj.set(1, 5);
            testCase.verifyEqual(obj.get(), {5});
        end

        function setMultipleIndexValuePairs(testCase)
            obj = ana.config.node.list();
            obj.set(1, 5, 2, 10, 3, 15);
            testCase.verifyEqual(testlist.dataColumn(obj), {5; 10; 15});
        end

        function setExistingIndexPreservesOtherElements(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            obj.set(2, 99);
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 99; 3});
        end

        function setCellReplacesAllPreviousElements(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            obj.set({7, 8});
            testCase.verifyEqual(testlist.dataColumn(obj), {7; 8});
        end

        function emptyCellClearsElements(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            obj.set({});
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEqual(obj.get(), {});
        end

        function nullSequenceLeavesContentsUnchanged(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            first = obj(1);
            obj.set([]);
            testCase.verifyEqual(obj.get(), {1, 2});
            testCase.verifyTrue(obj(1) == first);
        end

        function clearEmptiesList(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            node = obj(1);
            obj.clear();
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEmpty(node.parent());
        end

        function clearSelectedIndexDetachesOnlyThatEntry(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            removed = obj(2);
            retained = obj(3);
            obj.clear(2);
            testCase.verifyEqual(obj.get(), {1, 3});
            testCase.verifyEmpty(removed.parent());
            testCase.verifyTrue(obj(2) == retained);
            testCase.verifyTrue(retained.parent() == obj);
        end

        function stringVectorCreatesIndividualItems(testCase)
            obj = ana.config.node.list();
            obj.set(["one", "two"]);
            testCase.verifyEqual(testlist.dataColumn(obj), {"one"; "two"});
        end

        function logicalVectorCreatesIndividualItems(testCase)
            obj = ana.config.node.list();
            obj.set([true, false]);
            testCase.verifyEqual(testlist.dataColumn(obj), {true; false});
        end

        function numericVectorReplacesListWithIndividualItems(testCase)
            obj = ana.config.node.list();
            obj.set({7});
            obj.set([1; 2; 3]);
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 2; 3});
        end

        function cellAcceptsDifferentIntegerClasses(testCase)
            obj = ana.config.node.list();
            obj.set({int32(1), int64(2)});
            testCase.verifyEqual(testlist.dataColumn(obj), {int32(1); int64(2)});
        end

        function unschemedListAcceptsHeterogeneousElements(testCase)
            obj = ana.config.node.list();
            obj.set({1, "text", true, eye(2)});
            testCase.verifyEqual(testlist.dataColumn(obj), ...
                {1; "text"; true; eye(2)});
        end

        function unschemedListCanReplaceElementWithNewType(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            obj.set(2, "two");
            testCase.verifyEqual(testlist.dataColumn(obj), {1; "two"});
        end

        function rejectsGapsWhenAppending(testCase)
            obj = ana.config.node.list();
            obj.set({1});
            testCase.verifyError(@() obj.set(3, 7), ...
                'ANA:Config:InvalidIndex');
            testCase.verifyEqual(obj.get(), {1});
        end

        function rejectsIndicesBelowOne(testCase)
            obj = ana.config.node.list();
            obj.set({1});
            testCase.verifyError(@() obj.set(0, 7), ...
                'ANA:Config:InvalidIndex');
            testCase.verifyEqual(obj.get(), {1});
        end

        function rejectsNumericMatrixAsWholeSequence(testCase)
            obj = ana.config.node.list();
            testCase.verifyError(@() obj.set(eye(2)), ...
                'ANA:Config:InvalidArgument');
        end

        function rejectsOddNumberOfSetArguments(testCase)
            obj = ana.config.node.list();
            testCase.verifyError(@() obj.set(1, 2, 3), ...
                'ANA:Config:InvalidArgument');
        end

        function rejectsUnsupportedLeafValue(testCase)
            obj = ana.config.node.list();
            testCase.verifyError(@() obj.set({@sin}), ...
                'ANA:Config:ValidationFailed');
        end

        function rejectsContainerAsListEntry(testCase)
            obj = ana.config.node.list();
            testCase.verifyError(@() obj.set(1, struct('x', 1)), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyError(@() obj.set(1, {1, 2}), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyEmpty(obj.get());
        end

        %% Element types and completeness
        function schemaBackedListWithoutContentRemainsHeterogeneous(testCase)
            obj = ana.config.node.list(Scheme=struct('type','list'));
            obj.set({1, "two", false});
            testCase.verifyEqual(testlist.dataColumn(obj), {1; "two"; false});
        end

        function numericElementSchemeRejectsString(testCase)
            sch = struct('type','list', 'content',struct('type','numeric'));
            obj = ana.config.node.list(Scheme=sch);
            obj.set({1, 2});
            testCase.verifyError(@() obj.set(2, "bad"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 2});
        end

        function numericElementSchemeAlsoConstrainsExistingChild(testCase)
            sch = struct('type','list', 'content',struct('type','numeric'));
            obj = ana.config.node.list(Scheme=sch);
            obj.set({7});
            item = obj(1);
            testCase.verifyError(@() item.set("bad"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(obj.get(), {7});
        end

        function numericElementSchemeAcceptsNumericMatrices(testCase)
            sch = struct('type','list', 'content',struct('type','numeric'));
            obj = ana.config.node.list(Scheme=sch);
            obj.set({eye(2), zeros(2)});
            testCase.verifyEqual(testlist.dataColumn(obj), {eye(2); zeros(2)});
        end

        function categoryElementSchemeEnforcesAllowedValues(testCase)
            cats = struct('value', {'one', 'two'});
            element = struct('type','category', ...
                'meta',struct('rules',cats));
            obj = ana.config.node.list(Scheme=struct('type','list', ...
                'content',element));
            obj.set({"one"});
            testCase.verifyError(@() obj.set(1, "three"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(obj.get(), {"one"});
        end

        function declaredElementTypeSurvivesClearAndReset(testCase)
            obj = ana.config.node.list(Type="numeric");
            obj.set({1});
            obj.clear();
            testCase.verifyFalse(obj.validate("text"));
            obj.set({2});
            obj.reset();
            testCase.verifyEmpty(obj.get());
            testCase.verifyFalse(obj.validate("text"));
        end

        function schemeElementTypeOverridesConstructorType(testCase)
            sch = struct('type','list', 'content',struct('type','numeric'));
            obj = ana.config.node.list(Type="string", Scheme=sch);
            testCase.verifyError(@() obj.set(1, "text"), 'ANA:Config:ValidationFailed');
            obj.set(1, 7);
            testCase.verifyEqual(obj.get(), {7});
        end

        function requiredListMustContainEntries(testCase)
            meta = struct('rules',struct('required',true));
            sch = struct('type','list', 'meta',meta, ...
                'content',struct('type','numeric'));

            obj = ana.config.node.list(Scheme=sch);

            testCase.verifyFalse(obj.iscomplete());

            obj.set([1, 2]);
            testCase.verifyTrue(obj.iscomplete());

            obj.clear();
            testCase.verifyFalse(obj.iscomplete());
        end

        function completenessChecksRequiredEntries(testCase)
            meta = struct('rules',struct('required',true));
            element = struct('type','numeric', 'meta',meta);
            sch = struct('type','list', 'content',element);
        
            obj = ana.config.node.list(Scheme=sch);
        
            testCase.verifyTrue(obj.iscomplete());
        
            obj.set([1, 2]);
            testCase.verifyTrue(obj.iscomplete());
        
            node = obj(2);
            node.clear();
            [complete, missing] = obj.iscomplete();
            testCase.verifyFalse(complete);
            testCase.verifyEqual(string(missing), "(2)");
        
            node.set(2);
            testCase.verifyTrue(obj.iscomplete());
        end

        function directUnschemedChildEditMayChangeType(testCase)
            obj = ana.config.node.list();
            obj.set({42});

            obj(1).set("now text");

            testCase.verifyEqual(obj(1).get(), "now text");
        end

        %% Indexing and child editing

        function scalarParenReferenceReturnsNode(testCase)
            obj = ana.config.node.list();
            obj.set({11, 22});
            item = obj(2);
            testCase.verifyClass(item, 'ana.config.node.leaf');
            testCase.verifyEqual(item.get(), 22);
        end

        function multipleParenReferenceReturnsCellOfNodes(testCase)
            obj = ana.config.node.list();
            obj.set({11, 22, 33});
            selected = obj([1 3]);
            testCase.verifyClass(selected, 'cell');
            testCase.verifyEqual(numel(selected), 2);
            testCase.verifyTrue(selected{1} == obj(1));
            testCase.verifyEqual(selected{2}.get(), 33);
        end

        function parenAssignmentReplacesElement(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            obj(2) = 9;
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 9; 3});
        end

        function parenAssignmentAppendsElement(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            obj(3) = 3;
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 2; 3});
        end

        function multipleParenAssignmentUsesCellValues(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            obj([1 3]) = {8, 9};
            testCase.verifyEqual(testlist.dataColumn(obj), {8; 2; 9});
        end

        function writingBackSelectionPreservesOtherChildren(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            first = obj(1);
            third = obj(3);

            selection = obj(:);
            selection{2} = 9;
            obj(:) = selection;

            testCase.verifyTrue(obj(1) == first);
            testCase.verifyTrue(obj(3) == third);
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 9; 3});
        end

        function parenDeletionRemovesElementAndShifts(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2, 3});
            obj(2) = [];
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 3});
            testCase.verifyEqual(numel(obj), 2);
        end

        function deletingAllElementsEmptiesList(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            obj(:) = [];
            testCase.verifyEqual(obj.get(), {});
            testCase.verifyTrue(isempty(obj));
        end

        function childParentPointsToList(testCase)
            obj = ana.config.node.list();
            obj.set({42});
            item = obj(1);
            testCase.verifyTrue(item.parent() == obj);
        end

        function editedChildIsVisibleInGet(testCase)
            obj = ana.config.node.list();
            obj.set({1, 2});
            node = obj(2);
            node.set(20);
            testCase.verifyEqual(testlist.dataColumn(obj), {1; 20});
        end
    end

    methods (Static, Access=private)
        function out = dataColumn(obj)
            %DATACOLUMN Return list values as a column for comparison.
            out = obj.get();
            out = out(:);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
