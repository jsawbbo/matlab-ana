classdef writer < handle
    %ana.io.writer      Generic text writer.
    %
    % This class facilitates formatted and structured text writing to
    % a file or a string.
    %   

    properties(SetAccess = protected)
        Data = strings(1,0)     % Content buffer (with files only the last line).
        FileID = []             % The file ID for writing.
        Level = 0               % Indentation level (if applicable).
    end

    properties
        Indentation (1,1) double ...
            {mustBeInteger, mustBeNonnegative} = 0
                                % Indentation (number of spaces per level).
    end

    properties(Access = private)
        AtLineStart_ = true
    end

    methods(Hidden)
        function emit(obj, text, indentation)
            text = string(text);
            if strlength(text) == 0
                return
            end
        
            if indentation > 0 && obj.Level > 0
                prefix = pad("", indentation * obj.Level);
                lines = strsplit(text, '\n', CollapseDelimiters=false);
        
                for k = 1:numel(lines)
                    if obj.AtLineStart_ && strlength(lines(k)) > 0
                        obj.emit_(prefix);
                    end
        
                    obj.emit_(lines(k));
        
                    if k < numel(lines)
                        obj.emit_(newline);
                        obj.AtLineStart_ = true;
                    elseif strlength(lines(k)) > 0
                        obj.AtLineStart_ = false;
                    end
                end
            else
                obj.emit_(text);
                obj.AtLineStart_ = endsWith(text, newline);
            end
        end
        
        function emit_(obj, text)
            if isempty(obj.FileID)
                obj.Data(end+1) = string(text);
            else
                fprintf(obj.FileID, '%s', text);
            end
        end
    end

    methods
        function obj = writer(options)
            %WRITER     Construct an instance of this class.
            %   
            arguments
                options.File (1,1) string = ''
                options.Append {mustBeNumericOrLogical} = false
                options.Indentation (1,1) double {mustBeMember(options.Indentation, 0:9)} = 0
            end

            obj.Indentation = options.Indentation;

            if ~ana.util.strempty(options.File)
                if options.Append
                    permission = 'a';
                else
                    permission = 'w';
                end

                [obj.FileID,emsg] = fopen(options.File, permission);

                if obj.FileID < 0
                    ana.log.error("Could not open file '%s' for writing (ana.io.writer).", options.File)
                    error("ANA:IOWriter:InvalidFile", emsg);
                end
            end
        end

        function delete(obj)
            %DELETE     Deconstruct an instance of this class.
            %
            if ~isempty(obj.FileID) && obj.FileID > 0
                fclose(obj.FileID);
                obj.FileID = [];
            end
        end        

        function obj = put(obj, varargin)
            %PUT        Write formatted string.
            %
            arguments
                obj ana.io.writer
            end
            arguments (Repeating)
                varargin
            end

            text = sprintf(varargin{:});
            obj.emit(text,obj.Indentation);
        end

        function obj = putln(obj, varargin)
            %PUTLN      Write formatted string and add a newline.
            %
            arguments
                obj ana.io.writer
            end
            arguments (Repeating)
                varargin
            end

            if nargin > 0
                text = sprintf(varargin{:});
                obj.emit(text + newline,obj.Indentation);
            else
                obj.emit(newline,obj.Indentation);
            end
        end

        function obj = indent(obj, delta)
            %INDENT     Change indentation level.
            %
            arguments
                obj ana.io.writer
                delta (1,1) double {mustBeInteger}
            end

            obj.Level = max(0, obj.Level + delta);
        end

        function res = string(obj)
            %STRING     Get content as string (if applicable).
            %
            res = join(obj.Data, "");
        end        
    end
end