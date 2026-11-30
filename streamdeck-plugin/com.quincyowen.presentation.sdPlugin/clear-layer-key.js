function clearLayerKeyRequest(message) {
    if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.clearlayer') {
        return null;
    }

    const layer = message.payload && message.payload.settings && message.payload.settings.layer;
    const validLayers = ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio'];

    if (!validLayers.includes(layer)) {
        return null;
    }

    return { path: `/v1/layers/${layer}/clear`, body: {} };
}
module.exports = { clearLayerKeyRequest }
