// Stub for the PC worker: replace the function bodies. The API below is final.
export function switchWorkspaceRequest(slug) {
    if (typeof slug !== 'string') {
        return null;
    }

    slug = slug.trim();

    if (!/^[a-z0-9-]{1,48}$/.test(slug)) {
        return null;
    }

    return { method: 'POST', path: `/v1/workspaces/${slug}`, body: {} };
}
