export function planningSyncRequest(url) {
    if (typeof url !== 'string') {
        return null;
    }

    const trimmedUrl = url.trim();
    if (!/^https?:\/\/[^\s\/]/i.test(trimmedUrl)) {
        return null;
    }

    return {
        method: 'POST',
        path: '/v1/sources/planning-app/sync',
        body: { url: trimmedUrl }
    };
}
