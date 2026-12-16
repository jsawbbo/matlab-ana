classdef uuid
    %ana.type.uuid      Representation of UUID.
    %
    %   Generate name-based UUIDs using Version=3 or 5, Namespace and Name.
    %   Generate custom UUIDv8 using Version=8 and Bytes (16 uint8 values).
    %   Version=15 generates the special Max UUID, not a UUID version.
    %   UUIDv2 generation is not supported.
    %

    properties(SetAccess = immutable)
        Bytes (1,16) uint8

        Version
        Timestamp
        Node
    end

    methods(Static, Hidden)
        function time = timev1_()
            %ana.type.uuid.timev1_      Get time for UUIDv1 (100ns resolution).
            %

            persistent lasttime 
            if isempty(lasttime)
                lasttime = uint64(0);
            end

            while true
                epoch = datetime(1970,1,1,'TimeZone','UTC');
                now = datetime('now','TimeZone','UTC');
    
                time = uint64(seconds(now - epoch) * 1e7) ...
                    + uint64(122192928000000000);

                if time > lasttime
                    lasttime = time;
                    break
                end
                pause(1e-7)
            end
        end

        function bytes = nodeid_()
            %ana.type.uuid.nodeid_  Get node ID for UUIDv1.
            interfaces = java.net.NetworkInterface.getNetworkInterfaces();

            while interfaces.hasMoreElements()
                iface = interfaces.nextElement();
                mac = iface.getHardwareAddress();

                if ~isempty(mac) && numel(mac) == 6
                    bytes = typecast(int8(mac), 'uint8').';
                    break;
                end
            end
        end
    end

    methods
        function obj = uuid(text, options)
            %UUID       Create an instance of this class.
            %   Text must use the 8-4-4-4-12 hexadecimal UUID format.
            %
            arguments
                text = []
                options.Version = 0
                options.Node = []
                options.Namespace = []
                options.Name = []
                options.Bytes = []
            end

            if isequal(text,[])
                obj.Version = options.Version;
                switch (options.Version)
                    case 0
                        obj.Bytes = zeros(1,16,'uint8');
                    case 1
                        obj.Timestamp = obj.timev1_();
                        obj.Node = options.Node;
                        if isempty(obj.Node)
                            obj.Node = obj.nodeid_();
                        end
                        timeLow = bitand(obj.Timestamp, uint64(2^32 - 1));
                        timeMid = bitand(bitshift(obj.Timestamp, -32), uint64(2^16 - 1));
                        timeHigh = bitor(bitand(bitshift(obj.Timestamp, -48), uint64(2^12 - 1)), uint64(1) * 2^12);
                        node = [obj.Node(:)]';
                        obj.Bytes = [typecast(swapbytes(uint32(timeLow)), 'uint8'), ...
                            typecast(swapbytes(uint16(timeMid)), 'uint8'), ...
                            typecast(swapbytes(uint16(timeHigh)), 'uint8'), uint8(128), uint8(0), node];
                    case 2
                        error("ANA:UUID:NotSupported", "UUID v2 (DCE Security) is not supported.")
                    case {3,5}
                        assert(~isempty(options.Namespace) && ~isempty(options.Name), ...
                            "ANA:UUID:MissingName", "Namespace and Name are required.");
                        namespace = options.Namespace;
                        if ~isa(namespace, 'ana.type.uuid')
                            namespace = ana.type.uuid(namespace);
                        end
                        name = unicode2native(char(options.Name), 'UTF-8');
                        if options.Version == 3
                            algorithm = 'MD5';
                        else
                            algorithm = 'SHA-1';
                        end
                        digest = java.security.MessageDigest.getInstance(algorithm);
                        digest.update(typecast([namespace.Bytes, name(:).'], 'int8'));
                        bytes = typecast(int8(digest.digest()), 'uint8');
                        bytes = bytes(:).';
                        bytes = bytes(1:16);
                        bytes(7) = bitor(bitand(bytes(7), uint8(15)), uint8(16*options.Version));
                        bytes(9) = bitor(bitand(bytes(9), uint8(63)), uint8(128));
                        obj.Bytes = bytes;
                    case 4
                        id = java.util.UUID.randomUUID();
                        obj.Bytes = uint8(sscanf(erase(char(id.toString()), '-'), '%2x').');
                    case 6
                        id = ana.type.uuid(Version=1, Node=options.Node);
                        obj.Timestamp = id.Timestamp;
                        obj.Node = id.Node;
                        bytes = id.Bytes;
                        for k = 1:6
                            bytes(k) = uint8(bitand(bitshift(obj.Timestamp, -12-8*(6-k)), uint64(255)));
                        end
                        bytes(7) = bitor(uint8(96), uint8(bitand(bitshift(obj.Timestamp,-8),uint64(15))));
                        bytes(8) = uint8(bitand(obj.Timestamp,uint64(255)));
                        obj.Bytes = bytes;
                    case 7
                        id = java.util.UUID.randomUUID();
                        obj.Bytes = uint8(sscanf(erase(char(id.toString()), '-'), '%2x').');
                        epoch = datetime(1970,1,1,'TimeZone','UTC');
                        obj.Timestamp = uint64(floor(seconds(datetime('now','TimeZone','UTC') - epoch) * 1e3));
                        for k = 1:6
                            obj.Bytes(k) = uint8(bitand(bitshift(obj.Timestamp, -8*(6-k)), uint64(255)));
                        end
                        obj.Bytes(7) = bitor(bitand(obj.Bytes(7), uint8(15)), uint8(112));
                    case 8
                        bytes = options.Bytes;
                        assert(isa(bytes,'uint8') && numel(bytes)==16, ...
                            "ANA:UUID:InvalidBytes", "UUIDv8 requires 16 uint8 values.");
                        bytes = bytes(:).';
                        bytes(7) = bitor(bitand(bytes(7),uint8(15)),uint8(128));
                        bytes(9) = bitor(bitand(bytes(9),uint8(63)),uint8(128));
                        obj.Bytes = bytes;
                    case 15
                        obj.Bytes = repmat(uint8(255),1,16);
                    otherwise
                        error("ANA:UUID:InvalidVersion", "Unsupported UUID version or special value.")
                end

            elseif isa(text, 'ana.type.uuid')
                obj = text;
            else
                assert((ischar(text) && isrow(text)) || ...
                    (isstring(text) && isscalar(text) && ~ismissing(text)), ...
                    "ANA:UUID:InvalidFormat", "Expected a UUID string.");
                pattern = '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                obj.Version = bitshift(obj.Bytes(7), -4);

                switch (obj.Version)
                    case 1
                        bytes = obj.Bytes;
                        
                        low  = uint64(typecast(bytes(1:4), 'uint32'));
                        mid  = uint64(typecast(bytes(5:6), 'uint16'));
                        high = uint64(typecast(bytes(7:8), 'uint16'));
                        
                        [~,~,endian] = computer;
                        if endian == 'L'
                            low  = uint64(swapbytes(uint32(low)));
                            mid  = uint64(swapbytes(uint16(mid)));
                            high = uint64(swapbytes(uint16(high)));
                        end
                        
                        obj.Timestamp = bitor( ...
                            bitshift(bitand(high, uint64(0x0FFF)), 48), ...
                            bitor(bitshift(mid, 32), low));
                        
                        obj.Node = bytes(11:16);
                    case {2,3,4,5,8}
                        % No complete timestamp or node metadata decoded.
                    case 6
                        time = uint64(0);
                        for k = 1:6
                            time = bitor(bitshift(time,8),uint64(obj.Bytes(k)));
                        end
                        time = bitor(bitshift(time,4),uint64(bitand(obj.Bytes(7),uint8(15))));
                        obj.Timestamp = bitor(bitshift(time,8),uint64(obj.Bytes(8)));
                        obj.Node = obj.Bytes(11:16);
                    case 7
                        obj.Timestamp = uint64(0);
                        for k = 1:6
                            obj.Timestamp = bitor(bitshift(obj.Timestamp, 8), uint64(obj.Bytes(k)));
                        end
                end
            end
        end

        function res = string(obj)
            %STRING     String representation.
            %
            bytes = obj.Bytes;
            res = sprintf('%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x', bytes);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
;
                assert(strlength(text) == 36 && ~isempty(regexp(char(text), pattern, 'once')), ...
                    "ANA:UUID:InvalidFormat", "Invalid UUID format.");
                obj.Bytes = uint8(sscanf(erase(char(text), '-'), '%2x').');
                obj.Version = bitshift(obj.Bytes(7), -4);

                switch (obj.Version)
                    case 1
                        bytes = obj.Bytes;
                        
                        low  = uint64(typecast(bytes(1:4), 'uint32'));
                        mid  = uint64(typecast(bytes(5:6), 'uint16'));
                        high = uint64(typecast(bytes(7:8), 'uint16'));
                        
                        [~,~,endian] = computer;
                        if endian == 'L'
                            low  = uint64(swapbytes(uint32(low)));
                            mid  = uint64(swapbytes(uint16(mid)));
                            high = uint64(swapbytes(uint16(high)));
                        end
                        
                        obj.Timestamp = bitor( ...
                            bitshift(bitand(high, uint64(0x0FFF)), 48), ...
                            bitor(bitshift(mid, 32), low));
                        
                        obj.Node = bytes(11:16);
                    case {2,3,4,5,8}
                        % No complete timestamp or node metadata decoded.
                    case 6
                        time = uint64(0);
                        for k = 1:6
                            time = bitor(bitshift(time,8),uint64(obj.Bytes(k)));
                        end
                        time = bitor(bitshift(time,4),uint64(bitand(obj.Bytes(7),uint8(15))));
                        obj.Timestamp = bitor(bitshift(time,8),uint64(obj.Bytes(8)));
                        obj.Node = obj.Bytes(11:16);
                    case 7
                        obj.Timestamp = uint64(0);
                        for k = 1:6
                            obj.Timestamp = bitor(bitshift(obj.Timestamp, 8), uint64(obj.Bytes(k)));
                        end
                end
            end
        end

        function res = string(obj)
            %STRING     String representation.
            %
            bytes = obj.Bytes;
            res = sprintf('%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x', bytes);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
