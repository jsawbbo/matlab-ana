classdef testnode < matlab.unittest.TestCase
    methods (Test)
        function childIndexing(tc)
            root = ana.file.xml.node(Children={});
            a = ana.file.xml.node(Name="a",Data="text");
            b = ana.file.xml.node(Name="b",Children={});
            root(end+1) = a;
            root(end+1) = b;
            tc.verifyEqual(size(root),[1 2]);
            tc.verifyTrue(root(1) == a);
            tc.verifyEqual(root(1:2),{a,b});
            root(1).Name = "changed";
            tc.verifyEqual(a.Name,"changed");
            root(1) = [];
            tc.verifyTrue(root(1) == b);
        end

        function preservesMixedContent(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder,'mixed.xml');
            fid = fopen(filename,'w');
            fprintf(fid,'%s','<p>Hello <b>world</b>!<!--note--></p>');
            fclose(fid);
            doc = ana.file.xml.load(filename);
            p = doc(1);
            tc.verifyEqual(p.Name,'p');
            tc.verifyEqual(p(1).Data,'Hello ');
            tc.verifyEqual(p(2).Name,'b');
            tc.verifyEqual(p(3).Data,'!');
            tc.verifyEqual(p(4).Type,8);
            tc.verifyEqual(p(4).Data,'note');
        end
    end
end
