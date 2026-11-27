import { useBackend, useLocalState } from '../backend';
import { Box, Button, LabeledList, NoticeBox, ProgressBar, Section, Stack } from '../components';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';
import { useQueueFold } from './common/QueueFold';

const EJECT_AMOUNTS = [5, 10, 25];

// Cost list where only the missing ingredients are red.
const CostList = (props) => {
  const { parts = [] } = props;
  return (
    <Box fontSize="0.9em">
      {parts.map((part, i) => (
        // Plain spans (not inline-block boxes) so the ", " separators keep their space.
        <span key={i}>
          <Box as="span" color={part.missing ? 'bad' : 'label'}>
            {part.text}
          </Box>
          {i < parts.length - 1 ? ', ' : ''}
        </span>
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
  const [shownQueue, foldToggle] = useQueueFold(context, 'fab', queue);
  return (
    <Section
      title={`Build Queue (${queue.length}/${maxQueue})`}
      buttons={(
        <>
          <Button
            content={paused ? 'Resume' : 'Pause'}
            selected={!!paused}
            onClick={() => act('pause')} />
          <Button
            content="Clear"
            color="bad"
            disabled={!queue.length}
            onClick={() => act('clear_queue')} />
        </>
      )}>
      <Box mb={1}>
        {current ? (
          <ProgressBar value={current.progress} color={paused ? 'average' : 'good'}>
            {paused ? 'PAUSED: ' : 'BUILDING: '}{current.name}
            {current.multiplier > 1 ? ` x${current.multiplier}` : ''}
            {' '}({Math.round(current.progress * 100)}%)
          </ProgressBar>
        ) : (
          <Box color="label">IDLE</Box>
        )}
      </Box>
      {queue.length === 0 ? (
        <Box color="label">Queue is empty.</Box>
      ) : (
        shownQueue.map((order, i) => (
          <Stack key={order.reference} align="center" mb={0.25}>
            <Stack.Item grow>
              {i + 1}. {order.name}
              {order.multiplier > 1 ? ` x${order.multiplier}` : ''}
            </Stack.Item>
            {!!order.waiting && !paused && (
              <Stack.Item color="average">WAITING</Stack.Item>
            )}
            <Stack.Item>
              <Button
                content="Remove"
                onClick={() => act('cancel', { reference: order.reference })} />
            </Stack.Item>
          </Stack>
        ))
      )}
      {foldToggle}
    </Section>
  );
};

const PRINT_MULTIPLIER_DIVISOR = 5;

// Recipes arrive once as static data; whether each one can be afforded is
// worked out here from the stored amounts so the server doesn't resend them.
const toBuildOption = (recipe, stored) => {
  const resources = recipe.resources || [];
  let maxUnits = resources.length ? Infinity : 100;
  const cost = resources.map((res) => {
    const have = stored[res.key] || 0;
    maxUnits = Math.min(maxUnits, Math.floor(have / res.amount));
    return { text: `${res.amount} ${res.name}`, missing: have < res.amount };
  });
  const multipliers = [];
  if (recipe.stack_max > 0) {
    const limit = Math.min(recipe.stack_max, maxUnits);
    for (let mult = PRINT_MULTIPLIER_DIVISOR; mult <= limit; mult += PRINT_MULTIPLIER_DIVISOR) {
      multipliers.push({ label: 'x' + mult, multiplier: mult });
    }
  }
  return {
    ...recipe,
    cost: cost.length ? cost : [{ text: 'No resources required', missing: false }],
    unavailable: cost.some((part) => part.missing),
    multipliers,
  };
};

// A handful of stack sizes keeps the command column short: x5, x10, x25, x50 and the largest.
const compactMultipliers = (multipliers) => {
  const last = multipliers[multipliers.length - 1];
  return multipliers.filter((mult) => [5, 10, 25, 50].includes(mult.multiplier) || mult === last);
};

const BuildOptions = (props, context) => {
  const { act } = useBackend(context);
  const { recipes, stored, hacked, categories, category, queueFull } = props;
  const [search, setSearch] = useLocalState(context, 'fab_search', '');
  const query = search.trim().toLowerCase();
  const shown = recipes
    .filter((recipe) => {
      if (recipe.illegal && !hacked) {
        return false;
      }
      if (query) {
        // Searching looks through every category.
        return (recipe.name || '').toLowerCase().includes(query);
      }
      return category === 'All' || recipe.category === category;
    })
    // Only the recipes on screen get their costs worked out.
    .map((recipe) => toBuildOption(recipe, stored));
  return (
    <Section title="Recipes">
      <SearchBar
        placeholder="Search recipes..."
        value={search}
        onInput={setSearch} />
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
        <Box key={option.reference} mb={0.5}>
          <Stack align="center">
            <Stack.Item grow color={option.illegal ? 'bad' : undefined}>
              {option.name}
            </Stack.Item>
            <Stack.Item>
              <Button
                content="Build"
                disabled={queueFull}
                tooltip={option.unavailable ? 'Not enough materials yet: it will wait in the queue.' : undefined}
                onClick={() => act('build', { reference: option.reference })} />
              {compactMultipliers(option.multipliers).map((mult) => (
                <Button
                  key={mult.multiplier}
                  content={mult.label}
                  disabled={queueFull}
                  onClick={() => act('build', { reference: option.reference, multiplier: mult.multiplier })} />
              ))}
            </Stack.Item>
          </Stack>
          <Box pl={1.5}>
            <CostList parts={option.cost} />
          </Box>
        </Box>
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
    recipes = [],
    stored = {},
    hacked,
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
              recipes={recipes}
              stored={stored}
              hacked={hacked}
              categories={categories}
              category={category}
              queueFull={build_queue.length >= max_queue} />
          </>
        )}
      </Window.Content>
    </Window>
  );
};
