function tf = isequal(a,b)
    %ana.type.isequal    Compare values for semantic equality.
    %
    %   Scalar structs and ana.type.dict objects are compared as
    %   mappings. They are equal when they contain the same keys and
    %   equal values, regardless of key order. A missing key differs
    %   from a key that contains an empty value.
    %
    %   YAML sequences may be represented as cells or as compact arrays
    %   of numbers, logicals, strings, datetimes or records. Cell vectors
    %   are matched in order with either vector orientation. Nested cell
    %   sequences can also match the rows or slices of a rectangular array.
    %   An empty cell sequence matches the parser's empty double vector.
    %   YAML null (the 0-by-0 double []) remains distinct.
    %
    %   Character vectors can match scalar strings. The comparison is
    %   recursive, including inside mappings and sequences. Other values
    %   use isequaln, which treats corresponding NaNs as equal.
    %
    %   To compare a configuration with a previously saved snapshot:
    %
    %       changed = ~ana.type.isequal(cfg.get(), backup);
    %
    % See also: isequaln, ana.type.dict

    %TODO: Decide on the following comparison semantics:
    %
    %- Equivalence of scalars and singleton sequences:
    %        ana.type.isequal(1, {1})       % true
    %        ana.type.isequal(1, {{1}})     % true
    %  Should levels of nesting be significant?
    %
    %- Equivalence of empty sequences of different types and shapes:
    %        ana.type.isequal({}, zeros(1,0))
    %        ana.type.isequal({}, strings(0,1))
    %  Which representations of empty sequences are equivalent?
    %  YAML null ([]) must remain distinct.
    %

    if (isstruct(a) || isa(a,'ana.type.dict')) && ...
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
    elseif iscell(a) || iscell(b)
        tf = equalSequences(a,b);
    elseif ischar(a) && (isrow(a) || isequaln(a,'')) && isstring(b) && isscalar(b)
        tf = isequaln(string(a), b);
    elseif ischar(b) && (isrow(b) || isequaln(b,'')) && isstring(a) && isscalar(a)
        tf = isequaln(a, string(b));
    else
        tf = isequaln(a,b);
    end
end

function tf = equalSequences(a,b)
    %EQUALSEQUENCES Compare cell sequences with one another or a compact array.
    if ~isSequenceValue(a) || ~isSequenceValue(b)
        tf = isequaln(a,b);
        return
    end

    if isempty(a) || isempty(b)
        tf = (isEmptySequence(a) && isEmptySequence(b)) || ...
            (iscell(a) == iscell(b) && isequaln(a,b));
    elseif isequaln(size(a),size(b)) || ...
            (isvector(a) && isvector(b) && numel(a) == numel(b))
        if ~iscell(a)
            a = num2cell(a);
        end
        if ~iscell(b)
            b = num2cell(b);
        end
        tf = all(cellfun(@ana.type.isequal, a(:), b(:)));
    else
        tf = equalSlices(a,b) || equalSlices(b,a);
    end
end

function tf = isSequenceValue(value)
    %ISSEQUENCEVALUE Identify cell sequences and the parser's compact array types.
    tf = iscell(value) || isnumeric(value) || islogical(value) || ...
        isstring(value) || isa(value,'datetime') || ...
        isstruct(value) || isa(value,'ana.type.dict');
end

function tf = isEmptySequence(value)
    %ISEMPTYSEQUENCE Recognize empty cell sequences and the parser's empty vector.
    tf = isempty(value) && ...
        ((iscell(value) && (isvector(value) || isequaln(size(value),[0 0]))) || ...
         (isa(value,'double') && isvector(value)));
end

function tf = equalSlices(cells,array)
    %EQUALSLICES Compare nested cell entries with slices along the first axis.
    %
    %   Only try slicing for nested entries. Slicing a row vector must
    %   consume a level of nesting before comparing it again.
    tf = iscell(cells) && isvector(cells) && numel(cells) == size(array,1) && ...
        any(cellfun(@(item) iscell(item) || ~isscalar(item), cells));
    if ~tf
        return
    end

    dims = size(array);
    subscripts = repmat({':'}, 1, numel(dims));
    for k = 1:numel(cells)
        subscripts{1} = k;
        slice = reshape(array(subscripts{:}), [dims(2:end), 1]);
        if ~equalSequences(cells{k}, slice)
            tf = false;
            return
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
