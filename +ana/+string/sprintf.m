function res = sprintf(fmt,varargin)
    %ana.string.sprintf Format text with additional exception conversion.
    %
    %   Supports native sprintf syntax and the additional %! conversion
    %   for a scalar MException. %%! produces literal text.
    %   Formats containing %! require one argument per conversion (plus
    %   scalar width/precision arguments for *), without format repetition.
    %   Numeric conversion arguments must be scalar; %s accepts text.
    %   Other formats are passed unchanged to MATLAB sprintf.
    %
    %   See also: sprintf, ana.string.exception2string

    if ~contains(fmt,'%!')
        res = builtin('sprintf',fmt,varargin{:});
        return
    end

    pattern = '%%|%!|%[-+ #0]*(?:\*|\d+)?(?:\.(?:\*|\d+))?[hlL]?[diouxXfFeEgGcs]';
    [starts,stops,tokens] = regexp(char(fmt),pattern,'start','end','match');
    if ~any(strcmp(tokens,'%!'))
        res = builtin('sprintf',fmt,varargin{:});
        return
    end

    % Walk conversions in argument order, preserving literal text.
    format = char(fmt);
    cursor = 1;
    arg = 1;
    for k = 1:numel(tokens)
        if contains(format(cursor:starts(k)-1),'%')
            error('ANA:String:InvalidFormat','Unsupported format conversion.');
        end
        cursor = stops(k)+1;
        token = tokens{k};
        if strcmp(token,'%%')
            continue
        end
        n = 1 + nnz(token == '*');
        if arg+n-1 > numel(varargin)
            error('ANA:String:InvalidFormat','Not enough format arguments.');
        end
        for j = arg:arg+n-2
            if ~isnumeric(varargin{j}) || ~isscalar(varargin{j})
                error('ANA:String:InvalidFormat','Width and precision must be scalar numeric arguments.');
            end
        end
        j = arg+n-1;
        value = varargin{j};
        if strcmp(token,'%!')
            if ~isa(value,'MException') || ~isscalar(value)
                error('ANA:String:InvalidException','%%! requires a scalar MException.');
            end
            varargin{j} = ana.string.exception2string(value);
            format(stops(k)) = 's';
        elseif token(end) == 's'
            if ~(ischar(value) && (isrow(value) || isempty(value))) && ...
                    ~(isstring(value) && isscalar(value))
                error('ANA:String:InvalidFormat','%%s requires scalar text in extended formats.');
            end
        elseif ~isscalar(value)
            error('ANA:String:InvalidFormat','Extended formats require scalar conversion arguments.');
        end
        arg = arg+n;
    end
    if contains(format(cursor:end),'%') || arg ~= numel(varargin)+1
        error('ANA:String:InvalidFormat','Unsupported format or argument count.');
    end
    if isstring(fmt)
        format = string(format);
    end
    res = builtin('sprintf',format,varargin{:});
end
