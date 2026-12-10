classdef file < ana.config.node.dict & ana.config.hierarchy
    %ana.config.file      Configuration file.
    %
    %   A file exposes the child nodes of its root dictionary directly.
    %   Use get() to retrieve their values as ordinary MATLAB data.
    %   Reopening a filename returns the same live handle, including any
    %   unsaved changes. Configurations without a filename are independent.
    %   Named files save their dictionary under the local branch index.

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateFilename_
    end

    properties (Access=private)
        Version_ = []
    end

    %% SCHEME
    methods (Access = protected)
        function initialize(obj)
            obj.PrivateData_ = ana.config.node.dict(Parent=obj, Scheme=obj.PrivateScheme_);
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

    methods (Hidden, Access=protected)
        function save_(obj, fd, options)
            %SAVE_ Emit the dictionary contents at the caller's indentation.
            arguments
                obj
                fd (1,1) double
                options.Level (1,1) {mustBeInteger,mustBeNonnegative} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end
            root = obj.PrivateData_;
            if isempty(root.fieldnames())
                if options.Level == 0
                    fprintf(fd, "{}\n");
                else
                    fprintf(fd, " {}");
                end
            else
                save_(root, fd, Level=options.Level, Comment=options.Comment);
            end
        end
    end

    %% PUBLIC
    methods
        function obj = file(path,options)
            %FILE Open a configuration file or initialize its scheme defaults.
            %   Supply a filename with Scheme=, or use a registered scheme
            %   index to select the scheme and its configured filename.
            %   An explicit scheme on a reopened file must match its current
            %   scheme. Parent= may attach an open file that has no parent.
            arguments
                path (1,:) = []             % File path or scheme index.
                options.Parent = []         % Parent branch.
                options.Scheme = []         % Scheme.
                options.Hierarchy = true    % FIXME
            end

            obj@ana.config.branch(index,Parent=options.Parent,Scheme=options.Scheme,Hierarchy=options.Hierarchy);
            [obj,foreign] = obj.instance(options.Hierarchy);
            if foreign
                return
            end

            %FIXME:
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

            sch = obj.PrivateScheme_;
            if ~isempty(sch) && (~strcmp(sch.kind(), 'config') || ~strcmp(sch.type(), 'dict'))
                error("ANA:Config:InvalidFileScheme", "A configuration file requires a dictionary configuration scheme.")
            end
            if ~isempty(sch) && isempty(path)
                settings = sch.config();
                parts = obj.index();
                if isfield(settings, 'file')
                    path = settings.file;
                elseif ~isempty(parts)
                    path = ana.os.paths('configdir') / (fullfile(parts{:}) + ".yml");
                end
            end

            key = '';
            if ~isempty(path)
                filename = ana.fs.path(path);
                if isequal(filename.alias(), "config")
                    % This alias is available while the session starts up.
                    aliases = struct('config', ana.os.paths('configdir'));
                    filename = filename.resolve(MustExist=false, Aliases=aliases);
                else
                    filename = filename.resolve(MustExist=false);
                end
                if isempty(filename)
                    error("ANA:Config:UnresolvedFilename", "Could not resolve configuration filename '%s'.", string(path))
                end
                obj.PrivateFilename_ = filename;

                % Subclasses can still be initializing after this constructor returns.
                if strcmp(class(obj), 'ana.config.file')
                    key = ana.config.file.filenameKey(filename);
                    files = ana.config.file.instances();
                    if files.isKey(key)
                        cached = files(key);
                        if ~isa(cached, 'ana.config.file')
                            error("ANA:Config:RecursiveFileOpen", "Configuration file '%s' is already being initialized.", key)
                        elseif isvalid(cached)
                            if ~isempty(sch) && (isempty(cached.PrivateScheme_) || ...
                                    ~isequaln(sch.Scheme, cached.PrivateScheme_.Scheme))
                                error("ANA:Config:ConflictingFileScheme", "Configuration file '%s' is already open with a different scheme.", key)
                            end
                            if ~isempty(options.Parent)
                                attachTo(cached, options.Parent);
                            end
                            obj = cached;
                            return
                        end
                    end

                    % Reserve the filename while defaults or YAML are being loaded.
                    files(key) = [];
                    reservation = onCleanup(@() ana.config.file.releaseReservation(files, key));
                end
            end

            initialize(obj);
            if ~isempty(sch) && isfield(sch.Scheme, 'version')
                obj.Version_ = sch.version();
            end

            if ~isempty(obj.PrivateFilename_) && isfile(obj.PrivateFilename_)
                data = ana.file.yaml.load(obj.PrivateFilename_);
                if ~ana.config.file.isMapping(data)
                    error("ANA:Config:InvalidFileContents", "A configuration file must contain a YAML mapping.")
                end
                if isfield(data, 'version')
                    if isempty(obj.Version_)
                        obj.Version_ = data.version;
                    end
                    data = rmfield(data, 'version');
                end
                % Unwrap named files while accepting older flat mappings.
                if ~isempty(obj.Index) && isfield(data, obj.Index) && isscalar(fieldnames(data))
                    payload = data.(obj.Index);
                    if ana.config.file.isMapping(payload)
                        data = payload;
                    elseif ~obj.isfield(obj.Index)
                        error("ANA:Config:InvalidFileContents", "Configuration '%s' must contain a YAML mapping.", obj.Index)
                    end
                end
                obj.set(data);
            end

            if ~isempty(options.Parent)
                attachTo(obj, options.Parent);
            end
            if ~isempty(key)
                files(key) = obj;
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

        function [partial, missing] = ispartial(obj, missing, key)
            %ISPARTIAL Check for missing required configuration values.
            arguments
                obj
                missing = {}
                key = {}
            end
            root = obj.PrivateData_;
            [partial, missing] = root.ispartial(missing, key);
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
                fprintf(fd, "%s\n", ana.file.yaml.dump(struct('config version', obj.Version_)));
                fprintf(fd, "%s\n", ana.file.yaml.dump(struct('config index', string(obj.PrivateIndex_))));
            end
            if isempty(obj.Index)
                obj.save_(fd);
            else
                fprintf(fd, "%s:", ana.file.yaml.key2str(obj.Index));
                obj.save_(fd, Level=1);
                fprintf(fd, "\n");
            end
        end
    end

    methods (Static, Access=private)
        function tf = isMapping(data)
            tf = (isstruct(data) && isscalar(data)) || isa(data, 'ana.type.dict');
        end

        function files = instances()
            % Hold configurations for the lifetime of the MATLAB session.
            persistent registry
            if isempty(registry)
                registry = containers.Map('KeyType', 'char', 'ValueType', 'any');
            end
            files = registry;
        end

        function key = filenameKey(filename)
            key = char(string(filename));
            if usejava('jvm')
                filePath = java.io.File(key);
                key = char(filePath.getCanonicalPath());
            end
        end

        function releaseReservation(files, key)
            if files.isKey(key) && ~isa(files(key), 'ana.config.file')
                files.remove(key);
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
