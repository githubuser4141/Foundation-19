import { useBackend, useLocalState } from '../backend';
import { Box, Button, Flex, LabeledList, ProgressBar, Section } from '../components';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';
import { useQueueFold } from './common/QueueFold';

const EJECT_AMOUNTS = [5, 10, 25];

export const RoboticsFabricator = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    current,
    queue,
    buildable,
    category,
    categories,
    manufacturers,
    manufacturer,
    materials,
    maxres,
    sync,
    builtperc,
    paused,
    max_queue,
  } = data;
  // The queue list excludes the design being built, so count it back in.
  const queueLength = (queue || []).length + (current ? 1 : 0);
  const queueFull = !!max_queue && queueLength >= max_queue;
  const [shownQueue, foldToggle] = useQueueFold(context, 'exofab', queue || []);

  const [selectedCategory, setSelectedCategory] = useLocalState(context, 'selectedCategory', category);
  const [search, setSearch] = useLocalState(context, 'exofab_search', '');
  const query = search.trim().toLowerCase();
  const shownDesigns = (buildable || []).filter((d) => (
    // Searching looks through every category.
    query ? d.name.toLowerCase().includes(query) : d.category === selectedCategory
  ));

  return (
    <Window width={800} height={600} resizable>
      <Window.Content scrollable>
        <Flex direction="row" wrap="wrap" m={-0.5}>
          <Flex.Item basis="60%" grow={1} m={0.5}>
            <Section title="Exosuit Fabricator">
              {current && (
                <LabeledList>
                  <LabeledList.Item label="Building">
                    {current}
                  </LabeledList.Item>
                  <LabeledList.Item label="Progress">
                    <ProgressBar
                      value={builtperc / 100}
                      color={paused ? 'average' : 'good'}
                      content={builtperc + '%' + (paused ? ' - paused' : '')} />
                  </LabeledList.Item>
                </LabeledList>
              )}
              {!current && (
                <Box color="label">No item being built.</Box>
              )}
              <Box mt={1}>
                <Button
                  icon="sync"
                  content="Sync Research"
                  onClick={() => act('sync')} />
                <Button
                  icon={paused ? 'play' : 'pause'}
                  content={paused ? 'Resume' : 'Pause'}
                  selected={!!paused}
                  onClick={() => act('pause')} />
              </Box>
              {sync && (
                <Box mt={1} color="label">{sync}</Box>
              )}
            </Section>
            <Section title={max_queue ? `Build Queue (${queueLength}/${max_queue})` : 'Build Queue'}>
              {shownQueue.map((name, i) => (
                <Box key={i} mb={0.25}>
                  <Flex align="center" justify="space-between">
                    <Flex.Item>{i + 2}. {name}</Flex.Item>
                    <Flex.Item>
                      <Button
                        content="Remove"
                        onClick={() => act('remove', { remove: i + 2 })} />
                    </Flex.Item>
                  </Flex>
                </Box>
              ))}
              {foldToggle}
              {(!queue || queue.length === 0) && (
                <Box color="label">Queue is empty.</Box>
              )}
            </Section>
          </Flex.Item>
          <Flex.Item basis="35%" grow={1} m={0.5}>
            <Section title="Materials">
              {materials && materials.map((mat, i) => (
                <Box key={i} mb={1}>
                  <Flex align="center" justify="space-between" wrap="wrap">
                    <Flex.Item grow={1}>
                      {mat.mat}: {mat.amt} ({mat.sheets || 0} sh.)
                    </Flex.Item>
                    <Flex.Item>
                      {EJECT_AMOUNTS.map((count) => (
                        <Button
                          key={count}
                          content={count + 'x'}
                          disabled={(mat.sheets || 0) < count}
                          onClick={() => act('eject', { eject: mat.key, amount: count })} />
                      ))}
                      <Button
                        icon="eject"
                        content="All"
                        disabled={(mat.sheets || 0) < 1}
                        onClick={() => act('eject', { eject: mat.key, amount: -1 })} />
                    </Flex.Item>
                  </Flex>
                </Box>
              ))}
            </Section>
            {manufacturers && (
              <Section title="Manufacturer">
                {manufacturers.map((m, i) => (
                  <Button
                    key={i}
                    content={m.company}
                    selected={manufacturer === m.id}
                    onClick={() => act('manufacturer', { manufacturer: m.id })} />
                ))}
              </Section>
            )}
          </Flex.Item>
        </Flex>
        <Section title="Designs">
          <SearchBar
            placeholder="Search designs..."
            value={search}
            onInput={setSearch} />
          {!query && (
            <Box mb={1}>
              {categories && categories.map((cat, i) => (
                <Button
                  key={i}
                  mb={0.5}
                  content={cat}
                  selected={selectedCategory === cat}
                  onClick={() => {
                    setSelectedCategory(cat);
                    act('category', { category: cat });
                  }} />
              ))}
            </Box>
          )}
          {shownDesigns.length === 0 && <Box color="label">No matching designs.</Box>}
          {shownDesigns
            .map((design) => (
              <Box key={design.id} mb={0.5}>
                <Flex align="center" justify="space-between">
                  <Flex.Item grow={1}>
                    <Box>{design.name}</Box>
                    <Box fontSize="11px" color="label">
                      {design.resourses} | {design.time}
                    </Box>
                  </Flex.Item>
                  <Flex.Item>
                    <Button
                      content="Build"
                      disabled={queueFull}
                      tooltip={queueFull ? 'The build queue is full.' : undefined}
                      onClick={() => act('build', { build: design.id })} />
                  </Flex.Item>
                </Flex>
              </Box>
            ))}
        </Section>
      </Window.Content>
    </Window>
  );
};
