export function transportJumpRequest(section, immediate) {
    if (section == null) {
        return null;
    }
    section = String(section).trim();
    if (section === '') {
        return null;
    }
    immediate = immediate === true;
    return {
        method: 'POST',
        path: '/v1/transport/jump',
        body: { section, immediate }
    };
}
