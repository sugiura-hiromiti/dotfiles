// みため
// glide.o.native_tabs = 'autohide';

type Palette = Record<
	| 'rosewater'
	| 'flamingo'
	| 'pink'
	| 'mauve'
	| 'red'
	| 'maroon'
	| 'peach'
	| 'yellow'
	| 'green'
	| 'teal'
	| 'sky'
	| 'sapphire'
	| 'blue'
	| 'lavender'
	| 'text'
	| 'subtext1'
	| 'subtext0'
	| 'overlay2'
	| 'overlay1'
	| 'overlay0'
	| 'surface2'
	| 'surface1'
	| 'surface0'
	| 'base'
	| 'mantle'
	| 'crust',
	`#${string}`
>;

const catppuccin: { dark: Palette; light: Palette; } = {
	dark: {
		rosewater: '#f2d5cf',
		flamingo: '#eebebe',
		pink: '#f4b8e4',
		mauve: '#ca9ee6',
		red: '#e78284',
		maroon: '#ea999c',
		peach: '#ef9f76',
		yellow: '#e5c890',
		green: '#a6d189',
		teal: '#81c8be',
		sky: '#99d1db',
		sapphire: '#85c1dc',
		blue: '#8caaee',
		lavender: '#babbf1',
		text: '#c6d0f5',
		subtext1: '#b5bfe2',
		subtext0: '#a5adce',
		overlay2: '#949cbb',
		overlay1: '#838ba7',
		overlay0: '#737994',
		surface2: '#626880',
		surface1: '#51576d',
		surface0: '#414559',
		base: '#303446',
		mantle: '#292c3c',
		crust: '#232634',
	},
	light: {
		rosewater: '#dc8a78',
		flamingo: '#dd7878',
		pink: '#ea76cb',
		mauve: '#8839ef',
		red: '#d20f39',
		maroon: '#e64553',
		peach: '#fe640b',
		yellow: '#df8e1d',
		green: '#40a02b',
		teal: '#179299',
		sky: '#04a5e5',
		sapphire: '#209fb5',
		blue: '#1e66f5',
		lavender: '#7287fd',
		text: '#4c4f69',
		subtext1: '#5c5f77',
		subtext0: '#6c6f85',
		overlay2: '#7c7f93',
		overlay1: '#8c8fa1',
		overlay0: '#9ca0b0',
		surface2: '#acb0be',
		surface1: '#bcc0cc',
		surface0: '#ccd0da',
		base: '#eff1f5',
		mantle: '#e6e9ef',
		crust: '#dce0e8',
	},
};

type Theme = 'dark' | 'light';

const theme: Theme = glide.prefs.get('dotfiles.glide.theme',) === 'light' ? 'light' : 'dark';
const palette = catppuccin[theme];

void browser.theme.update({
	colors: {
		// Tabs
		frame: palette.mantle,
		frame_inactive: palette.crust,
		tab_selected: palette.base,
		tab_text: palette.mauve,
		tab_background_text: palette.blue,
		tab_loading: palette.yellow,

		// Toolbar
		toolbar: palette.mantle,
		toolbar_text: palette.mauve,
		icons: palette.blue,
		icons_attention: palette.peach,

		// Address bar
		toolbar_field: palette.base,
		toolbar_field_text: palette.mauve,
		toolbar_field_focus: palette.base,
		toolbar_field_text_focus: palette.mauve,
		toolbar_field_highlight: palette.surface0,
		toolbar_field_highlight_text: palette.text,

		// Interaction
		button_background_hover: palette.surface0,
		button_background_active: palette.surface1,

		// Popups
		popup: palette.base,
		popup_text: palette.text,
		popup_highlight: palette.surface0,
		popup_highlight_text: palette.mauve,
	},
},);

glide.o.hint_size = '13px';
glide.prefs.set('browser.nova.enabled', true,);
glide.prefs.set('browser.uidensity', 1,);

glide.styles.add(
	`
  :root {
    /* Link hints */
    --glide-hint-background: ${palette.blue};
    --glide-hint-color: ${palette.surface0};
    --glide-hint-border: 1px solid ${palette.text};

    /* CommandLine */
    --glide-cmdl-bg: ${palette.base};
    --glide-cmdl-fg: ${palette.mauve};

    /* Completions */
    --glide-cmplt-bg: ${palette.base};
    --glide-cmplt-fg: ${palette.text};

    /* Focused option */
    --glide-of-bg: ${palette.surface0};
    --glide-of-fg: ${palette.blue};

    /* Section header */
    --glide-header-first-bg: ${palette.base};

/* Flat design */
--glide-cmplt-border-top: none;
--glide-header-border-bottom: none;

/* Modes */
--glide-mode-normal: ${palette.blue};
--glide-mode-insert: ${palette.green};
--glide-mode-visual: ${palette.mauve};
--glide-mode-hint: ${palette.peach};
--glide-mode-command: ${palette.red};
  }

  /* Remove shadows and separators */
  .glide-commandline-container {
	box-shadow: none!important;
}

[anonid = "glide-commandline-holder"] {
	border-top: none!important;
}

/* Hover */
[anonid = "glide-commandline-completions"]
	.gcl-option:not(.focused):hover {
	background: ${palette.surface0} !important;
}

/* Typed hint characters */
div.glide-internal-hint-marker
	> .glide-matching-character {
	color: ${palette.peach};
}

div.glide-internal-hint-marker span {
	text-shadow: none;
}
`,
	{ id: 'catppuccin-glide', overwrite: true, },
);

glide.styles.add(
	`
/* CommandLine */
[anonid="glide-commandline-completions"] .section-header {
  color: ${palette.sapphire};
}

.ExcmdCompletionOption:not(.focused) td.excmd {
  color: ${palette.pink};
}

.ExcmdCompletionOption:not(.focused) td.documentation {
  color: ${palette.lavender};
}

.ExcmdCompletionOption:not(.focused) td.keymap {
  color: ${palette.yellow};
}

.TabCompletionOption:not(.focused) td.label {
  color: ${palette.green};
}

.TabCompletionOption:not(.focused) td.url {
  color: ${palette.teal} !important;
}

.TabCompletionOption:not(.focused) td.status {
  color: ${palette.peach};
}

.CustomCompletionOption:not(.focused) td.label {
  color: ${palette.rosewater};
}

.CustomCompletionOption:not(.focused) td.description {
  color: ${palette.sky};
}

/* Which-key */
#which-key {
  background: ${palette.base} !important;
  border: none !important;
  box-shadow: none !important;
}

#which-key > div:first-child {
  background: ${palette.base} !important;
  border-bottom: none !important;
}

#which-key > div:first-child span {
  color: ${palette.sapphire} !important;
}

#which-key tbody td:first-child {
  background: transparent !important;
  color: ${palette.mauve} !important;
}

#which-key tbody tr:nth-child(6n + 2) td:first-child {
  color: ${palette.blue} !important;
}

#which-key tbody tr:nth-child(6n + 3) td:first-child {
  color: ${palette.green} !important;
}

#which-key tbody tr:nth-child(6n + 4) td:first-child {
  color: ${palette.peach} !important;
}

#which-key tbody tr:nth-child(6n + 5) td:first-child {
  color: ${palette.pink} !important;
}

#which-key tbody tr:nth-child(6n + 6) td:first-child {
  color: ${palette.yellow} !important;
}

#which-key tbody td:last-child {
  color: ${palette.text} !important;
}
  /* Hint colors */
  :root {
	--glide-hint-background: ${palette.green};
	--glide-hint-color: ${palette.base};
	--glide-hint-border: none;
	--glide-search-highlight-color: ${palette.yellow};
}

  /* Findbar */
  findbar {
	background: ${palette.base} !important;
	color: ${palette.text} !important;
	border: none!important;
	box-shadow: none!important;
}

findbar .findbar-textbox {
	background: ${palette.surface0} !important;
	color: ${palette.text} !important;
	border: none!important;
	box-shadow: none!important;
}

findbar .findbar-textbox[status = "notfound"] {
	background: ${palette.red} !important;
	color: ${palette.base} !important;
}
`,
	{ id: 'colorful-browser-ui', overwrite: true, },
);

glide.styles.add(
	`
#nav-bar #back-button,
	#nav-bar #forward-button,
		#nav-bar #home-button,
			#nav-bar #stop-reload-button,
				#nav-bar #fxa-toolbar-menu-button {
	display: none!important;
}
`,
	{ id: 'minimal-toolbar', overwrite: true, },
);

glide.styles.add(
	`
  #glide-toolbar-mode-button {
    background: var(--glide-current-mode-color) !important;
    color: ${palette.base} !important;
    border: none !important;
    box-shadow: none !important;
  }

  #glide-toolbar-mode-button::after {
    display: none !important;
  }
  `,
	{ id: 'mode-indicator', overwrite: true, },
);

glide.styles.add(
	`
  /* Glide notifications only */
  notification-message[value^="glide-"] {
    --info-bar-background-color: ${palette.base};
    --info-bar-text-color: ${palette.text};
    --info-bar-box-shadow: none;
    --message-bar-border-width: 0px;
    --message-bar-icon-background-color: transparent;
  }

  /* Information */
  notification-message[value^="glide-"][type="info"] {
    --info-bar-text-color: ${palette.mauve};
    --message-bar-icon-color: ${palette.blue};
    --icon-color-information: ${palette.blue};
  }

  /* Warning */
  notification-message[value^="glide-"][type="warning"] {
    --info-bar-text-color: ${palette.text};
    --message-bar-icon-color: ${palette.yellow};
    --icon-color-warning: ${palette.yellow};
  }

  /* Error */
  notification-message[value^="glide-"][type="critical"] {
    --info-bar-text-color: ${palette.red};
    --message-bar-icon-color: ${palette.red};
    --icon-color-critical: ${palette.red};
  }

  /* Action buttons */
  notification-message[value^="glide-"] .notification-button {
    background: ${palette.surface0} !important;
    color: ${palette.teal} !important;
    border: none !important;
    box-shadow: none !important;
  }

  notification-message[value^="glide-"] .notification-button:hover {
    background: ${palette.surface1} !important;
    color: ${palette.green} !important;
  }
  `,
	{ id: 'glide-notifications', overwrite: true, },
);

glide.styles.add(
	`
  #urlbar {
    --urlbarview-background-color-selected: ${palette.surface0};
    --urlbarview-background-color-hover: ${palette.surface0};
    --urlbarview-text-color-selected: ${palette.text};
    --urlbarview-text-color-hover: ${palette.text};
  }

  /* Popup background */
  #urlbar .urlbarView-background {
    background-color: ${palette.base} !important;
    border: none !important;
    box-shadow: none !important;
  }

  #urlbar .urlbarView-results {
    border-top: none !important;
  }

  /* Default titles */
  #urlbar .urlbarView-row .urlbarView-title {
    color: ${palette.pink} !important;
  }

  /* Search suggestions */
  #urlbar .urlbarView-row:is(
    [type="search"],
    [type="rich-search"]
  ) .urlbarView-title {
    color: ${palette.blue} !important;
  }

  /* Bookmarks */
  #urlbar .urlbarView-row[type="bookmark"]
    .urlbarView-title {
    color: ${palette.green} !important;
  }

  /* History */
  #urlbar .urlbarView-row:is(
    [type="history"],
    [type="adaptive-history"],
    [type="semantic-history"]
  ) .urlbarView-title {
    color: ${palette.lavender} !important;
  }

  /* Open tabs */
  #urlbar .urlbarView-row:is(
    [type="switchtab"],
    [type="remotetab"]
  ) .urlbarView-title {
    color: ${palette.peach} !important;
  }

  /* URLs */
  #urlbar .urlbarView-url {
    color: ${palette.teal} !important;
  }

  /* Actions */
  #urlbar .urlbarView-action {
    color: ${palette.yellow} !important;
  }

  /* Tags */
  #urlbar .urlbarView-tag {
    color: ${palette.mauve} !important;
    background: transparent !important;
    border: none !important;
  }

  /* Selected title */
  #urlbar .urlbarView-row[selected]
    .urlbarView-title {
    color: ${palette.blue} !important;
  }
  `,
	{ id: 'colorful-urlbar', overwrite: true, },
);

// 操作感
glide.prefs.set('general.smoothScroll.lines.durationMinMS', 20,);
glide.prefs.set('general.smoothScroll.lines.durationMaxMS', 20,);
glide.autocmds.create('UrlEnter', /.*/, async ({ url, },) => {
	if (url === 'about:newtab') { return; }
	await glide.excmds.execute('mode_change normal',);
},);

// keybind
// glide.g.mapleader = '';

function clear_keymaps_of(
	p: (value: glide.Keymap,) => boolean,
) {
	for (
		const keymap of glide.keymaps.list().filter((k,) => p(k,),).sort((a, b,) =>
			b.sequence.length - a.sequence.length,
		)
	) {
		glide.keymaps.del(keymap.mode, keymap.lhs,);
	}
}

clear_keymaps_of((k,) => k.mode === 'normal',);

glide.keymaps.set('normal', ':', 'commandline_show',);
glide.keymaps.set('normal', 'f', 'hint',);

glide.keymaps.set('normal', 'h', 'caret_move left',);
glide.keymaps.set('normal', 'j', 'caret_move down',);
glide.keymaps.set('normal', 'k', 'caret_move up',);
glide.keymaps.set('normal', 'l', 'caret_move right',);

glide.keymaps.set('normal', 'H', 'back',);
glide.keymaps.set('normal', 'L', 'forward',);

glide.keymaps.set('normal', 'q', 'tab_prev', { description: 'tab prev', },);
glide.keymaps.set('normal', 'w', 'tab_next', { description: 'tab next', },);

glide.keymaps.set('normal', 'd', 'tab_duplicate', { description: 'tab duplicate', },);
glide.keymaps.set('normal', 'z', 'tab_close', { description: 'tab close', },);
glide.keymaps.set('normal', 'r', 'reload', { description: 'tab reload', },);
glide.keymaps.set('normal', 't', 'tab_new', { description: 'tab new', },);

glide.keymaps.set('normal', 'g', 'scroll_top',);
glide.keymaps.set('normal', 'G', 'scroll_bottom',);

glide.keymaps.set('normal', '<C-g>', 'blur',);
glide.keymaps.set('normal', 'u', 'undo',);

async function move_tab(tab_id: number, dest: (cur_idx: number, count: number,) => number,) {
	const tab = await browser.tabs.get(tab_id,);
	const cur_idx = tab.index;
	const count = (await glide.tabs.query({ windowId: tab.windowId, },)).length;

	const index = dest(cur_idx, count,);

	await browser.tabs.move(tab.id!, { index, },);
}

glide.keymaps.set('normal', '<', async ({ tab_id, },) => {
	const dest = (cur_idx: number, count: number,) => {
		let index = cur_idx - 1;
		if (cur_idx === 0) {
			index = count - 1;
		}
		return index;
	};

	await move_tab(tab_id, dest,);
},);
glide.keymaps.set('normal', '>', async ({ tab_id, },) => {
	const dest = (cur_idx: number, count: number,) => {
		let index = cur_idx + 1;
		if (cur_idx + 1 === count) {
			index = 0;
		}
		return index;
	};

	await move_tab(tab_id, dest,);
},);

interface CommandInfo {
	name: string;
	description?: string;
	label_key: string;
	buffer?: boolean;
	retain_key_display?: boolean;
}

function register_command_with_keybind(
	info: CommandInfo,
	process_body: glide.ExcmdCallback | glide.ExcmdContentCallback,
	modes: GlideMode | GlideMode[],
) {
	if (info.description === undefined) { info.description = info.name; }
	const cmd_info = glide.excmds.create(info, process_body,);
	glide.keymaps.set(modes, `${info.label_key}`, cmd_info.name as glide.ExcmdString, info,);
}

function slash_command_family(
	info: CommandInfo,
	process_body: glide.ExcmdCallback | glide.ExcmdContentCallback,
	modes: GlideMode | GlideMode[],
) {
	info.label_key = `/${info.label_key}`;
	register_command_with_keybind(info, process_body, modes,);
}

slash_command_family(
	{ name: 'tabのwindow間移動', label_key: 'w', },
	async ({ tab_id, },) => {
		const tab = await browser.tabs.get(tab_id,);
		const windows = await browser.windows.getAll({
			populate: true,
			windowTypes: ['normal',],
		},);

		const options: glide.CommandLineCustomOption[] = [
			{
				label: 'New window',
				description: 'Move tab to a new window',
				async execute() {
					await browser.windows.create({
						tabId: tab_id,
						focused: true,
					},);
				},
			},
		];

		for (const win of windows) {
			if (
				win.id === undefined || win.id === tab.windowId || win
					.incognito !== tab.incognito
			) { continue; }

			const id = win.id;
			const active = win.tabs?.find((tab,) => tab.active,);
			options.push({
				label: active?.title || `Window ${id} `,
				description: `Window ${id}: ${win.tabs?.length ?? 0} tabs`,
				async execute() {
					await browser.tabs.move(tab_id, {
						windowId: id,
						index: -1,
					},);
				},
			},);
			options.push({
				label: `Merge into ${active?.title || `window ${id}`}`,
				description: `merge current window into window ${id}`,
				async execute() {
					const sourceTabs = await browser.tabs.query({ windowId: tab.windowId, },);
					const unpinned = sourceTabs.filter((t,) => !t.pinned,).map((t,) => t.id,).filter((
						id,
					): id is number => id !== undefined,);
					if (unpinned.length > 0) {
						await browser.tabs.move(unpinned, {
							windowId: id,
							index: -1,
						},);
					}
				},
			},);
		}

		await glide.commandline.show({
			title: 'Move tab to window',
			options,
		},);
	},
	'normal',
);

slash_command_family({ name: 'browser_chrome部分のhint', label_key: 'f', }, () => {
	glide.hints.show({ location: 'browser-ui', },);
}, 'normal',);

slash_command_family({ name: 'bookmark', label_key: 'b', }, async () => {
	const tree = await browser.bookmarks.getTree();
	const bookmarks: { title: string; url: string; }[] = [];
	function collect(nodes: typeof tree,): void {
		for (const node of nodes) {
			if (node.url) {
				bookmarks.push({ title: node.title, url: node.url, },);
			}
			if (node.children) { collect(node.children,); }
		}
	}

	collect(tree,);

	await glide.commandline.show({
		title: 'bookmark',
		options: bookmarks.map(({ title, url, },) => ({
			label: title || url,
			description: url,
			async execute() {
				await browser.tabs.create({ url, active: true, },);
			},
		}),),
	},);
}, 'normal',);

async function org_capture(url: string, title: string, body: string,) {
	const query = Object
		.entries({ template: 'p', url, title, body, },)
		.map(([key, value,],) => `${key}=${encodeURIComponent(value,)}`,)
		.join('&',);

	await browser.tabs.update({ url: `org-protocol://capture?${query}`, },);
}

slash_command_family({ name: 'org_capture', label_key: 'c', }, async ({ tab_id, },) => {
	// NOTE: すでに知っているtab_idを利用して直接指定しているためglide.tabs.activeより高速
	const tab = await browser.tabs.get(tab_id,);

	let title = tab.title ?? '';
	const url = tab.url ?? glide.ctx.url.toString();
	let body = '';
	try {
		({ title, body, } = await glide.content.execute(() => ({
			title: document.title,
			body: window.getSelection()?.toString() ?? '',
		}), { tab_id, },));
	} catch {}

	title ||= tab.title || url;

	await org_capture(url, title, body,);
}, 'normal',);

async function send_to_mpv(url: string,) {
	try {
		const proc = await glide.process.spawn('mpv', [url,],);
		await proc.wait();
	} catch (err) {
		await browser.notifications.create({
			type: 'basic',
			title: 'glide: my mov command',
			message: 'メディアファイルが見つからない!',
		},);
	}
}

slash_command_family({ name: 'mpv', label_key: 'm', }, async ({ tab_id, },) => {
	const tab = await browser.tabs.get(tab_id,);
	if (!tab.url) {
		return;
	}

	await send_to_mpv(tab.url,);
}, 'normal',);

slash_command_family({ name: 'フレーム選択', label_key: 'n', }, async ({ tab_id, },) => {
	const SCROLL_ATTR = 'data-glide-scrollable';
	const markScrollableAreas = (attr: string,) => {
		for (const elem of document.querySelectorAll(`[${attr}]`,)) {
			elem.removeAttribute(attr,);
		}

		let count = 0;
		for (const elem of document.querySelectorAll('*',)) {
			if (!(elem instanceof HTMLElement)) { continue; }
			if (elem === document.documentElement || elem === document.body) { continue; }

			const style = window.getComputedStyle(elem,);
			const canScrollY = (style.overflowY === 'auto' || style.overflowY === 'scroll')
				&& elem.scrollHeight > elem.clientHeight;
			const canScrollX = (style.overflowX === 'auto' || style.overflowX === 'scroll')
				&& elem.scrollWidth > elem.clientWidth;

			if (!canScrollY && !canScrollX && elem.tagName !== 'IFRAME') { continue; }

			const rect = elem.getBoundingClientRect();

			// Webページ内には、ユーザーが見てスクロールすることを想定していない極小の要素や、技術的な都合で配置された隠し要素が紛れ込んでいることが割とよくあるのでそれらも除外する
			if (rect.width > 10 && rect.height > 10 && style.visibility !== 'hidden') {
				elem.setAttribute(attr, 'true',);
				count++;
			}
		}

		return count;
	};

	const count = await glide.content.execute(markScrollableAreas, {
		tab_id,
		args: [SCROLL_ATTR,],
	},);
	if (count === 0) { return; }

	glide.hints.show({
		selector: `[${SCROLL_ATTR}="true"]`,
		async action({ content, },) {
			await content.execute((target,) => {
				if (!(target instanceof HTMLElement)) { return; }
				if (!target.hasAttribute('tabindex',)) {
					target.setAttribute('tabindex', '-1',);
				}
				target.focus({ preventScroll: true, },);
			},);
			await glide.content.execute((outlineColor: string,) => {
				const target = document.activeElement;
				if (!(target instanceof HTMLElement)) { return; }
				const prevOutline = target.style.outline;
				const prevOffset = target.style.outlineOffset;
				target.style.outline = `3px solid ${outlineColor}`;
				target.style.outlineOffset = '-3px';

				setTimeout(() => {
					target.style.outline = prevOutline;
					target.style.outlineOffset = prevOffset;
				}, 600,);
			}, {
				tab_id,
				args: [palette.sky,],
			},);
		},
	},);
}, 'normal',);

register_command_with_keybind({ name: 'actions_for_selection', label_key: 'F', }, () => {
	glide.hints.show({
		async action({ content, },) {
			const { href, text, } = await content.execute((target,) => {
				const anchor = target.closest('a',);
				const media = target.closest('img, video, audio, source',) as
					| HTMLImageElement
					| HTMLVideoElement
					| HTMLAudioElement
					| HTMLSourceElement
					| null;
				const href = anchor?.href || (media as HTMLMediaElement)?.currentSrc || media?.src || '';
				const text = (
					target.textContent?.trim()
					|| anchor?.textContent?.trim()
					|| target.getAttribute('aria-label',)
					|| target.getAttribute('title',)
					|| (target as HTMLImageElement).alt
					|| ''
				)
					.replace(/\s+/g, ' ',);
				return {
					href,
					text,
				};
			},);

			// 取得した情報をもとに動的にアクション一覧を作成
			const options: glide.CommandLineCustomOption[] = [];
			if (href) {
				const cleanUrl = (() => {
					try {
						const u = new URL(href,);
						const paramsToRemove = [
							'utm_source',
							'utm_medium',
							'utm_campaign',
							'utm_term',
							'utm_content',
							'fbclid',
							'gclid',
							'yclid',
							'mc_eid',
							'ref',
							'si',
						];
						paramsToRemove.forEach((p,) => u.searchParams.delete(p,),);
						return u.toString();
					} catch {
						return href;
					}
				})();

				options.push(
					{
						label: `開く: ${href}`,
						async execute() {
							await browser.tabs.update({ url: href, },);
						},
					},
					{
						label: `新規タブで開く(background): ${href}`,
						async execute() {
							await browser.tabs.create({ url: href, active: false, },);
						},
					},
					{
						label: `新規タブで開く(active): ${href}`,
						async execute() {
							await browser.tabs.create({ url: href, active: true, },);
						},
					},
					{
						label: `新規ウィンドウで開く: ${href}`,
						async execute() {
							await browser.windows.create({ url: href, },);
						},
					},
					{
						label: `private windowで開く: ${href}`,
						async execute() {
							await browser.windows.create({ url: href, incognito: true, },);
						},
					},
					{
						label: `urlをコピー: ${href}`,
						async execute() {
							await navigator.clipboard.writeText(href,);
						},
					},
					{
						label: `クリーンurlをコピー: ${cleanUrl}`,
						async execute() {
							await navigator.clipboard.writeText(cleanUrl,);
						},
					},
					{
						label: `ダウンロード: ${href}`,
						async execute() {
							await browser.downloads.download({ url: href, },);
						},
					},
					{
						label: `mpvで開く: ${href}`,
						async execute() {
							await send_to_mpv(href,);
						},
					},
					{
						label: `org captureへ送る: ${text || href}`,
						async execute() {
							await org_capture(href, text || href, '',);
						},
					},
				);
			}

			if (text) {
				options.push({
					label: `テキストをコピー: ${text.slice(0, 40,)}`,
					async execute() {
						await navigator.clipboard.writeText(text,);
					},
				},);
			}

			options.push({
				label: 'Hoverイベントを発火',
				async execute() {
					await content.execute((target,) => {
						const events = ['pointerover', 'pointerenter', 'mouseover', 'mouseenter',];
						for (const type of events) {
							target.dispatchEvent(
								new MouseEvent(type, { bubbles: true, cancelable: true, view: window, },),
							);
						}
					},);
				},
			}, {
				label: 'この要素を削除',
				async execute() {
					await content.execute((target,) => {
						target.remove();
					},);
				},
			},);

			setTimeout(async () => {
				// コマンドラインを開く
				// awaitはコマンドラインが閉じるまで待機する為、ここではつけない
				const cmdPromise = glide.commandline.show({ title: 'アクション', options, },);
				// 念のために強制的にcommand modeに移行
				await glide.excmds.execute('mode_change command',);
				await cmdPromise;
			}, 50,);
		},
	},);
}, 'normal',);
