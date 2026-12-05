export type TitleRole = 'slide' | 'timer' | 'none'

export interface KeyDefinition {
	uuid: string
	name: string
	actionId: string
	role: TitleRole
	tooltip: string
}

const prefix = 'com.quincyowen.presentationapp'

export const KEYS: KeyDefinition[] = [
	{ uuid: `${prefix}.next`, name: 'Next', actionId: 'next', role: 'slide', tooltip: 'Advance one slide. The title shows the current slide.' },
	{ uuid: `${prefix}.previous`, name: 'Previous', actionId: 'previous', role: 'none', tooltip: 'Go back one slide.' },
	{ uuid: `${prefix}.go-slide`, name: 'Go to slide', actionId: 'go_slide', role: 'none', tooltip: 'Take a slide live. The first slide is 0.' },
	{ uuid: `${prefix}.go-item`, name: 'Go to item', actionId: 'go_item', role: 'none', tooltip: 'Take a plan item live. The first item is 0.' },
	{ uuid: `${prefix}.clear-words`, name: 'Clear words', actionId: 'clear_words', role: 'none', tooltip: 'Clear the slide and the lower third.' },
	{ uuid: `${prefix}.clear-background`, name: 'Clear background', actionId: 'clear_background', role: 'none', tooltip: 'Clear the background layer.' },
	{ uuid: `${prefix}.clear-logo`, name: 'Clear logo', actionId: 'clear_logo', role: 'none', tooltip: 'Hide the logo.' },
	{ uuid: `${prefix}.clear-all`, name: 'Clear all', actionId: 'clear_all', role: 'none', tooltip: 'Clear every layer.' },
	{ uuid: `${prefix}.look`, name: 'Apply Look', actionId: 'apply_look', role: 'none', tooltip: 'Apply a Look. Leave output blank for the program output.' },
	{ uuid: `${prefix}.macro`, name: 'Fire macro', actionId: 'fire_macro', role: 'none', tooltip: 'Run a cue: clear-all, clear-lyrics, clear-lower-third, or blackout.' },
	{ uuid: `${prefix}.timer-start`, name: 'Start timer', actionId: 'timer_start', role: 'timer', tooltip: 'Start a timer. The title shows its value.' },
	{ uuid: `${prefix}.timer-stop`, name: 'Stop timer', actionId: 'timer_stop', role: 'timer', tooltip: 'Remove a timer. There is no pause.' },
	{ uuid: `${prefix}.timer-reset`, name: 'Reset timer', actionId: 'timer_reset', role: 'timer', tooltip: 'Start the timer again from the length on this key.' },
	{ uuid: `${prefix}.logo`, name: 'Toggle logo', actionId: 'toggle_logo', role: 'none', tooltip: 'Show or hide the logo.' },
	{ uuid: `${prefix}.background`, name: 'Set background', actionId: 'set_background', role: 'none', tooltip: 'Use a media-bin file as the background.' },
	{ uuid: `${prefix}.route`, name: 'Route output', actionId: 'route_output', role: 'none', tooltip: 'Assign an AirPlay receiver to an output.' },
	{ uuid: `${prefix}.slide-title`, name: 'Current slide', actionId: '', role: 'slide', tooltip: 'Shows the current slide text.' },
	{ uuid: `${prefix}.timer-title`, name: 'Timer', actionId: '', role: 'timer', tooltip: 'Shows a timer value.' },
]
