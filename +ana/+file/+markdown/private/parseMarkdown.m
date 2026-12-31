function document = parseMarkdown(markdown)
    %parseMarkdown    Parse scalar Markdown text into a CommonMark document.
    %   Load the bundled JAR before either renderer is constructed and
    %   share the parser across both output formats.

    persistent parser
    if isempty(parser)
        ana.external("commonmark");
        parser = org.commonmark.parser.Parser.builder().build();
    end
    document = parser.parse(char(markdown));
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
