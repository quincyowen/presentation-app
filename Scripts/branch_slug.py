import re

def branch_name(title, prefix="llm"):
    """Make a git branch name "<prefix>/<slug>". slug: lowercase the title, replace every run of characters that are not a-z or 0-9 with "-", strip "-" from both ends, then cut to 40 characters and strip "-" again. An empty slug becomes "work"."""
    slug = re.sub(r'[^a-z0-9]+', '-', title.lower()).strip('-')
    if not slug:
        slug = "work"
    slug = slug[:40].rstrip('-')
    return f"{prefix}/{slug}"
