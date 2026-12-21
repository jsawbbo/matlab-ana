classdef testsearchpath < matlab.unittest.TestCase
    %TESTSEARCHPATH Test ordered lookup and indexing of search locations.

    methods (Test)
        function individualLocations(testCase)
            % Convert each location to a path in argument order.
            sp = ana.fs.searchpath('alpha', "beta", ana.fs.path("gamma"));
            testCase.verifyEqual(size(sp), [3 1]);
            testCase.verifyPath(sp{1}, "alpha");
            testCase.verifyPath(sp{2}, "beta");
            testCase.verifyPath(sp{3}, "gamma");
        end

        function cellLocations(testCase)
            % Accept both row and column cell arrays of locations.
            locations = {'alpha', ana.fs.path("beta")};
            for values = {locations, locations.'}
                sp = ana.fs.searchpath(values{1});
                testCase.verifyPath(sp{1}, "alpha");
                testCase.verifyPath(sp{2}, "beta");
            end
        end

        function emptySearchPath(testCase)
            % An empty list has no locations to search.
            for value = {ana.fs.searchpath(), ana.fs.searchpath.empty(), ...
                    ana.fs.searchpath({})}
                sp = value{1};
                testCase.verifyEqual(size(sp), [0 0]);
                testCase.verifyEqual(sp.find("trial.dat"), []);
            end
        end

        function braceAssignment(testCase)
            % Replace a location and append another without losing entries.
            sp = ana.fs.searchpath("alpha", "beta");
            sp{1} = 'first';
            sp{end+1} = "last";
            testCase.verifyPath(sp{1}, "first");
            testCase.verifyPath(sp{2}, "beta");
            testCase.verifyPath(sp{3}, "last");
        end

        % function parenthesesRejected(testCase)
        %     % Parentheses cannot read, replace or delete a location.
        %     sp = ana.fs.searchpath("alpha");
        %     testCase.verifyError(@() sp(1), 'ANA:runtime');
        %     testCase.verifyError(@() replaceLocation(sp), 'ANA:runtime');
        %     testCase.verifyError(@() deleteLocation(sp), 'ANA:runtime');
        % end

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
            sp = ana.fs.searchpath(second, first);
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

function replaceLocation(sp)
    % Exercise parentheses assignment inside verifyError.
    sp(1) = "replacement";
end

function deleteLocation(sp)
    % Exercise parentheses deletion inside verifyError.
    sp(1) = [];
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
