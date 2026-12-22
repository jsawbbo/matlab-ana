classdef writer < handle
    %ana.io.writer Write formatted text to a buffer or file.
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
    %       w.indent(+1);
    %       w.putln("count = %d", 3);
    %       w.indent(-1);
    %       text = string(w);
    %
    %   See also sprintf, fprintf, newline.

    properties
        UserData                % User data.
    end

    properties(SetAccess = protected)
        Tag = []                % Identification tag.
        Data = strings(1,0)     % Content buffer (in string mode).
        Level = 0               % Indentation level (if applicable).
        Indentation = 0         % Indentation (number of spaces per indentation level).
    end

    properties(Access=private)
        File_ = []
        FileManaged_ = false

        Callback_ = []

        AtLineStart_ = true
        Suspend_ = 0
    end

    methods(Access = private)
        function store(obj, text)
            text = string(text);
            if ~ana.string.hastext(text)
                return
            end
        
            if obj.Indentation > 0 && obj.Level > 0
                prefix = pad("", obj.Indentation * obj.Level);
                lines = strsplit(text, '\n', CollapseDelimiters=false);
        
                for k = 1:numel(lines)
                    line = "";
                    if obj.AtLineStart_ && ana.string.hastext(lines(k))
                        line = string(prefix);
                    end
        
                    line = line + string(lines(k));
        
                    if k < numel(lines)
                        line = line + string(newline);
                        obj.AtLineStart_ = true;
                    elseif ana.string.hastext(lines(k))
                        obj.AtLineStart_ = false;
                    end

                    obj.Data(end+1) = line;
                end
            else
                obj.Data(end+1) = string(text);
                obj.AtLineStart_ = endsWith(text, newline);
            end

            obj.emit();
        end
        
        function emit(obj, force)
            arguments
                obj ana.io.writer
                force = false
            end

            if isempty(obj.Data) || (isempty(obj.File_) && isempty(obj.Callback_))
                return
            end

            if obj.Suspend_ > 0 && ~force
                return
            end

            text = string(obj);
            obj.Data = strings(1,0);

            if ~isempty(obj.File_)
                fprintf(obj.File_, '%s', text);
            else
                obj.Callback_(text);
            end
        end
    end

    methods
        function obj = writer(location, permission, options)
            %WRITER     Construct an instance of this class.
            %   
            % Syntax:
            %     obj = ana.io.writer()
            %     obj = ana.io.writer(fileID)
            %     obj = ana.io.writer("stdout")
            %     obj = ana.io.writer("stderr")
            %     obj = ana.io.writer("filename")
            %     obj = ana.io.writer("filename", "a")
            %     obj = ana.io.writer(@(text))
            %     obj = ana.io.writer(__, options...)
            %
            % Options:
            %     Tag           User supplied tag (allows find by tag).
            %     Indentation   Number of spaces per indentation level. 
            %                   Allowed values are:
            %                       0       Indentation is disabled (default).
            %                       2-8     Two to eight spaces.
            %
            arguments
                location = []
                permission = "w";

                options.Tag string {mustBeScalarOrEmpty} = []
                options.Indentation (1,1) double {mustBeMember(options.Indentation, [0, 2:8])} = 0
            end

            obj.Tag = options.Tag;
            obj.Indentation = options.Indentation;

            if isempty(location)
            elseif isnumeric(location)
                obj.File_ = location;
            elseif ischar(location) || isstring(location) || isa(ana.fs.path)
                location = string(location);
                switch (location)
                    case "stdout"
                        obj.File_ = 1;
                    case "stderr"
                        obj.File_ = 2;
                    otherwise
                        [obj.File_,emsg] = fopen(location, permission);
                        if obj.File_ < 0
                            ana.log.error("Could not open file '%s' for writing (ana.io.writer).", string(location))
                            error("ANA:IOWriter:InvalidFile", "%s", emsg);
                        end

                        obj.FileManaged_ = true;
                end
            elseif isa(location, 'function_handle')
                obj.Callback_ = location;
            else
                error("ANA:IOWriter:InvalidArguments", "Location argument can be [], file-id, or a filename.")
            end
        end

        function delete(obj)
            %DELETE     Destroy writer and close associated file if managed.
            %
            if obj.Suspend_ > 0
                warning("ANA:IOWriter:InvalidSuspend", "Imbalance suspend (missing 'resume()'?).")
            end

            obj.emit(true);

            if ~isempty(obj.File_) && obj.FileManaged_
                fclose(obj.File_);
                obj.File_ = [];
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
            obj.store(text);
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
                obj.store(newline);
            else
                text = sprintf(varargin{:});
                obj.store(string(text) + newline);
            end
        end

        function obj = ensureln(obj)
            %ENSURELN   Add a newline if not a line start.
            %
            arguments
                obj ana.io.writer
            end

            if ~obj.AtLineStart_ 
                obj.Data(end+1) = string(newline);
                obj.AtLineStart_ = true;

                obj.emit();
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

        function [varargout] = suspend(obj)
            %SUSPEND    Suspend output delivery and buffer subsequent writes.
            % 
            % FIXME
            %
            arguments
                obj ana.io.writer
            end

            obj.Suspend_ = obj.Suspend_ + 1;
            if nargout > 0
                varargout{1} = onCleanup(@() obj.resume());
            end
        end

        function resume(obj)
            %RESUME     Deliver buffered output and resume normal writing.
            % 
            % FIXME
            %
            arguments
                obj ana.io.writer
            end

            if obj.Suspend_ == 0
                error("ANA:IOWriter:InvalidNesting", ...
                    "Message delivery was already resumed (missing 'suspend()'?).")
            end

            obj.Suspend_ = obj.Suspend_ - 1;

            if obj.Suspend_ == 0
                % FIXME
            end
        end

        function res = string(obj)
            %STRING     Get content as string (if applicable).
            %
            arguments
                obj ana.io.writer
            end

            if isempty(obj.Data)
                res = "";
            else
                res = join(obj.Data, "");
            end
        end
    end
end
