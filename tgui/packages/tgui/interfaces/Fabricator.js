import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, LabeledList, NoticeBox, ProgressBar, Section, Stack } from '../components';
import { Window } from '../layouts';

const EJECT_AMOUNTS = [5, 10, 25];

// Cost list where only the missing ingredients are red.
const CostList = (props) => {
  const { parts = [] } = props;
  return (
    <Box fontSize="0.9em">
      {parts.map((part, i) => (
        <Box key={i} inline color={part.missing ? 'bad' : 'label'} bold={!!part.missing}>
          {part.text}{i < parts.length - 1 ? ', ' : ''}
        </Box>
      ))}
    </Box>
  );
};

const MaterialStorage = (props, context) => {
  const { act } = useBackend(context);
  const { materials } = props;
  return (
    <Section title="Materials">
      <LabeledList>
        {materials.map((mat) => (
          <LabeledList.Item
            key={mat.name}
            label={mat.name}
            buttons={mat.eject_label === 'Eject' ? (
              <>
                {EJECT_AMOUNTS.map((count) => (
                  <Button
                    key={count}
                    content={count + 'x'}
                    disabled={(mat.sheets || 0) < count}
                    onClick={() => act('eject', { eject_key: mat.eject_key, amount: count })} />
                ))}
                <Button
                  content="All"
                  disabled={(mat.sheets || 0) < 1}
                  onClick={() => act('eject', { eject_key: mat.eject_key, amount: -1 })} />
              </>
            ) : (
              <Button
                content={mat.eject_label}
                disabled={!mat.stored}
                onClick={() => act('eject', { eject_key: mat.eject_key })} />
            )}>
            <ProgressBar value={mat.max ? mat.stored / mat.max : 0}>
              {mat.stored} / {mat.max}
            </ProgressBar>
          </LabeledList.Item>
        ))}
      </LabeledList>
    </Section>
  );
};

const BuildQueue = (props, context) => {
  const { act } = useBackend(context);
  const { current, queue, maxQueue, paused } = props;
  return (
    <Section
      title={`Build Queue (${queue.length}/${maxQueue})${paused ? ' - Paused' : ''}`}
      buttons={(
        <>
          <Button
            icon={paused ? 'play' : 'pause'}
            content={paused ? 'Resume' : 'Pause'}
            selected={!!paused}
            onClick={() => act('pause')} />
          <Button
            icon="trash"
            content="Clear"
            color="bad"
            disabled={!queue.length}
            onClick={() => act('clear_queue')} />
        </>
      )}>
      <Box mb={1}>
        {current ? (
          <ProgressBar value={current.progress} color={paused ? 'average' : 'good'}>
            Building: {current.name}
            {current.multiplier > 1 ? ` x${current.multiplier}` : ''}
            {' '}({Math.round(current.progress * 100)}%){paused ? ' - paused' : ''}
          </ProgressBar>
        ) : (
          <Box color="label">Idle.</Box>
        )}
      </Box>
      {queue.length === 0 ? (
        <Box color="label">Queue is empty.</Box>
      ) : (
        queue.map((order, i) => (
          <Stack key={order.reference} align="center" mb={0.5}>
            <Stack.Item grow>
              {i + 1}. {order.name}
              {order.multiplier > 1 ? ` x${order.multiplier}` : ''}
              {!!order.waiting && !paused && (
                <Box inline ml={1} color="average">(waiting for materials)</Box>
              )}
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="times"
                color="bad"
                tooltip="Remove from queue"
                onClick={() => act('cancel', { reference: order.reference })} />
            </Stack.Item>
          </Stack>
        ))
      )}
    </Section>
  );
};

const BuildOptions = (props, context) => {
  const { act } = useBackend(context);
  const { options, categories, category, queueFull } = props;
  const [search, setSearch] = useLocalState(context, 'fab_search', '');
  const query = search.trim().toLowerCase();
  const shown = options.filter((option) => {
    if (query) {
      // Searching looks through every category.
      return option.name.toLowerCase().includes(query);
    }
    return category === 'All' || option.category === category;
  });
  return (
    <Section title="Recipes">
      <Input
        fluid
        mb={1}
        placeholder="Search recipes..."
        value={search}
        onInput={(e, value) => setSearch(value)} />
      {!query && categories.length > 1 && (
        // Wrapping buttons instead of tabs so narrow windows don't squash the labels together.
        <Box mb={1}>
          {categories.map((cat) => (
            <Button
              key={cat}
              mb={0.5}
              selected={cat === category}
              content={cat}
              onClick={() => act('category', { category: cat })} />
          ))}
        </Box>
      )}
      {queueFull && <NoticeBox>The build queue is full.</NoticeBox>}
      {shown.length === 0 && <Box color="label">No matching recipes.</Box>}
      {shown.map((option) => (
        <Stack key={option.reference} align="center" mb={0.5}>
          <Stack.Item>
            <Button
              content={option.name}
              color={option.illegal ? 'bad' : (option.unavailable ? 'transparent' : 'default')}
              disabled={queueFull}
              tooltip={option.unavailable ? 'Insufficient materials: will wait in the queue.' : undefined}
              onClick={() => act('build', { reference: option.reference })} />
          </Stack.Item>
          {(option.multipliers || []).map((mult) => (
            <Stack.Item key={mult.multiplier}>
              <Button
                content={mult.label}
                disabled={queueFull}
                onClick={() => act('build', { reference: option.reference, multiplier: mult.multiplier })} />
            </Stack.Item>
          ))}
          <Stack.Item grow>
            <CostList parts={option.cost} />
          </Stack.Item>
        </Stack>
      ))}
    </Section>
  );
};

export const Fabricator = (props, context) => {
  const { data } = useBackend(context);
  const {
    category,
    functional,
    max_queue,
    paused,
    material_storage = [],
    current_build,
    build_queue = [],
    build_options = [],
    categories = ['All'],
  } = data;
  return (
    <Window width={560} height={640} resizable>
      <Window.Content scrollable>
        {!functional ? (
          <NoticeBox danger>Fabricator is non-functional.</NoticeBox>
        ) : (
          <>
            <MaterialStorage materials={material_storage} />
            <BuildQueue current={current_build} queue={build_queue} maxQueue={max_queue} paused={paused} />
            <BuildOptions
              options={build_options}
              categories={categories}
              category={category}
              queueFull={build_queue.length >= max_queue} />
          </>
        )}
      </Window.Content>
    </Window>
  );
};
