classdef testisequal < matlab.unittest.TestCase
    %TESTISEQUAL Verify semantic equality of MATLAB and ANA values.
    %
    % Tests specify the agreed semantics, independently of the current
    % implementation. No YAML parser or configuration instance is needed.
    %
    % Struct arrays with multiple records can compare with same-sized cell
    % arrays of mappings. Array shape and nesting are significant. Numeric
    % and logical values are distinct.
    % Scalar structs and dictionaries, and character vectors and scalar
    % strings, are equivalent representations of mappings and text.

    methods (Test)
        %% Scalar values and semantic types
        function comparesNumericValues(tc)
            tc.verifyComparison(42, 42, true);
            tc.verifyComparison(42, 43, false);
            tc.verifyComparison(single(42), 42, true);
            tc.verifyComparison(int32(42), 42, true);
            tc.verifyComparison(Inf, Inf, true);
            tc.verifyComparison(Inf, -Inf, false);
        end

        function correspondingNaNsAreEqual(tc)
            tc.verifyComparison(NaN, NaN, true);
            tc.verifyComparison(NaN, 0, false);
            tc.verifyComparison([1 NaN 3], [1 NaN 3], true);
            tc.verifyComparison([1 NaN 3], [1 3 NaN], false);
        end

        function comparesLogicalValues(tc)
            tc.verifyComparison(true, true, true);
            tc.verifyComparison(false, false, true);
            tc.verifyComparison(true, false, false);
        end

        function characterVectorsAndScalarStringsAreEquivalent(tc)
            tc.verifyComparison('hello', "hello", true);
            tc.verifyComparison('', "", true);
            tc.verifyComparison('hello', "Hello", false);
            tc.verifyComparison('ab', ["a", "b"], false);
        end

        function semanticTypesRemainDistinct(tc)
            tc.verifyComparison(1, true, false);
            tc.verifyComparison(0, false, false);
            tc.verifyComparison([1 0], [true false], false);
            tc.verifyComparison(65, 'A', false);
            tc.verifyComparison(65, "A", false);
            tc.verifyComparison(1, "1", false);
            tc.verifyComparison(true, "true", false);
        end

        %% Mappings
        function structAndDictionaryAreEquivalent(tc)
            s = struct('number', 42, 'text', "hello");
            d = ana.type.dict("number", 42, "text", 'hello');
            tc.verifyComparison(s, d, true);
            tc.verifyComparison(struct(), ana.type.dict(), true);
        end

        function mappingKeyOrderIsIrrelevant(tc)
            a = struct('x', 1, 'y', 2);
            b = struct('y', 2, 'x', 1);
            c = ana.type.dict("y", 2, "x", 1);
            d = ana.type.dict("x", 1, "y", 2);
            tc.verifyComparison(a, b, true);
            tc.verifyComparison(a, c, true);
            tc.verifyComparison(c, d, true);
        end

        function mappingKeysAndValuesMustMatch(tc)
            a = struct('x', 1, 'y', 2);
            tc.verifyComparison(a, struct('x', 1, 'z', 2), false);
            tc.verifyComparison(a, struct('x', 1), false);
            tc.verifyComparison(a, ana.type.dict("x", 2, "y", 1), false);
            tc.verifyComparison(a, ana.type.dict("X", 1, "y", 2), false);
        end

        function arbitraryDictionaryKeysAreSupported(tc)
            a = ana.type.dict("a b", 1, "x/y", "text");
            b = ana.type.dict("x/y", 'text', "a b", 1);
            c = ana.type.dict("x/y", 'text', "a-b", 1);
            tc.verifyComparison(a, b, true);
            tc.verifyComparison(a, c, false);
        end

        function missingKeyDiffersFromNullValue(tc)
            a = struct('x', []);
            b = ana.type.dict("x", []);
            tc.assertTrue(isfield(b, 'x'));
            tc.verifyComparison(a, b, true);
            tc.verifyComparison(a, struct(), false);
            tc.verifyComparison(b, ana.type.dict(), false);
        end

        function comparesNestedMappingsRecursively(tc)
            a = struct('inner', struct('value', "text", 'samples', [1 NaN]), ...
                'enabled', true);
            inner = ana.type.dict("samples", [1 NaN], "value", 'text');
            b = ana.type.dict("enabled", true, "inner", inner);
            tc.verifyComparison(a, b, true);
            inner.samples = [NaN 1];
            b.inner = inner;
            tc.verifyComparison(a, b, false);
        end

        function mappingSequencesAreRepresentationIndependent(tc)
            a = struct( ...
                id="Test:Simple:Message", ...
                result="ok", ...
                title="TITLE!", ...
                message="A message with some more info....");

            b = a;
            b.id = "Test:Simple:Message2";

            c = a;
            c.id = "Test:Simple:Message3";

            % Equivalent representations.
            records = [a,b,c];
            structs = {a,b,c};
            dicts = {ana.type.dict(a),ana.type.dict(b),ana.type.dict(c)};
            mixed = {a,ana.type.dict(b),c};

            % Include the enclosing configuration dictionary.
            values = {
                struct(disabled=records)
                struct(disabled={structs})
                struct(disabled={dicts})
                struct(disabled={mixed})
                };

            % All representations must be mutually equivalent.
            for i = 1:numel(values)
                for j = 1:numel(values)
                    tc.verifyComparison(values{i},values{j},true);
                end
            end

            % Record order remains significant.
            tc.verifyComparison(records,structs([2,1,3]),false);

            % Dimensions remain significant.
            tc.verifyComparison(records,structs.',false);

            % Record count remains significant.
            tc.verifyComparison(records,structs(1:2),false);

            % Record values remain significant.
            b.result = "cancel";
            tc.verifyComparison(records,{a,b,c},false);

            % Record keys remain significant.
            b = rmfield(b,'result');
            tc.verifyComparison(records,{a,b,c},false);
        end        

        %% Sequences and arrays
        function comparesHeterogeneousCellsRecursively(tc)
            a = {1, 'text', true, struct('x', NaN)};
            b = {1, "text", true, ana.type.dict("x", NaN)};
            tc.verifyComparison(a, b, true);
            b{3} = 1;
            tc.verifyComparison(a, b, false);
        end

        function sequenceOrderAndLengthAreSignificant(tc)
            tc.verifyComparison({1, 2}, {2, 1}, false);
            tc.verifyComparison({1, 2}, {1, 2, 3}, false);
            tc.verifyComparison({"a", "b"}, {"b", "a"}, false);
            tc.verifyComparison({true, false}, {true, false, true}, false);
        end

        function numericArraysDifferFromCellSequences(tc)
            tc.verifyComparison({1, 2}, [1, 2], false);
            tc.verifyComparison({1; 2}, [1; 2], false);
            tc.verifyComparison({1, 2; 3, 4}, [1, 2; 3, 4], false);
            tc.verifyComparison({{1, 2}, {3, 4}}, [1, 2; 3, 4], false);
        end

        function logicalArraysDifferFromCellSequences(tc)
            tc.verifyComparison({true, false}, [true, false], false);
            tc.verifyComparison({true; false}, [true; false], false);
            tc.verifyComparison({true, false; false, true}, ...
                [true, false; false, true], false);
            tc.verifyComparison({true, false}, [false, true], false);
            tc.verifyComparison({true, false}, [1, 0], false);
        end

        function stringArraysDifferFromCellSequences(tc)
            tc.verifyComparison({'a', "b"}, ["a", "b"], false);
            tc.verifyComparison({'a'; "b"}, ["a"; "b"], false);
            tc.verifyComparison({'a', "b"; "c", 'd'}, ["a", "b"; "c", "d"], false);
            tc.verifyComparison({'a', "b"}, ["a", "c"], false);
        end

        function datetimeArraysDifferFromCellSequences(tc)
            dates = [datetime(2026,1,1), datetime(2026,1,2)];
            tc.verifyComparison({dates(1), dates(2)}, dates, false);
            tc.verifyComparison({dates(1), dates(2)}, fliplr(dates), false);
            tc.verifyComparison({dates(1), dates(2)}, dates.', false);
        end

        function recordArraysMatchSameShapedCellsOfMappings(tc)
            %RECORDARRAYSMATCHSAMESHAPEDCELLSOFMAPPINGS Compare records at matching positions.
            records = struct('id', {1, 2}, 'name', {"first", "second"});
            a = ana.type.dict("name", 'first', "id", 1);
            b = ana.type.dict("name", 'second', "id", 2);
            tc.verifyComparison(records, {a, b}, true);
            tc.verifyComparison(records, {records(1), records(2)}, true);
            tc.verifyComparison(records, {records(1), b}, true);
            tc.verifyComparison(reshape(records, [], 1), {a; b}, true);
            tc.verifyComparison(records, {a; b}, false);
            tc.verifyComparison({records(1), records(2)}, {a, b}, true);
            tc.verifyComparison({records(1), records(2)}, {b, a}, false);
            b.id = 3;
            tc.verifyComparison({records(1), records(2)}, {a, b}, false);
        end

        function structArraysCompareRecordContentsRecursively(tc)
            a = struct('id', {1, 2}, 'details', ...
                {struct('name', 'a'), struct('name', 'b')});
            b = struct('details', ...
                {ana.type.dict("name", "a"), ana.type.dict("name", "b")}, ...
                'id', {1, 2});
            tc.verifyComparison(a, b, true);
            b(2).id = 3;
            tc.verifyComparison(a, b, false);
        end

        function vectorOrientationIsSignificant(tc)
            tc.verifyComparison([1, 2], [1; 2], false);
            tc.verifyComparison([true, false], [true; false], false);
            tc.verifyComparison(["a", "b"], ["a"; "b"], false);
            tc.verifyComparison({"a", "b"}, {"a"; "b"}, false);
            tc.verifyComparison({"a", "b"}, ["a"; "b"], false);
            tc.verifyComparison({true, false}, [true; false], false);
        end

        function numericArrayDimensionsAreSignificant(tc)
            a = reshape(1:8, [2, 2, 2]);
            tc.verifyComparison(a, a, true);
            tc.verifyComparison(a, reshape(a, [2, 4]), false);
            tc.verifyComparison(a, reshape(a, [1, 8]), false);
            rotation = [0, -1, 0; 1, 0, 0; 0, 0, 1];
            tc.verifyComparison(rotation, rotation.', false);
            tc.verifyComparison(rotation, reshape(rotation, 1, []), false);
        end

        function cellArrayDimensionsAreSignificant(tc)
            a = {"a", "b"; "c", "d"};
            tc.verifyComparison(a, a, true);
            tc.verifyComparison(a, reshape(a, 1, []), false);
            tc.verifyComparison(a, reshape(["a", "c", "b", "d"], 1, []), false);
        end

        function comparesNestedSequencesRecursively(tc)
            a = {{'a', "b"}, {true, false}};
            b = {{"a", 'b'}, {true, false}};
            tc.verifyComparison(a, b, true);
            b{2} = {false, true};
            tc.verifyComparison(a, b, false);
            b{2} = [true, false];
            tc.verifyComparison(a, b, false);
        end

        function singletonSequencesRetainTheirNesting(tc)
            tc.verifyComparison(1, {1}, false);
            tc.verifyComparison(1, {{1}}, false);
            tc.verifyComparison({1}, {{1}}, false);
            tc.verifyComparison(true, {true}, false);
            tc.verifyComparison("a", {"a"}, false);
            tc.verifyComparison('a', {'a'}, false);
            tc.verifyComparison(struct('x', 1), {ana.type.dict("x", 1)}, false);
            tc.verifyComparison({struct('x', 1)}, {ana.type.dict("x", 1)}, true);
        end

        %% Null and empty values
        function nullIsDistinctFromEmptySequencesAndMappings(tc)
            tc.verifyComparison([], [], true);
            tc.verifyComparison([], {}, false);
            tc.verifyComparison([], zeros(1,0), false);
            tc.verifyComparison([], strings(0,1), false);
            tc.verifyComparison([], struct(), false);
            tc.verifyComparison([], ana.type.dict(), false);
            tc.verifyComparison([], "", false);
            tc.verifyComparison({}, struct(), false);
            tc.verifyComparison({}, "", false);
        end

        function emptyCellsDifferFromNonCellArrays(tc)
            tc.verifyComparison({}, zeros(1,0), false);
            tc.verifyComparison(cell(0,1), zeros(0,1), false);
            tc.verifyComparison({}, strings(0,1), false);
            tc.verifyComparison(cell(0,1), strings(0,1), false);
            tc.verifyComparison(cell(1,0), false(1,0), false);
            tc.verifyComparison(cell(0,1), struct('x', cell(0,1)), false);
        end

        function emptyArrayDimensionsAreSignificant(tc)
            tc.verifyComparison({}, {}, true);
            tc.verifyComparison(cell(0,1), cell(0,1), true);
            tc.verifyComparison({}, cell(0,1), false);
            tc.verifyComparison(cell(1,0), cell(0,1), false);
            tc.verifyComparison(zeros(1,0), zeros(0,1), false);
            tc.verifyComparison(strings(1,0), strings(0,1), false);
            tc.verifyComparison(false(1,0), false(0,1), false);
        end

        %% Equality laws
        function equalityIsReflexiveSymmetricAndTransitive(tc)
            % Test the equality laws across mixed representations,
            % including singleton and empty sequences.
            records = struct('x', {1, 2});
            values = {1, 0, true, false, NaN, single(1), ...
                'A', "A", 65, '', "", ...
                [1, 0], [1; 0], {1, 0}, {1; 0}, ...
                [true, false], [true; false], {true, false}, {true; false}, ...
                ["a", "b"], ["a"; "b"], {'a', "b"}, {'a'; "b"}, ...
                struct('x', 1), ana.type.dict("x", 1), ...
                records, {records(1), records(2)}, ...
                {ana.type.dict("x", 1), ana.type.dict("x", 2)}, ...
                {1}, {{1}}, {true}, {"A"}, [], {}, cell(0,1), ...
                zeros(1,0), zeros(0,1), strings(0,1), false(0,1), ...
                struct(), ana.type.dict()};

            n = numel(values);
            equal = false(n,n);
            for i = 1:n
                for j = 1:n
                    equal(i,j) = ana.type.isequal(values{i}, values{j});
                end
            end

            for i = 1:n
                tc.verifyTrue(equal(i,i), ...
                    sprintf('Reflexivity failed for value %d.', i));
                for j = i+1:n
                    tc.verifyEqual(equal(i,j), equal(j,i), ...
                        sprintf('Symmetry failed for values %d and %d.', i, j));
                end
                for j = find(equal(i,:))
                    for k = find(equal(j,:))
                        tc.verifyTrue(equal(i,k), ...
                            sprintf('Transitivity failed for values %d, %d and %d.', i, j, k));
                    end
                end
            end
        end
    end

    methods (Access=private)
        function verifyComparison(tc, a, b, expected)
            %VERIFYCOMPARISON Verify the result in both argument orders.
            tc.verifyEqual(ana.type.isequal(a,b), expected, 'Forward comparison.');
            tc.verifyEqual(ana.type.isequal(b,a), expected, 'Reverse comparison.');
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
