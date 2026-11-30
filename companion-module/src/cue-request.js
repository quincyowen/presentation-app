export function fireCueRequest(id) {
    if (id == null) {
        id = '';
    } else {
        id = String(id).trim().toLowerCase();
    }

    if (id === '' || !/^[a-z0-9-]+$/.test(id)) {
        return null;
    }

    return { method: 'POST', path: `/v1/cues/${id}/fire`, body: {} };
}
