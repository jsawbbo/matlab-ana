function data = parse(content)
    %ana.file.ini.parse     Parse generic INI text into a mapping.
    %
    % Section headers are keys, including any quoted Git subsection name.
    % Each mapping is a struct when its keys are valid MATLAB identifiers
    % and an ana.type.dict otherwise. Values are strings, with true for
    % bare keys and cell vectors for repeated keys.
    % Double quotes and escape sequences are retained literally. Unquoted
    % surrounding whitespace and comments are discarded; backslash-newline
    % continuations are joined. Repeated sections with the same spelling
    % are merged, so original ordering and formatting are not preserved.
    % Supports selected Git syntax extensions, not Git configuration semantics.

    arguments
        content (1, 1) string
    end

    lines = regexp(char(content), '\r\n|\n|\r', 'split');
    data = ana.type.dict();
    entries = ana.type.dict();
    section = "";
    lineNumber = 0;
    while lineNumber < numel(lines)
        lineNumber = lineNumber + 1;
        line = strip(lines{lineNumber}, 'left');
        if isempty(line) || any(line(1) == '#;')
            continue
        end

        if line(1) == '['
            [headerEnd, header] = regexp(line, ...
                '^\[((?:[^\]"\x00]|"(?:[^"\\\x00]|\\.)*")+)\]', 'end', 'tokens', 'once');
            if isempty(header) || isempty(strtrim(header{1}))
                error("ANA:ini:InvalidSection", "Invalid section on line %d.", lineNumber);
            end
            if ana.string.hastext(section)
                data.(section) = entries;
            else
                data = entries;
            end
            section = string(strtrim(header{1}));
            if isfield(data, section)
                entries = data.(section);
                if ~isa(entries, "ana.type.dict")
                    error("ANA:ini:InvalidSection", ...
                        "Section '%s' on line %d conflicts with a top-level key.", section, lineNumber);
                end
            else
                entries = ana.type.dict();
            end
            line = strip(line(headerEnd + 1:end), 'left');
            if isempty(line) || any(line(1) == '#;')
                continue
            end
        end

        [keyEnd, name] = regexp(line, '^([^=#;\[\]\x00]+)', 'end', 'tokens', 'once');
        if isempty(name)
            error("ANA:ini:InvalidKey", "Invalid key on line %d.", lineNumber);
        end
        key = strtrim(name{1});
        tail = line(keyEnd + 1:end);
        if isempty(tail) || any(tail(1) == '#;')
            value = true;
        elseif tail(1) == '='
            [value, lineNumber] = readValue(tail(2:end), lines, lineNumber);
        else
            error("ANA:ini:InvalidKey", "Invalid key on line %d.", lineNumber);
        end
        if isfield(entries, key)
            previous = entries.(key);
            if ~iscell(previous)
                previous = {previous};
            end
            value = [previous, {value}];
        end
        entries.(key) = value;
    end

    if ~ana.string.hastext(section)
        data = entries;
    else
        data.(section) = entries;
        for key = string(fieldnames(data))'
            value = data.(key);
            if isa(value, "ana.type.dict")
                data.(key) = asStruct(value);
            end
        end
    end
    data = asStruct(data);
end

function [value, lineNumber] = readValue(line, lines, lineNumber)
    %READVALUE  Scan quotes, escapes and continued lines without decoding.
    value = '';
    last = 0;
    quoted = false;
    index = 1;
    while index <= numel(line)
        c = line(index);
        index = index + 1;
        if c == char(0)
            error("ANA:ini:InvalidValue", "Null byte on line %d.", lineNumber);
        elseif c == '"'
            quoted = ~quoted;
            value(end + 1) = c;
            last = numel(value);
        elseif ~quoted && any(c == '#;')
            break
        elseif c == '\'
            if index > numel(line)
                if lineNumber == numel(lines)
                    error("ANA:ini:InvalidValue", "Incomplete continuation on line %d.", lineNumber);
                end
                lineNumber = lineNumber + 1;
                line = lines{lineNumber};
                index = 1;
                continue
            end
            escaped = line(index);
            index = index + 1;
            if escaped == char(0)
                error("ANA:ini:InvalidValue", "Null byte on line %d.", lineNumber);
            end
            value = [value, c, escaped];
            last = numel(value);
        elseif quoted || ~isspace(c)
            value(end + 1) = c;
            last = numel(value);
        elseif last > 0
            value(end + 1) = c;
        end
    end
    if quoted
        error("ANA:ini:InvalidValue", "Unclosed quote on line %d.", lineNumber);
    end
    value = string(value(1:last));
end

function data = asStruct(data)
    %ASSTRUCT  Use a struct when every key is a MATLAB identifier.
    if all(cellfun(@isvarname, fieldnames(data)))
        data = struct(data);
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
