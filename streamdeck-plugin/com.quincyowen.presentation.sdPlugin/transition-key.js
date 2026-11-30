function transitionKeyRequest(message) {
    if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.transition') {
        return null;
    }

    const settings = message.payload?.settings ?? {};
    const validLayers = ['slide', 'lowerThird', 'announcements', 'overlay', 'messages', 'background'];
    if (!validLayers.includes(settings.layer)) {
        return null;
    }

    const kind = ['cut', 'dissolve', 'wipe'].includes(settings.kind) ? settings.kind : 'dissolve';

    let duration = settings.duration;
    if (duration === null || duration === undefined || duration === '') {
        duration = 0.5;
    } else {
        const n = Number(duration);
        if (!Number.isFinite(n)) {
            duration = 0.5;
        } else if (n < 0) {
            duration = 0;
        } else if (n > 10) {
            duration = 10;
        } else {
            duration = n;
        }
    }

    return {
        path: `/v1/layers/${settings.layer}/transition`,
        body: { kind, duration }
    };
}
module.exports = { transitionKeyRequest }
