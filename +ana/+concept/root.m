function res = root(obj,options)
    %ana.concept.root   Get the root object of a linked tree.
    %
    %   Traverse the hierarchy of obj until an object without a
    %   parent is encountered.
    %
    %   Parent    Function handle returning the parent of an object.
    %             An empty return value indicates the absence of a
    %             parent. Defaults to calling the parent() method.
    %
    %   An empty input is returned unchanged.
    %
    %   Example:
    %       r = ana.concept.root(ax, Parent=@(h) h.Parent)
    %       % Returns the graphics root (groot).
    %
    arguments
        obj
        options.Parent (1,1) function_handle = @(instance) instance.parent()
    end

    res = obj;
    while ~isempty(res)
        parent = options.Parent(res);
        if isempty(parent)
            break
        end
        res = parent;
    end
end
