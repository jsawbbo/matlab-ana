function tf = isequal(a,b)
    %ana.type.isequal    Compare values for semantic equality.
    %
    %   Scalar structs and ana.type.dict objects are compared as
    %   mappings. They are equal when they contain the same keys and
    %   equal values, regardless of key order. A missing key differs
    %   from a key that contains an empty value.
    %
    %   Cell arrays are compared recursively with other cell arrays.
    %   Array dimensions and levels of nesting are significant. Row and
    %   column vectors are distinct, including empty vectors.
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
    % See also: isequaln, ana.type.dict

    if iscell(a) || iscell(b)
        tf = iscell(a) && iscell(b) && isequaln(size(a), size(b)) && ...
            all(cellfun(@ana.type.isequal, a(:), b(:)));
    elseif (isstruct(a) || isa(a,'ana.type.dict')) && ...
            (isstruct(b) || isa(b,'ana.type.dict'))
        names = fieldnames(a);
        tf = isequaln(size(a), size(b)) && ...
            isequaln(sort(names), sort(fieldnames(b)));
        if ~tf
            return
        end

        for k = 1:numel(names)
            name = names{k};
            if ~ana.type.isequal({a.(name)}, {b.(name)})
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
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
