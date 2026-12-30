function [value,valid] = paren2double(text)
    %ANA.STRING.PAREN2DOUBLE Read a scalar or a parenthesized real array.
    %   Separate columns with whitespace or commas and rows with semicolons.
    %   For example, "(1, 2; 3, 4)" gives [1 2; 3 4]. A single number
    %   needs no parentheses. "()" gives []. Missing or malformed text,
    %   including rows of unequal length, gives scalar NaN.
    %   [VALUE,VALID] also reports whether the syntax is valid, distinguishing
    %   an explicitly supplied NaN from malformed text.
    arguments
        text (1,1) string
    end

    value = NaN;
    valid = false;
    if ismissing(text)
        return
    end

    text = char(strtrim(text));
    number = '[+-]?(?:(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|Inf|NaN)';
    if ~startsWith(text,'(') || ~endsWith(text,')')
        if ~isempty(regexpi(text,['^' number '$'],'once'))
            value = str2double(text);
            valid = true;
        end
        return
    end

    body = strtrim(text(2:end-1));
    if isempty(body)
        value = [];
        valid = true;
        return
    end

    rows = regexp(body,';','split');
    rowPattern = ['^' number '(?:(?:\s*,\s*|\s+)' number ')*$'];
    for k = 1:numel(rows)
        row = strtrim(rows{k});
        if isempty(regexpi(row,rowPattern,'once'))
            return
        end
        tokens = regexpi(row,number,'match');
        if k == 1
            data = zeros(numel(rows),numel(tokens));
        elseif numel(tokens) ~= size(data,2)
            return
        end
        data(k,:) = str2double(tokens);
    end
    value = data;
    valid = true;
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
