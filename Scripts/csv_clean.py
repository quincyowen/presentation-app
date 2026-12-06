def clean_row(cells):
    """For each cell: text = "" if the cell is None, else str(cell). Clean it with " ".join(text.split()). Collect the results in order. Then remove empty strings from the END of the list only (empty strings before a non-empty one stay). Return the list."""
    cleaned_cells = []
    for cell in cells:
        text = "" if cell is None else str(cell)
        cleaned_text = " ".join(text.split())
        cleaned_cells.append(cleaned_text)
    
    # Remove empty strings from the end of the list
    while cleaned_cells and cleaned_cells[-1] == "":
        cleaned_cells.pop()
    
    return cleaned_cells
