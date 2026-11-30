function toSeconds(value) {
    const number = Number(value)
    return Number.isFinite(number) && number > 0 ? number : 0
}
// Stub for the PC worker: replace the function bodies. The API below is final.
export function clearToLogo() {
    return { method: 'POST', path: '/v1/clear-to-logo', body: {} }
}
export function loadDemoService() {
    return { method: 'POST', path: '/v1/service/demo', body: {} }
}
export function stageMessage(text) {
    return { method: 'POST', path: '/v1/stage/message', body: { text: String(text ?? '') } }
}
export function startTimer(options = {}) {
    const name = String(options.name ?? '').trim() || 'Timer';
    const mode = options.mode === 'elapsed' ? 'elapsed' : 'countdown';
    const seconds = toSeconds(options.seconds);
    return { method: 'POST', path: '/v1/timers', body: { name, mode, seconds } }
}
export function clearTimer(name) {
    const trimmed = String(name ?? '').trim();
    if (trimmed === '') {
        throw new Error('Timer name is required');
    }
    return { method: 'DELETE', path: '/v1/timers/' + encodeURIComponent(trimmed) }
}
export function autoAdvance(seconds) {
    return { method: 'POST', path: '/v1/auto-advance', body: { seconds: toSeconds(seconds) } }
}
