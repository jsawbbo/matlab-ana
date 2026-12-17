classdef catalog < ana.config.node.table
    %ana.config.node.catalog    Ordered table of records indexed by string keys.
    %
    %   c("name") returns a dictionary node. A multiple or empty selection
    %   returns a cell array of nodes. c(:) selects all records in order.
    %   Assigning a new key appends a record. Assigning [] removes it.
    %
    %   keys() lists record keys, fieldnames() lists record fields.
    %   get() and set(mapping) preserve the keys of the records.
    %
    % See also: ana.config.node.table, ana.config.node.dict

    properties (Access=private)
        PrivateKeys_ = strings(1,0)  % In the same order as PrivateData_.
    end

    methods
        function obj = catalog(options)
            %CATALOG Construct a catalog with an optional parent and scheme.
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            % Apply keyed defaults only after the table constructor has reset.
            obj@ana.config.node.table(Parent=options.Parent);
            if ~isempty(options.Scheme)
                obj.PrivateScheme_ = ana.config.scheme(options.Scheme);
                obj.reset();
            end
        end

        function names = keys(obj)
            %KEYS Return the record keys in insertion order.
            names = obj.PrivateKeys_;
        end

        function res = get(obj)
            %GET Return a dictionary mapping record keys to MATLAB values.
            res = ana.type.dict(obj.PrivateKeys_,get@ana.config.node.table(obj));
        end

        function names = select(obj,key,value)
            %SELECT Return keys of records whose specified field matches value.
            idx = select@ana.config.node.table(obj,key,value);
            names = obj.PrivateKeys_(idx);
        end

        function names = fieldnames(obj)
            %FIELDNAMES List the scheme fields or the union of record fields.
            if obj.hasscheme()
                names = fieldnames@ana.config.node.table(obj);
                return
            end

            names = cell(0,1);
            for k = 1:numel(obj)
                names = union(names,fieldnames(obj.PrivateData_{k}),'stable');
            end
        end

        function set(obj,varargin)
            %SET Replace the catalog with a mapping or assign key-record pairs.
            %
            %   set([]) leaves the catalog unchanged. For individual keys a
            %   mapping replaces the record and a cell of pairs updates fields.
            if isscalar(varargin)
                mapping = varargin{1};
                if isequal(mapping,[])
                    return
                end
                if ~ana.type.dict.iscompatible(mapping)
                    error("ANA:Config:InvalidArgument","Expected a mapping of records.")
                end
                names = reshape(string(fieldnames(mapping)),1,[]);
                records = cell(size(names));
                for k = 1:numel(names)
                    records{k} = mapping.(names(k));
                end
                set@ana.config.node.table(obj,records);
                obj.PrivateKeys_ = names;
                return
            end

            if mod(numel(varargin),2)
                error("ANA:Config:InvalidArgument","Expected key-record pairs.")
            end
            for k = 1:2:numel(varargin)
                name = recordKeys(varargin{k});
                if ~isscalar(name)
                    error("ANA:Config:InvalidIndex","Expected one record key.")
                end
                [found,idx] = ismember(name,obj.PrivateKeys_);
                if ~found
                    idx = numel(obj)+1;
                end
                set@ana.config.node.table(obj,idx,varargin{k+1});
                obj.PrivateKeys_(idx) = name;
            end
        end

        function clear(obj,names)
            %CLEAR Detach the selected records or all records if no keys are given.
            if nargin == 1
                clear@ana.config.node.table(obj);
                obj.PrivateKeys_ = strings(1,0);
            else
                idx = obj.positions_(recordKeys(names));
                clear@ana.config.node.table(obj,idx);
                obj.PrivateKeys_(idx) = [];
            end
        end

        function [complete,missing] = iscomplete(obj,missing,key)
            %ISCOMPLETE Check required contents using record keys in missing paths.
            arguments
                obj
                missing = {}
                key = {}
            end

            if isempty(obj)
                [complete,missing] = iscomplete@ana.config.node.table(obj,missing,key);
                return
            end

            complete = true;
            for k = 1:numel(obj)
                name = sprintf('("%s")',obj.PrivateKeys_(k));
                [ok,missing] = obj.PrivateData_{k}.iscomplete(missing,[key;{name}]);
                complete = complete && ok;
            end
        end
    end

    methods (Access=private)
        function idx = positions_(obj,names)
            %POSITIONS_ Resolve an existing selection in the requested order.
            [found,idx] = ismember(names,obj.PrivateKeys_);
            if ~all(found,'all')
                error("ANA:Config:InvalidIndex","Unknown record key '%s'.",names(find(~found,1)))
            end
        end

        function names = selection_(obj,indices)
            %SELECTION_ Expand a colon or accept a single array of record keys.
            if ~isscalar(indices)
                error("ANA:Config:InvalidIndex","Expected a single catalog subscript.")
            end
            if isa(indices{1},'matlab.indexing.Colon')
                names = obj.PrivateKeys_(:);
            else
                names = recordKeys(indices{1});
            end
        end
    end

    methods (Access=protected)
        function value = doParenGet(obj,indices)
            %DOPARENGET Use the table's scalar and cell selection conventions.
            idx = obj.positions_(obj.selection_(indices));
            value = doParenGet@ana.config.node.table(obj,{idx});
        end

        function obj = doParenSet(obj,indices,value)
            %DOPARENSET Assign records without replacing handles on write-back.
            names = obj.selection_(indices);
            if isscalar(names)
                value = {value};
            elseif ~iscell(value) || numel(value) ~= numel(names)
                error("ANA:Config:InvalidArgument","Expected one record per key.")
            end
            for k = 1:numel(names)
                item = value{k};
                if isa(item,'ana.config.node.base')
                    [found,idx] = ismember(names(k),obj.PrivateKeys_);
                    if found && isequal(obj.PrivateData_{idx} == item,true)
                        continue
                    end
                    item = get(item);
                end
                obj.set(names(k),item);
            end
        end

        function obj = doParenDelete(obj,indices)
            %DOPARENDELETE Remove records selected by key.
            obj.clear(obj.selection_(indices));
        end

        function serialize_(obj,wr,options)
            %SERIALIZE_ Write records as a YAML mapping in insertion order.
            arguments
                obj
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            if isempty(obj)
                wr.put("{}");
                return
            end
            for k = 1:numel(obj)
                wr.ensureln();
                wr.put("%s: ",ana.file.yaml.key2str(obj.PrivateKeys_(k)));
                wr.indent(+1);
                serialize_(obj.PrivateData_{k},wr,Comment=options.Comment);
                wr.indent(-1);
            end
        end
    end
end

function names = recordKeys(names)
    %RECORDKEYS Normalize text subscripts without converting numeric indices.
    if ~(isstring(names) || ischar(names) || iscellstr(names))
        error("ANA:Config:InvalidIndex","Expected string record keys.")
    end
    names = string(names);
    if any(ismissing(names),'all')
        error("ANA:Config:InvalidIndex","Record keys cannot be missing.")
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
