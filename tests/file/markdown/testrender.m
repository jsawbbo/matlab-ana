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
            tc.verifyEqual(ana.file.markdown.text(md), "Übersicht" + newline + "10 µm");
            tc.verifyEqual(ana.file.markdown.text("[ANA](https://example.org)"), ...
                """ANA"" (https://example.org)");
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
