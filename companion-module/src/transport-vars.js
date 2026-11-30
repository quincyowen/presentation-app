export function transportExtraVariables(json) {
    if (!json) {
        json = {};
    }

    const track_loop = json.loop === true ? 'on' : 'off';
    const track_vamp = json.vamp === true ? 'on' : 'off';
    const track_immediate = json.immediate === true ? 'on' : 'off';

    let track_time = '0:00';
    if (json.seconds !== null && json.seconds !== undefined) {
        const seconds = Number(json.seconds);
        if (isFinite(seconds) && seconds >= 0) {
            const minutes = Math.floor(seconds / 60);
            const remainingSeconds = Math.floor(seconds % 60);
            track_time = `${minutes}:${remainingSeconds.toString().padStart(2, '0')}`;
        }
    }

    return { track_loop, track_vamp, track_immediate, track_time };
}
