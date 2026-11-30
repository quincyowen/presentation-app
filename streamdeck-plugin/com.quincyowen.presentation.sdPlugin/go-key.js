// Stub for the PC worker: replace the function bodies. The API below is final.
function goKeyRequest(message) {
    if (typeof message !== 'object' || message === null || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.go') {
        return null;
    }

    let slide = 0;
    if (message.payload && message.payload.settings && typeof message.payload.settings.slide !== 'undefined') {
        slide = Number(message.payload.settings.slide);
        if (!Number.isFinite(slide) || slide < 0) {
            slide = 0;
        }
    }

    return { path: '/v1/go', body: { slide: Math.floor(slide) } };
}
module.exports = { goKeyRequest }
