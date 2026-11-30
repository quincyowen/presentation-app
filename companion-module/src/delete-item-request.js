export function deleteItemRequest(id) {
    if (id === null || id === undefined || String(id).trim() === '') {
        return null;
    }
    const trimmedId = String(id).trim();
    return { method: 'DELETE', path: '/v1/build/items/' + encodeURIComponent(trimmedId) };
}
