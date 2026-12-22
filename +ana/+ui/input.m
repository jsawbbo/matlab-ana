classdef input < handle
    %ana.ui.input       Figure-level mouse and keyboard input dispatcher.
    %
    % Syntax:
    %   dispatcher = ana.ui.input(handle,event,callback)
    %   dispatcher = ana.ui.input(handle,event,callback,Name=Value,...)
    %
    % Registers a callback for a graphics object within a figure. The
    % dispatcher is shared by registrations within that figure and stored
    % in its application data. Installing it replaces the figure's window
    % mouse and keyboard callbacks; deletion restores those still owned
    % by the dispatcher. UserData is not modified.
    %
    % Callbacks receive three arguments: source, event and dispatcher.
    % Mouse events are routed using the hit object and its ancestors;
    % keyboard events are selected by event name.
    %
    % Event names (without the Window prefix):
    %   MouseMotion    Mouse movement.
    %   MousePress     Mouse button press.
    %   MouseRelease   Mouse button release.
    %   ScrollWheel    Mouse wheel movement.
    %   KeyPress       Key press.
    %   KeyRelease     Key release.
    %
    % Event matching uses the actual MATLAB event.EventName with the
    % Window prefix added to the registered name.
    %
    % Options:
    %   Auto       Remove a failing callback (default: true).
    %   Hover      Enable motion dispatch without a pressed button
    %              for this registration (default: false).
    %   Replace    Replace an existing registration for the same object
    %              and event (default: false).
    %
    % Button and Hit expose mouse state; Shift, Control and Alt expose
    % modifier state. Modifier key events update state rather than
    % invoking registered keyboard callbacks.
    %
    % clear() removes registrations but leaves the dispatcher installed.
    % unregister(handle) removes registrations for the specified object.
    % Mouse release is routed using the last recorded hit object.
    %
    properties (SetAccess = protected)
        Button = []                             % Mouse button currently pressed.
        Hit = []                                % Object under the mouse pointer.
                                                % Note: this is only updated when a mouse event occurs.

        % Modifier keys:
        Shift    (1,1) logical = false
        Control  (1,1) logical = false
        Alt      (1,1) logical = false
    end

    properties (Hidden, SetAccess = private)
        Figure (1,1) matlab.ui.Figure           % The figure we're dispatching input events for.
        Callbacks (1,:) struct = struct(...     % List of callbacks.
            handle={}, ...
            event={}, ...
            callback={},...
            auto={},...
            hover={})
        Hover = false                           % Handle mouse motion without button pressed.
    end

    properties (Constant, Access = private)
        AppDataKey = 'ANA_UI_Input'
    end

    properties (Access = private)
        PreviousCallbacks = struct()
        InstalledCallbacks = struct()
    end

    methods (Hidden)
        function dispatchMouseMotion(obj, src, event)
            if isempty(obj.Button) && ~obj.Hover
                return
            end

            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end
            
            obj.dispatchMouse(src,event);
        end

        function dispatchMousePress(obj, src, event)
            obj.Button = event.Source.SelectionType;

            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end

            obj.dispatchMouse(src,event);
        end

        function dispatchMouseRelease(obj, src, event)
            obj.Button = [];

            obj.dispatchMouse(src,event);
        end

        function dispatchMouseScroll(obj, src, event)
            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end

            obj.dispatchMouse(src,event);
        end

        function dispatchKeyPress(obj, src, event)
            switch event.Key
                case 'shift'
                    obj.Shift = true;
                case 'control'
                    obj.Control = true;
                case 'alt'
                    obj.Alt = true;
                % case 'escape'
                otherwise
                    obj.dispatchKey(src,event);
            end
        end

        function dispatchKeyRelease(obj, src, event)
            switch event.Key
                case 'shift'
                    obj.Shift = false;
                case 'control'
                    obj.Control = false;
                case 'alt'
                    obj.Alt = false;
                % case 'escape'
                otherwise
                    obj.dispatchKey(src,event);
            end
        end

        function dispatchMouse(obj, src, event)
            handle = obj.Hit;
            if isempty(handle)
                return
            end

            % Find the nearest ancestor with an eligible registration.
            while ~isempty(handle)
                idx = find([obj.Callbacks(:).handle] == handle & ...
                    [obj.Callbacks(:).event] == event.EventName);
                if strcmp(event.EventName, 'WindowMouseMotion') && isempty(obj.Button)
                    idx = idx([obj.Callbacks(idx).hover]);
                end
                if ~isempty(idx)
                    obj.invoke(obj.Callbacks(idx(1)),src,event);
                    return
                end
                if ~isprop(handle,"Parent")
                    return
                end
                handle = handle.Parent;
            end
        end
    end

    methods (Access = private)
        function dispatchKey(obj,src,event)
            % Snapshot registrations so removal does not shift indices.
            callbacks = obj.Callbacks([obj.Callbacks(:).event] == event.EventName);
            for k = 1:numel(callbacks)
                if ~isvalid(obj)
                    return
                end
                obj.invoke(callbacks(k),src,event);
            end
        end

        function invoke(obj,entry,src,event)
            % A preceding callback may have removed this registration.
            if ~isvalid(entry.handle)
                obj.removeEntry(entry);
                return
            end
            idx = obj.findEntry(entry);
            if isempty(idx)
                return
            end
            try
                entry.callback(src,event,obj);
            catch me
                if entry.auto
                    if isvalid(obj)
                        obj.removeEntry(entry);
                    end
                else
                    warning('Callback execution failed: %s', me.message);
                end
            end
        end

        function idx = findEntry(obj,entry)
            idx = find(arrayfun(@(item) isequal(item,entry),obj.Callbacks));
        end

        function removeEntry(obj,entry)
            obj.Callbacks(obj.findEntry(entry)) = [];
            obj.Hover = any([obj.Callbacks(:).hover]);
        end
    end

    methods
        function obj = input(handle, event, callback, options)
            %INPUT          Install or reuse a figure dispatcher and register a callback.
            %
            arguments
                handle (1,1) matlab.graphics.Graphics
                event (1,1) string {mustBeMember(event,["MouseMotion","MousePress","MouseRelease","ScrollWheel","KeyPress","KeyRelease"])}
                callback (1,1) function_handle
                options.Auto (1,1) {mustBeNumericOrLogical} = true
                options.Hover (1,1) {mustBeNumericOrLogical} = false
                options.Replace (1,1) {mustBeNumericOrLogical} = false
            end

            % find associated figure window, install input handler
            fig = ancestor(handle,'figure');
            if isempty(fig)
                % During loading of apps in the App Designer the setup() function of 
                % the components are called. To avoid the warning, use
                %
                %     if isempty(ancestor(comp,'figure'))
                %         return
                %     end
                %
                % before.
                warning("ANA:UiInput:NoFigure", "No associated figure window found.")
                return
            end
            
            key = ana.ui.input.AppDataKey;
            existing = [];
            if isappdata(fig,key)
                existing = getappdata(fig,key);
            end
            if isa(existing,'ana.ui.input') && isscalar(existing) && isvalid(existing)
                obj = existing;
            else
                obj.Figure = fig;
                obj.InstalledCallbacks = struct( ...
                    WindowButtonDownFcn=@obj.dispatchMousePress, ...
                    WindowButtonUpFcn=@obj.dispatchMouseRelease, ...
                    WindowButtonMotionFcn=@obj.dispatchMouseMotion, ...
                    WindowScrollWheelFcn=@obj.dispatchMouseScroll, ...
                    WindowKeyPressFcn=@obj.dispatchKeyPress, ...
                    WindowKeyReleaseFcn=@obj.dispatchKeyRelease);
                fields = fieldnames(obj.InstalledCallbacks);
                for k = 1:numel(fields)
                    field = fields{k};
                    obj.PreviousCallbacks.(field) = fig.(field);
                end
                setappdata(fig,key,obj);
                for k = 1:numel(fields)
                    field = fields{k};
                    fig.(field) = obj.InstalledCallbacks.(field);
                end
            end

            % sanity check
            idx = find([obj.Callbacks(:).handle] == handle);
            if ~isempty(idx)
                cur = find([obj.Callbacks(idx).event] == "Window"+event);
                if ~isempty(cur) 
                    if options.Replace
                        idx = idx(cur);
                        obj.Callbacks(idx) = [];
                    else
                        error("Callback for '%s' for given handle already installed.", event);
                    end
                end
            end

            % book keeping
            obj.Callbacks(end+1) = struct(...
                handle=handle,...
                event="Window"+event,...
                callback=callback,...
                auto=options.Auto,...
                hover=options.Hover);
            obj.Hover = any([obj.Callbacks(:).hover]);
        end

        function clear(obj)
            %CLEAR    Remove registrations and disable hover dispatch.
            %
            obj.Callbacks = struct(handle={},event={},callback={},auto={},hover={});
            obj.Hover = false;
        end        

        function delete(obj)
            %DELETE Detach dispatcher and restore previous window callbacks.
            %
            if isempty(obj.Figure) || ~isvalid(obj.Figure)
                return
            end

            fig = obj.Figure;
            key = ana.ui.input.AppDataKey;
            if ~isappdata(fig,key) || ~isequal(getappdata(fig,key),obj)
                return
            end
            rmappdata(fig,key);

            fields = fieldnames(obj.InstalledCallbacks);
            for k = 1:numel(fields)
                field = fields{k};
                if isequal(fig.(field),obj.InstalledCallbacks.(field))
                    fig.(field) = obj.PreviousCallbacks.(field);
                end
            end
        end
    end

    methods (Static)
        function unregister(handle)
            %UNREGISTER     Remove registrations for a graphics handle.
            %
            fig = ancestor(handle,'figure');
            if isempty(fig)
                return
            end

            key = ana.ui.input.AppDataKey;
            if ~isappdata(fig,key)
                return
            end
            obj = getappdata(fig,key);
            if ~isa(obj, 'ana.ui.input') || ~isscalar(obj) || ~isvalid(obj)
                return
            end
            
            obj.Callbacks = obj.Callbacks([obj.Callbacks(:).handle] ~= handle);
            obj.Hover = any([obj.Callbacks(:).hover]);
        end
    end
end
