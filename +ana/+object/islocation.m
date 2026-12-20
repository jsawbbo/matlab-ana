function [valid,emsg,eid] = islocation(value,options)
    %ana.object.islocation      Check whether a value qualifies as an object location.
    %
    %   valid = ana.object.islocation(value)
    %   [valid,emsg,eid] = ana.object.islocation(value)
    %   [...] = ana.object.islocation(value, AllowResolved=true)
    %
    %   A location may be an ana.fs.path, ana.type.url or ana.type.urn
    %   instance, or a textual representation thereof.
    %
    %   Filesystem paths must start with an alias unless AllowResolved
    %   is true (default: false), in which case absolute paths are also
    %   permitted. Relative filesystem paths are not permitted.
    %
    %   Text beginning with "urn:" (case insensitive) is parsed as a URN.
    %   Other text beginning with a scheme of at least two characters
    %   followed by a colon is parsed as a URL. Remaining text is parsed
    %   as a filesystem path. The minimum scheme length distinguishes
    %   URL schemes from Windows drive letters.
    %
    %   Empty locations are not permitted.
    %
    %   valid indicates whether the location is admissible. On failure,
    %   emsg and eid provide the error message and identifier; on success,
    %   both are empty.
    %
    %   Validation concerns the representation of a location only. It
    %   does not establish accessibility, existence, alias resolution,
    %   or the identity of the object at that location.
    %
    %   See also ana.fs.path, ana.type.url, ana.type.urn.
    %
    arguments
        value 
        options.AllowResolved (1,1) logical = false 
    end

    valid = true;
    emsg = [];
    eid = [];

    switch (class(value))
        case 'ana.type.urn'
            % good
        case 'ana.type.url'
            if isempty(obj.Scheme) || obj.Scheme == "file"
                [valid,emsg,eid] = ana.object.islocation(...
                    ana.fs.path(value.Path), ...
                    AllowResolved=options.AllowResolved);
            end
        case {'ana.fs.path'}
            if ~value.isalias()
                if ~value.isabsolute()
                    valid = false;
                    emsg = "Location cannot be a relative path.";
                    eid = "ANA:Object:InvalidLocation";
                elseif ~options.AllowResolved
                    valid = false;
                    emsg = "Location must start with an alias.";
                    eid = "ANA:Object:InvalidLocation";
                end
            end
        case {'char','string'}
            try
                value = string(value);
        
                if startsWith(value, "urn:", IgnoreCase=true)
                    value = ana.type.urn(value);
                elseif ~isempty(regexp(value, ...
                        '^[a-zA-Z][a-zA-Z0-9+.-]+:', 'once'))
                    value = ana.type.url(value);
                else
                    value = ana.fs.path(value);
                end
        
                [valid,emsg,eid] = ana.object.islocation(value, ...
                    AllowResolved=options.AllowResolved);
            catch me
                valid = false;
                emsg = me.message;
                eid = me.identifier;
            end
        otherwise
            valid = false;
            emsg = "Unrecognized type.";
            eid = "ANA:Object:InvalidLocation";
            return
    end

    if valid && isempty(value)
        valid = false;
        emsg = "Empty locations are disallowed.";
        eid = "ANA:Object:InvalidLocation";
    end
end
