export function moveItemRequest(id, direction) {
    if (id == null || String(id).trim() === '') {
        return null;
    }
    id = String(id).trim();
    direction = Number(direction) < 0 ? -1 : 1;
    return {
        method: 'POST',
        path: '/v1/build/items/move',
        body: { id, direction }
    };
}
