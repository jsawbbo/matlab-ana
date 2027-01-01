function result = text(markdown,options)
    %ana.file.markdown.text    Render Markdown as plain text.
    %   Returns a scalar string preserving Unicode characters. CommonMark
    %   separates paragraphs with a blank line and retains link destinations.
    %
    %   Wordwrap=N wraps each rendered line at spaces or tabs to fit N
    %   characters (default 80). Existing line breaks are preserved.
    %   Words longer than N remain intact. Use Wordwrap=0 to disable
    %   wrapping, for example when preserving code layout.
    %
    % See also: ana.file.markdown.html, ana.ui.markdown

    arguments
        markdown (1,1) string
        options.Wordwrap (1,1) double {mustBeInteger,mustBeNonnegative} = 80
    end

    persistent renderer
    document = parseMarkdown(markdown);
    if isempty(renderer)
        builder = org.commonmark.renderer.text.TextContentRenderer.builder();
        mode = org.commonmark.renderer.text.LineBreakRendering.SEPARATE_BLOCKS;
        renderer = builder.lineBreakRendering(mode).build();
    end
    result = string(renderer.render(document));
    width = options.Wordwrap;
    if width > 0 && strlength(result) > width
        lines = splitlines(result);
        for k = find(strlength(lines) > width).'
            lines(k) = wrapLine(char(lines(k)),width);
        end
        result = join(lines,newline);
    end
end

function line = wrapLine(line,width)
    %wrapLine   Replace only the whitespace at each wrap point.
    %   MATLAB textwrap splits long words, including link destinations.
    [first,last] = regexp(line,'[^ \t]+');
    keep = true(size(line));
    start = 1;
    for k = 2:numel(first)
        if last(k) - start + 1 > width
            line(last(k-1)+1) = newline;
            keep(last(k-1)+2:first(k)-1) = false;
            start = first(k);
        end
    end
    line = line(keep);
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
