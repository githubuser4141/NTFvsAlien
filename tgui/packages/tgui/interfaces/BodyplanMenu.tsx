import {
  Button,
  Dropdown,
  LabeledList,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

interface InputData {
  protrusionState: string;
  protrusionStorage: string;
  protrusionDisplayState: string;
  posteriorState: string;
  mammaryState: string;
  canalState: string;
  abdomenState: string;
  gonadState: string;
  posteriorSize: number;
  mammarySize: string;
  protrusionSize: number;
  abdomenSize: number;
  gonadSize: number;
  possibleProtrusionStates: string[];
  possibleProtrusionStorage: string[];
  possibleProtrusionDisplayStates: string[];
  possiblePosteriorStates: string[];
  possibleMammaryStates: string[];
  possibleCanalStates: string[];
  possibleAbdomenStates: string[];
  possibleGonadStates: string[];
  possibleMammarySizes: string[];
}

export const BodyplanMenu = (props: any, context: any) => {
  const { act, data } = useBackend<InputData>();
  const {
    protrusionState,
    protrusionStorage,
    protrusionDisplayState,
    posteriorState,
    mammaryState,
    canalState,
    abdomenState,
    gonadState,
    posteriorSize,
    mammarySize,
    protrusionSize,
    abdomenSize,
    gonadSize,
    possibleProtrusionStates,
    possibleProtrusionStorage,
    possibleProtrusionDisplayStates,
    possiblePosteriorStates,
    possibleMammaryStates,
    possibleCanalStates,
    possibleAbdomenStates,
    possibleGonadStates,
    possibleMammarySizes,
  } = data;

  return (
    <Window title="Bodyplan selection" width={330} height={470}>
      <Window.Content />
      <Section>
        <Stack fill vertical>
          <Stack.Item>
            <LabeledList>
              <LabeledList.Item label="Bodyplan">
                <Dropdown
                  options={possibleProtrusionStates}
                  selected={protrusionState ? protrusionState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeProtrusion', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              {protrusionState && protrusionState !== 'Default' && protrusionState !== 'Human' ? (
                <LabeledList.Item label="Protrusion Sheath">
                  <Dropdown
                    options={possibleProtrusionStorage}
                    selected={protrusionStorage ? protrusionStorage : 'None'}
                    onSelected={(e: string) =>
                      act('changeProtrusionStorage', {
                        newState: e,
                      })
                    }
                  />
                </LabeledList.Item>
              ) : null}
              <LabeledList.Item label="Protrusion Display">
                <Dropdown
                  options={possibleProtrusionDisplayStates}
                  selected={protrusionDisplayState ? protrusionDisplayState : 'Flaccid'}
                  onSelected={(e: string) =>
                    act('changeProtrusionDisplayState', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Posterior">
                <Dropdown
                  options={possiblePosteriorStates}
                  selected={posteriorState ? posteriorState : 'Default'}
                  onSelected={(e: string) =>
                    act('changePosterior', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Posterior Size">
                <NumberInput
                  value={posteriorSize}
                  minValue={1}
                  maxValue={8}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'posterior',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Mammaries">
                <Dropdown
                  options={possibleMammaryStates}
                  selected={mammaryState ? mammaryState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeMammaries', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Mammary Size">
                <Dropdown
                  options={possibleMammarySizes}
                  selected={mammarySize}
                  onSelected={(e: string) =>
                    act('changeSize', {
                      field: 'mammaries',
                      newSize: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Canal">
                <Dropdown
                  options={possibleCanalStates}
                  selected={canalState ? canalState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeCanal', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Gonads">
                <Dropdown
                  options={possibleGonadStates}
                  selected={gonadState ? gonadState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeGonads', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Gonad Size">
                <NumberInput
                  value={gonadSize}
                  minValue={0}
                  maxValue={8}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'gonads',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Abdomen">
                <Dropdown
                  options={possibleAbdomenStates}
                  selected={abdomenState ? abdomenState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeAbdomen', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Abdomen Size">
                <NumberInput
                  value={abdomenSize}
                  minValue={0}
                  maxValue={10}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'abdomen',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Protrusion Size">
                <NumberInput
                  value={protrusionSize}
                  minValue={1}
                  maxValue={7}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'protrusion',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
            </LabeledList>
          </Stack.Item>
          <Stack.Item>
            <Button
              fluid
              bold
              color="bad"
              icon="ban"
              fontSize={1.25}
              textAlign="center"
              onClick={() => {
                act('reset');
              }}
            >
              Reset to default
            </Button>
          </Stack.Item>
        </Stack>
      </Section>
    </Window>
  );
};
