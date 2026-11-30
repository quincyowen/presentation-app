export function transportFadeRequest(seconds) {
    let body = {};

    if (seconds === null || seconds === undefined || seconds === '' || (typeof seconds === 'string' && seconds.trim() === '') || !Number.isFinite(Number(seconds))) {
        return { method: 'POST', path: '/v1/transport/fade', body };
    }

    body.seconds = Math.min(Math.max(Number(seconds), 0), 30);

    return { method: 'POST', path: '/v1/transport/fade', body };
}
