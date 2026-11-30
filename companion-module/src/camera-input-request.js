export function cameraInputRequest(deviceId, name) {
    if (typeof deviceId !== 'string' || deviceId.trim() === '') {
        return null;
    }

    const id = deviceId.trim();
    const label = typeof name === 'string' && name.trim() ? name.trim() : id;

    return {
        method: 'POST',
        path: '/v1/inputs/live',
        body: {
            kind: 'avFoundation',
            name: label,
            deviceID: id
        }
    };
}
