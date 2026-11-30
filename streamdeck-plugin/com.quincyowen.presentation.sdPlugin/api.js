// Stub for the PC worker: replace the function bodies. The API below is final.
function apiBase(value) {
    const text = String(value ?? '').trim();
    if (!/^https?:\/\//i.test(text)) {
        return 'http://127.0.0.1:8742';
    }
    return text.replace(/\/+$/, '');
}
module.exports = { apiBase }
