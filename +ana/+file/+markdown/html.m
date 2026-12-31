function result = html(markdown)
    %ana.file.markdown.html    Render Markdown as an HTML fragment.
    %
    %   Returns a scalar string without document tags or stylesheets.
    %   Embedded HTML passes through without sanitization.
    %
    % See also: ana.file.markdown.text, ana.ui.markdown

    arguments
        markdown (1,1) string
    end

    persistent renderer
    document = parseMarkdown(markdown);
    if isempty(renderer)
        renderer = org.commonmark.renderer.html.HtmlRenderer.builder().build();
    end
    result = string(renderer.render(document));
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
