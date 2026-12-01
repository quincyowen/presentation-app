export function timerOverrun(json, name) {
    if (typeof name !== 'string' || (name = name.trim()) === '') {
        return false;
    }
    if (!json || !Array.isArray(json.timers)) {
        return false;
    }
    for (let timer of json.timers) {
        if (timer && typeof timer.name === 'string' && timer.name.toLowerCase().trim() === name.toLowerCase()) {
            return timer.overrun === true;
        }
    }
    return false;
}
