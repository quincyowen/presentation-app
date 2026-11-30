// Stub for the PC worker: replace the function bodies. The API below is final.
export function goToSlideRequest(value) {
    const index = Math.max(0, Math.min(9999, Math.trunc(Number(value) || 0)));
    return { method: 'POST', path: '/v1/go', body: { slide: index } };
}
export function goToItemRequest(value) {
    const index = Math.max(0, Math.min(9999, Math.trunc(Number(value) || 0)));
    return { method: 'POST', path: `/v1/items/${index}/go`, body: {} };
}
