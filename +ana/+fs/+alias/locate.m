function resolved = locate(path,options)
    %ana.fs.alias.locate      Locate the first existing path for an alias.
    %
    % Syntax:
    %   resolved = ana.fs.alias.locate(path)
    %   resolved = ana.fs.alias.locate(path, Aliases=aliases)
    %
    % Expand the leading alias component of path using ana.fs.alias.expand
    % and check the resulting candidate paths for existence in expansion
    % order.
    %
    % Returns the first existing candidate as an ana.fs.path instance,
    % or [] if none exists, the alias is undeclared, or path does not
    % start with an alias.
    %
    % By default, aliases are obtained from ana.session().Aliases.
    % The Aliases option supplies an alternative mapping, as described
    % in ana.fs.alias.expand.
    %
    % See also: ana.fs.alias.expand, ana.fs.alias.collapse

    arguments 
        path ana.fs.path            % The alias path to locate.
        options.Aliases = []        % Aliases (internally used for unit tests).
    end
    
    if ~path.isalias()
        resolved = [];
        return
    end

    tmp = ana.fs.alias.expand(path,Aliases=options.Aliases);

    for k = 1:numel(tmp)
        if tmp{k}.exist()
            resolved = tmp{k};
            return
        end
    end

    %TODO: 
    %- if the Aliases contain "remote" storage, it might be cachable
    %- check if file is in cache...

    resolved = [];
end