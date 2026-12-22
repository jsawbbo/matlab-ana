function res = exception2string(e)
    %EXCEPTION2STRING Format an exception and its causes as readable text.
    %
    %   Includes the identifier and first stack frame, when available.
    %   Source paths are relative to the longest matching MATLAB path
    %   entry, when one exists. Causes are included recursively.
    %
    arguments
        e (1,1) MException
    end

    res = string(e.message) + newline + "[" + string(e.identifier) + "]";
    if ~isempty(e.stack)
        frame = e.stack(1);
        file = string(frame.file);
        dirs = split(string(path()),pathsep);
        dirs = dirs(strlength(dirs)>0);
        dirs = dirs(startsWith(file,dirs + filesep));
        res = res + newline + "in" + newline + ...
            "   function: " + string(frame.name);
        if ~isempty(dirs)
            [~,idx] = max(strlength(dirs));
            root = dirs(idx);
            file = extractAfter(file,strlength(root)+1);
            res = res + newline + "       path: " + root;
        end
        res = res + newline + "       file: " + file + ...
            newline + "       line: " + string(frame.line);
    end

    for k = 1:numel(e.cause)
        res = res + newline + "Caused by:" + newline + ...
            ana.string.exception2string(e.cause{k});
    end
end
