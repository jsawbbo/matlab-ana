classdef searchpath < matlab.mixin.indexing.RedefinesBrace & matlab.mixin.indexing.RedefinesParen
    %ana.fs.searchpath      Ordered list of file-system search locations.
    %
    % Construct a search path from individual locations or cell arrays of
    % locations. Entries are stored as ana.fs.path instances.
    %
    % Brace indexing accesses individual entries; assignment to an entry
    % converts the supplied location to ana.fs.path. Parentheses indexing
    % is not supported.
    %
    % The find() method appends a relative path to each search location
    % in order and returns the first existing file or directory, or [].
    %
    % Example:
    %   sp = ana.fs.searchpath("/media/user/disk", "/home/user");
    %   sp{end+1} = "/tmp";
    %   f = sp.find("notes.txt");
    %
    % See also: ana.fs.path, ana.fs.find

    properties
        Paths = {};
    end

    methods (Static)
        function out = empty()
            out = ana.fs.searchpath();
        end
    end
    
    methods
        function varargout = size(obj,varargin)
            [varargout{1:nargout}] = size(obj.Paths,varargin{:});
        end

        function cat(~,~)
            error("ANA:runtime","Parentheses indexing is not supported.");
        end
    end

    methods (Access=protected)
        function varargout = braceReference(obj,indexOp)
            [varargout{1:nargout}] = obj.Paths.(indexOp);
        end

        function obj = braceAssign(obj,indexOp,varargin)
            if isscalar(indexOp)
                [obj.Paths.(indexOp)] = ana.fs.path(varargin{:});
                return;
            else
            end
        end

        function n = braceListLength(obj,indexOp,indexContext)
            n = listLength(obj.Paths,indexOp,indexContext);
        end

        function parenReference(~,~)
            error("ANA:runtime","Parentheses indexing is not supported.");
        end

        function parenAssign(~,~,~)
            error("ANA:runtime","Parentheses indexing is not supported.");
        end

        function n = parenListLength(~,~,~)
            n = 1;
        end

        function parenDelete(~,~)
            error("ANA:runtime","Parentheses indexing is not supported.");
        end
    end

    methods
        function obj = searchpath(varargin)
            %SEARCHPATH     Construct an instance of this class.
            %
            arguments (Repeating)
                varargin
            end

            for i = 1:nargin
                v = varargin{i};

                if iscell(v)
                    v = cellfun(@(p) ana.fs.path(string(p)),v,'UniformOutput',false);
                else
                    v = {ana.fs.path(string(v))};
                end

                obj.Paths = [obj.Paths;v];
            end
        end

        function res = find(obj,path)
            %FIND       Return the first existing file or directory.
            %
            % Supply a relative path to append to each search location.
            % Returns an ana.fs.path instance, or [] if no match exists.
            %
            arguments
                obj ana.fs.searchpath
                path
            end

            if iscell(path)
                res = cell(size(path));
                for i = 1:numel(path)
                    res{i} = obj.find(path{i});
                end
            else
                path = ana.fs.path(path);

                for i = 1:numel(obj.Paths)
                    p = obj.Paths{i} / path;
                    if isfile(p) || isfolder(p)
                        res = p;
                        return;
                    end
                end

                res = [];
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
