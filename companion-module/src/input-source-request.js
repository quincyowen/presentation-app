export function inputSourceRequest(name, bandwidth) {
    if (name == null) {
        name = '';
    } else {
        name = String(name).trim();
    }

    if (name === '') {
        return null;
    }

    if (bandwidth === 'low' || bandwidth === 'lowest') {
        bandwidth = 'lowest';
    } else {
        bandwidth = 'highest';
    }

    return {
        method: 'POST',
        path: '/v1/inputs/live',
        body: {
            kind: 'ndi',
            name,
            bandwidth
        }
    };
}
