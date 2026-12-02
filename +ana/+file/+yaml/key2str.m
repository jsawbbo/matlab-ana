function res = key2str(name)
    %ana.file.yaml.key2str      Format a key in YAML notation.
    %
    entry = ana.type.dict(string(name), {struct()});
    res = ana.file.yaml.dump(entry);
    suffix = " {}" + newline;
    assert(endsWith(res, suffix), "ANA:Config:InvalidYamlKey", ...
        "Could not format the YAML mapping key '%s'.", name);
    res = extractBefore(res, strlength(res) - strlength(suffix));
end
