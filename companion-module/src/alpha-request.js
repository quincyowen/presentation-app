export function alphaModeRequest(outputId, mode) {
    const uuidRegex = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;
    outputId = String(outputId).trim();
    if (!uuidRegex.test(outputId)) {
        return null;
    }
    mode = mode === 'premultiplied' ? 'premultiplied' : 'straight';
    return {
        method: 'POST',
        path: `/v1/outputs/${outputId}/alpha`,
        body: { mode }
    };
}
