function timerTitle(json, name) {
    if (!json || !Array.isArray(json.timers)) {
        return '--:--';
    }

    for (let timer of json.timers) {
        if (timer && timer.name.trim().toLowerCase() === name.trim().toLowerCase()) {
            let text = timer.text || '';
            if (timer.overrun === true) {
                text = '+' + text.replace(/^-/, '');
            }
            return text;
        }
    }

    return '--:--';
}
module.exports = { timerTitle }
