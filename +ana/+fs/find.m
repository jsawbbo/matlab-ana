function res = find(path,pattern,options)
    %ana.fs.find        Find files by name in a directory tree.
    %
    % Syntax:
    %   items = ana.fs.find(path, pattern)
    %   items = ana.fs.find(path, pattern, Depth=number)
    %
    % Search the directory identified by path for files whose names match
    % the regular expression pattern. The starting path is resolved before
    % listing its contents. Directory names are not matched.
    %
    % Depth controls traversal: 1 searches the starting directory only,
    % 2 also searches its immediate subdirectories, and Inf (default)
    % permits unrestricted recursion.
    %
    % Returns a column cell array of ana.fs.path instances, empty if no
    % matching files are found.
    %
    % See also: ana.fs.searchpath.find, ana.fs.path

    arguments (Input)
        path (1,:)
        pattern (1,:)
        options.Depth = Inf
    end

    path = ana.fs.path(path);
    res = cell(0,1);
    
    list = dir(+path);
    for i = 1:numel(list)
        item = list(i);
        switch(item.name)
            case {'.','..'}
            otherwise
                cur = path / item.name;
                if item.isdir
                    if options.Depth > 1
                        found = ana.fs.find(cur, pattern, Depth=options.Depth-1);
                        res = [res(:);found(:)];
                    end
                else
                    if regexp(item.name,pattern)
                        res = [res(:);{cur}];
                    end
                end
        end
    end
end