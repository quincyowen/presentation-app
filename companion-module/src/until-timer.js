export function untilTimerRequest(name, time, now) {
    name = name == null ? '' : String(name).trim();
    if (name === '') {
        name = 'Timer';
    }

    time = String(time).trim();
    const timeMatch = time.match(/^(\d{1,2}):(\d{2})$/);
    if (!timeMatch) {
        return null;
    }

    const hour = parseInt(timeMatch[1], 10);
    const minute = parseInt(timeMatch[2], 10);
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        return null;
    }

    const date = new Date(now);
    date.setHours(hour, minute, 0, 0);
    if (date <= now) {
        date.setDate(date.getDate() + 1);
    }

    return {
        method: 'POST',
        path: '/v1/timers',
        body: {
            name,
            mode: 'until',
            until: date.toISOString()
        }
    };
}
