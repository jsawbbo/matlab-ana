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
    methods (Access=private)
        function sch = recordScheme_(obj)
            %RECORDSCHEME_ Use the table's column definitions as a dictionary scheme.
            %

            %TODO: 
            %- ana.config.scheme may be a more appropriate place for this
            sch = [];
            if obj.hasscheme()
                tableDoc = obj.PrivateScheme_.Scheme;

                if isfield(tableDoc.meta,'label')
                    label = tableDoc.meta.label;
                else
                    label = "Record";
                end

                recordDoc = struct(type="dict",...
                    meta=struct(...
                        label=label));

                if isfield(tableDoc, 'content')
                    recordDoc.content = tableDoc.content;
                else
                    error("ANA:Config:MissingContent", "Scheme definition for table lacks content.")
                end

                sch = ana.config.scheme(recordDoc);
            end
        end
    end

    methods
        function [valid,reason] = validate(obj,value)
            %VALIDATE Check the format and scheme constraints of a prospective record.
            %
            %   Accepts a mapping or a cell array of key-value pairs. When
            %   a scheme is present, checks the fields with a separate
            %   dictionary so the table and its records are unchanged.
            arguments
                obj ana.config.node.table
                value
            end
            
            reason = [];
            valid = ana.type.dict.iscompatible(value) || ...
                (iscell(value) && bitand(numel(value),1) == 0);
            if ~valid
                reason = "Expected a mapping or key-value pairs.";
                return
            end

            if obj.hasscheme()
                record = ana.config.node.dict(Scheme=obj.recordScheme_());
                try
                    record.set(value);
                catch me
                    if ~ismember(string(me.identifier), ...
                            ["ANA:Config:ValidationFailed", "ANA:Config:InvalidArgument", "ANA:Config:InvalidType"])
                        rethrow(me)
                    end
                    valid = false;
                    reason = string(me.message);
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
            %   field names and identical field sets. -> see branch
        end

        function idx = select(obj,key,value)
            %SELECT     Find records matching a key-value pair.
            %
            %   Returns the indices of all records containing the specified
            %   key with the specified value. Records lacking the key are
            %   ignored. Returns an empty array if no records match.
            %
            arguments
                obj ana.config.node.table
                key (1,1) string
                value
            end

            found = false(size(obj.PrivateData_));
            for k = 1:numel(found)
                row = obj.PrivateData_{k};
                if isfield(row,key)
                    found(k) = isequaln(get(row.(key)),value);
                end
            end

            idx = find(found);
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

            sch = obj.recordScheme_();

            % validate and assign
            if isscalar(varargin)
                records = varargin{1};
                if isstruct(records)
                    records = num2cell(records);
                elseif isequal(records, zeros(1,0))
                    records = {};
                elseif ~iscell(records)
                    error("ANA:Config:InvalidArgument", ...
                        "Argument type not recognized.")
                end
                nodes = {};
                for k = 1:numel(records)
                    value = records{k};
                    if ~iscell(value) && ~ana.type.dict.iscompatible(value)
                        error("ANA:Config:InvalidArgument", "Argument type not recognized.")
                    end
                    node = ana.config.node.dict(Parent=obj,Scheme=sch);
                    node.set(value);
                    nodes{k} = node; %#ok<AGROW>
                end
                obj.clear();
                obj.PrivateData_ = nodes;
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
            arguments
                obj ana.config.node.table
            end

            if obj.hasscheme()
                [value,defined] = obj.PrivateScheme_.default();
                if defined && ~isequal(value, [])
                    obj.set(value);
                    return
                end
            end

            obj.clear();
        end

        function names = fieldnames(obj)
            %FIELDNAMES     Get all field names.
            %
            arguments
                obj ana.config.node.table
            end

            names = cell(0,1);
            if obj.hasscheme()
                cnt = obj.PrivateScheme_.content();
                for k = 1:numel(cnt)
                    names{end+1,1} = char(cnt{k}.key());
                end
                names = unique(names,'stable');
            else
                for k = 1:numel(obj)
                    child = obj(k);
                    childNames = child.fieldnames();
                    names = union(names, childNames, 'stable');
                end
            end
        end
            
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
