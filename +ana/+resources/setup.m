function good = setup(options)
    %ana.resources.setup        Setup resource database or check availability.
    %
    arguments
        options.CheckOnly (1,1) logical = false
    end

    % % check existing configuration
    % configdir = ana.os.paths('config');
    % configfile = configdir / "internal" / "resources.yml";
    % config = [];
    % if isfile(configfile)
    %     config = ana.file.yaml.load(configfile);
    % end
    % 
    % good = ~isempty(config);
    % 
    % if good
    %     % get "primary"
    %     if isfield(config,'primary')
    %         primary = config.primary;
    %     else
    %         good = false;
    %     end
    % 
    %     % 
    % end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
