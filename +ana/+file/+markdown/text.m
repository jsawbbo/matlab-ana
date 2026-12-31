function result = text(markdown)
    %ana.file.markdown.text    Render Markdown as plain text.
    %   Returns a scalar string preserving Unicode characters. CommonMark
    %   removes emphasis markers and retains link destinations.
    %
    % See also: ana.file.markdown.html, ana.ui.markdown

    arguments
        markdown (1,1) string
    end

    persistent renderer
    document = parseMarkdown(markdown);
    if isempty(renderer)
        renderer = org.commonmark.renderer.text.TextContentRenderer.builder().build();
    end
    result = string(renderer.render(document));
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
