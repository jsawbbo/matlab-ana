classdef writer < handle
    %ana.io.writer Write formatted text to a string, file or callback.
    %
    %   w = ana.io.writer() or ana.io.writer([]) buffers text in memory.
    %   string(w) returns the buffered text.
    %
    %   w = ana.io.writer(location, permission, Name=Value,...) selects
    %   an output destination. Location may be a filename, ana.fs.path,
    %   an open file identifier, "stdout", "stderr", or a function handle.
    %   Permission defaults to "w"; use "a" to append to a file.
    %   Only files opened by the writer are closed on deletion.
    %   A callback receives one formatted string per delivery.
    %
    %   put(format,...) writes text formatted by ana.string.sprintf (%! for exceptions).
    %   putln(format,...) additionally writes a newline.
    %   putln() writes a newline; ensureln() does so only if needed.
    %   indent(delta) changes the indentation level (minimum zero).
    %   These four methods return the writer for chaining.
    %
    %   Indentation accepts 0 (default) or 2-8 spaces per level.
    %   Level starts at zero. Nonempty lines are indented at line start.
    %   Newlines use LF. In append mode the writer assumes the file is
    %   empty or ends with a newline.
    %
    %   suspend() buffers subsequent output. Nested suspensions require
    %   matching resume() calls; the outermost resume delivers the buffer.
    %   guard = w.suspend() returns an onCleanup object that resumes
    %   delivery when destroyed. Do not also resume that suspension manually.
    %   string(w) returns pending text for external destinations, or all
    %   accumulated text for an in-memory writer.
    %
    %   Example:
    %       w = ana.io.writer(Indentation=2);
    %       w.putln("results").indent(+1).putln("count = %d",3);
    %       text = string(w);
    %
    %   See also sprintf, fprintf, onCleanup.
    
    properties
        UserData                        % User data.
    end

    properties(SetAccess = protected)
        Tag string = strings(1,0)       % Identification tag.
        Data = strings(1,0)             % Content buffer (in string mode).
        Level = 0                       % Indentation level (if applicable).
        Indentation = 0                 % Indentation (number of spaces per indentation level).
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

            if ~isempty(obj.File_)
                fprintf(obj.File_, '%s', text);
            else
                obj.Callback_(text);
            end

            obj.Data = strings(1,0);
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
            %     obj = ana.io.writer(@callback)
            %     obj = ana.io.writer(__, options...)
            %
            % Options:
            %     Tag           User supplied identification tag.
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
            elseif ischar(location) || isstring(location) || isa(location, 'ana.fs.path')
                location = string(location);
                switch (location)
                    case "stdout"
                        obj.File_ = 1;
                    case "stderr"
                        obj.File_ = 2;
                    otherwise
                        [obj.File_,emsg] = fopen(location, permission);
                        if obj.File_ < 0
                            error("ANA:IOWriter:InvalidFile", "%s", emsg);
                        end

                        obj.FileManaged_ = true;
                end
            elseif isa(location, 'function_handle')
                obj.Callback_ = location;
            else
                error("ANA:IOWriter:InvalidArguments", "Location must be [], a file identifier, filename, path or callback.")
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

            text = ana.string.sprintf(varargin{:});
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
                text = ana.string.sprintf(varargin{:});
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
            % Syntax:
            %    obj.suspend();
            %    guard = obj.suspend();
            % 
            % An optional onCleanup guard resumes delivery on destruction.
            %
            % See also: ana.io.writer.resume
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
            % Only the outermost resume delivers pending output.
            %
            % Note: Do not manually resume a suspension managed by an
            % onCleanup guard.
            %
            % See also: ana.io.writer.suspend
            arguments
                obj ana.io.writer
            end

            if obj.Suspend_ == 0
                error("ANA:IOWriter:InvalidNesting", ...
                    "Message delivery was already resumed (missing 'suspend()'?).")
            end

            obj.Suspend_ = obj.Suspend_ - 1;

            if obj.Suspend_ == 0
                obj.emit();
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

        function clear(obj)
            %CLEAR      Clear buffer (if applicable).
            %
            arguments
                obj ana.io.writer
            end

            if ~isempty(obj.File_) || ~isempty(obj.Callback_)
                return
            end

            obj.Data = strings(1,0);
            obj.AtLineStart_ = true;
        end
    end
end
