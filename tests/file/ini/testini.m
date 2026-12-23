classdef testini < matlab.unittest.TestCase
    methods (Test)
        function emptyDocument(tc)
            tc.verifyEqual(ana.file.ini.parse(""), struct());
            tc.verifyEqual(ana.file.ini.dump(struct()), "");
        end

        function ordinaryValues(tc)
            data = ana.file.ini.parse(join(["[core]"; "number = 123"; ...
                "flag = false"; "empty ="; "bare"; "name = hello world"], newline));
            tc.verifyEqual(data.core, struct(number="123", flag="false", ...
                empty="", bare=true, name="hello world"));
        end

        function literalQuotesAndEscapes(tc)
            lines = {'[core]', 'quoted = " hello # ; world " # comment', ...
                'escaped = "a\"b\tc\\d"', 'path = C:\Users\George', ...
                'mixed = prefix" middle "suffix', 'empty = ""', ...
                'plain = hello \# world ; comment'};
            data = ana.file.ini.parse(join(string(lines), newline));
            tc.verifyEqual(data.core.quoted, string('" hello # ; world "'));
            tc.verifyEqual(data.core.escaped, string('"a\"b\tc\\d"'));
            tc.verifyEqual(data.core.path, string('C:\Users\George'));
            tc.verifyEqual(data.core.mixed, string('prefix" middle "suffix'));
            tc.verifyEqual(data.core.empty, string('""'));
            tc.verifyEqual(data.core.plain, string('hello \# world'));
            tc.verifyEqual(ana.file.ini.parse(ana.file.ini.dump(data)), data);
        end

        function repeatedSectionsAndKeys(tc)
            data = ana.file.ini.parse(join(["[core]"; "key = one"; ...
                "[other]"; "[core]"; "key"; "key ="], newline));
            tc.verifyEqual(data.core.key, {"one", true, ""});
            tc.verifyEqual(data.other, struct());
            tc.verifyEqual(ana.file.ini.parse(ana.file.ini.dump(data)), data);
        end

        function arbitraryNames(tc)
            header = 'remote "origin"';
            data = ana.file.ini.parse(join(string({['[' header ']'], ...
                'some-key = value', '[core]', 'name = test'}), newline));
            tc.verifyClass(data, 'ana.type.dict');
            section = data.(header);
            tc.verifyClass(section, 'ana.type.dict');
            tc.verifyEqual(section.('some-key'), "value");
            tc.verifyTrue(ana.type.isequal(ana.file.ini.parse(ana.file.ini.dump(data)), data));
        end

        function commentsAndContinuation(tc)
            lines = {'# comment', '; comment', 'top = value ; comment', ...
                '[core] # comment', 'name = "hello\', ' world"', 'key =   text   '};
            data = ana.file.ini.parse(join(string(lines), sprintf('\r\n')));
            tc.verifyEqual(data.top, "value");
            tc.verifyEqual(data.core.name, string('"hello world"'));
            tc.verifyEqual(data.core.key, "text");
        end

        function malformedInput(tc)
            tc.verifyError(@() ana.file.ini.parse("[core"), 'ANA:ini:InvalidSection');
            tc.verifyError(@() ana.file.ini.parse(string('key = "open')), 'ANA:ini:InvalidValue');
            tc.verifyError(@() ana.file.ini.parse(string('key = end\')), 'ANA:ini:InvalidValue');
        end

        function dumpRejectsAmbiguousValues(tc)
            tc.verifyError(@() ana.file.ini.dump(struct(key="a # b")), 'ANA:ini:InvalidValue');
            tc.verifyError(@() ana.file.ini.dump(struct(key=" leading")), 'ANA:ini:InvalidValue');
            tc.verifyError(@() ana.file.ini.dump(struct(key=string('"open'))), 'ANA:ini:InvalidValue');
            tc.verifyError(@() ana.file.ini.dump(struct(key=false)), 'ANA:ini:InvalidValue');
            tc.verifyError(@() ana.file.ini.dump(struct(key="a"+newline+"b")), 'ANA:ini:InvalidValue');
        end

        function utf8FileRoundTrip(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'settings.ini');
            data = struct(user=struct(name=string('"Jürgen"'), email="test@example.org"));
            ana.file.ini.save(filename, data);
            tc.verifyEqual(ana.file.ini.load(filename), data);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
