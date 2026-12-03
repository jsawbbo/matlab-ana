classdef writer < handle
    %ana.io.writer      Generic text writer.
    %
    % This class facilitates formatted and structured text writing to
    % a file or a string.
    %   

    properties(SetAccess = protected)
        Data = []
        FileID = []
        Level = []
    end

    properties
        Indentation         % Indentation (number of spaces per level).
    end

    methods
        function obj = writer(options)
            %WRITER     Construct an instance of this class.
            %   
            arguments
                options.File (1,1) string = ''
                options.Append {mustBeNumericOrLogical} = []
                options.Create {mustBeNumericOrLogical} = []
            end
        end

        function nbytes = printf(obj, varargin)
            %PRINTF     Emit formatted text.
            %
            % FIXME
            % 

            if isempty(obj.FileID)
                text = sprintf(varargin{:});
                obj.Data = [obj.Data, text];
                nbytes = strlength(text);
            else
                nbytes = fprintf(obj.FileID, varargin{:});
            end
        end
    end
end