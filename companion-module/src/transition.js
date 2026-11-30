// Stub for the PC worker: replace the function bodies. The API below is final.
export function transitionRequest(layer, kind, duration) {
    const validLayers = ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio'];
    if (!validLayers.includes(layer)) {
        return null;
    }

    kind = ['cut', 'dissolve', 'wipe'].includes(kind) ? kind : 'cut';

    duration = Number(duration);
    if (!isFinite(duration)) {
        duration = 0;
    }
    duration = Math.min(Math.max(duration, 0), 10);

    return {
        method: 'POST',
        path: `/v1/layers/${layer}/transition`,
        body: { kind, duration }
    };
}
