function result = concatenateList(result)
    %CONCATENATELIST   Stack equally sized YAML values along a new first
    %   dimension. Leave differently sized values in their original cells.
    firstSize = size(result{1});
    if ~all(cellfun(@(x) isequal(size(x),firstSize),result),'all')
        return
    end

    % Inner sequences have already been converted. Insert the outer
    % sequence dimension by appending it and moving it to the front.
    n = effectiveSize(result{1});
    result = cat(n + 1, result{:});
    if n > 0
        result = permute(result, [n+1, 1:n]);
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% Copyright (c) 2022 Martin Koch
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Martin Koch
%   Jürgen "George" Sawinski
%
% Originally licensed under MIT License, see accompanying file in the parent folder.
