// Stub for the PC worker: replace the function bodies. The API below is final.
export function lookRequest(name) {
    name = name ? name.trim() : 'Audience';
    return { method: 'POST', path: '/v1/look', body: { name } };
}
export function propRequest(name) {
    name = name ? name.trim() : null;
    return name ? { method: 'POST', path: '/v1/props', body: { name } } : null;
}
