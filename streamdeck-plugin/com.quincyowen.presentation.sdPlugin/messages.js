// Stub for the PC worker: replace the function bodies. The API below is final.
function registerMessage(event, uuid) {
    return JSON.stringify({ event, uuid });
}
function setTitleMessage(context, title) {
    return JSON.stringify({
        event: 'setTitle',
        context,
        payload: { title: String(title ?? ''), target: 0 }
    });
}
function parseMessage(data) {
    try {
        const value = JSON.parse(String(data));
        return (typeof value === 'object' && value !== null && !Array.isArray(value)) ? value : null;
    } catch {
        return null;
    }
}
module.exports = { registerMessage, setTitleMessage, parseMessage }
