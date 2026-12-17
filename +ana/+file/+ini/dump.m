function content = dump(data)
    %ana.file.ini.dump     Convert a mapping to INI text.
    %
    % Accepts scalar structs and ana.type.dict objects. Nested mappings
    % define sections. Strings and character vectors define values. A true
    % logical scalar defines a bare key, and a cell vector repeats the key.

    arguments
        data
    end

    if ~ana.type.dict.iscompatible(data)
        error("ANA:ini:InvalidMapping", "INI data must be a scalar struct or ana.type.dict.");
    end

    entries = strings(0, 1);
    sections = strings(0, 1);
    for key = string(fieldnames(data))'
        value = data.(key);
        if ana.type.dict.iscompatible(value)
            if key ~= strip(key) || isempty(regexp(char(key), ...
                    '^(?:[^\]"\r\n\x00]|"(?:[^"\\\r\n\x00]|\\[^\r\n\x00])*")+$', 'once'))
                error("ANA:ini:InvalidSection", "Invalid section name '%s'.", key);
            end
            sections(end + 1, 1) = "[" + key + "]";
            for name = string(fieldnames(value))'
                sections = [sections; writeEntry(name, value.(name))];
            end
        else
            entries = [entries; writeEntry(key, value)];
        end
    end

    lines = [entries; sections];
    content = "";
    if ~isempty(lines)
        content = join(lines, newline) + newline;
    end
end

function lines = writeEntry(key, values)
    %WRITEENTRY  Emit one setting line for each occurrence of a key.
    if key == "" || key ~= strip(key) || ...
            ~isempty(regexp(char(key), '[=#;\[\]\r\n\x00]', 'once'))
        error("ANA:ini:InvalidKey", "Invalid key '%s'.", key);
    end
    if ~iscell(values)
        values = {values};
    elseif ~isvector(values) || isempty(values)
        error("ANA:ini:InvalidValue", "Values for '%s' must form a nonempty cell vector.", key);
    end

    lines = strings(numel(values), 1);
    for index = 1:numel(values)
        value = values{index};
        if islogical(value) && isscalar(value) && value
            lines(index) = key;
            continue
        end
        if ischar(value) && (isrow(value) || isequal(value, ''))
            value = string(value);
        end
        if ~isstring(value) || ~isscalar(value) || ismissing(value)
            error("ANA:ini:InvalidValue", "Value for '%s' must be text or true.", key);
        end

        raw = char(value);
        if any(raw == char(13) | raw == char(0))
            error("ANA:ini:InvalidValue", "Value for '%s' contains a carriage return or null byte.", key);
        end
        escaped = strrep(raw, '\', '\\');
        escaped = strrep(escaped, '"', '\"');
        escaped = strrep(escaped, char(10), '\n');
        escaped = strrep(escaped, char(9), '\t');
        escaped = strrep(escaped, char(8), '\b');
        if ~strcmp(raw, escaped) || value ~= strip(value) || contains(value, ["#", ";"])
            value = string(['"', escaped, '"']);
        end
        lines(index) = key + " = " + value;
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
