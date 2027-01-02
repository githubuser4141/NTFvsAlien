import {
	Box,
	Button,
	LabeledList,
	NoticeBox,
	Section,
	Stack,
} from 'tgui-core/components';
import { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type SexPreference = {
	id: string;
	label: string;
	description: string;
	category: string;
	enabled: BooleanLike;
};

type ErpFlag = {
	name: string;
	description: string;
	bit: number;
	enabled: BooleanLike;
};

type ErpPreference = {
	type: string;
	name: string;
	description: string;
	category: string;
	kind: 'boolean' | 'bitflag';
	value: BooleanLike;
	editable: BooleanLike;
	lockReason?: string;
	flags?: ErpFlag[];
};

type ErpGroup = {
	category?: string;
	preferences?: ErpPreference[];
};

type SexPrefsData = {
	preferences: SexPreference[];
	RolehudIcon: string;
	RolehudIconOptions: string[];
	FreeusehudIcon: string;
	FreeusehudIconOptions: string[];
	erpGroups?: ErpGroup[];
};

// Action names must match SEXPREF_ACTION_TOGGLE_ERP_PREFERENCE and
// SEXPREF_ACTION_TOGGLE_ERP_FLAG in code/_DEFINES/sexcon_defines.dm.
const TOGGLE_ERP_PREFERENCE_ACTION = 'toggleErpPreference';
const TOGGLE_ERP_FLAG_ACTION = 'toggleErpFlag';

export const SexPrefs = () => {
	return (
		<Window title="Sex Preferences" width={500} height={720}>
			<Window.Content scrollable>
				<SexPrefsContent />
			</Window.Content>
		</Window>
	);
};

export const SexPrefsContent = () => {
	const { act, data } = useBackend<SexPrefsData>();
	const preferences = data.preferences ?? [];
	const erpGroups = data.erpGroups ?? [];
	const effects = preferences.filter(
		(preference) => preference.category === 'effects',
	);
	const quickSex = preferences.filter(
		(preference) => preference.category === 'quick_sex',
	);

	const renderPreference = (preference: SexPreference) => (
		<LabeledList.Item key={preference.id} label={preference.label}>
			<Button.Checkbox
				checked={!!preference.enabled}
				fluid
				onClick={() =>
					act('togglePreference', { preference: preference.id })
				}
			>
				{preference.description}
			</Button.Checkbox>
		</LabeledList.Item>
	);

	const renderErpPreference = (preference: ErpPreference) => {
		const disabled = !preference.editable;
		if (preference.kind === 'bitflag') {
			return (
				<LabeledList.Item
					key={preference.type}
					label={preference.name}
					verticalAlign="top"
				>
					<Stack vertical>
						{preference.description ? (
							<Stack.Item>
								<Box italic>{preference.description}</Box>
							</Stack.Item>
						) : null}
						{(preference.flags ?? []).map((flag) => (
							<Stack.Item key={flag.bit}>
								<Button.Checkbox
									checked={!!flag.enabled}
									disabled={disabled}
									fluid
									tooltip={flag.description || undefined}
									onClick={() =>
										act(TOGGLE_ERP_FLAG_ACTION, {
											preference: preference.type,
											flag: flag.bit,
										})
									}
								>
									{flag.name}
								</Button.Checkbox>
							</Stack.Item>
						))}
					</Stack>
				</LabeledList.Item>
			);
		}
		return (
			<LabeledList.Item key={preference.type} label={preference.name}>
				<Button.Checkbox
					checked={!!preference.value}
					disabled={disabled}
					fluid
					tooltip={preference.lockReason || undefined}
					onClick={() =>
						act(TOGGLE_ERP_PREFERENCE_ACTION, {
							preference: preference.type,
						})
					}
				>
					{preference.description}
				</Button.Checkbox>
			</LabeledList.Item>
		);
	};

	const renderErpGroup = (group: ErpGroup, index: number) => {
		const category = group.category || 'Adult Preferences';
		return (
			<Section key={`${category}-${index}`} title={category}>
				<LabeledList>
					{(group.preferences ?? []).map(renderErpPreference)}
				</LabeledList>
			</Section>
		);
	};

	return (
		<>
			<NoticeBox info>
				These settings are saved to your preferences. The selected HUD
				icon is visible to everyone.
			</NoticeBox>
			{erpGroups.length > 0 ? (
				<Section title="Adult Preferences">
					{erpGroups.map(renderErpGroup)}
				</Section>
			) : null}
			<Section title="Effects">
				<LabeledList>{effects.map(renderPreference)}</LabeledList>
			</Section>
			<Section title="Quick Sex">
				<LabeledList>{quickSex.map(renderPreference)}</LabeledList>
			</Section>
			<Section title="Sex Role HUD Icon">
				<Stack>
					{data.RolehudIconOptions.map((icon) => (
						<Stack.Item key={icon} grow>
							<Button
								fluid
								selected={data.RolehudIcon === icon}
								onClick={() => act('setRoleHudIcon', { icon })}
							>
								{icon}
							</Button>
						</Stack.Item>
					))}
				</Stack>
			</Section>
			<Section title="Freeuse HUD Icon">
				<Stack>
					{data.FreeusehudIconOptions.map((icon) => (
						<Stack.Item key={icon} grow>
							<Button
								fluid
								selected={data.FreeusehudIcon === icon}
								onClick={() =>
									act('setFreeuseHudIcon', { icon })
								}
							>
								{icon}
							</Button>
						</Stack.Item>
					))}
				</Stack>
			</Section>
		</>
	);
};
