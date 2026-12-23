function setSelection(obj, indices, selection)
    %SETSELECTION Set the selected items of a configuration list or table.
    %   Numeric linear indices can address the next item for append.
    if isscalar(indices) && isnumeric(indices{1})
        positions = indices{1};
    else
        positions = reshape(1:numel(obj), size(obj));
        positions = positions(indices{:});
    end

    if isscalar(positions)
        setItem(obj, positions, selection);
    else
        assert(iscell(selection) && numel(positions) == numel(selection));
        for k = 1:numel(positions)
            setItem(obj, positions(k), selection{k});
        end
    end
end

function setItem(obj, position, item)
    if isa(item, 'ana.config.node.base')
        % Chained assignment can return a child already updated in place.
        nodes = cell(obj);
        if position <= numel(nodes) && isequal(nodes{position} == item, true)
            return
        end
        item = get(item);
    end
    set(obj, position, item);
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
