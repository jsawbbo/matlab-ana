classdef testrender < matlab.unittest.TestCase
    methods (Test)
        function htmlFragment(tc)
            % Return only the rendered fragment, including its final newline.
            tc.verifyEqual(ana.file.markdown.html('**ANA**'), ...
                "<p><strong>ANA</strong></p>" + newline);
        end

        function plainText(tc)
            % Preserve Unicode and paragraph boundaries without markup.
            md = "# Übersicht" + newline + newline + "**10 µm**";
            tc.verifyEqual(ana.file.markdown.text(md), "Übersicht" + newline + newline + "10 µm");
            tc.verifyEqual(ana.file.markdown.text("[ANA](https://example.org)"), ...
                """ANA"" (https://example.org)");
        end

        function paragraphSpacing(tc)
            % Separate paragraphs while keeping ordinary line breaks and tight lists.
            md = join(["First"; "continued"; ""; "Second"; ""; "- one"; "- two"],newline);
            tc.verifyEqual(ana.file.markdown.text(md), md);
        end

        function defaultWidth(tc)
            % Keep exactly 80 characters on the first line unless wrapping is disabled.
            first = string(repmat('a',1,78)) + " b";
            md = first + " c";
            tc.verifyEqual(ana.file.markdown.text(md), first + newline + "c");
            tc.verifyEqual(ana.file.markdown.text(md,Wordwrap=0), md);
        end

        function customWidth(tc)
            % Wrap rendered words independently on both sides of a blank line.
            md = "**one** two   three" + newline + newline + "longword four five";
            expected = join(["one two"; "three"; ""; "longword"; "four"; "five"],newline);
            tc.verifyEqual(ana.file.markdown.text(md,Wordwrap=7), expected);
        end

        function emptyDocument(tc)
            % Both renderers return an empty scalar string for empty input.
            tc.verifyEqual(ana.file.markdown.html(""), "");
            tc.verifyEqual(ana.file.markdown.text(""), "");
        end
    end
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
