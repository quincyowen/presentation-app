// Stub for the PC worker: replace the function bodies. The API below is final.
export function layerTextRequest(layer, text) {
    const validLayers = ['announcements', 'overlay', 'messages'];
    if (!validLayers.includes(layer)) {
        return null;
    }
    text = String(text ?? '');
    return {
        method: 'POST',
        path: `/v1/layers/${layer}/text`,
        body: { text }
    };
}
