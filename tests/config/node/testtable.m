classdef testtable < matlab.unittest.TestCase
    %TESTTABLE   Contract and regression tests for ana.config.node.table.
    %
    % A table is an ordered collection of ana.config.node.dict rows.
    % get() combines compatible records into a struct array.

    methods (Test)
        %% Construction, shape, and materialization
        function defaultConstructorIsEmpty(testCase)
            obj = ana.config.node.table();
            testCase.verifyClass(obj, 'ana.config.node.table');
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEqual(numel(obj), 0);
            testCase.verifyEqual(length(obj), 0);
        end

        function emptyTableReturnsEmptyCell(testCase)
            obj = ana.config.node.table();
            testCase.verifyEqual(obj.get(), {});
            testCase.verifyEqual(+obj, {});
        end

        function setScalarStructCreatesDictionaryRow(testCase)
            obj = ana.config.node.table();
            obj.set(struct('name', "alpha", 'count', 2));
            testCase.verifyClass(obj(1), 'ana.config.node.dict');
            row = obj(1);
            testCase.verifyEqual(row.name.get(), "alpha");
            testCase.verifyEqual(row.count.get(), 2);
        end

        function displaysRowsAndNestedDictionaries(testCase)
            obj = ana.config.node.table();
            obj.set(struct('nested', struct('count', 17)));

            output = evalc('display(obj)');

            testCase.verifyMatches(output, '-\s+nested:');
            testCase.verifyMatches(output, 'count:\s+17');
        end

        function dumpReturnsYamlSequenceOfRecords(testCase)
            obj = ana.config.node.table();
            testCase.verifyEqual(strtrim(obj.dump()), "[]");
            obj.set({struct('x', 1), struct('x', 2)});
            data = ana.file.yaml.parse(obj.dump(), ConvertToArray=false);
            testCase.verifyEqual(data, {struct('x', 1); struct('x', 2)});
        end

        function getMaterializesRowAsPlainStruct(testCase)
            obj = ana.config.node.table();
            obj.set(struct('name', "alpha", 'count', 2));
            out = obj.get();
            testCase.verifyClass(out, 'struct');
            testCase.verifyEqual(numel(out), 1);
            testCase.verifyEqual(out(1).name, "alpha");
            testCase.verifyEqual(out(1).count, 2);
        end

        function setStructArrayCreatesMultipleRows(testCase)
            obj = ana.config.node.table();
            rows = [struct('name',"a",'count',1), ...
                    struct('name',"b",'count',2)];
            obj.set(rows);
            testCase.verifyEqual(numel(obj), 2);
            testCase.verifyEqual(obj.get(), rows);
        end

        function getKeepsDictionaryRecordsInCells(testCase)
            %GETKEEPSDICTIONARYRECORDSINCELLS   Preserve non-identifier keys.
            obj = ana.config.node.table();
            obj.set({{'record name', "alpha"}, {'record name', "beta"}});
            rows = obj.get();
            testCase.verifyClass(rows, 'cell');
            testCase.verifyClass(rows{1}, 'ana.type.dict');
            testCase.verifyEqual(rows{2}.("record name"), "beta");
        end

        function setCellOfStructsCreatesMultipleRows(testCase)
            obj = ana.config.node.table();
            obj.set({struct('name',"a"), struct('name',"b")});
            testCase.verifyEqual(numel(obj), 2);
            testCase.verifyEqual(testtable.field(obj, 1, 'name'), "a");
            testCase.verifyEqual(testtable.field(obj, 2, 'name'), "b");
        end

        function setCellOfNameValueCells(testCase)
            obj = ana.config.node.table();
            obj.set({{'name', "a", 'count', 1}, ...
                     {'name', "b", 'count', 2}});
            out = obj.get();
            testCase.verifyEqual(out(1).name, "a");
            testCase.verifyEqual(out(2).count, 2);
        end

        function plusReturnsPlainRows(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 7));
            out = +obj;
            testCase.verifyClass(out, 'struct');
            testCase.verifyEqual(out(1).x, 7);
        end

        function sizeAndLengthReflectRows(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2), struct('x',3)});
            testCase.verifyEqual(size(obj), [1 3]);
            testCase.verifyEqual(size(obj, 2), 3);
            testCase.verifyEqual(length(obj), 3);
        end

        function cellReturnsDictionaryNodes(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 3));
            nodes = cell(obj);
            testCase.verifyClass(nodes, 'cell');
            testCase.verifyClass(nodes{1}, 'ana.config.node.dict');
            testCase.verifyTrue(nodes{1} == obj(1));
        end

        function emptyParenSelectionReturnsCell(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 3));
            nodes = obj([]);
            testCase.verifyClass(nodes, 'cell');
            testCase.verifyEmpty(nodes);
        end

        function fieldnamesIncludesKeysFromAllUnschemedRecords(testCase)
            %FIELDNAMESINCLUDESKEYSFROMALLUNSCHEMEDRECORDS List each record key once.
            obj = ana.config.node.table();
            obj.set({struct('id', "first"), struct('id', "second", 'count', 2)});

            names = string(fieldnames(obj));
            testCase.verifyEqual(sort(names(:)), ["count"; "id"]);
        end

        %% Key-value selection
        function selectReturnsMatchingRowsInTableOrder(testCase)
            %SELECTRETURNSMATCHINGROWSINTABLEORDER Use the indices for parenthesis lookup.
            obj = ana.config.node.table();
            obj.set({struct('id', "target", 'count', 1), ...
                struct('id', "other"), struct('count', 3), ...
                struct('id', "target", 'count', 4)});
            first = obj(1);

            indices = obj.select('id', "target");
            testCase.assertEqual(indices(:), [1; 4]);
            rows = obj(indices);
            testCase.verifyTrue(rows{1} == first);
            testCase.verifyEqual(rows{2}.count.get(), 4);
        end

        function selectDistinguishesEmptyValuesFromMissingFields(testCase)
            %SELECTDISTINGUISHESEMPTYVALUESFROMMISSINGFIELDS Match only records containing the key.
            obj = ana.config.node.table();
            testCase.verifyEmpty(obj.select("label", []));

            obj.set({struct('label', []), struct('count', 2), struct('label', "")});
            testCase.verifyEqual(obj.select("label", []), 1);
            testCase.verifyEqual(obj.select("label", ""), 3);
            testCase.verifyEmpty(obj.select("label", "unknown"));
            testCase.verifyEmpty(obj.select("unknown", []));
        end

        function selectComparesWholeArraysIncludingNaNs(testCase)
            %SELECTCOMPARESWHOLEARRAYSINCLUDINGNANS Preserve element order and dimensions.
            obj = ana.config.node.table();
            obj.set({struct('score', [1 NaN]), struct('score', [NaN 1]), ...
                struct('score', [1; NaN])});

            testCase.verifyEqual(obj.select("score", [1 NaN]), 1);
        end

        function selectMatchesNestedMappingsWithArbitraryKeys(testCase)
            %SELECTMATCHESNESTEDMAPPINGSWITHARBITRARYKEYS Compare materialized dictionary values.
            obj = ana.config.node.table();
            obj.set({{'record details', struct('count', 1)}, ...
                     {'record details', struct('count', 2)}});

            testCase.verifyEqual(obj.select("record details", struct('count', 2)), 2);
        end

        %% Whole-table replacement and editing
        function replacingRowsRemovesPreviousRows(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            obj.set(struct('y', 9));
            testCase.verifyEqual(numel(obj), 1);
            testCase.verifyEqual(testtable.field(obj, 1, 'y'), 9);
        end

        function setEmptyCellClearsTable(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj.set({});
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEqual(obj.get(), {});
        end
        
        function setEmptySequenceClearsTable(tc)
            obj = ana.config.node.table();
            obj.set(struct(id="test"));

            tc.verifyEqual(numel(obj),1);

            obj.set(zeros(1,0));
            tc.verifyEmpty(obj);
        end

        function nullSequenceLeavesRecordsUnchanged(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj.set([]);
            testCase.verifyEqual(obj.get(), struct('x', 1));
        end

        function clearEmptiesTable(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            row = obj(1);
            obj.clear();
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEmpty(row.parent());
        end

        function clearSelectedIndexDetachesOnlyThatRecord(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            removed = obj(1);
            retained = obj(2);
            obj.clear(1);
            testCase.verifyEqual(obj.get(), struct('x', 2));
            testCase.verifyEmpty(removed.parent());
            testCase.verifyTrue(obj(1) == retained);
            testCase.verifyTrue(retained.parent() == obj);
        end

        function resetWithoutSchemeClearsContents(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj.reset();
            testCase.verifyEqual(obj.get(), {});
        end

        function resetRestoresDefaultRecords(testCase)
            sch = testtable.rowScheme();
            defaults = {struct('name', "first", 'count', 1), ...
                        struct('name', "second", 'count', 2)};
            sch.meta.default = defaults;
            obj = ana.config.node.table(Scheme=sch);
            testCase.verifyEqual(obj.get(), [defaults{:}]);

            obj.clear();
            testCase.verifyEmpty(obj.get());
            obj.set(1, {'name', "edited", 'count', 3});
            obj.reset();

            testCase.verifyEqual(obj.get(), [defaults{:}]);
            row = obj(1);
            testCase.verifyTrue(row.parent() == obj);
        end

        function setExistingRowReplacesItsContents(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            obj.set(1, struct('y', 8));
            out = obj.get();
            testCase.verifyEqual(numel(out), 2);
            testCase.verifyEqual(out{1}, struct('y', 8));
            testCase.verifyEqual(out{2}, struct('x', 2));
        end

        function setNameValuePairsUpdatesOnlySuppliedFields(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1,'y',2), struct('x',3)});
            row = obj(1);
            obj.set(1, {'x', 5, 'z', 8});
            testCase.verifyTrue(obj(1) == row);
            testCase.verifyEqual(obj.get(), {struct('x',5,'y',2,'z',8), struct('x',3)});
        end

        function setAtNextIndexAppendsRow(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj.set(2, struct('x', 2));
            testCase.verifyEqual(numel(obj), 2);
            testCase.verifyEqual(testtable.field(obj, 2, 'x'), 2);
        end

        function setRejectsGapsWhenAppending(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            testCase.verifyError(@() obj.set(3, struct('x', 3)), ...
                'ANA:Config:InvalidIndex');
        end

        function setRejectsNonRecordValue(testCase)
            obj = ana.config.node.table();
            testCase.verifyError(@() obj.set(42), ...
                'ANA:Config:InvalidArgument');
        end

        function setRejectsOddArgumentCount(testCase)
            obj = ana.config.node.table();
            testCase.verifyError(@() obj.set(1, struct('x',1), 2), ...
                'ANA:Config:InvalidArgument');
        end

        function rejectsNonRecordInCellReplacement(testCase)
            obj = ana.config.node.table();
            testCase.verifyError(@() obj.set({42}), ...
                'ANA:Config:InvalidArgument');
        end

        %% Paren indexing, assignment, and deletion
        function scalarParenReferenceReturnsRowNode(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            row = obj(2);
            testCase.verifyClass(row, 'ana.config.node.dict');
            testCase.verifyEqual(row.x.get(), 2);
        end

        function multipleParenReferenceReturnsCellOfRows(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2), struct('x',3)});
            selected = obj([1 3]);
            testCase.verifyClass(selected, 'cell');
            testCase.verifyEqual(numel(selected), 2);
            testCase.verifyTrue(selected{1} == obj(1));
            testCase.verifyEqual(selected{2}.x.get(), 3);
        end

        function parenAssignmentReplacesRow(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj(1) = struct('x', 99);
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 99);
        end

        function parenAssignmentAppendsRow(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            obj(end+1) = struct('x', 2);
            testCase.verifyEqual(testtable.field(obj, 2, 'x'), 2);
        end

        function multipleParenAssignmentWithCellValues(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            obj([1 2]) = {struct('x',8), struct('x',9)};
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 8);
            testCase.verifyEqual(testtable.field(obj, 2, 'x'), 9);
        end

        function indexedFieldAssignmentUpdatesRow(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 1));
            row = obj(1);
            leaf = row.x;
            obj(1).x = 12;
            testCase.verifyTrue(obj(1) == row);
            testCase.verifyTrue(row.x == leaf);
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 12);
        end

        function failedRecordAssignmentDoesNotAppendRow(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            testCase.verifyError(@() obj.set(1, {'count', "invalid"}), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyTrue(isempty(obj));
        end

        function parenDeletionRemovesRowAndShifts(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2), struct('x',3)});
            obj(2) = [];
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 1);
            testCase.verifyEqual(testtable.field(obj, 2, 'x'), 3);
            testCase.verifyEmpty(obj.select("x", 2));
            testCase.verifyEqual(obj.select("x", 3), 2);
        end

        function deletingAllRowsEmptiesTable(testCase)
            obj = ana.config.node.table();
            obj.set({struct('x',1), struct('x',2)});
            obj(:) = [];
            testCase.verifyTrue(isempty(obj));
            testCase.verifyEqual(obj.get(), {});
        end

        function rowAndLeafExposeImmediateParents(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 4));
            row = obj(1);
            testCase.verifyTrue(row.parent() == obj);
            item = row.x;
            testCase.verifyTrue(item.parent() == row);
        end

        function modifyingRowNodeAffectsTableValues(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 4));
            row = obj(1);
            row.set('x', 25);
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 25);
            testCase.verifyEmpty(obj.select("x", 4));
            testCase.verifyEqual(obj.select("x", 25), 1);
        end

        %% Scheme-backed rows (in-memory synthetic scheme)
        function unschemedTableRowAllowsLeafTypeChange(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 2));
            row = obj(1);
            row.x = "text";
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), "text");
            row.x = false;
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), false);
        end

        function unsupportedTableLeafUpdatePreservesValue(testCase)
            obj = ana.config.node.table();
            obj.set(struct('x', 2));
            row = obj(1);
            testCase.verifyError(@() row.set('x', @sin), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(testtable.field(obj, 1, 'x'), 2);
        end

        function schemeCreatesCorrectLeafTypes(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            obj.set(struct('name', "alpha", 'count', 2));
            row = obj(1);
            testCase.verifyClass(row.name, 'ana.config.node.leaf');
            testCase.verifyClass(row.count, 'ana.config.node.leaf');
            testCase.verifyEqual(testtable.field(obj, 1, 'name'), "alpha");
            testCase.verifyEqual(testtable.field(obj, 1, 'count'), 2);
        end

        function schemeRejectsUnknownField(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            testCase.verifyError(@() obj.set(struct('alien', 1)), ...
                'ANA:Config:ValidationFailed');
        end

        function schemeRejectsIncompatibleFieldType(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            original = struct('name', "original", 'count', 1);
            obj.set(original);
            rows = {struct('name', "valid", 'count', 2), struct('name', 123, 'count', 3)};
            testCase.verifyError(@() obj.set(rows), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyEqual(obj.get(), original);
        end

        function schemeRejectsExistingFieldTypeChange(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            obj.set(struct('name', "alpha", 'count', 2));
            row = obj(1);
            testCase.verifyError(@() row.set('count', "bad"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(testtable.field(obj, 1, 'count'), 2);
        end

        function schemeRejectsUnknownFieldOnRowEdit(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            obj.set(struct('name', "alpha", 'count', 2));
            row = obj(1);
            testCase.verifyError(@() row.set('other', 1), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyEqual(row.name.get(), "alpha");
        end

        function validateDistinguishesRecordsFromScalarValues(testCase)
            obj = ana.config.node.table();
            testCase.verifyTrue(obj.validate(struct('count', 2)));
            [valid, reason] = obj.validate(2);
            testCase.verifyFalse(valid);
            testCase.verifyNotEmpty(reason);
            testCase.verifyEmpty(obj.get());
        end

        function validateUsesRecordSchemeWithoutChangingContents(testCase)
            obj = ana.config.node.table(Scheme=testtable.rowScheme());
            original = struct('name', "original", 'count', 1);
            obj.set(original);
            row = obj(1);

            testCase.verifyTrue(obj.validate({'name', "candidate", 'count', 2}));
            [valid, reason] = obj.validate(struct('count', "bad"));
            testCase.verifyFalse(valid);
            testCase.verifyNotEmpty(reason);
            testCase.verifyFalse(obj.validate(struct('other', 3)));
            testCase.verifyTrue(obj(1) == row);
            testCase.verifyEqual(obj.get(), original);
        end

        function requiredTableMustContainRecords(testCase)
            sch = testtable.rowScheme();
            sch.meta.rules.required = true;
            obj = ana.config.node.table(Scheme=sch);
        
            testCase.verifyFalse(obj.iscomplete());
        
            obj.set(struct('count', 2));
            testCase.verifyTrue(obj.iscomplete());
        
            obj.clear();
            testCase.verifyFalse(obj.iscomplete());
        end
        
        function completenessChecksRequiredRecordFields(testCase)
            sch = testtable.rowScheme();
            sch.content{2}.meta.rules.required = true;
            obj = ana.config.node.table(Scheme=sch);
        
            testCase.verifyTrue(obj.iscomplete());
        
            obj.set(struct('count', 2));
            testCase.verifyTrue(obj.iscomplete());
        
            row = obj(1);
            count = row.count;
            count.clear();
        
            testCase.verifyFalse(obj.iscomplete());
        
            count.set(2);
            testCase.verifyTrue(obj.iscomplete());
        end

        function completenessDetectsAbsentRequiredRecordFields(testCase)
            sch = testtable.rowScheme();
            sch.content{2}.meta.rules.required = true;
            obj = ana.config.node.table(Scheme=sch);

            obj.set(struct('name',"alpha"));
            testCase.verifyFalse(obj.iscomplete());

            obj.set(1, {'count',2});
            testCase.verifyTrue(obj.iscomplete());
        end
    end

    methods (Static, Access=private)
        function out = row(obj, index)
            %ROW Return the plain MATLAB mapping for a single record.
            row = obj(index);
            out = row.get();
        end

        function out = field(obj, index, name)
            %FIELD Return the plain MATLAB value of one record field.
            record = testtable.row(obj, index);
            out = record.(name);
        end

        function s = rowScheme()
            %ROWSCHEME Define the fields and types shared by the test records.
            s = struct('type', 'table', 'content', {{ ...
                struct('key', 'name',  'type', 'string'), ...
                struct('key', 'count', 'type', 'numeric') }});
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
