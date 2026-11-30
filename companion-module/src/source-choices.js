export function sourceChoices(json) {
    if (!json || !Array.isArray(json.sources)) {
        return [];
    }

    const choices = [];
    const seenNames = new Set();

    for (const source of json.sources) {
        if (source && typeof source.name === 'string') {
            const trimmedName = source.name.trim();
            if (trimmedName && !seenNames.has(trimmedName)) {
                seenNames.add(trimmedName);
                choices.push({ id: trimmedName, label: trimmedName });
            }
        }
    }

    return choices;
}
