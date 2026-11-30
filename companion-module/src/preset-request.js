export function outputPresetRequest(outputId, name) {
    let id = outputId == null ? '' : String(outputId).trim();
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(id)) {
        return null;
    }
    let label = name == null ? '' : String(name).trim();
    if (label === '') {
        return null;
    }
    return { method: 'POST', path: `/v1/outputs/${id}/preset`, body: { name: label } };
}
