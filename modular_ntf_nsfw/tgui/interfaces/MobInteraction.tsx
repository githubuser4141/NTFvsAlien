import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  Input,
  LabeledList,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
  Tabs,
  TextArea,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type SexAction = {
  name: string;
  ref: string;
  enabled: boolean;
  active: boolean;
  color?: string;
  disabledReason?: string | null;
  sortOrder?: number;
};

type GenitalField = {
  id: string;
  label: string;
  value: string;
  options?: string[];
  size?: number;
  sizeOptions?: string[];
  min?: number;
  max?: number;
};

type GenitalControl = {
  slot: string;
  name: string;
  active: boolean;
  visibility: string;
  alwaysAccessible: boolean;
  canArouse: boolean;
  aroused: number;
};

type SceneParticipant = {
  ref: string;
  name: string;
  isUser: boolean;
  isTarget: boolean;
  isSelected: boolean;
  hasPattern: boolean;
};

type ScenePattern = {
  id: string;
  name: string;
  focusName?: string | null;
  focusRef?: string | null;
  isFocus: boolean;
  participants: string[];
  counterparts: string[];
};

type AftermathBar = {
  name: string;
  tip?: string | null;
  pct: number;
  harsh: boolean;
};

type PartnerNote = {
  title: string;
  content: string;
  created: string;
  lastModified: string;
};

type PartnerNotes = {
  targetKey?: string | null;
  canEdit: boolean;
  yours: PartnerNote[];
  theirs: PartnerNote[];
};

type MobInteractionData = {
  targetName: string;
  isTargetSelf: boolean;
  arousal: number;
  targetArousal: number;
  maxArousal: number;
  orgasmProgress: number;
  targetOrgasmProgress: number;
  maxOrgasmProgress: number;
  edgingCharge: number;
  targetEdgingCharge: number;
  maxEdging: number;
  clenchActive: boolean;
  autoClench: boolean;
  speed: string;
  force: string;
  drainStyle: string;
  manualArousal: string;
  doUntilFinished: boolean;
  showUnavailableParts: boolean;
  isTargetAdjacent: boolean;
  currentAction: string | null;
  canUseManualArousal: boolean;
  actions: SexAction[];
  genitals: GenitalField[];
  genitalControls: GenitalControl[];
  cockStorageVisible: boolean;
  sceneDisplayName?: string | null;
  sceneParticipants: SceneParticipant[];
  scenePatterns: ScenePattern[];
  aftermathBars?: AftermathBar[];
  targetAftermathBars?: AftermathBar[];
  stress?: number;
  stressLabel?: string | null;
  stressTip?: string | null;
  targetStress?: number | null;
  targetStressLabel?: string | null;
  targetStressTip?: string | null;
  comeUndone?: boolean;
  notes?: PartnerNotes;
};

const GENITAL_VISIBILITY_NEVER = 'never';
const GENITAL_VISIBILITY_CLOTHED = 'clothed';
const GENITAL_VISIBILITY_ALWAYS = 'always';

const AROUSAL_NONE = 1;
const AROUSAL_PARTIAL = 2;
const AROUSAL_FULL = 3;

export const MobInteraction = (_props: any) => {
  const { act, data } = useBackend<MobInteractionData>();
  const {
    targetName,
    isTargetSelf,
    arousal,
    targetArousal,
    maxArousal,
    orgasmProgress = 0,
    targetOrgasmProgress = 0,
    maxOrgasmProgress = 100,
    edgingCharge = 0,
    targetEdgingCharge = 0,
    maxEdging = 90,
    clenchActive = false,
    autoClench = false,
    speed,
    force,
    drainStyle,
    manualArousal,
    doUntilFinished,
    showUnavailableParts,
    isTargetAdjacent,
    currentAction,
    canUseManualArousal,
    actions = [],
    genitals = [],
    genitalControls = [],
    cockStorageVisible,
    sceneDisplayName,
    sceneParticipants = [],
    scenePatterns = [],
    aftermathBars = [],
    targetAftermathBars = [],
    stress = 0,
    stressLabel = 'Good',
    stressTip = null,
    targetStress = null,
    targetStressLabel = null,
    targetStressTip = null,
    comeUndone = false,
    notes = { canEdit: false, yours: [], theirs: [] },
  } = data;
  const [tabIndex, setTabIndex] = useState(0);
  const [searchText, setSearchText] = useState('');
  const [noteTitle, setNoteTitle] = useState('');
  const [noteContent, setNoteContent] = useState('');
  const [editingNoteTitle, setEditingNoteTitle] = useState<string | null>(null);

  useEffect(() => {
    setNoteTitle('');
    setNoteContent('');
    setEditingNoteTitle(null);
  }, [targetName]);

  const clearNoteDraft = () => {
    setNoteTitle('');
    setNoteContent('');
    setEditingNoteTitle(null);
  };

  const saveNote = () => {
    if (!noteTitle.trim() || !noteContent.trim()) {
      return;
    }
    if (editingNoteTitle) {
      act('note_edit', { title: editingNoteTitle, content: noteContent });
    } else {
      act('note_add', { title: noteTitle, content: noteContent });
    }
    clearNoteDraft();
  };

  const filteredActions = actions
    .map((actionEntry, index) => ({ actionEntry, index }))
    .filter(({ actionEntry }) =>
      actionEntry.name.toLowerCase().includes(searchText.toLowerCase()),
    )
    .sort(
      (left, right) =>
        (left.actionEntry.sortOrder ?? 50) -
          (right.actionEntry.sortOrder ?? 50) || left.index - right.index,
    )
    .map(({ actionEntry }) => actionEntry);
  const filteredGenitals = genitals.filter(
    (field) =>
      field.label.toLowerCase().includes(searchText.toLowerCase()) &&
      (cockStorageVisible || field.id !== 'cockStorage'),
  );
  const filteredGenitalControls = genitalControls.filter((field) =>
    field.name.toLowerCase().includes(searchText.toLowerCase()),
  );

  return (
    <Window width={520} height={740} title="Mob Interaction">
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Section title={isTargetSelf ? 'Self Interaction' : targetName}>
              <Stack vertical>
                <Stack.Item>
                  <ProgressBar value={arousal} maxValue={maxArousal} color="pink">
                    <Icon name="heart" /> Your Arousal
                  </ProgressBar>
                </Stack.Item>
                {!isTargetSelf && (
                  <Stack.Item>
                    <ProgressBar
                      value={targetArousal}
                      maxValue={maxArousal}
                      color="purple"
                    >
                      <Icon name="heart" /> Their Arousal
                    </ProgressBar>
                  </Stack.Item>
                )}
                <Stack.Item>
                  <ProgressBar
                    value={orgasmProgress}
                    maxValue={maxOrgasmProgress || 100}
                    color="pink"
                  >
                    <Icon name="heart-circle-bolt" /> Your Climax
                  </ProgressBar>
                </Stack.Item>
                {!isTargetSelf && (
                  <Stack.Item>
                    <ProgressBar
                      value={targetOrgasmProgress}
                      maxValue={maxOrgasmProgress || 100}
                      color="purple"
                    >
                      <Icon name="heart-circle-bolt" /> Their Climax
                    </ProgressBar>
                  </Stack.Item>
                )}
                {edgingCharge > 0 && (
                  <Stack.Item>
                    <ProgressBar
                      value={edgingCharge}
                      maxValue={maxEdging || 90}
                      color="orange"
                    >
                      <Icon name="heartbeat" /> Your Edging
                    </ProgressBar>
                  </Stack.Item>
                )}
                {!isTargetSelf && targetEdgingCharge > 0 && (
                  <Stack.Item>
                    <ProgressBar
                      value={targetEdgingCharge}
                      maxValue={maxEdging || 90}
                      color="orange"
                    >
                      <Icon name="heartbeat" /> Their Edging
                    </ProgressBar>
                  </Stack.Item>
                )}
                {(clenchActive || autoClench) && (
                  <Stack.Item>
                    <Box
                      color={clenchActive ? 'red' : 'label'}
                      bold={clenchActive}
                      italic={!clenchActive}
                    >
                      <Icon name="shield-alt" />{' '}
                      {clenchActive
                        ? 'Clenching: incoming acts are muffled'
                        : 'Auto-clench armed (combat mode)'}
                    </Box>
                  </Stack.Item>
                )}
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section title="Aftermath & Stress">
              <Stack vertical>
                <Stack.Item>
                  <Box>
                    <Icon name="brain" /> Stress: <b>{stressLabel}</b> (
                    {stress})
                    {stressTip ? (
                      <Box italic color="label">
                        {stressTip}
                      </Box>
                    ) : null}
                  </Box>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    fluid
                    icon={comeUndone ? 'heart-broken' : 'heart'}
                    selected={comeUndone}
                    tooltip="On: any climax can bring on the harsh Undoing aftereffects, however tender the sex."
                    onClick={() => act('toggle_come_undone')}
                  >
                    Come Undone Easily: {comeUndone ? 'On' : 'Off'}
                  </Button>
                </Stack.Item>
                {aftermathBars.map((bar) => (
                  <Stack.Item key={`own:${bar.name}`}>
                    <ProgressBar
                      value={bar.pct}
                      maxValue={100}
                      color={bar.harsh ? 'red' : 'orange'}
                    >
                      <Icon name={bar.harsh ? 'brain' : 'bed'} /> {bar.name}
                    </ProgressBar>
                  </Stack.Item>
                ))}
                {!isTargetSelf && targetStress !== null && (
                  <Stack.Item>
                    <Box>
                      <Icon name="user" /> Their Stress:{' '}
                      <b>{targetStressLabel}</b> ({targetStress})
                      {targetStressTip ? (
                        <Box italic color="label">
                          {targetStressTip}
                        </Box>
                      ) : null}
                    </Box>
                  </Stack.Item>
                )}
                {!isTargetSelf &&
                  targetAftermathBars.map((bar) => (
                    <Stack.Item key={`target:${bar.name}`}>
                      <ProgressBar
                        value={bar.pct}
                        maxValue={100}
                        color={bar.harsh ? 'red' : 'orange'}
                      >
                        <Icon name={bar.harsh ? 'brain' : 'bed'} /> Their{' '}
                        {bar.name}
                      </ProgressBar>
                    </Stack.Item>
                  ))}
              </Stack>
            </Section>
          </Stack.Item>
          {!isTargetSelf && (
            <Stack.Item>
              <Section title="Partner Notes">
                <Stack vertical>
                  {notes.yours.length === 0 ? (
                    <Box italic color="label">
                      No notes about this partner yet.
                    </Box>
                  ) : (
                    notes.yours.map((note) => (
                      <Box
                        key={note.title}
                        p={1}
                        backgroundColor="rgba(0, 0, 0, 0.2)"
                      >
                        <Stack>
                          <Stack.Item grow>
                            <Box bold>{note.title}</Box>
                            <Box style={{ whiteSpace: 'pre-wrap' }}>
                              {note.content}
                            </Box>
                          </Stack.Item>
                          <Stack.Item>
                            <Button
                              icon="edit"
                              tooltip="Edit note"
                              onClick={() => {
                                setEditingNoteTitle(note.title);
                                setNoteTitle(note.title);
                                setNoteContent(note.content);
                              }}
                            />
                            <Button.Confirm
                              icon="trash"
                              color="bad"
                              tooltip="Delete note"
                              confirmContent="Delete this note?"
                              onClick={() =>
                                act('note_remove', { title: note.title })
                              }
                            />
                          </Stack.Item>
                        </Stack>
                      </Box>
                    ))
                  )}
                  {notes.canEdit && (
                    <Box mt={1}>
                      <Input
                        fluid
                        maxLength={128}
                        placeholder="Note title"
                        value={noteTitle}
                        disabled={!!editingNoteTitle}
                        onChange={(value) => setNoteTitle(value)}
                      />
                      <TextArea
                        fluid
                        mt={1}
                        height="72px"
                        maxLength={2000}
                        placeholder="Note content"
                        value={noteContent}
                        onChange={(value) => setNoteContent(value)}
                      />
                      <Stack mt={1}>
                        <Button
                          icon="save"
                          disabled={!noteTitle.trim() || !noteContent.trim()}
                          onClick={saveNote}
                        >
                          {editingNoteTitle ? 'Save Changes' : 'Add Note'}
                        </Button>
                        {editingNoteTitle && (
                          <Button icon="times" onClick={clearNoteDraft}>
                            Cancel
                          </Button>
                        )}
                      </Stack>
                    </Box>
                  )}
                  {notes.theirs.length > 0 && (
                    <Box mt={1}>
                      <Box bold>Their self-notes</Box>
                      {notes.theirs.map((note) => (
                        <Box
                          key={`their:${note.title}`}
                          p={1}
                          backgroundColor="rgba(0, 0, 0, 0.15)"
                        >
                          <Box bold>{note.title}</Box>
                          <Box style={{ whiteSpace: 'pre-wrap' }}>
                            {note.content}
                          </Box>
                        </Box>
                      ))}
                    </Box>
                  )}
                </Stack>
              </Section>
            </Stack.Item>
          )}
          {(sceneParticipants.length > 0 || scenePatterns.length > 0) && (
            <Stack.Item>
              <Section
                title={
                  sceneDisplayName ? `Scene: ${sceneDisplayName}` : 'Scene'
                }
              >
                <Stack vertical>
                  {sceneParticipants.length > 0 && (
                    <Stack.Item>
                      <Stack vertical>
                        {sceneParticipants.map((participant) => (
                          <Stack.Item key={participant.ref}>
                            <Button
                              fluid
                              selected={participant.isTarget}
                              icon={
                                participant.isUser
                                  ? 'user'
                                  : participant.hasPattern
                                    ? 'heart'
                                    : 'user-friends'
                              }
                              tooltip={
                                participant.isTarget
                                  ? 'Currently selected target'
                                  : 'Select as target'
                              }
                              onClick={() =>
                                act('select_participant', {
                                  participant_ref: participant.ref,
                                })
                              }
                            >
                              {participant.name}
                              {participant.isUser ? ' (you)' : ''}
                            </Button>
                          </Stack.Item>
                        ))}
                      </Stack>
                    </Stack.Item>
                  )}
                  {scenePatterns.map((patternEntry) => (
                    <Stack.Item
                      key={`${patternEntry.id}:${
                        patternEntry.focusRef || patternEntry.focusName || ''
                      }`}
                    >
                      <Box>
                        <Icon name="fire" />{' '}
                        <b>{patternEntry.name}</b>
                        {patternEntry.focusName
                          ? ` — focus: ${patternEntry.focusName}`
                          : ''}
                        {patternEntry.participants.length > 0
                          ? ` (${patternEntry.participants.join(', ')})`
                          : ''}
                      </Box>
                    </Stack.Item>
                  ))}
                </Stack>
              </Section>
            </Stack.Item>
          )}
          <Stack.Item>
            <Section>
              <Stack vertical>
                <Stack.Item>
                  <Stack fill>
                    <Stack.Item grow>
                      <ControlPair label="Speed" value={speed} action="speed" />
                    </Stack.Item>
                    <Stack.Item grow>
                      <ControlPair label="Force" value={force} action="force" />
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Stack fill>
                    <Stack.Item grow>
                      <ControlPair
                        label="Drain"
                        value={drainStyle}
                        action="drain_style"
                      />
                    </Stack.Item>
                    {canUseManualArousal && (
                      <Stack.Item grow>
                        <ControlPair
                          label="Arousal"
                          value={manualArousal}
                          action="manual_arousal"
                        />
                      </Stack.Item>
                    )}
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Stack fill>
                    <Stack.Item grow>
                      <Button
                        fluid
                        icon={doUntilFinished ? 'flag-checkered' : 'infinity'}
                        selected={doUntilFinished}
                        onClick={() => act('toggle_finished')}
                      >
                        {doUntilFinished ? 'Until Finished' : 'Until Stopped'}
                      </Button>
                    </Stack.Item>
                    <Stack.Item grow>
                      <Button
                        fluid
                        icon="stop"
                        color="red"
                        disabled={!currentAction}
                        onClick={() => act('stop')}
                      >
                        Stop
                      </Button>
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    fluid
                    icon={showUnavailableParts ? 'eye' : 'eye-slash'}
                    selected={showUnavailableParts}
                    onClick={() => act('toggle_unavailable_parts')}
                  >
                    {showUnavailableParts
                      ? 'Showing Missing Parts'
                      : 'Hiding Missing Parts'}
                  </Button>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Tabs fluid textAlign="center">
              <Tabs.Tab selected={tabIndex === 0} onClick={() => setTabIndex(0)}>
                Interactions
              </Tabs.Tab>
              <Tabs.Tab selected={tabIndex === 1} onClick={() => setTabIndex(1)}>
                Visibility
              </Tabs.Tab>
              <Tabs.Tab selected={tabIndex === 2} onClick={() => setTabIndex(2)}>
                Genital Options
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          <Stack.Item>
            <Stack align="center">
              <Stack.Item>
                <Icon name="search" />
              </Stack.Item>
              <Stack.Item grow>
                <Input
                  fluid
                  placeholder={
                    tabIndex === 0
                      ? 'Search for an interaction'
                      : tabIndex === 1
                        ? 'Search for visibility controls'
                        : 'Search for a genital option'
                  }
                  value={searchText}
                  onChange={(value) => setSearchText(value)}
                />
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item grow basis={0}>
            <Section fill scrollable>
              {tabIndex === 0 ? (
                <Stack vertical>
                  {filteredActions.map((actionEntry) => (
                    <Stack.Item key={actionEntry.ref}>
                      <Button
                        fluid
                        icon={actionEntry.active ? 'stop' : 'play'}
                        selected={actionEntry.active}
                        color={
                          actionEntry.active
                            ? 'green'
                            : actionEntry.color || 'pink'
                        }
                        disabled={!actionEntry.enabled && !actionEntry.active}
                        tooltip={
                          !actionEntry.enabled && !actionEntry.active
                            ? actionEntry.disabledReason || 'Unavailable'
                            : undefined
                        }
                        onClick={() =>
                          act('action', { action_type: actionEntry.ref })
                        }
                      >
                        {actionEntry.name}
                      </Button>
                    </Stack.Item>
                  ))}
                  {!isTargetAdjacent && filteredActions.length === 0 && (
                    <Stack.Item>
                      <Box color="label">Move closer to see nearby interactions.</Box>
                    </Stack.Item>
                  )}
                </Stack>
              ) : tabIndex === 1 ? (
                <Stack vertical>
                  <Stack.Item>
                    <LabeledList>
                      {filteredGenitalControls.map((genital) => (
                        <LabeledList.Item
                          key={genital.slot}
                          label={genital.name}
                          color={genital.active ? undefined : 'grey'}
                        >
                          <Stack justify="flex-end">
                            <Stack.Item>
                              <Button
                                icon={
                                  genital.alwaysAccessible
                                    ? 'lock-open'
                                    : 'lock'
                                }
                                color={
                                  genital.alwaysAccessible
                                    ? 'good'
                                    : 'default'
                                }
                                tooltip={
                                  genital.alwaysAccessible
                                    ? 'Can be accessed through clothes'
                                    : 'Normal clothing rules'
                                }
                                onClick={() =>
                                  act('toggle_genital_accessibility', {
                                    genital: genital.slot,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye"
                                selected={
                                  genital.visibility ===
                                  GENITAL_VISIBILITY_ALWAYS
                                }
                                tooltip="Always display"
                                onClick={() =>
                                  act('toggle_genital_visibility', {
                                    genital: genital.slot,
                                    visibility: GENITAL_VISIBILITY_ALWAYS,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye-low-vision"
                                selected={
                                  genital.visibility ===
                                  GENITAL_VISIBILITY_CLOTHED
                                }
                                tooltip="Display with clothes ruling"
                                onClick={() =>
                                  act('toggle_genital_visibility', {
                                    genital: genital.slot,
                                    visibility: GENITAL_VISIBILITY_CLOTHED,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye-slash"
                                selected={
                                  genital.visibility ===
                                  GENITAL_VISIBILITY_NEVER
                                }
                                tooltip="Never display"
                                onClick={() =>
                                  act('toggle_genital_visibility', {
                                    genital: genital.slot,
                                    visibility: GENITAL_VISIBILITY_NEVER,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon={
                                  genital.canArouse
                                    ? genital.aroused === AROUSAL_NONE
                                      ? 'heart'
                                      : genital.aroused === AROUSAL_PARTIAL
                                        ? 'heartbeat'
                                        : 'heart-circle-bolt'
                                    : 'times'
                                }
                                color={
                                  !genital.canArouse
                                    ? 'grey'
                                    : genital.aroused === AROUSAL_NONE
                                      ? 'red'
                                      : genital.aroused === AROUSAL_PARTIAL
                                        ? 'good'
                                        : 'pink'
                                }
                                disabled={!genital.canArouse}
                                tooltip={
                                  genital.canArouse
                                    ? genital.aroused === AROUSAL_NONE
                                      ? 'Set penis display to unaroused or stored.'
                                      : genital.aroused === AROUSAL_PARTIAL
                                        ? 'Set penis display to flaccid.'
                                        : 'Set penis display to erect.'
                                    : 'This part has no arousal state.'
                                }
                                onClick={() =>
                                  act('toggle_genital_arousal', {
                                    genital: genital.slot,
                                    arousal:
                                      genital.aroused === AROUSAL_NONE
                                        ? AROUSAL_PARTIAL
                                        : genital.aroused === AROUSAL_PARTIAL
                                          ? AROUSAL_FULL
                                          : AROUSAL_NONE,
                                  })
                                }
                              />
                            </Stack.Item>
                          </Stack>
                        </LabeledList.Item>
                      ))}
                    </LabeledList>
                  </Stack.Item>
                </Stack>
              ) : (
                <Stack vertical>
                  <Stack.Item>
                    <LabeledList>
                      {filteredGenitals.map((field) => (
                        <LabeledList.Item key={field.id} label={field.label}>
                          {field.options ? (
                            <Dropdown
                              options={field.options}
                              selected={field.value}
                              onSelected={(value: string) =>
                                act('genital_dropdown', {
                                  field: field.id,
                                  value,
                                })
                              }
                            />
                          ) : field.sizeOptions ? (
                            <Dropdown
                              options={field.sizeOptions}
                              selected={field.value}
                              onSelected={(value: string) =>
                                act('genital_size', {
                                  field: field.id,
                                  value,
                                })
                              }
                            />
                          ) : (
                            <NumberInput
                              value={field.size || 0}
                              minValue={field.min || 0}
                              maxValue={field.max || 10}
                              step={1}
                              width="64px"
                              onChange={(value) =>
                                act('genital_size', {
                                  field: field.id,
                                  value,
                                })
                              }
                            />
                          )}
                        </LabeledList.Item>
                      ))}
                      <LabeledList.Item label="Reset">
                        <Button
                          fluid
                          icon="ban"
                          color="bad"
                          onClick={() => act('genital_reset')}
                        >
                          Reset to default
                        </Button>
                      </LabeledList.Item>
                    </LabeledList>
                  </Stack.Item>
                </Stack>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const ControlPair = (props: {
  label: string;
  value: string;
  action: string;
}) => {
  const { act } = useBackend();

  return (
    <Stack align="center">
      <Stack.Item>
        <Button icon="chevron-left" onClick={() => act(`${props.action}_down`)} />
      </Stack.Item>
      <Stack.Item grow textAlign="center">
        {props.label}: {props.value}
      </Stack.Item>
      <Stack.Item>
        <Button icon="chevron-right" onClick={() => act(`${props.action}_up`)} />
      </Stack.Item>
    </Stack>
  );
};
