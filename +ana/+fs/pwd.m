function res = pwd()
    %ana.fs.pwd     Return the current working directory.
    %
    % Returns the absolute working directory as an ana.fs.path instance.
    % See also: ana.fs.path
    res = ana.fs.path(pwd());
end