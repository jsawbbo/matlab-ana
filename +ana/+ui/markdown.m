function html = markdown(text, options)
    %ana.ui.markdown    Render Markdown as HTML for a uihtml component.
    %
    %   html = ana.ui.markdown(text) returns a scalar string containing
    %   an HTML document with simple default styling. Use trusted input
    %   because CommonMark passes embedded HTML through to the document.
    %
    %   CSS=true uses the default stylesheet. CSS=false omits styling.
    %   Supply a filename, HTTP(S) URL, string array or cell array of
    %   text scalars to replace the default. Stylesheets are read at
    %   call time and embedded in the supplied order. Relative references
    %   inside CSS are not rebased to the original file or URL.
    %
    % Examples:
    %   h.HTMLSource = ana.ui.markdown("Hello **world**!");
    %   h.HTMLSource = ana.ui.markdown(text,CSS=["base.css","theme.css"]);
    %
    % See also: uihtml, ana.external, webread

    arguments
        text (1,1) string
        options.CSS = true
    end

    persistent parser renderer
    if isempty(parser)
        ana.external("commonmark");
        parser = org.commonmark.parser.Parser.builder().build();
        renderer = org.commonmark.renderer.html.HtmlRenderer.builder().build();
    end

    body = string(renderer.render(parser.parse(char(text))));
    html = "<html><head>" + stylesheets(options.CSS) + ...
        "</head><body>" + body + "</body></html>";
end

function head = stylesheets(css)
    %stylesheets    Return one style element per sheet in cascade order.
    head = "";
    if islogical(css) && isscalar(css)
        if css
            head = join([
                "<style>"
                "body { font-family: sans-serif; font-size: 14px; line-height: 1.5; color: #333; padding: 12px; }"
                "h1 { font-size: 1.5em; }"
                "h2 { font-size: 1.2em; }"
                "code { background: #f0f0f0; padding: 2px 4px; border-radius: 3px; }"
                "</style>"
            ], newline);
        end
        return
    end

    if iscell(css)
        for k = 1:numel(css)
            mustBeTextScalar(css{k});
        end
    else
        mustBeText(css);
    end
    sources = string(css);
    for k = 1:numel(sources)
        source = sources(k);
        if startsWith(source, ["http://","https://"], IgnoreCase=true)
            content = webread(source, weboptions(ContentType="text"));
        else
            content = fileread(source, Encoding="UTF-8");
        end
        head = head + "<style>" + string(content) + "</style>";
    end
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
