classdef testcatalog < matlab.unittest.TestCase
    %TESTCATALOG Contract and regression tests for string-keyed records.

    methods (Test)
        function emptyCatalog(tc)
            c = ana.config.node.catalog();
            tc.verifyTrue(isempty(c));
            tc.verifyEqual(numel(c),0);
            tc.verifyEmpty(c.keys());
            tc.verifyClass(c.get(),'ana.type.dict');
            tc.verifyEqual(strtrim(c.dump()),"{}");
        end

        function insertionAndReplacement(tc)
            c = ana.config.node.catalog();
            c("b") = struct('count',1);
            c("a") = struct('count',2);
            row = c("b");
            c("b") = struct('count',3);
            tc.verifyEqual(c.keys(),["b","a"]);
            tc.verifyTrue(c("b") == row);
            tc.verifyEqual(testcatalog.field(c,"b","count"),3);
        end

        function stringConversion(tc)
            c = ana.config.node.catalog();
            c(1) = struct('count',1);
            c('1') = struct('count',2);
            tc.verifyEqual(numel(c),1);
            tc.verifyTrue(isfield(c,1));
            tc.verifyEqual(testcatalog.field(c,"1","count"),2);
        end

        function urlKey(tc)
            c = ana.config.node.catalog();
            url = ana.type.url("ssh://git@example.org/lab/resources.git");
            c(url) = struct('count',1);
            tc.verifyTrue(isfield(c,url));
            tc.verifyEqual(c.keys(),string(url));
            tc.verifyTrue(c(url) == c(string(url)));
        end

        function missingKeyRejected(tc)
            c = ana.config.node.catalog();
            tc.verifyError(@() c.set(string(missing),struct('count',1)), ...
                'ANA:Config:InvalidIndex');
            tc.verifyTrue(isempty(c));
        end

        function selection(tc)
            c = ana.config.node.catalog();
            c.set("a",struct('count',1),"b",struct('count',2));
            rows = c(["b","a"]);
            tc.verifyClass(rows,'cell');
            tc.verifyTrue(rows{1} == c("b"));
            tc.verifyTrue(rows{2} == c("a"));
            rows = c(:);
            tc.verifyTrue(rows{1} == c("a"));
            tc.verifyTrue(rows{2} == c("b"));
            tc.verifyEmpty(c(strings(1,0)));
        end

        function multipleAssignment(tc)
            c = ana.config.node.catalog();
            c(["a","b"]) = {struct('count',1),struct('count',2)};
            tc.verifyEqual(c.keys(),["a","b"]);
            tc.verifyEqual(testcatalog.field(c,"b","count"),2);
        end

        function chainedAssignmentPreservesHandles(tc)
            c = ana.config.node.catalog();
            c("a") = struct('count',1);
            row = c("a");
            leaf = row.count;
            c("a").count = 9;
            tc.verifyTrue(c("a") == row);
            tc.verifyTrue(row.count == leaf);
            tc.verifyEqual(testcatalog.field(c,"a","count"),9);
        end

        function mappingReplacement(tc)
            c = ana.config.node.catalog();
            c("old") = struct('count',1);
            old = c("old");
            c.set(ana.type.dict("new/key",struct('count',2)));
            tc.verifyEqual(c.keys(),"new/key");
            tc.verifyEmpty(old.parent());
            tc.verifyEqual(testcatalog.field(c,"new/key","count"),2);
            c.set([]);
            tc.verifyEqual(numel(c),1);
            c.set(ana.type.dict());
            tc.verifyTrue(isempty(c));
        end

        function fieldUpdates(tc)
            c = ana.config.node.catalog();
            c("a") = struct('count',1,'name',"alpha");
            c.set("a",{'count',2});
            tc.verifyEqual(testcatalog.field(c,"a","name"),"alpha");
            tc.verifyEqual(testcatalog.field(c,"a","count"),2);
        end

        function deletionAndParents(tc)
            c = ana.config.node.catalog();
            c.set("a",struct('count',1),"b",struct('count',2));
            a = c("a");
            b = c("b");
            tc.verifyTrue(a.parent() == c);
            c("a") = [];
            tc.verifyFalse(isfield(c,"a"));
            tc.verifyEmpty(a.parent());
            tc.verifyTrue(c("b") == b);
            c(:) = [];
            tc.verifyEmpty(b.parent());
            tc.verifyTrue(isempty(c));
        end

        function selectAndFieldnames(tc)
            c = ana.config.node.catalog();
            c.set("a",struct('count',1),"b",struct('name',"b"), ...
                "c",struct('count',1));
            tc.verifyEqual(c.select("count",1),["a","c"]);
            tc.verifyEmpty(c.select("absent",[]));
            tc.verifyEqual(sort(string(fieldnames(c))),["count";"name"]);
        end

        function yamlRoundTrip(tc)
            c = ana.config.node.catalog();
            names = ["ssh://git@example.org/lab/resources.git","a: b # c","on","1","null","a.b","a/b"];
            for k = 1:numel(names)
                c.set(names(k),struct('count',k));
            end
            data = ana.file.yaml.parse(c.dump(),ConvertToArray=false);
            restored = ana.config.node.catalog();
            restored.set(data);
            tc.verifyEqual(restored.keys(),names);
            for k = 1:numel(names)
                tc.verifyEqual(testcatalog.field(restored,names(k),"count"),k);
            end
        end

        function schemeValidation(tc)
            c = ana.config.node.catalog(Scheme=testcatalog.scheme());
            c.set("a",struct('count',1));
            tc.verifyTrue(c.validate(struct('count',2)));
            tc.verifyFalse(c.validate(struct('count',"bad")));
            tc.verifyError(@() c.set("b",struct('count',"bad")), ...
                'ANA:Config:ValidationFailed');
            tc.verifyError(@() c.set("b",struct('unknown',1)), ...
                'ANA:Config:ValidationFailed');
            tc.verifyEqual(c.keys(),"a");
        end

        function failedReplacementPreservesRecords(tc)
            c = ana.config.node.catalog(Scheme=testcatalog.scheme());
            c.set("a",struct('count',1));
            row = c("a");
            candidate = ana.type.dict("b",struct('count',2),"c",struct('count',"bad"));
            tc.verifyError(@() c.set(candidate),'ANA:Config:ValidationFailed');
            tc.verifyEqual(c.keys(),"a");
            tc.verifyTrue(c("a") == row);
            tc.verifyTrue(row.parent() == c);
        end

        function defaultsAndReset(tc)
            s = testcatalog.scheme();
            s.meta.default = struct('alpha',struct('count',3));
            c = ana.config.node.catalog(Scheme=s);
            tc.verifyEqual(testcatalog.field(c,"alpha","count"),3);
            c.clear();
            tc.verifyTrue(isempty(c));
            c.reset();
            tc.verifyEqual(c.keys(),"alpha");
            tc.verifyEqual(testcatalog.field(c,"alpha","count"),3);
        end

        function requiredRecordsAndFields(tc)
            s = testcatalog.scheme();
            s.meta.rules.required = true;
            s.content{2}.meta.rules.required = true;
            c = ana.config.node.catalog(Scheme=s);
            tc.verifyFalse(c.iscomplete());
            c.set("alpha",struct('name',"a"));
            [ok,missing] = c.iscomplete();
            tc.verifyFalse(ok);
            tc.verifyTrue(any(contains(string(missing),"alpha")));
            c.set("alpha",{'count',2});
            tc.verifyTrue(c.iscomplete());
        end

        function unsupportedPositionalOperations(tc)
            c = ana.config.node.catalog();
            tc.verifyError(@() size(c),'ANA:Concept:UnsupportedOperation');
            tc.verifyError(@() length(c),'ANA:Concept:UnsupportedOperation');
            tc.verifyError(@() cell(c),'ANA:Concept:UnsupportedOperation');
        end

        function nestedScheme(tc)
            s = struct('type','dict','content',{{testcatalog.scheme()}});
            s.content{1}.key = 'locations';
            c = ana.config.node.dict(Scheme=s);
            locations = c.locations;
            tc.verifyClass(locations,'ana.config.node.catalog');
            locations("a") = struct('count',2);
            tc.verifyEqual(testcatalog.field(locations,"a","count"),2);
        end

    end

    methods (Static, Access=private)
        function value = field(c,key,name)
            row = c(key);
            leaf = row.(name);
            value = leaf.get();
        end

        function s = scheme()
            s = struct('type','catalog','content',{{ ...
                struct('key','name','type','string'), ...
                struct('key','count','type','numeric')}});
        end
    end
end
% SPDX-License-Identifier: GPL-3.0-or-later
