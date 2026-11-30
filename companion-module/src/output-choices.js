export function outputChoices(json) {
    if (!json || !Array.isArray(json.outputs)) {
        return [];
    }

    return json.outputs
        .filter(output => output && typeof output === 'object' && typeof output.id === 'string' && output.id.trim() !== '')
        .map(output => ({
            id: output.id,
            label: typeof output.name === 'string' && output.name.trim() !== '' ? output.name.trim() : output.id
        }));
}
