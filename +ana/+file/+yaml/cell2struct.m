function result = cell2struct(records)
    %ana.file.yaml.cell2struct   Combine compatible YAML records.
    %
    %   Scalar structs with the same fields form a struct array with the
    %   shape of the input cell array. Nested sequences of equally sized
    %   structs stack along a new first dimension. Empty or incompatible
    %   inputs remain cell arrays.
    arguments
        records cell
    end

    result = records;
    if isempty(records) || ~all(cellfun(@isstruct,records),'all')
        return
    end

    fields = sort(fieldnames(records{1}));
    if ~all(cellfun(@(s) isequal(sort(fieldnames(s)),fields),records),'all')
        return
    end

    if all(cellfun(@isscalar,records),'all')
        result = reshape([records{:}],size(records));
    else
        result = concatenateList(records);
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% Copyright (c) 2022 Martin Koch
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Martin Koch
%   Jürgen "George" Sawinski
%
% Originally licensed under MIT License, see accompanying file in this folder.
