import type { ActionId } from 'presentation-control'

export interface PagePreset {
	id: string
	name: string
	text: string
	bgcolor: number
	color: number
	actionId: ActionId
	options: Record<string, string | number | boolean>
	feedbackId?: 'layer_active' | 'item_live' | 'timer_overrun' | 'connection_state'
	feedbackOptions?: Record<string, string | number>
	feedbackColor?: number
	notes?: string
	page: boolean
}

const dark = 0x1c1c1c
const ink = 0xffffff
const red = 0x8c1d1d
const green = 0x1d6b3a
const blue = 0x1d4e89
const amber = 0x8a5a12

/** Fifteen keys, left to right and top to bottom, for one Stream Deck page. Route output is the extra key. */
export const PRESETS: PagePreset[] = [
	{ id: 'previous', name: '1 Previous', text: 'PREV', bgcolor: dark, color: ink, actionId: 'previous', options: {}, page: true },
	{
		id: 'next',
		name: '2 Next',
		text: '$(this:current_slide)',
		bgcolor: blue,
		color: ink,
		actionId: 'next',
		options: {},
		feedbackId: 'connection_state',
		feedbackColor: green,
		page: true,
	},
	{ id: 'go-slide', name: '3 Go to slide', text: 'SLIDE\n0', bgcolor: dark, color: ink, actionId: 'go_slide', options: { slide: 0 }, page: true },
	{ id: 'go-item', name: '4 Go to item', text: 'ITEM\n0', bgcolor: dark, color: ink, actionId: 'go_item', options: { item: 0 }, feedbackId: 'item_live', feedbackOptions: { item: 0 }, feedbackColor: blue, page: true },
	{ id: 'clear-all', name: '5 Clear all', text: 'CLEAR\nALL', bgcolor: red, color: ink, actionId: 'clear_all', options: {}, page: true },
	{ id: 'clear-words', name: '6 Clear words', text: 'CLEAR\nWORDS', bgcolor: dark, color: ink, actionId: 'clear_words', options: {}, page: true },
	{ id: 'clear-background', name: '7 Clear background', text: 'CLEAR\nBG', bgcolor: dark, color: ink, actionId: 'clear_background', options: {}, feedbackId: 'layer_active', feedbackOptions: { layer: 'background' }, feedbackColor: amber, page: true },
	{ id: 'clear-logo', name: '8 Clear logo', text: 'LOGO\nOFF', bgcolor: dark, color: ink, actionId: 'clear_logo', options: {}, page: true },
	{ id: 'logo', name: '9 Toggle logo', text: 'LOGO', bgcolor: dark, color: ink, actionId: 'toggle_logo', options: {}, feedbackId: 'layer_active', feedbackOptions: { layer: 'logo' }, feedbackColor: green, page: true },
	{ id: 'blackout', name: '10 Blackout', text: 'BLACK', bgcolor: 0x000000, color: ink, actionId: 'fire_macro', options: { cue: 'blackout' }, page: true },
	{ id: 'look', name: '11 Audience look', text: 'LOOK\nAudience', bgcolor: dark, color: ink, actionId: 'apply_look', options: { look: 'Audience', output: '' }, page: true },
	{
		id: 'timer-start',
		name: '12 Start sermon timer',
		text: '$(this:timer)',
		bgcolor: dark,
		color: ink,
		actionId: 'timer_start',
		options: { name: 'Sermon', mode: 'countdown', seconds: 1500 },
		page: true,
	},
	{
		id: 'timer-stop',
		name: '13 Stop sermon timer',
		text: 'STOP\nSermon',
		bgcolor: red,
		color: ink,
		actionId: 'timer_stop',
		options: { name: 'Sermon' },
		feedbackId: 'timer_overrun',
		feedbackOptions: { name: 'Sermon' },
		feedbackColor: red,
		page: true,
	},
	{
		id: 'timer-reset',
		name: '14 Reset sermon timer',
		text: 'RESET\n25:00',
		bgcolor: dark,
		color: ink,
		actionId: 'timer_reset',
		options: { name: 'Sermon', mode: 'countdown', seconds: 1500 },
		page: true,
	},
	{
		id: 'background',
		name: '15 Media background',
		text: 'BG',
		bgcolor: dark,
		color: ink,
		actionId: 'set_background',
		options: { media: '', scope: 'item' },
		notes: 'Paste a media id from GET /v1/media before pressing this key.',
		page: true,
	},
	{
		id: 'route',
		name: 'Route output',
		text: 'ROUTE',
		bgcolor: dark,
		color: ink,
		actionId: 'route_output',
		options: { output: '', receiver: '', receiverName: 'AirPlay', resolution: '1080p', frameRate: 30 },
		notes: 'Fill the output id and AirPlay receiver. This key sits beside the 15-key page.',
		page: false,
	},
]

export const PAGE_PRESETS = PRESETS.filter((preset) => preset.page)
