// Stub for the PC worker: replace the function bodies. The API below is final.
export function totalDropped(json) {
    if (!Array.isArray(json?.outputs)) {
        return 0;
    }
    return json.outputs.reduce((sum, output) => {
        return sum + (typeof output.dropped === 'number' ? output.dropped : 0);
    }, 0);
}
export function droppingOutputs(json) {
    if (!Array.isArray(json?.outputs)) {
        return [];
    }
    return json.outputs
        .filter(output => typeof output === 'object' && output !== null && typeof output.dropped === 'number' && output.dropped > 0)
        .map(output => String(output.name ?? ''));
}
