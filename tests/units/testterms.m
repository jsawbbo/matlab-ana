classdef testterms < matlab.unittest.TestCase
    %TESTTERMS   Unit catalog and conversion factors.

    methods(Test)
        function catalog(tc)
            %CATALOG   Symbols are unique and entries are elementary terms.
            [terms,lengths,indexes,names] = ana.units.term.catalog();
            tc.verifyEqual(names,[terms.Name]);
            tc.verifyEqual(lengths,sort(strlength(names),'descend'));
            tc.verifyEqual(lengths,strlength(names(indexes)));
            tc.verifyClass(terms,'ana.units.term');
            tc.verifySize(terms,[numel(terms),1]);
            names = [terms.Name];
            tc.verifyEqual(numel(unique(names)),numel(names));
            for k = 1:numel(terms)
                tc.verifyTrue(terms(k).Exponent == 1);
                tc.verifyEqual(double(terms(k).Prefix),1);
                governor = terms(k).Governor;
                if governor.iscompatible()
                    tc.verifyGreaterThan(governor.forward(1)-governor.forward(0),0);
                end
            end
        end

        function opaqueUnits(tc)
            %OPAQUEUNITS   Recognize logarithmic symbols without conversion.
            terms = ana.units.term.catalog();
            for name = ["dB","Np"]
                term = terms([terms.Name] == name);
                tc.assertNumElements(term,1);
                governor = term.Governor;
                tc.verifyFalse(governor.iscompatible());
                tc.verifyError(@() governor.forward(1),"ANA:Units:IncompatibleUnit");
            end
        end

        function affineCompatibility(tc)
            %AFFINECOMPATIBILITY   Reject coefficients outside the conversion model.
            import ana.units.governors.affine
            for A = [0 -1 NaN Inf 1i]
                governor = affine(A);
                tc.verifyFalse(governor.iscompatible());
            end
            for B = [NaN Inf 1i]
                governor = affine(1,B);
                tc.verifyFalse(governor.iscompatible());
            end
        end

        function informationUnits(tc)
            %INFORMATIONUNITS   Distinguish bit and byte from barn.
            terms = ana.units.term.catalog();
            tc.verifyTerm(terms,"b",zeros(1,7),1);
            tc.verifyTerm(terms,"B",zeros(1,7),8);
            tc.verifyTerm(terms,"bit",zeros(1,7),1);
            tc.verifyTerm(terms,"byte",zeros(1,7),8);
            tc.verifyTerm(terms,"barn",[2 0 0 0 0 0 0],1e-28);
        end

        function siDimensions(tc)
            %SIDIMENSIONS   Check the UCUM-derived dimensional basis.
            terms = ana.units.term.catalog();
            tc.verifyTerm(terms,"N",[1 -2 1 0 0 0 0],1e3);
            tc.verifyTerm(terms,"A",[0 -1 0 0 0 1 0],1);
            tc.verifyTerm(terms,"J",[2 -2 1 0 0 0 0],1e3);
            tc.verifyTerm(terms,"V",[2 -2 1 0 0 -1 0],1e3);
            tc.verifyTerm(terms,"F",[-2 2 -1 0 0 2 0],1e-3);
            tc.verifyTerm(terms,"Gy",[2 -2 0 0 0 0 0],1);
            tc.verifyTerm(terms,"lm",[0 0 0 2 0 0 1],1);
            tc.verifyTerm(terms,"mol",zeros(1,7),6.02214076e23);
        end

        function conversions(tc)
            %CONVERSIONS   Check selected noncoherent and affine units.
            terms = ana.units.term.catalog();
            tc.verifyTerm(terms,"L",[3 0 0 0 0 0 0],1e-3);
            tc.verifyTerm(terms,"in",[1 0 0 0 0 0 0],0.0254);
            tc.verifyTerm(terms,"ft",[1 0 0 0 0 0 0],0.3048);
            tc.verifyTerm(terms,"°",[0 0 0 1 0 0 0],pi/180);
            tc.verifyTerm(terms,"°C",[0 0 0 0 1 0 0],1,273.15);
            tc.verifyTerm(terms,"°F",[0 0 0 0 1 0 0],5/9,273.15-32*5/9);
            tc.verifyTerm(terms,"degF",[0 0 0 0 1 0 0],5/9,273.15-32*5/9);
            tc.verifyTerm(terms,"eV",[2 -2 1 0 0 0 0],1.602176634e-16);
            tc.verifyTerm(terms,"M",[-3 0 0 0 0 0 0],6.02214076e26);
        end
    end

    methods(Access=private)
        function verifyTerm(tc,terms,name,dim,factor,offset)
            %VERIFYTERM   Check a single named entry against expected values.
            arguments
                tc
                terms ana.units.term
                name (1,1) string
                dim (1,7) double
                factor (1,1) double
                offset (1,1) double = 0
            end
            term = terms([terms.Name] == name);
            tc.assertNumElements(term,1);
            tc.verifyTrue(all(term.Dimension.Dim == ana.type.rational(dim)));
            governor = term.Governor;
            tc.verifyEqual(governor.offset(),offset);
            tc.verifyEqual(governor.scale(),factor,'RelTol',1e-14);
            tc.verifyEqual(governor.forward(0),offset);
            tc.verifyEqual(governor.forward(1),factor+offset,'RelTol',1e-14);
            tc.verifyEqual(governor.inverse(governor.forward(1)),1,'AbsTol',1e-12);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
