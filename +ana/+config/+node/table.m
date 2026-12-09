classdef table < ana.config.node.sequence
    %ana.config.node.table      Representation of a sequence of records.
    %
    %   A table represents an ordered sequence of configuration records.
    %   Individual records are represented by dictionary nodes.
    %
    %   Unlike a list, which represents a sequence of values subject
    %   to a common element type constraint, a table represents a
    %   sequence of records that may conform to a common structural
    %   definition.
    %
    %   Parenthesis indexing returns a dictionary node for a single
    %   record and a cell array of dictionary nodes for a multiple
    %   or empty selection.
    %
    %   The get() method returns the contents of the records as
    %   MATLAB values.
    %
    %   Tables may be constructed and manipulated independently of
    %   a scheme. An associated scheme defines the common record
    %   structure and may impose additional constraints on individual
    %   records and the table itself.
    %
    % See also: ana.config.node.base, ana.config.node.dict,
    %           ana.config.node.list

    %% INTERNAL
    methods
        function [valid,reason] = validate(obj,value)
            reason = [];

            T = ana.config.scheme.typeid(value);
            if isempty(obj.PrivateType_)
                obj.PrivateType_ = T;
            else
                switch (obj.PrivateType_)
                    case "*"
                        valid = true;
                    otherwise
                        valid = strcmp(T, obj.PrivateType_);
                end

                if ~valid
                    reason = "invalid type";
                end
            end
        end        
    end

    %% PUBLIC
    methods
        function obj = table(options)
            %TABLE      Construct an instance of this class.
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.node.sequence(Parent=options.Parent,Scheme=options.Scheme);
            obj.reset();
        end

        function res = get(obj)
            %GET        Get table contents as MATLAB values.
            %
            arguments
                obj ana.config.node.table
            end
        
            res = cell(size(obj.PrivateData_));
            for k = 1:numel(res)
                res{k} = obj.PrivateData_{k}.get();
            end
        
            % TODO:
            % - Return a structure array if all records have compatible
            %   field names and identical field sets.
        end

        function set(obj,varargin)
            %SET    Assign table records.
            %
            % Syntax:
            %   obj.set(index,{key,value,...},...)
            %   obj.set(index,struct,...)
            %   obj.set(index,ana.type.dict,...)
            %
            %   Assigns contents to individual records without
            %   modifying other records.
            %
            %   Key-value pairs modify individual entries of a record,
            %   whereas a mapping replaces its entire contents.
            %
            %   Records may be appended by assigning to the index
            %   immediately following the last record.
            %
            %   obj.set({{key,value,...},...})
            %   obj.set({struct,...})
            %   obj.set({ana.type.dict,...})
            %   obj.set(structArray)
            %
            %   Replaces the table contents with the supplied sequence
            %   of records.
            %
            %   An empty numeric array ([]) supplied instead of a
            %   sequence is interpreted as the absence of an assignment
            %   and leaves the table contents unchanged.
            %
            %   Use clear() to remove records and reset() to restore
            %   scheme-defined default contents.
            %
            % See also: get, clear, reset

            arguments
                obj ana.config.node.table
            end
            arguments(Repeating)
                varargin
            end

            % no assignment
            if isscalar(varargin) && isequal(varargin{1},[])
                return
            end

            % get scheme
            if obj.hasscheme()
                sch = obj.PrivateScheme_.content();
            else
                sch = [];
            end

            % validate and assign
            if isscalar(varargin)
                obj.clear();
                s = varargin{1};
                if isstruct(s)
                    for k = 1:numel(s)
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                        node.set(s(k));

                        obj.PrivateData_{k} = node;
                    end
                elseif iscell(s)
                    for k = 1:numel(s)
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                        if iscell(s{k}) ||  ana.type.dict.iscompatible(s{k})
                            node.set(s{k});
                        else
                            error("ANA:Config:InvalidArgument", "Argument type not recognized.")
                        end

                        obj.PrivateData_{k} = node;
                    end
                else
                    error("ANA:Config:InvalidArgument", "Argument type not recognized.")
                end
            elseif bitand(numel(varargin),1) == 0
                for k = 1:2:numel(varargin)
                    idx = varargin{k};
                    kvpair = varargin{k+1};

                    n = numel(obj);
                    if (idx > n+1) || (idx < 1)
                        error("ANA:Config:InvalidIndex", "Index out of range.")
                    elseif idx == n+1
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                    else
                        node = obj.PrivateData_{idx};
                    end
                    
                    if iscell(kvpair)
                        node.set(kvpair{:});
                    elseif ana.type.dict.iscompatible(kvpair)
                        node.set(kvpair);
                    else
                        error("ANA:Config:InvalidArgument", "Argument type not recognized.")
                    end
                    
                    if idx == n+1
                        obj.PrivateData_{idx} = node;
                    end
                end
            else
                error("ANA:Config:InvalidArgument", "Invalid arguments.")
            end
        end

        function reset(obj)
            obj.clear();

            if obj.hasscheme()
                % FIXME
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
