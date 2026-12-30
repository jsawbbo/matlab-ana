function id = typeid(value)
    %ana.config.typeid      Infer configuration type from a MATLAB value.
    %
    %   Returns the type identifier corresponding to the supplied value
    %   according to the type system of ana.config.
    %
    %   Recognized type identifiers are:
    %
    %       logical     Logical values.
    %       integral    Integer values (MATLAB integer classes).
    %       numeric     Other numeric values.
    %       string      Character arrays and strings.
    %       path        ana.fs.path instances.
    %       url         ana.type.url instances.
    %       urn         ana.type.urn instances.
    %       datetime    MATLAB datetime and ana.type.datetime instances.
    %       uuid        ana.type.uuid instances.
    %       unit        ana.units.unit instances.
    %       quantity    ana.units.quantity instances.
    %       *           Empty numeric arrays (unspecified type).
    %
    %   Returns an empty array ([]) if the value is of an unsupported type.
    %
    
    if islogical(value)
        id = "logical";
    elseif isnumeric(value)
        if isempty(value)
            id = "*";
        elseif isinteger(value)
            id = "integral";
        else
            id = "numeric";
        end
    elseif ischar(value) || isstring(value)
        id = "string";
    elseif isa(value,"ana.fs.path")
        id = "path";
    elseif isa(value,"ana.type.url")
        id = "url";
    elseif isa(value,"ana.type.urn")
        id = "urn";
    elseif isa(value,"ana.units.quantity")
        id = "quantity";
    elseif isa(value,"ana.units.unit")
        id = "unit";
    elseif isa(value,"datetime") || isa(value,"ana.type.datetime")
        id = "datetime";
    elseif isa(value,"ana.type.uuid")
        id = "uuid";
    else
        id = [];
    end
end
