import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Tabs,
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

type SexPrefsData = {
  preferences: SexPreference[];
  RolehudIcon: string;
  RolehudIconOptions: string[];
  FreeusehudIcon: string;
  FreeusehudIconOptions: string[];
  erpGroups?: ErpGroup[];
  kinkCategories?: KinkCategory[];
};

type SexPrefsTab = 'preferences' | 'kinks';

// Action names must match SEXPREF_ACTION_* in code/_DEFINES/sexcon_defines.dm.
const TOGGLE_ERP_PREFERENCE_ACTION = 'toggleErpPreference';
const TOGGLE_ERP_FLAG_ACTION = 'toggleErpFlag';
const TOGGLE_KINK_ACTION = 'toggleKink';
const SET_KINK_INTENSITY_ACTION = 'setKinkIntensity';
const SET_KINK_NOTES_ACTION = 'setKinkNotes';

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
    <Window title="Sex Preferences" width={500} height={720}>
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
      ) : (
        <KinksTab categories={kinkCategories} />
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
