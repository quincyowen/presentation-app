// Stub for the PC worker: replace the function bodies. The API below is final.
export function maskRequest(enabled, inset) {
    enabled = enabled === false ? false : true;
    inset = typeof inset === 'undefined' ? 0.08 : Number(inset);
    if (!isFinite(inset)) {
        inset = 0.08;
    } else {
        inset = Math.max(0, Math.min(0.45, inset));
    }
    return { method: 'POST', path: '/v1/mask', body: { enabled, inset } };
}
