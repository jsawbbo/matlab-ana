function html = markdown(text, options)
    %ana.ui.markdown    Render Markdown as HTML for a uihtml component.
    %
    %   html = ana.ui.markdown(text) returns a scalar string containing
    %   an HTML document with simple default styling. Use trusted input
    %   because CommonMark passes embedded HTML through to the document.
    %
    %   Target=h makes the default stylesheet follow the theme of the
    %   figure containing the uihtml component h. Assign the result to
    %   h.HTMLSource. Theme changes reload the document without parsing
    %   the Markdown again. Without Target, the browser chooses the
    %   light or dark color scheme.
    %
    %   CSS=true uses the default stylesheet. CSS=false omits styling.
    %   Supply a filename, HTTP(S) URL, string array or cell array of
    %   text scalars to replace the default. Stylesheets are read at
    %   call time and embedded in the supplied order. Relative references
    %   inside CSS are not rebased to the original file or URL.
    %
    % Examples:
    %   h.HTMLSource = ana.ui.markdown("Hello **world**!",Target=h);
    %   h.HTMLSource = ana.ui.markdown(text,CSS=["base.css","theme.css"]);
    %
    % See also: uihtml, ana.external, webread

    arguments
        text (1,1) string
        options.CSS = true
        options.Target matlab.ui.control.HTML {mustBeScalarOrEmpty} = matlab.ui.control.HTML.empty
    end

    persistent parser renderer
    if isempty(parser)
        ana.external("commonmark");
        parser = org.commonmark.parser.Parser.builder().build();
        renderer = org.commonmark.renderer.html.HtmlRenderer.builder().build();
    end

    body = string(renderer.render(parser.parse(char(text))));
    html = "<head>" + stylesheets(options.CSS) + ...
        "</head><body>" + body + "</body></html>";
    h = options.Target;
    if ~isempty(h) && isequal(options.CSS,true)
        fig = ancestor(h,'figure');
        html = themedRoot(fig) + html;
        % The component owns the listener. Replacing it releases the
        % previous subscription and leaves the figure callback intact.
        ref = matlab.lang.WeakReference(h);
        setappdata(h,'anaMarkdownThemeListener', ...
            listener(fig,'ThemeChanged',@(src,~) updateTheme(src,ref)));
    else
        html = "<html>" + html;
    end
end

function root = themedRoot(fig)
    %themedRoot    Set the document color scheme from the figure theme.
    root = "<html class=""ana-markdown"" style=""color-scheme: " + ...
        string(fig.Theme.BaseColorStyle) + """>";
end

function updateTheme(fig,ref)
    %updateTheme    Retheme only a document still bound to this figure.
    h = ref.Handle;
    if isempty(h) || ~isvalid(h) || ~isequal(ancestor(h,'figure'),fig)
        return
    end
    html = string(h.HTMLSource);
    if startsWith(html,'<html class="ana-markdown" ')
        h.HTMLSource = themedRoot(fig) + extractAfter(html,">");
    end
end

function head = stylesheets(css)
    %stylesheets    Return one style element per sheet in cascade order.
    head = "";
    if islogical(css) && isscalar(css)
        if css
            head = join([
                "<style>"
                "html { color-scheme: light dark; }"
                "body { font-family: sans-serif; font-size: 14px; line-height: 1.5; padding: 12px; }"
                "body { color: light-dark(#333, #eee); background: light-dark(#fff, #202020); }"
                "h1 { font-size: 1.5em; }"
                "h2 { font-size: 1.2em; }"
                "code { background: light-dark(#f0f0f0, #383838); padding: 2px 4px; border-radius: 3px; }"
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
