classdef scheme 
    %ana.config.scheme        Scheme handler.
    %
    % Schemes define a hierarchical configuration tree. The general
    % structure of a node definition is
    %
    %     key: "key-name"
    %     type: <type-of-entry>
    %     meta:
    %         title: <short title>
    %         brief: <concise description>
    %         detail: <supplementary Markdown documentation>
    %     content:
    %         <content definition>
    %
    % Use title() and brief() to access documentation metadata and
    % describe(writer,...) to generate Markdown, plain text or HTML.
    %
    % For further information, see <a href="https://github.com/jsawbbo/matlab-ana/blob/main/scheme/README.md">scheme/README.md</a>.

        
    %% PROPERTIES
    properties (SetAccess = protected)
        Scheme = []
        Identity = []
    end

    properties (Access = private)
        Kind_ = []
    end

    %% REGISTRY
    methods(Static,Hidden)
        function res = newcatalog()
            %newcatalog     Helper to create a new catalog entry in the private data.
            res = struct(...
                    identity = {}, ...
                    index = {}, ...
                    path = {}, ...
                    kind = {}, ...
                    meta = {} ...
                );
        end

        function res = newtree(what)
            %newtree        Helper to create a new tree branch/leaf in the config hierarchy.
            arguments
                what = {}
            end
            res = struct(key=what, ...
                identity=what, ...
                meta=what, ...
                config=what, ...
                branches=what);
        end

        function data = private()
            %private        Persistent internal data.
            %

            persistent store
    
            if isempty(store)
                % main structure
                store = ana.type.handlestruct(struct( ...
                    catalog = ana.config.scheme.newcatalog(), ...
                    tree = ana.config.scheme.newtree(), ...
                    schemes = ana.type.dict ...
                ));

                % load catalog
                cfgdir = ana.os.paths("configdir");

                schemecat = cfgdir / "internal" / "schemes.yml";
                if schemecat.isfile()
                    try
                        store.catalog = ana.file.yaml.load(string(schemecat));

                        % generate index
                        for k = 1:numel(store.catalog)
                            item = store.catalog(k);
                            store.schemes.(item.identity) = ana.fs.path(item.path);
                        end
                    catch me
                        store.catalog = ana.config.scheme.newcatalog();
                        store.schemes = ana.type.dict;
                        warning("ANA:config:invalidSchemeCatalog", ...
                            "Could not load scheme catalog: %s", string(schemecat));
                    end
                end

                % load config tree
                configtree = cfgdir / "internal" / "index.yml";
                if configtree.isfile()
                    try
                        store.tree = ana.file.yaml.load(configtree);
                    catch 
                        store.tree = ana.config.scheme.newtree();
                        warning("ANA:config:invalidConfigurationTree", ...
                            "Could not load configuration tree: %s", string(configtree));
                    end
                end
            end
    
            data = store;
        end
    end

    %% MANAGEMENT
    methods(Static,Hidden)
        function stack = lint_(s,stack)
            %LINT_  Check node structure.
        end
    end

    methods(Static)
        function sch = lint(filename)
            %LINT   Check a scheme for potential issues and deficiencies.
            %
            %   Unlike validation, linting identifies issues that do not
            %   necessarily render a scheme invalid, such as missing
            %   documentation or presentation metadata.
            %
            arguments
                filename (1,:) ana.fs.path
            end

            sch = ana.file.yaml.load(+filename);

            if ~isfield(sch,'scheme')
                error("ANA:Scheme:InvalidFormat", "In %s: 'scheme: URN' is required.", string(filename))
            else
                try
                    scheme = ana.type.urn(sch.scheme);
                catch
                    error("ANA:Scheme:InvalidFormat", "In %s: invalid URN format.", string(filename))
                end
                assert(scheme.NID == "ana", "ANA:Scheme:InvalidFormat", "In %s: expected 'ana' as URN identifier.", string(filename))
                assert(scheme.NSS == "scheme:1.0", "ANA:Scheme:InvalidFormat", "In %s: expected 'scheme:<version>' as URN namespace.", string(filename))
            end

            if ~isfield(sch,'version')
                error("ANA:Scheme:InvalidFormat", "In %s: scheme version is required.", string(filename))
            end

            % check meta
            if isfield(sch, 'meta') 
                meta = sch.meta;

                if ~ana.type.dict.iscompatible(meta)
                    error("ANA:Scheme:InvalidFormat", ...
                        "In %s: scheme metadata must be defined as a mapping.", string(filename));
                end
            end

            % check config

            % check top-level content (may not have 'scheme' and 'version' as keys)
            if isfield(sch,'type')
                switch (sch.type)
                    case 'dict'
                        content = sch.content;
                        for k = 1:numel(content)
                            if iscell(content)
                                key = content{k}.key;
                            else
                                key = content(k).key;
                            end

                            if ismember(string(key), ["scheme","version"])
                                error("ANA:Scheme:InvalidKey",...
                                    "In %s: top-level key '%s' is forbidden.",...
                                    string(filename), key);
                            end
                        end
                    otherwise
                end
            end

            % check nodes
            ana.config.scheme.lint_(sch, {});
        end

        function scan()
            %SCAN       Scan or re-scan scheme hierarchy.
            %

            % prepare
            priv = ana.config.scheme.private();
            priv.catalog = ana.config.scheme.newcatalog();
            priv.tree = ana.config.scheme.newtree();
            priv.schemes = ana.type.dict;
            
            % toolbox directories
            cfgdir = ana.os.paths("configdir");

            toolboxdirs = {ana.os.paths("toolboxdir")};

            toolboxcfg = cfgdir / "toolbox.yml";
            if toolboxcfg.isfile()
            end

            % find schemes, load and parse
            for k = 1:numel(toolboxdirs)
                toolbox = toolboxdirs{k};
                files = ana.fs.find(toolbox / "scheme",".*[.]yml");

                for n = 1:numel(files)
                    schemefile = files{n};

                    % load
                    try
                        sch = ana.config.scheme.lint(schemefile);

                        % kind
                        if isfield(sch, 'config')
                            kind = 'config';
                        elseif ~isfield(sch, 'type')
                            kind = 'branch';
                        else
                            kind = 'type';
                        end

                        % Identity is relative to the scheme directory.
                        identity = "/" + string(schemefile(numel(toolbox / "scheme")+1:end));
                        identity = extractBefore(identity, strlength(identity)-3);

                        % Only explicitly declared absolute indices enter the tree.
                        index = "";
                        if isfield(sch,'index')
                            if strcmp(kind,'type')
                                warning("ANA:Scheme:InvalidIndex", "Ignoring index in type scheme '%s'.", identity)
                                sch = rmfield(sch,'index');
                            else
                                index = string(sch.index);
                            end
                        end

                        % meta
                        if ~isfield(sch, 'meta')
                            sch.meta = struct();
                        end

                        if ~isfield(sch.meta,'label')
                            p = ana.fs.path(identity);
                            p = string(p(end));

                            sch.meta.label = ana.string.title(p);
                        end

                        % catalog
                        priv.catalog(end+1) = struct(...
                            identity = identity, ...
                            index = index, ...
                            path = string(schemefile), ...
                            kind = kind, ...
                            meta = sch.meta);

                        % index
                        priv.schemes.(identity) = sch;

                    catch me
                        ana.log.error("%s: %!\n", string(schemefile), me);
                        rethrow(me)
                    end
                end
            end

            % Only absolute navigation indices participate in the tree.
            indices = string({priv.catalog.index});
            selected = find(startsWith(indices,"/"));
            [branches, order] = sort(indices(selected));
            selected = selected(order);
            if numel(unique(branches)) ~= numel(branches)
                error("ANA:Scheme:DuplicateIndex", "Duplicate configuration index.")
            end

            % assemble hierarchical configuration tree
            stack = {priv.tree};
            for k = 1:numel(branches)
                name = branches(k);
                identity = priv.catalog(selected(k)).identity;
                sch = priv.schemes.(identity);

                % current branch key
                branch = ana.fs.path(name);
                key = string(branch(end));

                % copy/cleanup meta
                meta = sch.meta;

                fn = fieldnames(meta);
                for n = 1:numel(fn)
                    switch (fn{n})
                        case {'rules', 'default'}
                            meta = rmfield(meta, fn{n});
                    end
                end

                % copy config
                if isfield(sch, 'config')
                    config = sch.config;
                else
                    config = [];
                end

                % manage stack
                depth = numel(branch)-1;
                if depth < 1
                    error("ANA:Scheme:InvalidIndex", "The root index is reserved.")
                end
                
                while numel(stack) > depth
                    if isempty(stack{end})
                        stack{end-1}(end).branches = [];   
                    else
                        stack{end-1}(end).branches = stack{end};
                    end
                    stack = stack(1:end-1);
                end

                % check stack
                for c = 1:depth-1
                    if isempty(stack{c}) || (stack{c}(end).key ~= string(branch(1+c)))
                        error("ANA:Scheme:MissingBranch", "A scheme file is missing for a branch above '%s'.", name)
                    end
                end

                current = stack{end};

                % add leaf/branch
                node = ana.config.scheme.newtree([]);
                node.key = key;
                node.identity = identity;
                node.meta = meta;
                node.config = config;
                node.branches = ana.config.scheme.newtree();

                current(end+1) = node; %#ok<AGROW>
                stack{end} = current;

                % manage stack
                stack = [stack; {node.branches}]; %#ok<AGROW>
            end
            while numel(stack) > 1
                if isempty(stack{end})
                    stack{end-1}(end).branches = [];   
                else
                    stack{end-1}(end).branches = stack{end};
                end
                stack = stack(1:end-1);
            end
            priv.tree = stack{1};

            % save 
            internaldir = cfgdir / "internal";
            if ~internaldir.isfolder()
                mkdir(string(internaldir));
            end

            ana.file.yaml.save(cfgdir / "internal" / "index.yml", priv.tree);
            ana.file.yaml.save(cfgdir / "internal" / "schemes.yml", priv.catalog);
        end

        function res = load(identity,options)
            %LOAD       Load scheme file by identity.
            %
            arguments
                identity (1,1) string 
                options.Lint = false
            end

            priv = ana.config.scheme.private();
            if isfield(priv.schemes, identity)
                res = priv.schemes.(identity);
                if isa(res, 'ana.config.scheme')
                    return
                elseif isstruct(res)
                    res = ana.config.scheme(res);
                    res.Identity = identity;
                    priv.schemes.(identity) = res;
                    return
                elseif isfile(res)
                    if options.Lint
                        res = ana.config.scheme.lint(res);
                    else
                        res = ana.file.yaml.load(res);
                    end
                    res = ana.config.scheme(res);
                    res.Identity = identity;
                    priv.schemes.(identity) = res;
                    return
                end
            end

            % bundled schemes are available before the first catalog scan
            if ~isempty(regexp(char(identity), '^/[\w-]+(?:/[\w-]+)*$', 'once'))
                filename = ana.os.paths('toolboxdir') / "scheme" / (extractAfter(string(identity), 1) + ".yml");
                if isfile(filename)
                    if options.Lint
                        res = ana.config.scheme.lint(filename);
                    else
                        res = ana.file.yaml.load(filename);
                    end
                    res = ana.config.scheme(res);
                    res.Identity = identity;
                    priv.schemes.(identity) = res;
                    return
                end
            end
            error("ANA:Scheme:InvalidIndex", "Scheme identity '%s' is not known - maybe rerun ana.config.scheme.scan().", identity)
        end

        function [tf,identity] = has(index)
            %HAS    Check an absolute navigation index and return scheme identity.
            %   Relative indices and the virtual root have no registered identity.
            tf = false;
            identity = [];
            index = ana.fs.path(index);
            if ~index.isabsolute() || numel(index) < 2
                return
            end

            priv = ana.config.scheme.private();
            branches = priv.tree;
            for k = 2:numel(index)
                if isempty(branches)
                    return
                end
                idx = find(string({branches.key}) == string(index(k)),1);
                if isempty(idx)
                    return
                end
                node = branches(idx);
                branches = node.branches;
            end
            identity = string(node.identity);
            tf = true;
        end

        function res = fields(index)
            %FIELDS     Get list of known fields for given index.
            %

            priv = ana.config.scheme.private();

            index = ana.fs.path(index);
            if ~index.isabsolute()
                res = cell(0,1);
                return
            end

            branches = priv.tree;
            for k = 2:numel(index)
                if isempty(branches)
                    res = cell(0,1);
                    return
                end
                idx = find(string({branches.key}) == string(index(k)));

                if isempty(idx)
                    res = cell(0,1);
                    return
                end

                branches = branches(idx).branches;
            end

            if isempty(branches)
                res = cell(0,1);
            else
                res = cellstr(string({branches.key}).');
            end
        end
    end

    %% INTERNAL
    methods(Access = protected)
        function describe_(obj,wr,level,options)
            %DESCRIBE_  Render one definition and optionally its children.
            %   Level tracks heading depth; zero marks a versioned scheme root.
            %   Convert each Markdown section and write its prefixed lines.
            arguments
                obj (1,1) ana.config.scheme
                wr (1,1) ana.io.writer
                level (1,1) double = 0
                options.Format (1,1) string {mustBeMember(options.Format, ...
                    ["text","html","markdown"])}
                options.Recursive (1,1) logical
                options.Detail (1,1) logical
                options.Prefix (1,1) string 
            end

            toplevel = (level == 0);
            if toplevel
                level = 1;
            end
   
            %- assemble text 
            meta = obj.meta();

            % title
            if level > 6
                text = "**" + obj.title() + "**" + newline;
            else
                text = repmat('#', 1, level+1) + " " + obj.title() + newline;
            end

            % brief
            if isfield(meta,'brief')
                text = text + newline + meta.brief + newline;
            end

            % detail
            if options.Detail && isfield(meta,'detail')
                text = text + newline;

                text = text + meta.detail + newline;
            end

            % contents
            if toplevel
                text = text + newline + "## Contents";
                level = 2;
            end

            %- convert
            switch (options.Format)
                case 'text'
                    text = ana.file.markdown.text(text);
                case 'html'
                    text = ana.file.markdown.html(text);
                case 'markdown'
                    % nothing to do
            end
            text = splitlines(text);

            if level > 1
                wr.putln("%s", options.Prefix);
            end
            
            for k = 1:numel(text)
                wr.putln("%s%s", options.Prefix, text(k));
            end

            %- recursion
            if options.Recursive 
                content = obj.content();
                for k = 1:numel(content)
                    content{k}.describe_(wr,level+1,Detail=options.Detail,Format=options.Format,Prefix=options.Prefix,Recursive=options.Recursive)
                end
            end
        end
    end

    %% PUBLIC
    methods
        function obj = scheme(doc)
            %SCHEME     Construct an instance of this class
            %
            arguments
                doc (1,:) = []
            end

            if isempty(doc)
                return
            elseif isa(doc, "ana.config.scheme")
                obj = doc;
                return
            end

            % load from file
            if ~isstruct(doc)
                doc = ana.config.scheme.load(doc);
            end

            if ~isstruct(doc)
                error("ANA:Scheme:InvalidArguments", "neither name of scheme nor scheme struct")
            end

            % meta
            if ~isfield(doc, 'meta')
                doc.meta = ana.type.dict;
            end

            % import
            if isfield(doc, 'import')
                imports = doc.import;
                if ischar(imports) || isstring(imports)
                    imports = cellstr(imports);
                end

                for k = 1:numel(imports)
                    imported = ana.config.scheme.load(imports{k});
                    
                    if isfield(doc,'type')
                        if doc.type ~= imported.type
                            warning("ANA:Scheme:NoType", "Type must not be set when importing a scheme. Ignoring...")
                        end
                    end
                    doc.type = imported.type;

                    if isfield(doc,'content')
                        error("ANA:Scheme:NoContent", "Imported types must not have 'content' set.")
                    end

                    fn = fieldnames(imported.meta);
                    for n = 1:numel(fn)
                        field = fn{n};
                        switch(field)
                            case {'rules'}
                                if isfield(doc.meta,field)
                                    error("ANA:Scheme:NoRules", "Imported types must not have 'meta.%s' set.", field)
                                end

                                doc.meta.(field) = imported.meta.(field);
                            otherwise
                                if ~isfield(doc.meta, field)
                                    doc.meta.(field) = imported.meta.(field);
                                end
                        end
                    end
                end
            end

            % Classify the document before supplying an internal default type.
            if isfield(doc, 'config')
                obj.Kind_ = 'config';

                if isfield(doc,'type') && ~strcmp(doc.type, 'dict')
                    error("ANA:Scheme:InvalidConfigType", ...
                        "Configuration schemes must use type 'dict'.")
                end
                doc.type = 'dict';
            elseif isfield(doc, 'type')
                obj.Kind_ = 'type';
            else
                obj.Kind_ = 'branch';
            end

            % default title
            if ~isfield(doc.meta, 'title')
                if isfield(doc, 'index')
                    p = ana.fs.path(doc.index);
                    p = string(p(end));

                    doc.meta.title = ana.string.title(p);
                elseif isfield(doc, 'key')
                    doc.meta.title = ana.string.title(doc.key);
                end
            end

            % final adjustments
            obj.Scheme = doc;
            if isfield(doc,'content') && ~iscell(doc.content)
                N = numel(doc.content);
                content = cell(N,1);
                for k = 1:N
                    content{k} = doc.content(k);
                end
                obj.Scheme.content = content;
            end
        end

        function res = isempty(obj)
            %ISEMPTY    Check if scheme is empty.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            res = isempty(obj.Scheme);
        end

        function res = version(obj)
            %VERSION    Get scheme version.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            if isempty(obj.Scheme)
                res = [];
            else
                res = obj.Scheme.version;
            end
        end

        function res = kind(obj)
            %KIND   Get "kind of scheme".
            res = obj.Kind_;
        end

        function id = type(obj)
            %TYPE   Get current node type.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            if isempty(obj.Scheme)
                id = '*';
            else
                id = obj.Scheme.type;
            end
        end

        function res = key(obj)
            %KEY    Get key of current node.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            assert(~isempty(obj.Scheme));
            res = obj.Scheme.key;
        end

        function res = meta(obj)
            %META    Get meta table of current node.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            assert(~isempty(obj.Scheme));
            res = obj.Scheme.meta;
        end

        function res = rule(obj,key,default)
            %RULE    Get rule value or supplied default.
            %
            arguments
                obj (1,1) ana.config.scheme
                key (1,1) string
                default = []
            end

            meta = obj.meta();

            if isfield(meta,'rules') && isfield(meta.rules,key)
                res = meta.rules.(key);
            else
                res = default;
            end
        end

        function res = index(obj)
            %INDEX      Get navigation index.
            %
            % Returns an ana.fs.path instance representing the explicitly
            % declared navigation index, or an empty path if none is defined.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            if isfield(obj.Scheme, 'index')
                res = ana.fs.path(obj.Scheme.index);
            else
                res = ana.fs.path();
            end
        end
        
        function [value,defined] = default(obj)
            %DEFAULT    Get default value.
            %
            % A literal default may be supplied directly. A mapping with a
            % matlab field specifies a MATLAB expression to evaluate.
            % Future versions may support other execution languages, e.g.
            % system (external executables) or python. These are not supported yet.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            assert(~isempty(obj.Scheme));
            value = [];
            defined = false;

            meta = obj.Scheme.meta;
            if isfield(meta,"default")
                value = meta.default;
                defined = true;
                if ana.type.dict.iscompatible(value) && isfield(value,"matlab")
                    value = eval(meta.default.matlab);
                end
            end
        end

        function res = config(obj)
            %CONFIG     Get config (if applicable).
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            assert(~isempty(obj.Scheme));

            if isfield(obj.Scheme,'config')
                res = obj.Scheme.config;
            else
                res = [];
            end
        end

        function res = content(obj)
            %CONTENT    Get content (ie. children).
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            assert(~isempty(obj.Scheme));

            if ~isfield(obj.Scheme, 'content')
                res = {};
                return
            end

            res = obj.Scheme.content;
            if iscell(res)
                for k = 1:numel(res)
                    res{k} = ana.config.scheme(res{k});
                end
            else
                res = ana.config.scheme(res);
            end
        end

        function sch = get(obj,key)
            %GET        Get child content by key.
            %
            arguments
                obj (1,1) ana.config.scheme
                key (1,1) string
            end

            sch = [];

            if obj.isempty() || ~isfield(obj.Scheme, 'content')
                return
            end

            if ~iscell(obj.Scheme.content)
                return
            end

            for k = 1:numel(obj.Scheme.content)
                child = obj.Scheme.content{k};

                if strcmp(child.key, key)
                    sch = ana.config.scheme(child);
                    return;
                end
            end
        end

        function [avail,alt] = available(obj)
            %AVAILABLE      Check if configuration node is available.
            %
            arguments
                obj (1,1) ana.config.scheme
            end

            if isfield(obj.Scheme.meta, 'available')
                [avail,alt] = eval(obj.Scheme.meta.available);
            else
                avail = true;
                alt = [];
            end
        end

        function [lines,follow] = description(obj, indent, options)
            %DESCRIPTION    Legacy renderer for meta.description.
            %
            %   This interface does not render the new title, brief and detail
            %   metadata. Use describe() for generated documentation.
            %
            arguments
                obj (1,1) ana.config.scheme
                indent = 0 
                options.Full (1,1) logical = false;
                options.UseLabel (1,1) logical = false;
            end
            assert(~isempty(obj.Scheme));

            lines = string([]);
            follow = true;

            meta = obj.Scheme.meta;
            if isfield(meta,'description')
                indent_s = pad("",indent*ana.default.Indentation);

                description = strrep(meta.description, sprintf('\r'), '');
                lines = strsplit(description, '\n', CollapseDelimiters=false);

                if ~ana.string.hastext(lines(end))
                    lines = lines(1:end-1);
                end

                switch (obj.Scheme.type)
                    case "category"
                        cats = obj.Scheme.meta.rules;
                        lines = ["Categories: " + strjoin([cats.value], ", "), "", lines(:)'];
                end

                % indent 
                for k = 1:numel(lines)
                    lines(k) = indent_s + lines(k);
                end

                switch (obj.Scheme.type)
                    case {"table","catalog"}
                        if obj.Scheme.type == "catalog"
                            lines = [lines, "", indent_s + "Record fields"];
                        else
                            lines = [lines, "", indent_s + "Table columns"];
                        end

                        for k = 1:numel(obj.Scheme.content)
                            if k > 1 
                                lines = [lines, ""]; %#ok<AGROW>
                            end

                            node = ana.config.scheme(obj.Scheme.content{k});
                            [childLines,~] = node.description(indent+1,Full=options.Full,UseLabel=options.UseLabel);
                            if ~isempty(childLines)
                                if options.UseLabel
                                    label = node.meta.label;
                                else
                                    label = string(node.key());
                                end

                                lines = [lines, ...
                                    indent_s + label + ":", ...
                                    childLines]; %#ok<AGROW>
                            end
                        end

                        follow = options.Full;

                    otherwise
                        if options.Full && isfield(obj.Scheme,'content')
                            for k = 1:numel(obj.Scheme.content) % FIXME: duplicated code from above
                                if k > 1 
                                    lines = [lines, ""]; %#ok<AGROW>
                                end

                                node = ana.config.scheme(obj.Scheme.content{k});
                                [childLines,~] = node.description(indent+1,Full=options.Full,UseLabel=options.UseLabel);
                                if ~isempty(childLines)
                                    if options.UseLabel
                                        label = node.meta.label;
                                    else
                                        label = string(node.key());
                                    end

                                    lines = [lines, ...
                                        indent_s + label + ":", ...
                                        childLines]; %#ok<AGROW>
                                end
                            end
                        end
                end
            end
        end

        function res = title(obj)
            %TITLE      Get the effective documentation title.
            %   Returns the normalized meta.title or "Documentation" if absent.
            arguments
                obj (1,1) ana.config.scheme
            end

            meta = obj.meta();

            if isfield(meta,'title')
                res = meta.title;
            else
                res = "Documentation";
            end
        end

        function res = brief(obj)
            %BRIEF      Get the standalone brief description.
            %   Returns meta.brief or an empty string if absent.
            arguments
                obj (1,1) ana.config.scheme
            end

            meta = obj.meta();

            if isfield(meta,'brief')
                res = meta.brief;
            else
                res = "";
            end
        end

        function describe(obj,wr,options)
            %DESCRIBE   Write documentation for a scheme or node.
            %
            %   sch.describe(wr,Name=Value,...) writes to an ana.io.writer.
            %   Title and brief form the basic documentation.
            %
            %   Format     "markdown" (default), "text" or "html".
            %   Recursive  Include subordinate data definitions (default false).
            %   Detail     Include supplementary detail (default false).
            %   Prefix     Prefix each line, e.g. "# " for YAML comments.
            %              Defaults to an empty string.
            %
            %   For an in-memory result:
            %       wr = ana.io.writer();
            %       sch.describe(wr,Recursive=true,Detail=true);
            %       markdown = string(wr);
            %
            %   See also ana.io.writer, ana.file.markdown.text,
            %            ana.file.markdown.html, ana.ui.markdown.
            arguments
                obj (1,1) ana.config.scheme
                wr (1,1) ana.io.writer
                options.Format (1,1) string {mustBeMember(options.Format, ...
                    ["text","html","markdown"])} = "markdown"
                options.Recursive (1,1) logical = false
                options.Detail (1,1) logical = false
                options.Prefix (1,1) string = ""
            end

            if isfield(obj.Scheme, 'version')
                level = 0;
            else
                level = 1;
            end

            obj.describe_(wr,level,Format=options.Format,Recursive=options.Recursive,Detail=options.Detail,Prefix=options.Prefix);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
