classdef path < matlab.mixin.indexing.RedefinesParen
    %ana.fs.path    Canonical representation of a hierarchical path.
    %
    %   This class represents paths independently of the operating system,
    %   using the forward slash as the canonical path separator. Both
    %   forward and backward slashes are accepted during construction.
    %
    %   Paths may be absolute, relative or empty. Construction and
    %   manipulation of paths do not generally require access to the
    %   filesystem or imply the existence of the represented location.
    %
    %   An empty path contains no path components and is distinct from
    %   the root path ("/") and the current working directory (".").
    %
    %   Parenthesis indexing operates on individual path components.
    %   Components cannot be missing or contain path separators. Only
    %   the first component may be a root (""), drive ("C:") or share
    %   host ("//server"). Deleting it leaves the remaining components.
    %   The size and length of a path reflect its number of components
    %   rather than the number of object instances.
    %
    %   To avoid machine-dependent paths, this class supports aliases
    %   (see <a href="matlab:help ana.fs.alias">ana.fs.alias</a>).
    %
    %   Examples:
    %       p = ana.fs.path("{home}/data/file.txt");
    %
    %       % Construct an empty path
    %       p = ana.fs.path();
    %
    %       % Obtain the current working directory
    %       p = ana.fs.path(".");
    %
    %       % Append path components
    %       p = ana.fs.path("~") / "data" / "file.txt";
    %
    %       % Retrieve the last path component
    %       name = string(p(end));
    %
    %       % Obtain the canonical path without resolving aliases
    %       filename = string(p);
    %
    %       % Resolve a path and obtain its string representation
    %       filename = +p;
    %
    %       % Resolve a path even if the file does not exist
    %       filename = string(p.resolve(MustExist=false));
    %
    %   Note: The unary plus operator (+) resolves the path and returns
    %   its string representation. Existing locations take precedence,
    %   but the location need not exist. An error is raised if the path
    %   cannot be resolved.
    %
    % See also: ana.fs.alias, ana.fs.path.resolve, ana.fs.pwd

    %% CONSTANTS
    properties (Constant)
        separator = '/'                     % Canonical path separator.
        forbidden = '[^A-Za-z0-9._-]'       % Forbidden characters (regular expression) for "compatible" paths.
    end

    %% PROPERTIES
    properties (SetAccess=protected)
        Parts (1,:) string = string({})         % String array of path elements.
    end

    properties (Dependent)
        Drive                                   % Boolean value indicating that a Windows® drive letter is used.
    end

    % meta-data
    properties
        Category ana.fs.category = ana.fs.category.local        % File category.
    end

    methods
        function res = get.Drive(obj)
            res = ~isempty(obj.Parts) && ...
                ~isempty(regexp(obj.Parts(1), '^[A-Za-z]:$', 'once'));
        end    
    end

    %% RedefinesParen
    methods
        function out = cat(~,varargin)
            out = varargin{1};
            for i = 2:numel(varargin)
                p = ana.fs.path(varargin{i});
                if ~p.isrelative()
                    error("ANA:Path:RelativePathExpected", "Cannot concatenate non-relative paths.")
                end
                out.Parts = [out.Parts,p.Parts];
            end
        end

        function varargout = size(obj,varargin)
            [varargout{1:nargout}] = size(obj.Parts,varargin{:});
        end
    end

    methods (Static)
        function obj = empty()
            %EMPTY   Construct a path without components.
            %
            %   Equivalent to ana.fs.path().
            %
            obj = ana.fs.path();
        end
    end

    methods (Access = protected)
        function varargout = parenReference(obj, indexOp)
            obj.Parts = obj.Parts.(indexOp(1));
            if isscalar(indexOp)
                varargout{1} = obj;
                return;
            end
            [varargout{1:nargout}] = obj.(indexOp(2:end));
        end

        function obj = parenAssign(obj,indexOp,varargin)
            %PARENASSIGN   Check the complete path after component assignment.
            if isscalar(indexOp)
                assert(nargin==3);
                rhs = varargin{1};
                obj.Parts.(indexOp) = rhs;
                obj.validateParts();
                return;
            end
            [obj.(indexOp(2:end))] = varargin{:};
        end

        function n = parenListLength(obj,indexOp,ctx)
            if numel(indexOp) <= 2
                n = 1;
                return;
            end
            containedObj = obj.(indexOp(1:2));
            n = listLength(containedObj,indexOp(3:end),ctx);
        end

        function obj = parenDelete(obj,indexOp)
            %PARENDELETE   Allow deletion whenever the remaining path is valid.
            obj.Parts.(indexOp) = [];
            obj.validateParts();
        end
    end

    methods (Access = private)
        function validateParts(obj)
            %VALIDATEPARTS   Check the result of an indexed edit, including
            %   any missing components introduced by array growth.
            parts = obj.Parts;
            if any(ismissing(parts))
                error("ANA:Path:InvalidPath", "Path components cannot be missing.")
            end

            tail = parts(2:end);
            if any(tail == "" | matches(tail,regexpPattern("[A-Za-z]:")))
                error("ANA:Path:InvalidPath", "A root or drive must be the first component.")
            end

            if obj.isshare()
                parts(1) = extractAfter(parts(1),2);
                if parts(1) == ""
                    error("ANA:Path:InvalidPath", "A share requires a host name.")
                end
            end
            if any(contains(parts,["/","\"]))
                error("ANA:Path:InvalidPath", "Path components cannot contain separators.")
            end
        end
    end
    
    %% HELPERS
    methods (Hidden)
        function res = string(obj)
            res = fullfile(obj);
        end

        function disp(obj)
            fprintf('    "%s" (<a href="matlab:help ana.fs.path">ana.fs.path</a>)\n\n', string(obj));
        end
    end
    
    %% OPERATORS
    methods(Hidden)
        function res = eq(obj, other)
            %EQ   Compare path components.
            %
            %   Compares the canonical path representations without
            %   resolving aliases or accessing the filesystem.
            %   Associated storage categories are ignored.
            %
            other = ana.fs.path(other);

            if numel(obj) ~= numel(other)
                res = false;
                return
            end

            res = all(obj.Parts == other.Parts);
        end

        function res = mrdivide(obj, part)
            %MRDIVIDE   Append relative path components.
            %
            %   p = p / part
            %
            %   Appends the components of a relative path to p.
            %   An empty left-hand path may be used as the starting
            %   point for constructing a relative path.
            %
            %   The storage category of the left-hand path is retained.
            %
            arguments
                obj ana.fs.path;
                part (1,:);
            end

            if ~isa(part, 'ana.fs.path')
                part = ana.fs.path(part);
            end

            if ~part.isrelative()
                error("ANA:Path:RelativePathExpected", "Expected a relative path.")
            end

            res = obj;
            res.Parts = [obj.Parts, part.Parts];
        end

        function res = mldivide(obj, part)
            %MLDIVIDE   Append relative path components, as with mrdivide.
            %
            res = obj.mrdivide(part);
        end

        function res = plus(obj,piece)
            %PLUS   Append text to the last path component.
            %
            %   Unlike the division operators, this operation does
            %   not introduce a path separator.
            %
            %   If the path is empty, the supplied text becomes its
            %   first component.
            %
            res = obj;
            if isempty(obj)
                res.Parts = string(piece);
            else
                res.Parts(end) = res.Parts(end) + string(piece);
            end
        end

        function res = uplus(obj)
            %UPLUS  Resolve a path and return its string representation.
            %
            % Uses resolve(MustExist=false). Raises an error if no location
            % can be resolved.

            loc = obj.resolve(MustExist=false);
            if isempty(loc)
                error("ANA:Path:NoSuchLocation", "The file '%s' could not be resolved.", string(obj))
            end

            res = string(loc);
        end
    end

    %% PUBLIC
    methods
        function obj = path(pathname,options)
            %PATH   Construct a path.
            %
            % Syntax:
            %   obj = ana.fs.path()
            %   obj = ana.fs.path(pathname)
            %   obj = ana.fs.path(pathname, Category=category)
            %
            %   Omitting pathname or supplying an empty value creates
            %   an empty path.
            %
            %   Supplying "." creates an absolute path representing
            %   the current working directory at construction time.
            %
            %   Supplying an existing ana.fs.path instance creates
            %   a copy of that path, including its associated category.
            %
            %   Instances of ana.type.url representing filesystem
            %   locations are also accepted.
            %
            %   Category optionally specifies the storage category
            %   associated with the path.
            %
            % See also: ana.fs.pwd, ana.fs.category
            arguments
                pathname (1,:) = []
                options.Category = []
            end

            if isa(pathname, 'ana.fs.path')
                obj.Parts = pathname.Parts;
                obj.Category = pathname.Category;
            else
                if isa(pathname, 'ana.type.url')
                    if ~isempty(pathname.Scheme)
                        switch (pathname.Scheme)
                            case 'share'
                                pathname = "//" + pathname.Host + "/" + pathname.Path;
                            case 'file'
                                pathname = pathname.Path;
                            otherwise
                                error("ANA:Path:InvalidPath", "Not a filesystem path: '" + string(pathname) + "'.")
                        end
                    else
                        pathname = string(pathname);
                    end
                end

                if ~ana.string.hastext(pathname)
                    obj.Parts = string({});
                    if ~isempty(options.Category)
                        obj.Category = options.Category;
                    end
                    return
                end

                if pathname == "."
                    pathname = pwd();
                end
   
                obj.Parts = regexp(string(pathname),'[/\\]+','split');
                if ~ana.string.hastext(obj.Parts(end))
                    obj.Parts = obj.Parts(1:end-1); % trailing path separator
                end

                if startsWith(pathname,'\\') || startsWith(pathname,'//')   % Windows share
                    obj.Parts = obj.Parts(2:end);
                    obj.Parts(1) = "//"+obj.Parts(1);
                end
                
                if regexp(obj.Parts(1), '^[a-zA-Z]:', 'once')
                    if strlength(obj.Parts(1)) > 2
                        obj.Parts = [strsplit(obj.Parts(1),":"),obj.Parts(2:end)];
                        obj.Parts(1) = obj.Parts(1)+":";
                    end
                    obj.Parts(1) = upper(obj.Parts(1));
                end
    
                if (numel(obj.Parts) == 2) && ~ana.string.hastext(obj.Parts(end))
                    obj.Parts = obj.Parts(1);
                end
            end

            if ~isempty(options.Category)
                try 
                    obj.Category = ana.fs.category(options.Category);
                catch
                    warning('ana.fs.path:InvalidCategory', 'Provided category is not understood - ignoring.')
                end
            end
        end
    end

    methods
        function res = isfile(obj)
            %ISFILE   Check if the canonical path names an existing file.
            % Aliases are not expanded.
            res = isfile(fullfile(obj));
        end

        function res = isfolder(obj)
            %ISFOLDER   Check if the canonical path names an existing directory.
            % Aliases are not expanded.
            res = isfolder(fullfile(obj));
        end

        function res = isurl(obj)
            %ISURL      Check if path represents a server URL.
            %

            %TODO: that is not allowed in the constructor - but should
            if isempty(obj.Parts)
                res = false;
            else
                res = ~isempty(regexp(obj.Parts(1),"^([a-z]+):$", 'once'));
            end
        end

        function res = isshare(obj)
            %ISSHARE    Check if path represents a network (i.e. CIFS) share.
            %
            if isempty(obj.Parts)
                res = false;
            else
                res = startsWith(obj.Parts(1), '//');
            end
        end

        function res = isabsolute(obj)
            %ISABSOLUTE     Check if path is absolute.
            %
            arguments
                obj ana.fs.path;
            end

            if isempty(obj.Parts)
                res = false;
            else
                res = obj.Drive || ~ana.string.hastext(obj.Parts(1)) || obj.isshare();
            end
        end

        function res = isrelative(obj)
            %ISRELATIVE   Check whether the path is not absolute.
            % Includes empty paths and paths beginning with an alias.
            arguments
                obj ana.fs.path;
            end
            
            res = ~obj.isabsolute();
        end

        function res = isalias(obj)
            %ISALIAS    Check if path uses an alias.
            %
            arguments
                obj ana.fs.path
            end

            res = ~isempty(obj.Parts) && obj.isrelative() && ...
                (obj.Parts(1) == "~" || ...
                    (startsWith(obj.Parts(1), "{") && endsWith(obj.Parts(1), "}")));
        end

        function str = drive(obj)
            %DRIVE   Get (Windows®) drive (if applicable).
            %
            arguments
                obj ana.fs.path;
            end
            
            if obj.Drive
                str = obj.Parts(1);
            else
                str = [];
            end
        end

        function res = alias(obj)
            %ALIAS  Return the leading alias key, or [] if absent.
            % The tilde alias is returned as "home".
            %See also: isalias
            %
            arguments
                obj ana.fs.path;
            end

            if obj.isalias()
                s = obj.Parts(1);
                if s == "~"
                    res = "home";
                else
                    res = extractBetween(string(s),2,strlength(s)-1);
                end
            else
                res = [];
            end
        end

        function str = fullfile(obj,varargin)
            %FULLFILE   Return the canonical string representation.
            %
            %   Additional arguments are appended as relative paths
            %   before converting the resulting path to a string.
            %
            %   Uses the canonical path separator independently of
            %   the operating system. Aliases are not expanded.
            %
            arguments
                obj ana.fs.path;
            end
            arguments (Repeating)
                varargin
            end

            full = obj;
            for i = 1:nargin-1
                full = full / varargin{i};
            end

            if isempty(full.Parts)
                str = "";
            elseif isscalar(full.Parts) && full.Parts(1) == ""
                str = string(obj.separator);
            else
                str = strjoin(full.Parts,obj.separator);
            end 
        end

        function [path,filename,extension] = fileparts(obj)
            %FILEPARTS   Get file parts.
            %
            %   The behavior is identical to Matlab's 'fileparts'.
            %
            arguments
                obj ana.fs.path;
            end

            [path,filename,extension] = fileparts(string(obj));
        end

        function res = exist(obj,searchType)
            %EXIST   Query existence using MATLAB's exist function.
            %
            %   Passes the canonical path text and optional search type to
            %   exist. Returns its numeric result. Aliases are not expanded.
            %
            arguments
                obj ana.fs.path;
                searchType = [];
            end

            if isempty(searchType)
                res = exist(fullfile(obj)); %#ok<EXIST>
            else
                res = exist(fullfile(obj), searchType);
            end
        end

        function res = resolve(obj, options)
            %RESOLVE    Resolve a path to a file-system location.
            %
            %   RES = OBJ.RESOLVE() returns the first existing file or directory
            %   matching OBJ. Absolute paths are checked directly, alias paths
            %   are expanded, and relative paths are resolved against the current
            %   working directory.
            %
            %   RES = OBJ.RESOLVE(MustExist=false) also permits non-existing paths.
            %   If an existing location is found, it is returned. Otherwise, the
            %   first possible location is returned.
            %
            %   Options:
            %       MustExist   Require the resolved path to exist (default: true).
            %       Searchpath  Search path used for relative paths. If omitted,
            %                   the current working directory is used.
            %       Aliases     Alternative alias definitions (primarily for
            %                   unit testing).
            %
            %   Returns:
            %       An ana.fs.path object representing the resolved location,
            %       or [] if no suitable location can be resolved.
            %       Empty paths cannot be resolved and return [].
            %
            %   Notes:
            %   - Existing locations take precedence over non-existing candidates.
            %   - Alias expansions are considered in their defined order.
            %   - With MustExist=false, unresolved aliases still return [].
            %   - Searchpath.find() searches only for existing locations;
            %     MustExist=false does not change its behavior.
            %
            %   See also: ana.fs.alias.expand, ana.fs.alias.locate,
            %             ana.fs.searchpath.find
            arguments 
                obj ana.fs.path
                options.Searchpath = []     % A search path (ana.fs.searchpath).
                options.Aliases = []        % Aliases (internally used for unit tests).
                options.MustExist = true    % Resolved path must exist.
            end

            if isempty(obj)
                res = [];
                return
            end

            if obj.isabsolute()
                res = obj;
                if options.MustExist && ~(obj.isfile() || obj.isfolder())
                    res = [];
                end
            elseif obj.isalias()
                res = ana.fs.alias.locate(obj, Aliases=options.Aliases);
                if ~options.MustExist && isempty(res)
                    res = ana.fs.alias.expand(obj, Aliases=options.Aliases);
                    if isempty(res)
                        res = [];
                    else
                        res = res{1};
                    end
                end
            else % isrelative
                if isempty(options.Searchpath)
                    res = ana.fs.pwd() / obj;
                    if options.MustExist && ~(res.isfile() || res.isfolder())
                        res = [];
                    end
                else
                    res = options.Searchpath.find(obj);
                end
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
