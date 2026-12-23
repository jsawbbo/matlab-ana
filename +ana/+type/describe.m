function txt = describe(v)
    %ana.type.describe      Return a compact text description of a value.
    %
    % Returns a character vector suitable for displaying struct-like fields.
    % Scalar numeric values and text are displayed directly; other values
    % are described by their dimensions and class.
    %
    % See also: e.g. ana.type.dict
    %

    if isscalar(v) && isnumeric(v)
        txt = num2str(v);
    elseif ischar(v)
        txt = sprintf('''%s''', v);
    elseif isstring(v) && isscalar(v)
        txt = sprintf('"%s"', v);
    else
        sz = size(v);

        dims = join(string(sz), '×');

        txt = sprintf('[%s %s]', ...
            dims, class(v));
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
