export function timerChoices(json) {
    if (!json || !Array.isArray(json.timers)) {
        return [];
    }

    const choices = [];
    const seenNames = new Set();

    for (const timer of json.timers) {
        if (timer && typeof timer.name === 'string') {
            const trimmedName = timer.name.trim();
            if (trimmedName && !seenNames.has(trimmedName)) {
                choices.push({ id: trimmedName, label: trimmedName });
                seenNames.add(trimmedName);
            }
        }
    }

    return choices;
}
