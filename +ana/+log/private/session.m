function sess = session()
    persistent attempted session

    if ~isobject(session) || ~isvalid(session)
        if isempty(attempted)
            attempted = true;
            try
                session = ana.session();
            catch
                session = [];
            end
    
            % attempted is not reset, because there's not need 
            % to retry ana.session if it failed once
        end
    
        % Let the logger continue to work on stdout in case there
        % are errors in ana.session.
        if ~isstruct(session) && (~isobject(session) || ~isvalid(session))
            session = struct(...
                LogLevel = ana.log.level.DEBUG,...
                LogInstances = {{}});
        end
    end

    sess = session;
end