classdef testindentation < matlab.unittest.TestCase
    methods (Test)
        function dumpUsesRequestedBlockIndentation(testCase)
            data = struct('outer', struct('inner', "value"));

            defaultLines = splitlines(ana.file.yaml.dump(data));
            customLines = splitlines(ana.file.yaml.dump(data, Indentation=7));

            testCase.verifyEqual(defaultLines(2), pad("",ana.default.Indentation) + "inner: value");
            testCase.verifyEqual(customLines(2), "       inner: value");
        end

        function saveWritesRequestedIndentation(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'indented.yml');
            data = struct('outer', struct('inner', "value"));

            ana.file.yaml.save(filename, data, Indentation=6);

            writtenLines = splitlines(string(fileread(filename)));
            testCase.verifyEqual(writtenLines(2), "      inner: value");
            testCase.verifyEqual(ana.file.yaml.load(filename), data);
        end

        function dumpRejectsUnsupportedIndentation(testCase)
            testCase.verifyError(@() ana.file.yaml.dump(struct(), Indentation=1), ...
                'MATLAB:validators:mustBeMember');
            testCase.verifyError(@() ana.file.yaml.dump(struct(), Indentation=10), ...
                'MATLAB:validators:mustBeMember');
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
