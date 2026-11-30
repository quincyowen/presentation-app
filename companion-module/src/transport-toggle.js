export function transportToggleRequest(kind, enabled) {
    if (kind !== 'loop' && kind !== 'vamp' && kind !== 'immediate') {
        return null;
    }
    enabled = enabled === false ? false : true;
    return {
        method: 'POST',
        path: `/v1/transport/${kind}`,
        body: { enabled }
    };
}
