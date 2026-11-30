function cueKeyRequest(message) {
    if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.cue') {
        return null;
    }

    const cue = String(message.payload?.settings?.cue || '').trim().toLowerCase();
    if (!cue || !/^[a-z0-9-]+$/.test(cue)) {
        return null;
    }

    return { path: `/v1/cues/${cue}/fire`, body: {} };
}
module.exports = { cueKeyRequest }
