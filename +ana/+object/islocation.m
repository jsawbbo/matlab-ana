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
    %   A location must represent a single, nonempty entity. Scheme-less
    %   URLs and file URLs are subject to the filesystem path restrictions.
    %   Network shares are also subject to these restrictions.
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

    % Paths have component-based size semantics, not object-array semantics.
    if (isstring(value) || isa(value,'ana.type.url') || ...
            isa(value,'ana.type.urn')) && ~isscalar(value)
        valid = false;
        emsg = "Location must specify a single path, URL or URN.";
        eid = "ANA:Object:InvalidLocation";
        return
    elseif ischar(value) && ~isempty(value) && ~isrow(value)
        valid = false;
        emsg = "Location must specify a single path, URL or URN.";
        eid = "ANA:Object:InvalidLocation";
        return
    end

    try
        switch class(value)
            case 'ana.type.urn'
                % good
            case 'ana.type.url'
                if ~isempty(value)
                    if ana.util.strempty(value.Scheme)
                        value = ana.fs.path(value.Path);
                    elseif strcmpi(value.Scheme,"file")
                        if ana.util.strempty(value.Host) || strcmpi(value.Host,"localhost")
                            value = ana.fs.path(value.Path);
                        else
                            value = ana.fs.path("//" + value.Host + "/" + value.Path);
                        end
                    elseif strcmpi(value.Scheme,"share")
                        value = ana.fs.path("//" + value.Host + "/" + value.Path);
                    end
                    if isa(value,'ana.fs.path')
                        [valid,emsg,eid] = ana.object.islocation(value, ...
                            AllowResolved=options.AllowResolved);
                    end
                end
            case 'ana.fs.path'
                if ~isempty(value) && ~value.isalias()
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
                value = string(value);
                if ismissing(value) || strlength(value) == 0
                    valid = false;
                    emsg = "Empty or missing locations are disallowed.";
                    eid = "ANA:Object:InvalidLocation";
                    return
                end

                if startsWith(value,"urn:",IgnoreCase=true)
                    value = ana.type.urn(value);
                elseif ~isempty(regexp(value, ...
                        '^[a-zA-Z][a-zA-Z0-9+.-]+:', 'once'))
                    value = ana.type.url(value);
                else
                    value = ana.fs.path(value);
                end

                [valid,emsg,eid] = ana.object.islocation(value, ...
                    AllowResolved=options.AllowResolved);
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
    catch me
        valid = false;
        emsg = me.message;
        eid = me.identifier;
        if isempty(eid)
            eid = "ANA:Object:InvalidLocation";
        end
    end
end
