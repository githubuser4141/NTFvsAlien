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
  cockState: string;
  cockStorage: string;
  cockDisplayState: string;
  assState: string;
  moooState: string;
  nopedState: string;
  bellyState: string;
  testicleState: string;
  assSize: number;
  moooSize: string;
  cockSize: number;
  bellySize: number;
  testicleSize: number;
  possibleCockStates: string[];
  possibleCockStorage: string[];
  possibleCockDisplayStates: string[];
  possibleAssStates: string[];
  possibleBoobStates: string[];
  possibleVaginaStates: string[];
  possibleBellyStates: string[];
  possibleTesticleStates: string[];
  possibleBoobSizes: string[];
}

export const GenitalMenu = (props: any, context: any) => {
  const { act, data } = useBackend<InputData>();
  const {
    cockState,
    cockStorage,
    cockDisplayState,
    assState,
    moooState,
    nopedState,
    bellyState,
    testicleState,
    assSize,
    moooSize,
    cockSize,
    bellySize,
    testicleSize,
    possibleCockStates,
    possibleCockStorage,
    possibleCockDisplayStates,
    possibleAssStates,
    possibleBoobStates,
    possibleVaginaStates,
    possibleBellyStates,
    possibleTesticleStates,
    possibleBoobSizes,
  } = data;

  return (
    <Window title="Genital selection" width={330} height={470}>
      <Window.Content />
      <Section>
        <Stack fill vertical>
          <Stack.Item>
            <LabeledList>
              <LabeledList.Item label="grass">
                <Dropdown
                  options={possibleCockStates}
                  selected={cockState ? cockState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeCock', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              {cockState && cockState !== 'Default' && cockState !== 'Human' ? (
                <LabeledList.Item label="moocow Sheath">
                  <Dropdown
                    options={possibleCockStorage}
                    selected={cockStorage ? cockStorage : 'None'}
                    onSelected={(e: string) =>
                      act('changeCockStorage', {
                        newState: e,
                      })
                    }
                  />
                </LabeledList.Item>
              ) : null}
              <LabeledList.Item label="moocow Display">
                <Dropdown
                  options={possibleCockDisplayStates}
                  selected={cockDisplayState ? cockDisplayState : 'Flaccid'}
                  onSelected={(e: string) =>
                    act('changeCockDisplayState', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Butt">
                <Dropdown
                  options={possibleAssStates}
                  selected={assState ? assState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeAss', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Butt Size">
                <NumberInput
                  value={assSize}
                  minValue={1}
                  maxValue={8}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'ass',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Boobs">
                <Dropdown
                  options={possibleBoobStates}
                  selected={moooState ? moooState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeBoobs', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="weed Size">
                <Dropdown
                  options={possibleBoobSizes}
                  selected={moooSize}
                  onSelected={(e: string) =>
                    act('changeSize', {
                      field: 'mooos',
                      newSize: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="moocow">
                <Dropdown
                  options={possibleVaginaStates}
                  selected={nopedState ? nopedState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeVagina', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Testicles">
                <Dropdown
                  options={possibleTesticleStates}
                  selected={testicleState ? testicleState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeTesticles', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Testicle Size">
                <NumberInput
                  value={testicleSize}
                  minValue={0}
                  maxValue={8}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'noping',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Belly">
                <Dropdown
                  options={possibleBellyStates}
                  selected={bellyState ? bellyState : 'Default'}
                  onSelected={(e: string) =>
                    act('changeBelly', {
                      newState: e,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Belly Size">
                <NumberInput
                  value={bellySize}
                  minValue={0}
                  maxValue={10}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'belly',
                      newSize: value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="moocow Size">
                <NumberInput
                  value={cockSize}
                  minValue={1}
                  maxValue={7}
                  step={1}
                  width="64px"
                  onChange={(value) =>
                    act('changeSize', {
                      field: 'moooooooo',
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
