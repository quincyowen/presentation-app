import re

def expand_variables(text, values):
    """Expand Companion-style variables "$(module:name)" in text using the dict values keyed "module:name". Unknown variables are kept as they are. Use re.sub with the pattern r"\$\(([A-Za-z0-9_-]+:[A-Za-z0-9_-]+)\)"; values are converted with str()."""
    pattern = r"\$\(([A-Za-z0-9_-]+:[A-Za-z0-9_-]+)\)"
    def replace_var(match):
        key = match.group(1)
        return str(values.get(key, match.group(0)))
    return re.sub(pattern, replace_var, text)
