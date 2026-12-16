classdef uuid
    %ana.type.uuid      Representation of UUID.
    %
    %   FIXME
    %

    properties(SetAccess = immutable)
        Bytes (1,16) uint8

        Version
        Timestamp
        Node
        Namespace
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
            %
            arguments
                text = []
                options.Version = 0
                options.Node = []
                options.Namespace = []
            end

            if isempty(text)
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
                    case 3
                        % FIXME
                    case 4
                        id = java.util.UUID.randomUUID();
                        obj.Bytes = uint8(sscanf(erase(char(id.toString()), '-'), '%2x').');
                    case 5
                        % FIXME
                    case 6
                        % FIXME
                    case 7
                        id = java.util.UUID.randomUUID();
                        obj.Bytes = uint8(sscanf(erase(char(id.toString()), '-'), '%2x').');
                        epoch = datetime(1970,1,1,'TimeZone','UTC');
                        obj.Timestamp = uint64(floor(seconds(datetime('now','TimeZone','UTC') - epoch) * 1e3));
                        for k = 1:6
                            obj.Bytes(k) = uint8(bitand(bitshift(obj.Timestamp, -8*(6-k)), uint64(255)));
                        end
                        obj.Bytes(7) = bitor(bitand(obj.Bytes(7), uint8(15)), uint8(112));
                    otherwise
                        error("ANA:UUID:InvalidVersion", "Invalid version, must be 1-7.")
                end
            else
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
                    case 2
                        % FIXME
                    case 3
                        % FIXME
                    case 4
                        % No timestamp or node identifier.
                    case 5
                        % FIXME
                    case 6
                        % FIXME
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
