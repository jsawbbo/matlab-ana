function resolved = collapse(path,options)
    %ana.fs.alias.collapse      Collapse a path to its alias form.
    %
    % resolved = ana.fs.alias.collapse(path) replaces matching leading
    % components of path with an alias of the form {name}, using the
    % aliases defined in the current session. The remaining path
    % components are retained.
    %
    % The first matching alias location is used. The procedure is
    % repeated until no further match is found, allowing nested aliases
    % to be collapsed. If no location matches, path is returned unchanged.
    %
    % Collapsed paths have category ana.fs.category.local. The category
    % of the corresponding location is restored upon expansion.
    %
    % resolved = ana.fs.alias.collapse(path, Aliases=aliases) uses the
    % supplied aliases instead of the session aliases. Aliases are
    % provided as a struct or ana.type.dict mapping alias names to cell
    % arrays of locations. An empty value selects the session aliases.
    %
    % See: ana.fs.alias.expand

    arguments (Input)
        path ana.fs.path        % The path to collapse.
        options.Aliases = []    % Aliases (internally used for unit tests).
    end
    
    if isempty(options.Aliases)
        aliases = ana.session().Aliases;
    else
        aliases = options.Aliases;
    end
    assert(isstruct(aliases) || isa(aliases,'ana.type.dict'), "Inavlid aliases type.")

    if isstruct(aliases)
        names = string(fieldnames(aliases));
    else
        names = fieldnames(aliases);
    end

    found = true;
    resolved = path;
    while found
        [resolved,found] = collapse_helper(resolved,names,aliases);
    end
end

function [res,found] = collapse_helper(path,names,aliases)
    for k = 1:numel(names)
        name = names(k);
        alias = aliases.(name);

        for l = 1:numel(alias)
            location = ana.fs.path(alias{l});
    
            n = numel(location);
            found = (n <= numel(path)) && all(location == path(1:n));
            if found
                if numel(path) > n
                    res = ("{"+name+"}") / path(n+1:end);
                else
                    res = ana.fs.path("{"+name+"}");
                end
                res.Category = ana.fs.category.local;
                % (collapsed paths are always represented as local, 
                % they will inherit the category on expansion!)
                return
            end
        end
    end
    found = false;
    res = path;
end