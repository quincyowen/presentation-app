// Stub for the PC worker: replace the function bodies. The API below is final.
export function timerVariables(json) {
    if (!json || !Array.isArray(json.timers)) {
        return {};
    }

    const result = {};

    json.timers.forEach(timer => {
        if (typeof timer === 'object' && timer !== null) {
            const id = timer.name.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '');
            if (id) {
                result[`timer_${id}`] = typeof timer.text === 'string' ? timer.text : '';
                result[`timer_${id}_overrun`] = timer.overrun === true ? 'yes' : 'no';
            }
        }
    });

    return result;
}
