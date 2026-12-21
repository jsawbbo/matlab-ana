function resolved = expand(path, options)
    %ana.fs.alias.expand        Expand an alias into candidate paths.
    %
    % Syntax:
    %   paths = ana.fs.alias.expand(path)
    %   paths = ana.fs.alias.expand(path, Aliases=aliases)
    %
    % Replace the leading alias component of path with each of its
    % configured locations, appending any remaining path components.
    % Locations are expanded in their configured order. Locations that
    % themselves start with an alias are expanded recursively.
    %
    % Returns a cell array of ana.fs.path instances. A path without an
    % alias is returned unchanged in a single-element cell array.
    % An undeclared alias yields an empty cell array. Unresolved nested
    % aliases are skipped with a warning. Alias definitions must not
    % contain cyclic references.
    %
    % By default, aliases are obtained from ana.session().Aliases.
    % The Aliases option supplies an alternative mapping (a struct or
    % ana.type.dict), whose entries contain individual ana.fs.path
    % instances or cell arrays thereof.
    %
    % Expansion does not check whether the resulting paths exist.
    %
    % See also: ana.fs.alias.collapse, ana.fs.alias.locate

    arguments 
        path ana.fs.path        % The path to expand.
        options.Aliases = []    % Aliases (internally used for unit tests).
    end

    if ~path.isalias()
        resolved = {path};
        return
    end

    if isempty(options.Aliases)
        aliases = ana.session().Aliases;
    else
        aliases = options.Aliases;
    end
    assert(isstruct(aliases) || isa(aliases,'ana.type.dict'), "Inavlid aliases type.")

    resolved = expand_helper(path, aliases, {});
end

function resolved = expand_helper(path, aliases, resolved)
    thealias = path.alias();
    
    if ~isfield(aliases, thealias)
        return
    end

    list = aliases.(thealias);
    if ~iscell(list)
        list = {list};
    end
    
    for k = 1:numel(list)
        if isscalar(path)
            tmp = list{k};
        else
            tmp = list{k} / path(2:end);
        end
        if tmp.isalias()
            nres = numel(resolved);
            resolved = expand_helper(tmp, aliases, resolved);
            if nres == numel(resolved)
                warning("Alias '%s' is not declared.", tmp.alias())
                % FIXME this might be actually rather an error?
            end
        else
            resolved{end + 1} = tmp;
        end
    end
end

