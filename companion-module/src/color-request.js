// Stub for the PC worker: replace the function bodies. The API below is final.
export function layerColorRequest(layer, r, g, b) {
    if (layer !== 'screenColor' && layer !== 'background') {
        return null;
    }

    const clamp = (value) => {
        const num = Number(value);
        return Math.min(255, Math.max(0, !isFinite(num) ? 0 : num)) / 255;
    };

    return {
        method: 'POST',
        path: `/v1/layers/${layer}/color`,
        body: {
            r: clamp(r),
            g: clamp(g),
            b: clamp(b),
            a: 1
        }
    };
}
