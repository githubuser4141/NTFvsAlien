import { useState } from 'react';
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
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type ContactAction = {
  name: string;
  ref: string;
  enabled: boolean;
  active: boolean;
  color?: string;
  disabledReason?: string | null;
  sortOrder?: number;
};

type BodyplanField = {
  id: string;
  label: string;
  value: string;
  options?: string[];
  size?: number;
  sizeOptions?: string[];
  min?: number;
  max?: number;
};

type BodyplanControl = {
  slot: string;
  name: string;
  active: boolean;
  visibility: string;
  alwaysAccessible: boolean;
  canArouse: boolean;
  excited: number;
};

type MobInteractionData = {
  targetName: string;
  isTargetSelf: boolean;
  excitation: number;
  targetExcitation: number;
  maxExcitation: number;
  speed: string;
  force: string;
  drainStyle: string;
  manualExcitation: string;
  doUntilFinished: boolean;
  showUnavailableParts: boolean;
  isTargetAdjacent: boolean;
  currentAction: string | null;
  canUseManualExcitation: boolean;
  actions: ContactAction[];
  bodyplan: BodyplanField[];
  bodyplanControls: BodyplanControl[];
  protrusionStorageVisible: boolean;
};

const BODYPLAN_VISIBILITY_NEVER = 'never';
const BODYPLAN_VISIBILITY_CLOTHED = 'clothed';
const BODYPLAN_VISIBILITY_ALWAYS = 'always';

const EXCITATION_NONE = 1;
const EXCITATION_PARTIAL = 2;
const EXCITATION_FULL = 3;

export const MobInteraction = (_props: any) => {
  const { act, data } = useBackend<MobInteractionData>();
  const {
    targetName,
    isTargetSelf,
    excitation,
    targetExcitation,
    maxExcitation,
    speed,
    force,
    drainStyle,
    manualExcitation,
    doUntilFinished,
    showUnavailableParts,
    isTargetAdjacent,
    currentAction,
    canUseManualExcitation,
    actions = [],
    bodyplan = [],
    bodyplanControls = [],
    protrusionStorageVisible,
  } = data;
  const [tabIndex, setTabIndex] = useState(0);
  const [searchText, setSearchText] = useState('');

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
  const filteredBodyplan = bodyplan.filter(
    (field) =>
      field.label.toLowerCase().includes(searchText.toLowerCase()) &&
      (protrusionStorageVisible || field.id !== 'protrusionStorage'),
  );
  const filteredBodyplanControls = bodyplanControls.filter((field) =>
    field.name.toLowerCase().includes(searchText.toLowerCase()),
  );

  return (
    <Window width={520} height={660} title="Mob Interaction">
      <Window.Content>
        <Stack vertical fill>
          <Stack.Item>
            <Section title={isTargetSelf ? 'Self Interaction' : targetName}>
              <Stack vertical>
                <Stack.Item>
                  <ProgressBar value={excitation} maxValue={maxExcitation} color="pink">
                    <Icon name="heart" /> Your Excitation
                  </ProgressBar>
                </Stack.Item>
                {!isTargetSelf && (
                  <Stack.Item>
                    <ProgressBar
                      value={targetExcitation}
                      maxValue={maxExcitation}
                      color="purple"
                    >
                      <Icon name="heart" /> Their Excitation
                    </ProgressBar>
                  </Stack.Item>
                )}
              </Stack>
            </Section>
          </Stack.Item>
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
                    {canUseManualExcitation && (
                      <Stack.Item grow>
                        <ControlPair
                          label="Excitation"
                          value={manualExcitation}
                          action="manual_excitation"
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
                Bodyplan Options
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
                        : 'Search for a bodyplan option'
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
                      {filteredBodyplanControls.map((bodyplan) => (
                        <LabeledList.Item
                          key={bodyplan.slot}
                          label={bodyplan.name}
                          color={bodyplan.active ? undefined : 'grey'}
                        >
                          <Stack justify="flex-end">
                            <Stack.Item>
                              <Button
                                icon={
                                  bodyplan.alwaysAccessible
                                    ? 'lock-open'
                                    : 'lock'
                                }
                                color={
                                  bodyplan.alwaysAccessible
                                    ? 'good'
                                    : 'default'
                                }
                                tooltip={
                                  bodyplan.alwaysAccessible
                                    ? 'Can be accessed through clothes'
                                    : 'Normal clothing rules'
                                }
                                onClick={() =>
                                  act('toggle_bodyplan_accessibility', {
                                    bodyplan: bodyplan.slot,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye"
                                selected={
                                  bodyplan.visibility ===
                                  BODYPLAN_VISIBILITY_ALWAYS
                                }
                                tooltip="Always display"
                                onClick={() =>
                                  act('toggle_bodyplan_visibility', {
                                    bodyplan: bodyplan.slot,
                                    visibility: BODYPLAN_VISIBILITY_ALWAYS,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye-low-vision"
                                selected={
                                  bodyplan.visibility ===
                                  BODYPLAN_VISIBILITY_CLOTHED
                                }
                                tooltip="Display with clothes ruling"
                                onClick={() =>
                                  act('toggle_bodyplan_visibility', {
                                    bodyplan: bodyplan.slot,
                                    visibility: BODYPLAN_VISIBILITY_CLOTHED,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon="eye-slash"
                                selected={
                                  bodyplan.visibility ===
                                  BODYPLAN_VISIBILITY_NEVER
                                }
                                tooltip="Never display"
                                onClick={() =>
                                  act('toggle_bodyplan_visibility', {
                                    bodyplan: bodyplan.slot,
                                    visibility: BODYPLAN_VISIBILITY_NEVER,
                                  })
                                }
                              />
                            </Stack.Item>
                            <Stack.Item>
                              <Button
                                icon={
                                  bodyplan.canArouse
                                    ? bodyplan.excited === EXCITATION_NONE
                                      ? 'heart'
                                      : bodyplan.excited === EXCITATION_PARTIAL
                                        ? 'heartbeat'
                                        : 'heart-circle-bolt'
                                    : 'times'
                                }
                                color={
                                  !bodyplan.canArouse
                                    ? 'grey'
                                    : bodyplan.excited === EXCITATION_NONE
                                      ? 'red'
                                      : bodyplan.excited === EXCITATION_PARTIAL
                                        ? 'good'
                                        : 'pink'
                                }
                                disabled={!bodyplan.canArouse}
                                tooltip={
                                  bodyplan.canArouse
                                    ? bodyplan.excited === EXCITATION_NONE
                                      ? 'Set protrusion display to unaroused or stored.'
                                      : bodyplan.excited === EXCITATION_PARTIAL
                                        ? 'Set protrusion display to flaccid.'
                                        : 'Set protrusion display to erect.'
                                    : 'This part has no excitation state.'
                                }
                                onClick={() =>
                                  act('toggle_bodyplan_excitation', {
                                    bodyplan: bodyplan.slot,
                                    excitation:
                                      bodyplan.excited === EXCITATION_NONE
                                        ? EXCITATION_PARTIAL
                                        : bodyplan.excited === EXCITATION_PARTIAL
                                          ? EXCITATION_FULL
                                          : EXCITATION_NONE,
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
                      {filteredBodyplan.map((field) => (
                        <LabeledList.Item key={field.id} label={field.label}>
                          {field.options ? (
                            <Dropdown
                              options={field.options}
                              selected={field.value}
                              onSelected={(value: string) =>
                                act('bodyplan_dropdown', {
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
                                act('bodyplan_size', {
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
                                act('bodyplan_size', {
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
                          onClick={() => act('bodyplan_reset')}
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
