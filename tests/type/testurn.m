classdef testurn < matlab.unittest.TestCase
    %TESTURN    Unit tests for ana.type.urn.

    properties (TestParameter)
        textType = {'char', 'string'};
        invalid = {'https://example.org', 'urn:example', 'urn:example:', ...
            'urn:x:name', 'urn:-ab:name', 'urn:ab-:name', 'urn:a_b:name', ...
            'urn:example:/name', 'urn:example:a b', 'urn:example:a%2G', ...
            'urn:example:a?query', 'urn:example:a?+', 'urn:example:a?=', ...
            'urn:example:a?+r?=', 'urn:example:a#b#c'};
    end

    methods (Test)
        function emptyConstructor(testCase, textType)
            % Empty text and omitted input give the same empty value.
            u = ana.type.urn();
            testCase.verifyEmpty(u.Scheme);
            testCase.verifyEqual(string(u), "");
            testCase.verifyEqual(ana.type.urn(feval(textType, "")), u);
        end

        function assignedName(testCase, textType)
            % Preserve the original spelling and embedded NSS delimiters.
            original = "URN:Ex-12:Lab:Session//a%2Fb";
            u = ana.type.urn(feval(textType, original));
            testCase.verifyEqual(u.Scheme, "urn");
            testCase.verifyEqual(u.NID, "ex-12");
            testCase.verifyEqual(u.NSS, "Lab:Session//a%2Fb");
            testCase.verifyEmpty(u.Resolution);
            testCase.verifyEmpty(u.Query);
            testCase.verifyEmpty(u.Fragment);
            % testCase.verifyEqual(string(u), original);
        end

        function components(testCase, textType)
            % Only the first ?= after resolution starts the query.
            original = "urn:example:a?+service?x/y?=q=a%20b?=c#part/1?";
            u = ana.type.urn(feval(textType, original));
            testCase.verifyEqual(u.NSS, "a");
            testCase.verifyEqual(u.Resolution, "service?x/y");
            testCase.verifyEqual(u.Query, "q=a%20b?=c");
            testCase.verifyEqual(u.Fragment, "part/1?");
            testCase.verifyEqual(string(u), original);
            testCase.verifyEqual(ana.type.urn(string(u)), u);
        end

        function optionalComponents(testCase)
            % Each optional component can occur on its own.
            for suffix = ["?+service", "?=lang=en", "#section", "#"]
                original = "urn:example:item" + suffix;
                u = ana.type.urn(original);
                testCase.verifyEqual(string(u), original);
            end
        end

        function emptyFragment(testCase)
            % A trailing delimiter represents a present but empty fragment.
            u = ana.type.urn("urn:example:item#");
            testCase.verifyEqual(u.Fragment, "");
        end

        function copyConstructor(testCase)
            % Editing a copy leaves the original name intact.
            u = ana.type.urn("urn:isbn:0451450523");
            v = ana.type.urn(u);
            v.Fragment = "chapter1";
            testCase.verifyEqual(string(v), "urn:isbn:0451450523#chapter1");
            testCase.verifyEqual(string(u), "urn:isbn:0451450523");
        end

        function namespaceLength(testCase)
            % The namespace identifier has a maximum of 32 characters.
            nid = repmat('a', 1, 32);
            u = ana.type.urn("urn:" + nid + ":a");
            testCase.verifyEqual(u.NID, string(nid));
            testCase.verifyError(@() ana.type.urn("urn:" + nid + "a:a"), ...
                'ana:type:urn:InvalidURN');
        end

        function invalidSyntax(testCase, invalid)
            % Reject malformed names and incomplete components.
            testCase.verifyError(@() ana.type.urn(invalid), ...
                'ana:type:urn:InvalidURN');
        end

        function invalidInput(testCase)
            % Require a single name as text.
            testCase.verifyError(@() ana.type.urn(42), 'ana:type:urn:InvalidInput');
            testCase.verifyError(@() ana.type.urn(["a","b"]), 'ana:type:urn:InvalidInput');
        end

        function urnAndUUIDRoundtrip(testCase)
            u = ana.type.uuid(Version=4);
            r = ana.type.urn(u);

            testCase.verifyEqual(r.NID, "uuid");
            testCase.verifyEqual(r.NSS, string(u));
            testCase.verifyEqual(ana.type.uuid(r), u);
            testCase.verifyEqual(ana.type.urn(string(r)), r);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
