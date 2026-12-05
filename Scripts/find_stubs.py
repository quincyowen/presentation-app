MARKER = "// Stub for the PC worker"

def find_stubs(root: str) -> list:
    """Walk `root` with os.walk. Skip any directory named ".build" or ".git" (remove it from the dirs list
    so it is not entered). For every file ending in ".swift" whose text (read as UTF-8, errors="replace")
    contains MARKER, collect its path relative to root with "/" separators. Return the paths sorted."""
    import os

    stub_paths = []

    for dirpath, dirs, files in os.walk(root):
        # Skip .build and .git directories
        dirs[:] = [d for d in dirs if d not in [".build", ".git"]]

        for file in files:
            if file.endswith(".swift"):
                file_path = os.path.join(dirpath, file)
                with open(file_path, 'r', encoding='utf-8', errors='replace') as f:
                    if MARKER in f.read():
                        # Collect the path relative to root
                        rel_path = os.path.relpath(file_path, root)
                        # Convert Windows path separators to "/"
                        rel_path = rel_path.replace("\\", "/")
                        stub_paths.append(rel_path)

    return sorted(stub_paths)
