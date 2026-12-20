function [valid,emsg,eid] = islocation(value,options)
    %ana.object.islocation      Check if 'value' qualifies as a location in object terms.
    %
    % FIXME
    %
    arguments
        value 
        options.AllowResolved (1,1) logical = false 
    end

    valid = true;
    emsg = [];
    eid = [];

    switch (class(value))
        case {'ana.type.url','ana.type.urn'}
            % good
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
