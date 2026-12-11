function res = icon(name, hfigure)
    %ana.ui.icon        Get path to icon (in resources directory).
    %
    %  Default extension is svg, png.
    %
    arguments
        name (1,1) string
        hfigure = []
    end

    style = "light";
    if ~isempty(hfigure) && isprop(hfigure,'Theme')
        style = string(hfigure.Theme.BaseColorStyle);
    end
    
    toolboxdir = ana.os.paths('toolboxdir');
    iconsdir = toolboxdir / "resources" / "icons";

    res = string(iconsdir / "ana.png");

    styles = ["",style + "/"];
    for sty = styles
        extensions = ["",".png",".svg"];
        for ext = extensions
            tmp = iconsdir / sty + name + ext;
            if isfile(tmp)
                res = string(tmp);
                return
            end
        end
    end
end