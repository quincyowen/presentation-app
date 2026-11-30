// Stub for the PC worker: replace the function bodies. The API below is final.
export const LAYERS = ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio']
export function clearLayerPath(layer) {
    if (typeof layer === 'string' && LAYERS.includes(layer)) {
        return '/v1/layers/' + layer + '/clear';
    } else {
        return null;
    }
}
export function layerChoices() {
    return LAYERS.map((id) => ({ id, label: id }));
}
