classdef catalog < ana.config.node.table
    %ana.config.node.catalog    Ordered table of records indexed by string keys.
    %
    %   c("name") returns a dictionary node. A multiple or empty selection
    %   returns a cell array of nodes. c(:) selects all records in order.
    %   Assigning a new key appends a record. Assigning [] removes it.
    %
    %   Keys are converted with string(key), so 1 and "1" address the same record.
    %   keys() lists record keys, fieldnames() lists record fields.
    %   get() and set(mapping) preserve the keys of the records.
    %
    % See also: ana.config.node.table, ana.config.node.dict

    methods
        function obj = catalog(options)
            %CATALOG Construct a catalog with an optional parent and scheme.
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            % Apply keyed defaults only after the table constructor has reset.
            obj@ana.config.node.table(Parent=options.Parent);
            obj.PrivateData_ = emptyCatalog();
            if ~isempty(options.Scheme)
                obj.PrivateScheme_ = ana.config.scheme(options.Scheme);
                obj.reset();
            end
        end

        function names = keys(obj)
            %KEYS Return the record keys in insertion order.
            names = reshape(keys(obj.PrivateData_),1,[]);
        end

        function tf = isfield(obj,key)
            %ISFIELD Check for records by key after conversion to strings.
            tf = isKey(obj.PrivateData_,string(key));
        end

        function n = numel(obj,varargin)
            %NUMEL Return the number of records.
            n = numEntries(obj.PrivateData_);
        end

        function tf = isempty(obj)
            %ISEMPTY True when the catalog contains no records.
            tf = numel(obj) == 0;
        end

        function res = get(obj)
            %GET Return a dictionary mapping record keys to MATLAB values.
            records = values(obj.PrivateData_);
            for k = 1:numel(records)
                records{k} = get(records{k});
            end
            res = ana.type.dict(obj.keys(),records);
        end

        function names = select(obj,key,value)
            %SELECT Return keys of records whose specified field matches value.
            key = string(key);
            names = obj.keys();
            found = false(size(names));
            for k = 1:numel(names)
                row = obj.PrivateData_{names(k)};
                found(k) = isfield(row,key) && isequaln(get(row.(key)),value);
            end
            names = names(found);
        end

        function names = fieldnames(obj)
            %FIELDNAMES List the scheme fields or the union of record fields.
            if obj.hasscheme()
                names = fieldnames@ana.config.node.table(obj);
                return
            end

            names = cell(0,1);
            records = values(obj.PrivateData_);
            for k = 1:numel(records)
                names = union(names,fieldnames(records{k}),'stable');
            end
            names = names(:);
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
                records = emptyCatalog();
                sch = obj.recordScheme_();
                for name = reshape(string(fieldnames(mapping)),1,[])
                    node = ana.config.node.dict(Parent=obj,Scheme=sch);
                    value = mapping.(name);
                    if ~iscell(value) && ~ana.type.dict.iscompatible(value)
                        error("ANA:Config:InvalidArgument","Expected a mapping or key-value pairs.")
                    end
                    node.set(value);
                    records(name) = {node};
                end
                obj.clear();
                obj.PrivateData_ = records;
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
                value = varargin{k+1};
                if isa(value,'ana.config.node.base')
                    if obj.isfield(name) && isequal(obj.PrivateData_{name} == value,true)
                        continue
                    end
                    value = get(value);
                end
                if obj.isfield(name)
                    node = obj.PrivateData_{name};
                else
                    node = ana.config.node.dict(Parent=obj,Scheme=obj.recordScheme_());
                end
                if iscell(value)
                    node.set(value{:});
                elseif ana.type.dict.iscompatible(value)
                    node.set(value);
                else
                    error("ANA:Config:InvalidArgument","Expected a mapping or key-value pairs.")
                end
                obj.PrivateData_(name) = {node};
            end
        end

        function clear(obj,names)
            %CLEAR Detach selected records or all records if no keys are given.
            if nargin == 1
                % The table constructor resets its initially empty cell array.
                if iscell(obj.PrivateData_)
                    records = {};
                else
                    records = values(obj.PrivateData_);
                end
                obj.PrivateData_ = emptyCatalog();
            else
                names = recordKeys(names);
                records = obj.PrivateData_(names);
                obj.PrivateData_ = remove(obj.PrivateData_,names);
            end
            for k = 1:numel(records)
                unlink(records{k});
            end
        end

        function [complete,missing] = iscomplete(obj,missing,key)
            %ISCOMPLETE Check required contents using record keys in missing paths.
            arguments
                obj
                missing = {}
                key = {}
            end

            if isempty(obj) && obj.hasscheme()
                required = ana.util.getfield(obj.PrivateScheme_.meta(),["rules","required"]);
                if ~isempty(required) && required
                    complete = false;
                    missing{end+1} = strjoin(key,'.');
                    return
                end
            end

            complete = true;
            for name = obj.keys()
                path = sprintf('("%s")',name);
                [ok,missing] = obj.PrivateData_{name}.iscomplete(missing,[key;{path}]);
                complete = complete && ok;
            end
        end
    end

    methods (Hidden)
        function idx = end(~,~,~)
            %END A catalog has no final positional index.
            error("ANA:Config:InvalidIndex","Catalog indexing does not support end.")
        end

        function varargout = size(~,varargin)
            %SIZE Catalog records have keys and no array dimensions.
            error("ANA:Concept:UnsupportedOperation","Use numel to count catalog records.")
        end

        function n = length(~)
            %LENGTH Catalog records have no positional extent.
            error("ANA:Concept:UnsupportedOperation","Use numel to count catalog records.")
        end

        function data = cell(~)
            %CELL A positional conversion would discard record keys.
            error("ANA:Concept:UnsupportedOperation","Use get to retain catalog keys.")
        end
    end

    methods (Access=private)
        function sch = recordScheme_(obj)
            %RECORDSCHEME_ Derive the dictionary scheme from the record fields.
            % The corresponding table helper is private to that class.
            sch = [];
            if obj.hasscheme()
                doc = obj.PrivateScheme_.Scheme;
                label = "Record";
                if isfield(doc.meta,'label')
                    label = doc.meta.label;
                end
                if ~isfield(doc,'content')
                    error("ANA:Config:MissingContent","Scheme definition for catalog lacks content.")
                end
                record = struct(type="dict",meta=struct(label=label));
                record.content = doc.content;
                sch = ana.config.scheme(record);
            end
        end

        function names = selection_(obj,indices)
            %SELECTION_ Expand a colon or accept a single array of record keys.
            if ~isscalar(indices)
                error("ANA:Config:InvalidIndex","Expected a single catalog subscript.")
            end
            if isequal(indices{1},':')
                names = keys(obj.PrivateData_);
            else
                names = recordKeys(indices{1});
            end
        end
    end

    methods (Access=protected)
        function value = doParenGet(obj,indices)
            %DOPARENGET Use the table's scalar and cell selection conventions.
            names = obj.selection_(indices);
            value = obj.PrivateData_(names);
            if isscalar(value)
                value = value{1};
            end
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
                obj.set(names(k),value{k});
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
            for name = obj.keys()
                wr.ensureln();
                wr.put("%s: ",ana.file.yaml.key2str(name));
                wr.indent(+1);
                serialize_(obj.PrivateData_{name},wr,Comment=options.Comment);
                wr.indent(-1);
            end
        end
    end
end

function records = emptyCatalog()
    %EMPTYCATALOG Create a string-keyed dictionary of boxed record handles.
    records = dictionary(strings(1,0),cell(1,0));
end

function names = recordKeys(names)
    %RECORDKEYS Use the string representation of each supplied key.
    names = string(names);
    if any(ismissing(names),'all')
        error("ANA:Config:InvalidIndex","Record keys cannot be missing.")
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
