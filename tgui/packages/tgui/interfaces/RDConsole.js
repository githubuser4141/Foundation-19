import { useBackend, useLocalState } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';
import { SearchBar } from './common/SearchBar';
import { useQueueFold } from './common/QueueFold';

// Muted phosphor palette (matches styles/themes/scp_terminal.scss).
// Colour carries meaning only: amber = identity, green = gains, red = destructive/missing.
const C = {
  border: '#242a26',
  amber: '#c29b48',
  text: '#c8d0c8',
  white: '#e0e6e0',
  dim: '#6e7872',
  faint: '#3a423d',
  green: '#52b765',
  red: '#b84a4a',
  mono: 'Consolas, monospace',
};

// DM serializes whole numbers without a decimal (1.0 -> "1"), so normalize
// every screen id to one decimal place before comparing.
const screenKey = (screen) => {
  const num = Number(screen);
  return Number.isNaN(num) ? String(screen) : num.toFixed(1);
};

const EJECT_AMOUNTS = [5, 10, 25];

/** One terminal line: content on the left, commands flush right (TerminalRow in the theme). */
const Row = (props) => {
  const { children, actions, gain, className, ...rest } = props;
  return (
    <Box className={['TerminalRow', gain && 'TerminalRow--gain', className].filter(Boolean).join(' ')} {...rest}>
      <div className="TerminalRow__main">{children}</div>
      {actions ? <div className="TerminalRow__actions">{actions}</div> : null}
    </Box>
  );
};

/** Fixed-width dim label for "ITEM:" / "TECH:" style rows. */
const Label = (props) => <span className="TerminalRow__label">{props.children}</span>;

// Cost list where only the missing ingredients are red.
const CostList = (props) => {
  const { parts = [] } = props;
  return (
    <Box style={{ color: C.dim, fontSize: '0.9em' }}>
      {parts.map((part, i) => (
        // Plain spans (not inline-block boxes) so the ", " separators keep their space.
        <span key={i}>
          <span style={part.missing ? { color: C.red } : undefined}>{part.text}</span>
          {i < parts.length - 1 ? ', ' : ''}
        </span>
      ))}
    </Box>
  );
};

/** Navigation back to a parent menu: a plain command like every other. */
const BackButton = (props, context) => {
  const { act } = useBackend(context);
  const { screen = '1.0', label = 'Main Menu' } = props;
  return (
    <Box mt={1}>
      <Button content={label} onClick={() => act('menu', { menu: screen })} />
    </Box>
  );
};

const MenuButton = (props, context) => {
  const { act } = useBackend(context);
  const { screen, label, ...rest } = props;
  return (
    <Box mb={0.25}>
      <Button content={label} onClick={() => act('menu', { menu: screen })} {...rest} />
    </Box>
  );
};

const MainMenu = ({ data }) => (
  <>
    <Section title="Main Menu">
      <Row mb={0.75}>
        <Label>Disk:</Label>
        {data.t_disk ? 'Technology storage disk' : (data.d_disk ? 'Design storage disk' : 'None')}
      </Row>
      <Box px={0.5}>
        <MenuButton screen="1.1" label="Learning Matrix Status" />
        <MenuButton screen="5.0" label="Available Designs" />
        {data.t_disk ? <MenuButton screen="1.2" label="Tech Disk Operations" /> : null}
        {data.d_disk ? <MenuButton screen="1.4" label="Design Disk Operations" /> : null}
        {data.has_destroy ? <MenuButton screen="2.2" label="Destructive Analyzer" /> : null}
        {data.has_lathe ? <MenuButton screen="3.1" label="Protolathe" /> : null}
        {data.has_imprinter ? <MenuButton screen="4.1" label="Circuit Imprinter" /> : null}
        <MenuButton screen="1.6" label="Settings" />
      </Box>
    </Section>
  </>
);

const Settings = (props, context) => {
  const { act, data } = useBackend(context);
  return (
    <>
      <Section title="Console Settings">
        <Row
          actions={data.sync ? (
            <>
              <Button
                icon={data.syncing ? 'spinner' : undefined}
                iconSpin={!!data.syncing}
                disabled={!!data.syncing}
                content={data.syncing ? 'Syncing' : 'Sync'}
                onClick={() => act('sync')} />
              <Button content="Disconnect" onClick={() => act('togglesync')} />
            </>
          ) : (
            <Button content="Connect" onClick={() => act('togglesync')} />
          )}>
          <Label>Network:</Label>
          {data.sync ? 'Connected' : 'Offline'}
        </Row>
        <Row actions={<Button content="Device Linkage" onClick={() => act('menu', { menu: '1.7' })} />}>
          <Label>Devices:</Label>
          {[data.has_destroy && 'analyzer', data.has_lathe && 'protolathe', data.has_imprinter && 'imprinter'].filter(Boolean).join(', ') || 'None'}
        </Row>
        <Row actions={<Button content="Lock" onClick={() => act('lock', { lock: '0.2' })} />}>
          <Label>Access:</Label>
          Unlocked
        </Row>
        <Row actions={<Button content="Reset Database" color="red" onClick={() => act('reset')} />}>
          <Label>Database:</Label>
          Learning matrix
        </Row>
      </Section>
      <BackButton />
    </>
  );
};

const DeviceLinkage = (props, context) => {
  const { act, data } = useBackend(context);
  const device = (present, name, key) => (
    <Row actions={present ? <Button content="Disconnect" onClick={() => act('disconnect', { device: key })} /> : null}>
      <Box inline style={{ color: present ? C.text : C.faint }}>{name}</Box>
      {present ? null : <Box inline ml={1} style={{ color: C.faint }}>NOT LINKED</Box>}
    </Row>
  );
  return (
    <>
      <Section
        title="Device Linkage"
        buttons={<Button content="Re-sync" onClick={() => act('find_device')} />}>
        {data.can_analyze ? device(data.has_destroy, 'Destructive analyzer', 'destroy') : null}
        {device(data.has_lathe, 'Protolathe', 'lathe')}
        {device(data.has_imprinter, 'Circuit imprinter', 'imprinter')}
      </Section>
      <BackButton screen="1.6" label="Settings" />
    </>
  );
};

const TechDisk = (props, context) => {
  const { act, data } = useBackend(context);
  const disk = data.tech_disk || {};
  return (
    <>
      <Section title="Technology Disk" buttons={<Button content="Eject" onClick={() => act('eject_tech')} />}>
        {disk.name ? (
          <>
            <Row><Label>Name:</Label>{disk.name}</Row>
            <Row><Label>Level:</Label>{disk.level}</Row>
            <Row><Label>Info:</Label><Box inline style={{ color: C.dim }}>{disk.desc}</Box></Row>
            <Box mt={0.75} px={0.5}>
              <Button content="Upload" onClick={() => act('updt_tech')} />
              <Button content="Clear" color="red" onClick={() => act('clear_tech')} />
            </Box>
          </>
        ) : (
          <Row actions={<Button content="Load Tech" onClick={() => act('menu', { menu: '1.3' })} />}>
            <Box inline style={{ color: C.dim }}>The disk is empty.</Box>
          </Row>
        )}
      </Section>
      <BackButton />
    </>
  );
};

const TechDiskLoad = (props, context) => {
  const { act, data } = useBackend(context);
  return (
    <>
      <Section title="Load Technology to Disk">
        {(data.copyable_techs || []).map((tech) => (
          <Row key={tech.id} actions={<Button content="Copy" onClick={() => act('copy_tech', { copy_tech_ID: tech.id })} />}>
            {tech.name}
          </Row>
        ))}
      </Section>
      <BackButton screen="1.2" label="Disk Operations" />
    </>
  );
};

const DesignDisk = (props, context) => {
  const { act, data } = useBackend(context);
  const disk = data.design_disk || {};
  return (
    <>
      <Section title="Design Disk" buttons={<Button content="Eject" onClick={() => act('eject_design')} />}>
        {disk.name ? (
          <>
            <Row><Label>Name:</Label>{disk.name}</Row>
            {disk.lathe_type ? <Row><Label>Lathe:</Label>{disk.lathe_type}</Row> : null}
            <Row>
              <Label>Needs:</Label>
              <Box inline style={{ color: C.dim }}>
                {(disk.materials || []).map((mat) => `${mat.amount} ${mat.name}`).join(', ') || 'Nothing'}
              </Box>
            </Row>
            <Box mt={0.75} px={0.5}>
              <Button content="Upload" onClick={() => act('updt_design')} />
              <Button content="Clear" color="red" onClick={() => act('clear_design')} />
            </Box>
          </>
        ) : (
          <Row actions={<Button content="Load Design" onClick={() => act('menu', { menu: '1.5' })} />}>
            <Box inline style={{ color: C.dim }}>The disk is empty.</Box>
          </Row>
        )}
      </Section>
      <BackButton />
    </>
  );
};

const DesignDiskLoad = (props, context) => {
  const { act, data } = useBackend(context);
  return (
    <>
      <Section title="Load Design to Disk">
        {(data.copyable_designs || []).map((design) => (
          <Row key={design.id} actions={<Button content="Copy" onClick={() => act('copy_design', { copy_design_ID: design.id })} />}>
            {design.name}
          </Row>
        ))}
      </Section>
      <BackButton screen="1.4" label="Disk Operations" />
    </>
  );
};

const DestroyScreen = (props, context) => {
  const { act, data } = useBackend(context);
  const destroy = data.destroy || {};
  if (!destroy.item_name) {
    return (
      <>
        <Section title="Deconstruction">
          <Row><Box inline style={{ color: C.dim }}>No item loaded. Standing by.</Box></Row>
        </Section>
        <BackButton />
      </>
    );
  }
  const techs = destroy.origin_tech || [];
  const isGain = (tech) => tech.current !== null && tech.current !== undefined && tech.new_level > tech.current;
  return (
    <>
      <Section title="Deconstruction">
        <Row mb={0.75}><Label>Item:</Label>{destroy.item_name}</Row>
        {techs.map((tech, i) => {
          const known = tech.current !== null && tech.current !== undefined;
          const gain = isGain(tech);
          return (
            <Row key={i} gain={gain}>
              <div className="TerminalRow__cols">
                <span className="TerminalRow__label">{i === 0 ? 'Tech:' : ''}</span>
                <div className="TerminalRow__main">{tech.name}</div>
                <div className="TerminalRow__col" style={{ width: '4.5em' }}>{known ? `LV ${tech.current}` : 'LV ?'}</div>
                <div className="TerminalRow__col" style={{ width: '5.5em' }}>
                  {gain ? (
                    <span style={{ color: C.green }}>{'▲'} LV {tech.new_level}</span>
                  ) : (
                    <span style={{ color: C.faint }}>{'—'}</span>
                  )}
                </div>
              </div>
            </Row>
          );
        })}
        {techs.some(isGain) ? null : (
          <Row><Box inline style={{ color: C.dim }}>No research gain from this item.</Box></Row>
        )}
        <Box mt={0.75} px={0.5}>
          {destroy.busy ? (
            <Box mb={0.5} style={{ color: C.amber }}>{'> '}PROCESSING...</Box>
          ) : null}
          <Button
            content="Deconstruct"
            color="red"
            disabled={!!destroy.busy}
            onClick={() => act('deconstruct')} />
          <Button content="Eject" disabled={!!destroy.busy} onClick={() => act('eject_item')} />
        </Box>
      </Section>
      <BackButton />
    </>
  );
};

const QueueRows = (props, context) => {
  const { act } = useBackend(context);
  const { d, items, removeAction } = props;
  return items.map((item) => {
    let status = null;
    if (item.busy) {
      status = <Box inline style={{ color: C.dim }}>BUILDING..</Box>;
    } else if (item.index === 1 && d.paused) {
      status = <Box inline mr={1} style={{ color: C.amber }}>PAUSED</Box>;
    } else if (item.index === 1 && !item.can_build) {
      status = <Box inline mr={1} style={{ color: C.amber }}>WAITING</Box>;
    }
    return (
      <Row
        key={item.index}
        actions={(
          <>
            {status}
            {item.busy ? null : (
              <Button content="Remove" onClick={() => act(removeAction, { remove: item.index })} />
            )}
          </>
        )}>
        {item.index}. {item.name}
      </Row>
    );
  });
};

const QueueSection = (props, context) => {
  const { act } = useBackend(context);
  const { d, foldKey, removeAction, clearAction, pauseAction } = props;
  const queue = d.queue || [];
  const [shownQueue, foldToggle] = useQueueFold(context, foldKey, queue);
  return (
    <Section
      title={`Build Queue (${queue.length}/${d.max_queue})`}
      buttons={(
        <>
          <Button
            content={d.paused ? 'Resume' : 'Pause'}
            selected={!!d.paused}
            onClick={() => act(pauseAction)} />
          <Button content="Clear" color="red" disabled={!queue.length} onClick={() => act(clearAction)} />
        </>
      )}>
      {queue.length === 0 ? (
        <Row><Box inline style={{ color: C.dim }}>Queue is empty.</Box></Row>
      ) : (
        <QueueRows d={d} items={shownQueue} removeAction={removeAction} />
      )}
      {foldToggle ? <Box px={0.5}>{foldToggle}</Box> : null}
    </Section>
  );
};

const LatheImprinter = (props, context) => {
  const { act, data } = useBackend(context);
  const { device, d, isLathe } = props;
  const [search, setSearch] = useLocalState(context, 'rd_search_' + device, '');
  const buildAction = isLathe ? 'build' : 'imprint';
  const removeAction = isLathe ? 'removeP' : 'removeI';
  const clearAction = isLathe ? 'clearP' : 'clearI';
  const pauseAction = isLathe ? 'pauseP' : 'pauseI';
  const disposeAction = isLathe ? 'disposeP' : 'disposeI';
  const disposeAllAction = isLathe ? 'disposeallP' : 'disposeallI';
  const ejectAction = isLathe ? 'lathe_ejectsheet' : 'imprinter_ejectsheet';
  const homeScreen = isLathe ? '3.1' : '4.1';
  const homeLabel = isLathe ? 'Protolathe' : 'Imprinter';
  const screen = screenKey(data.screen);

  // Storage and queue screens replace the design list instead of stacking under it.
  if (screen !== homeScreen) {
    const sub = (
      <LatheSubScreens
        device={device}
        d={d}
        screen={screen}
        removeAction={removeAction}
        clearAction={clearAction}
        pauseAction={pauseAction}
        disposeAction={disposeAction}
        disposeAllAction={disposeAllAction}
        ejectAction={ejectAction} />
    );
    return (
      <>
        {sub}
        <BackButton screen={homeScreen} label={homeLabel} />
      </>
    );
  }

  const query = search.trim().toLowerCase();
  const buildables = (d.buildables || []).filter((design) => !query || design.name.toLowerCase().includes(query));
  const queueFull = (d.queue || []).length >= d.max_queue;
  return (
    <>
      <Section title={isLathe ? 'Protolathe' : 'Circuit Imprinter'}>
        <Row actions={<Button content="Storage" onClick={() => act('menu', { menu: isLathe ? '3.2' : '4.3' })} />}>
          <Label>Matter:</Label>{d.materials} cm³
        </Row>
        <Row actions={<Button content="Storage" onClick={() => act('menu', { menu: isLathe ? '3.3' : '4.2' })} />}>
          <Label>Chems:</Label>{d.chem_volume} / {d.chem_max} u
        </Row>
      </Section>
      <QueueSection
        d={d}
        foldKey={'rd_' + device}
        removeAction={removeAction}
        clearAction={clearAction}
        pauseAction={pauseAction} />
      <Section title="Designs">
        <SearchBar
          placeholder="Search designs..."
          value={search}
          onInput={setSearch} />
        {buildables.length === 0 ? <Row><Box inline style={{ color: C.dim }}>No matching designs.</Box></Row> : null}
        {buildables.map((design) => (
          <Box key={design.id} mb={0.5}>
            <Row
              mb={0}
              actions={(
                <>
                  <Button
                    content="Build"
                    disabled={queueFull}
                    tooltip={design.can_build ? undefined : 'Not enough materials yet: it will wait in the queue.'}
                    onClick={() => act(buildAction, { [buildAction]: design.id, amount: 1 })} />
                  <Button
                    content="x5"
                    disabled={queueFull}
                    onClick={() => act(buildAction, { [buildAction]: design.id, amount: 5 })} />
                </>
              )}>
              {design.name}
            </Row>
            <Box pl={1.5} pr={0.5}>
              <CostList parts={design.cost} />
            </Box>
          </Box>
        ))}
      </Section>
      <BackButton />
    </>
  );
};

const LatheSubScreens = (props, context) => {
  const { act } = useBackend(context);
  const { device, d, screen, removeAction, clearAction, pauseAction, disposeAction, disposeAllAction, ejectAction } = props;
  const queueScreen = device === 'lathe' ? '3.4' : '4.4';
  const matsScreen = device === 'lathe' ? '3.2' : '4.3';
  const chemScreen = device === 'lathe' ? '3.3' : '4.2';
  if (screen === queueScreen) {
    return (
      <QueueSection
        d={d}
        foldKey={'rd_screen_' + device}
        removeAction={removeAction}
        clearAction={clearAction}
        pauseAction={pauseAction} />
    );
  }
  if (screen === matsScreen) {
    return (
      <Section title="Material Storage">
        {(d.mat_list || []).map((mat, i) => (
          <Row
            key={i}
            actions={(
              <>
                {EJECT_AMOUNTS.map((count) => (
                  <Button
                    key={count}
                    content={count + 'x'}
                    disabled={mat.sheets < count}
                    onClick={() => act(ejectAction, { mat: mat.key, amount: count })} />
                ))}
                <Button
                  content="All"
                  disabled={mat.sheets < 1}
                  onClick={() => act(ejectAction, { mat: mat.key, amount: -1 })} />
              </>
            )}>
            <Box inline style={{ width: '8em' }}>{String(mat.name).toUpperCase()}</Box>
            <Box inline style={{ color: C.dim }}>{mat.amount} cm³ / {mat.sheets} sh</Box>
          </Row>
        ))}
      </Section>
    );
  }
  if (screen === chemScreen) {
    const chems = d.chems || [];
    return (
      <Section
        title="Chemical Storage"
        buttons={<Button content="Purge All" color="red" disabled={!chems.length} onClick={() => act(disposeAllAction)} />}>
        {chems.length === 0 ? <Row><Box inline style={{ color: C.dim }}>No chemicals stored.</Box></Row> : null}
        {chems.map((chem, i) => (
          <Row key={i} actions={<Button content="Purge" onClick={() => act(disposeAction, { chem: chem.key })} />}>
            {chem.name} <Box inline style={{ color: C.dim }}>{chem.volume} u</Box>
          </Row>
        ))}
      </Section>
    );
  }
  return null;
};

const Notice = (props) => {
  const { title, color = C.dim, children } = props;
  return (
    <>
      <Section title={title}>
        <Row><Box inline style={{ color }}>{children}</Box></Row>
      </Section>
      {props.back ? <BackButton /> : null}
    </>
  );
};

export const RDConsole = (props, context) => {
  const { act, data } = useBackend(context);
  const screen = screenKey(data.screen);
  const screenNum = Number(screen);

  let body = null;
  if (screen === '0.0' || screen === '0.1') {
    body = <Notice title="Fabrication Network" color={C.amber}>Updating database...</Notice>;
  } else if (screen === '0.2') {
    body = (
      <Section title="Locked" buttons={<Button content="Unlock" onClick={() => act('lock', { lock: '1' })} />}>
        <Row><Box inline style={{ color: C.red }}>SYSTEM LOCKED</Box></Row>
      </Section>
    );
  } else if (screen === '0.3') {
    body = <Notice title="Building" color={C.amber}>Constructing prototype. Please wait...</Notice>;
  } else if (screen === '0.4') {
    body = <Notice title="Imprinting" color={C.amber}>Imprinting circuit. Please wait...</Notice>;
  } else if (screen === '0.5') {
    body = <Notice title="Printing" color={C.amber}>Printing. Please wait...</Notice>;
  } else if (screen === '1.0') {
    body = <MainMenu data={data} />;
  } else if (screen === '1.1') {
    body = (
      <>
        <Section
          title="Learning Matrix"
          buttons={<Button content="Print" onClick={() => act('print', { print: '1' })} />}>
          {(data.techs || []).map((tech, i) => (
            <Box key={i} mb={0.5}>
              <Row mb={0} actions={<Box inline style={{ color: C.text }}>LV {tech.level}</Box>}>
                {tech.name}
              </Row>
              <Box pl={1.5} pr={0.5} style={{ color: C.dim, fontSize: '0.9em' }}>{tech.desc}</Box>
            </Box>
          ))}
        </Section>
        <BackButton />
      </>
    );
  } else if (screen === '1.2') {
    body = <TechDisk />;
  } else if (screen === '1.3') {
    body = <TechDiskLoad />;
  } else if (screen === '1.4') {
    body = <DesignDisk />;
  } else if (screen === '1.5') {
    body = <DesignDiskLoad />;
  } else if (screen === '1.6') {
    body = <Settings />;
  } else if (screen === '1.7') {
    body = <DeviceLinkage />;
  } else if (screen === '2.0' || screen === '2.1' || screen === '2.2') {
    body = data.has_destroy ? <DestroyScreen /> : (
      <Notice title="Destructive Analyzer" color={C.red} back>NO DESTRUCTIVE ANALYZER LINKED</Notice>
    );
  } else if (screen === '3.0') {
    body = <Notice title="Protolathe" color={C.red} back>NO PROTOLATHE LINKED</Notice>;
  } else if (screenNum > 3 && screenNum < 4) {
    body = data.has_lathe ? <LatheImprinter device="lathe" d={data.lathe || {}} isLathe /> : (
      <Notice title="Protolathe" color={C.red} back>NO PROTOLATHE LINKED</Notice>
    );
  } else if (screen === '4.0') {
    body = <Notice title="Circuit Imprinter" color={C.red} back>NO CIRCUIT IMPRINTER LINKED</Notice>;
  } else if (screenNum > 4 && screenNum < 5) {
    body = data.has_imprinter ? <LatheImprinter device="imprinter" d={data.imprinter || {}} isLathe={false} /> : (
      <Notice title="Circuit Imprinter" color={C.red} back>NO CIRCUIT IMPRINTER LINKED</Notice>
    );
  } else if (screen === '5.0') {
    body = (
      <>
        <Section
          title="Available Designs"
          buttons={<Button content="Print" onClick={() => act('print', { print: '2' })} />}>
          {(data.known_designs || []).map((design, i) => (
            <Box key={i} mb={0.5} px={0.5}>
              <Box>{design.name}</Box>
              <Box pl={1} style={{ color: C.dim, fontSize: '0.9em' }}>{design.desc}</Box>
            </Box>
          ))}
        </Section>
        <BackButton />
      </>
    );
  } else {
    body = <Notice title="Fabrication Console" back>Unknown screen: {screen}</Notice>;
  }

  return (
    <Window width={760} height={640}>
      <Window.Content scrollable>
        <Box style={{ fontFamily: C.mono, color: C.text }}>
          <Box mb={1} pb={0.5} style={{ borderBottom: '1px solid ' + C.border }}>
            <Box style={{ color: C.amber, letterSpacing: '0.12em' }}>
              CORE FABRICATOR CONSOLE <span style={{ color: C.dim }}>{'// R&D MATRIX'}</span>
            </Box>
            {data.status_message ? (
              <Box style={{ color: C.text, fontSize: '0.9em' }}>
                <span style={{ color: C.dim }}>{'> '}</span>{data.status_message}
              </Box>
            ) : null}
          </Box>
          {body}
        </Box>
      </Window.Content>
    </Window>
  );
};
