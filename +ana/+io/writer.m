classdef writer < handle
    %ANA.IO.WRITER Write formatted text to a buffer or file.
    %
    %   w = ana.io.writer() buffers text in memory. string(w) returns the
    %   accumulated text. Data contains the buffered fragments.
    %
    %   w = ana.io.writer(File=filename) opens a file for writing and
    %   truncates any existing contents. Append=true adds to the existing
    %   file. The writer owns the open file identified by FileID.
    %   Use delete(w) to close it explicitly.
    %
    %   w.put(format, ...) writes text formatted by sprintf.
    %   w.putln(format, ...) writes formatted text followed by a newline.
    %   w.putln() writes only a newline. Separate calls to put can write
    %       successive parts of the same line.
    %   w.indent(+/-) changes the level of indentation of the following 
    %       text after the next newline.
    %
    %   The methods put(), putln() and indent() return the writer
    %   itself, allowing consecutive operations to be chained. Also,
    %   newlines are represented by LF (char(10)), independent of
    %   the operating system.
    %
    %   Set Indentation when constructing the writer. It accepts 0 (disabling
    %   indentation, default) or 2-8 spaces per level. Level starts at 0.
    %   w.indent(delta) changes Level by an integer amount, with a minimum
    %   of 0. Indentation is applied at the start of each nonempty line,
    %   including lines within a single call.
    %
    %   In append mode, the writer assumes the file is empty or ends with
    %   a newline. Otherwise, the first write continues the existing last
    %   line and can insert indentation there.
    %
    %   Example
    %       w = ana.io.writer(Indentation=2);
    %       w.putln("results");
    %       w.indent(1);
    %       w.putln("count = %d", 3);
    %       text = string(w);
    %
    %   See also sprintf, fprintf, newline.

    properties
        UserData
    end

    properties(SetAccess = protected)
        Data = strings(1,0)     % Content buffer (in string mode).
        FileID = []             % The file ID for writing.
        Level = 0               % Indentation level (if applicable).
        Indentation = 0         % Indentation (number of spaces per indentation level).
    end

    properties(Access = private)
        AtLineStart_ = true
    end

    methods(Access = private)
        function emit(obj, text)
            text = string(text);
            if ~ana.string.hastext(text)
                return
            end
        
            if obj.Indentation > 0 && obj.Level > 0
                prefix = pad("", obj.Indentation * obj.Level);
                lines = strsplit(text, '\n', CollapseDelimiters=false);
        
                for k = 1:numel(lines)
                    if obj.AtLineStart_ && ana.string.hastext(lines(k))
                        obj.emit_(prefix);
                    end
        
                    obj.emit_(lines(k));
        
                    if k < numel(lines)
                        obj.emit_(newline);
                        obj.AtLineStart_ = true;
                    elseif ana.string.hastext(lines(k))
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
            % Syntax:
            %     obj = ana.io.writer()
            %     obj = ana.io.writer(options...)
            %
            % Options:
            %     File          Output filename. If omitted, text is buffered in memory.
            %     FileID        The file-ID (such as 1 for standard output).
            %     Append        Append to an existing file instead of overwriting it.
            %     Indentation   Number of spaces per indentation level. 
            %                   Allowed values are:
            %                       0       Indentation is disabled (default).
            %                       2-8     Two to eight spaces.
            %
            % Note: 
            % In append-mode, the file is assumed to be either empty or terminated with a newline.
            % If this is not the case, indentation will happen in the middle of the last line.
            %
            arguments
                options.File (1,1) string = ''
                options.FileID (1,:) double = []
                options.Append (1,1) logical = false
                options.Indentation (1,1) double {mustBeMember(options.Indentation, [0, 2:8])} = 0
            end

            obj.Indentation = options.Indentation;

            if ana.string.hastext(options.File)
                if options.Append
                    permission = 'a';
                else
                    permission = 'w';
                end

                [obj.FileID,emsg] = fopen(options.File, permission);

                if obj.FileID < 0
                    ana.log.error("Could not open file '%s' for writing (ana.io.writer).", options.File)
                    error("ANA:IOWriter:InvalidFile", "%s", emsg);
                end
            elseif ~isempty(options.FileID)
                obj.FileID = options.FileID;
            end
        end

        function delete(obj)
            %DELETE     Destroy writer and close associated file.
            %
            if ~isempty(obj.FileID) && obj.FileID > 2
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
            obj.emit(text);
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

            if isempty(varargin)
                obj.emit(newline);
            else
                text = sprintf(varargin{:});
                obj.emit(string(text) + newline);
            end
        end

        function obj = ensureln(obj)
            %ENSURELN   Add a newline if not a line start.
            %
            if ~obj.AtLineStart_ 
                obj.emit_(newline);
                obj.AtLineStart_ = true;
            end
        end

        function obj = indent(obj, delta)
            %INDENT     Change indentation level.
            %
            % A positive delta increases the indentation level, while a
            % negative delta decreases it. The resulting level is
            % constrained to be nonnegative.
            %
            % Note: the authors recommend to explicitly use the plus sign 
            % for positive indentation.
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
            if isempty(obj.Data)
                res = "";
            else
                res = join(obj.Data, "");
            end
        end
    end
end
