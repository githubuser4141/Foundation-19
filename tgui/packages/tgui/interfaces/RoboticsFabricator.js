import { useBackend, useLocalState } from '../backend';
import { Box, Button, Flex, LabeledList, ProgressBar, Section, Stack, Table } from '../components';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';
import { useQueueFold } from './common/QueueFold';

const EJECT_AMOUNTS = [5, 10, 25];

const capitalize = (text) => (text ? text.charAt(0).toUpperCase() + text.slice(1) : text);

/** Ordered unique values of `key` across the designs, skipping empty ones. */
const uniqueBy = (designs, key) => {
  const seen = [];
  for (const d of designs) {
    if (d[key] && !seen.includes(d[key])) {
      seen.push(d[key]);
    }
  }
  return seen;
};

const TreeNode = (props) => {
  const { glyph, label, count, top, selected, onClick } = props;
  const className = 'TerminalTree__node'
    + (top ? ' TerminalTree__node--top' : '')
    + (selected ? ' TerminalTree__node--selected' : '');
  return (
    <div className={className} onClick={onClick}>
      <span className="TerminalTree__glyph">{glyph}</span>
      {label}
      <span className="TerminalTree__count"> ({count})</span>
    </div>
  );
};

/**
 * Categories as folders. The selected category opens to show its groups
 * (exosuit part roles and so on) when it has any.
 */
const CatalogueTree = (props) => {
  const { designs, categories, selectedCategory, selectedGroup, onSelect } = props;
  return categories.map((cat) => {
    const inCategory = designs.filter((d) => d.category === cat);
    const groups = uniqueBy(inCategory, 'group');
    const open = cat === selectedCategory && groups.length > 0;
    return (
      <Box key={cat}>
        <TreeNode
          top
          glyph={groups.length ? (open ? '[-] ' : '[+] ') : '    '}
          label={cat}
          count={inCategory.length}
          selected={cat === selectedCategory && !selectedGroup}
          onClick={() => onSelect(cat)} />
        {open && groups.map((group, i) => (
          <TreeNode
            key={group}
            glyph={i === groups.length - 1 ? ' └─ ' : ' ├─ '}
            label={group}
            count={inCategory.filter((d) => d.group === group).length}
            selected={group === selectedGroup}
            onClick={() => onSelect(cat, group)} />
        ))}
      </Box>
    );
  });
};

const DesignTable = (props) => {
  const { designs, groupBy, queueFull, act } = props;
  const headings = groupBy ? uniqueBy(designs, groupBy) : [];
  // Designs without a group (or with grouping off) go first, unheaded.
  const sections = [
    designs.filter((d) => !groupBy || !d[groupBy]),
    ...headings.map((h) => designs.filter((d) => d[groupBy] === h)),
  ];
  const buildButton = (design, amount) => (
    <Button
      content={amount > 1 ? 'x' + amount : '+'}
      disabled={queueFull}
      tooltip={queueFull ? 'The build queue is full.' : (amount > 1 ? `Build ${amount}` : 'Build')}
      onClick={() => act('build', { build: design.id, amount })} />
  );
  return (
    <Table>
      <Table.Row header>
        <Table.Cell color="label">PART</Table.Cell>
        <Table.Cell color="label">COST</Table.Cell>
        <Table.Cell color="label" collapsing>TIME</Table.Cell>
        <Table.Cell collapsing />
      </Table.Row>
      {sections.map((list, s) => [
        s > 0 && list.length > 0 && (
          <Table.Row key={'h' + s}>
            <Table.Cell colspan={4} pt={0.6} className="TerminalTable__group">
              {headings[s - 1].toUpperCase()}
            </Table.Cell>
          </Table.Row>
        ),
        ...list.map((design) => (
          <Table.Row key={design.id} className="candystripe">
            <Table.Cell py={0.2} pl={0.5}>{capitalize(design.name)}</Table.Cell>
            <Table.Cell color="label" className="text-nowrap">{design.resourses.replace(/: /g, ' ')}</Table.Cell>
            <Table.Cell color="label" collapsing>{design.time}</Table.Cell>
            <Table.Cell collapsing textAlign="right" className="text-nowrap">
              {buildButton(design, 1)}
              {buildButton(design, 2)}
            </Table.Cell>
          </Table.Row>
        )),
      ])}
    </Table>
  );
};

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
  const [selectedGroup, setSelectedGroup] = useLocalState(context, 'exofab_group', null);
  const [search, setSearch] = useLocalState(context, 'exofab_search', '');
  const query = search.trim().toLowerCase();
  const designs = buildable || [];
  // Searching looks through every category; otherwise show the selected tree node.
  const shownDesigns = designs.filter((d) => (query
    ? d.name.toLowerCase().includes(query)
    : d.category === selectedCategory && (!selectedGroup || d.group === selectedGroup)));
  const selectCategory = (cat, group = null) => {
    setSelectedCategory(cat);
    setSelectedGroup(group);
    if (cat !== category) {
      act('category', { category: cat });
    }
  };

  return (
    <Window width={900} height={680} resizable>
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
        <Stack mt={0.5}>
          <Stack.Item basis="24%">
            <Section title="Catalogue">
              <CatalogueTree
                designs={designs}
                categories={categories || []}
                selectedCategory={query ? null : selectedCategory}
                selectedGroup={selectedGroup}
                onSelect={selectCategory} />
            </Section>
          </Stack.Item>
          <Stack.Item grow basis={0}>
            <Section
              title={query
                ? 'Search results'
                : selectedCategory + (selectedGroup ? ' / ' + selectedGroup : '')}
              buttons={!query && shownDesigns.length > 0 && (
                <Button
                  content={`Queue All (${shownDesigns.length})`}
                  disabled={queueFull}
                  tooltip="Queues every design listed here, up to the queue limit."
                  onClick={() => act('build_group', { category: selectedCategory, group: selectedGroup })} />
              )}>
              <SearchBar
                placeholder="Search designs..."
                value={search}
                onInput={setSearch} />
              {shownDesigns.length === 0 ? (
                <Box color="label" px={0.5}>No matching designs.</Box>
              ) : (
                <DesignTable
                  designs={shownDesigns}
                  // Group headings when a whole category or a search is shown.
                  groupBy={query ? 'category' : (selectedGroup ? null : 'group')}
                  queueFull={queueFull}
                  act={act} />
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
