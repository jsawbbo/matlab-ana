function tf = isequal(a,b)
    %ana.type.isequal    Compare values for semantic equality.
    %
    %   Scalar structs and ana.type.dict objects are compared as
    %   mappings. They are equal when they contain the same keys and
    %   equal values, regardless of key order. A missing key differs
    %   from a key that contains an empty value.
    %
    %   Cell arrays of the same size are compared element by element.
    %   A struct array with multiple records also compares element by
    %   element with a same-sized cell array of scalar structs, dictionaries,
    %   or a mix of both. Array dimensions, record order, and levels of
    %   nesting are significant. A scalar mapping and a cell containing it
    %   are distinct.
    %
    %   Logical values, numbers and text are distinct kinds of values.
    %   Character vectors can match scalar strings with the same text.
    %   Other values use isequaln, which allows different numeric classes
    %   and treats corresponding NaNs as equal.
    %
    %   To compare a configuration with a previously saved snapshot:
    %
    %       changed = ~ana.type.isequal(cfg.get(), backup);
    %
    %   For example, these record sequences compare equal:
    %
    %       records = struct('x', {1, 2});
    %       ana.type.isequal(records, {ana.type.dict("x", 1), struct('x', 2)})
    %
    % See also: isequaln, ana.type.dict

    if iscell(a) || iscell(b)
        if isstruct(a) && numel(a) > 1
            a = num2cell(a);
        elseif isstruct(b) && numel(b) > 1
            b = num2cell(b);
        end

        tf = iscell(a) && iscell(b) && isequaln(size(a), size(b));
        if ~tf
            return
        end

        for k = 1:numel(a)
            if ~ana.type.isequal(a{k}, b{k})
                tf = false;
                return
            end
        end
    elseif (isstruct(a) || isa(a,'ana.type.dict')) && ...
            (isstruct(b) || isa(b,'ana.type.dict'))
        names = fieldnames(a);
        otherNames = fieldnames(b);
        tf = isequaln(size(a), size(b)) && ...
            isequaln(sort(names(:)), sort(otherNames(:)));
        if ~tf
            return
        end

        scalarMapping = isscalar(a);
        for k = 1:numel(names)
            name = names{k};
            if scalarMapping
                left = a.(name);
                right = b.(name);
            else
                left = {a.(name)};
                right = {b.(name)};
            end
            if ~ana.type.isequal(left, right)
                tf = false;
                return
            end
        end
    elseif ischar(a) && isstring(b)
        tf = isscalar(b) && (isrow(a) || isequaln(a,'')) && isequaln(string(a), b);
    elseif isstring(a) && ischar(b)
        tf = isscalar(a) && (isrow(b) || isequaln(b,'')) && isequaln(a, string(b));
    elseif islogical(a) ~= islogical(b) || ...
            (ischar(a) || isstring(a)) ~= (ischar(b) || isstring(b))
        tf = false;
    else
        tf = isequaln(a,b);
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
