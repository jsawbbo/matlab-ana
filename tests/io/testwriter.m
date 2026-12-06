classdef testwriter < matlab.unittest.TestCase
    methods (Test)
        function buffersFormattedTextAndSupportsChaining(testCase)
            w = ana.io.writer();
            testCase.verifyEqual(string(w), "");

            returned = w.put("count = ").putln('%d', 3).putln();

            testCase.verifyTrue(returned == w);
            testCase.verifyEqual(string(w), "count = 3" + newline + newline);
        end

        function indentsNewLinesWithoutPaddingEmptyLines(testCase)
            w = ana.io.writer(Indentation=2);
            w.indent(+1).put("outer");
            w.indent(+1).putln(" tail");
            w.putln("inner\n\nnext");
            w.indent(-5).putln("root");

            expected = "  outer tail" + newline + "    inner" + newline + ...
                newline + "    next" + newline + "root" + newline;
            testCase.verifyEqual(string(w), expected);
            testCase.verifyEqual(w.Level, 0);
        end

        function validatesConstructorIndentation(testCase)
            w = ana.io.writer(Indentation=8);
            testCase.verifyEqual(w.Indentation, 8);
            testCase.verifyError(@() ana.io.writer(Indentation=1), ...
                'MATLAB:validators:mustBeMember');
            testCase.verifyError(@() ana.io.writer(Indentation=9), ...
                'MATLAB:validators:mustBeMember');
        end

        function overwritesAndAppendsFileUsingLf(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'writer.txt');

            w = ana.io.writer(File=filename);
            w.putln("old contents that must be truncated");
            delete(w);

            w = ana.io.writer(File=filename);
            w.putln("first");
            fileID = w.FileID;
            delete(w);
            testCase.verifyFalse(ismember(fileID, openedFiles()));

            w = ana.io.writer(File=filename, Append=true, Indentation=2);
            w.indent(+1).putln("second");
            testCase.verifyEqual(string(w), "");
            delete(w);

            fid = fopen(filename, 'rb');
            testCase.assertGreaterThanOrEqual(fid, 0);
            closeFile = onCleanup(@() fclose(fid));
            bytes = fread(fid, Inf, '*uint8');
            expected = uint8(['first' newline '  second' newline]);
            testCase.verifyEqual(bytes, expected(:));
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
