classdef testsearchpath < matlab.unittest.TestCase
    %TESTSEARCHPATH Test ordered lookup and indexing of search locations.

    methods (Test)
        function individualLocations(testCase)
            % Convert locations to paths without losing storage categories.
            p = ana.fs.path("gamma", Category=ana.fs.category.external);
            sp = ana.fs.searchpath('alpha', "beta", p);
            testCase.verifyLocations(sp, ["alpha", "beta", "gamma"]);
            testCase.verifyEqual(sp(3).Category, p.Category);
        end

        function cellLocations(testCase)
            % Row and column inputs contribute entries in the same order.
            entries = {'alpha', ana.fs.path("beta")};
            for values = {entries, entries.'}
                sp = ana.fs.searchpath(values{1});
                testCase.verifyLocations(sp, ["alpha", "beta"]);
            end
            sp = ana.fs.searchpath("first", entries, {}, entries.', "last");
            testCase.verifyLocations(sp, ...
                ["first", "alpha", "beta", "alpha", "beta", "last"]);
        end

        function emptySearchPath(testCase)
            % Every empty constructor returns a row ready for appending.
            for value = {ana.fs.searchpath(), ana.fs.searchpath.empty(), ...
                    ana.fs.searchpath({})}
                sp = value{1};
                testCase.verifyLocations(sp, strings(1, 0));
                testCase.verifyEqual(sp.find("trial.dat"), []);
            end
            sp = ana.fs.searchpath();
            sp(end+1) = "first";
            testCase.verifyPath(sp(1), "first");
        end

        function selections(testCase)
            % The number of selected entries determines the result type.
            sp = ana.fs.searchpath("a", "b", "c");
            testCase.verifyPath(sp(end), "c");
            testCase.verifyPath(sp([false true false]), "b");
            testCase.verifyLocations(sp(1:2), ["a", "b"]);
            testCase.verifyLocations(sp([3 1]), ["c", "a"]);
            testCase.verifyLocations(sp([true; false; true]), ["a", "c"]);
            testCase.verifyLocations(sp(:), ["a", "b", "c"]);
            testCase.verifyLocations(sp([]), strings(1, 0));
            testCase.verifyLocations(sp(false(1, 3)), strings(1, 0));
        end

        function editing(testCase)
            % Replace, append and delete without changing the original.
            original = ana.fs.searchpath("alpha", "beta");
            sp = original;
            sp(1) = 'first';
            sp(end+1) = ana.fs.path("last");
            testCase.verifyLocations(sp, ["first", "beta", "last"]);
            sp(2) = [];
            testCase.verifyLocations(sp, ["first", "last"]);
            sp(:) = [];
            testCase.verifyLocations(sp, strings(1, 0));
            testCase.verifyLocations(original, ["alpha", "beta"]);
        end

        function assignSearchPath(testCase)
            % Write selections back in subscript order.
            sp = ana.fs.searchpath("a", "b", "c");
            sp(1:2) = ana.fs.searchpath("x", "y");
            sp([3 1]) = sp(1:2);
            testCase.verifyLocations(sp, ["y", "y", "x"]);
            sp([false true true]) = ana.fs.searchpath("b", "c");
            testCase.verifyLocations(sp, ["y", "b", "c"]);
        end

        function chainedIndexing(testCase)
            % Read components and write a modified path back to its location.
            original = ana.fs.searchpath("data/old", "archive");
            sp = original;
            testCase.verifyEqual(sp(1).Parts(2), "old");
            sp(1).Category = ana.fs.category.network;
            testCase.verifyEqual(sp(1).Category, ana.fs.category.network);
            testCase.verifyEqual(original(1).Category, ana.fs.category.local);
            testCase.verifyPath(sp(1), "data/old");
            testCase.verifyPath(sp([2 1]).Paths{1}, "archive");
        end

        function unsupportedOperations(testCase)
            % MATLAB rejects braces and external changes to the backing list.
            sp = ana.fs.searchpath("a");
            testCase.verifyRejected(@() sp{1});
            testCase.verifyRejected(@() assignBrace(sp));
            testCase.verifyRejected(@() overwritePaths(sp));
            testCase.verifyError(@() cat(2, sp, sp), ...
                'ANA:Concept:UnsupportedOperation');
        end

        function invalidAssignments(testCase)
            % Invalid entries and holes must never reach the stored list.
            sp = ana.fs.searchpath("a", "b");
            for value = {42, struct(), "", string(missing), ["x" "y"], ana.fs.path()}
                testCase.verifyError(@() assignAt(sp, 1, value{1}), ...
                    'ANA:SearchPath:InvalidLocation');
            end
            testCase.verifyError(@() assignAt(sp, 4, "gap"), 'ANA:SearchPath:Gap');
            testCase.verifyError(@() assignAt(sp, [3 5], ana.fs.searchpath("x","y")), ...
                'ANA:SearchPath:Gap');
            testCase.verifyError(@() assignAt(sp, 1, ana.fs.searchpath()), ...
                'ANA:SearchPath:EmptyAssignment');
            testCase.verifyError(@() assignMatrix(sp), 'ANA:SearchPath:InvalidIndex');
            testCase.verifyRejected(@() assignAt(sp, 1, ana.fs.searchpath("x","y")));
        end

        function filesAndDirectories(testCase)
            % Continue past the first location for both files and directories.
            [first, second] = testCase.locations();
            sp = ana.fs.searchpath(first, second);
            testCase.verifyPath(sp.find("trial.dat"), fullfile(second, 'trial.dat'));
            testCase.verifyPath(sp.find("images"), fullfile(second, 'images'));
            testCase.verifyEqual(sp.find("missing.dat"), []);
        end

        function searchOrder(testCase)
            % Reversing the locations changes which duplicate file is found.
            [first, second] = testCase.locations();
            testCase.createFile(fullfile(first, 'trial.dat'));
            sp = ana.fs.searchpath(first, second);
            testCase.verifyPath(sp.find("trial.dat"), fullfile(first, 'trial.dat'));
            sp = sp([2 1]);
            testCase.verifyPath(sp.find("trial.dat"), fullfile(second, 'trial.dat'));
        end

        function cellQueries(testCase)
            % Preserve each query's position, including individual misses.
            [first, second] = testCase.locations();
            testCase.createFile(fullfile(first, 'notes.txt'));
            sp = ana.fs.searchpath(first, second);
            queries = {"trial.dat", "missing", "images"; ...
                       "notes.txt", "images", "absent.dat"};
            result = sp.find(queries);
            testCase.assertClass(result, 'cell');
            testCase.assertSize(result, size(queries));
            testCase.verifyPath(result{1,1}, fullfile(second, 'trial.dat'));
            testCase.verifyEqual(result{1,2}, []);
            testCase.verifyPath(result{1,3}, fullfile(second, 'images'));
            testCase.verifyPath(result{2,1}, fullfile(first, 'notes.txt'));
            testCase.verifyPath(result{2,2}, fullfile(second, 'images'));
            testCase.verifyEqual(result{2,3}, []);
            testCase.verifyEqual(sp.find(cell(0, 3)), cell(0, 3));
        end
    end

    methods (Access = private)
        function verifyLocations(testCase, sp, expected)
            % Check the selection type, row shape and ordered path values.
            testCase.assertClass(sp, 'ana.fs.searchpath');
            testCase.assertEqual(size(sp), [1 numel(expected)]);
            testCase.assertSize(sp.Paths, [1 numel(expected)]);
            for k = 1:numel(expected)
                testCase.verifyPath(sp(k), expected(k));
            end
        end

        function verifyRejected(testCase, operation)
            % Check MATLAB-enforced restrictions without relying on error IDs.
            try
                operation();
            catch
                return
            end
            testCase.verifyFail("Expected MATLAB to reject this operation.");
        end

        function [first, second] = locations(testCase)
            % Create sibling search locations with matches only in the second.
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            first = fullfile(fixture.Folder, 'first');
            second = fullfile(fixture.Folder, 'second');
            mkdir(first);
            mkdir(second);
            mkdir(second, 'images');
            testCase.createFile(fullfile(second, 'trial.dat'));
        end

        function createFile(testCase, name)
            % Create an empty file inside the temporary fixture.
            fid = fopen(name, 'w');
            testCase.assertGreaterThan(fid, 0);
            fclose(fid);
        end

        function verifyPath(testCase, actual, expected)
            % Compare canonical path text independently of host separators.
            testCase.assertClass(actual, 'ana.fs.path');
            testCase.verifyEqual(string(actual), string(ana.fs.path(expected)));
        end
    end
end

function sp = assignAt(sp, index, value)
    % Exercise assignment with a supplied index and value.
    sp(index) = value;
end

function sp = assignMatrix(sp)
    % Attempt to grow a second row.
    sp(2, 1) = "invalid";
end

function sp = assignBrace(sp)
    % Attempt to use the former brace assignment interface.
    sp{1} = "invalid";
end

function sp = overwritePaths(sp)
    % Attempt to bypass the protected setter.
    sp.Paths = {};
end

% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
