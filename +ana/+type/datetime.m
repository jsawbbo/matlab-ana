classdef datetime 
    %ana.type.datetime      MATLAB datetime wrapper with compact ISO 8601 text.
    %
    % The constructor defaults to the system time zone and locale.
    % Format, TimeZone and calendar components are exposed as properties.
    % Default output uses millisecond precision and a numeric time-zone offset:
    %   yyyyMMdd'T'HHmmss.SSS'Z'
    % or for TimeZone="UTC":
    %   yyyyMMdd'T'HHmmss.SSS'Z'
    %
    % Syntax:
    %   dt = ana.type.datetime()
    %   dt = ana.type.datetime(text)
    %   dt = ana.type.datetime(..., TimeZone="UTC")
    %
    % Constructor inputs are passed to MATLAB datetime, first attempting
    % a compact timestamp input format with nine fractional-second digits,
    % first with and then without a time zone, before falling back to
    % MATLAB's normal input handling. Input and output formats are independent.
    %
    % now() returns the current time in the system time zone.
    % utcNow() returns the current time in UTC.
    %
    % See also: datetime

    %% PROPERTIES
    properties (Hidden,Access = private)
        Value    % Underlying MATLAB datetime.
    end

    properties(Dependent)
        Format
        TimeZone
        Year
        Month
        Day
        Hour
        Minute
        Second
    end

    methods
        function res = get.Format(obj)
            res = obj.Value.Format;
        end

        function obj = set.Format(obj,value)
            obj.Value.Format = value;
        end

        function res = get.TimeZone(obj)
            res = obj.Value.TimeZone;
        end

        function obj = set.TimeZone(obj,value)
            obj.Value.TimeZone = value;
        end

        function res = get.Year(obj)
            res = obj.Value.Year;
        end

        function obj = set.Year(obj,value)
            obj.Value.Year = value;
        end

        function res = get.Month(obj)
            res = obj.Value.Month;
        end

        function obj = set.Month(obj,value)
            obj.Value.Month = value;
        end

        function res = get.Day(obj)
            res = obj.Value.Format;
        end

        function obj = set.Day(obj,value)
            obj.Value.Day = value;
        end

        function res = get.Hour(obj)
            res = obj.Value.Hour;
        end

        function obj = set.Hour(obj,value)
            obj.Value.Hour = value;
        end

        function res = get.Minute(obj)
            res = obj.Value.Minute;
        end

        function obj = set.Minute(obj,value)
            obj.Value.Minute = value;
        end

        function res = get.Second(obj)
            res = obj.Value.Second;
        end

        function obj = set.Second(obj,value)
            obj.Value.Second = value;
        end
    end

    %% HELPER
    methods
        function disp(obj)
            disp(obj.Value)
        end

        function res = string(obj)
            res = string(obj.Value);
        end
    end

    %% STATIC
    methods (Static)
        function res = timezone()
            %TIMEZONE   Get system time-zone.
            persistent systz
            if isempty(systz)
                systz = datetime().SystemTimeZone;
            end
            res = systz;
        end

        function res = now()
            %NOW    Get current time.
            res = ana.type.datetime();
        end
        
        function res = utcNow()
            %UTCNOW    Get current UTC time.
            res = ana.type.datetime(TimeZone='UTC');
        end
    end
    
    %% PUBLIC
    methods
        function obj = datetime(varargin,options)
            %DATETIME   Construct a date and time.
            %
            % Format controls output formatting, Locale controls locale,
            % and TimeZone selects the time zone (default: system zone).
            % Output format defaults to yyyyMMdd'T'HHmmss.SSS'Z' for UTC,
            % yyyyMMdd'T'HHmmss.SSSZ otherwise.
            %
            arguments(Repeating)
                varargin
            end

            arguments
                options.Format (1,1) string {mustBeScalarOrEmpty} = []
                options.Locale (1,1) string = feature('locale').time
                options.TimeZone (1,1) string = ana.type.datetime.timezone()
            end

            if isempty(options.Format)
                if strcmp(options.TimeZone,"UTC")
                    options.Format = "yyyyMMdd'T'HHmmss.SSS'Z'";
                else
                    options.Format = "yyyyMMdd'T'HHmmss.SSSZ";
                end
            end

            if isempty(varargin)
                obj.Value = datetime(datetime(),Format=options.Format,TimeZone=options.TimeZone,Locale=options.Locale);
            else
                try
                    obj.Value = datetime(varargin{:},InputFormat="yyyyMMdd'T'HHmmss.SSSSSSSSSz",Format=options.Format,TimeZone=options.TimeZone);
                catch me
                    try
                        obj.Value = datetime(varargin{:},InputFormat="yyyyMMdd'T'HHmmss.SSSSSSSSS",Format=options.Format,TimeZone=options.TimeZone);                    
                    catch me
                        obj.Value = datetime(varargin{:},TimeZone=options.TimeZone,Locale=options.Locale);
                        obj.Value.Format = options.Format;
                    end
                end
            end
        end
        
    end
    
end