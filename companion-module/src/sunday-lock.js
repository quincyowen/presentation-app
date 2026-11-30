export function sundayLockRequest(value) {
    let enabled = null;

    if (value === true || (typeof value === 'string' && value.trim().toLowerCase() === 'on')) {
        enabled = true;
    } else if (value === false || (typeof value === 'string' && value.trim().toLowerCase() === 'off')) {
        enabled = false;
    }

    if (enabled === null) {
        return null;
    }

    return {
        method: 'POST',
        path: '/v1/sunday-lock',
        body: { enabled }
    };
}
