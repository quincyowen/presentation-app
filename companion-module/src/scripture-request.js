export function scriptureRequest(reference) {
    if (reference == null) {
        return null;
    }
    reference = String(reference).trim();
    if (reference === '') {
        return null;
    }
    return { method: 'POST', path: '/v1/scripture', body: { reference } };
}
