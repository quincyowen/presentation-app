export function filledMessageRequest(template, fields) {
    // Rule 1: If template is null or undefined, use ''. Otherwise convert it with String(). Then trim. Empty -> return null.
    if (template == null) {
        template = '';
    } else {
        template = String(template).trim();
    }
    if (template === '') {
        return null;
    }

    // Rule 2: If fields is not an object, or is null, or is an array, use {}. Keep only the keys whose value is a string.
    if (typeof fields !== 'object' || fields == null || Array.isArray(fields)) {
        fields = {};
    } else {
        fields = Object.fromEntries(
            Object.entries(fields).filter(([key, value]) => typeof value === 'string')
        );
    }

    // Rule 3: Return { method: 'POST', path: '/v1/messages', body: { template, fields } }.
    return {
        method: 'POST',
        path: '/v1/messages',
        body: { template, fields }
    };
}
