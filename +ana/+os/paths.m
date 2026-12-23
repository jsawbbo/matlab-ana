function s = paths(what)
    %ANA.OS.PATHS   Get essential system-dependent paths.
    %
    %Syntax:
    %   s = ana.os.paths()
    %
    %   returns a struct with the fields
    %
    %       configdir       System-dependent user-local configuration directory path.
    %       tmpdir          System-dependent temporary storage path.
    %       cachedir        System-dependent cache directory.
    %       homedir         System-dependent user directory.
    %       toolboxdir      Matlab®-ANA's toolbox directory.
    %
    %   s = ana.os.paths(what)
    %
    %   where 'what' are the respective fields in the struct given above
    %   (or the respective field without 'dir').
    %
    arguments
        what = [];
    end

    if ismac
        warning('Mac support is untested.');
    end

    if isempty(what)
        s = struct();
        s.configdir = ana.os.paths('config');
        s.tmpdir = ana.os.paths('tmp');
        s.toolboxdir = ana.os.paths('toolbox');
        s.cachedir = ana.os.paths('cache');
        s.homedir = ana.os.paths('home');
    else
        switch(what)
            case {'home','homedir'}
                if ispc
                    s = getenv('USERPROFILE');
                else
                    s = getenv('HOME');
                end
                
            case {'config','configdir'}
                if ispc
                    s = getenv('LOCALAPPDATA');                                 
                    if isempty(s) % older than Vista
                        s = getenv('APPDATA');
                        if isempty(s)
                            error("ANA:runtime", "configuration directory could not be identified.");
                        end
                    end
                elseif ismac
                    s = fullfile(getenv('HOME'), 'Library', 'Application Support');
                elseif isunix
                    s = fullfile(getenv('XDG_CONFIG_HOME'));
                    if ~ana.string.hastext(s)
                        s = fullfile(getenv('HOME'), '.config');
                    end
                else
                    error("ANA:logic", "Unsupported operating system")
                end
            
                s = fullfile(s, 'ana');
                if ~exist(s, 'dir')
                    mkdir(s);
                end
                s = ana.fs.path(s);

            case {'tmp','tmpdir'}
                if ispc
                    s = getenv('TEMP');
                elseif isunix
                    s = '/tmp';
                elseif ismac
                    s = getenv('TMPDIR');
                else
                    error("ANA:logic", "Unsupported operating system")
                end
            
                s = fullfile(s, 'ana');
                if ~exist(s, 'dir')
                    mkdir(s);
                end
                s = ana.fs.path(s);

            case {'cache','cachedir'}
                if ispc
                    s = getenv('LOCALAPPDATA');                                 
                    if isempty(s) % older than Vista
                        s = getenv('APPDATA');
                        if isempty(s)
                            error("ANA:logic", "Configuration directory could not be identified.");
                        end
                    end
                elseif ismac
                    s = fullfile(getenv('HOME'), '.cache');
                elseif isunix
                    s = fullfile(getenv('XDG_CACHE_HOME'));
                    if ~ana.string.hastext(s)
                        s = fullfile(getenv('HOME'), '.cache');
                    end
                else
                    error("ANA:logic", "Unsupported operating system")
                end
            
                s = fullfile(s, 'ana');
                if ~exist(s, 'dir')
                    mkdir(s);
                end
                s = ana.fs.path(s);
                
            case {'toolbox','toolboxdir'}
                s = fileparts(fileparts(which('ana.version')));
                s = ana.fs.path(s);

        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
