import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
  Tabs,
  TextArea,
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

type Kink = {
  name: string;
  description: string;
  enabled: BooleanLike;
  intensity: number;
  notes: string;
};

type KinkCategory = {
  name: string;
  kinks?: Kink[];
};

type CustomActionTemplate = {
  id: string;
  name: string;
  summary: string;
  selected: BooleanLike;
};

type CustomActionSaved = {
  id: string;
  name: string;
  summary: string;
  selected: BooleanLike;
};

type CustomActionOption = {
  name: string;
  value: string | number | null;
};

type CustomActionEditor = {
  is_saved: BooleanLike;
  id?: string | null;
  name: string;
  scope: number;
  user_part: number;
  target_part: number;
  filter_summary: string;
  require_same_tile: BooleanLike;
  require_grab: BooleanLike;
  requires_free_hands: BooleanLike;
  gags_user: BooleanLike;
  gags_target: BooleanLike;
  do_time_seconds: number;
  stamina_cost: number;
  user_arousal: number;
  user_pain: number;
  user_orgasm: number;
  target_arousal: number;
  target_pain: number;
  target_orgasm: number;
  message_start: string | null;
  message_tick: string | null;
  message_finish: string | null;
  message_climax_active: string | null;
  message_climax_passive: string | null;
  active_climax_location: string | null;
  passive_climax_location: string | null;
  sound_kind: string;
  created_text?: string | null;
  modified_text?: string | null;
};

type CustomActionsPayload = {
  templates?: CustomActionTemplate[];
  saved?: CustomActionSaved[];
  scope_options?: CustomActionOption[];
  part_options?: CustomActionOption[];
  climax_options?: CustomActionOption[];
  sound_options?: CustomActionOption[];
  editor?: CustomActionEditor | null;
  max_name_length?: number;
  max_message_length?: number;
  max_count?: number;
  export_text?: string;
};

type SexPrefsData = {
  preferences: SexPreference[];
  RolehudIcon: string;
  RolehudIconOptions: string[];
  FreeusehudIcon: string;
  FreeusehudIconOptions: string[];
  erpGroups?: ErpGroup[];
  kinkCategories?: KinkCategory[];
  customActions?: CustomActionsPayload;
  custom?: CustomActionsPayload;
};

type SexPrefsTab = 'preferences' | 'kinks' | 'custom';

// Action names must match SEXPREF_ACTION_* in code/_DEFINES/sexcon_defines.dm.
const TOGGLE_ERP_PREFERENCE_ACTION = 'toggleErpPreference';
const TOGGLE_ERP_FLAG_ACTION = 'toggleErpFlag';
const TOGGLE_KINK_ACTION = 'toggleKink';
const SET_KINK_INTENSITY_ACTION = 'setKinkIntensity';
const SET_KINK_NOTES_ACTION = 'setKinkNotes';
// Action names must match NSFW_CUSTOM_UI_* in
// code/datums/sexcon/custom/custom_action_editor.dm.
const CUSTOM_SELECT_TEMPLATE_ACTION = 'customActionSelectTemplate';
const CUSTOM_SELECT_SAVED_ACTION = 'customActionSelectSaved';
const CUSTOM_RESET_ACTION = 'customActionReset';
const CUSTOM_SET_FIELD_ACTION = 'customActionSetField';
const CUSTOM_SAVE_ACTION = 'customActionSave';
const CUSTOM_DELETE_ACTION = 'customActionDelete';
const CUSTOM_IMPORT_ACTION = 'customActionImport';

// Must match NSFW_CUSTOM_SCOPE_SELF in custom_actions.dm.
const CUSTOM_SCOPE_SELF = 2;

// Must match KINK_NOTES_MAX_LENGTH in code/_DEFINES/kinks.dm.
const KINK_NOTES_MAX_LENGTH = 256;
const KINK_INTENSITY_LEVELS = [1, 2, 3, 4, 5];
const KINK_INTENSITY_LABELS = [
  'Very Light',
  'Light',
  'Moderate',
  'Intense',
  'Very Intense',
];

export const SexPrefs = () => {
  return (
    <Window title="Sex Preferences" width={560} height={780}>
      <Window.Content scrollable>
        <SexPrefsContent />
      </Window.Content>
    </Window>
  );
};

export const SexPrefsContent = () => {
  const { act, data } = useBackend<SexPrefsData>();
  const [tab, setTab] = useState<SexPrefsTab>('preferences');
  const preferences = data.preferences ?? [];
  const erpGroups = data.erpGroups ?? [];
  const kinkCategories = data.kinkCategories ?? [];
  const customActions = data.customActions ?? data.custom ?? {};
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
        onClick={() => act('togglePreference', { preference: preference.id })}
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
      <Tabs>
        <Tabs.Tab
          selected={tab === 'preferences'}
          onClick={() => setTab('preferences')}
        >
          Preferences
        </Tabs.Tab>
        <Tabs.Tab selected={tab === 'kinks'} onClick={() => setTab('kinks')}>
          Kinks
        </Tabs.Tab>
        <Tabs.Tab selected={tab === 'custom'} onClick={() => setTab('custom')}>
          Custom Actions
        </Tabs.Tab>
      </Tabs>
      {tab === 'preferences' ? (
        <>
          <NoticeBox info>
            These settings are saved to your preferences. Changes save
            immediately. The selected HUD icon is visible to everyone.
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
                    onClick={() => act('setFreeuseHudIcon', { icon })}
                  >
                    {icon}
                  </Button>
                </Stack.Item>
              ))}
            </Stack>
          </Section>
        </>
      ) : tab === 'kinks' ? (
        <KinksTab categories={kinkCategories} />
      ) : (
        <CustomActionsTab payload={customActions} />
      )}
    </>
  );
};

const KinksTab = ({ categories }: { categories: KinkCategory[] }) => {
  if (!categories.length) {
    return <NoticeBox>No kinks are available.</NoticeBox>;
  }
  return (
    <>
      <NoticeBox info>
        Choose the kinks that apply to your character. Intensity runs from 1
        (very light) to 5 (very intense). Notes are private and save when you
        click away from the field.
      </NoticeBox>
      {categories.map((category) => (
        <Section key={category.name} title={category.name}>
          <LabeledList>
            {(category.kinks ?? []).map((kink) => (
              <KinkRow key={kink.name} kink={kink} />
            ))}
          </LabeledList>
        </Section>
      ))}
    </>
  );
};

const KinkRow = ({ kink }: { kink: Kink }) => {
  const { act } = useBackend<SexPrefsData>();
  const [notes, setNotes] = useState(kink.notes ?? '');
  useEffect(() => {
    setNotes(kink.notes ?? '');
  }, [kink.notes]);
  const intensity = Math.min(Math.max(kink.intensity || 1, 1), 5);
  const commitNotes = () => {
    if (notes !== (kink.notes ?? '')) {
      act(SET_KINK_NOTES_ACTION, { kink: kink.name, notes });
    }
  };
  return (
    <LabeledList.Item label={kink.name} verticalAlign="top">
      <Stack vertical>
        <Stack.Item>
          <Button.Checkbox
            checked={!!kink.enabled}
            fluid
            tooltip={kink.description || undefined}
            onClick={() => act(TOGGLE_KINK_ACTION, { kink: kink.name })}
          >
            {kink.description}
          </Button.Checkbox>
        </Stack.Item>
        {kink.enabled ? (
          <>
            <Stack.Item>
              <Stack align="center">
                <Stack.Item>
                  <Box color="label">Intensity:</Box>
                </Stack.Item>
                {KINK_INTENSITY_LEVELS.map((level) => (
                  <Stack.Item key={level}>
                    <Button
                      compact
                      selected={intensity === level}
                      tooltip={KINK_INTENSITY_LABELS[level - 1]}
                      onClick={() =>
                        act(SET_KINK_INTENSITY_ACTION, {
                          kink: kink.name,
                          intensity: level,
                        })
                      }
                    >
                      {level}
                    </Button>
                  </Stack.Item>
                ))}
                <Stack.Item>
                  <Box italic>{KINK_INTENSITY_LABELS[intensity - 1]}</Box>
                </Stack.Item>
              </Stack>
            </Stack.Item>
            <Stack.Item>
              <Input
                fluid
                maxLength={KINK_NOTES_MAX_LENGTH}
                placeholder="Private notes (optional)"
                value={notes}
                onChange={setNotes}
                onBlur={commitNotes}
              />
            </Stack.Item>
          </>
        ) : null}
      </Stack>
    </LabeledList.Item>
  );
};

// --- Custom Actions tab --------------------------------------------------------------------------

const optionLabel = (
  options: CustomActionOption[],
  value: string | number | null | undefined,
): string | undefined => options.find((option) => option.value === value)?.name;

const optionValue = (
  options: CustomActionOption[],
  label: string,
): string | number | null =>
  options.find((option) => option.name === label)?.value ?? null;

type CustomTextFieldProps = {
  label: string;
  field: string;
  value: string | null;
  maxLength: number;
  required?: boolean;
  multiline?: boolean;
  placeholder?: string;
};

const CustomTextField = (props: CustomTextFieldProps) => {
  const { act } = useBackend<SexPrefsData>();
  const { field, label, maxLength, multiline, placeholder, required, value } =
    props;
  const [text, setText] = useState(value ?? '');
  useEffect(() => {
    setText(value ?? '');
  }, [value]);
  const commit = () => {
    if (required && !text.trim()) {
      setText(value ?? '');
      return;
    }
    if (text !== (value ?? '')) {
      act(CUSTOM_SET_FIELD_ACTION, { field, value: text });
    }
  };
  return (
    <LabeledList.Item label={label} verticalAlign="top">
      {multiline ? (
        <TextArea
          fluid
          height="56px"
          maxLength={maxLength}
          placeholder={placeholder}
          value={text}
          onChange={setText}
          onBlur={commit}
        />
      ) : (
        <Input
          fluid
          maxLength={maxLength}
          placeholder={placeholder}
          value={text}
          onChange={setText}
          onBlur={commit}
        />
      )}
    </LabeledList.Item>
  );
};

type CustomNumberFieldProps = {
  label: string;
  field: string;
  value: number;
  minValue: number;
  maxValue: number;
  step?: number;
  unit?: string;
};

const CustomNumberField = (props: CustomNumberFieldProps) => {
  const { act } = useBackend<SexPrefsData>();
  const { field, label, maxValue, minValue, step, unit, value } = props;
  return (
    <LabeledList.Item label={label}>
      <NumberInput
        fluid
        value={value}
        minValue={minValue}
        maxValue={maxValue}
        step={step ?? 0.1}
        unit={unit}
        onChange={(nextValue: number) =>
          act(CUSTOM_SET_FIELD_ACTION, { field, value: nextValue })
        }
      />
    </LabeledList.Item>
  );
};

type CustomToggleFieldProps = {
  label: string;
  field: string;
  checked: BooleanLike;
  tooltip?: string;
};

const CustomToggleField = (props: CustomToggleFieldProps) => {
  const { act } = useBackend<SexPrefsData>();
  const { checked, field, label, tooltip } = props;
  return (
    <LabeledList.Item label={label}>
      <Button.Checkbox
        checked={!!checked}
        fluid
        tooltip={tooltip}
        onClick={() =>
          act(CUSTOM_SET_FIELD_ACTION, { field, value: !checked })
        }
      >
        {checked ? 'Enabled' : 'Disabled'}
      </Button.Checkbox>
    </LabeledList.Item>
  );
};

type CustomDropdownFieldProps = {
  label: string;
  field: string;
  options: CustomActionOption[];
  value: string | number | null;
};

const CustomDropdownField = (props: CustomDropdownFieldProps) => {
  const { act } = useBackend<SexPrefsData>();
  const { field, label, options, value } = props;
  return (
    <LabeledList.Item label={label}>
      <Dropdown
        fluid
        options={options.map((option) => option.name)}
        selected={optionLabel(options, value)}
        onSelected={(selectedLabel: string) =>
          act(CUSTOM_SET_FIELD_ACTION, {
            field,
            value: optionValue(options, selectedLabel),
          })
        }
      />
    </LabeledList.Item>
  );
};

type CustomActionEditorFormProps = {
  editor: CustomActionEditor;
  payload: CustomActionsPayload;
};

const CustomActionEditorForm = ({
  editor,
  payload,
}: CustomActionEditorFormProps) => {
  const { act } = useBackend<SexPrefsData>();
  const scopeOptions = payload.scope_options ?? [];
  const partOptions = payload.part_options ?? [];
  const climaxOptions = payload.climax_options ?? [];
  const soundOptions = payload.sound_options ?? [];
  const maxNameLength = payload.max_name_length ?? 64;
  const maxMessageLength = payload.max_message_length ?? 400;
  const isSolo = editor.scope === CUSTOM_SCOPE_SELF;

  return (
    <Section
      title={
        editor.is_saved
          ? `Editing: ${editor.name}`
          : `New Action: ${editor.name}`
      }
    >
      <LabeledList>
        <CustomTextField
          label="Name"
          field="name"
          value={editor.name}
          maxLength={maxNameLength}
          required
        />
        <CustomDropdownField
          label="Scope"
          field="scope"
          options={scopeOptions}
          value={editor.scope}
        />
        <CustomDropdownField
          label="User part"
          field="user_part"
          options={partOptions}
          value={editor.user_part}
        />
        <CustomDropdownField
          label="Target part"
          field="target_part"
          options={partOptions}
          value={editor.target_part}
        />
        <LabeledList.Item label="Part filter">
          <Box color="label">{editor.filter_summary}</Box>
        </LabeledList.Item>
      </LabeledList>
      <Section title="Requirements and Flags">
        <LabeledList>
          <CustomToggleField
            label="Require same tile"
            field="require_same_tile"
            checked={editor.require_same_tile}
          />
          <CustomToggleField
            label="Require grab"
            field="require_grab"
            checked={editor.require_grab}
          />
          <CustomToggleField
            label="Requires free hands"
            field="requires_free_hands"
            checked={editor.requires_free_hands}
            tooltip="The actor must have at least one empty hand."
          />
          <CustomToggleField
            label="Gags user"
            field="gags_user"
            checked={editor.gags_user}
            tooltip="Occupies your mouth with the gag/mouth-lock system while this action runs."
          />
          <CustomToggleField
            label="Gags target"
            field="gags_target"
            checked={editor.gags_target}
            tooltip="Occupies the target's mouth with the gag/mouth-lock system while this action runs."
          />
        </LabeledList>
      </Section>
      <Section title="Timing and Stamina">
        <LabeledList>
          <CustomNumberField
            label="Action time"
            field="do_time_seconds"
            value={editor.do_time_seconds}
            minValue={0.5}
            maxValue={10}
            step={0.1}
            unit="s"
          />
          <CustomNumberField
            label="Stamina cost per cycle"
            field="stamina_cost"
            value={editor.stamina_cost}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
        </LabeledList>
      </Section>
      <Section title="Arousal, Pain and Orgasm">
        {isSolo ? (
          <Box color="label" italic>
            Solo actions apply both the user and target effect values to you.
          </Box>
        ) : null}
        <LabeledList>
          <CustomNumberField
            label="Your arousal"
            field="user_arousal"
            value={editor.user_arousal}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
          <CustomNumberField
            label="Your pain"
            field="user_pain"
            value={editor.user_pain}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
          <CustomNumberField
            label="Your orgasm progress"
            field="user_orgasm"
            value={editor.user_orgasm}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
          <CustomNumberField
            label="Target arousal"
            field="target_arousal"
            value={editor.target_arousal}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
          <CustomNumberField
            label="Target pain"
            field="target_pain"
            value={editor.target_pain}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
          <CustomNumberField
            label="Target orgasm progress"
            field="target_orgasm"
            value={editor.target_orgasm}
            minValue={0}
            maxValue={10}
            step={0.1}
          />
        </LabeledList>
      </Section>
      <Section title="Messages">
        <LabeledList>
          <CustomTextField
            label="Start"
            field="message_start"
            value={editor.message_start}
            maxLength={maxMessageLength}
            multiline
            placeholder="e.g. {user} starts {name} with {target}."
          />
          <CustomTextField
            label="Tick"
            field="message_tick"
            value={editor.message_tick}
            maxLength={maxMessageLength}
            multiline
            placeholder="e.g. {user} keeps {name} going at a {speed} pace."
          />
          <CustomTextField
            label="Finish"
            field="message_finish"
            value={editor.message_finish}
            maxLength={maxMessageLength}
            multiline
            placeholder="e.g. {user} stops {name}."
          />
          <CustomTextField
            label="Climax (active)"
            field="message_climax_active"
            value={editor.message_climax_active}
            maxLength={maxMessageLength}
            multiline
            placeholder="Optional message for your own climax."
          />
          <CustomTextField
            label="Climax (passive)"
            field="message_climax_passive"
            value={editor.message_climax_passive}
            maxLength={maxMessageLength}
            multiline
            placeholder="Optional message for a partner's climax."
          />
        </LabeledList>
        <Box color="label" italic>
          Custom climax lines and locations are used when this action triggers
          a climax: On body, Inside, Oral, or On self route the message and
          fluids accordingly.
        </Box>
      </Section>
      <Section title="Sound and Climax Location">
        <LabeledList>
          <CustomDropdownField
            label="Sound"
            field="sound_kind"
            options={soundOptions}
            value={editor.sound_kind}
          />
          <CustomDropdownField
            label="Active climax location"
            field="active_climax_location"
            options={climaxOptions}
            value={editor.active_climax_location}
          />
          <CustomDropdownField
            label="Passive climax location"
            field="passive_climax_location"
            options={climaxOptions}
            value={editor.passive_climax_location}
          />
        </LabeledList>
      </Section>
      {editor.created_text || editor.modified_text ? (
        <Box color="label">
          {editor.created_text ? `Created: ${editor.created_text}` : ''}
          {editor.created_text && editor.modified_text ? ' | ' : ''}
          {editor.modified_text ? `Modified: ${editor.modified_text}` : ''}
        </Box>
      ) : null}
      <Box mt={1}>
        <Stack>
          <Stack.Item grow>
            <Button
              fluid
              icon="save"
              color="green"
              onClick={() => act(CUSTOM_SAVE_ACTION)}
            >
              Save
            </Button>
          </Stack.Item>
          <Stack.Item grow>
            <Button
              fluid
              icon="undo"
              onClick={() => act(CUSTOM_RESET_ACTION)}
            >
              Reset
            </Button>
          </Stack.Item>
          {editor.is_saved && editor.id ? (
            <Stack.Item grow>
              <Button
                fluid
                icon="trash"
                color="red"
                onClick={() =>
                  act(CUSTOM_DELETE_ACTION, { action: editor.id })
                }
              >
                Delete
              </Button>
            </Stack.Item>
          ) : null}
        </Stack>
      </Box>
    </Section>
  );
};

type CustomActionsTabProps = {
  payload: CustomActionsPayload;
};

const CustomActionsTab = ({ payload }: CustomActionsTabProps) => {
  const { act } = useBackend<SexPrefsData>();
  const templates = payload.templates ?? [];
  const saved = payload.saved ?? [];
  const editor = payload.editor ?? null;
  const maxCount = payload.max_count ?? 32;
  const maxNameLength = payload.max_name_length ?? 64;
  const maxMessageLength = payload.max_message_length ?? 400;
  const exportText = payload.export_text ?? '';
  const [importText, setImportText] = useState('');

  return (
    <>
      <NoticeBox info>
        Custom actions are saved to your preferences and appear in the Mob
        Interaction panel. Names are limited to {maxNameLength} characters and
        messages to {maxMessageLength} characters; up to {maxCount} actions can
        be saved.
        <Box mt={1}>
          {
            'Placeholders: {user}, {target}, {name}, {user_their}, {user_part}, {target_part}, {force}, {speed}'
          }
        </Box>
      </NoticeBox>
      <Section title="Start from a Template">
        {templates.length === 0 ? (
          <Box color="label">No templates are available.</Box>
        ) : (
          <Stack vertical>
            {templates.map((template) => (
              <Stack.Item key={template.id}>
                <Button
                  fluid
                  selected={!!template.selected}
                  onClick={() =>
                    act(CUSTOM_SELECT_TEMPLATE_ACTION, {
                      template: template.id,
                    })
                  }
                >
                  {template.name}
                </Button>
                <Box color="label">{template.summary}</Box>
              </Stack.Item>
            ))}
          </Stack>
        )}
      </Section>
      <Section title="Import / Export">
        <Box color="label" mb={1}>
          Export this character&apos;s custom actions as text, or paste a
          previously exported block below to import it. Imported actions receive
          fresh IDs and are sanitized through the same rules as the editor.
        </Box>
        <TextArea
          fluid
          height="96px"
          value={exportText}
          readOnly
          placeholder="No custom actions saved yet."
        />
        <Box color="label" mt={1} mb={1}>
          Import from exported text:
        </Box>
        <TextArea
          fluid
          height="96px"
          value={importText}
          placeholder="Paste exported custom-action JSON here."
          onChange={(value) => setImportText(value)}
        />
        <Box mt={1}>
          <Button
            icon="file-import"
            disabled={!importText.trim()}
            onClick={() => act(CUSTOM_IMPORT_ACTION, { text: importText })}
          >
            Import Actions
          </Button>
        </Box>
      </Section>
      <Section title="Saved Actions">
        {saved.length === 0 ? (
          <Box color="label">
            You have no saved custom actions yet. Pick a template to create one.
          </Box>
        ) : (
          <Stack vertical>
            {saved.map((entry) => (
              <Stack.Item key={entry.id}>
                <Stack>
                  <Stack.Item grow>
                    <Button
                      fluid
                      selected={!!entry.selected}
                      icon="pen"
                      onClick={() =>
                        act(CUSTOM_SELECT_SAVED_ACTION, { action: entry.id })
                      }
                    >
                      {entry.name}
                    </Button>
                  </Stack.Item>
                  <Stack.Item>
                    <Button
                      icon="trash"
                      color="red"
                      tooltip="Delete custom action"
                      onClick={() =>
                        act(CUSTOM_DELETE_ACTION, { action: entry.id })
                      }
                    />
                  </Stack.Item>
                </Stack>
                <Box color="label">{entry.summary}</Box>
              </Stack.Item>
            ))}
          </Stack>
        )}
      </Section>
      {editor ? (
        <CustomActionEditorForm editor={editor} payload={payload} />
      ) : (
        <NoticeBox>
          Choose a template or saved action above to start editing.
        </NoticeBox>
      )}
    </>
  );
};
