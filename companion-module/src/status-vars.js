export function statusVariables(json) {
    if (!json) {
        return {
            audio_playing: 'no',
            stage_message: '',
            input_name: '',
            input_connected: 'no'
        };
    }

    const audio_playing = json.audioPlaying === true ? 'yes' : 'no';
    const stage_message = typeof json.stageMessage === 'string' ? json.stageMessage.trim() : '';
    const input_name = json.input && typeof json.input.name === 'string' ? json.input.name.trim() : '';
    const input_connected = json.input && json.input.connected === true ? 'yes' : 'no';

    return {
        audio_playing,
        stage_message,
        input_name,
        input_connected
    };
}
