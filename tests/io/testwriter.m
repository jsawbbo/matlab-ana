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

            w = ana.io.writer(filename);
            w.putln("old contents that must be truncated");
            delete(w);

            before = openedFiles();
            w = ana.io.writer(filename);
            w.putln("first");
            fileID = setdiff(openedFiles(), before);
            delete(w);
            testCase.verifyFalse(ismember(fileID, openedFiles()));

            w = ana.io.writer(filename, "a", Indentation=2);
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
        function delegatesFormattedText(testCase)
            received = strings(1,0);
            w = ana.io.writer(@receive, Indentation=2, Tag="test");
            w.indent(+1).putln("value = %d%%", 3);
            testCase.verifyEqual(received, "  value = 3%" + newline);
            testCase.verifyEqual(string(w), "");
            testCase.verifyEqual(w.Tag, "test");
            function receive(text)
                received(end+1) = text;
            end
        end

        function nestedSuspensionDeliversOnce(testCase)
            received = strings(1,0);
            w = ana.io.writer(@receive);
            w.suspend();
            w.put("a");
            w.suspend();
            w.put("b");
            w.resume();
            testCase.verifyEmpty(received);
            testCase.verifyEqual(string(w), "ab");
            w.put("c");
            w.resume();
            testCase.verifyEqual(received, "abc");
            testCase.verifyEqual(string(w), "");
            testCase.verifyError(@() w.resume(), 'ANA:IOWriter:InvalidNesting');
            function receive(text)
                received(end+1) = text;
            end
        end

        function cleanupResumesDelivery(testCase)
            received = strings(1,0);
            w = ana.io.writer(@receive);
            guard = w.suspend();
            w.put("pending");
            testCase.verifyEmpty(received);
            clear guard
            testCase.verifyEqual(received, "pending");
            function receive(text)
                received(end+1) = text;
            end
        end

        function ensuresNewlineAndRetainsMemoryContents(testCase)
            w = ana.io.writer([]);
            w.ensureln().put("a").ensureln().ensureln();
            w.suspend();
            w.put("b");
            w.resume();
            testCase.verifyEqual(string(w), "a" + newline + "b");
        end

        function leavesExternalFileOpen(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'external.txt');
            fid = fopen(filename, 'w');
            testCase.assertGreaterThanOrEqual(fid, 0);
            cleanup = onCleanup(@() fclose(fid));
            w = ana.io.writer(fid);
            w.suspend();
            w.put("text");
            testCase.verifyEqual(ftell(fid), 0);
            w.resume();
            testCase.verifyEqual(ftell(fid), 4);
            delete(w);
            testCase.verifyTrue(ismember(fid, openedFiles()));
            clear cleanup
            testCase.verifyEqual(string(fileread(filename)), "text");
        end

        function acceptsPathDestination(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'path.txt');
            w = ana.io.writer(ana.fs.path(filename));
            w.put("text");
            delete(w);
            testCase.verifyEqual(string(fileread(filename)), "text");
        end

        function writesToStdout(testCase)
            w = ana.io.writer("stdout");
            testCase.verifyEqual(string(evalc('w.put("hello");')), "hello");
            delete(w);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
