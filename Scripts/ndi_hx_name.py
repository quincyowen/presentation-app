def ndi_hx_name(name):
    """NDI output naming. Strip whitespace from name. If the result already ends with " HX3" (case-insensitive) return it as is; otherwise return it with " HX3" appended."""
    stripped_name = name.strip()
    if stripped_name.lower().endswith(" hx3"):
        return stripped_name
    else:
        return stripped_name + " HX3"
