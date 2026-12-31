classdef testmarkdown < matlab.unittest.TestCase
    methods (Test)
        function defaultStyle(tc)
            % Render a complete document with the default stylesheet.
            text = "# Übersicht" + newline + newline + "**Hello**";
            html = ana.ui.markdown(text);
            tc.verifyClass(html, 'string');
            tc.verifySize(html, [1 1]);
            tc.verifyEqual(html, ana.ui.markdown(text,CSS=true));
            tc.verifyTrue(contains(html, "font-size: 14px"));
            tc.verifyTrue(contains(html, "<h1>Übersicht</h1>"));
            tc.verifyTrue(contains(html, "<strong>Hello</strong>"));
            tc.verifyTrue(endsWith(html, "</body></html>"));
        end

        function noStyle(tc)
            % Keep the document wrapper for empty, unstyled content.
            tc.verifyEqual(ana.ui.markdown("",CSS=false), ...
                "<html><head></head><body></body></html>");
        end

        function customStyles(tc)
            % Replace the default and preserve stylesheet order.
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            first = fullfile(string(folder.Folder), "base.css");
            second = fullfile(string(folder.Folder), "theme.css");
            writelines("body { color: red; }", first);
            writelines("body { color: blue; }", second);
            html = ana.ui.markdown("Text",CSS=[first second]);
            tc.verifyEqual(html, ana.ui.markdown("Text",CSS={char(first); second}));
            tc.verifyEqual(count(html, "<style>"), 2);
            tc.verifyTrue(contains(extractBefore(html, "color: blue"), "color: red"));
            tc.verifyFalse(contains(html, "font-size: 14px"));
            tc.verifyEqual(count(ana.ui.markdown("Text",CSS=first), "<style>"), 1);
        end
    end
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
