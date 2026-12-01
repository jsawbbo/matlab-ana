classdef file < ana.config.branch
    %ana.config.file      Configuration file.
    %
    %   A file exposes the child nodes of its root dictionary directly.
    %   Use get() to retrieve their values as ordinary MATLAB data.

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateFilename_
    end

    properties (Access=private)
        PrivateData_
        Version_ = []
    end

    %% SCHEME
    methods (Access = protected)
        function initialize(obj)
            sch = obj.PrivateScheme_;
            if ~isempty(sch) && (~strcmp(kind(sch), 'config') || ~strcmp(type(sch), 'dict'))
                error("ANA:Config:InvalidFileScheme", "A configuration file requires a dictionary configuration scheme.")
            end
            obj.PrivateData_ = ana.config.node.dict(Scheme=sch);
        end

        function value = doGet(obj, name)
            value = obj.PrivateData_.(name);
        end

        function tf = doHas(obj, name)
            tf = isfield(obj.PrivateData_, name);
        end

        function obj = doSet(obj, name, value)
            obj.PrivateData_.(name) = value;
        end
    end

    %% PUBLIC
    methods
        function obj = file(path,options)
            %FILE Open a configuration file or initialize its scheme defaults.
            %   Supply a filename with Scheme=, or use a registered scheme
            %   index to select the scheme and its configured filename.
            arguments
                path (1,:) = []         % File path or scheme index.
                options.Parent = []     % Parent branch.
                options.Scheme = []     % Scheme.
            end

            % singleton
            %TODO: implement singleton behavior (config is listed in ana.session)

            location = [];
            if isempty(options.Scheme) && ~isempty(path) && (ischar(path) || isstring(path))
                try
                    sch = ana.config.scheme(path);
                    if ~isfield(sch.Scheme, 'key') && ~isfield(sch.Scheme, 'index')
                        location = path;
                    end
                    options.Scheme = sch;
                    path = [];
                catch cause
                    if ~strcmp(cause.identifier, 'ANA:Scheme:InvalidIndex')
                        rethrow(cause)
                    end
                end
            end

            obj@ana.config.branch(location, Scheme=options.Scheme);
            initialize(obj);

            sch = obj.PrivateScheme_;
            if ~isempty(sch)
                if isfield(sch.Scheme, 'version')
                    obj.Version_ = version(sch);
                end
                if isempty(path)
                    settings = config(sch);
                    parts = index(obj);
                    if isfield(settings, 'file')
                        path = settings.file;
                    elseif ~isempty(parts)
                        path = ana.os.paths('configdir') / (fullfile(parts{:}) + ".yml");
                    end
                end
            end

            if ~isempty(path)
                filename = ana.fs.path(path);
                if isequal(alias(filename), "config")
                    % This alias is available while the session starts up.
                    aliases = struct('config', ana.os.paths('configdir'));
                    filename = resolve(filename, MustExist=false, Aliases=aliases);
                else
                    filename = resolve(filename, MustExist=false);
                end
                if isempty(filename)
                    error("ANA:Config:UnresolvedFilename", "Could not resolve configuration filename '%s'.", string(path))
                end
                obj.PrivateFilename_ = filename;
            end

            if ~isempty(obj.PrivateFilename_) && isfile(obj.PrivateFilename_)
                data = ana.file.yaml.load(obj.PrivateFilename_);
                if ~(isstruct(data) && isscalar(data)) && ~isa(data, 'ana.type.dict')
                    error("ANA:Config:InvalidFileContents", "A configuration file must contain a YAML mapping.")
                end
                if isfield(data, 'version')
                    if isempty(obj.Version_)
                        obj.Version_ = data.version;
                    end
                    data = rmfield(data, 'version');
                end
                set(obj, data);
            end

            if ~isempty(options.Parent)
                attachTo(obj, options.Parent);
            end
        end

        function data = get(obj)
            %GET Retrieve the values of the scheme-backed root dictionary.
            root = obj.PrivateData_;
            data = root.get();
        end

        function obj = set(obj, varargin)
            %SET Update entries or replace the contents of the root dictionary.
            %   Values are assigned through the root's existing scheme.
            %   See also ana.config.node.dict.set.
            root = obj.PrivateData_;
            root.set(varargin{:});
        end

        function clear(obj)
            %CLEAR Restore the defaults of the root dictionary.
            set(obj.PrivateData_, []);
        end

        function data = uplus(obj)
            %UPLUS Retrieve the configuration values, as with get().
            data = get(obj);
        end

        function data = struct(obj)
            %STRUCT Convert the configuration values to a structure.
            data = struct(get(obj));
        end

        function names = fieldnames(obj)
            %FIELDNAMES List the keys in the root dictionary.
            names = fieldnames(obj.PrivateData_);
        end

        function tf = isfield(obj, names)
            %ISFIELD Test whether root dictionary keys are present.
            tf = doHas(obj, names);
        end

        function obj = rmfield(obj, name)
            %RMFIELD Remove a key from the root dictionary.
            rmfield(obj.PrivateData_, name);
        end

        function [partial, missing] = ispartial(obj, varargin)
            %ISPARTIAL Check for missing required configuration values.
            [partial, missing] = ispartial(obj.PrivateData_, varargin{:});
        end

        function dump(obj)
            %DUMP Write the root dictionary as YAML to the command window.
            dump(obj.PrivateData_);
        end

        function save(obj,options)
            %SAVE   Save data to associated file.
            %
            arguments
                obj ana.config.file
                options.Force logical = false
            end

            if isempty(obj.PrivateFilename_)
                error("ANA:Config:MissingFilename", "No filename is associated with this configuration.")
            end
            filename = string(obj.PrivateFilename_);
            if ~isfile(filename)
                if ~options.Force
                    [partial,missing] = obj.ispartial();
                    if partial
                        msg = "Required fields in the configuration are missing:\n";
                        for k = 1:numel(missing)
                            msg = msg + sprintf("- %s\n", missing{k});
                        end
                        msg = msg + "File not saved.";
    
                        warning("ANA:runtime", msg);
                        return
                    end
                end
            else
                copyfile(filename, filename + ".bak")
            end

            folder = fileparts(filename);
            if ~isfolder(folder)
                [created, message] = mkdir(folder);
                if ~created
                    error("ANA:Config:DirectoryCreationFailed", "Could not create '%s': %s", folder, message)
                end
            end

            [fd, message] = fopen(filename, "w");
            if fd < 0
                error("ANA:Config:FileOpenFailed", "Could not open '%s': %s", filename, message)
            end
            closeFile = onCleanup(@() fclose(fd)); %#ok<NASGU>
            if ~isempty(obj.Version_)
                fprintf(fd, "%s\n", ana.file.yaml.dump(struct('version', obj.Version_)));
            elseif isempty(fieldnames(obj.PrivateData_))
                fprintf(fd, "{}\n");
            end
            dump(obj.PrivateData_, fd);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
