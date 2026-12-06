def split_sections(text):
    """Split lyric text into sections. Lines are split on "\n"; each line is stripped with rstrip(). Blank lines separate sections (several blank lines count as one). Return a list of sections, each a list of its lines with no empty sections."""
    sections = []
    current_section = []
    
    for line in text.split('\n'):
        stripped_line = line.rstrip()
        if stripped_line:
            current_section.append(stripped_line)
        elif current_section:
            sections.append(current_section)
            current_section = []
    
    if current_section:
        sections.append(current_section)
    
    return sections
