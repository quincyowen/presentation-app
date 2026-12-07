def md_row(cells):
    """Render one Markdown table row from a list of strings: "| " + cells joined by " | " + " |". An empty list gives "| |". Do not escape anything."""
    return "| " + " | ".join(cells) + " |" if cells else "| |"
